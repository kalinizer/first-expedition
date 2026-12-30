"""The workbench under tools/world/pieces.py, run inside Blender. A piece is a list of simple solids; this file bevels them, lays
their texture out in metres, gives rounded edges their normals, and bakes what a corner hides from the sky into the vertex colour.

Axes are the game's: x right, y up, z towards the camera, metres. Colour: r = occlusion, g = edge wear, b = glow, a = sway.
"""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

GRAIN = {"beam", "beam_dark", "planks", "planks_dark", "polished", "log", "bark", "nailed", "shaft", "shingle", "thatch"}      # the picture runs along the long side
PIECES = {}
PLAIN = False                                # the second set of models: the same shapes and surfaces, fewer corners


def piece(f):
    PIECES[f.__name__] = f
    return f


class Forge:
    def __init__(self, name, seed=1):
        self.name, self.r = name, random.Random(name + str(seed))
        self.solids = []                    # (verts, [(face, normals per corner, mat, wear, uv per corner, sway per corner)])

    # ---- the one place where a bmesh becomes part of the piece
    def add(self, bm, mat, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.0, seg=1, smooth=None, uvs=None, sway=None, glow=0.0, along=None):
        if PLAIN: bevel = 0
        if bevel > 0:
            keep = bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .5] , offset=bevel, segments=seg, affect='EDGES', profile=.5)
            worn = set(keep["faces"])
        else:
            worn = set()
        bm.normal_update()
        big = {}
        for v in bm.verts:                  # a rounded edge takes the normals of the flats beside it
            fs = [f for f in v.link_faces if f not in worn] or list(v.link_faces)
            big[v] = max(fs, key=lambda f: f.calc_area()).normal.copy() if fs else Vector((0, 1, 0))
        size = [max(v.co[i] for v in bm.verts) - min(v.co[i] for v in bm.verts) for i in range(3)]
        long = along if along is not None else size.index(max(size))
        m = Matrix.Translation(Vector(at)) @ Euler([math.radians(a) for a in rot], 'XYZ').to_matrix().to_4x4()
        n3 = m.to_3x3()
        shift = (self.r.random() * 7, self.r.random() * 7)
        out = []
        cos_smooth = math.cos(math.radians(smooth)) if smooth else 2
        layer = bm.loops.layers.uv.active
        for f in bm.faces:
            ns, uv = [], []
            for l in f.loops:
                v = l.vert
                if smooth:
                    s = Vector((0, 0, 0))
                    for g in v.link_faces:
                        if g.normal.dot(f.normal) >= cos_smooth: s += g.normal * g.calc_area()
                    n = s.normalized() if s.length > 0 else f.normal
                elif bevel > 0:
                    n = big[v] if f in worn else f.normal
                else:
                    n = f.normal
                ns.append((n3 @ n).normalized())
                if uvs is not None:
                    uv.append(uvs(v.co, f.normal))
                elif layer is not None:
                    uv.append(tuple(l[layer].uv))
                else:
                    uv.append(self.lay(v.co, f.normal, long if mat in GRAIN else None, shift))
            out.append(([m @ l.vert.co for l in f.loops], ns, mat, 1.0 if f in worn else 0.0, uv, [sway(l.vert.co) if sway else 0.0 for l in f.loops], glow))
        self.solids.append(out)
        bm.free()
        return self

    @staticmethod
    def lay(p, n, long, shift):
        a = [abs(c) for c in n]; k = a.index(max(a))
        u, v = [(p.z, p.y), (p.x, p.z), (p.x, p.y)][k]
        if long is not None and k != long:
            v = p[long]; u = p[3 - k - long]
        return (u + shift[0], -v + shift[1])

    # ---- solids
    def box(self, size, at=(0, 0, 0), mat="ashlar", rot=(0, 0, 0), bevel=.02, jitter=0.0, taper=1.0, seg=1, glow=0.0, along=None):
        """at is the middle of the bottom. taper narrows the top."""
        bm = bmesh.new(); x, y, z = size[0] / 2, size[1], size[2] / 2
        vs = [bm.verts.new((sx * x * t, h, sz * z * t)) for h, t in ((0, 1), (y, taper)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for q in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): bm.faces.new([vs[i] for i in q])
        for v in vs: v.co += Vector([self.r.uniform(-jitter, jitter) for _ in range(3)])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self.add(bm, mat, at, rot, min(bevel, min(size) * .32), seg, glow=glow, along=along)

    def beam(self, a, b, w, d=None, mat="beam", bevel=.025, rough=.008):
        """A timber from a to b, a little crooked."""
        a, b = Vector(a), Vector(b); l = (b - a).length; d = d or w
        bm = bmesh.new(); n = 1 if l < 1.2 or PLAIN else 2 if l < 3 else 3; rows = []
        for i in range(n + 1):
            o = Vector((self.r.uniform(-rough, rough), 0, self.r.uniform(-rough, rough))) if 0 < i < n else Vector()
            rows.append([bm.verts.new(Vector((sx * w / 2, l * i / n, sz * d / 2)) + o) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        for i in range(n):
            for j in range(4): bm.faces.new([rows[i][j], rows[i + 1][j], rows[i + 1][(j + 1) % 4], rows[i][(j + 1) % 4]])
        bm.faces.new(rows[0]); bm.faces.new(rows[-1][::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        q = Vector((0, 1, 0)).rotation_difference((b - a).normalized()).to_euler('XYZ')
        return self.add(bm, mat, a, [math.degrees(c) for c in q], min(bevel, w * .25, d * .25), along=1)

    def lathe(self, rows, at=(0, 0, 0), mat="metal", sides=12, rot=(0, 0, 0), smooth=40, glow=0.0, wobble=0.0):
        """rows: (radius, height) from the bottom up."""
        if PLAIN: sides = sides if sides <= 5 else max(6, sides // 2); smooth = 75 if smooth else smooth
        bm = bmesh.new(); rings = []
        for r, y in rows:
            rings.append([bm.verts.new((math.sin(math.tau * i / sides) * r * (1 + self.r.uniform(-wobble, wobble)), y, math.cos(math.tau * i / sides) * r * (1 + self.r.uniform(-wobble, wobble)))) for i in range(sides)] if r > 1e-4 else [bm.verts.new((0, y, 0))])
        for a, b in zip(rings, rings[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
                q = [v for n, v in enumerate(q) if v not in q[:n]]
                if len(q) > 2: bm.faces.new(q)
        for r in (rings[0][::-1], rings[-1]):
            if len(r) > 2: bm.faces.new(r)
        layer = bm.loops.layers.uv.new(); top = max(r for r, _ in rows); s = self.r.random() * 5
        for f in bm.faces:
            flat = len(f.verts) > 4 or len(set(round(v.co.y, 4) for v in f.verts)) == 1
            an = [math.atan2(l.vert.co.x, l.vert.co.z) for l in f.loops]
            if max(an) - min(an) > math.pi: an = [a + math.tau if a < 0 else a for a in an]
            for l, a in zip(f.loops, an): l[layer].uv = (l.vert.co.x + s, l.vert.co.z + s) if flat else (a * top + s, -l.vert.co.y - l.vert.co.xz.length * .5)
        return self.add(bm, mat, at, rot, 0, smooth=smooth, glow=glow)

    def rock(self, size, at=(0, 0, 0), mat="rock", flat=.55, detail=2):
        if PLAIN: detail = 1
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1)
        ds = [(Vector([self.r.gauss(0, 1) for _ in range(3)]).normalized(), self.r.uniform(.62, .9)) for _ in range(11)]
        for v in bm.verts:                  # cut by planes, so that it breaks like stone
            d = v.co.normalized(); k = min([1.0] + [c / max(d.dot(n), .01) for n, c in ds if d.dot(n) > 0]); v.co = Vector((d.x * size, d.y * size * flat, d.z * size)) * k
        for v in bm.verts: v.co.y = max(v.co.y, -size * .12)
        return self.add(bm, mat, at, (0, self.r.uniform(0, 360), 0), 0, smooth=28)

    def cloth(self, w, h, at, mat="banner", folds=3, deep=.05, n=(8, 8), picture=True, free=1.0, rot=(0, 0, 0)):
        """Hangs from its top edge."""
        if PLAIN: n = (4, 3)
        bm = bmesh.new(); g = [[bm.verts.new((w * (i / n[0] - .5) * (1 - .05 * j / n[1]), -h * j / n[1], math.sin(i / n[0] * math.tau * folds + j * .25) * deep * (j / n[1]) ** .7)) for i in range(n[0] + 1)] for j in range(n[1] + 1)]
        for j in range(n[1]):
            for i in range(n[0]): bm.faces.new([g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]])
        return self.add(bm, mat, at, rot, 0, smooth=80, uvs=(lambda p, _: (min(1, max(0, p.x / w + .5)), min(1, max(0, -p.y / h)))) if picture else (lambda p, _: (p.x, -p.y)), sway=lambda p: free * -p.y / h)

    def blob(self, size, at, mat, detail=2, rough=.12, squash=1.0, sway=0.0):
        """Sacks and heaps."""
        if PLAIN: detail = 1
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1); w = [(Vector([self.r.gauss(0, 1) for _ in range(3)]), self.r.uniform(0, 6)) for _ in range(4)]
        for v in bm.verts:
            k = 1 + rough * sum(math.sin(v.co.dot(d) * 2 + p) for d, p in w) / 2; v.co = Vector((v.co.x * size[0], v.co.y * size[1] * squash, v.co.z * size[2])) * k
        return self.add(bm, mat, at, (0, 0, 0), 0, smooth=80, sway=(lambda p: sway) if sway else None)

    def put(self, other, at=(0, 0, 0), yaw=0.0, scale=1.0):
        """Another piece inside this one."""
        f = Forge(self.name + other + str(len(self.solids))); PIECES[other](f); m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.radians(yaw), 4, 'Y') @ Matrix.Scale(scale, 4); n3 = Matrix.Rotation(math.radians(yaw), 3, 'Y')
        for s in f.solids: self.solids.append([([m @ v for v in q[0]], [n3 @ n for n in q[1]], *q[2:]) for q in s])
        return self

    # ---- out
    def bake(self, rays=20, reach=.9, ground=True):
        verts, faces, info = [], [], []
        for s in self.solids:
            for co, ns, mat, wear, uv, sway, glow in s:
                faces.append(range(len(verts), len(verts) + len(co))); verts += co; info.append((ns, mat, wear, uv, sway, glow))
        bv = list(verts); bf = [list(f) for f in faces]
        if ground: bf.append(list(range(len(bv), len(bv) + 4))); bv += [Vector(p) for p in ((-9, -.002, -9), (-9, -.002, 9), (9, -.002, 9), (9, -.002, -9))]
        tree = BVHTree.FromPolygons(bv, bf); r = random.Random(4); dirs = []
        for i in range(rays):
            u, a = (i + .5) / rays, i * 2.39996; k = math.sqrt(u); dirs.append((k * math.cos(a), k * math.sin(a), math.sqrt(1 - u)))
        known = {}
        def shade(p, n):
            key = (round(p.x, 3), round(p.y, 3), round(p.z, 3), round(n.x, 1), round(n.y, 1), round(n.z, 1))
            if key not in known:
                t = n.orthogonal().normalized(); b = n.cross(t); hit = 0.0
                for d in dirs:
                    w = t * d[0] + b * d[1] + n * d[2]; got = tree.ray_cast(p + n * .012 + w * .004, w, reach)
                    if got[0] is not None: hit += 1 - .6 * got[3] / reach
                known[key] = max(.12, 1 - hit / rays * 1.05)
            return known[key]
        me = bpy.data.meshes.new(self.name); me.from_pydata([(v.x, -v.z, v.y) for v in verts], [], [list(f) for f in faces])
        mats = []
        for i in info:
            if i[1] not in mats: mats.append(i[1])
        for m in mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        uvl = me.uv_layers.new(name="UVMap"); col = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER'); nor = []
        for p, f, (ns, mat, wear, uv, sway, glow) in zip(me.polygons, faces, info):
            p.material_index = mats.index(mat); p.use_smooth = True
            for l, n, t, w, vi in zip(p.loop_indices, ns, uv, sway, f):
                uvl.data[l].uv = (t[0], 1 - t[1]); col.data[l].color = (shade(verts[vi], n), wear, glow, w); nor.append((n.x, -n.z, n.y))
        me.normals_split_custom_set(nor); me.color_attributes.active_color = col
        o = bpy.data.objects.new(self.name, me); bpy.context.scene.collection.objects.link(o)
        return sum(len(p.vertices) - 2 for p in me.polygons)
