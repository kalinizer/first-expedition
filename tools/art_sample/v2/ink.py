"""Curved shapes at pixel size. A path is a list of (x, y) points, smooth by default, (x, y, 1) for a corner.
A part is one base tone with smaller tone shapes clipped to it, and an edge only where asked for."""
import numpy as np
from PIL import Image, ImageDraw
SS = 8


def curve(pts, closed=True, n=10):
    P = [np.array(p[:2], float) for p in pts]
    C = [len(p) > 2 for p in pts]
    k = len(P)
    out = []
    for i in range(k if closed else k - 1):
        a, b = P[i], P[(i + 1) % k]
        prev = P[(i - 1) % k] if closed or i > 0 else a
        nxt = P[(i + 2) % k] if closed or i + 2 < k else b
        ta = (b - a) * .5 if C[i] else (b - prev) * .5
        tb = (b - a) * .5 if C[(i + 1) % k] else (nxt - a) * .5
        for t in np.linspace(0, 1, n, endpoint=False):
            h = (2*t**3 - 3*t**2 + 1, t**3 - 2*t**2 + t, -2*t**3 + 3*t**2, t**3 - t**2)
            out.append(tuple(h[0]*a + h[1]*ta + h[2]*b + h[3]*tb))
    if not closed:
        out.append(tuple(P[-1]))
    return out


def rgb(h):
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)


class Sheet:
    def __init__(self, w, h, brush=1):
        self.brush = brush               # how thick line() draws
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.uint8)
        self.move = None                 # bends every shape and line of a frame
        self.keep = np.zeros((h, w), bool)

    def mask(self, pts, move=None):
        c = curve(pts)
        move = move or self.move
        if move:
            c = [move(x, y) for x, y in c]
        # only the box around the shape is drawn large
        x0, y0 = (max(0, int(min(v)) - 1) for v in zip(*c))
        x1, y1 = (min(m, int(max(v)) + 2) for v, m in zip(zip(*c), (self.w, self.h)))
        out = np.zeros((self.h, self.w), bool)
        if x1 <= x0 or y1 <= y0:
            return out
        im = Image.new("L", ((x1 - x0) * SS, (y1 - y0) * SS))
        ImageDraw.Draw(im).polygon([((x - x0) * SS, (y - y0) * SS) for x, y in c], fill=255)
        a = np.asarray(im, float).reshape(y1 - y0, SS, x1 - x0, SS).mean((1, 3))
        out[y0:y1, x0:x1] = a > 118
        return out

    def part(self, pts, base, tones=(), edge=None, sides="all", move=None):
        m = self.mask(pts, move)
        self.px[m] = rgb(base)
        for t, p in tones:
            self.px[self.mask(p, move) & m] = rgb(t)
        if edge:
            p = np.pad(m, 1)
            near = {"l": ~p[1:-1, :-2], "r": ~p[1:-1, 2:], "u": ~p[:-2, 1:-1], "d": ~p[2:, 1:-1]}
            rim = np.zeros_like(m)
            for s in ("lrud" if sides == "all" else sides):
                rim |= near[s]
            self.px[rim & m] = rgb(edge)
        return m

    def line(self, pts, col, clip=None, move=None):
        c = curve(pts, False, 24 * self.brush)
        move = move or self.move
        for x, y in c:
            if move:
                x, y = move(x, y)
            x, y = int(x), int(y)
            for u in range(x, x + self.brush):
                for v in range(y, y + self.brush):
                    if 0 <= u < self.w and 0 <= v < self.h and (clip is None or clip[v, u]):
                        self.px[v, u] = rgb(col)

    def stamp(self, x, y, rows, pal):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch in pal and 0 <= y+j < self.h and 0 <= x+i < self.w:
                    self.px[y+j, x+i] = rgb(pal[ch])
                    self.keep[y+j, x+i] = True

    def tidy(self):
        """A pixel that touches nothing of its own colour takes the commonest colour around it."""
        old = self.px.copy()
        pad = np.pad(old, ((1, 1), (1, 1), (0, 0)))
        lone = ~self.keep
        for j in (0, 1, 2):
            for i in (0, 1, 2):
                if (i, j) != (1, 1):
                    lone &= (pad[j:j + self.h, i:i + self.w] != old).any(2)
        lone[[0, -1]] = lone[:, [0, -1]] = False
        for y, x in zip(*np.nonzero(lone)):
            near = [tuple(old[y+j, x+i]) for j in (-1, 0, 1) for i in (-1, 0, 1) if i or j]
            self.px[y, x] = max(set(near), key=near.count)

    def image(self):
        self.tidy()
        return Image.fromarray(self.px)
