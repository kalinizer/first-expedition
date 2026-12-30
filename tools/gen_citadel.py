#!/usr/bin/env python3
"""Draws the citadel's own tile sheet (the shared 24 tiles plus the citadel's) and the status pips.
Kept apart from gen_world.py so that the arena can add tiles without shifting these.
    python3 tools/gen_citadel.py
"""
import numpy as np
from PIL import Image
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
]

PIPS = {
    # 12x12, one letter per colour
    "sweat": ["............", ".....bb.....", ".....bb.....", "....bccb....", "....bccb....", "...bccccb...", "...bwcccb...", "..bcwccccb..", "..bcccccdb..", "..bccccddb..", "...bddddb...", "....bbbb...."],
    "spark": ["............", ".....y......", "..y..y..y...", "...y.y.y....", "............", "kkkkkkkkkk..", ".kiiiiiiikk.", "...kiiik....", "...kiiik....", "..kiiiiik...", "..kkkkkkk...", "............"],
    "eye": ["............", "............", "...vvvvvv...", "..vwwwwwwv..", ".vwwvvvvwwv.", "vwwvvkkvvwwv", "vwwvvkkvvwwv", ".vwwvvvvwwv.", "..vwwwwwwv..", "...vvvvvv...", "............", "............"],
    "quarrel": ["............", "....rrrr....", "...rrrrrr...", "...rrwwrr...", "...rrwwrr...", "...rrwwrr...", "...rrwwrr...", "...rrrrrr...", "...rrwwrr...", "...rrwwrr...", "...rrrrrr...", "....rrrr...."],
    "sleep": ["......oooooo", "......owwwwo", "......ooowwo", ".......owwo.", "......owwooo", "ooooo.owwwwo", "owwwo.oooooo", "ooowo.......", ".owo........", ".owooo......", ".owwwo......", ".ooooo......"],
    # one for everything people do at home, in the order of CitadelCrowd.PIPS
    "bowl": ["............", "...w...w....", "....w...w...", "...w...w....", "............", "kkkkkkkkkkkk", "kttttttttttk", ".kttttttttk.", ".kttttttttk.", "..kttttttk..", "...kkkkkk...", "............"],
    "pot": ["............", "....kkkk....", "...kiiiik...", ".kkkkkkkkkk.", "kiiiiiiiiiik", ".kiiiiiiiik.", ".kiiiiiiiik.", ".kiiiiiiiik.", ".kiiiiiiiik.", "..kkkkkkkk..", "..y.yy.yy...", "............"],
    "swords": ["kk........kk", "kwk......kwk", ".kwk....kwk.", "..kwk..kwk..", "...kwkkwk...", "....kwwk....", "....kwwk....", ".k.kwkkwk.k.", ".kkwk..kwkk.", "..ktk..ktk..", ".ktkkkkkktk.", ".kk......kk."],
    "words": ["............", ".kkkkkkkkkk.", "kwwwwwwwwwwk", "kwwwwwwwwwwk", "kwkkwkkwkkwk", "kwwwwwwwwwwk", "kwwwwwwwwwwk", ".kkkwwkkkkk.", "...kwk......", "...kk.......", "............", "............"],
    "candle": [".....y......", "....yyy.....", "....yoy.....", ".....y......", "...kkkkk....", "...kwwwk....", "...kwwwk....", "...kwwwk....", "...kwwwk....", ".kkkkkkkkk..", ".ktttttttk..", ".kkkkkkkkk.."],
    "cloud": ["............", "....kkkk....", "...kiiiik...", ".kkiiiiiikk.", "kiiiiiiiiiik", "kiiiiiiiiiik", ".kkkkkkkkkk.", "............", "..b..b..b...", ".b..b..b....", "............", "............"],
    "letter": ["............", "............", "kkkkkkkkkkkk", "kwkwwwwwwkwk", "kwwkwwwwkwwk", "kwwwkwwkwwwk", "kwwwwkkwwwwk", "kwwwwwwwwwwk", "kwwwwwwwwwwk", "kkkkkkkkkkkk", "............", "............"],
    "seat": ["............", "............", "..kkkkkkk...", "..kwwwwwkkk.", "..kttttttk.k", "..kttttttk.k", "..ktttttkkk.", "..kttttk....", "...kkkk.....", ".kkkkkkkkk..", "............", "............"],
    "cross": ["............", "....kkkk....", "....krrk....", "....krrk....", ".kkkkrrkkkk.", ".krrrrrrrrk.", ".krrrrrrrrk.", ".kkkkrrkkkk.", "....krrk....", "....krrk....", "....kkkk....", "............"],
    "shovel": ["........kkk.", "........ktk.", ".......ktkk.", "......ktk...", ".....ktk....", ".kk.ktk.....", ".kikkk......", "kiiik.......", "kiiiik......", "kiiiik......", ".kiik.......", "..kk........"],
    "saw": ["............", "kkkk........", "ktttkkkkkkk.", "kt.tkiiiiiik", "ktttkiiiiiik", "kkkkkiiiiik.", "....kk.kk.k.", "............", ".tttttttttt.", ".t.tttt.ttt.", ".tttttttttt.", "............"],
    "gem": ["............", "...kkkkkk...", "..kwcccdbk..", ".kwcccddbk..", ".kkkkkkkkk..", ".kccccddbk..", "..kcccdbk...", "...kccbk....", "....kbk.....", ".....k......", "............", "............"],
    "map": ["............", ".kk..kk..kk.", "kwwkkiikkwwk", "kwwwkiiikwwk", "kwrwkiiikwwk", "kwwwkriikwwk", "kwwwkirikrwk", "kwwwkiirkwwk", "kwwwkiiikwwk", ".kkwkikkkwkk", "...kkk..kk..", "............"],
    "book": ["............", ".kkkk..kkkk.", "kwwwwkkwwwwk", "kwiiwkkwiiwk", "kwwwwkkwwwwk", "kwiiwkkwiiwk", "kwwwwkkwwwwk", "kwwwwkkwwwwk", ".kkkwkkwkkk.", "....kkkk....", "............", "............"],
    "no": ["............", "...rrrrrr...", "..rr....rr..", ".rrrr....rr.", ".rr.rr...rr.", ".rr..rr..rr.", ".rr...rr.rr.", ".rr....rrrr.", "..rr....rr..", "...rrrrrr...", "............", "............"],
}
INK = {"b": "123a5a", "c": "58bdf0", "d": "2f86bd", "w": "f4fbff", "y": "ffd34d", "k": "1a1420", "i": "9aa6b5", "v": "8b6df0", "r": "e23b52", "o": "2b3a66", "t": "a8763f"}

if __name__ == "__main__":
    all_tiles = TILES[:24] + MINE
    rows = (len(all_tiles) + COLS - 1) // COLS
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
