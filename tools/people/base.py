"""The MakeHuman base mesh (CC0) as numpy arrays: points, faces, shape files, and rays against the head. Units are decimetres, y up, z out of the face."""
import gzip, os
import numpy as np

DATA = os.environ.get("MPFB_DATA", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../devtools/mpfb/user/extensions/user_default/mpfb/data"))
MIDDLE = np.array([0.0, 7.45, 0.30])          # inside the skull; every hair starts by looking out from here


def load():
    points, faces, group = [], {}, None
    with open(os.path.join(DATA, "3dobjs/base.obj")) as f:
        for l in f:
            if l.startswith("v "): points.append([float(x) for x in l.split()[1:4]])
            elif l.startswith("g "): group = l.split()[1]
            elif l.startswith("f "): faces.setdefault(group, []).append([int(x.split("/")[0]) - 1 for x in l.split()[1:]])
    return np.array(points), faces


def target(name, count):
    """One shape file: how far every point moves."""
    kept = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".cache", name.replace("/", "_") + ".npy")
    if os.path.exists(kept): return np.load(kept).astype(float)
    d = np.zeros((count, 3))
    with gzip.open(os.path.join(DATA, "targets", name + ".target.gz"), "rt") as f:
        for l in f:
            p = l.split()
            if len(p) == 4 and p[0].isdigit(): d[int(p[0])] = [float(x) for x in p[1:]]
    os.makedirs(os.path.dirname(kept), exist_ok=True); np.save(kept, d.astype(np.float32))
    return d


def triangles(quads):
    out = []
    for q in quads:
        out.append([q[0], q[1], q[2]])
        if len(q) == 4: out.append([q[0], q[2], q[3]])
    return np.array(out)


def normals(p, t):
    n = np.zeros_like(p)
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    for k in range(3): np.add.at(n, t[:, k], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


class Rays:
    def __init__(self, p, t):
        self.a, self.u, self.v = p[t[:, 0]], p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]

    def cast(self, start, way, far=True):
        """Distance along each ray to the last surface (or the first), nan where there is none."""
        start, way = np.atleast_2d(start).astype(float), np.atleast_2d(way).astype(float)
        start = np.broadcast_to(start, way.shape)
        out = np.full(len(way), np.nan)
        for i in range(0, len(way), 256):
            o, d = start[i:i + 256, None], way[i:i + 256, None]
            h = np.cross(d, self.v[None]); det = (self.u[None] * h).sum(-1)
            det = np.where(np.abs(det) < 1e-12, np.nan, det)
            s = o - self.a[None]; b = (s * h).sum(-1) / det
            q = np.cross(s, self.u[None]); c = (d * q).sum(-1) / det; t = (self.v[None] * q).sum(-1) / det
            t = np.where((b >= -1e-9) & (c >= -1e-9) & (b + c <= 1 + 1e-9) & (t > 1e-6), t, np.nan)
            ok = ~np.isnan(t).all(axis=1); r = np.full(len(t), np.nan)
            if ok.any(): r[ok] = np.nanmax(t[ok], axis=1) if far else np.nanmin(t[ok], axis=1)
            out[i:i + 256] = r
        return out
