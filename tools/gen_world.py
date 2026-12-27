#!/usr/bin/env python3
"""Draws the 32x32 terrain and building tiles, and the app icon. Needs numpy + Pillow.
    python3 tools/gen_world.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets"
N = 32
COLS = 8


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def noise(seed, cells, octaves=2):
    """Tiling value noise, 0 to 1."""
    r = np.random.default_rng(seed)
    out, amp, tot = np.zeros((N, N)), 1.0, 0.0
    for o in range(octaves):
        c = cells * 2 ** o
        g = r.random((c, c))
        t = np.arange(N) / N * c
        i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f)
        a = g[np.ix_(i % c, i % c)]; b = g[np.ix_(i % c, (i + 1) % c)]
        d = g[np.ix_((i + 1) % c, i % c)]; e = g[np.ix_((i + 1) % c, (i + 1) % c)]
        fx, fy = f[None, :], f[:, None]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (d * (1 - fx) + e * fx) * fy)
        tot += amp; amp *= 0.5
    return out / tot


def ramp(v, colors):
    idx = np.clip((v * len(colors)).astype(int), 0, len(colors) - 1)
    return np.array([rgb(c) for c in colors])[idx]


def ground(seed, colors, specks, cells=4):
    v = noise(seed, cells, 2)
    v = (v - v.min()) / (v.max() - v.min())
    img = ramp(v, colors)
    r = np.random.default_rng(seed + 1)
    for col, count, w in specks:
        for _ in range(count):
            x, y = r.integers(0, N, 2)
            for k in range(w):
                img[y, (x + k) % N] = rgb(col)
    return img


def bricks(seed, tones, mortar, bw=11, bh=8, light=None):
    img = np.zeros((N, N, 3)); r = np.random.default_rng(seed)
    img[:] = rgb(mortar)
    for row in range(N // bh):
        off = (row % 2) * (bw // 2 + 1)
        x = -off
        while x < N:
            w = bw + r.integers(-2, 3); c = rgb(tones[r.integers(len(tones))])
            y0 = row * bh
            for yy in range(y0, y0 + bh - 1):
                for xx in range(max(x, 0), min(x + w - 1, N)):
                    k = 1.13 if yy == y0 else 0.86 if yy == y0 + bh - 2 else 1.0
                    img[yy, xx] = c * k
            x += w
    s = noise(seed + 9, 8, 1)
    img *= (0.94 + 0.12 * (s[..., None] > 0.62))
    return img


def cobble(seed, tones, mortar, n=20):
    r = np.random.default_rng(seed)
    pts = r.random((n, 2)) * N
    for _ in range(6):                       # spread the stones out
        ys, xs = np.mgrid[0:N, 0:N]
        d = [np.hypot((xs - p[0] + N / 2) % N - N / 2, (ys - p[1] + N / 2) % N - N / 2) for p in pts]
        own = np.argmin(d, 0)
        for i in range(n):
            m = own == i
            if m.any():
                pts[i, 0] = (pts[i, 0] + (((xs - pts[i, 0] + N / 2) % N - N / 2)[m]).mean()) % N
                pts[i, 1] = (pts[i, 1] + (((ys - pts[i, 1] + N / 2) % N - N / 2)[m]).mean()) % N
    d = np.sort(np.array(d), 0); own = np.argmin(np.array([np.hypot((xs - p[0] + N / 2) % N - N / 2, (ys - p[1] + N / 2) % N - N / 2) for p in pts]), 0)
    img = np.array([rgb(tones[i % len(tones)]) for i in range(n)])[own]
    edge = d[1] - d[0]
    img[edge < 1.3] = rgb(mortar)
    up = np.roll(edge < 1.3, 1, 0) & (edge >= 1.3); img[up] *= 1.14
    dn = np.roll(edge < 1.3, -1, 0) & (edge >= 1.3); img[dn] *= 0.88
    return img


def planks(seed, tones, gap, pw=8, vertical=False, nails=True):
    r = np.random.default_rng(seed); img = np.zeros((N, N, 3))
    for i in range(N // pw):
        c = rgb(tones[r.integers(len(tones))])
        for y in range(pw):
            grain = r.random(N) < 0.16
            row = np.tile(c * (1.1 if y == 0 else 0.93 if y == pw - 2 else 1.0), (N, 1))
            row[grain] *= 0.88
            img[i * pw + y] = rgb(gap) if y == pw - 1 else row
        cut = r.integers(4, N - 4); img[i * pw:i * pw + pw - 1, cut] = rgb(gap)
        if nails:
            img[i * pw + 3, (cut + 2) % N] = rgb("2a2422"); img[i * pw + 3, cut - 2] = rgb("2a2422")
    return img.transpose(1, 0, 2) if vertical else img


def logs(seed, tones, dark, w=8):
    r = np.random.default_rng(seed); img = np.zeros((N, N, 3))
    prof = np.array([0.62, 0.86, 1.04, 1.12, 1.04, 0.94, 0.8, 0.58])
    for i in range(N // w):
        c = rgb(tones[r.integers(len(tones))])
        for x in range(w):
            col = np.tile(c * prof[x], (N, 1)); col[r.random(N) < 0.12] *= 0.84
            img[:, i * w + x] = col
        img[:, i * w + w - 1] = rgb(dark)
    return img


def cloth(seed, a, b, stripe=8):
    img = np.zeros((N, N, 3)); r = np.random.default_rng(seed)
    for x in range(N):
        img[:, x] = rgb(a) if (x // stripe) % 2 == 0 else rgb(b)
    img[::2] *= 0.96; img[r.random((N, N)) < 0.06] *= 0.9
    return img


def shingles(seed, tones, dark):
    r = np.random.default_rng(seed); img = np.zeros((N, N, 3))
    for row in range(4):
        for k in range(5):
            x0 = k * 8 - (row % 2) * 4; c = rgb(tones[r.integers(len(tones))])
            for y in range(8):
                for x in range(x0, x0 + 8):
                    if 0 <= x < N:
                        img[row * 8 + y, x] = rgb(dark) if x == x0 or y == 7 else c * (1.12 - 0.035 * y)
    return img


def rune(seed, base, line):
    img = cobble(seed, base, "1c2230", 12)
    ys, xs = np.mgrid[0:N, 0:N]; d = np.hypot(xs - 15.5, ys - 15.5)
    img[abs(d - 12) < 0.8] = rgb(line); img[(abs(d - 7) < 0.7) & ((xs + ys) % 5 > 0)] = rgb(line)
    img[(abs(xs - 15.5) < 0.6) & (d < 12)] = rgb(line)
    return img


def flat(hexa, seed=0, amt=0.05):
    img = np.tile(rgb(hexa), (N, N, 1)); r = np.random.default_rng(seed)
    return img * (1 + amt * (r.random((N, N, 1)) > 0.7))


DIRT = ["5b4636", "67503d", "715945", "7a614b"]
GRASS = ["3f5438", "48603e", "526b44", "5d774b"]
TILES = [
    ("dirt", ground(1, DIRT, [("8b7259", 16, 1), ("4a392d", 14, 2), ("9a8a78", 4, 2)])),
    ("grass", ground(3, GRASS, [("6f8a55", 26, 1), ("36482f", 22, 1), ("7f9a5e", 7, 1)])),
    ("cobble", cobble(5, ["6e7178", "7b7e84", "646870", "858789"], "43464e", 20)),
    ("flag", bricks(7, ["7d8087", "878a90", "74777f"], "50535b", 15, 16)),
    ("wall", bricks(9, ["6b6f79", "757983", "61656f", "7f828a"], "3b3f49")),
    ("wall_top", bricks(11, ["8d9097", "969aa0", "858990"], "5b5f69", 10, 10)),
    ("planks", planks(13, ["8a6442", "7c5939", "95704c"], "4b3423")),
    ("logs", logs(15, ["7a5738", "6c4c30", "856140"], "33241a")),
    ("roof", shingles(17, ["6d3b36", "7a453d", "613430"], "3a201f")),
    ("canvas", cloth(19, "b7a681", "9c8a66")),
    ("canvas_red", cloth(21, "8c4238", "b7a681")),
    ("hay", ground(23, ["a3833f", "b5944b", "c4a65a"], [("d8bd72", 40, 2), ("7f6430", 26, 2)], 8)),
    ("iron", bricks(25, ["4a505c", "525865", "434955"], "2a2e37", 16, 16)),
    ("coal", ground(27, ["1f1d22", "2b272c", "39323a"], [("e8743b", 12, 1), ("f7b24a", 6, 1)], 8)),
    ("rune", rune(29, ["3a4256", "434c62", "343c50"], "55c5ee")),
    ("rune_violet", rune(31, ["3b3650", "453f5e", "343048"], "b79bf5")),
    ("mud", ground(33, ["3d3026", "46372b", "4f3f31"], [("5f4d3d", 14, 3), ("332720", 16, 3), ("6e675e", 5, 2)])),
    ("path", ground(35, ["7b6750", "867159", "917c63"], [("a8947a", 14, 2), ("65533f", 14, 2)])),
    ("bone", flat("d8cdb0", 37)),
    ("water", ground(39, ["2c4a5e", "33566c", "3a627a"], [("6fa3b8", 9, 4)], 4)),
    ("leaf", ground(41, ["31502f", "3b5f37", "477042", "56824c"], [("6a9a58", 30, 1), ("263f27", 26, 1)], 8)),
    ("gold", flat("d5a23a", 43, 0.12)),
    ("linen", ground(45, ["c9c3b2", "d4cebd", "dcd7c8"], [("b3ac9a", 12, 3)], 4)),
    ("cliff", bricks(47, ["55504d", "5e5854", "4c4745", "666059"], "35312f", 13, 16)),
]


def icon():
    import json
    at = np.array(Image.open(OUT / "sprites.png")); m = json.load(open(OUT / "sprites.json"))
    pal = np.array([rgb(c) for c in ["1a1420", "9c5f45", "d9966b", "f2c08f", "4a2618", "8a4526", "c1713a", "27405e", "3d6a91", "6d9fc0",
                                     "4d3b33", "c9b28a", "5a6472", "b9c4cf", "6b4a2f", "fbbf24"]])
    im = np.zeros((48, 48, 3)); im[:] = rgb("161c26")
    ys, xs = np.mgrid[0:48, 0:48]; im[np.hypot(xs - 24, ys - 22) < 19] = rgb("38bdf8") * 0.55
    for v in ("body_tunic", "head_crop", "off_round", "main_sword"):
        i = m["variants"][v] * m["frames_per_view"] * 2; r, k = divmod(i, m["cols"])
        c = at[r * 48:r * 48 + 48, k * 48:k * 48 + 48]; a = c[..., 3] > 0; im[a] = pal[c[..., 0][a] // 16]
    Image.fromarray(im.astype(np.uint8)).resize((192, 192), 0).save(OUT / "icon.png")


if __name__ == "__main__":
    rows = (len(TILES) + COLS - 1) // COLS
    sheet = np.zeros((rows * N, COLS * N, 3), np.uint8)
    for i, (_, t) in enumerate(TILES):
        r, c = divmod(i, COLS)
        sheet[r * N:(r + 1) * N, c * N:(c + 1) * N] = np.clip(t, 0, 255)
    Image.fromarray(sheet).save(OUT / "tiles.png")
    icon()
    print("const TILE: Dictionary = {" + ", ".join(f'"{n}": {i}' for i, (n, _) in enumerate(TILES)) + "}")
