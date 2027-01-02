#!/usr/bin/env python3
"""Hats, brow bands, shoulder plates and ornaments of the ten peoples, carved with Sculta. Makes assets/star/worn.glb and worn.json, see render/star/Worn.gd.

    python3 tools/figures/worn.py [name ...]        needs NumPy and the tool in tools/world/carved, see tools/world/carve.py. Names: only numbers, nothing is written

The source is tools/figures/worn/worn.sculta. Each piece hangs on one bone. A corner says which dye it has and how open to the sky it is, as the clothes do.
worn.json has, for what sits on a head, how far its inside is from the middle of the head in every direction (millimetres, 255: nothing there),
so that hair can be pressed under it instead of coming through.
"""
import base64, json, os, re, sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "../world")); import carve
OUT = os.path.join(HERE, "../../assets/star")
DYE = {"bronze": 4, "hessian": 3, "beam_dark": 5, "canvas_red": 1, "painted_red": 0}          # main, second, lining, leather, metal, under, glow, steel
HEAD = ("hat", "mask", "helmet", "helm", "brow", "cap", "veil", "crown", "diadem", "hood", "cheeks", "cheekguard", "turban")
ROUND, HIGH = 48, 24


def sources():
    head, *rest = re.split(r"^### *(\w+).*$", open(os.path.join(HERE, "worn/worn.sculta")).read(), flags=re.M)
    return {n: head + t for n, t in zip(rest[::2], rest[1::2])}


def inside(tri):
    """The nearest surface from the middle of the head, ROUND directions about, from the face to the left, by HIGH from straight down to straight up"""
    a = (np.arange(ROUND)) / ROUND * 2 * np.pi; e = (np.arange(HIGH) + .5) / HIGH * np.pi - np.pi / 2
    A, E = np.meshgrid(a, e); D = np.stack([np.cos(E) * np.sin(A), np.sin(E), np.cos(E) * np.cos(A)], -1).reshape(-1, 1, 3)
    a0, e1, e2 = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]; p = np.cross(D, e2[None]); det = (p * e1).sum(-1); inv = 1 / np.where(np.abs(det) < 1e-12, 1e-12, det)
    x = (-a0 * p).sum(-1) * inv; q = np.cross(-a0, e1); y = (D * q).sum(-1) * inv; t = (e2 * q).sum(-1) * inv
    hit = (np.abs(det) > 1e-12) & (x >= -1e-4) & (y >= -1e-4) & (x + y <= 1.0001) & (t > .03)
    r = np.where(hit, t, 1.).min(1) * 1000; return np.where(r > 250, 255, r).astype(np.uint8)


def finished(name, parts):
    every = np.concatenate([p[1] for p in parts]); rows = []
    for mat, tri, nor in parts:
        cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); tri, nor = tri[np.linalg.norm(cr, axis=1) > 1e-9], nor[np.linalg.norm(cr, axis=1) > 1e-9]
        v, n = tri.reshape(-1, 3), nor.reshape(-1, 3); free = carve.sky(v, n, every, rays=12, reach=.10)[1]
        straw = name == "wo_courts_hat" and mat == "hessian"          # a colour of its own, which no dye changes: third number 2, see star_fight.gdshader
        d = (0 if straw else DYE[mat.rstrip("~*")]) / 16 + .5 / 16; rows.append(np.concatenate([v, n, np.full((len(v), 2), d), np.full((len(v), 1), (2.5 if straw else .5) / 16), np.clip(.35 + .75 * free, 0, 1)[:, None]], 1))
    one, back = np.unique(np.round(np.concatenate(rows), 4), axis=0, return_inverse=True); return one.astype("<f4"), back.ravel().astype("<u4"), every


if __name__ == "__main__":
    only = sys.argv[1:]; texts = {n: t for n, t in sources().items() if not only or n in only}; kit = open(os.path.join(carve.SRC, "kit.sculta")).read()
    with ThreadPoolExecutor(3) as pool: got = dict(zip(texts, pool.map(lambda n: carve.grown(n, texts[n], False), texts)))
    j = {"asset": {"version": "2.0", "generator": "tools/figures/worn.py"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": []}; blob = bytearray(); room = {}
    def put(a, kind, comp, target, ends=False):
        while len(blob) % 4: blob.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes())
        j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": comp, "count": a.size if kind == "SCALAR" else len(a), "type": kind, **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if ends else {})}); return len(j["accessors"]) - 1
    with ProcessPoolExecutor(3) as pool: done = list(pool.map(finished, got, got.values()))
    for n, (v, f, every) in zip(got, done):
        short = n[3:]
        if short.split("_")[1] in HEAD: room[short] = base64.b64encode(inside(every).tobytes()).decode()
        j["scenes"][0]["nodes"].append(len(j["nodes"])); j["nodes"].append({"name": short, "mesh": len(j["meshes"])})
        j["meshes"].append({"name": short, "primitives": [{"attributes": {"POSITION": put(v[:, :3].copy(), "VEC3", 5126, 34962, True), "NORMAL": put(v[:, 3:6].copy(), "VEC3", 5126, 34962), "COLOR_0": put(v[:, 6:10].copy(), "VEC4", 5126, 34962)}, "indices": put(f, "SCALAR", 5125, 34963)}]})
        print(short, len(v), "corners", len(f) // 3, "sides", every.reshape(-1, 3).min(0).round(3), every.reshape(-1, 3).max(0).round(3))
    if not only:
        while len(blob) % 4: blob.append(0)
        import struct
        j["buffers"] = [{"byteLength": len(blob)}]; t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
        open(os.path.join(OUT, "worn.glb"), "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)
        json.dump({"round": ROUND, "high": HIGH, "room": room}, open(os.path.join(OUT, "worn.json"), "w"), indent=0)
        print("written", len(blob) // 1024, "KB")
