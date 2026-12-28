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


# ------------------------------------------------------------------ heads
class Head:
    """Local coordinates from the middle of the skull. The jaw points right, where the hero looks."""

    def __init__(self, c, p, back, dy=0, dx=0):
        self.c, self.p, self.back = c, p, back
        x = round(CX + p["lean"] + p["hx"] + (1 if not back else 0) + dx)
        y = round(SH + p["bob"] - 9 + p["hy"] + dy)
        c.at(lambda a, b: (x + a, y + b))

    def skull(self):
        c = self.c
        if self.back:
            c.blob([(-6.6, -1), (-5, -6), (0, -7.6), (5.4, -6), (7.4, -0.6), (6.8, 3.4), (4.2, 6.6), (-1, 7.4), (-5, 5)], "S2")
            c.poly([(5.2, -2), (8, -2), (8, 6), (4.6, 7), (5.6, 2)], "S3", only="S")
            c.blob([(-2.6, 5), (3.6, 5), (3.2, 9.4), (-2.6, 9.4)], "S1")
            return
        c.blob([(-2.2, 5), (2.8, 5), (3.0, 9.6), (-2.6, 9.6)], "S1")                        # neck
        c.blob([(-6.8, -1), (-5.4, -6), (0, -7.8), (5.4, -6), (7.3, -1), (7.0, 3.2), (4.6, 6.9), (1.4, 8.1), (-2.4, 6.6), (-5.6, 3.6)], "S3")
        c.poly([(-7, -2), (-3.4, -2), (-2.8, 3), (-0.4, 6), (1.6, 9), (-3, 8), (-7, 4)], "S2", only="S")       # the side of the jaw
        c.poly([(1.4, 7.2), (5.4, 6.0), (4, 9), (0, 9)], "S2", only="S")
        c.poly([(-6, -8), (8, -8), (8, -2.2), (-6, -2.2)], "S2", only="S")                      # under the fringe
        c.blob([(-5.9, -0.6), (-3.8, -0.4), (-3.6, 2.2), (-5.0, 3.0), (-6.2, 1.6)], "S2")          # ear
        c.pix(-5, 1, "S1", 1, 1)

    def face(self, brow="H1", eye=None):
        if self.back:
            return
        c, p = self.c, self.p
        if p["blink"]:
            c.pix(0, 2, "K", 3, 1); c.pix(5, 2, "K", 2, 1)
        else:
            c.pix(0, 0, "K", 3, 1); c.pix(5, 0, "K", 2, 1)              # lashes
            c.pix(0, 1, "X3", 1, 2); c.pix(1, 1, "K", 2, 2)
            c.pix(5, 1, "K", 1, 2); c.pix(6, 1, "X3", 1, 1)
            c.pix(1, 1, "M4", 1, 1)
        c.pix(0, -2, brow, 3, 1); c.pix(5, -2, brow, 2, 1)
        c.pix(4, 3, "S1", 1, 1)
        if p["mouth"] == 2:
            c.pix(2, 5, "K1", 3, 1); c.pix(2, 6, "S0", 2, 1)
        elif p["mouth"] == 1:
            c.pix(2, 5, "X3", 3, 1)
        else:
            c.pix(3, 5, "S0", 2, 1)
        c.pix(-1, 4, "S4", 1, 1)


def lock(c, pts, tone, line=None):
    c.blob(pts, tone)
    if line:
        c.line(*line[:4], line[4], 0.4, only="H")


def cap(c, back, low=2.4, tone="H2"):
    """The mass of hair on the skull. Everything else hangs from it."""
    if back:
        c.blob([(-7.8, 0), (-6.8, -6), (-1, -9.4), (5, -8), (7.6, -3), (6.6, 0.4), (4.4, 4.6), (-0.6, low + 5), (-5.6, low + 2.4)], tone)
        c.blob([(-5.8, -5.4), (-1, -8), (3.4, -6.8), (0.4, -4.6), (-3.4, -3)], "H3", only="H")
        c.poly([(-8, 1), (-4, 2.6), (1, 4), (5, 1), (8, -1), (6, 6), (0, 9), (-7, 6)], "H1", only="H")
        c.line(-3, -1, -4, 5, "H1", 0.4, "H"); c.line(1.4, -1, 1.2, 6, "H1", 0.4, "H")
    else:
        c.blob([(-7.9, 0.4), (-7.6, -4.4), (-4.6, -8.4), (0.6, -9.7), (5.6, -8.2), (8.0, -4.2), (7.8, -1.6), (5.6, -3.2), (2.6, -3.0), (-1.4, -2.6), (-3.8, -0.8), (-4.8, low), (-7.0, low + 1.2)], tone)


def shine(c, pts):
    c.poly(pts, "H3", only="H")


def h_crop(h):
    c = h.c
    cap(c, h.back)
    if h.back:
        for x in (-5, -2, 1, 4):
            c.poly([(x - 1.6, 3), (x + 1.8, 3), (x + 0.4, 7.4)], "H1")
        return
    c.poly([(-4.6, -1), (-3.0, -4), (0.4, -4.2), (-0.6, -0.6), (-2.4, -1.4)], "H2")
    c.poly([(0.6, -4.4), (3.8, -4.6), (4.4, -1.2), (2.4, -2)], "H2")
    c.poly([(4.2, -5), (7.6, -4), (7.6, -0.8), (6, -2)], "H1")
    shine(c, [(-5.6, -5), (-2, -8), (3.6, -8), (5.6, -6.2), (1, -6.4), (-3, -4.6)])
    c.line(-1.2, -4.4, -0.4, -1.2, "H1", 0.4, "H"); c.line(2.6, -5, 4.0, -1.8, "H1", 0.4, "H")
    c.poly([(-7.6, 0), (-5.0, 0), (-4.8, 2.6), (-6.4, 3.4)], "H1", only="H")


def h_spiky(h):
    c = h.c
    sway = -h.p["sway"] * 0.3
    tufts = [((-7.4, -2), (-12.0, -3.6), (-6, -6.4), "H1"), ((-6.8, -4.6), (-10.4, -9.6), (-3, -8), "H2"), ((-4.6, -7), (-5.6, -13.4), (0.4, -9), "H2"),
             ((-1.4, -8), (1.4, -14.4), (4.0, -8.4), "H3"), ((2.4, -8), (7.6, -12.6), (7, -5.6), "H2"), ((5, -6), (11, -7.4), (7.8, -2.4), "H1")]
    cap(c, h.back)
    for a, b, d, t in tufts:
        c.poly([a, (b[0] + sway, b[1]), d], t)
    if h.back:
        for x in (-5, -1.4, 2.4):
            c.poly([(x - 2, 2.4), (x + 2, 2.4), (x - 0.6, 8.6)], "H1")
            c.line(x, -5, x - 0.6, 5, "H1", 0.4, "H")
        return
    c.poly([(-5, -3), (-2, -5), (-1.2, -0.2), (-3.4, -1.6)], "H2")
    c.poly([(-1.4, -5), (2.6, -5), (2.8, -0.2), (0.8, -2.4)], "H2")
    c.poly([(2.6, -5), (7.6, -5), (7.0, -0.6), (5, -2.6)], "H2")
    c.line(-1.6, -7, -1.6, -2, "H1", 0.4, "H"); c.line(2.8, -7, 2.8, -1.6, "H1", 0.4, "H")
    shine(c, [(-5, -6.2), (-1, -8), (3, -7.6), (0, -5.8), (-4, -4.6)])


def drape(c, h, x, y0, y1, w, tone, tip=0.0):
    s = h.p["sway"]
    c.blob([(x - w, y0), (x + w, y0), (x + w * 0.9 + s * 0.4, (y0 + y1) / 2), (x + w * 0.5 + s + tip, y1), (x - w * 0.6 + s + tip, y1 + 0.4), (x - w * 1.1 + s * 0.4, (y0 + y1) / 2)], tone)


def h_long(h, front_only=False):
    c = h.c
    if h.back:
        cap(c, True)
        s = h.p["sway"]
        c.blob([(-7.6, -2), (7, -3), (7.4, 4), (6.4 + s, 13), (2 + s, 14.6), (-3 + s, 14.2), (-7 + s, 12.6), (-8.2, 4)], "H2")
        folds(c, [[(-7.8, -2), (-4, -4), (-4.6, 6), (-5 + s, 14), (-8, 13)], [(0.4, -4), (2, -4), (2.6, 6), (2 + s, 14), (0.4 + s, 14)]], "H3", "H")
        folds(c, [[(-2.4, 0), (-1.2, 0), (-0.8 + s, 15), (-2.6 + s, 15)], [(4.4, 0), (8, -1), (8 + s, 15), (4.6 + s, 15)]], "H1", "H")
        shine(c, [(-6, -5), (-1, -8.2), (4, -7), (0, -5), (-4, -3)])
        return
    cap(c, False)
    drape(c, h, -5.6, -2, 12.6, 2.6, "H2")
    c.line(-5.6, 0, -5.4 + h.p["sway"], 11, "H1", 0.45, "H")
    drape(c, h, 7.0, -3, 8.6, 1.3, "H1")
    c.poly([(-4.8, -1), (-3, -5), (2.4, -6), (1.4, -3.2), (-1.6, -2.4), (-3.6, 1.6)], "H2")
    c.poly([(1.6, -6), (7.6, -4), (7.4, 0), (5.2, -2.8), (2, -3.6)], "H2")
    shine(c, [(-6.4, -4), (-3, -7.8), (3, -8.4), (6, -6.4), (1, -6.2), (-3.6, -4)])
    c.line(1.8, -8.4, 1.8, -3.8, "H1", 0.4, "H")


def h_pony(h):
    c, s = h.c, h.p["sway"]
    x = -7.4 if not h.back else -1.0
    tail = [(x + 1.4, -7), (x - 2.6, -6.6), (x - 5.0 + s, -1), (x - 4.4 + s * 1.6, 6.4), (x - 2.4 + s * 2, 9.8), (x - 0.8 + s * 1.6, 6), (x - 0.4 + s, 0), (x + 2, -4)]
    if h.back:
        tail = [(x - 2, -6), (x + 2.6, -6.4), (x + 3.4 + s, 2), (x + 1.8 + s * 2, 11), (x - 0.6 + s * 2, 13), (x - 3 + s, 5)]
        cap(c, True)
    c.blob(tail, "H2", edge="K1" if h.back else None)
    folds(c, [[(x - 3, -5), (x - 1.4, -5), (x - 2.6 + s, 5), (x - 4.4 + s, 3)]] if not h.back else [[(x - 1.4, -5), (x + 0.6, -5), (x + 0.4 + s, 7), (x - 1.4 + s, 7)]], "H3", "H")
    if not h.back:
        cap(c, False)
        c.poly([(-4.8, 1.4), (-4, -4), (1, -6), (6, -5), (7.8, -1), (5, -3), (2, -2), (-1, -3.4), (-3.4, -0.6)], "H2")
        shine(c, [(-6, -4.4), (-3, -7.8), (3, -8.4), (6.4, -5.6), (1, -6.2), (-3, -4.4)])
        c.line(0.6, -8, -1.4, -3.6, "H1", 0.4, "H")
        c.line(6.9, -1, 7.1, 3.6, "H2", 0.5)
    c.poly([(x - 1.6, -7.4), (x + 0.8, -7.8), (x + 1.4, -5), (x - 1.0, -4.8)], "T4")


def h_bun(h):
    c = h.c
    x = -5.2 if not h.back else -1.4
    c.blob([(x - 3.8, -9.6), (x, -13.2), (x + 3.8, -9.8), (x + 2.4, -6.8), (x - 2.6, -6.8)], "H2")
    c.poly([(x - 2.6, -10.6), (x, -12.6), (x + 1.4, -11), (x - 1, -9.4)], "H3", only="H")
    c.line(x - 1.6, -8, x + 1.8, -10.4, "H1", 0.4, "H")
    cap(c, h.back)
    c.line(x - 2.4, -7.6, x + 2.8, -8.0, "T4", 0.7)
    if h.back:
        return
    c.poly([(-4.6, 0.6), (-3.4, -4.4), (0.6, -5.8), (0.2, -3.2), (-2.8, -1.4)], "H2")
    c.poly([(0.6, -5.8), (6.6, -5), (7.6, -0.8), (4.8, -3), (1.6, -3.2)], "H2")
    shine(c, [(-6, -4.4), (-3, -7.4), (3, -8.2), (6, -6), (1, -6), (-3, -4.2)])
    c.line(0.8, -8.4, 0.6, -3.6, "H1", 0.4, "H")
    c.line(-5.6, 2, -5.4, 5.6, "H2", 0.6)


def beard(c, h, long_=0.0):
    c.blob([(-4.8, 1.6), (-3.2, 3.4), (0.4, 3.2), (3.4, 2.8), (6.6, 3.2), (7.0, 5), (5.4, 9 + long_), (2.4, 11 + long_), (-1.6, 9 + long_), (-4.6, 5.8)], "H2")
    folds(c, [[(-1, 4), (1.2, 4), (1.6, 11 + long_), (-0.6, 10 + long_)]], "H3", "H")
    folds(c, [[(3.8, 6), (8, 4), (6, 12 + long_), (3, 12 + long_)]], "H1", "H")
    if h.p["mouth"] == 2:
        c.pix(2, 5, "K1", 3, 2)
    else:
        c.pix(2, 5, "S0", 3, 1)


def h_bald(h):
    c = h.c
    if h.back:
        c.blob([(-7.4, 0), (0, 1.4), (6.6, -0.4), (5.6, 4.6), (0, 7.6), (-5.6, 5)], "H2")
        c.poly([(-7, 3), (6, 3), (0, 9)], "H1", only="H")
        c.poly([(-4, -5), (0, -6.6), (1, -4.6), (-3, -3)], "S3", only="S")
        return
    c.poly([(-4, -5.4), (-1, -7.4), (2, -6.6), (-1.6, -4.6)], "S4", only="S")
    c.poly([(-6.8, -1.6), (-4.4, -2), (-4.4, 2.6), (-6.2, 1.4)], "H1")
    beard(c, h)
    c.pix(0, -2, "H1", 3, 1); c.pix(5, -2, "H1", 2, 1)


def h_bob(h):
    c = h.c
    cap(c, h.back)
    if h.back:
        c.blob([(-8.2, -3), (7.4, -3.4), (8, 4), (6.6, 7.2), (0, 8), (-7, 7.4), (-8.8, 4)], "H2")
        folds(c, [[(-8, -3), (-4, -4), (-5, 8), (-9, 8)], [(0, -3), (2, -3), (2, 8), (0.4, 8)]], "H3", "H")
        folds(c, [[(5, -4), (9, -4), (9, 8), (5, 8)], [(-9, 6), (8, 6), (8, 9), (-9, 9)]], "H1", "H")
        shine(c, [(-6, -5), (-1, -8.2), (4, -7), (0, -5), (-4, -3)])
        return
    c.blob([(-8.2, -3), (-4.4, -3.6), (-3.8, 2), (-3.6, 6.4), (-6.6, 7.4), (-8.8, 5.6)], "H2")
    folds(c, [[(-9, 4), (-3, 4), (-3, 8), (-9, 8)]], "H1", "H")
    c.blob([(6.6, -4), (8.6, -2), (8.8, 5.4), (7.2, 6.4), (6.6, 2)], "H1")
    c.poly([(-4.8, -0.8), (-4.6, -5), (6.8, -5), (7.4, -1.0), (4, -1.4), (1, -0.8), (-2, -1.4)], "H2")         # straight fringe
    for x in (-2.2, 0.9, 4.0):
        c.line(x, -5, x + 0.2, -1.4, "H1", 0.35, "H")
    shine(c, [(-7, -3), (-4, -7), (2, -8), (6, -6.2), (6.4, -4.8), (0, -6), (-4, -4)])


def h_braid(h):
    c, s = h.c, h.p["sway"]
    x = -6.4 if not h.back else 1.6
    if h.back:
        cap(c, True)
    for i in range(5):
        k = i / 4
        c.blob([(x - 2.5 + k * 0.6 + s * k * 1.4, 2 + i * 2.8), (x + s * k * 1.4, 1 + i * 2.8), (x + 2.5 - k * 0.6 + s * k * 1.4, 2 + i * 2.8), (x + 1.4 + s * k * 1.4, 4.6 + i * 2.8), (x - 1.4 + s * k * 1.4, 4.6 + i * 2.8)],
               "H3" if i % 2 == 0 else "H2", edge="H0")
    c.poly([(x - 1.6 + s * 1.4, 15.6), (x + 1.6 + s * 1.4, 15.6), (x + 1.2 + s * 1.4, 17), (x - 1.2 + s * 1.4, 17)], "T4")
    c.poly([(x - 1.4 + s * 1.5, 17), (x + 1.4 + s * 1.5, 17), (x + s * 1.6, 20)], "H2")
    if h.back:
        return
    cap(c, False)
    c.poly([(-4.8, 1.0), (-4, -4), (0, -5.6), (1, -3), (-2.6, -1.8)], "H2")
    c.poly([(0, -5.6), (6.6, -5), (7.8, -0.4), (5, -3), (1, -3)], "H2")
    shine(c, [(-6, -4.4), (-3, -7.6), (3, -8.3), (6.2, -5.8), (1, -6), (-3, -4.4)])
    c.line(0.2, -8.6, 0.4, -3.6, "H1", 0.4, "H")


def h_hood(h):
    c = h.c
    if h.back:
        c.blob([(-8.6, 1), (-7.6, -6), (-1.6, -10.4), (5.4, -8.6), (8.2, -2), (7.6, 5), (3, 9), (-3.6, 9), (-7.8, 6)], "C2")
        folds(c, [[(-8, 0), (-6.6, -6), (-1.6, -10), (0, -8), (-3, -2), (-5, 6)]], "C3", "C")
        folds(c, [[(1.4, -9), (9, -3), (8, 6), (2, 9), (3.4, 0)], [(-8, 6), (8, 6), (3, 10), (-4, 10)]], "C1", "C")
        c.poly([(-7.4, -6.6), (-10.8, -7.4), (-6.6, -9.0), (-4, -9)], "C2")
        return
    c.blob([(-8.8, 2), (-8.4, -5), (-4, -9.8), (2, -10.6), (7.4, -7.4), (9, -1), (8.4, 4), (6, 8), (2, 9.6), (-4, 9.4), (-8, 6.6)], "C2")
    folds(c, [[(-8.8, 0), (-7.6, -6), (-3, -9.8), (0, -9.4), (-4, -5), (-6, 2)]], "C3", "C")
    folds(c, [[(-9, 3), (-4, 4), (-1, 8), (5, 8), (2, 11), (-9, 9)]], "C1", "C")
    c.poly([(-6.6, -7.8), (-10.6, -8.6), (-8.4, -4.4)], "C2")
    c.blob([(-3.8, 1), (-3, -4.2), (1.4, -6.4), (6, -5), (8, -1), (7.2, 3.4), (4.6, 7), (1.4, 8), (-2, 6)], "S3")
    c.poly([(-5, -8), (9, -8), (9, -1.6), (3, -2.4), (-1.6, -1), (-2, 4), (0.6, 8), (-5, 8)], "S1", only="S")
    c.poly([(0, 5), (6, 5.6), (3, 9), (0, 8)], "S2", only="S")
    c.poly([(-2.6, -3.6), (1, -5.6), (4, -5.4), (1, -2.2), (-1.8, 0.4)], "H2")
    h.face()


def h_curly(h):
    c = h.c
    c.blob([(-9.4, 1), (-9.6, -5), (-5, -11), (1, -12), (7, -10), (9.6, -4), (8, -1), (5, -3), (-3, -2.4), (-5, 3)] if not h.back else
           [(-9.4, 2), (-9.6, -5), (-5, -11), (1, -12), (7, -10), (9.2, -4), (8, 2), (3, 7), (-4, 7.4)], "H2")
    puffs = [(-7.6, -4), (-5, -8.4), (-0.6, -10), (4.4, -8.6), (7.4, -4.6), (-2.6, -5.4), (2.4, -5.6)] + ([(-6.4, 1.6)] if not h.back else [(-6, 2), (-1.6, 1), (3.4, 1), (0, 4.6)])
    for x, y in puffs:
        c.blob([(x - 2.4, y), (x, y - 2.3), (x + 2.4, y), (x, y + 2.3)], "H2", edge="H1")
        c.poly([(x - 1.6, y - 0.8), (x - 0.2, y - 1.8), (x + 0.8, y - 1), (x - 0.6, y)], "H3", only="H")


def h_topknot(h):
    c, s = h.c, h.p["sway"]
    c.blob([(-3, -8), (-4.4 + s * 0.4, -12), (-1 + s * 0.4, -14.4), (2 + s * 0.4, -12), (1.6, -8)], "H2")
    c.poly([(-3 + s * 0.4, -11), (-1 + s * 0.4, -13.6), (0, -11)], "H3", only="H")
    if h.back:
        c.blob([(-7, -2), (-5, -7.4), (0, -9), (5, -7.6), (7, -2.6), (3, -1), (-3, -0.6)], "H2")
        shine(c, [(-5, -4), (-1, -8), (1, -8), (-1, -3)])
        c.poly([(-6.8, -1), (6.6, -1.4), (5.6, 4), (0, 6), (-5.4, 4.6)], "S1", only="S")
    else:
        c.blob([(-6.4, -2.6), (-5, -7), (0.4, -9), (5.6, -7.4), (7.6, -3.2), (3, -4), (-2.6, -3.4)], "H2")
        shine(c, [(-5, -4), (-1.6, -8), (1.4, -8), (-1, -4)])
        c.poly([(-6.6, -2), (-4.4, -2.4), (-4.2, 1.8), (-6, 1)], "S1", only="S")
        c.blob([(2.2, 6.6), (4.8, 6.4), (4.2, 10), (2.8, 9.6)], "H2")
    c.line(-3, -8.4, 1.6, -8.4, "T4", 0.7)


def h_undercut(h):
    c = h.c
    if h.back:
        c.blob([(-7, 1), (-6.4, -5), (0, -8), (6, -6), (6.8, 0), (4, 4.6), (-1, 5.6), (-5.6, 4)], "H1")
        c.blob([(-8.4, -4), (-5, -10), (2, -10.6), (6.6, -7), (4, -4.4), (0, -1.6), (-5.6, -0.8)], "H2")
        shine(c, [(-7, -5), (-4, -9), (2, -9.6), (0, -6), (-5, -3)])
        return
    c.poly([(-7.4, -3), (-4.2, -4), (-4.2, 1.6), (-6.4, 2.4)], "H1")
    c.blob([(-7.6, -3), (-6.6, -8), (0, -11.4), (7, -9.4), (9.8, -4), (9.2, 0.4), (7.6, -1.6), (5, -3), (1, -2.6), (-3, -3.4)], "H2")
    shine(c, [(-6, -5.4), (-2, -9.8), (4, -9.8), (8, -6), (4, -7), (-1, -6.4)])
    c.line(-2, -4, 6, -7, "H1", 0.45, "H"); c.line(2, -3.2, 8.4, -4, "H1", 0.4, "H")


def h_beard(h):
    """An older face: receding hair, long beard."""
    c = h.c
    cap(c, h.back, 3.0)
    if h.back:
        c.blob([(-5, 5), (5, 5), (4, 9), (0, 10), (-4, 9)], "H1")
        return
    c.poly([(-2.6, -8.6), (5.6, -8), (7.2, -3), (2.6, -4.6), (-1.6, -4)], "S3")
    c.poly([(-1.4, -8.6), (3, -9.4), (4, -7.4), (0, -6.6)], "H2")
    shine(c, [(-7, -3), (-4.6, -7.4), (-2, -8), (-4, -3)])
    beard(c, h, 3.5)
    c.pix(0, -2, "H3", 3, 1); c.pix(5, -2, "H3", 2, 1)


def h_bandana(h):
    c = h.c
    cap(c, h.back)
    if h.back:
        c.blob([(-8, -2), (-6.4, -7), (0, -10), (6, -8), (8, -3), (0, -1)], "C2")
        folds(c, [[(-8, -2), (-5, -8), (0, -10), (-1, -3)]], "C3", "C")
        s = h.p["sway"]
        c.poly([(-3, -2.4), (0, -2.4), (-1.4 + s, 5), (-3.6 + s, 4)], "C2"); c.poly([(-1, -2.4), (1.6, -2.4), (2.6 + s, 4), (0.6 + s, 5.4)], "C1")
        return
    c.blob([(-7.8, -2.6), (-6.4, -7.6), (0, -10.4), (6, -8.6), (8.4, -4), (7.8, -2.4), (3, -3.6), (-3, -3.0)], "C2")
    folds(c, [[(-7.6, -3), (-5, -8.4), (1, -10), (0, -6), (-4, -4)]], "C3", "C")
    c.line(-7.4, -2.8, 7.8, -3.0, "C1", 0.7)
    s = h.p["sway"]
    c.poly([(-7, -3.4), (-8, -1.4), (-12 + s, 2), (-10 + s, -1.6)], "C1"); c.poly([(-7, -4), (-8, -2.4), (-13 + s, -3)], "C2")
    c.poly([(-5, -1.6), (-2.4, -2.4), (-3.4, 1.2)], "H2")


def h_helm(h):
    """An open helm with a crest. Commanders have had enough of being shot in the face."""
    c, s = h.c, h.p["sway"]
    if h.back:
        c.blob([(-7.6, 5), (-8.2, -2), (-5.6, -8), (0, -10), (5.6, -8), (8, -2), (7.4, 5), (3, 8), (-3, 8)], "M2")
        folds(c, [[(-8, 4), (-8, -3), (-5, -8), (-2, -9), (-4, 0), (-4.4, 8)]], "M3", "M")
        folds(c, [[(3, -9), (9, -2), (8, 7), (3, 8.6)]], "M1", "M")
        c.line(-7.6, 3.4, 7.4, 3.4, "T4", 0.6)
        c.blob([(-1.6, -9), (0, -14), (2, -13), (1.8, -4), (1.6 + s, 7), (-0.8 + s, 8), (-1.6, -2)], "C2")
        folds(c, [[(-1.6, -9), (0, -14), (0.4, -4), (0 + s, 8), (-1.6 + s, 8)]], "C3", "C")
        return
    c.blob([(-8.8, -11), (-3, -14.6), (4, -14), (6.4, -10.4), (0, -9.4), (-5, -8), (-7.4, -3), (-11 + s, 1.6), (-11.4 + s * 0.6, -5)], "C2")
    folds(c, [[(-9, -10), (-3, -14), (3, -13.6), (-3, -11), (-8, -5), (-10 + s, 0)]], "C3", "C")
    c.blob([(-7.8, 5), (-8, -3), (-5, -8.4), (0.4, -10), (6, -8.4), (8.4, -3), (8, -1.6), (3.8, -2.6), (-1.4, -2.2), (-2.6, 0.4), (-1.4, 6), (-3.4, 8.6), (-6.4, 7.4)], "M2")
    folds(c, [[(-7, -3), (-4.6, -8), (0, -9.4), (0.4, -6), (-3, -3), (-5, 2)]], "M3", "M")
    folds(c, [[(-5, -5), (-3, -7.6), (-1, -7.4), (-3.4, -4.4)]], "M4", "M")
    c.line(-1.8, -2.0, 8.0, -1.8, "T4", 0.55)
    c.line(-2.2, 0, -1.2, 6, "T3", 0.45)
    c.poly([(7, 0), (8.6, 0), (8, 5.4), (6.4, 6.4)], "M1")


HAIR = {"crop": h_crop, "spiky": h_spiky, "long": h_long, "pony": h_pony, "bun": h_bun, "bald": h_bald, "bob": h_bob, "braid": h_braid, "hood": h_hood,
        "curly": h_curly, "topknot": h_topknot, "undercut": h_undercut, "beard": h_beard, "bandana": h_bandana, "helm": h_helm}


def head(kind):
    def draw(c, p, back):
        h = Head(c, p, back)
        h.skull()
        if kind != "hood":
            h.face()
        HAIR[kind](h)
    return draw


def mark(kind):
    """Faces have histories. Drawn over the head, front view only."""
    def draw(c, p, back):
        h = Head(c, p, back)
        if back:
            c.pix(6, 3, "S1", 1, 1)            # nothing to see from here
            return
        if kind == "scar":
            for x, y in ((3, -3), (3, -1), (2, 3), (2, 4), (1, 5)):
                c.pix(x, y, "S1" if y < 0 else "S0")
        elif kind == "paint":
            c.pix(-1, 3, "C2", 4, 1); c.pix(5, 3, "C2", 2, 1); c.pix(-1, 4, "C3", 3, 1)
        elif kind == "patch":
            c.pix(-1, 0, "K", 5, 1); c.pix(0, 1, "K", 3, 2); c.pix(-5, -1, "K", 4, 1); c.pix(4, -1, "K", 4, 1); c.pix(0, 0, "W1", 3, 1)
        elif kind == "freckles":
            for x, y in ((-1, 3), (1, 4), (0, 3), (5, 3), (6, 4)):
                c.pix(x, y, "S2" if y == 4 else "S1")
        elif kind == "burn":
            c.pix(-3, 1, "S0", 2, 2); c.pix(-2, 3, "S1", 3, 2); c.pix(-1, 5, "S0", 2, 1); c.pix(-3, 3, "X0", 1, 1)
        elif kind == "ink":
            c.pix(-2, 1, "K1", 1, 4); c.pix(-1, 4, "K1", 2, 1); c.pix(3, -3, "K1", 2, 1)
    draw.bare = True
    return draw
