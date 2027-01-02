#!/usr/bin/env python3
"""Pieces carved with Sculta instead of Blender. Makes assets/world/carved.glb and carved_plain.glb, which Pieces reads beside pieces.glb.

    (cd tools/world/carved && npm ci --ignore-scripts)          once: the tool, MIT, 2 MB, no network when it runs
    python3 tools/world/carve.py [name ...]                     needs NumPy. Names: only these, and only numbers; nothing is written

The source is text: tools/world/carved/*.sculta, each piece under its own "### name". A material is the name of a preset in assets/world/surfaces,
"name~" hangs loose and sways, "name*" glows. The shapes have only the outline and the large edges: grain, wear, moss, dirt, rain and snow are the
world shader's, which needs four things of a piece and gets them here: a texture laid in metres, how much of the sky a corner sees (red),
which faces are a broken edge (green), and glow and sway (blue, alpha). See forge.py, which does the same for the pieces from Blender.
"""
import glob, json, os, re, struct, subprocess, sys, tempfile, time
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(HERE, "carved"); OUT = os.path.join(HERE, "../../assets/world")
GRAIN = {"beam", "beam_dark", "planks", "planks_dark", "polished", "log", "bark", "nailed", "shaft", "shingle", "thatch"}      # the picture runs along the long side
CTYPE = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def sources():
    """name -> its text. What stands before the first ### of a file belongs to all pieces of that file."""
    all_ = {}
    for f in sorted(glob.glob(os.path.join(SRC, "*.sculta"))):
        if os.path.basename(f) == "kit.sculta": continue
        head, *rest = re.split(r"^### *(\w+).*$", open(f).read(), flags=re.M)
        for n, t in zip(rest[::2], rest[1::2]): all_[n] = head + t
    return all_


def simple(text):
    """The set for weaker machines: the same shapes without their broken edges, and round things with fewer sides."""
    text = re.sub(r" \| bevel\([^()]*\)", "", text); text = re.sub(r" \| chamfer2d\((?:[^()]|\([^()]*\))*\)", "", text)
    text = re.sub(r"decimate\(ratio=([\d.]+)\)", lambda m: "decimate(ratio=%.3f)" % (float(m[1]) * .5), text)
    return re.sub(r"\bsegs=(\d+)", lambda m: "segs=%d" % (int(m[1]) if int(m[1]) <= 6 else max(6, int(m[1]) // 2)), text)


def named(src):
    """Sculta calls every set of copies inst_0, inst_1 .. unless told otherwise, and the next set then takes the place of the last without a word."""
    out = []
    for s in re.split(r"\n(?=\S)", src):
        m = re.match(r"(\w+) = inst\(", s); s = s.rstrip()
        out.append(s[:-1] + ', name="%s")' % m[1] if m and "name=" not in s else s)
    return "\n".join(out) + "\n"


def grown(name, text, plain):
    src = named(open(os.path.join(SRC, "kit.sculta")).read() + text)
    with tempfile.TemporaryDirectory() as d:
        p, o = os.path.join(d, name + ".sculta"), os.path.join(d, name + ".glb")
        open(p, "w").write(simple(src) if plain else src)
        r = subprocess.run(["node", os.path.join(SRC, "node_modules/sculta-3d/bin/sculta.mjs"), "eval", "--strict", "--scene", "--out", o, p], capture_output=True, text=True)
        if r.returncode or not os.path.exists(o): sys.exit("%s%s: %s" % (name, " (plain)" if plain else "", (r.stdout + r.stderr).strip()[:600]))
        want = [int(n) for n in re.findall(r"instances: (\d+)", r.stdout)]; got = read(o)
        if sum(want) > len(got): sys.exit("%s: %d copies asked for, %d meshes in the file" % (name, sum(want), len(got)))
        return got


def read(path):
    """[(material, points n*3*3, normals n*3*3)] of every mesh in the file, where it stands."""
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); data = b[28 + n:]
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; w = WIDE[a["type"]]; t = np.dtype(CTYPE[a["componentType"]])
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0); step = v.get("byteStride", 0) or t.itemsize * w
        return np.ndarray((a["count"], w), t, data, at, (step, t.itemsize)).copy()
    out = []
    def walk(i, m):
        o = j["nodes"][i]
        if "matrix" in o: k = np.array(o["matrix"]).reshape(4, 4).T
        else:
            k = np.eye(4); x, y, z, w = o.get("rotation", [0, 0, 0, 1])
            k[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(o.get("scale", [1, 1, 1]))
            k[:3, 3] = o.get("translation", [0, 0, 0])
        m = m @ k
        if "mesh" in o:
            for p in j["meshes"][o["mesh"]]["primitives"]:
                q = acc(p["indices"])[:, 0].astype(int).reshape(-1, 3) if "indices" in p else np.arange(j["accessors"][p["attributes"]["POSITION"]]["count"]).reshape(-1, 3)
                v = acc(p["attributes"]["POSITION"]) @ m[:3, :3].T + m[:3, 3]
                nn = acc(p["attributes"]["NORMAL"]) @ np.linalg.inv(m[:3, :3]); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
                out.append((j["materials"][p["material"]]["name"] if "material" in p else "ashlar", v[q], nn[q]))
        for c in o.get("children", []): walk(c, m)
    for r in j["scenes"][j.get("scene", 0)]["nodes"]: walk(r, np.eye(4))
    return out


def shells(tri):
    """Which solid each triangle belongs to: a part can be many stones."""
    _, ids = np.unique(np.round(tri.reshape(-1, 3), 4), axis=0, return_inverse=True); ids = ids.reshape(-1, 3); top = np.arange(ids.max() + 1)
    while True:
        low = np.minimum.reduce(top[ids], axis=1); new = top.copy(); np.minimum.at(new, ids.ravel(), np.repeat(low, 3)); new = new[new]
        if (new == top).all(): break
        top = new
    return np.unique(top[ids[:, 0]], return_inverse=True)[1]


def laid(tri, flat, long, shift):
    """Texture in metres, from the side a face looks to. long: the direction the grain runs."""
    if long is not None:                      # the solid's own axes: along it, and across
        a = np.array([0, 1, 0]) if abs(long[1]) < .8 else np.array([0, 0, 1]); s = np.cross(long, a); s /= np.linalg.norm(s); t = np.cross(long, s)
        across = np.where((np.abs(flat @ s) > np.abs(flat @ t))[:, None], tri @ t, tri @ s)
        end = np.abs(flat @ long) > .8
        return np.stack([np.where(end[:, None], tri @ s, across) + shift[0], np.where(end[:, None], tri @ t, -(tri @ long)) + shift[1]], -1)
    k = np.abs(flat).argmax(1); x, y, z = tri[..., 0], tri[..., 1], tri[..., 2]
    return np.stack([np.where(k[:, None] == 0, z, x) + shift[0], -np.where(k[:, None] == 1, z, y) + shift[1]], -1)


def sky(points, normals, tris, rays=20, reach=1.1):
    """How much of what is above each corner is open, 0..1, and how much of it is open over a hand's breadth: rays against the triangles around it."""
    points, normals, tris = (a.astype(np.float32) for a in (points, normals, tris)); out = np.zeros(len(points)); free = np.zeros(len(points))
    i = np.arange(rays) + .5; h = 1 - i / rays; a = i * 2.399963; r = np.sqrt(1 - h * h); local = np.stack([r * np.cos(a), r * np.sin(a), h], 1).astype(np.float32)
    side = np.where(np.abs(normals[:, :1]) < .8, [[1., 0, 0]], [[0, 1., 0]]).astype(np.float32); u = np.cross(normals, side); u /= np.linalg.norm(u, axis=1, keepdims=True); v = np.cross(normals, u)
    lo, hi = tris.min(1) - reach, tris.max(1) + reach; _, cell = np.unique(np.floor(points / (.2 + reach * .25)), axis=0, return_inverse=True); cell = cell.ravel()
    for c in range(cell.max() + 1):
        all_ = np.flatnonzero(cell == c)
        near_ = tris[(hi > points[all_].min(0)).all(1) & (lo < points[all_].max(0)).all(1)]; a0, e1, e2 = near_[:, 0], near_[:, 1] - near_[:, 0], near_[:, 2] - near_[:, 0]
        for s in range(0, len(all_), 300):
            at = all_[s:s + 300]
            for l in local:
                d = u[at] * l[0] + v[at] * l[1] + normals[at] * l[2]; D, O = d[:, None], (points[at] + normals[at] * .012 + d * .004)[:, None]
                p = np.cross(D, e2[None]); det = (p * e1).sum(-1); inv = 1 / np.where(np.abs(det) < 1e-9, 1e-9, det); w = O - a0
                x = (w * p).sum(-1) * inv; q = np.cross(w, e1[None]); y = (D * q).sum(-1) * inv; t = (e2 * q).sum(-1) * inv
                hit = (np.abs(det) > 1e-9) & (x >= 0) & (y >= 0) & (x + y <= 1) & (t > 0) & (t < reach); near = np.where(hit, t, reach).min(1)
                free[at] += (near > .14) * l[2]
                ground = np.where(D[:, 0, 1] < -1e-3, O[:, 0, 1] / np.maximum(1e-3, -D[:, 0, 1]), reach)      # the ground hides as well
                out[at] += np.sqrt(np.clip(np.minimum(near, np.maximum(ground, 0)) / reach, 0, 1)) * l[2]
    return out / local[:, 2].sum(), free / local[:, 2].sum()


def dressed(name, parts):
    """material -> (points, normals, uv, colours), three corners for each triangle"""
    rng = np.random.default_rng(abs(hash_(name))); every = np.concatenate([p[1] for p in parts]); out = {}
    for mat, tri, nor in parts:
        mid = tri.mean(1); f = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-9)      # the side of a stone that lies in the wall is never seen
        look = np.concatenate([mid, *(mid * .15 + tri[:, c] * .85 for c in range(3))]); seen = sky(look, np.concatenate([f] * 4), every, rays=9, reach=.2)[1].reshape(4, -1).max(0) > .22
        tri, nor = tri[seen], nor[seen]
        if not len(tri): continue
        loose, glow = mat.endswith("~"), mat.endswith("*"); mat = mat.rstrip("~*")
        cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); area = np.linalg.norm(cr, axis=1); keep = area > 1e-8; tri, nor, cr, area = tri[keep], nor[keep], cr[keep], area[keep]; flat = cr / area[:, None]
        uv = np.zeros((len(tri), 3, 2)); col = np.zeros((len(tri), 3, 4)); which = shells(tri)
        for s in range(which.max() + 1):
            m = which == s; pts = tri[m].reshape(-1, 3); long = None
            if mat in GRAIN:
                w = np.linalg.eigh(np.cov((pts - pts.mean(0)).T)); long = w[1][:, 2]; long = long if long[np.abs(long).argmax()] > 0 else -long
            uv[m] = laid(tri[m], flat[m], long, rng.random(2) * 7)
            if loose:
                lo, hi = pts[:, 1].min(), pts[:, 1].max(); col[m, :, 3] = .45 * ((hi - tri[m][..., 1]) / max(.01, hi - lo)) ** 1.5
        edge = np.linalg.norm(tri - np.roll(tri, 1, axis=1), axis=2).max(1); thin = area / edge < .075
        col[thin & (edge > .1), :, 1] = 1.0
        key, back = np.unique(np.round(np.concatenate([tri.reshape(-1, 3), nor.reshape(-1, 3)], 1), 3), axis=0, return_inverse=True)
        n = key[:, 3:] / np.maximum(np.linalg.norm(key[:, 3:], axis=1, keepdims=True), 1e-6)
        col[..., 0] = (.30 + .70 * np.clip(sky(key[:, :3], n, every)[0] * 1.35, 0, 1))[back.ravel()].reshape(-1, 3)
        col[..., 2] = 1.0 if glow else 0.0
        if mat in out: out[mat] = [np.concatenate([a, b]) for a, b in zip(out[mat], (tri, nor, uv, col))]
        else: out[mat] = [tri, nor, uv, col]
    return out


def hash_(s):
    h = 7
    for c in s: h = (h * 31 + ord(c)) % 1000003
    return h


def write(path, pieces):
    j = {"asset": {"version": "2.0", "generator": "tools/world/carve.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(pieces)))}], "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": []}; blob = bytearray(); mats = {}
    def put(a, kind, comp, norm=False, target=34962, ends=False):
        while len(blob) % 4: blob.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes())
        j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": comp, "count": len(a), "type": kind, **({"normalized": True} if norm else {}), **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if ends else {})})
        return len(j["accessors"]) - 1
    for name, parts in pieces.items():
        prims = []
        for m in sorted(parts):
            tri, nor, uv, col = parts[m]
            if m not in mats: mats[m] = len(j["materials"]); j["materials"].append({"name": m})
            row = np.concatenate([tri.reshape(-1, 3), nor.reshape(-1, 3), uv.reshape(-1, 2), col.reshape(-1, 4)], 1)
            one, back = np.unique(np.round(row, 4), axis=0, return_inverse=True); f = one.astype("<f4")
            prims.append({"attributes": {"POSITION": put(f[:, :3].copy(), "VEC3", 5126, ends=True), "NORMAL": put(f[:, 3:6].copy(), "VEC3", 5126), "TEXCOORD_0": put(f[:, 6:8].copy(), "VEC2", 5126), "COLOR_0": put(np.round(np.clip(one[:, 8:12], 0, 1) * 65535).astype("<u2"), "VEC4", 5123, True)},
                          "indices": put(back.ravel().astype("<u4"), "SCALAR", 5125, target=34963), "material": mats[m]})
        j["meshes"].append({"name": name, "primitives": prims}); j["nodes"].append({"name": name, "mesh": len(j["meshes"]) - 1})
    while len(blob) % 4: blob.append(0)
    j["buffers"] = [{"byteLength": len(blob)}]; t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)


if __name__ == "__main__":
    only = sys.argv[1:]; texts = sources(); names = [n for n in texts if not only or n in only]
    for plain in (False, True):
        with ThreadPoolExecutor(3) as pool: meshes = dict(zip(names, pool.map(lambda n: grown(n, texts[n], plain), names)))
        t = time.time()
        with ProcessPoolExecutor(3) as pool: done = dict(zip(names, pool.map(dressed, names, [meshes[n] for n in names])))
        print("PLAIN" if plain else "FULL", len(done), "pieces |", ", ".join("%s %d" % (n, sum(len(p[0]) for p in d.values())) for n, d in done.items()), "| light %.1f s" % (time.time() - t))
        if not only: write(os.path.join(OUT, "carved_plain.glb" if plain else "carved.glb"), done)
