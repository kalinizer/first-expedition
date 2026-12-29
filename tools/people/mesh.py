"""Building blocks for parts. A part is a mesh drawn around the middle head, then fastened to it."""
import numpy as np


class Part:
    def __init__(self, kind, name, slot, points, tris, uv=None, line=1.0, only=None, rigid=False, held=None):
        """slot: which colour it takes. uv: x along hair and trims, y a shade from 0 dark to 1 light, and for hair a third: across a lock from 0 to 1,
        below 0 the number of a comb line on a cap, GROWN for a short beard. The shader cuts strands with it. line: how thick the ink around it is.
        only: which base points it may hold on to (a mask), all skin if None. rigid: one hold for the whole part, so it moves as one piece.
        held: where each point takes its hold, if not where it is itself."""
        self.held = held
        self.kind, self.name, self.slot, self.line, self.only, self.rigid = kind, name, slot, line, only, rigid
        self.points, self.tris = np.asarray(points, float), np.asarray(tris, int)
        self.uv = three(np.asarray(uv, float) if uv is not None else np.tile([0.0, 0.5], (len(self.points), 1)))

    def fasten(self, head, skin):
        ids = np.unique(skin)
        if self.only is not None: ids = ids[self.only[ids]]
        at = np.tile(self.points.mean(0), (len(self.points), 1)) if self.rigid else self.points if self.held is None else self.held
        self.to, self.hold = np.zeros((len(at), 3), int), np.zeros((len(at), 3))
        near = head[ids]; far = (near ** 2).sum(1)[None]
        for i in range(0, len(at), 400):
            d = np.sqrt(np.maximum(0, (at[i:i + 400] ** 2).sum(1)[:, None] + far - 2 * at[i:i + 400] @ near.T))
            k = np.argpartition(d, 3, axis=1)[:, :3]; k = np.take_along_axis(k, np.argsort(np.take_along_axis(d, k, 1), axis=1), 1); w = 1 / (np.take_along_axis(d, k, 1) + .02)
            self.to[i:i + 400], self.hold[i:i + 400] = ids[k], w / w.sum(1, keepdims=True)
        self.off = self.points - (head[self.to] * self.hold[..., None]).sum(1)


GROWN, BROW, NONE = -1000.0, -700.0, -500.0


def three(uv):
    return uv if uv.shape[1] == 3 else np.concatenate([uv, np.full((len(uv), 1), NONE)], 1)


def join(pieces):
    p, t, u, n = [], [], [], 0
    for a, b, c in pieces:
        p.append(a); t.append(np.asarray(b) + n); u.append(three(np.asarray(c, float))); n += len(a)
    return np.concatenate(p), np.concatenate(t), np.concatenate(u)


def grid(rows, cols, loop=False, flip=False):
    """Triangles between rows of points. They must go round so that the surface faces out: a part inside-out is painted as if seen from behind and its line grows inward."""
    t = []
    for i in range(rows - 1):
        for j in range(cols if loop else cols - 1):
            a, b, c, d = i * cols + j, i * cols + (j + 1) % cols, (i + 1) * cols + j, (i + 1) * cols + (j + 1) % cols
            t += [[a, c, b], [b, c, d]] if flip else [[a, b, c], [b, d, c]]
    return np.array(t)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def ribbon(path, out, width):
    """A flat strip lying on a surface: for lids, lips, brows, trims. width may differ along it."""
    path, out = np.asarray(path, float), unit(np.asarray(out, float))
    way = unit(np.gradient(path, axis=0)); side = unit(np.cross(out, way)); w = np.broadcast_to(np.asarray(width, float), (len(path),))[:, None]
    p = np.stack([path + side * w / 2, path - side * w / 2], 1).reshape(-1, 3)
    return p, grid(len(path), 2), np.stack([np.repeat(np.linspace(0, 1, len(path)), 2), np.full(len(p), .5)], 1)


def lock(path, out, width, thick, shade=0.5):
    """One lock of hair: broad and flat, hardly ridged. It ends blunt here; the shader cuts the end into pointed strands."""
    path, out = np.asarray(path, float), np.asarray(out, float); n = len(path); s = np.linspace(0, 1, n)
    way = unit(np.gradient(path, axis=0)); side = unit(np.cross(way, out)); up = unit(np.cross(side, way))
    w = (width * np.minimum(1, .22 + 3.2 * s) * (1 - .45 * s ** 2.5))[:, None]; h = (thick * np.sqrt(np.clip(1 - s ** 3, 0, 1)))[:, None]
    ring = [path + side * w / 2, path + side * w * .16 + up * h, path - side * w * .20 + up * h * .92, path - side * w / 2, path - up * h * .35]
    p = np.stack(ring, 1).reshape(-1, 3)
    u = np.stack([np.repeat(s, 5), np.full(len(p), shade), np.tile([0, .34, .70, 1, .5], n)], 1)
    return p, grid(n, 5, loop=True, flip=True), u


def tube(path, r, sides=10, squash=1.0, up=(0, 1, 0), shade=.5):
    path = np.asarray(path, float); r = np.broadcast_to(np.asarray(r, float), (len(path),))
    way = unit(np.gradient(path, axis=0)); a = unit(np.cross(way, np.broadcast_to(np.asarray(up, float), way.shape))); b = unit(np.cross(a, way))
    k = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    p = path[:, None] + r[:, None, None] * (np.cos(k)[None, :, None] * a[:, None] + np.sin(k)[None, :, None] * squash * b[:, None])
    return p.reshape(-1, 3), grid(len(path), sides, loop=True, flip=True), np.stack([np.repeat(np.linspace(0, 1, len(path)), sides), np.full(p.size // 3, shade)], 1)


def ball(at, r, rows=8, cols=14, shade=.5):
    a, b = np.linspace(0, np.pi, rows), np.linspace(0, 2 * np.pi, cols, endpoint=False)
    p = np.stack([np.outer(np.sin(a), np.cos(b)), np.outer(np.cos(a), np.ones(cols)), np.outer(np.sin(a), np.sin(b))], -1) * np.asarray(r) + np.asarray(at)
    return p.reshape(-1, 3), grid(rows, cols, loop=True), np.tile([.5, shade], (rows * cols, 1))


def clip(p, t, f, *more):
    """The part of a surface where f is above nothing, cut clean and not along the triangles. Also cuts per-point values given in more."""
    p, f = list(map(np.array, p)), list(f); more = [list(m) for m in more]; out, seen = [], {}
    def cut(a, b):
        k = (min(a, b), max(a, b))
        if k not in seen:
            s = f[a] / (f[a] - f[b]); seen[k] = len(p); p.append(p[a] + (p[b] - p[a]) * s); f.append(0.0)
            for m in more: m.append(m[a] + (m[b] - m[a]) * s)
        return seen[k]
    edge = []
    for tri in t:
        ins = [f[i] > 0 for i in tri]
        if all(ins): out.append(list(tri)); continue
        if not any(ins): continue
        poly, new = [], []
        for i in range(3):
            a, b = tri[i], tri[(i + 1) % 3]
            if f[a] > 0: poly.append(a)
            if (f[a] > 0) != (f[b] > 0): c = cut(a, b); poly.append(c); new.append(c)
        for i in range(1, len(poly) - 1): out.append([poly[0], poly[i], poly[i + 1]])
        if len(new) == 2: edge.append(new)
    used = np.unique(np.array(out)); at = np.full(len(p), -1); at[used] = np.arange(len(used))
    return np.array(p)[used], at[np.array(out)], at[np.array(edge)] if edge else np.zeros((0, 2), int), *[np.array(m)[used] for m in more]
