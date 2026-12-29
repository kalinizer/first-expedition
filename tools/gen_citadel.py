#!/usr/bin/env python3
"""Draws the citadel's own tile sheet (the shared 24 tiles plus the citadel's) and the status pips.
Kept apart from gen_world.py so that the arena can add tiles without shifting these.
    python3 tools/gen_citadel.py
"""
import numpy as np
from PIL import Image, ImageDraw
from gen_world import (COLS, N, OUT, TILES, bricks, cloth, cobble, flat, ground, logs, noise, planks, rgb, rune, shingles)


def frame(img, hexa, w=1):
    img[:w] = rgb(hexa); img[-w:] = rgb(hexa); img[:, :w] = rgb(hexa); img[:, -w:] = rgb(hexa)
    return img


def window():
    img = flat("ffcf7a", 60, 0.08)
    ys, xs = np.mgrid[0:N, 0:N]
    img *= (1.08 - 0.012 * ys)[..., None]
    img[(xs % 11 == 0) | (ys % 11 == 0)] = rgb("3a2c24")
    return frame(img, "3a2c24", 2)


def flame():
    img = ground(61, ["f2662d", "f78f33", "ffb347", "ffd977"], [("fff1b8", 40, 2)], 4)
    return img


def banner(base, trim, mark):
    img = np.tile(rgb(base), (N, N, 1)); img[::2] *= 0.95
    img[:, :3] = rgb(trim); img[:, -3:] = rgb(trim)
    ys, xs = np.mgrid[0:N, 0:N]
    d = np.hypot(xs - 15.5, ys - 13)
    img[abs(d - 6.5) < 1.0] = rgb(mark); img[(abs(xs - 15.5) < 1) & (d < 6.5)] = rgb(mark)
    img[(abs(ys - 22) < 1) & (abs(xs - 15.5) < 7)] = rgb(mark)
    return img


def rug():
    img = np.tile(rgb("7a2f34"), (N, N, 1)); img[::2] *= 0.94
    ys, xs = np.mgrid[0:N, 0:N]; e = np.minimum.reduce([xs, ys, N - 1 - xs, N - 1 - ys])
    img[(e == 2) | (e == 5)] = rgb("c99a45"); img[(e == 3) | (e == 4)] = rgb("4d1d26")
    m = (abs(xs - 15.5) + abs(ys - 15.5)); img[(m > 6) & (m < 8.5)] = rgb("c99a45"); img[m < 3] = rgb("d8bd8a")
    return img


def tatter():
    img = cloth(62, "a08d6c", "8d7a5b", 16); r = np.random.default_rng(63)
    for x, y, w, h, c in [(3, 4, 9, 8, "7f6a55"), (18, 15, 10, 9, "93785a"), (8, 21, 7, 6, "6f6350")]:
        img[y:y + h, x:x + w] = rgb(c)
        img[y, x:x + w:2] = rgb("d6c7a0"); img[y + h - 1, x:x + w:2] = rgb("d6c7a0"); img[y:y + h:2, x] = rgb("d6c7a0"); img[y:y + h:2, x + w - 1] = rgb("d6c7a0")
    img[r.random((N, N)) < 0.05] *= 0.8
    return img


def parchment():
    img = flat("d9c391", 64, 0.06); r = np.random.default_rng(65)
    ys, xs = np.mgrid[0:N, 0:N]
    img[abs(ys - 9 - 3 * np.sin(xs / 4.0)) < 0.8] = rgb("4f7fa0")
    for x, y in [(6, 18), (12, 23), (22, 20), (26, 7)]:
        img[y:y + 2, x:x + 2] = rgb("a33b32")
    img[(xs + ys * 2) % 13 == 0] *= 0.93
    return frame(img, "9c8250")


def books():
    img = np.tile(rgb("3b2a20"), (N, N, 1)); r = np.random.default_rng(66)
    for row in range(2):
        x = 1
        while x < N - 2:
            w = int(r.integers(2, 5)); h = int(r.integers(9, 14)); c = rgb(["7a2f34", "345a74", "5d7a4a", "a07a3c", "5b4a78", "8a6a4a"][r.integers(6)])
            y1 = row * 16 + 15
            img[y1 - h:y1, x:min(x + w, N - 1)] = c; img[y1 - h + 2, x:min(x + w, N - 1)] = c * 1.35
            x += w
        img[row * 16 + 15] = rgb("8a6442")
    return img


def crystal(a, b, c, seed):
    v = noise(seed, 4, 2); ys, xs = np.mgrid[0:N, 0:N]
    k = ((xs * 2 + ys) // 7 + (v * 4).astype(int)) % 3
    img = np.array([rgb(a), rgb(b), rgb(c)])[k]
    img[(xs * 2 + ys) % 21 == 0] = rgb("f2fbff")
    return img


def furrows(a, b, seed):
    img = ground(seed, [a, b], [("d2b562", 14, 1)], 4)
    ys, _ = np.mgrid[0:N, 0:N]; img[ys % 8 < 2] *= 0.72; img[ys % 8 == 4] *= 1.15
    return img


def moss_wall():
    img = bricks(9, ["6b6f79", "757983", "61656f", "7f828a"], "3b3f49")
    v = noise(67, 4, 2); m = v > 0.56
    img[m] = ground(68, ["42593a", "526b44", "5d774b"], [("7f9a5e", 20, 1)])[m]
    return img


def ivy():
    img = bricks(72, ["a39d90", "aca698", "9a9488"], "6f6a62"); r = np.random.default_rng(73)
    for _ in range(26):
        x, y = r.integers(1, N - 2, 2); c = rgb(["3f6a3a", "4f7f45", "67994f"][r.integers(3)])
        img[y:y + 3, x:x + 2] = c; img[y + 1, x - 1:x + 3] = c
    return img


def plaster():
    """Lime wash between dark timbers, one bay a tile."""
    img = flat("cdbf9f", 90, 0.05); v = noise(91, 4, 2)
    img[v > 0.66] *= 0.93
    beam = planks(92, ["5a4030", "644835"], "2b1d16", 8)
    img[:3] = beam[:3]; img[-2:] = beam[-2:]; img[:, :3] = beam[:, :3]
    ys, xs = np.mgrid[0:N, 0:N]; d = abs((xs - 3) - (ys - 3) * 1.0) < 1.6
    img[d & (ys > 2) & (ys < 30)] = rgb("5e4433")
    img[(abs((xs - 3) - (ys - 3) - 2.2) < 0.7) & (ys > 2) & (ys < 30)] = rgb("9f9073")
    return img


def door():
    img = planks(93, ["6a452c", "744d32", "5f3d27"], "2c1b12", 8, True, False)
    for y in (6, 7, 23, 24):
        img[y] = rgb("2f323a" if y % 2 else "4c515c")
    img[14:17, 25:28] = rgb("d5a23a"); img[16, 25:28] = rgb("8a641f")
    return frame(img, "3a261a", 2)


def rows_of(seed, soil, leaf, lit, step=8, wide=5):
    """Plants in rows, seen from above."""
    img = ground(seed, soil, [("8b7259", 10, 1)], 6); r = np.random.default_rng(seed + 1)
    for y0 in range(1, N, step):
        for x0 in range(0, N, step):
            cx = x0 + 3 + r.integers(0, 2); cy = y0 + 2 + r.integers(0, 2)
            for y in range(N):
                for x in range(N):
                    d = np.hypot((x - cx + N / 2) % N - N / 2, ((y - cy + N / 2) % N - N / 2) * 1.2)
                    if d < wide / 2 + 0.6:
                        img[y, x] = rgb(lit if d < 1.3 and y <= cy else leaf[(x + y) % len(leaf)])
    return img


def flowers(seed, base, blooms):
    img = ground(seed, base, [("6f8a55", 26, 1), ("36482f", 16, 1)]); r = np.random.default_rng(seed + 3)
    for i in range(13):
        x, y = r.integers(1, N - 1, 2); c = rgb(blooms[i % len(blooms)])
        img[y, x] = c; img[y - 1, x] = c * 1.1; img[y, x - 1] = c * 0.85
    return img


MINE = [
    ("window", window()),
    ("flame", flame()),
    ("banner_red", banner("93303a", "d5a23a", "f0cf7a")),
    ("banner_blue", banner("2c4a72", "c9b88a", "e6dcb8")),
    ("rug", rug()),
    ("slate", shingles(70, ["3f4b63", "485673", "39445a"], "252c3c")),
    ("thatch", ground(71, ["7d6536", "8d7340", "9b8049"], [("b89c5f", 50, 3), ("5d4a28", 40, 3)], 8)),
    ("marble", bricks(74, ["a9a497", "b3ad9f", "a09b8e", "bab4a6"], "7f7a70", 16, 16)),
    ("ashlar", bricks(75, ["a39d90", "aca698", "989286", "b2ac9e"], "6f6a62", 13, 8)),
    ("moss_wall", moss_wall()),
    ("ivy", ivy()),
    ("dark_wood", planks(76, ["4d3527", "573d2c", "452f22"], "281a13", 8)),
    ("parchment", parchment()),
    ("tatter", tatter()),
    ("books", books()),
    ("crystal", crystal("5fb7cf", "8ad6e6", "3f8fae", 77)),
    ("rune_red", rune(78, ["45303a", "513842", "3b2932"], "f0566a")),
    ("field_gold", furrows("a08a44", "b59c50", 79)),
    ("field_green", furrows("5d7a3e", "6c8b48", 80)),
    ("leaf_gold", ground(81, ["8a5f2a", "a5742f", "bd8a3a", "cc9d49"], [("e2b862", 30, 1), ("6d4822", 26, 1)], 8)),
    ("forest", ground(82, ["2c4430", "345038", "3d5c3f", "476a47"], [("56804f", 26, 2), ("223626", 26, 2)], 6)),
    ("fresh_earth", ground(83, ["4a3728", "59432f", "684f37"], [("86694a", 26, 2), ("33261c", 26, 2), ("8f8b84", 8, 2)], 6)),
    ("rope", logs(84, ["b59a66", "c4aa76"], "7d6840", 8)),
    ("dark", flat("15131b", 85, 0.03)),
    ("plaster", plaster()),
    ("door", door()),
    ("crop_green", rows_of(94, ["4a3728", "59432f", "54402d"], ["4f7a3c", "5c8a44"], "93b95e")),
    ("crop_gold", ground(96, ["9a7d36", "ad8e3f", "c0a04a", "cdaf57"], [("ead07e", 44, 1), ("7c632b", 34, 1)], 8)),
    ("hedge", ground(97, ["2b472b", "345432", "3e623a", "487043"], [("5f8c50", 30, 1), ("203621", 30, 1)], 8)),
    ("flowers", flowers(98, ["48603e", "526b44", "5d774b"], ["d9668a", "f0cf7a", "e8e4da", "8b7bd0"])),
    ("meadow", ground(99, ["566f42", "61794a", "6c8450", "788e58"], [("8fa566", 24, 1), ("4b6239", 20, 1)])),
    ("pave", cobble(101, ["9a917f", "a69c88", "8e8574", "b0a692"], "655d50", 14)),
    ("gravel", ground(103, ["a08d72", "ab987c", "b4a287"], [("c8b79c", 24, 1), ("86745c", 24, 1), ("8f8b84", 8, 2)], 6)),
    ("brick", bricks(105, ["84503f", "8f5946", "7a4838", "99634e"], "4a3530", 9, 6)),
    ("sack", cloth(107, "b59f76", "a99269", 4)),
    ("reed", planks(109, ["6f8a45", "7f9a4e", "5d7a3b"], "34491f", 4, True, False)),
    ("roof_green", shingles(111, ["3f5b52", "486860", "385048"], "22332e")),
    ("pond", ground(113, ["27495a", "2d5263", "345d6e"], [("5b93a6", 6, 4), ("4a7f93", 6, 3)], 4)),
]

PIPS = {
    # 12x12, one letter per colour
    "sweat": ["............", ".....bb.....", ".....bb.....", "....bccb....", "....bccb....", "...bccccb...", "...bwcccb...", "..bcwccccb..", "..bcccccdb..", "..bccccddb..", "...bddddb...", "....bbbb...."],
    "spark": ["............", ".....y......", "..y..y..y...", "...y.y.y....", "............", "kkkkkkkkkk..", ".kiiiiiiikk.", "...kiiik....", "...kiiik....", "..kiiiiik...", "..kkkkkkk...", "............"],
    "eye": ["............", "............", "...vvvvvv...", "..vwwwwwwv..", ".vwwvvvvwwv.", "vwwvvkkvvwwv", "vwwvvkkvvwwv", ".vwwvvvvwwv.", "..vwwwwwwv..", "...vvvvvv...", "............", "............"],
    "quarrel": ["............", "....rrrr....", "...rrrrrr...", "...rrwwrr...", "...rrwwrr...", "...rrwwrr...", "...rrwwrr...", "...rrrrrr...", "...rrwwrr...", "...rrwwrr...", "...rrrrrr...", "....rrrr...."],
    "sleep": ["......oooooo", "......owwwwo", "......ooowwo", ".......owwo.", "......owwooo", "ooooo.owwwwo", "owwwo.oooooo", "ooowo.......", ".owo........", ".owooo......", ".owwwo......", ".ooooo......"],
}
INK = {"b": "123a5a", "c": "58bdf0", "d": "2f86bd", "w": "f4fbff", "y": "ffd34d", "k": "1a1420", "i": "9aa6b5", "v": "8b6df0", "r": "e23b52", "o": "2b3a66"}


# ------------------------------------------------------------------ animals

class Beast:
    """A small picture drawn from flat shapes, then given a dark edge."""
    def __init__(self, w=48, h=40):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); self.d = ImageDraw.Draw(self.im)

    def oval(self, x, y, rx, ry, c):
        self.d.ellipse([x - rx, y - ry, x + rx, y + ry], fill="#" + c); return self

    def poly(self, c, *pts):
        self.d.polygon(pts, fill="#" + c); return self

    def line(self, c, w, *pts):
        self.d.line(pts, fill="#" + c, width=w); return self

    def dot(self, x, y, c, w=1, h=1):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill="#" + c); return self

    def done(self, edge="1d1620"):
        a = np.array(self.im); on = a[..., 3] > 0
        near = np.zeros_like(on)
        near[1:] |= on[:-1]; near[:-1] |= on[1:]; near[:, 1:] |= on[:, :-1]; near[:, :-1] |= on[:, 1:]
        a[near & ~on] = [*rgb(edge).astype(int), 255]
        return a


def legs(b, y0, y1, c, xs, w=2):
    for x, dx in xs:
        b.line(c, w, (x, y0), (x + dx, y1))


def sheep(pose):
    b = Beast(); step = {"stand": 0, "graze": 0, "a": 3, "b": -3}[pose]
    legs(b, 26, 36, "4a3f3d", [(15, step), (19, -step), (28, step), (32, -step)])
    for x, y, r in [(14, 20, 6), (20, 17, 7), (27, 17, 7), (33, 20, 6), (18, 24, 6), (26, 25, 6), (31, 24, 5)]:
        b.oval(x, y, r, r - 1, "cfc6b2")
    for x, y, r in [(15, 17, 4), (21, 14, 5), (28, 14, 4), (33, 17, 3)]:
        b.oval(x, y, r, r - 1, "ece5d3")
    hx, hy = (41, 30) if pose == "graze" else (40, 16)
    b.oval(hx, hy, 4, 4, "5a4b47").poly("5a4b47", (hx, hy - 3), (hx + 6, hy + 2), (hx + 3, hy + 5), (hx - 2, hy + 4)).oval(hx - 3, hy - 3, 3, 2, "ece5d3")
    b.dot(hx + 1, hy - 1, "f4e9c8")
    return b.done()


def dog(pose, coat="8a5a35", lit="b07a48", dark="63402a"):
    b = Beast()
    if pose == "sit":
        b.oval(17, 29, 7, 7, coat).poly(coat, (14, 30), (22, 14), (31, 16), (29, 30)).oval(19, 27, 4, 4, lit)
        b.line(dark, 3, (26, 24), (27, 36)).line(coat, 3, (30, 22), (31, 36)).line(coat, 3, (11, 33), (4, 35))
        hx, hy = 29, 12
    else:
        step = {"stand": 0, "a": 4, "b": -4}[pose]
        legs(b, 25, 36, dark, [(15, -step), (31, -step)], 3)
        b.oval(16, 22, 7, 6, coat).oval(30, 21, 7, 6, coat).poly(coat, (12, 17), (34, 16), (34, 25), (14, 26)).poly(lit, (13, 17), (33, 16), (32, 18), (14, 19))
        legs(b, 25, 36, coat, [(12, step), (34, step)], 3)
        b.line(coat, 3, (10, 19), (5, 11))
        hx, hy = 38, 13
    b.oval(hx, hy, 5, 5, coat).poly(lit, (hx + 1, hy - 1), (hx + 8, hy + 1), (hx + 7, hy + 4), (hx, hy + 5)).poly(dark, (hx - 5, hy - 5), (hx - 1, hy - 5), (hx - 3, hy + 3), (hx - 6, hy + 2))
    b.dot(hx + 7, hy + 1, "1d1620", 2, 2).dot(hx + 2, hy - 1, "1d1620", 1, 2)
    return b.done()


def cat(pose):
    b = Beast(32, 28); c, l = "4b4a58", "6d6c7e"
    if pose == "sit":
        b.oval(14, 20, 6, 6, c).poly(c, (10, 20), (14, 9), (20, 10), (20, 25), (10, 25)).line(c, 2, (9, 24), (3, 25)).oval(13, 18, 2, 4, l).dot(18, 23, "e8e2d4", 3, 2)
        hx, hy = 18, 8
    else:
        s = 2 if pose == "a" else -2
        legs(b, 18, 25, c, [(9, s), (12, -s), (20, s), (23, -s)])
        b.oval(16, 16, 9, 4, c).poly(l, (8, 13), (24, 13), (23, 15), (9, 15)).line(c, 2, (8, 15), (4, 9), (5, 4))
        hx, hy = 26, 11
    b.oval(hx, hy, 4, 4, c).poly(c, (hx - 4, hy - 2), (hx - 3, hy - 7), (hx, hy - 3)).poly(c, (hx + 1, hy - 3), (hx + 3, hy - 7), (hx + 4, hy - 1))
    b.dot(hx, hy - 1, "e9d25c").dot(hx + 3, hy - 1, "e9d25c")
    return b.done()


def hen(pose, body="b5653a", lit="d58a55"):
    b = Beast(32, 28); s = {"stand": 0, "peck": 0, "a": 2}[pose]
    legs(b, 20, 25, "d79a3a", [(14, -s), (18, s)], 1)
    b.oval(15, 16, 7, 5, body).poly("5d3426", (9, 16), (3, 7), (7, 7), (12, 12)).oval(14, 15, 4, 3, lit)
    hx, hy = (24, 21) if pose == "peck" else (22, 8)
    b.poly(body, (17, 18), (18, 11), (hx - 2, hy), (hx + 2, hy + 1), (22, 17)).oval(hx, hy, 3, 3, lit)
    b.dot(hx - 1, hy - 5, "c93a36", 3, 2).dot(hx + 3, hy, "f0b84a", 2, 1).dot(hx + 1, hy - 1, "1d1620").dot(hx + 2, hy + 2, "c93a36", 1, 2)
    return b.done()


def duck(pose):
    b = Beast(32, 28); y = 0 if pose == "a" else 1
    b.oval(14, 18 + y, 9, 5, "cfc8b8").poly("8d8577", (5, 16 + y), (2, 12 + y), (9, 15 + y)).oval(13, 16 + y, 6, 3, "f0ead9")
    b.poly("2f6b4a", (19, 17 + y), (20, 8 + y), (25, 8 + y), (24, 16 + y)).oval(23, 8 + y, 3, 3, "3b8059").poly("e0a23c", (25, 8 + y), (31, 9 + y), (25, 11 + y)).dot(24, 7 + y, "f4fbff")
    a = b.done(); a[24:] = 0                 # the water has the rest
    a[23][a[23, :, 3] > 0] = [170, 206, 214, 255]
    return a


def sails():
    """Four lattice sails on a hub, turned by the shader."""
    n = 176; b = Beast(n, n); c = n / 2
    for i in range(4):
        a = i * np.pi / 2 + 0.2; u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]])
        P = lambda r, s: tuple(np.round(np.array([c, c]) + u * r + v * s))
        b.poly("cdbf9f", P(20, 2), P(84, 2), P(84, 17), P(20, 14)); b.poly("e4dac0", P(20, 2), P(84, 2), P(84, 7), P(20, 7))
        for r in range(20, 86, 9):
            b.line("6b4a32", 2, P(r, 0), P(r, 16))
        b.line("6b4a32", 2, P(20, 9), P(84, 10)); b.line("4d3527", 4, P(0, 0), P(86, 0)); b.line("7c5939", 2, P(0, -1), P(86, -1))
    b.oval(c, c, 6, 6, "4d3527").oval(c, c, 3, 3, "d5a23a")
    return b.done()


BEASTS = [("sheep_stand", sheep("stand")), ("sheep_graze", sheep("graze")), ("sheep_a", sheep("a")), ("sheep_b", sheep("b")),
    ("dog_stand", dog("stand")), ("dog_a", dog("a")), ("dog_b", dog("b")), ("dog_sit", dog("sit")),
    ("cat_sit", cat("sit")), ("cat_a", cat("a")), ("cat_b", cat("b")),
    ("hen_stand", hen("stand")), ("hen_peck", hen("peck")), ("hen_a", hen("a")),
    ("white_stand", hen("stand", "d6cdb9", "f0ead9")), ("white_peck", hen("peck", "d6cdb9", "f0ead9")), ("white_a", hen("a", "d6cdb9", "f0ead9")),
    ("crow_stand", hen("stand", "2b2a35", "3f3e4e")), ("crow_peck", hen("peck", "2b2a35", "3f3e4e")), ("duck_a", duck("a")), ("duck_b", duck("b"))]


def pack_beasts():
    sheet = np.zeros((224, 512, 4), np.uint8); at = {}; x = y = 0
    big = sails(); sheet[0:176, 336:512] = big; at["sails"] = [336, 0, 176, 176]
    for name, a in BEASTS:
        h, w = a.shape[:2]
        if x + w > 334:
            x = 0; y += 42
        sheet[y:y + h, x:x + w] = a; at[name] = [x, y, w, h]; x += w + 2
    Image.fromarray(sheet).save(OUT / "critters.png")
    print("const PICTURES: Dictionary = {" + ", ".join(f'"{k}": Rect2({v[0]}, {v[1]}, {v[2]}, {v[3]})' for k, v in at.items()) + "}")


if __name__ == "__main__":
    pack_beasts()
    all_tiles = TILES[:24] + MINE
    rows = 8                                  # citadel_tiles.gdshader is told the same number
    sheet = np.zeros((rows * N, COLS * N, 3), np.uint8)
    for i, (_, t) in enumerate(all_tiles):
        r, c = divmod(i, COLS)
        sheet[r * N:(r + 1) * N, c * N:(c + 1) * N] = np.clip(t, 0, 255)
    Image.fromarray(sheet).save(OUT / "citadel_tiles.png")
    p = np.zeros((12, 12 * len(PIPS), 4), np.uint8)
    for i, art in enumerate(PIPS.values()):
        for y, line in enumerate(art):
            for x, ch in enumerate(line):
                if ch != ".":
                    p[y, i * 12 + x] = [*rgb(INK[ch]).astype(int), 255]
    Image.fromarray(p).save(OUT / "pips.png")
    print("const TILES: Dictionary = {" + ", ".join(f'"{n}": {i}' for i, (n, _) in enumerate(all_tiles)) + "}")
