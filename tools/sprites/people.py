"""Clothes, armour and heads. Every shape is placed by hand; the canvas only keeps the pixels clean."""
import math
from rig import bend, CX, FOOT

SH, HIP = 31, 45            # shoulder line and hip line of someone standing still


# ------------------------------------------------------------------ frame of reference
class Fig:
    """A canvas plus the numbers every garment asks for."""

    def __init__(self, c, p, back, goblin=0.0):
        self.c, self.p, self.back = c, p, back
        self.b = p["bob"]
        self.drop = goblin                     # how far the shoulders sit below a human's
        self.sy = SH + self.b + goblin
        self.hy = min(HIP + self.b * 0.8 + goblin * 0.38, 55)
        self.lean = p["lean"]
        self.f = -1 if back else 1

    def torso(self):
        """Local x from the spine, y from the shoulder line down. Leaning shears, so pixel rows stay rows."""
        span = self.hy - self.sy
        stretch = span / (HIP - SH) if self.drop == 0 else 1.0

        def w(x, y):
            up = max(0.0, 1 - y / 14.0)
            low = max(0.0, (y - 14.0) / 10.0)
            return CX + round(self.lean * up * 2) / 2 + x + self.p["sway"] * low, self.sy + (y * stretch if y < 14 else span + (y - 14))
        return self.c.at(w)

    def abs(self):
        return self.c.at(lambda x, y: (x, y))

    def shoulder(self, near):
        s = 4.7 if near else -4.6
        x = CX + self.lean + (-s if not self.back else s)
        return x, self.sy + 2.2

    # -- limbs
    def leg(self, near, ramp="P", levels=(1, 2, 3), boot="W", boot_h=6.0, r=2.05, thigh=None, foot=True):
        c = self.abs()
        fx, lift = self.p["nf"] if near else self.p["ff"]
        hx = CX + self.lean * 0.25 + (-2.8 if near != self.back else 2.8)
        ax, ay = fx - 0.4, FOOT - 3.0 - lift
        l = 6.15 - self.drop * 0.12
        l = max(l, math.hypot(ax - hx, ay - self.hy + 0.5) / 1.99)
        kx, ky = bend(hx, self.hy - 0.5, ax, ay, l, l, 1)
        lv = levels if near else tuple(max(0, k - 1) for k in levels)
        c.limb(hx, self.hy - 0.5, kx, ky, thigh or r + 0.3, r, ramp, lv, edge="K")
        c.limb(kx, ky, ax, ay, r, r - 0.4, ramp, lv)
        if boot:
            t = min(1.0, boot_h / 8.0)
            bl = (0, 1, 2) if boot == 'W' else levels if near else tuple(max(0, k - 1) for k in levels)
            c.limb(ax + (kx - ax) * t, ay + (ky - ay) * t, ax, ay, r + 0.15, r - 0.1, boot, bl)
            if foot:
                c.poly([(ax - 2.6, ay - 0.6), (ax + 1.6, ay - 0.6), (ax + 4.3, ay + 1.6), (ax + 4.5, ay + 3.0), (ax - 2.6, ay + 3.0)], boot + str(bl[1]))
                c.line(ax - 2.0, ay + 2.7, ax + 4.0, ay + 2.7, boot + "0", 0.4)
            if boot_h >= 5:
                x, y = ax + (kx - ax) * t, ay + (ky - ay) * t
                c.line(x - 2.2, y, x + 2.2, y, boot + str(bl[2]), 0.5)
        elif foot:
            c.poly([(ax - 2.2, ay), (ax + 1.6, ay - 0.2), (ax + 4.4, ay + 1.8), (ax + 4.4, ay + 3.0), (ax - 2.4, ay + 3.0)], ramp + str(lv[1]))

    def arm(self, near, sleeve="C", fore="S", glove=None, r=1.85, cuff=None, long=True, puff=0.0, hand=True):
        """Upper arm, elbow, forearm, fist. long: the sleeve reaches the wrist."""
        c = self.abs()
        sx, sy = self.shoulder(near)
        hx, hy = self.p["mh"] if near else self.p["oh"]
        hy += self.b * 0.5
        reach = math.hypot(hx - sx, hy - sy)
        l = max(7.0, reach / 1.96)
        raised = hy < sy + 1
        side = (-1 if near else 1) * (1 if not self.back else -1)
        if raised:
            side = -side if near else side
        if self.p["two"] and not near:
            side = -1
        ex, ey = bend(sx, sy, hx, hy, l, l, -side)
        lv = (1, 2, 3) if near else (0, 1, 2)
        f = sleeve if long else fore
        fl = lv if f != "S" or near else (1, 2, 3)
        c.limb(sx, sy, ex, ey, r + 0.35 + puff, r + puff * 0.6, sleeve, lv, edge=sleeve + "0" if sleeve in "CWMT" else "K1")
        c.limb(ex, ey, hx, hy, r - 0.05 + puff * 0.8, r - 0.45 + (puff * 0.9 if long else 0), f, fl)
        if not long:
            qx, qy = ex + (hx - ex) * 0.12, ey + (hy - ey) * 0.12
            c.limb(qx, qy, qx, qy, r + 0.35, r + 0.35, sleeve, lv)
        if cuff:
            qx, qy = ex + (hx - ex) * 0.45, ey + (hy - ey) * 0.45
            rx, ry = ex + (hx - ex) * 0.78, ey + (hy - ey) * 0.78
            c.limb(qx, qy, rx, ry, r + 0.25, r + 0.05, cuff, lv)
        if hand:
            c.limb(hx, hy, hx, hy, 1.7, 1.7, glove or "S", lv if glove else (1, 2, 3), edge="K1" if near else None)
        return ex, ey


def folds(c, pts_list, tone, ramps):
    for q in pts_list:
        c.poly(q, tone, only=ramps)


# ------------------------------------------------------------------ outfits
# Each draws: far arm, legs, torso, near arm. x is mirrored for the back view only where the cut needs it.
def dress_up(kind, slim=False):
    w = -0.8 if slim else 0.0

    def draw(c, p, back):
        g = Fig(c, p, back)
        L = OUTFITS[kind]
        L(g, w)
    return draw


def trousers(g, ramp="P", levels=(1, 2, 3), **k):
    g.leg(False, ramp, levels, **k)
    g.leg(True, ramp, levels, **k)


def chest(g, w, ramp, waist=4.1, broad=5.5, long=14, neck=True):
    c = g.torso()
    b, v = broad + w * 0.6, waist + w
    c.blob([(-b + 0.6, 0.2), (-2.6, -1.4), (2.6, -1.4), (b - 0.6, 0.2), (b, 3), (v + 0.4, 9), (v, long), (-v, long), (-v - 0.4, 9), (-b, 3)], ramp + "2")
    if not g.back:
        folds(c, [[(-b, 0.5), (-1.5, -1.4), (-1.2, 4), (-2.8, 8.5), (-v + 0.8, 8), (-b + 1, 4)]], ramp + "3", ramp)
        folds(c, [[(b - 1.8, 0), (b + 1, 2), (v + 1, 14), (v - 2.2, 14), (b - 3, 7)], [(-v, 11), (-1.2, 13), (-v, 14)]], ramp + "1", ramp)
        folds(c, [[(-b, 0.2), (-2.6, -1.3), (-3.2, 1), (-b + 0.6, 3)]], ramp + "4", ramp)
    else:
        folds(c, [[(-b, 0.5), (-1.5, -1.4), (-1.8, 5), (-3.4, 10), (-v, 9)]], ramp + "3", ramp)
        folds(c, [[(b - 1.4, 0), (b + 1, 2), (v + 1, 14), (v - 1.6, 14), (b - 2, 7)], [(-0.4, 4), (0.5, 4), (0.8, 13), (-0.2, 13)]], ramp + "1", ramp)
    if neck and not g.back:
        c.poly([(-1.4, -2), (3.6, -2), (1.8, 2.4)], "S1", same=True)
    return c, b, v


def belt(c, v, y=12.2, tone="W1", buckle="M3", x=1.0, back=False, h=1.8):
    c.poly([(-v - 0.6, y), (v + 0.6, y), (v + 0.6, y + h), (-v - 0.6, y + h)], tone, same=True)
    if not back:
        c.poly([(x - 1, y - 0.1), (x + 1, y - 0.1), (x + 1, y + h), (x - 1, y + h)], buckle, same=True)


def skirt(c, g, v, ramp, top=13.5, hem=18.2, flare=1.6, trim=None):
    c.poly([(-v, top), (v, top), (v + flare, hem - 0.6), (v * 0.3, hem + 0.5), (-v * 0.5, hem), (-v - flare, hem - 0.6)], ramp + "2")
    folds(c, [[(v - 2.0, top), (v + 0.2, top), (v + flare + 1, hem + 1), (v - 1.4 + flare * 0.5, hem + 1)],
              [(-v * 0.15, top + 1), (v * 0.18, hem + 1), (-v * 0.35, hem + 1)]], ramp + "1", ramp)
    folds(c, [[(-v + 0.6, top), (-v * 0.45, top), (-v * 0.75, hem + 1), (-v - flare * 0.5, hem + 1)]], ramp + "3", ramp)
    if trim:
        c.poly([(-v - flare - 1, hem - 1.7), (0, hem - 1.0), (v + flare + 1, hem - 1.7), (v + flare + 1, hem - 0.2), (0, hem + 1), (-v - flare - 1, hem - 0.2)], trim, only=ramp)


def o_tunic(g, w):
    c, b, v = None, 0, 0
    g.arm(False, "C", long=False)
    trousers(g, boot_h=3.4)
    c, b, v = chest(g, w, "C")
    skirt(c, g, v, "C", trim="T3")
    belt(c, v, back=g.back)
    if not g.back:
        c.poly([(-2.2, -1.8), (4.4, -1.8), (2.4, 3.4), (1.2, 3.4)], "T3", same=True)
        c.poly([(-1.0, -2.2), (3.6, -2.2), (1.8, 2.0)], "S1", same=True)
        c.poly([(-v - 0.8, 13), (-v + 1.6, 13), (-v + 1.8, 17), (-v - 1.0, 17)], "W2")       # pouch
        c.line(-v - 0.6, 14.4, -v + 1.4, 14.4, "W0", 0.4)
    else:
        c.poly([(-3, -1.8), (3, -1.8), (2.4, 0.2), (-2.4, 0.2)], "T3", same=True)
    g.arm(True, "C", long=False)


def o_apron(g, w):
    g.arm(False, "C", long=False, r=2.6)
    trousers(g, boot_h=2.6)
    c, b, v = chest(g, w, "C", waist=6.0, broad=6.8)
    skirt(c, g, v, "C", hem=17.5, flare=0.8)
    if not g.back:
        c.poly([(-2.6, 2.2), (4.6, 2.2), (6.0, 12), (6.4, 20.6), (-0.6, 21.6), (-4.6, 20.6), (-4.0, 12)], "T3")
        folds(c, [[(4.4, 2), (7, 12), (7, 22), (4.2, 22), (4.4, 12)], [(0.2, 14), (1.4, 22), (-0.6, 22)]], "T2", "T")
        folds(c, [[(-2.4, 2), (0, 2), (-1.4, 11), (-3.8, 11)]], "T4", "T")
        c.line(-2.4, 2.2, -3.6, -1.4, "T2", 0.55)
        c.line(4.4, 2.2, 3.8, -1.4, "T2", 0.55)
        c.line(-4.2, 12.4, 6.2, 12.4, "W1", 0.6)
        c.line(-1.6, 16.4, 3.2, 16.4, "T2", 0.45)
        c.poly([(0.6, 6), (2.8, 5.4), (3, 7), (1.4, 8)], "T1", only="T")          # an old stain
    else:
        c.line(-5, -0.4, 4.6, 11.8, "T2", 0.6)
        c.line(4.6, -0.4, -4.8, 11.8, "T2", 0.6)
        c.line(-6.2, 12.4, 6.2, 12.4, "T3", 0.7)
        c.poly([(-1.8, 12), (1.6, 12), (2.6, 17), (0.8, 15.4), (-0.2, 17.6), (-1.4, 15)], "T3")
    g.arm(True, "C", long=False, r=2.7)


def o_vest(g, w):
    g.arm(False, "T", long=True, cuff="W")
    trousers(g, boot_h=5)
    c, b, v = chest(g, w, "T")
    if not g.back:
        c.poly([(-b, 0), (-2.2, -1.4), (-1.4, 5), (-0.6, 15.6), (-v - 1.0, 16.4), (-v - 0.4, 9)], "C2")
        c.poly([(b, 0), (3.4, -1.4), (3.0, 5), (2.2, 15.6), (v + 0.8, 16.4), (v + 0.4, 9)], "C1")
        folds(c, [[(-b, 0), (-2.6, -1.3), (-2.4, 5), (-3.6, 12), (-v, 9)]], "C3", "C")
        c.blob([(-4.4, -1.6), (0.6, 1.8), (5.4, -1.4), (4.6, 1.8), (0.8, 4.0), (-3.8, 1.2)], "C2")     # scarf
        folds(c, [[(-4.6, -1.8), (0.4, 1.6), (0.4, 2.8), (-4, 0.6)]], "C4", "C")
        c.poly([(-0.6, 3), (1.8, 3), (1.4, 8), (-0.4, 7)], "C2")
        belt(c, v, 12.6, "W1", "M3", 0.8)
    else:
        c.blob([(-b, 0), (0, -1.2), (b, 0), (v + 0.8, 9), (v + 1, 16.4), (0, 17), (-v - 1, 16.4), (-v - 0.8, 9)], "C2")
        folds(c, [[(-b, 0), (-2, -1.2), (-2.6, 9), (-3, 16), (-v, 16), (-v, 8)]], "C3", "C")
        folds(c, [[(b - 2, 0), (b, 0), (v + 1, 17), (v - 1.6, 17)], [(-0.4, 8), (0.6, 8), (1, 17), (-0.8, 17)]], "C1", "C")
        c.blob([(-4.6, -1.8), (0, -0.6), (4.6, -1.8), (4.2, 1.2), (0, 2.2), (-4.2, 1.2)], "C3")
    g.arm(True, "T", long=True, cuff="W")


def o_robe(g, w):
    g.arm(False, "C", long=True, puff=0.9)
    g.leg(False, "T", (0, 0, 1), boot_h=3)
    g.leg(True, "T", (0, 0, 1), boot_h=3)
    c, b, v = chest(g, w, "C", waist=5.4)
    c.poly([(-v, 12), (v, 12), (v + 2.4, 27.4), (2, 28.4), (-2.6, 27.8), (-v - 2.6, 27.2)], "C2")
    folds(c, [[(v - 1.8, 11), (v + 0.4, 11), (v + 3, 29), (v - 0.8, 29)], [(-1.8, 15), (-0.2, 29), (-3.2, 29)]], "C1", "C")
    folds(c, [[(-v + 0.4, 13), (-v + 2.0, 13), (-v + 0.6, 29), (-v - 1.8, 29)]], "C3", "C")
    c.poly([(-9, 25.2), (2, 26.4), (9, 25.4), (9, 26.8), (2, 27.8), (-9, 26.6)], "T3", only="C")
    c.poly([(-v - 0.6, 11.4), (v + 0.6, 11.4), (v + 0.7, 14), (-v - 0.7, 14)], "T2", same=True)
    c.line(-v, 11.9, v, 11.9, "T3", 0.5)
    if not g.back:
        c.poly([(0.2, 13), (2.6, 13), (3.6, 21), (2.4, 23.6), (0.8, 21)], "T3")
        c.blob([(-b - 0.6, 1.4), (-3.4, -1.8), (1.4, 1.4), (4.4, -1.8), (b + 0.6, 1.4), (5, 4.8), (1.4, 6.4), (-4, 5)], "C3")
        folds(c, [[(2, 1), (b + 1, 0), (6, 6), (1.6, 7)]], "C2", "C")
        c.poly([(0.6, 3.4), (2.2, 3.4), (2.2, 5), (0.6, 5)], "G3")
    else:
        c.blob([(-b - 0.6, 1.4), (0, -1.8), (b + 0.6, 1.4), (4, 5.4), (0, 10.5), (-4, 5.4)], "C3")
        folds(c, [[(0.4, -1.6), (b + 1, 1), (4, 6), (0.4, 11)]], "C2", "C")
    g.arm(True, "C", long=True, puff=1.1)


def o_coat(g, w):
    g.arm(False, "C", long=True)
    trousers(g, boot_h=5.4)
    c, b, v = chest(g, w, "T")
    if not g.back:
        c.poly([(-b, 0.2), (-2.4, -1.5), (-0.8, 5), (-0.8, 14), (-2.4, 23.4), (-v - 2.8, 22.6), (-v - 0.6, 12), (-b, 4)], "C2")
        c.poly([(b, 0.2), (3.6, -1.5), (3.0, 5), (3.0, 14), (4.6, 23.2), (v + 2.6, 22.4), (v + 0.6, 12), (b, 4)], "C1")
        folds(c, [[(-b, 0), (-2.8, -1.4), (-3, 6), (-4.6, 22), (-7, 22), (-v, 10)]], "C3", "C")
        c.poly([(-2.6, -1.8), (-0.4, 4.6), (-3.8, 3.4), (-4.6, 0)], "C4")
        c.poly([(3.6, -1.8), (3.0, 4.6), (5.6, 3.0), (5.6, 0)], "C2")
        belt(c, v, 12.0, "W1", "M3", 1.2)
        for y in (6.4, 9.2):
            c.poly([(3.6, y), (4.8, y), (4.8, y + 1.1), (3.6, y + 1.1)], "T4", same=True)
    else:
        c.poly([(-b, 0), (0, -1.5), (b, 0), (v + 0.6, 12), (v + 2.8, 22.6), (0.8, 23.6), (0.2, 16), (-0.6, 23.6), (-v - 2.8, 22.6), (-v - 0.6, 12)], "C2")
        folds(c, [[(-b, 0), (-2, -1.4), (-2.6, 11), (-3, 24), (-8, 23), (-v, 11)]], "C3", "C")
        folds(c, [[(b - 2, 0), (b, 0), (v + 3, 24), (v - 1.4, 24)], [(-0.5, 9), (0.6, 9), (1.8, 24), (0.2, 24)]], "C1", "C")
        c.line(-3, 11.8, 3, 11.8, "W1", 0.7)
        c.blob([(-4.4, -2), (4.4, -2), (4, 0.8), (-4, 0.8)], "C4")
    g.arm(True, "C", long=True, cuff=None)


def o_dress(g, w):
    g.arm(False, "T", long=False, puff=0.5)
    g.leg(False, "S", (1, 2, 2), boot_h=5)
    g.leg(True, "S", (1, 2, 3), boot_h=5)
    c, b, v = chest(g, w - 0.6, "C", waist=4.6, broad=5.9)
    skirt(c, g, v + 0.6, "C", top=12, hem=23.6, flare=3.6, trim="C3")
    folds(c, [[(3, 13), (4.6, 25), (2.6, 25)]], "C1", "C")
    if not g.back:
        c.poly([(-b + 0.6, 0), (-1.8, -1.6), (3.8, -1.6), (b - 1, 0), (3.4, 3), (-2.4, 3)], "T4")
        c.poly([(-1.0, -2.2), (3.4, -2.2), (1.6, 1.4)], "S2", same=True)
        for y in (4.6, 6.8, 9.0):
            c.line(-0.2, y, 2.4, y + 0.4, "T4", 0.4)
        c.poly([(-v - 1, 11.2), (v + 1, 11.2), (v + 1, 13), (-v - 1, 13)], "T3", same=True)
        c.poly([(-2.6, 13), (3.8, 13), (5, 21.4), (0.6, 22.2), (-4, 21.4)], "T3")
        folds(c, [[(2.4, 13), (4, 13), (6, 23), (3.2, 23)], [(-0.4, 15), (0.6, 23), (-1.4, 23)]], "T2", "T")
    else:
        c.poly([(-3.4, -1.8), (3.4, -1.8), (2.4, 1), (-2.4, 1)], "T4")
        c.poly([(-v - 1, 11.2), (v + 1, 11.2), (v + 1, 13), (-v - 1, 13)], "T3", same=True)
        c.poly([(-3.4, 11), (0, 12.2), (3.4, 11), (3, 15), (0.8, 13.4), (1.6, 19), (-0.4, 18), (-1.4, 13.6), (-3.2, 15)], "T4")
    g.arm(True, "T", long=False, puff=0.6)


def o_rags(g, w):
    g.arm(False, "S", long=False)
    trousers(g, "P", (1, 2, 3), boot=None)
    c, b, v = chest(g, w, "C", waist=5.0, broad=5.8)
    c.poly([(-v, 12), (v, 12), (v + 1, 18), (v - 1.2, 16.6), (1.6, 19.4), (0, 16.8), (-2, 19), (-3, 16.6), (-v - 1, 18.6)], "C1")
    c.line(-v, 12.6, v, 12.6, "T2", 0.6)
    if not g.back:
        c.poly([(-4, 5), (-1, 4.4), (-1.4, 8), (-4, 8.4)], "T2", only="C")
        c.poly([(-1.8, -2), (4, -2), (2.8, 4), (0.8, 5)], "S1", same=True)
    else:
        c.poly([(1, 4), (4, 3.6), (4.2, 7), (1.6, 7.6)], "T2", only="C")
    g.arm(True, "S", long=False)


def o_leather(g, w):
    g.arm(False, "C", long=True, cuff="W", glove="W")
    trousers(g, boot_h=5.4)
    c, b, v = chest(g, w, "W", neck=False)
    folds(c, [[(-7, 0), (1, -2), (0.6, 12), (-7, 12)]], "W4", "W")
    skirt(c, g, v, "C", hem=18.6, flare=1.4)
    for i, x in enumerate((-5.6, -2.4, 0.8, 4.0)):
        c.poly([(x, 13.2), (x + 2.8, 13.2), (x + 2.6 + i * 0.3, 18.4), (x - 0.4 + i * 0.3, 18.4)], "W2" if i < 2 else "W1", edge=None)
        c.line(x, 13.4, x - 0.3 + i * 0.3, 18.2, "W0", 0.35)
    belt(c, v, 11.8, "W0", "M3", 1.0, g.back)
    if not g.back:
        c.poly([(-2.4, -2), (4.2, -2), (3.4, 1.4), (-1.4, 1.4)], "C3", same=True)
        c.line(1.0, 1.6, 0.8, 11, "W0", 0.4)
        for y in (3.6, 6.4, 9.2):
            for x in (-2.8, 3.6):
                c.poly([(x, y), (x + 1.1, y), (x + 1.1, y + 1.1), (x, y + 1.1)], "M3", same=True)
    else:
        c.line(-4.6, 1, 4.4, 10.6, "W0", 0.6)
        c.line(0, -1, 0, 11, "W1", 0.4)
    g.arm(True, "C", long=True, cuff="W", glove="W")


def rings(c, x0, x1, y0, y1):
    for j, y in enumerate(range(y0, y1)):
        for x in range(x0 + (j % 2), x1, 2):
            c.poly([(x, y), (x + 1, y), (x + 1, y + 1), (x, y + 1)], "M0" if j % 2 else "M1", only="M", )


def o_mail(g, w):
    g.arm(False, "M", long=True, glove="W", cuff="W")
    trousers(g, "P", (1, 2, 3), boot="M", boot_h=6)
    c, b, v = chest(g, w, "M", neck=False, broad=6.8, waist=5.6)
    rings(c, -8, 9, 1, 13)
    skirt(c, g, v, "C", hem=19.4, flare=1.7, trim="T3")
    if not g.back:
        c.poly([(-3.6, -1.6), (4.8, -1.6), (4.6, 12), (-3.0, 12)], "C2")
        folds(c, [[(-3.6, -1.6), (-1.0, -1.6), (-1.0, 12), (-3.2, 12)]], "C3", "C")
        folds(c, [[(3.4, -1.6), (5, -1.6), (5, 12), (3.2, 12)]], "C1", "C")
        c.poly([(0.2, 2), (1.8, 2), (1.8, 4), (3.6, 4), (3.6, 5.6), (1.8, 5.6), (1.8, 9.4), (0.2, 9.4), (0.2, 5.6), (-1.6, 5.6), (-1.6, 4), (0.2, 4)], "T4")
        c.blob([(-3.6, -2.4), (4.6, -2.4), (4.4, 0), (1, 1.2), (-3, 0)], "M2")
    else:
        c.poly([(-4, -1.6), (4, -1.6), (4, 12), (-4, 12)], "C2")
        folds(c, [[(-4, -1.6), (-1.8, -1.6), (-1.8, 12), (-4, 12)]], "C3", "C")
        c.blob([(-4.4, -2.4), (4.4, -2.4), (4, 0.6), (-4, 0.6)], "M2")
    belt(c, v + 0.2, 11.6, "W1", "T4", 1.0, g.back)
    g.arm(True, "M", long=True, glove="W", cuff="W")


def o_plate(g, w):
    g.arm(False, "M", long=True, glove="M", r=2.6)
    g.leg(False, "M", (0, 1, 2), boot="M", boot_h=7.4, r=2.9)
    g.leg(True, "M", (1, 2, 3), boot="M", boot_h=7.4, r=2.9)
    c, b, v = chest(g, w, "M", neck=False, broad=7.0, waist=5.4)
    if not g.back:
        c.blob([(-5.6, 1.2), (-1, 0), (1.2, 0.4), (1.2, 8.6), (-3.4, 8.8), (-5.8, 5)], "M3", same=True)
        c.blob([(1.2, 0.4), (4.4, 0.2), (6, 2), (5.6, 6.4), (3.6, 8.8), (1.2, 8.6)], "M2", same=True)
        c.poly([(-4.8, 1.8), (-2.2, 1), (-2.8, 4.6), (-4.8, 4.4)], "M4", same=True)
        c.line(1.2, 0.6, 1.2, 8.4, "M0", 0.35)
        c.line(-5, 9.4, 5, 9.4, "M0", 0.45)
        c.line(-4.6, 11.0, 4.8, 11.0, "M3", 0.45)
        c.blob([(-3.8, -2.6), (4.8, -2.6), (4.8, -0.2), (1, 1), (-3.4, -0.2)], "M3")
        c.line(-3.2, -0.4, 4.4, -0.4, "T4", 0.4)
    else:
        c.line(0, 0, 0, 11, "M0", 0.4)
        c.blob([(-5.4, 1), (-1, 0.6), (-1.2, 8), (-4.6, 8)], "M3", same=True)
        c.line(-5, 9.6, 5, 9.6, "M0", 0.45)
    c.poly([(-v - 0.6, 12.6), (v + 0.6, 12.6), (v + 1.8, 18), (1.6, 17), (0.6, 20.4), (-0.8, 17), (-v - 1.8, 18.4)], "C2")
    folds(c, [[(0.8, 12), (7, 12), (8, 19), (2, 18)]], "C1", "C")
    for s in (-1, 1):
        x = s * 4.2 + 0.2
        c.poly([(x - 2.4, 12.4), (x + 2.4, 12.4), (x + 2.6 + s * 0.6, 17.4), (x + s * 0.6, 19), (x - 2.6 + s * 0.6, 17.4)], "M2" if s < 0 else "M1")
        c.line(x - 1.8, 13.2, x - 1.8 + s * 0.6, 17.2, "M3" if s < 0 else "M2", 0.4)
    belt(c, v, 11.8, "W1", "T4", 1.2, g.back)
    g.arm(True, "M", long=True, glove="M", r=2.7)


OUTFITS = {"tunic": o_tunic, "apron": o_apron, "vest": o_vest, "robe": o_robe, "coat": o_coat, "dress": o_dress, "rags": o_rags,
           "leather": o_leather, "mail": o_mail, "plate": o_plate}


# ------------------------------------------------------------------ what a star adds
def gear(star):
    """Worn over any outfit. Each star is a new outline, so rank reads before colour does."""
    def draw(c, p, back):
        g = Fig(c, p, back)
        far, near = g.shoulder(False), g.shoulder(True)
        c.at(lambda x, y: (x, y))
        side = -1 if not back else 1

        def pad(at, s, big, ramp, trim, near_side):
            x, y = at[0] + s * 0.9, at[1] - 1.0
            hi, mid, lo = (ramp + k for k in ("3", "2", "1"))
            if not near_side:
                hi, mid, lo = mid, lo, ramp + "0"
            for k in range(3 if big > 3.6 else 2, 0, -1):          # lower plates first
                c.blob([(x - big * 0.86, y + k * 1.7), (x, y + k * 1.7 - 1.6), (x + big * 0.86, y + k * 1.7), (x + big * 0.6 + s, y + k * 1.7 + 2.2), (x - big * 0.6 + s, y + k * 1.7 + 2.2)], lo if k == 1 else ramp + "0", edge=ramp + "0")
            c.blob([(x - big, y + 1.6), (x - big * 0.8, y - big * 0.62), (x, y - big * 0.95), (x + big * 0.8, y - big * 0.62), (x + big, y + 1.6), (x, y + 2.4)], mid, edge="K")
            c.blob([(x - big * 0.7, y - big * 0.4), (x - big * 0.1, y - big * 0.8), (x + big * 0.1, y - big * 0.1), (x - big * 0.6, y + 0.4)], hi, same=True)
            if trim:
                c.line(x - big * 0.86, y + 1.5, x + big * 0.86, y + 1.5, trim, 0.5)
            return x, y

        t = g.torso()
        if star >= 4:                            # a breastplate over whatever they came in
            t.blob([(-6.0, 0.6), (-2, -1.6), (3, -1.6), (6.0, 0.6), (5.6, 6), (4.2, 10), (0.6, 11.2), (-4.2, 10), (-5.8, 6)], "M2")
            folds(t, [[(-6, 0), (0.4 if back else 1.0, -2), (0.4 if back else 1.2, 11.4), (-6, 10)]], "M3", "M")
            folds(t, [[(-5, 1), (-2, 0), (-2.8, 4.4), (-5, 4)]], "M4", "M")
            folds(t, [[(3.8, 0), (7, 2), (5, 12), (2.6, 11)]], "M1", "M")
            t.line(-4.4, 9.6, 4.4, 9.6, "T4", 0.45)
        if star >= 3 and not back:
            t.blob([(-4.0, -2.8), (0, -1.6), (4.8, -2.8), (4.8, -0.2), (1, 1.2), (-3.6, -0.2)], "M3" if star == 3 else "T4", edge="M0")
        c.at(lambda x, y: (x, y))
        if star == 2:
            pad(near, side, 3.3, "W", None, True)
            t = g.torso()
            k = 1 if not back else -1
            t.line(-4.4 * k, 0.4, 4.6 * k, 10.6, "W1", 0.9)
            t.line(-4.4 * k, 0.0, 4.6 * k, 10.0, "W3", 0.35)
        elif star == 3:
            pad(far, -side, 3.2, "M", None, False)
            pad(near, side, 3.8, "M", None, True)
        else:
            big = {4: 4.4, 5: 4.8, 6: 5.0}[star]
            for at, s, n in ((far, -side, False), (near, side, True)):
                x, y = at[0] + s * 0.9, at[1] - 1.0
                if star >= 5:
                    c.poly([(x + s * 1.0, y - big * 0.8), (x + s * (big + 2.6), y - big * 1.25), (x + s * big, y + 0.8)], "T4" if n else "T3", edge="K")
                if star == 6:
                    c.poly([(x + s * 0.4, y - big * 0.9), (x + s * (big + 0.6), y - big * 1.9), (x + s * (big * 0.9), y - 1)], "G3" if n else "G2", edge="K")
                x, y = pad(at, s, big if n else big - 0.7, "M", "T4", n)
                if star >= 5 and n:
                    c.poly([(x - 1, y - 1.8), (x + 1, y - 1.8), (x + 1, y + 0.2), (x - 1, y + 0.2)], "G3", same=True)
            t = g.torso()
            if not back and star >= 5:
                t.poly([(0, 1.2), (3, 1.2), (2.8, 3.8), (1.4, 5.2), (0.2, 3.8)], "T4")
                t.poly([(0.8, 2), (2.2, 2), (2.2, 3.4), (0.8, 3.4)], "G4", same=True)
    return draw


def cape(star):
    def draw(c, p, back):
        g = Fig(c, p, back)
        t = g.torso()
        s = p["sway"]
        n = {4: 24.0, 5: 26.5, 6: 27.0}[star]
        if back:
            t.poly([(-6.6, 0.4), (0, -1.6), (6.6, 0.4), (8.0, 12), (9.0 + s * 0.4, n - 1), (4.4, n + 0.6), (0.6, n - 0.6), (-3.8, n + 0.6), (-9 + s * 0.4, n - 1), (-8.0, 12)], "C2")
            folds(t, [[(-6.6, 0), (-3.4, -1), (-4, 12), (-5, n + 1), (-10, n + 1), (-8, 10)], [(0.6, 4), (2.4, 5), (3, n + 1), (1, n + 1)]], "C3", "C")
            folds(t, [[(-1.6, 6), (-0.2, 5), (-0.4, n + 1), (-3, n + 1)], [(4.6, 2), (7, 1), (11, n + 1), (5.6, n + 1)]], "C1", "C")
            t.blob([(-6.4, 0.4), (0, -2.0), (6.4, 0.4), (4.6, 2.6), (0, 3.4), (-4.6, 2.6)], "T3" if star < 6 else "T4")
            if star >= 5:
                t.poly([(-11, n - 2.6), (11, n - 2.6), (11, n - 1.0), (-11, n - 1.0)], "T4", only="C")
            if star == 6:
                t.poly([(0, 7), (2.6, 11), (0, 17), (-2.6, 11)], "G3", only="C")
        else:
            t.poly([(-7.6, 1), (7.4, 1), (10.4 - s * 0.6, n - 1.4), (5.0, n), (0, n - 2), (-5.4, n + 0.2), (-12.6 - s * 0.2, n - 1)], "C1")
            folds(t, [[(-7.6, 1), (-6, 1), (-8.4, n + 1), (-14, n + 1)], [(6.6, 6), (8, 6), (8.6, n), (7, n)]], "C2", "C")
            folds(t, [[(-2, 14), (2, 14), (3, n + 1), (-3, n + 1)]], "C0", "C")
            if star >= 5:
                t.poly([(-12, n - 2.6), (11, n - 2.6), (11, n - 1.2), (-12, n - 1.2)], "T3", only="C")
    return draw


def rune(strong):
    def draw(c, p, back):
        g = Fig(c, p, back)
        t = g.torso()
        x = 1.2 if not back else 0.0
        t.poly([(x, 2.0), (x + 2.0, 5), (x, 8.6), (x - 2.0, 5)], "G3")
        t.poly([(x, 3.8), (x + 0.9, 5), (x, 6.8), (x - 0.9, 5)], "K1")
        t.line(x - 3.6, 3.4, x - 2.2, 5, "G2", 0.4)
        t.line(x + 3.6, 3.4, x + 2.2, 5, "G2", 0.4)
        t.line(x, 8.8, x, 11.4, "G2", 0.45)
        if strong:
            t.line(x - 4.6, 7.4, x - 2.0, 9.4, "G3", 0.45)
            t.line(x + 4.6, 7.4, x + 2.0, 9.4, "G3", 0.45)
    draw.bare = True
    return draw


def grime(level):
    def draw(c, p, back):
        g = Fig(c, p, back)
        t = g.torso()
        spots = [(-3.6, 5, "X0", 2, 2), (-2.4, 7, "X0", 1, 3), (3.2, 9, "X2", 2, 1), (-4.4, 14.5, "X2", 2, 2), (2.0, 3.4, "X2", 1, 1)]
        if level > 1:
            spots += [(0.6, 6.4, "X0", 3, 2), (1.4, 8, "X0", 2, 4), (-0.8, 15.6, "X0", 2, 2), (4.0, 13.4, "X0", 1, 3), (-5.0, 2.2, "X1", 2, 1)]
        for x, y, tone, w, h in spots:
            t.poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], tone)
    draw.bare = True
    return draw
