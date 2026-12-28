"""A tiny 1x pixel canvas. Every shape is rasterised at final size, hard-edged, from hand-set coordinates.
Each material is (base, shade, light, line); "line" is the tinted dark outline of that material."""
from PIL import Image, ImageDraw
import numpy as np
import math


def hexrgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


class Canvas:
    def __init__(self, w, h, mats, off=(0, 0)):
        self.w, self.h, self.mats, self.off = w, h, mats, off
        self.rgb = np.zeros((h, w, 4), np.uint8)

    def col(self, mat, tone):
        return np.array(hexrgb(self.mats[mat][{"base": 0, "shade": 1, "light": 2, "line": 3}[tone]]), np.uint8)

    def mask(self, polys=(), caps=(), ells=()):
        """polys: point lists. caps: (p0, r0, p1, r1) tapered limbs. ells: (cx, cy, rx, ry)."""
        im = Image.new("L", (self.w, self.h), 0)
        d = ImageDraw.Draw(im)
        ox, oy = self.off

        def P(p):
            return (round(p[0] + ox), round(p[1] + oy))
        for pts in polys:
            d.polygon([P(p) for p in pts], fill=255, outline=255)
        for p0, r0, p1, r1 in caps:
            a = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
            nx, ny = -math.sin(a), math.cos(a)
            d.polygon([P((p0[0] + nx * r0, p0[1] + ny * r0)), P((p1[0] + nx * r1, p1[1] + ny * r1)),
                       P((p1[0] - nx * r1, p1[1] - ny * r1)), P((p0[0] - nx * r0, p0[1] - ny * r0))], fill=255)
            for (p, r) in ((p0, r0), (p1, r1)):
                d.ellipse([round(p[0] + ox - r), round(p[1] + oy - r), round(p[0] + ox + r), round(p[1] + oy + r)], fill=255)
        for cx, cy, rx, ry in ells:
            d.ellipse([round(cx + ox - rx), round(cy + oy - ry), round(cx + ox + rx), round(cy + oy + ry)], fill=255)
        return np.array(im) > 0

    def part(self, mat, polys=(), caps=(), ells=(), shade=(), light=(), lines=(), tone="base", sep=True):
        """One form: flat colour, hard shadow shapes and lit patches clipped to it, and a tinted line
        around it wherever it lies on top of something already drawn."""
        m = self.mask(polys, caps, ells)
        if sep:
            filled = self.rgb[..., 3] > 0
            grown = np.zeros_like(m)
            grown[1:] |= m[:-1]
            grown[:-1] |= m[1:]
            grown[:, 1:] |= m[:, :-1]
            grown[:, :-1] |= m[:, 1:]
            self.rgb[grown & ~m & filled] = self.col(mat, "line")
        self.rgb[m] = self.col(mat, tone)
        for shapes, t in ((shade, "shade"), (light, "light")):
            if shapes:
                self.rgb[self.mask(shapes) & m] = self.col(mat, t)
        for pts in lines:
            self.line(mat, pts, "line", clip=m)
        return m

    def line(self, mat, pts, tone="line", width=1, clip=None):
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).line([(round(p[0] + self.off[0]), round(p[1] + self.off[1])) for p in pts], fill=255, width=width)
        m = np.array(im) > 0
        if clip is not None:
            m &= clip
        self.rgb[m] = self.col(mat, tone)

    def stamp(self, grid, at, key, flip=False, rot=0):
        """Hand-placed pixels. '.' leaves what is there. key: char -> (mat, tone)."""
        rows = [r for r in grid.strip("\n").split("\n")]
        wide = max(len(r) for r in rows)
        a = np.zeros((len(rows), wide, 4), np.uint8)
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if ch != ".":
                    a[y, x] = self.col(*key[ch])
        if flip:
            a = a[:, ::-1]
        if rot:
            a = np.rot90(a, rot)
        x0, y0 = round(at[0] + self.off[0]), round(at[1] + self.off[1])
        for y in range(a.shape[0]):
            for x in range(a.shape[1]):
                if a[y, x, 3] and 0 <= y0 + y < self.h and 0 <= x0 + x < self.w:
                    self.rgb[y0 + y, x0 + x] = a[y, x]

    def finish(self):
        """The silhouette line: each empty pixel beside a filled one takes the darkest tint of that neighbour."""
        a = self.rgb[..., 3] > 0
        lines = {}
        for base, shade, light, line in self.mats.values():
            for c in (base, shade, light, line):
                lines.setdefault(hexrgb(c), hexrgb(line))
        out = self.rgb.copy()
        for y in range(self.h):
            for x in range(self.w):
                if a[y, x]:
                    continue
                for dy, dx in ((1, 0), (0, 1), (0, -1), (-1, 0)):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < self.h and 0 <= xx < self.w and a[yy, xx]:
                        out[y, x] = lines.get(tuple(int(v) for v in self.rgb[yy, xx]), hexrgb("140c18"))
                        break
        self.rgb = out
        return Image.fromarray(out, "RGBA")


def rot(p, deg, about=(0, 0)):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    x, y = p[0] - about[0], p[1] - about[1]
    return (about[0] + x * c - y * s, about[1] + x * s + y * c)


def add(a, b):
    return (a[0] + b[0], a[1] + b[1])


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
