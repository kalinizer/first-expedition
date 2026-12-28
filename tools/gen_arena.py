#!/usr/bin/env python3
"""Draws what only the Tower needs: the noise that frays the borders on the ground, and the small upright things
that stand on it (grass, reeds, bones, arrows, crows). Needs numpy + Pillow.
    python3 tools/gen_arena.py
"""
from pathlib import Path
import math
import sys
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_world as gw

OUT = Path(__file__).resolve().parent.parent / "assets"
S = 32          # one cell, 25 pixels to the metre
COLS = 8


def rgb(h, a=255):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def value_noise(n, cells, seed, octaves):
    r = np.random.default_rng(seed); out = np.zeros((n, n)); amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = cells * 2 ** o; g = r.random((c, c)); t = np.arange(n) / n * c
        i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f)
        a, b = g[np.ix_(i % c, i % c)], g[np.ix_(i % c, (i + 1) % c)]
        d, e = g[np.ix_((i + 1) % c, i % c)], g[np.ix_((i + 1) % c, (i + 1) % c)]
        out += amp * ((a * (1 - f) + b * f) * (1 - f[:, None]) + (d * (1 - f) + e * f) * f[:, None]); tot += amp; amp *= 0.55
    out /= tot
    return (out - out.min()) / (out.max() - out.min())


class Cell:
    def __init__(self):
        self.p = np.zeros((S, S, 4), np.uint8)

    def dot(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < S and 0 <= y < S:
            self.p[y, x] = rgb(c)

    def line(self, x0, y0, x1, y1, c, w=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1)) * 2
        for i in range(n + 1):
            for k in range(w):
                self.dot(x0 + (x1 - x0) * i / n + k, y0 + (y1 - y0) * i / n, c)

    def blade(self, x, h, lean, dark, light, base=S - 1):
        """A leaf that bends as it rises: dark at the foot, light at the tip."""
        for i in range(h):
            k = i / max(1, h - 1); xx = x + lean * k * k
            c = dark if k < 0.35 else light[0] if k < 0.75 else light[1]
            self.dot(xx, base - i, c)
            if k < 0.45:
                self.dot(xx + 1, base - i, dark)

    def blob(self, cx, cy, rx, ry, tones):
        for y in range(S):
            for x in range(S):
                d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                if d <= 1:
                    v = -(x - cx) / rx * 0.5 - (y - cy) / ry * 0.9
                    self.p[y, x] = rgb(tones[0] if v < -0.35 else tones[1] if v < 0.4 else tones[2])

    def outline(self, c="1a1420"):
        a = self.p[..., 3] > 0; o = np.zeros_like(a)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            o |= np.roll(np.roll(a, dx, 1), dy, 0)
        o[0, :] = False                          # roll wraps round
        self.p[o & ~a] = rgb(c)
        return self


def tuft(seed, dark, light, n, tall, spread=9, flower=None):
    r = np.random.default_rng(seed); c = Cell()
    for i in range(n):
        x = 15.5 + r.uniform(-spread, spread) * 0.6; h = int(r.integers(tall // 2, tall + 1))
        c.blade(x, h, (x - 15.5) * 0.5 + r.uniform(-2, 2), dark, light)
        if flower and i % 3 == 0:
            tx = x + (x - 15.5) * 0.5; ty = S - 1 - h
            for d in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)):
                c.dot(tx + d[0], ty + d[1], flower if d != (0, 0) else "f3e3a0")
    return c


def reeds(seed):
    r = np.random.default_rng(seed); c = Cell()
    for i in range(7):
        x = 8 + i * 2.6 + r.uniform(-1, 1); h = int(r.integers(17, 27))
        c.blade(x, h, r.uniform(-3, 3), "4b5230", ("7c7f45", "a39d5c"))
        if i % 2 == 0:
            for k in range(5):
                c.dot(x, S - h + k, "6b4630"); c.dot(x + 1, S - h + k, "4d3222")
    return c


def fern(seed):
    c = Cell()
    for s in (-1, 1):
        for a in (0.35, 0.8, 1.2):
            for i in range(13):
                x = 15.5 + s * math.cos(a) * i; y = 31 - math.sin(a) * i * 1.15 + (i / 13) ** 2 * 6
                c.dot(x, y, "3f6a3c")
                c.dot(x, y - 1, "5f8c4a"); c.dot(x, y + 1, "2e4c31")
    return c


def stones(seed):
    r = np.random.default_rng(seed); c = Cell()
    for i in range(4):
        w = r.uniform(2.5, 5.5); c.blob(6 + i * 6.5, 31 - w * 0.6, w, w * 0.8, ("4b4747", "6f6a66", "938d85"))
    return c.outline()


def skull():
    c = Cell(); t = ("a3977a", "cfc3a2", "ece4cc")
    c.blob(15.5, 24, 6, 5.5, t); c.blob(15.5, 28.5, 4, 3, t)
    for x in (13, 18):
        for dx in (0, 1):
            for dy in (0, 1, 2):
                c.dot(x + dx - 0.5, 24 + dy, "2a2027")
    c.dot(15.5, 28, "2a2027")
    for x in (13, 15, 17):
        c.dot(x, 30, "2a2027")
    return c.outline()


def ribs():
    c = Cell()
    for i in range(5):
        x = 7 + i * 4
        for k in range(12):
            a = k / 11 * math.pi * 0.62
            c.dot(x + math.sin(a) * 4, 31 - k * 1.05, "e4dabd" if k > 4 else "b9ad8d")
            c.dot(x + 1 + math.sin(a) * 4, 31 - k * 1.05, "8f8468")
    return c


def arrows(seed):
    r = np.random.default_rng(seed); c = Cell()
    for i in range(3):
        x = 8 + i * 7; lean = r.uniform(-5, 5); h = r.uniform(12, 18)
        c.line(x, 31, x + lean, 31 - h, "8a6b48"); c.line(x + 1, 31, x + 1 + lean, 31 - h, "5a422d")
        for k in range(4):
            c.dot(x + lean + 2 + 0.2 * k, 31 - h + k, "c8493f"); c.dot(x + lean - 1, 31 - h + k, "e6d7c4")
    return c


def sword():
    c = Cell()
    c.line(14, 31, 17, 13, "b9c4cf", 2); c.line(14, 31, 17, 13, "e6edf3"); c.line(12, 13, 22, 15, "6b5a3c", 1); c.line(12, 12, 22, 14, "a98d52", 1)
    c.line(17, 11, 18, 5, "5d3d28", 2); c.blob(18.5, 4, 1.8, 1.8, ("7d6a3b", "a98d52", "d9bd72"))
    return c.outline()


def shield():
    c = Cell(); c.blob(15, 24, 8, 8.5, ("5b2f2b", "8c4238", "ad5a48"))
    for k in range(-6, 7):
        c.dot(15 + k * 0.4, 24 + k, "3a2320")
    c.blob(15, 24, 2.4, 2.4, ("5a6472", "8b97a5", "b9c4cf"))
    c.p[:20, 18:] = 0
    return c.outline()


def mushrooms():
    c = Cell()
    for x, h, w in ((10, 8, 4), (17, 13, 5.5), (23, 6, 3)):
        c.line(x, 31, x, 31 - h, "d8cdb0", 2); c.blob(x + 0.5, 30 - h, w, w * 0.62, ("6d2f3a", "a34a4f", "cf7b6c"))
        c.dot(x - 1, 29 - h, "efe3cf")
    return c.outline()


def crow(up):
    c = Cell()
    t = ("15131c", "262432", "3d3b4e")
    c.blob(16, 18, 5, 2.6, t); c.blob(21, 16.5, 2.2, 2, t); c.line(23, 17, 25, 17, "b58a3b"); c.line(9, 19, 12, 18, t[0], 2)
    for k in range(9):
        y = 17 - k if up else 18 + k * 0.6
        c.line(15 - k * 0.7, y, 19 - k * 0.5, y, t[1] if k % 3 else t[2])
    return c


def crow_stand():
    c = Cell(); t = ("15131c", "262432", "3d3b4e")
    c.blob(15, 25, 5, 3.4, t); c.blob(19, 20.5, 2.6, 2.4, t); c.line(21, 21, 23, 21, "b58a3b"); c.line(8, 27, 11, 26, t[0], 2)
    c.line(14, 28, 14, 31, "6b5a3c"); c.line(17, 28, 17, 31, "6b5a3c"); c.dot(20, 20, "d9bd72")
    return c


def helmet():
    c = Cell(); c.blob(15.5, 27, 7, 6, ("4a5260", "76818f", "aab6c2")); c.p[29:, :] = 0
    c.line(9, 28, 22, 28, "2c313a"); c.line(15, 21, 15, 28, "c9d3dc")
    return c.outline()


def candle():
    c = Cell()
    for x, h in ((10, 6), (15, 10), (21, 7)):
        c.line(x, 31, x, 31 - h, "d9cfae", 3); c.line(x + 2, 31, x + 2, 31 - h, "a89d7c")
        c.dot(x + 1, 30 - h, "ffd98a"); c.dot(x + 1, 29 - h, "fbbf24"); c.dot(x + 1, 28 - h, "f2662d")
    return c


def twigs(seed):
    r = np.random.default_rng(seed); c = Cell()
    for i in range(5):
        x = 6 + i * 5; c.line(x, 31, x + r.uniform(-6, 6), 31 - r.uniform(4, 11), "5a4331"); c.line(x + 1, 31, x + 1 + r.uniform(-3, 3), 31 - r.uniform(3, 7), "3f2e23")
    return c


G = ("34502f", ("5a7d42", "8aa955"))
DRY = ("5d5230", ("93824a", "c1ab68"))
SPRITES = [
    ("grass_a", tuft(1, *G, 11, 11)), ("grass_b", tuft(2, *G, 15, 16)), ("grass_c", tuft(3, *G, 8, 8)),
    ("dry_a", tuft(4, *DRY, 11, 13)), ("dry_b", tuft(5, *DRY, 14, 18)),
    ("flower_white", tuft(6, *G, 10, 13, 9, "e9e6f2")), ("flower_red", tuft(7, *G, 10, 13, 9, "c9524a")), ("reeds", reeds(8)),
    ("fern", fern(9)), ("stones", stones(10)), ("skull", skull()), ("ribs", ribs()), ("arrows", arrows(13)), ("sword", sword()),
    ("shield", shield()), ("mushrooms", mushrooms()),
    ("crow_up", crow(True)), ("crow_down", crow(False)), ("crow_stand", crow_stand()), ("helmet", helmet()), ("candles", candle()),
    ("twigs", twigs(22)), ("stones_b", stones(23)), ("arrows_b", arrows(24)),
]

def rock_face(seed, tones, crack):
    """Slabs of rock with a lit top edge, wider than they are tall, so a cliff does not read as brickwork."""
    r = np.random.default_rng(seed); n = 15; N = 32
    pts = r.random((n, 2)) * N; ys, xs = np.mgrid[0:N, 0:N]
    d = np.array([np.hypot(((xs - p[0] + 16) % N - 16) * 0.62, ((ys - p[1] + 16) % N - 16) * 1.25) for p in pts])
    own = np.argmin(d, 0); ds = np.sort(d, 0); edge = ds[1] - ds[0]
    img = np.array([gw.rgb(tones[i % len(tones)]) for i in range(n)])[own]
    rough = gw.noise(seed + 3, 8, 2); img *= (0.9 + 0.2 * rough)[..., None]
    lip = np.roll(edge < 1.1, 1, 0) & (edge >= 1.1); img[lip] *= 1.28
    low = np.roll(edge < 1.1, -1, 0) & (edge >= 1.1); img[low] *= 0.78
    img[edge < 1.1] = gw.rgb(crack)
    return img


EXTRA = [
    ("rock", rock_face(61, ["6a625c", "5d5650", "766d65", "544d49"], "2e2927")),
    ("rock_warm", rock_face(62, ["7a5d48", "6b503f", "876a52", "5e4637"], "33231c")),
    ("rock_night", rock_face(63, ["4c5063", "434759", "585d71", "3b3f50"], "20222d")),
    ("turf", gw.ground(64, ["4a5a32", "566739", "627443", "6f814c"], [("8ea05c", 30, 1), ("3b4929", 26, 1), ("a9b56e", 8, 1)])),
    ("turf_dry", gw.ground(65, ["6b6238", "786e40", "867b49", "938753"], [("b0a266", 30, 1), ("534b2b", 24, 1)])),
    ("turf_night", gw.ground(66, ["2f4340", "374d48", "405851", "4a645a"], [("5f7d6c", 24, 1), ("263734", 24, 1)])),
    ("gravel", gw.ground(67, ["6d655d", "78706a", "847b72", "8f867b"], [("a89f92", 36, 2), ("544d47", 36, 2)], 8)),
    ("ash", gw.ground(68, ["3f3a3b", "4a4444", "554e4c", "605856"], [("776d69", 16, 2), ("2c282a", 18, 2)])),
    ("hide", gw.ground(69, ["6f4a35", "7b533b", "885e43"], [("9c7252", 18, 3), ("523526", 20, 2)], 4)),
    ("planks_old", gw.planks(70, ["6b5a4a", "766453", "5f5043"], "332a24")),
    ("logs_old", gw.logs(71, ["5d4a3b", "6a5544", "524134"], "261c17")),
    ("carpet", gw.cloth(72, "6d2530", "7d2d37", 4)),
    ("stone_dark", gw.bricks(73, ["4b4a55", "545360", "43424c"], "26252d", 15, 8)),
    ("clay", gw.ground(74, ["75503a", "835b42", "90664a", "9c7253"], [("b3896a", 18, 1), ("5c3e2e", 18, 2)])),
    ("clay_light", gw.ground(75, ["93704f", "a07c59", "ad8964", "b8946d"], [("cbaa82", 16, 2), ("7a5c42", 14, 2)])),
    ("rope", gw.cloth(76, "a08a5c", "7f6c47", 2)),
    # Quieter ground than the base uses: with twenty square metres of it on screen, every speck competes with the people
    ("earth", gw.ground(77, ["594a3e", "625245", "6a594b", "706051"], [("7d6c5b", 6, 1), ("4d4036", 6, 2)], 2)),
    ("track", gw.ground(78, ["77695a", "807261", "897a68", "90816f"], [("9d8f7c", 6, 1), ("6a5d4f", 6, 2)], 2)),
    ("sludge", gw.ground(79, ["3b322c", "433932", "4a3f37", "51463d"], [("5c5147", 7, 3), ("332b26", 7, 3)], 2)),
    ("red_earth", gw.ground(80, ["634539", "6d4d3f", "765446", "7e5b4b"], [("8c6855", 6, 1), ("553a30", 6, 2)], 2)),
    ("pale_track", gw.ground(81, ["8a6d57", "947660", "9e8069", "a68972"], [("b29681", 6, 1), ("7b604c", 6, 2)], 2)),
    ("meadow", gw.ground(82, ["4b5c3a", "54663f", "5d7046", "667a4d"], [("7c9059", 16, 1), ("40502f", 14, 1)], 2)),
    ("straw_grass", gw.ground(83, ["6a6343", "746d4a", "7e7751", "878058"], [("9f9669", 16, 1), ("58522f", 14, 1)], 2)),
]


if __name__ == "__main__":
    allt = [t for _, t in gw.TILES] + [t for _, t in EXTRA]
    big_sheet = np.zeros(((len(allt) + 7) // 8 * 32, 256, 3), np.uint8)
    for i, t in enumerate(allt):
        y, x = divmod(i, 8); big_sheet[y * 32:y * 32 + 32, x * 32:x * 32 + 32] = np.clip(t, 0, 255)
    Image.fromarray(big_sheet).save(OUT / "arena_tiles.png")
    print("extra tiles: {" + ", ".join(f'"{n}": {i + len(gw.TILES)}' for i, (n, _) in enumerate(EXTRA)) + "}")
    n = 128
    rough = value_noise(n, 8, 5, 4); fine = value_noise(n, 32, 6, 2); r = np.random.default_rng(7).random((n, n)); big = value_noise(n, 4, 8, 3)
    Image.fromarray((np.stack([rough, fine, r, big], -1) * 255).astype(np.uint8)).save(OUT / "noise.png")
    rows = (len(SPRITES) + COLS - 1) // COLS
    sheet = np.zeros((rows * S, COLS * S, 4), np.uint8)
    for i, (_, c) in enumerate(SPRITES):
        y, x = divmod(i, COLS); sheet[y * S:(y + 1) * S, x * S:(x + 1) * S] = c.p
    Image.fromarray(sheet).save(OUT / "doodads.png")
    print("const CELL: Dictionary = {" + ", ".join(f'"{n}": {i}' for i, (n, _) in enumerate(SPRITES)) + "}")
