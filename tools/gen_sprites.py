#!/usr/bin/env python3
"""Draws every character sprite as palette-index art. Needs numpy + Pillow.

The PNGs it writes are already in assets/, so you only need this to change the art:
    python3 tools/gen_sprites.py
Each opaque pixel stores a palette index (0-15) in its red channel as index*16+8.
The billboard shader looks that index up in a 16-colour strip per character.
"""
import json, math, sys
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets"

# palette slots
OL = 0
SKIN, HAIR, CLOTH = (1, 2, 3), (4, 5, 6), (7, 8, 9)
TRIM, METAL = (10, 10, 11), (12, 12, 13)
WOOD, GLOW = (14, 14, 14), (15, 15, 15)

STATES = [("idle", 4), ("walk", 4), ("attack", 4), ("weapon_swing", 4), ("block", 2), ("hit", 2), ("death", 4)]
FPV = sum(n for _, n in STATES)          # frames per view
LIGHT = np.array([-0.55, -0.83])


class Canvas:
    def __init__(self, size, scale, rot=0.0, pivot=(24, 44), shift=(0, 0)):
        self.size, self.px = size, np.full((size, size), -1, int)
        ys, xs = np.mgrid[0:size, 0:size] + 0.5
        # pixel -> rig space (48-unit canvas, feet at y=45)
        x = (xs - size / 2) / scale + 24 - shift[0]
        y = (ys - size) / scale + 48 - shift[1]
        c, s = math.cos(-rot), math.sin(-rot)
        dx, dy = x - pivot[0], y - pivot[1]
        self.x, self.y = pivot[0] + dx * c - dy * s, pivot[1] + dx * s + dy * c

    def _put(self, m, tone, ramp):
        idx = np.where(tone > 0.38, ramp[2], np.where(tone < -0.30, ramp[0], ramp[1]))
        self.px[m] = idx[m]

    def ell(self, cx, cy, rx, ry, ramp, bias=0.0):
        nx, ny = (self.x - cx) / rx, (self.y - cy) / ry
        self._put(nx * nx + ny * ny <= 1.0, nx * LIGHT[0] + ny * LIGHT[1] + bias, ramp)

    def cap(self, x0, y0, x1, y1, r0, r1, ramp, bias=0.0, edge=False):
        vx, vy = x1 - x0, y1 - y0
        l2 = vx * vx + vy * vy + 1e-9
        t = np.clip(((self.x - x0) * vx + (self.y - y0) * vy) / l2, 0, 1)
        r = r0 + (r1 - r0) * t
        nx, ny = (self.x - x0 - vx * t) / r, (self.y - y0 - vy * t) / r
        d = np.hypot(nx, ny)
        if edge:
            self.px[(d <= (r + 0.95) / r) & (self.px >= 0)] = OL
        self._put(d <= 1.0, nx * LIGHT[0] + ny * LIGHT[1] + bias, ramp)

    def poly(self, pts, ramp, bias=0.0):
        inside = np.zeros_like(self.px, bool)
        n = len(pts)
        for i in range(n):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
            cond = (ay > self.y) != (by > self.y)
            with np.errstate(divide="ignore", invalid="ignore"):
                xi = (bx - ax) * (self.y - ay) / (by - ay + 1e-12) + ax
            inside ^= cond & (self.x < xi)
        a = np.array(pts, float)
        cx, cy = a[:, 0].mean(), a[:, 1].mean()
        hw, hh = max(np.ptp(a[:, 0]) / 2, 1), max(np.ptp(a[:, 1]) / 2, 1)
        self._put(inside, (self.x - cx) / hw * LIGHT[0] + (self.y - cy) / hh * LIGHT[1] * 0.6 + bias, ramp)

    def dot(self, x, y, idx, w=1, h=1):
        self.px[(abs(self.x - x) <= w / 2) & (abs(self.y - y) <= h / 2)] = idx

    def outline(self):
        o = self.px >= 0
        g = np.zeros_like(o)
        g[1:] |= o[:-1]; g[:-1] |= o[1:]; g[:, 1:] |= o[:, :-1]; g[:, :-1] |= o[:, 1:]
        self.px[g & ~o] = OL


# ---------------------------------------------------------------- poses
def base():
    return dict(bob=0, lean=0, fa=(-3.2, 0), fb=(3.0, -0.6), mh=(-6.5, 29.5), oh=(6.8, 29.0),
                wa=-112, rot=0, shift=(0, 0), hdx=0, hdy=0, blink=False)


def pose(state, f):
    p = base()
    if state == "idle":
        p.update(bob=[0, 0, 0.9, 0.9][f], hdy=[0, 0, 0.4, 0][f], blink=f == 3)
    elif state == "walk":
        s = [1, 0, -1, 0][f]
        p.update(bob=[0.6, -0.6, 0.6, -0.6][f], fa=(-3 + 4.2 * s, [0, -1.8, 0, 0][f]),
                 fb=(3 - 4.2 * s, [0, 0, 0, -1.8][f]), mh=(-6.0 - 2.4 * s, 29), oh=(6.6 + 1.6 * s, 29),
                 lean=0.8, wa=-112 + 7 * s)
    elif state == "attack":            # thrust, shot or cast
        p.update(lean=[-1.6, -2.4, 3.2, 1.4][f], mh=[(-8.5, 26), (-9.5, 25), (7.5, 26), (3, 27.5)][f],
                 oh=[(7.5, 26), (8, 25.5), (5.5, 28), (6, 28)][f], wa=[-14, -6, 0, -22][f],
                 fa=(-4.5, 0), fb=([3, 3, 6.5, 5][f], 0), bob=[0, 0.5, 1, 0.5][f])
    elif state == "weapon_swing":      # overhead slash
        p.update(lean=[-1.8, -2.4, 3, 2][f], mh=[(-8, 21), (-6.5, 18.5), (8, 27), (6.5, 32)][f],
                 oh=[(6, 28), (6.5, 27), (2, 30), (2, 30)][f], wa=[-112, -140, 6, 48][f],
                 fa=(-4.5, 0), fb=([2.5, 3, 6, 5.5][f], 0), bob=[0, -0.6, 1.2, 1.2][f])
    elif state == "block":
        p.update(lean=[0.6, -0.8][f], mh=(-7, 28), oh=[(8.2, 25.5), (7.2, 25.5)][f], wa=-106,
                 fa=(-5, 0), fb=(4.6, 0), bob=[1.4, 2][f])
    elif state == "hit":
        p.update(lean=[-3.2, -1.8][f], mh=[(-9, 27), (-8, 28)][f], oh=[(4, 25), (5, 27)][f], wa=[-135, -122][f],
                 hdx=[-1.5, -0.8][f], bob=[0.5, 1][f], blink=True)
    elif state == "death":
        p.update(lean=[-2.5, -2, 0, 0][f], bob=[1, 4, 0, 0][f], rot=math.radians([0, -14, -58, -88][f]),
                 shift=[(0, 0), (1, 0), (8, -2), (17, -3)][f], mh=[(-8, 28), (-8, 31), (-8, 27), (-8, 25)][f],
                 oh=[(6, 28), (6, 32), (7, 27), (7, 25)][f], wa=[-120, -130, -100, -84][f], blink=True)
    return p


def torso(p):
    return 24 + p["lean"], 29 + p["bob"]


def hands(p):
    return ((24 + p["lean"] * 0.7 + p["mh"][0], p["mh"][1] + p["bob"]),
            (24 + p["lean"] * 0.7 + p["oh"][0], p["oh"][1] + p["bob"]))


# ---------------------------------------------------------------- bodies
def legs(c, p, ramp, boot, thick=2.3, hip=34.5):
    tx, _ = torso(p)
    hy = min(hip + p["bob"], 41)
    for (fx, fy), s in ((p["fb"], 1), (p["fa"], -1)):
        c.cap(tx * 0.6 + 24 * 0.4 + s * 2.1, hy, 24 + fx, 42.5 + fy, thick, thick - 0.4, ramp, -0.15 if s > 0 else 0.05, edge=True)
        c.cap(24 + fx - 0.5, 43.4 + fy, 24 + fx + 1.7, 43.6 + fy, 1.9, 1.7, boot)


def arm(c, sx, sy, hx, hy, sleeve, skin=SKIN, r=2.0, edge=True, glove=None):
    # a small elbow bend keeps arms from reading as sticks
    mx, my = (sx + hx) / 2 - 0.8, (sy + hy) / 2 + 1.2
    c.cap(sx, sy, mx, my, r, r - 0.1, sleeve, edge=edge)
    c.cap(mx, my, hx, hy, r - 0.1, r - 0.4, sleeve if glove else skin, edge=edge)
    c.ell(hx, hy, 1.8, 1.8, glove or skin, 0.2)


def body(kind):
    def draw(c, p, back):
        tx, ty = torso(p)
        (mx, my), (ox, oy) = hands(p)
        sh = ty - 5.2
        gob = kind.startswith("goblin")
        if kind == "chief":
            return chief_body(c, p, back)
        if gob:
            tx, sh = tx, sh + 5
        skirt = kind in ("tunic", "apron", "robe")
        sleeve = {"tunic": CLOTH, "apron": CLOTH, "vest": TRIM, "robe": CLOTH, "mail": METAL, "plate": METAL}.get(kind, SKIN)
        far = lambda: arm(c, tx + 4.6, sh + 0.6, ox, oy, sleeve, glove=WOOD if kind in ("mail", "plate") else None)
        near = lambda: arm(c, tx - 4.8, sh + 0.8, mx, my, sleeve, glove=WOOD if kind in ("mail", "plate") else None)
        if kind == "plate" and not back:
            c.poly([(tx - 7, sh - 1), (tx + 3, sh - 1), (tx + 1, 41), (tx - 9.5, 42)], CLOTH, -0.35)
        far() if not back else near()
        legs(c, p, SKIN if gob else TRIM if kind != "robe" else CLOTH, WOOD if not gob else SKIN, 2.0 if gob else 2.3, 37 if gob else 34.5)
        if gob:
            c.ell(tx, ty + 4, 5.0, 5.0, SKIN)
            c.poly([(tx - 5, ty + 5), (tx + 5, ty + 5), (tx + 4.6, ty + 10.5), (tx + 1, ty + 9), (tx - 1.5, ty + 11), (tx - 4.8, ty + 9.4)], CLOTH, -0.1)
            c.dot(tx, ty + 5.4, 14, 9.5, 1.1)
            if kind == "goblin_leather":
                c.poly([(tx - 5, sh - 0.5), (tx + 4.8, sh - 0.5), (tx + 4.6, ty + 5), (tx - 4.8, ty + 5)], CLOTH, 0.15)
                c.dot(tx + 0.5, ty + 2, 14, 1, 7)
            if kind == "goblin_robe":
                c.poly([(tx - 4.6, sh - 0.8), (tx + 4.4, sh - 0.8), (tx + 6, 43), (tx - 6, 43)], CLOTH, 0.05)
                c.dot(tx + 0.4, ty + 6, 15, 1, 1); c.dot(tx + 0.4, ty + 9, 15, 1, 1)
        elif kind == "robe":
            c.poly([(tx - 5.2, sh - 1.2), (tx + 5, sh - 1.2), (tx + 6.6, 42.6), (tx - 6.8, 42.6)], CLOTH)
            c.dot(tx, ty + 3.4, 10, 11, 1.8)
            if not back:
                c.poly([(tx + 0.2, sh), (tx + 2.4, sh), (tx + 2.8, 42), (tx + 0.4, 42)], TRIM, 0.4)
        else:
            top = METAL if kind in ("mail", "plate") else CLOTH
            c.poly([(tx - 5.8, sh - 1), (tx + 5.6, sh - 1), (tx + 5.0, ty + 5.5), (tx - 5.2, ty + 5.5)], top, 0.12)
            if skirt:
                c.poly([(tx - 5.3, ty + 4), (tx + 5.1, ty + 4), (tx + 6.2, ty + 9.6), (tx - 6.4, ty + 9.6)], CLOTH, -0.12)
            c.dot(tx, ty + 4.4, 14, 11, 1.7)
            if not back:
                c.dot(tx + 1.4, ty + 4.4, 13, 1.7, 1.7)
            if kind == "apron" and not back:
                c.poly([(tx - 2.6, sh + 1), (tx + 4.2, sh + 1), (tx + 5.2, ty + 8.8), (tx - 3.2, ty + 8.8)], TRIM, 0.55)
            if kind == "vest":
                c.poly([(tx - 5.6, sh - 2), (tx + 5.6, sh - 2), (tx + 4, sh + 1.8), (tx + 0.5, sh + 3), (tx - 5, sh + 1.4)], TRIM, 0.4)
            if kind == "mail":
                for yy in range(int(sh) + 1, int(ty) + 4, 2):
                    for xx in range(int(tx) - 4, int(tx) + 6, 2):
                        c.dot(xx + (yy // 2 % 2) + 0.5, yy + 0.5, 12)
                c.poly([(tx - 5.4, ty + 4.8), (tx + 5.2, ty + 4.8), (tx + 5.6, ty + 9), (tx - 5.8, ty + 9)], CLOTH)
            if kind == "plate":
                c.dot(tx + 0.8, ty - 1, 13, 1.1, 7)
                c.poly([(tx - 5.4, ty + 4.8), (tx + 5.2, ty + 4.8), (tx + 5.2, ty + 8), (tx - 5.6, ty + 8)], METAL, -0.2)
                if back:
                    c.poly([(tx - 6, sh - 1), (tx + 6, sh - 1), (tx + 7.2, 42), (tx - 7, 42.6)], CLOTH)
        near() if not back else far()
        if kind == "plate":
            c.ell(tx - 5.4, sh + 0.4, 3.3, 2.7, METAL, 0.25); c.ell(tx + 5.2, sh + 0.2, 2.9, 2.4, METAL, 0.1)
        if kind == "mail":
            c.ell(tx - 5.3, sh + 0.4, 2.7, 2.2, WOOD)
    return draw


def chief_body(c, p, back):
    tx, ty = torso(p)
    (mx, my), (ox, oy) = hands(p)
    sh = ty - 5.5
    far = lambda: arm(c, tx + 6.4, sh, ox + 1, oy, SKIN, r=2.9)
    near = lambda: arm(c, tx - 6.6, sh + 0.3, mx - 1, my, SKIN, r=3.1)
    far() if not back else near()
    legs(c, p, CLOTH, WOOD, 3.0, 35)
    c.ell(tx, ty - 0.5, 8.2, 7.4, SKIN, 0.05)
    c.ell(tx + 0.6, ty + 3, 6.6, 4.8, SKIN, 0.15)
    c.poly([(tx - 7.4, ty + 4), (tx + 7.2, ty + 4), (tx + 7.6, ty + 11), (tx + 2, ty + 9.4), (tx - 1.5, ty + 12), (tx - 7.6, ty + 10)], CLOTH, -0.05)
    c.dot(tx, ty + 4.6, 14, 14.5, 2)
    if not back:
        c.ell(tx + 1, ty + 4.7, 1.7, 1.7, METAL, 0.3)
        c.poly([(tx - 7, sh - 1), (tx - 4.4, sh - 2), (tx + 6, ty + 3), (tx + 4, ty + 4)], WOOD)
        c.dot(tx + 3.2, ty - 2.4, 1, 2.4, 0.9)     # old scar
    near() if not back else far()
    for s, r in ((-1, 4.4), (1, 3.7)):
        c.ell(tx + s * 7.0, sh - 0.6, r, r * 0.8, METAL, 0.2)
        c.cap(tx + s * 7.4, sh - 3, tx + s * 9.4, sh - 6.6, 1.3, 0.4, TRIM, 0.6)


# ---------------------------------------------------------------- heads
def face(c, hx, hy, p, eye=0):
    ey = hy + 1.4
    for x in (hx + 0.6, hx + 4.4):
        c.dot(x, ey + (0.5 if p["blink"] else 0), eye, 1.1, 1.1 if p["blink"] else 2.2)
    c.dot(hx + 3.0, hy + 4.5, 1, 1.9, 0.9)


def head(kind):
    def draw(c, p, back):
        tx, ty = torso(p)
        hx, hy = tx + 0.6 + p["hdx"], ty - 12.6 + p["hdy"]
        if kind.startswith("goblin"):
            hy += 6.5
            for s, k in ((-1, 1.0), (1, 0.8)):
                c.poly([(hx + s * 5, hy - 2.4), (hx + s * (6.5 + 6 * k), hy - 3.6), (hx + s * 5.4, hy + 2.2)], SKIN, -0.1 * s)
            c.ell(hx, hy, 6.9, 5.7, SKIN)
            if not back:
                c.poly([(hx + 1.6, hy + 0.4), (hx + 7.6, hy + 2.3), (hx + 2, hy + 3)], SKIN, 0.5)
                for x in (hx - 0.6, hx + 3.6):
                    c.dot(x, hy - 0.6, 15, 2.1, 1.3 if p["blink"] else 2.0)
                    c.dot(x + 0.5, hy - 0.4, 0, 1, 1.4)
                c.dot(hx + 2, hy + 4, 0, 4.6, 0.9); c.dot(hx + 0.4, hy + 3.6, 13); c.dot(hx + 3.8, hy + 3.6, 13)
            if kind == "goblin_cap":
                c.poly([(hx - 7, hy - 1.4), (hx - 4.5, hy - 6.6), (hx + 4, hy - 6.8), (hx + 6.8, hy - 1.6)], WOOD)
                c.dot(hx, hy - 1.9, 12, 13, 1.1)
            if kind == "goblin_skull":
                c.ell(hx, hy - 4.2, 5.4, 4.0, TRIM, 0.75)
                c.dot(hx + 0.6, hy - 3.8, 0, 1.8, 2); c.dot(hx + 3.8, hy - 3.8, 0, 1.4, 2)
                for s in (-1, 1):
                    c.cap(hx + s * 4, hy - 6.4, hx + s * 7.4, hy - 10.6, 1.0, 0.4, WOOD)
            return
        if kind == "chief":
            for s in (-1, 1):
                c.poly([(hx + s * 5, hy - 0.8), (hx + s * 11, hy - 2), (hx + s * 5.6, hy + 3)], SKIN, -0.1 * s)
            c.ell(hx + 0.4, hy + 0.6, 6.6, 6.2, SKIN)
            c.ell(hx + 1.6, hy + 4.2, 5.2, 3.0, SKIN, 0.1)
            c.poly([(hx - 7, hy - 0.6), (hx - 6, hy - 6), (hx - 1, hy - 8.2), (hx + 5, hy - 6.6), (hx + 7.4, hy - 0.8)], METAL, 0.05)
            c.dot(hx, hy - 1.0, 14, 14, 1.4)
            for s in (-1, 1):
                c.cap(hx + s * 5.4, hy - 5, hx + s * 9.8, hy - 7, 1.9, 1.3, TRIM, 0.55)
                c.cap(hx + s * 9.8, hy - 7, hx + s * 10.6, hy - 11.6, 1.3, 0.4, TRIM, 0.7)
            if not back:
                for x in (hx - 0.2, hx + 4.4):
                    c.dot(x, hy + 1.2, 15, 2.2, 1.2)
                c.dot(hx + 2, hy + 5, 0, 6.4, 0.9)
                for x in (hx - 0.8, hx + 4.8):
                    c.cap(x, hy + 5.2, x, hy + 2.9, 0.8, 0.5, METAL, 0.9)
            return
        long_ = kind in ("long", "braid", "pony")
        if long_ and not back:
            c.cap(hx - 3.4, hy, hx - 5.4, hy + (9 if kind == "long" else 5), 4.4, 2.6, HAIR, -0.35)
        c.ell(hx, hy, 6.9, 6.7, SKIN if kind != "hood" else CLOTH)
        if not back:
            if kind != "hood":
                c.ell(hx - 4.9, hy + 1.3, 1.4, 1.8, SKIN, -0.2)
            face(c, hx, hy, p)
        # hair on top
        if kind == "hood":
            c.ell(hx - 0.6, hy - 0.4, 7.9, 7.8, CLOTH)
            c.cap(hx - 5, hy - 4.6, hx - 8, hy - 2.4, 2.2, 0.8, CLOTH)
            if not back:
                c.ell(hx + 2.4, hy + 1.2, 5.2, 5.2, SKIN); face(c, hx + 0.6, hy, p)
        elif kind == "bald":
            if back:
                c.ell(hx, hy + 2.6, 7.0, 4.0, HAIR, -0.1)
            else:
                c.poly([(hx - 5.4, hy + 1.4), (hx - 2.6, hy + 3), (hx + 6.4, hy + 3), (hx + 5.4, hy + 9), (hx + 1.5, hy + 10.4), (hx - 3, hy + 8.2)], HAIR)
                c.dot(hx + 3, hy + 4.4, 1, 3, 0.9)
                c.dot(hx + 0.6, hy - 0.8, 4, 2.4, 0.9); c.dot(hx + 4.6, hy - 0.8, 4, 2.4, 0.9)
        else:
            if back:
                c.ell(hx, hy - 0.2, 7.4, 7.2, HAIR)
            else:
                c.poly([(hx - 7.3, hy + 2.6), (hx - 7.2, hy - 3), (hx - 4, hy - 7), (hx + 2, hy - 7.6), (hx + 6.4, hy - 4.4), (hx + 7, hy - 0.4),
                        (hx + 4.6, hy - 2.2), (hx + 1.4, hy - 1.4), (hx - 1.6, hy - 2.2), (hx - 3.2, hy + 0.2), (hx - 4, hy + 2)], HAIR, 0.1)
            if kind == "spiky":
                for a, l in ((-150, 5), (-118, 6), (-88, 5.6), (-58, 5), (-30, 3.6)):
                    r = math.radians(a)
                    c.cap(hx + 4.6 * math.cos(r), hy + 4.6 * math.sin(r), hx + (4.6 + l) * math.cos(r - 0.22), hy + (4.6 + l) * math.sin(r - 0.22), 2.5, 0.5, HAIR, 0.15)
            if kind == "bob":
                c.cap(hx - 5.4, hy - 1, hx - 5.6, hy + 5.4, 2.7, 2.5, HAIR)
                c.cap(hx + 6.0, hy - 2, hx + 6.4, hy + 4.4, 1.4 if not back else 2.7, 1.2 if not back else 2.5, HAIR)
            if kind == "bun":
                c.ell(hx - 3.6, hy - 8, 3.6, 3.3, HAIR, 0.1); c.dot(hx - 2.6, hy - 5.6, 15, 3.4, 1)
            if kind == "pony":
                bx = hx - 7 if not back else hx
                c.cap(bx, hy - 3.6, bx - (2.4 if not back else 0), hy + 7, 2.6, 1.0, HAIR, 0, edge=True)
                c.dot(bx, hy - 3.6, 15, 2.6, 1.4)
            if kind == "long":
                c.cap(hx - 5.6, hy, hx - 6.2, hy + 8.4, 2.4, 1.6, HAIR)
                if back:
                    c.poly([(hx - 7, hy), (hx + 7, hy), (hx + 5.6, hy + 11), (hx - 6, hy + 11.6)], HAIR, -0.1)
            if kind == "braid":
                bx = hx - 5.2 if not back else hx + 1
                for i in range(4):
                    c.ell(bx - 0.4 * i, hy + 4 + i * 2.7, 2.3 - i * 0.25, 1.9, HAIR, 0.2 * (-1) ** i)
                c.dot(bx - 1.6, hy + 14, 15, 2, 1.2)
            if kind == "crop":
                c.dot(hx - 6.4, hy + 2.4, 4, 1.4, 2.4)
    return draw


HEAD_BAND = None


# ---------------------------------------------------------------- held things
def along(hx, hy, a, d, n=0.0):
    r = math.radians(a)
    return hx + math.cos(r) * d - math.sin(r) * n, hy + math.sin(r) * d + math.cos(r) * n


def weapon(kind):
    def draw(c, p, back):
        (hx, hy), (ox, oy) = hands(p)
        a = p["wa"]
        P = lambda d, n=0.0: along(hx, hy, a, d, n)
        if kind == "sword":
            c.cap(*P(-2.4), *P(1.6), 0.9, 0.9, WOOD); c.cap(*P(2, -2.6), *P(2, 2.6), 0.9, 0.9, TRIM, 0.6)
            c.cap(*P(3), *P(14.5), 1.35, 0.7, METAL, 0.2)
        elif kind == "greatsword":
            c.cap(*P(-3.4), *P(1.8), 1.0, 1.0, WOOD); c.cap(*P(2.2, -3.4), *P(2.2, 3.4), 1.1, 1.1, GLOW)
            c.cap(*P(3.2), *P(18), 1.8, 0.8, METAL, 0.2)
        elif kind == "spear":
            c.cap(*P(-10), *P(13), 0.85, 0.85, WOOD)
            c.poly([P(12, -1.9), P(19, 0), P(12, 1.9)], METAL, 0.2)
        elif kind == "fork":
            c.cap(*P(-9), *P(11), 0.85, 0.85, WOOD); c.cap(*P(11, -2.6), *P(11, 2.6), 0.75, 0.75, METAL)
            for n in (-2.6, 0, 2.6):
                c.cap(*P(11, n), *P(16.5, n), 0.7, 0.5, METAL, 0.3)
        elif kind == "axe":
            c.cap(*P(-4), *P(13), 0.95, 0.95, WOOD)
            c.poly([P(8, 0), P(7, 5.6), P(11, 6.6), P(15, 5), P(13.4, 0)], METAL, 0.15)
        elif kind == "club":
            c.cap(*P(-2), *P(11), 0.9, 2.6, WOOD); c.dot(*P(9, 1.4), 12, 1.6, 1.6); c.dot(*P(11.5, -0.8), 12, 1.6, 1.6)
        elif kind == "cleaver":
            c.cap(*P(-3), *P(4), 1.1, 1.1, WOOD)
            c.poly([P(4, -1.6), P(17, -2.6), P(19, 0.5), P(15, 5.4), P(4, 3.4)], METAL, 0.1)
            c.dot(*P(14.6, 1.4), 0, 1.6, 1.6)
        elif kind == "bow":
            # carried in the off hand, string side toward the archer
            aim = {-14: -6, -6: 0, 0: 0}.get(a, -30)
            pull = 5.0 if a in (-14, -6) else 0.6
            Q = lambda d, n: along(ox, oy, aim, d, n)
            pts = [Q(-3.2, -9.5), Q(0.8, -5.2), Q(1.8, 0), Q(0.8, 5.2), Q(-3.2, 9.5)]
            for u, v in zip(pts, pts[1:]):
                c.cap(*u, *v, 1.05, 1.05, WOOD)
            for u in (pts[0], pts[-1]):
                c.cap(*u, *Q(-3.2 - pull, 0), 0.5, 0.5, METAL, 0.9)
            if pull > 1:
                c.cap(*Q(-3.2 - pull, 0), *Q(6, 0), 0.6, 0.6, TRIM, 0.7); c.dot(*Q(6.5, 0), 13, 2, 2)
        elif kind == "staff":
            tip = a if a > -60 or p["rot"] else -97
            S = lambda d, n=0.0: along(hx, hy, tip, d, n)
            c.cap(*S(-11), *S(12), 0.95, 0.95, WOOD)
            c.cap(*S(12, -2.4), *S(16, -2.4), 0.8, 0.6, WOOD); c.cap(*S(12, 2.4), *S(16, 2.4), 0.8, 0.6, WOOD)
            c.cap(*S(12, -2.4), *S(12, 2.4), 0.8, 0.8, WOOD); c.ell(*S(15.4), 2.0, 2.0, GLOW)
        elif kind == "stub":              # shattered blade
            c.cap(*P(-2.4), *P(1.6), 0.9, 0.9, WOOD); c.cap(*P(2, -2.4), *P(2, 2.4), 0.9, 0.9, TRIM, 0.6)
            c.poly([P(3, -1.3), P(6.8, -1.2), P(5.2, 0.2), P(7.4, 1.3), P(3, 1.3)], METAL, 0.2)
    return draw


def offhand(kind):
    def draw(c, p, back):
        _, (ox, oy) = hands(p)
        if kind == "round":
            c.ell(ox + 0.6, oy, 5.4, 6.2, WOOD); c.ell(ox + 0.6, oy, 4.2, 5.0, CLOTH if not back else TRIM, 0.05)
            if not back:
                c.ell(ox + 0.9, oy, 1.7, 1.9, METAL, 0.3)
        elif kind == "kite":
            c.poly([(ox - 5, oy - 6.6), (ox + 5.6, oy - 6.6), (ox + 5.2, oy + 2), (ox + 0.4, oy + 8.8), (ox - 4.6, oy + 2)], METAL)
            c.poly([(ox - 3.6, oy - 5.2), (ox + 4.2, oy - 5.2), (ox + 3.8, oy + 1.4), (ox + 0.4, oy + 6.4), (ox - 3.2, oy + 1.4)], CLOTH if not back else WOOD, 0.1)
            if not back:
                c.dot(ox + 0.4, oy - 0.8, 13, 1.2, 9); c.dot(ox + 0.4, oy - 2, 13, 6, 1.2)
        elif kind == "door":              # the chieftain's looted gate
            c.poly([(ox - 5.6, oy - 9), (ox + 6.6, oy - 8.4), (ox + 6.4, oy + 9), (ox - 5.4, oy + 9.6)], WOOD)
            for x in (-2.0, 1.6):
                c.dot(ox + x, oy, 0, 0.7, 18)
            for y in (-5.4, 5.6):
                c.dot(ox + 0.4, oy + y, 12, 12, 1.8); c.dot(ox - 3.6, oy + y, 13); c.dot(ox + 4.4, oy + y, 13)
    return draw


def aura(kind):
    def draw(c, p, back):
        tx, ty = torso(p)
        if kind == "rune":
            for x, y in ((0, -2), (-1.2, -0.6), (1.2, -0.6), (0, 0.9), (0, 2.4), (-1.6, 2.2), (1.6, 2.2)):
                c.dot(tx + 0.8 + x, ty + y - 1, 15, 1.1, 1.1)
    draw.no_outline = True
    return draw


VARIANTS = {}
for k in ("tunic", "apron", "vest", "robe", "mail", "plate", "goblin", "goblin_leather", "goblin_robe"):
    VARIANTS["body_" + k] = body(k)
for k in ("crop", "spiky", "long", "pony", "bun", "bald", "bob", "braid", "hood", "goblin", "goblin_cap", "goblin_skull"):
    VARIANTS["head_" + k] = head(k)
for k in ("sword", "greatsword", "spear", "fork", "axe", "bow", "staff", "stub", "club"):
    VARIANTS["main_" + k] = weapon(k)
for k in ("round", "kite"):
    VARIANTS["off_" + k] = offhand(k)
VARIANTS["aura_rune"] = aura("rune")
BOSS = {"body_chief": body("chief"), "head_chief": head("chief"), "main_cleaver": weapon("cleaver"), "off_door": offhand("door")}


def frames():
    for back in (False, True):
        for st, n in STATES:
            for f in range(n):
                yield st, f, back


def bake(variants, cell, scale, cols, name):
    total = len(variants) * FPV * 2
    rows = math.ceil(total / cols)
    img = np.zeros((rows * cell, cols * cell, 4), np.uint8)
    i, meta = 0, {}
    for vname, fn in variants.items():
        meta[vname] = i // (FPV * 2)
        for st, f, back in frames():
            p = pose(st, f)
            c = Canvas(cell, scale, p["rot"], shift=p["shift"])
            fn(c, p, back)
            if not getattr(fn, "no_outline", False):
                c.outline()
            r, k = divmod(i, cols)
            o = c.px >= 0
            block = img[r * cell:(r + 1) * cell, k * cell:(k + 1) * cell]
            block[o] = np.stack([c.px[o] * 16 + 8] * 3 + [np.full(o.sum(), 255)], 1)
            i += 1
    Image.fromarray(img).save(OUT / f"{name}.png", optimize=True)
    start, s0 = {}, 0
    for st, n in STATES:
        start[st] = [s0, n]; s0 += n
    json.dump({"cell": cell, "cols": cols, "rows": rows, "frames_per_view": FPV, "states": start, "variants": meta},
              open(OUT / f"{name}.json", "w"), indent=1)
    print(name, img.shape, len(variants), "variants")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    bake(VARIANTS, 48, 1.0, 42, "sprites")
    bake(BOSS, 96, 1.75, 16, "boss")
