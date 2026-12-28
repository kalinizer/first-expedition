"""A tiny raster canvas for pixel art: shapes in, clean palette clusters out.

Tones are two characters, ramp and level: S skin, H hair, C cloth, T trim, M metal, W wood and leather, G glow.
Level 0 is the deep shade, 2 the local colour, 4 the highlight. K is the outline colour. X0 blood, X1 fresh blood,
X2 dirt, X3 white.
"""
import math
import numpy as np

SLOT = {"S": (1, 2, 3), "H": (4, 5, 6), "C": (7, 8, 9)}
TONES = {"K": (0, 8), "K1": (0, 4), "X0": (0, 11), "X1": (0, 12), "X2": (0, 13), "X3": (0, 15)}
for r, (a, b, c) in SLOT.items():
    TONES.update({r + "0": (a, 5), r + "1": (a, 9), r + "2": (b, 8), r + "3": (c, 8), r + "4": (c, 11)})
TONES.update({"T0": (10, 5), "T1": (10, 8), "T2": (11, 5), "T3": (11, 7), "T4": (11, 9)})
TONES.update({"P0": (10, 5), "P1": (10, 9), "P2": (10, 12), "P3": (10, 14)})      # trousers: the dark trim, lifted
TONES.update({"M0": (12, 5), "M1": (12, 8), "M2": (13, 5), "M3": (13, 8), "M4": (13, 12)})
TONES.update({"W0": (14, 4), "W1": (14, 6), "W2": (14, 8), "W3": (14, 10), "W4": (14, 13)})
TONES.update({"G0": (15, 4), "G1": (15, 6), "G2": (15, 8), "G3": (15, 10), "G4": (15, 13)})
LIGHT = (-0.50, -0.86)


def smooth(pts, n=6):
    """Closed Catmull-Rom curve through the points."""
    out = []
    k = len(pts)
    for i in range(k):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % k], pts[(i + 2) % k]
        for j in range(n):
            t = j / n
            out.append(tuple(0.5 * (2 * p1[a] + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t
                                    + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t ** 3) for a in (0, 1)))
    return out


class Canvas:
    def __init__(self, size, rot=0.0, pivot=(0, 0), shift=(0, 0), scale=1.0):
        self.n = size
        self.slot = np.full((size, size), -1, np.int8)
        self.shade = np.full((size, size), 8, np.int8)
        self.part = np.zeros((size, size), np.int16)
        self.lock = np.zeros((size, size), bool)
        self.ids = 0
        self.rot, self.pivot, self.shift, self.scale = rot, pivot, shift, scale
        self.local = lambda x, y: (x, y)

    # -- transforms
    def at(self, fn):
        self.local = fn
        return self

    def go(self, x, y):
        x, y = self.local(x, y)
        if self.rot:
            c, s = math.cos(self.rot), math.sin(self.rot)
            dx, dy = x - self.pivot[0], y - self.pivot[1]
            x, y = self.pivot[0] + dx * c - dy * s, self.pivot[1] + dx * s + dy * c
        return (x + self.shift[0]) * self.scale, (y + self.shift[1]) * self.scale

    # -- masks
    def _mask(self, pts):
        a = np.array(pts, float)
        x0, y0 = np.maximum(np.floor(a.min(0)).astype(int) - 1, 0)
        x1, y1 = np.minimum(np.ceil(a.max(0)).astype(int) + 2, self.n)
        if x1 <= x0 or y1 <= y0:
            return None
        ys, xs = np.mgrid[y0:y1, x0:x1] + 0.5
        inside = np.zeros(xs.shape, bool)
        bx, by = a[:, 0], a[:, 1]
        ax, ay = np.roll(bx, 1), np.roll(by, 1)
        for i in range(len(a)):
            if ay[i] == by[i]:
                continue
            inside ^= ((ay[i] > ys) != (by[i] > ys)) & (xs < (bx[i] - ax[i]) * (ys - ay[i]) / (by[i] - ay[i]) + ax[i])
        return (slice(y0, y1), slice(x0, x1)), inside

    def _new(self):
        self.ids += 1
        return self.ids

    def _set(self, box, m, tone, pid, lock=False):
        s, h = TONES[tone]
        self.slot[box][m] = s
        self.shade[box][m] = h
        self.part[box][m] = pid
        self.lock[box][m] = lock

    # -- shapes
    def poly(self, pts, tone, round_=False, same=False, only=None, edge=None):
        """only: ramps this may paint over, so folds and light never spill off the garment."""
        p = [self.go(*q) for q in (smooth(pts) if round_ else pts)]
        r = self._mask(p)
        if r is None:
            return
        box, m = r
        if only is not None:
            ok = np.zeros(m.shape, bool)
            for ch in only:
                for s in SLOT.get(ch, {"T": (10, 11), "P": (10,), "M": (12, 13), "W": (14,), "G": (15,), "K": (0,)}.get(ch, ())):
                    ok |= self.slot[box] == s
            m = m & ok
        if edge:
            self._edge(box, m, edge)
        if same or only is not None:
            pid = self.part[box][m]
            self._set(box, m, tone, 0)
            self.part[box][m] = pid
        else:
            self._set(box, m, tone, self._new())

    def _edge(self, box, m, tone):
        g = np.zeros_like(m)
        g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
        g &= ~m & (self.slot[box] >= 0)
        self._set(box, g, tone, 0)

    def blob(self, pts, tone, **k):
        self.poly(pts, tone, round_=True, **k)

    def limb(self, x0, y0, x1, y1, r0, r1, ramp, levels=(1, 2, 3), edge=None):
        """A shaded cylinder: shade on the far side, light along the near one."""
        (ax, ay), (bx, by) = self.go(x0, y0), self.go(x1, y1)
        r0, r1 = r0 * self.scale, r1 * self.scale
        pad = max(r0, r1) + 1
        bx0, by0 = int(max(min(ax, bx) - pad, 0)), int(max(min(ay, by) - pad, 0))
        bx1, by1 = int(min(max(ax, bx) + pad + 1, self.n)), int(min(max(ay, by) + pad + 1, self.n))
        if bx1 <= bx0 or by1 <= by0:
            return
        box = (slice(by0, by1), slice(bx0, bx1))
        ys, xs = np.mgrid[by0:by1, bx0:bx1] + 0.5
        vx, vy = bx - ax, by - ay
        t = np.clip(((xs - ax) * vx + (ys - ay) * vy) / (vx * vx + vy * vy + 1e-9), 0, 1)
        r = r0 + (r1 - r0) * t
        nx, ny = (xs - ax - vx * t) / r, (ys - ay - vy * t) / r
        m = nx * nx + ny * ny <= 1.0
        tone = nx * LIGHT[0] + ny * LIGHT[1]
        if edge:
            self._edge(box, m, edge)
        pid = self._new()
        lo, mid, hi = (ramp + str(k) for k in levels)
        self._set(box, m, mid, pid)
        self._set(box, m & (tone < -0.35), lo, pid)
        self._set(box, m & (tone > 0.50), hi, pid)

    def line(self, x0, y0, x1, y1, tone, w=0.55, only=None):
        dx, dy = x1 - x0, y1 - y0
        d = math.hypot(dx, dy) or 1
        ox, oy = -dy / d * w, dx / d * w
        ex, ey = dx / d * w, dy / d * w
        self.poly([(x0 + ox - ex, y0 + oy - ey), (x1 + ox + ex, y1 + oy + ey), (x1 - ox + ex, y1 - oy + ey), (x0 - ox - ex, y0 - oy - ey)],
                  tone, only=only, same=only is not None)

    def pix(self, x, y, tone, w=1, h=1, only_on=False):
        """Exact pixels: x, y is the top left one."""
        for j in range(h):
            for i in range(w):
                px, py = self.go(x + i + 0.5, y + j + 0.5)
                px, py = int(math.floor(px)), int(math.floor(py))
                if 0 <= px < self.n and 0 <= py < self.n and (not only_on or self.slot[py, px] >= 0):
                    s, h_ = TONES[tone]
                    self.slot[py, px], self.shade[py, px], self.lock[py, px] = s, h_, True

    def pix2(self, x, y, tone):
        """One fine pixel, for faces. x, y are in the caller's own coordinates; a turned head fills a little more so no gaps show."""
        s, h = TONES[tone]
        for ox, oy in (((0.5, 0.5),) if not self.rot else ((0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75))):
            px, py = self.go(x + ox, y + oy)
            px, py = int(math.floor(px)), int(math.floor(py))
            if 0 <= px < self.n and 0 <= py < self.n:
                self.slot[py, px], self.shade[py, px], self.lock[py, px] = s, h, True

    def erase(self, x, y, r):
        x, y = self.go(x, y)
        ys, xs = np.mgrid[0:self.n, 0:self.n] + 0.5
        m = np.hypot(xs - x, ys - y) <= r * self.scale
        self.slot[m] = -1

    # -- finishing
    def whole(self, least=14):
        """Crumbs that lost touch with the rest go."""
        todo = set(zip(*np.nonzero(self.slot >= 0)))
        while todo:
            heap = [todo.pop()]
            piece = list(heap)
            while heap:
                y, x = heap.pop()
                for q in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1), (y + 1, x + 1), (y - 1, x - 1), (y + 1, x - 1), (y - 1, x + 1)):
                    if q in todo:
                        todo.discard(q); heap.append(q); piece.append(q)
            if len(piece) < least:
                for y, x in piece:
                    self.slot[y, x] = -1

    def tidy(self):
        """Lone pixels are noise, not detail."""
        s, h = self.slot, self.shade
        code = s.astype(int) * 16 + h
        n = self.n
        pad = np.pad(code, 1, constant_values=-999)
        near = np.stack([pad[0:n, 1:n + 1], pad[2:n + 2, 1:n + 1], pad[1:n + 1, 0:n], pad[1:n + 1, 2:n + 2]])
        alone = (s >= 0) & ~self.lock & ~(near == code).any(0)
        for y, x in zip(*np.nonzero(alone)):
            vals = [v for v in near[:, y, x] if v >= 0]
            best = max(set(vals), key=vals.count) if vals else None
            if best is not None and vals.count(best) >= 2:
                s[y, x], h[y, x] = best // 16, best % 16

    def outline(self):
        """A dark line all round. It takes a hint of the colour it borders, so skin and cloth do not look cut out of paper."""
        s = self.slot
        o = s >= 0
        n = self.n
        ring = ~o & self._grow(o)
        pad = np.pad(s, 1, constant_values=-1)
        below, right = pad[2:, 1:-1], pad[1:-1, 2:]          # the pixel under or right of the line is the lit side
        side = np.where(below >= 0, below, right)
        tone = np.zeros((n, n), np.int8), np.full((n, n), 8, np.int8)
        for at, slot in ((1, 1), (2, 1), (3, 1), (4, 4), (5, 4), (6, 4)):
            m = side == at
            tone[0][m], tone[1][m] = slot, 1
        s[ring], self.shade[ring] = tone[0][ring], tone[1][ring]

    @staticmethod
    def _grow(o):
        g = np.zeros_like(o)
        g[1:] |= o[:-1]; g[:-1] |= o[1:]; g[:, 1:] |= o[:, :-1]; g[:, :-1] |= o[:, 1:]
        return g

    def normals(self, reach=5):
        """Puffs every shape up from its edges, as Laigter does, and reads the slope."""
        full = np.full((self.n, self.n), 119, np.uint8)
        on = self.slot >= 0
        if not on.any():
            return full
        ys, xs = np.nonzero(on.any(1))[0], np.nonzero(on.any(0))[0]
        box = (slice(max(ys[0] - 2, 0), ys[-1] + 3), slice(max(xs[0] - 2, 0), xs[-1] + 3))
        full[box] = self._slopes(on[box], self.part[box], reach)
        return full

    def _slopes(self, o, part, reach):
        n, w = o.shape
        height = np.zeros((n, w))
        p = np.pad(part, 1, constant_values=-1)
        q = np.pad(o, 1)
        inner = o.copy()
        for sl in ((slice(0, n), slice(1, w + 1)), (slice(2, n + 2), slice(1, w + 1)), (slice(1, n + 1), slice(0, w)), (slice(1, n + 1), slice(2, w + 2))):
            inner &= q[sl] & (p[sl] == part)
        whole = o.copy()
        for k in range(reach):
            height += whole * 1.0 + inner * 0.8
            whole = whole & ~self._grow(~whole)
            inner = inner & ~self._grow(~inner)
        height = np.sqrt(height / (1.8 * reach))
        h = np.pad(height, 1)
        h = (h[1:-1, 1:-1] * 2 + h[:-2, 1:-1] + h[2:, 1:-1] + h[1:-1, :-2] + h[1:-1, 2:]) / 6
        h = np.pad(h, 1)
        nx = (h[1:-1, :-2] - h[1:-1, 2:]) * 1.7
        ny = (h[2:, 1:-1] - h[:-2, 1:-1]) * 1.7
        q4 = lambda v: np.clip(np.round((np.clip(v, -1, 1) * 0.5 + 0.5) * 15), 0, 15).astype(np.uint8)
        return q4(nx) * 16 + q4(ny)

    def pixels(self):
        o = self.slot >= 0
        out = np.zeros((self.n, self.n, 4), np.uint8)
        out[..., 0] = np.where(o, self.slot * 16 + 8, 0)
        out[..., 1] = np.where(o, self.shade * 16 + 8, 0)
        out[..., 2] = np.where(o, self.normals(), 0)
        out[..., 3] = o * 255
        return out
