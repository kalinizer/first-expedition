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
        self.slim, self.wide = False, 1.0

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
        s = (4.7 if near else -4.6) * self.wide
        x = CX + self.lean + (-s if not self.back else s)
        return x, self.sy + 2.2

    # -- limbs
    def leg(self, near, ramp="P", levels=(1, 2, 3), boot="W", boot_h=6.0, r=2.05, thigh=None, foot=True, cuff=None, strap=False, knee=None, wrap=None):
        """cuff: tone of a turned-down top. strap: a buckle over the ankle. knee: ramp of a knee guard. wrap: tone of cloth bands on the shin."""
        c = self.abs()
        fx, lift = self.p["nf"] if near else self.p["ff"]
        hx = CX + self.lean * 0.25 + (-2.8 if near != self.back else 2.8) * (0.9 if self.slim else 1.0)
        ax, ay = fx - 0.4, FOOT - 3.0 - lift
        l = 6.15 - self.drop * 0.12
        l = max(l, math.hypot(ax - hx, ay - self.hy + 0.5) / 1.99)
        kx, ky = bend(hx, self.hy - 0.5, ax, ay, l, l, 1)
        lv = levels if near else tuple(max(0, k - 1) for k in levels)
        lo, mid, hi = (ramp + str(k) for k in lv)
        c.limb(hx, self.hy - 0.5, kx, ky, thigh or r + 0.3, r, ramp, lv, edge="K")
        c.limb(kx, ky, ax, ay, r, r - 0.4, ramp, lv)
        c.poly([(kx - 1.6, ky + 0.2), (kx + r, ky - 0.9), (kx + r, ky + 0.3)], lo, only=ramp)                            # the crease behind the knee
        c.poly([(hx - 0.6, self.hy + 0.6), (hx + r + 0.3, self.hy + 0.2), (hx + r, self.hy + 2.6)], lo, only=ramp)      # and the one under the coat
        if wrap:
            for t in (0.25, 0.5, 0.75):
                x, y = kx + (ax - kx) * t, ky + (ay - ky) * t
                c.line(x - 2.1, y + 0.7, x + 2.1, y - 0.5, wrap, 0.42, only=ramp)
        if boot:
            t = min(1.0, boot_h / 8.0)
            bl = (0, 1, 2) if boot == "W" else levels if near else tuple(max(0, k - 1) for k in levels)
            if boot == "W" and near:
                bl = (1, 2, 3)
            bx, by = ax + (kx - ax) * t, ay + (ky - ay) * t
            c.limb(bx, by, ax, ay, r + 0.2, r - 0.1, boot, bl)
            if foot:
                b0, b1, b2 = (boot + str(k) for k in bl)
                c.blob([(ax - 2.4, ay - 1.0), (ax + 1.4, ay - 1.0), (ax + 3.6, ay + 0.9), (ax + 4.6, ay + 2.3), (ax + 4.2, ay + 3.2), (ax - 2.4, ay + 3.2), (ax - 2.8, ay + 1.4)], b1)
                c.poly([(ax - 3, ay + 2.4), (ax + 5, ay + 2.4), (ax + 5, ay + 3.4), (ax - 3, ay + 3.4)], b0, only=boot)
                c.poly([(ax + 1.2, ay + 0.3), (ax + 2.6, ay + 0.7), (ax + 4.0, ay + 1.9), (ax + 2.4, ay + 1.5)], b2, only=boot)
                c.line(ax - 0.4, ay + 3.0, ax + 0.6, ay + 3.0, "K1", 0.25)
            if strap:
                c.line(ax - 2.2, ay - 0.5, ax + 2.0, ay - 0.1, boot + str(max(0, bl[0] - (boot != "W"))), 0.4)
                c.poly([(ax - 0.2, ay - 1.0), (ax + 1.1, ay - 0.9), (ax + 1.1, ay + 0.5), (ax - 0.2, ay + 0.4)], "M3" if near else "M2", same=True)
            if cuff and boot_h >= 3:
                c.poly([(bx - r - 0.5, by - 0.9), (bx + r + 0.6, by - 0.9), (bx + r + 0.3, by + 1.0), (bx, by + 1.5), (bx - r - 0.2, by + 1.0)], cuff if near else cuff[0] + str(max(0, int(cuff[1]) - 1)), edge=boot + "0")
        elif foot:
            c.blob([(ax - 2.2, ay), (ax + 1.6, ay - 0.2), (ax + 4.4, ay + 1.8), (ax + 4.4, ay + 3.0), (ax - 2.4, ay + 3.0)], ramp + str(lv[1]) if ramp == "S" else "S" + str(3 if near else 2))
        if knee:
            c.blob([(kx - 1.9, ky - 1.2), (kx + 0.6, ky - 2.2), (kx + 2.5, ky - 0.8), (kx + 2.1, ky + 1.4), (kx + 0.2, ky + 2.2), (kx - 1.7, ky + 1.0)], knee + ("2" if near else "1"), edge=knee + "0")
            c.poly([(kx - 1.2, ky - 0.9), (kx + 0.6, ky - 1.6), (kx + 0.8, ky - 0.2), (kx - 0.8, ky + 0.4)], knee + ("3" if near else "2"), same=True)

    def fist(self, x, y, near, glove=None):
        """Four fingers and a thumb round whatever is held."""
        c = self.c
        g = glove or "S"
        lo, mid, hi = (g + str(k) for k in ((1, 2, 3) if near or not glove else (0, 1, 2)))
        d = 1 if not self.back else -1
        c.blob([(x - 1.7, y - 1.1), (x - 0.2, y - 1.8), (x + 1.4, y - 1.4), (x + 1.9, y + 0.1), (x + 1.4, y + 1.5), (x - 0.4, y + 1.8), (x - 1.8, y + 0.9)], hi if not glove else mid, edge="K1" if near else None)
        c.poly([(x - 1.8, y + 0.6), (x + 1.9, y + 0.2), (x + 1.4, y + 1.7), (x - 1.4, y + 1.7)], mid if not glove else lo, same=True)
        for k in (-0.5, 0.5):
            c.line(x + 0.5 * d, y + k, x + 1.8 * d, y + k, lo, 0.25)
        c.line(x - 1.0 * d, y - 0.9, x + 0.3 * d, y - 1.0, hi if glove else "S4", 0.3)

    def arm(self, near, sleeve="C", fore="S", glove=None, r=1.85, cuff=None, long=True, puff=0.0, hand=True, roll=None, wrap=None, bell=None, band=None):
        """Upper arm, elbow, forearm, fist. long: the sleeve reaches the wrist. roll: tone of a rolled-up hem. wrap: tone of bandages on the
        forearm. bell: tone inside a wide sleeve that hangs from the wrist. band: tone of an edging at the end of the sleeve."""
        c = self.abs()
        if self.slim:
            r -= 0.22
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
        at = lambda t: (ex + (hx - ex) * t, ey + (hy - ey) * t)
        deep = sleeve + "0" if sleeve in "CWMT" else "K1"
        c.limb(sx, sy, ex, ey, r + 0.35 + puff, r + puff * 0.6, sleeve, lv, edge=deep)
        c.limb(ex, ey, hx, hy, r - 0.05 + puff * 0.8, r - 0.45 + (puff * 0.9 if long else 0), f, fl)
        # creases bite into the inside of the elbow
        ux, uy = (ex - sx) / l, (ey - sy) / l
        for k, t in ((0.55, 0.8), (0.75, 0.5)):
            qx, qy = sx + (ex - sx) * k, sy + (ey - sy) * k
            c.poly([(qx - uy * r * side, qy + ux * r * side), (qx + uy * r * 0.2 * side + ux * t, qy - ux * r * 0.2 * side + uy * t), (qx - uy * r * side + ux * 1.3, qy + ux * r * side + uy * 1.3)], sleeve + str(lv[0]), only=sleeve)
        if wrap:
            for t in (0.3, 0.5, 0.7):
                (ax, ay), (bx, by) = at(t), at(t + 0.12)
                nx, ny = -(hy - ey) / l * r, (hx - ex) / l * r
                c.poly([(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx + (hx - ex) * .08, by - ny + (hy - ey) * .08), (ax - nx + (hx - ex) * .08, ay - ny + (hy - ey) * .08)], wrap, only=f)
        if not long:
            qx, qy = at(0.10)
            c.limb(ex, ey, qx, qy, r + 0.35, r + 0.45, sleeve, lv)
            if roll:
                qx, qy = at(0.22)
                c.limb(qx, qy, qx, qy, r + 0.4, r + 0.4, roll[0], tuple(max(0, int(roll[1]) + k - (not near)) for k in (-1, 0, 1)), edge=deep)
        if cuff:
            (qx, qy), (rx, ry) = at(0.42), at(0.78)
            c.limb(qx, qy, rx, ry, r + 0.35, r + 0.1, cuff, lv, edge=cuff + "0")
            for t in (0.5, 0.7):
                qx, qy = at(t)
                nx, ny = -(hy - ey) / l * (r + 0.3), (hx - ex) / l * (r + 0.3)
                c.line(qx - nx, qy - ny, qx + nx, qy + ny, cuff + str(lv[0] - 1 if near else 0), 0.28, only=cuff)
        if bell:
            nx = max(-1.0, min(1.0, (hx - ex) / 7.0))
            drop = 5.4 + (0 if raised else 0.6)
            s = self.p["sway"]
            qx, qy = at(0.55)
            c.blob([(qx - 1.8, qy - 1.8), (hx + nx * 0.6, hy - 2.2), (hx + 2.0, hy + 0.4), (hx + 1.8 + s * 0.8, hy + drop * 0.72), (hx - 0.6 + s, hy + drop), (hx - 2.8 + s * 0.7, hy + drop * 0.62), (qx - 2.2, qy + 1.8)], sleeve + str(lv[1]), edge=deep)
            c.blob([(hx - 0.8, hy - 0.4), (hx + 1.6, hy + 0.4), (hx + 1.2 + s * 0.8, hy + drop * 0.62), (hx - 0.4 + s, hy + drop * 0.84), (hx - 1.5 + s * 0.6, hy + drop * 0.5)], bell, only=sleeve)
            c.poly([(qx - 1.8, qy - 1.6), (hx - 0.6, hy - 1.8), (hx - 1.4, hy + 0.6), (qx - 1.0, qy + 0.6)], sleeve + str(lv[2]), only=sleeve)
            if band:
                c.line(hx + 2.2 + s * 0.4, hy + 0.2, hx + 1.6 + s * 0.8, hy + drop * 0.76, band, 0.5, only=sleeve)
                c.line(hx + 1.6 + s * 0.8, hy + drop * 0.76, hx - 0.8 + s, hy + drop * 0.98, band, 0.5, only=sleeve)
        elif band:
            qx, qy = at(0.84 if long else 0.2)
            nx, ny = -(hy - ey) / l * (r + 0.6), (hx - ex) / l * (r + 0.6)
            c.line(qx - nx, qy - ny, qx + nx, qy + ny, band if near else band[0] + str(max(0, int(band[1]) - 1)), 0.55, only=sleeve)
        if hand:
            self.fist(hx, hy, near, glove)
        return ex, ey


def folds(c, pts_list, tone, ramps):
    for q in pts_list:
        c.poly(q, tone, only=ramps)


# ------------------------------------------------------------------ cloth
# Each outfit draws: far arm, what hangs behind, legs, torso, near arm. Light falls from the upper left, and every shadow has a hard edge.
def dress_up(kind, slim=False):
    def draw(c, p, back):
        g = Fig(c, p, back)
        g.slim = slim
        g.wide = (0.90 if slim else 1.0) + {"apron": 0.10, "plate": 0.12, "mail": 0.06, "leather": 0.04}.get(kind, 0.0)
        OUTFITS[kind](g, -0.9 if slim else 0.0)
    return draw


def legs(g, ramp="P", levels=(1, 2, 3), **k):
    g.leg(False, ramp, levels, **k)
    g.leg(True, ramp, levels, **k)


def chest(g, w, ramp, waist=4.1, broad=5.4, long=14, lit=True):
    """The torso in one cloth: a lit flank, a hard shadow down the far side, and creases that run to the armpit and the belt."""
    c = g.torso()
    b, v = broad * g.wide / (1 if not g.slim else 0.97) + w * 0.3, waist + w
    c.blob([(-b + 0.6, 0.2), (-2.6, -1.4), (2.6, -1.4), (b - 0.6, 0.2), (b, 3), (v + 0.4, 9), (v, long), (-v, long), (-v - 0.4, 9), (-b, 3)], ramp + "2")
    shade = [(b - 1.8, -0.8), (b + 1, 1), (v + 1.4, 8), (v + 1, long), (v - 3.2, long), (v - 1.4, long - 2.6), (v - 2.6, 9.4), (v - 1.0, 7.0), (b - 3.0, 4.6), (b - 1.6, 2.6)]
    folds(c, [shade, [(-b, 3.6), (-b + 3.4, 5.4), (-b + 1.0, 5.0)], [(-v - 1, long - 1.4), (-v + 3.0, long - 3.6), (-v + 1.2, long)], [(-0.8, long), (0.9, long - 3.8), (0.7, long)]], ramp + "1", ramp)
    if lit:
        folds(c, [[(-b, 1.4), (-b + 1.6, -0.4), (-2.0, -1.2), (-2.4, 1.6), (-b + 1.6, 3.2), (-v + 0.4, 8.4), (-v - 0.4, 8.6), (-b, 4)]], ramp + "3", ramp)
        folds(c, [[(-b + 0.8, 0.2), (-2.4, -1.2), (-2.8, 0.2), (-b + 1.4, 1.6)]], ramp + "4", ramp)
    folds(c, [[(b - 1.0, 4.2), (b + 1, 4), (b - 2.6, 6.2)]], ramp + "0", ramp)
    if g.back:
        folds(c, [[(-0.3, 1.0), (0.4, 1.0), (0.6, long), (-0.2, long)], [(-2.6, 3), (-0.4, 5.4), (-2.0, 4.6)], [(2.6, 3), (0.6, 5.4), (2.0, 4.8)]], ramp + "1", ramp)
    return c, b, v


def neck(c, back, tone=None, x=1.0, depth=2.6):
    """The opening at the throat, with the shadow of the chin in it."""
    if back:
        if tone:
            c.poly([(-3, -1.9), (3, -1.9), (2.6, 0.3), (0, 0.9), (-2.6, 0.3)], tone, same=True)
        return
    if tone:
        c.poly([(x - 3.6, -1.9), (x + 3.2, -1.9), (x + 1.2, depth + 1.0), (x - 0.4, depth + 1.0)], tone, same=True)
    c.poly([(x - 2.3, -2.2), (x + 2.2, -2.2), (x + 0.5, depth)], "S1", same=True)
    c.poly([(x - 0.2, 0.2), (x + 1.4, -1.0), (x + 0.5, depth)], "S2", only="S")


def belt(c, v, y=12.0, tone="W1", buckle="M3", x=1.0, back=False, h=1.9, loop=False):
    c.poly([(-v - 0.6, y), (v + 0.6, y), (v + 0.6, y + h), (-v - 0.6, y + h)], tone, same=True)
    c.line(-v - 0.6, y + 0.1, v * 0.4, y + 0.1, tone[0] + str(min(4, int(tone[1]) + 2)), 0.25, only=tone[0])
    c.line(-v - 0.6, y + h, v + 0.6, y + h, tone[0] + "0", 0.25, only=tone[0])
    if not back:
        c.poly([(x - 1.2, y - 0.4), (x + 1.2, y - 0.4), (x + 1.2, y + h + 0.3), (x - 1.2, y + h + 0.3)], buckle, same=True)
        c.poly([(x - 0.5, y + 0.4), (x + 0.6, y + 0.4), (x + 0.6, y + h - 0.4), (x - 0.5, y + h - 0.4)], tone[0] + "0", same=True)
        if loop:                                    # the loose end hangs down
            c.poly([(x + 1.4, y + 0.6), (x + 2.6, y + 0.6), (x + 3.0, y + 4.6), (x + 2.2, y + 5.2), (x + 1.6, y + 4.4)], tone, edge=tone[0] + "0")


def pouch(c, x, y, tone="W2", w=2.4, h=2.8):
    c.poly([(x, y), (x + w, y), (x + w + 0.2, y + h - 0.4), (x + w - 0.4, y + h), (x + 0.2, y + h), (x - 0.2, y + h - 0.4)], tone, edge="W0")
    c.poly([(x, y), (x + w, y), (x + w, y + 1.0), (x + w * 0.5, y + 1.5), (x, y + 1.0)], tone[0] + str(int(tone[1]) + 1), same=True)
    c.poly([(x + w * 0.5 - 0.3, y + 1.0), (x + w * 0.5 + 0.3, y + 1.0), (x + w * 0.5 + 0.3, y + 1.6), (x + w * 0.5 - 0.3, y + 1.6)], "M3", same=True)


def skirt(c, v, ramp, top=13.5, hem=18.2, flare=1.6, trim=None, n=5, zig=0.7, under=None):
    """Pleats. Each one hangs to a point of its own, and the gaps between them are dark."""
    if under:
        c.poly([(-v, top), (v, top), (v + flare - 0.2, hem + 0.9), (0, hem + 1.7), (-v - flare + 0.2, hem + 0.9)], under, edge=under[0] + "0")
    top_x = [-v - 0.1 + (2 * v + 0.2) * i / n for i in range(n + 1)]
    low_x = [-v - flare + (2 * v + 2 * flare) * i / n for i in range(n + 1)]
    lit = {0: "3", 1: "2", n - 1: "1", n - 2: "1" if n > 4 else "2"}
    for i in range(n):
        a, b, x0, x1 = top_x[i], top_x[i + 1], low_x[i], low_x[i + 1]
        dip = zig * (1.0 if i % 2 else 0.4)
        c.poly([(a, top), (b, top), (x1, hem - 0.4), ((x0 + x1) / 2, hem + dip), (x0, hem - 0.4)], ramp + lit.get(i, "2"), same=i > 0)
        c.poly([(b - 0.9, top + 0.8), (b, top), (x1, hem - 0.2), (x1 - 1.1, hem + 0.4)], ramp + str(max(0, int(lit.get(i, "2")) - 1)), only=ramp)
    if trim:
        c.poly([(-v - flare - 1, hem - 1.6), (0, hem - 1.0), (v + flare + 1, hem - 1.6), (v + flare + 1, hem - 0.6), (0, hem + 0.1), (-v - flare - 1, hem - 0.6)], trim, only=ramp)


def strap(c, x0, y0, x1, y1, tone="W1", w=0.8):
    c.line(x0, y0, x1, y1, tone[0] + "0", w + 0.25)
    c.line(x0, y0, x1, y1, tone, w)
    c.line(x0 - w * 0.5, y0, x1 - w * 0.5, y1, tone[0] + str(int(tone[1]) + 1), 0.25)


def scarf(g, c, ramp="C", tails=True):
    """Wound twice round the neck. In front view the tails fly behind, see scarf_tail."""
    if g.back:
        c.blob([(-4.6, -2.4), (0, -3.2), (4.6, -2.4), (4.8, 0.2), (0, 1.6), (-4.8, 0.2)], ramp + "2", edge=ramp + "0")
        folds(c, [[(-4.6, -2.2), (0, -3), (-0.4, -1.4), (-4.4, -0.4)]], ramp + "3", ramp)
        c.line(-4.4, 0.0, 4.4, -0.8, ramp + "1", 0.3, only=ramp)
        if tails:
            scarf_tail(g, ramp, True)
            g.torso()
        return
    c.blob([(-4.6, -2.2), (0.4, -0.6), (5.6, -2.4), (5.4, 0.6), (1.2, 2.8), (-3.6, 1.6), (-4.8, 0)], ramp + "2", edge=ramp + "0")
    folds(c, [[(-4.6, -2), (0.4, -0.5), (0.6, 0.6), (-4.4, 0)]], ramp + "3", ramp)
    folds(c, [[(1.4, -0.4), (6, -2.4), (5.6, 1), (1.4, 3)]], ramp + "1", ramp)
    c.line(-4.2, 0.6, 1.0, 1.6, ramp + "1", 0.25, only=ramp)


def scarf_tail(g, ramp="C", back=False):
    c, s = g.abs(), g.p["sway"]
    x, y = CX + g.lean + (-2.6 if not back else 1.6), g.sy + 0.2
    for k, (dx, dy, w) in enumerate(((-9.6, 7.6, 1.5), (-7.0, 11.0, 1.4))):
        if back:
            dx, dy = (-3.0 + k * 3.4, 13.0 + k * 2)
        ex, ey = x + dx + s * 2.2, y + dy - abs(s) * 1.6
        mx, my = (x + ex) / 2 + s * 0.4, (y + ey) / 2 - 1.4
        c.poly([(x, y - w), (mx, my - w), (ex - 0.6, ey - w * 1.1), (ex + 0.4, ey), (ex - 0.2, ey + w), (mx + w * 0.4, my + w), (x + 1, y + w)], ramp + str(2 - k), edge="K")
        c.poly([(x, y - w), (mx, my - w), (ex - 0.6, ey - w), (mx, my - w * 0.1)], ramp + str(3 - k), only=ramp)


def o_tunic(g, w):
    """Farm and militia: a wrapped tunic with a short sleeve over a shirt, bandaged shins, a kerchief."""
    g.arm(False, "C", fore="S", long=False, wrap="T2", band="T2")
    legs(g, boot_h=3.0, wrap="T1", cuff="W3")
    c, b, v = chest(g, w, "C")
    skirt(c, v, "C", hem=18.0, trim="T3", under="T2", n=5)
    if not g.back:
        neck(c, False, "T3", 1.0, 2.8)
        c.poly([(3.4, -1.6), (5.0, -0.8), (0.4, 11.8), (-1.6, 11.8)], "C3", only="C")          # the lap of the wrap
        c.line(4.9, -0.8, 0.4, 11.8, "C0", 0.28, only="C")
        c.line(3.6, -1.4, -1.2, 11.6, "T3", 0.35, only="C")
        belt(c, v, loop=True)
        pouch(c, -v - 0.6, 13.0)
    else:
        neck(c, True, "T3")
        strap(c, 3.4, 0, -v, 11.6)
        belt(c, v, back=True)
        pouch(c, 0.6, 13.2, "W1")
    g.arm(True, "C", fore="S", long=False, wrap="T3", band="T3")


def o_apron(g, w):
    """Carpenter and cook: a heavy build, rolled sleeves, a long apron full of pockets."""
    g.arm(False, "C", long=False, r=2.6, roll="C2")
    legs(g, boot_h=3.6, r=2.25, cuff="W3")
    c, b, v = chest(g, w, "C", waist=5.7, broad=6.0)
    skirt(c, v, "C", hem=16.8, flare=0.6, n=4)
    if not g.back:
        neck(c, False, "C3", 1.0, 2.2)
        c.poly([(-2.6, 1.8), (4.8, 1.8), (6.2, 11.6), (6.8, 20.4), (3.2, 21.6), (-0.6, 21.0), (-4.8, 20.6), (-4.2, 11.6)], "T3", edge="K1")
        folds(c, [[(4.4, 1.6), (7, 11), (7.4, 22), (4.0, 22), (5.0, 16.4), (3.6, 12.4), (4.6, 8)], [(0.2, 12.6), (1.4, 22), (-0.8, 22)], [(-4.2, 12.4), (-1.6, 13), (-4.2, 15)]], "T2", "T")
        folds(c, [[(-2.4, 2), (0, 2), (-1.6, 9.6), (-3.8, 11)]], "T4", "T")
        c.line(-2.2, 2.0, -3.4, -1.4, "T1", 0.6); c.line(4.4, 2.0, 3.9, -1.4, "T1", 0.6)
        c.poly([(-3.0, 1.7), (5.0, 1.7), (5.1, 2.6), (-3.0, 2.6)], "W2", same=True)
        c.line(-4.4, 11.8, 6.4, 11.8, "W1", 0.75)
        c.poly([(-2.6, 14.4), (4.6, 14.4), (4.6, 18.4), (1.2, 19.2), (-2.6, 18.4)], "T2", same=True); c.poly([(-2.6, 14.4), (4.6, 14.4), (4.6, 15.2), (-2.6, 15.2)], "T4", same=True)
        c.line(1.0, 15.2, 1.0, 19.0, "T1", 0.25)
        c.line(3.0, 14.4, 4.2, 10.6, "W3", 0.5); c.poly([(3.2, 9.2), (5.4, 9.8), (5.0, 11.2), (2.9, 10.6)], "M3", edge="M0")       # a tool in the pocket
        c.line(-1.2, 14.4, -1.8, 12.6, "M3", 0.4)
        c.poly([(1.2, 5.6), (3.0, 5.0), (3.2, 6.4), (1.8, 7.2)], "T1", only="T")
    else:
        strap(c, -4.6, -0.6, 4.2, 11.6, "T1", 0.6); strap(c, 4.6, -0.6, -4.2, 11.6, "T1", 0.6)
        c.line(-6.2, 12.2, 6.2, 12.2, "T2", 0.8)
        s = g.p["sway"]
        for d in (-1, 1):
            c.blob([(0, 12.0), (d * 3.4, 10.4), (d * 3.8, 13.0), (0, 12.8)], "T3", edge="T0")
            c.poly([(0, 12.4), (d * 1.4, 12.8), (d * 2.6 + s, 18.4), (d * 0.6 + s, 17.6)], "T3" if d < 0 else "T2", edge="T0")
    g.arm(True, "C", long=False, r=2.75, roll="C3")


def fur(c, back, tone="T"):
    """A collar of points."""
    pts = [(-5.8, 0.2), (-5.4, -2.0), (-3, -3), (1, -2), (4.6, -3), (6.2, -1.6), (6.2, 0.6), (5.2, 0.4), (5.0, 2.6), (3.6, 1.4), (2.6, 3.8), (1.2, 2.2), (-0.2, 4.0), (-1.4, 1.8), (-3.2, 3.2), (-3.8, 1.2), (-5.4, 2.2)]
    c.poly(pts, tone + "3", edge=tone + "0")
    folds(c, [[(-5.6, -1.6), (-3, -2.8), (0, -1.8), (-1.6, 0), (-4.6, 0.4)]], tone + "4", tone)
    folds(c, [[(3, -2), (6.4, -2), (6, 3), (3.6, 1.4), (2.6, 4), (2.2, 0.4)]], tone + "2", tone)
    if not back:
        c.poly([(-1.4, -3), (3.4, -3), (1.8, -0.2)], "S1", same=True)


def o_vest(g, w):
    """Shepherd and hunter: a sleeveless hide vest with a fur collar, wide shirt sleeves, a quiver on the hip."""
    g.arm(False, "T", long=True, cuff="W", puff=0.5)
    if g.back:
        pass
    else:
        c = g.torso()                                   # the quiver looks out behind the hip
        c.poly([(-7.4, 7.4), (-4.6, 6.4), (-2.6, 17), (-5.0, 18)], "W1", edge="K")
        for x, y in ((-7.6, 4.4), (-6.2, 4.0), (-5.0, 4.6)):
            c.poly([(x - 0.4, y), (x + 1.0, y - 0.4), (x + 1.4, y + 2.6), (x + 0.2, y + 2.8)], "C3", edge="K")
    legs(g, boot_h=5.6, cuff="T3", strap=True)
    c, b, v = chest(g, w, "T")
    if not g.back:
        c.poly([(-b, 0), (-2.2, -1.4), (-1.0, 4), (-0.4, 11), (-1.6, 16.6), (-3.2, 15.4), (-v - 1.2, 17.0), (-v - 0.4, 9)], "C2", edge="C0")
        c.poly([(b, 0), (3.4, -1.4), (3.0, 4), (2.6, 11), (3.6, 16.6), (v - 0.2, 15.4), (v + 1.2, 16.8), (v + 0.4, 9)], "C1", edge="C0")
        folds(c, [[(-b, 0), (-2.6, -1.3), (-2.6, 5), (-3.6, 12), (-v, 9)]], "C3", "C"); folds(c, [[(v - 1, 6), (b, 3), (v + 1, 17), (v - 0.6, 16)]], "C0", "C")
        for y in (4.6, 6.8, 9.0):
            c.line(-0.9, y, 2.8, y + 1.1, "W3", 0.3); c.line(2.8, y, -0.9, y + 1.1, "W1", 0.25)
        belt(c, v, 12.0, "W1", "M3", 1.0)
        pouch(c, 2.6, 13.2, "W2", 2.2, 2.6)
        fur(c, False)
    else:
        c.blob([(-b, 0), (0, -1.2), (b, 0), (v + 0.8, 9), (v + 1, 16.2), (2.4, 15.4), (0, 17.4), (-2.4, 15.4), (-v - 1, 16.2), (-v - 0.8, 9)], "C2", edge="C0")
        folds(c, [[(-b, 0), (-2, -1.2), (-2.6, 9), (-3, 16), (-v, 16), (-v, 8)]], "C3", "C"); folds(c, [[(b - 2, 0), (b, 0), (v + 1, 17), (v - 1.6, 17)], [(-0.4, 8), (0.6, 8), (1, 17), (-0.8, 17)]], "C1", "C")
        c.poly([(1.0, 1.0), (4.6, 0.0), (1.6, 13.0), (-2.2, 12.6)], "W1", edge="W0"); folds(c, [[(1.0, 1.0), (2.6, 0.6), (-0.8, 12.8), (-2.2, 12.6)]], "W3", "W")
        for x in (1.0, 2.4, 3.8):
            c.poly([(x, -2.8), (x + 1.2, -3.2), (x + 1.0, 0.4), (x - 0.2, 0.6)], "C4" if x < 2 else "C3", edge="K")
        belt(c, v, 12.4, "W1", back=True)
        fur(c, True)
    g.arm(True, "T", long=True, cuff="W", puff=0.6)


def o_robe(g, w):
    """Mages: a long robe split over a pale lining, hanging sleeves, a pointed mantle and a sash."""
    g.arm(False, "C", long=True, puff=0.5, bell="C0", band="T2")
    legs(g, "T", (0, 0, 1), boot_h=3)
    c, b, v = chest(g, w, "C", waist=4.7)
    s = g.p["sway"]
    c.poly([(-v, 12), (v, 12), (v + 2.6, 26.4), (v + 0.6, 28.2), (2.4, 27.2), (0.6, 28.6), (-2.2, 27.4), (-v + 0.4, 28.4), (-v - 2.8, 26.6)], "C2")
    folds(c, [[(v - 1.8, 11), (v + 0.4, 11), (v + 3.6, 29), (v - 0.4, 29), (v - 0.4, 20)], [(-2.6, 15), (-1.6, 29), (-4.0, 29)]], "C1", "C")
    folds(c, [[(v - 0.6, 14), (v + 1.8, 29), (v + 0.6, 29)], [(-v + 2.4, 18), (-3.0, 29), (-3.6, 29)]], "C0", "C")
    folds(c, [[(-v + 0.4, 13), (-v + 1.6, 13), (-v + 0.4, 29), (-v - 1.8, 29)]], "C3", "C")
    if not g.back:
        c.poly([(0.0, 13), (2.8, 13), (4.4, 28), (0.6, 28.4), (-1.0, 27.4)], "T3", only="C"); folds(c, [[(1.8, 13), (3, 13), (5, 29), (2.6, 29)]], "T2", "T")      # the lining shows
        c.line(0.0, 13.4, -1.0, 27.6, "T1", 0.25); c.line(2.8, 13.4, 4.4, 28, "T1", 0.25)
    c.poly([(-10, 24.6), (2, 25.8), (10, 24.8), (10, 26.0), (2, 27.0), (-10, 25.8)], "T3", only="C")
    c.poly([(-v - 0.6, 10.8), (v + 0.6, 10.8), (v + 0.7, 13.8), (-v - 0.7, 13.8)], "T2", same=True)
    c.line(-v, 11.2, v, 11.2, "T4", 0.3); c.line(-v, 12.4, v, 12.9, "T1", 0.25)
    if not g.back:
        c.poly([(-2.8, 13), (-1.0, 13), (-0.8 + s, 20.4), (-1.8 + s, 21.6), (-3.2 + s, 20.6)], "T3", edge="T0"); c.line(-2.6, 19.4, -1.0, 19.4, "G2", 0.35)      # tail of the sash
        c.blob([(-3.4, 10.4), (-0.8, 10.6), (-0.8, 14.2), (-3.4, 14.2)], "T3", edge="T0")
        c.poly([(-b - 1.0, 1.0), (-3.4, -1.9), (1.2, -0.4), (4.6, -1.9), (b + 1.0, 1.0), (b - 0.2, 5.4), (3.8, 4.6), (1.4, 9.0), (-1.0, 4.8), (-4.0, 6.6)], "C3", edge="C0")
        folds(c, [[(1.4, -0.4), (b + 1.2, 0), (b, 6), (3.8, 4.6), (1.4, 9)]], "C2", "C")
        c.line(-4.0, 6.0, -1.0, 4.3, "T3", 0.45, only="C"); c.line(-1.0, 4.3, 1.4, 8.4, "T3", 0.45, only="C"); c.line(1.4, 8.4, 3.8, 4.1, "T3", 0.45, only="C"); c.line(3.8, 4.1, b, 4.9, "T2", 0.45, only="C")
        c.poly([(-3.0, -2.4), (0.2, -0.4), (-0.4, 1.6), (-4.0, -0.2)], "T3", edge="T0"); c.poly([(5.0, -2.4), (1.8, -0.4), (2.4, 1.6), (5.8, -0.2)], "T2", edge="T0")
        c.blob([(-0.3, 1.2), (1.2, 0.2), (2.7, 1.2), (1.2, 3.2)], "G2", edge="T1"); c.poly([(0.4, 0.8), (1.3, 0.8), (1.3, 1.7), (0.4, 1.7)], "G4", same=True)
    else:
        c.poly([(-b - 1.0, 1.0), (0, -2.0), (b + 1.0, 1.0), (b - 0.4, 6.0), (2.6, 7.0), (0, 13.0), (-2.6, 7.0), (-b + 0.4, 6.0)], "C3", edge="C0")
        folds(c, [[(0.2, -2), (b + 1.4, 1), (b, 6.4), (2.6, 7.2), (0.2, 13)]], "C2", "C")
        c.line(-b + 0.2, 5.5, -2.6, 6.4, "T3", 0.45, only="C"); c.line(-2.6, 6.4, 0, 12.2, "T3", 0.45, only="C"); c.line(0, 12.2, 2.6, 6.4, "T2", 0.45, only="C"); c.line(2.6, 6.4, b, 5.5, "T2", 0.45, only="C")
        c.blob([(-3.6, -2.4), (3.6, -2.4), (3.4, 0), (0, 1.0), (-3.4, 0)], "T3", edge="T0")
        c.blob([(0, 2.6), (1.4, 4.4), (0, 6.6), (-1.4, 4.4)], "T3", only="C")
    g.arm(True, "C", long=True, puff=0.5, bell="C0", band="T3")


def o_coat(g, w):
    """Herbalist, fisher, marksman: a long coat with a raised collar and split tails, and a scarf that never hangs still."""
    s = g.p["sway"]
    if not g.back:
        scarf_tail(g, "T")
    g.arm(False, "C", long=True, band="C3")
    if not g.back:
        c = g.torso()                                    # the far tail, seen inside out
        c.poly([(-4, 12), (4, 12), (5.4 + s * .4, 23.6), (1.0, 22.0), (-5.6 + s * .6, 24.2)], "C0", edge="K")
    legs(g, boot_h=6.2, cuff="W3", strap=True)
    c, b, v = chest(g, w, "T")
    if not g.back:
        c.poly([(-b, 0.2), (-2.4, -1.5), (-0.6, 4), (-0.6, 13), (-2.2, 20), (-2.8, 25.0), (-5.4, 23.4), (-v - 3.4, 24.4), (-v - 0.6, 12), (-b, 4)], "C2", edge="C0")
        c.poly([(b, 0.2), (3.6, -1.5), (3.0, 4), (3.0, 13), (4.2, 19), (5.4, 24.6), (v + 3.0, 23.2), (v + 0.6, 12), (b, 4)], "C1", edge="C0")
        folds(c, [[(-b, 0), (-2.8, -1.4), (-3, 6), (-4.0, 13), (-6.4, 24.6), (-8.4, 25), (-v, 10)]], "C3", "C")
        folds(c, [[(-2.6, 13.4), (-1.0, 13.4), (-3.0, 25.4), (-4.4, 24.4)]], "C1", "C"); folds(c, [[(v - 0.6, 12), (v + 1, 12), (v + 3.4, 24), (v + 1.2, 24)]], "C0", "C")
        c.line(-0.7, 4, -0.7, 13, "C4", 0.28, only="C"); c.line(-2.0, 19, -2.8, 24.8, "C3", 0.28, only="C")
        for y in (5.2, 7.6, 10.0):
            for x in (-2.2, 3.7):
                c.poly([(x, y), (x + 0.9, y), (x + 0.9, y + 0.9), (x, y + 0.9)], "M4" if x < 0 else "M3", same=True)
        belt(c, v, 12.0, "W1", "M3", 1.2, loop=True)
        pouch(c, -v - 0.8, 13.4, "W2", 2.4, 2.8)
        scarf(g, c, "T")
        c.poly([(-5.6, -2.6), (-2.8, -0.6), (-3.2, 3.8), (-6.2, 1.8)], "C3", edge="C0"); c.poly([(6.2, -2.8), (4.4, -0.8), (4.2, 3.6), (6.4, 1.6)], "C1", edge="C0")
    else:
        c.poly([(-b, 0), (0, -1.5), (b, 0), (v + 0.6, 12), (v + 3.2, 24.0), (3.6, 22.8), (1.2 + s, 25.0), (0.2, 15), (-0.8 + s, 25.0), (-3.6, 22.8), (-v - 3.2, 24.0), (-v - 0.6, 12)], "C2", edge="C0")
        folds(c, [[(-b, 0), (-2, -1.4), (-2.6, 11), (-3.6, 24), (-8.4, 25), (-v, 11)]], "C3", "C")
        folds(c, [[(b - 2, 0), (b, 0), (v + 3.6, 25), (v - 1.0, 25)], [(-0.5, 2), (0.4, 2), (0.6, 13), (-0.5, 13)], [(-2.0, 14), (-0.4, 14), (-0.8, 25.4), (-2.4, 24)], [(0.8, 14), (2.4, 14), (3.4, 24), (1.4, 25)]], "C1", "C")
        folds(c, [[(-0.2, 14), (0.5, 14), (1.0 + s, 25.4), (-0.6 + s, 25.4)]], "C0", "C")
        c.poly([(-3.4, 10.8), (3.4, 10.8), (3.4, 12.6), (-3.4, 12.6)], "C3", edge="C0")
        for x in (-2.6, 1.8):
            c.poly([(x, 11.2), (x + 0.9, 11.2), (x + 0.9, 12.1), (x, 12.1)], "M3", same=True)
        scarf(g, c, "T")
        c.poly([(-5.4, -2.6), (5.4, -2.6), (4.8, 0.6), (0, 1.6), (-4.8, 0.6)], "C3", edge="C0"); folds(c, [[(1, -3), (6, -3), (5, 1), (1, 2)]], "C2", "C")
    g.arm(True, "C", long=True, band="C4")


def o_dress(g, w):
    """The potter's: puffed sleeves, a laced bodice, an apron over a skirt with a frill below."""
    g.arm(False, "T", long=False, puff=0.9, roll="C2")
    g.leg(False, "S", (1, 2, 2), boot_h=5.4, cuff="W3")
    g.leg(True, "S", (1, 2, 3), boot_h=5.4, cuff="W3")
    c, b, v = chest(g, w, "C", waist=4.4, broad=5.6)
    skirt(c, v + 0.4, "C", top=11.6, hem=22.4, flare=3.8, trim="C4", n=6, zig=0.5, under="T4")
    if not g.back:
        c.poly([(-b + 0.6, 0), (-1.8, -1.6), (3.8, -1.6), (b - 1, 0), (3.6, 3.2), (1.0, 4.0), (-2.4, 3.2)], "T4", edge="T1")
        neck(c, False, None, 1.0, 1.4)
        c.poly([(-0.6, 3.6), (2.8, 3.6), (2.4, 11.4), (-0.4, 11.4)], "C1", only="C")
        for y in (4.4, 6.2, 8.0, 9.8):
            c.line(-0.5, y, 2.5, y + 0.9, "T4", 0.28); c.line(2.5, y, -0.5, y + 0.9, "T3", 0.25)
        c.blob([(0.2, 2.4), (-1.4, 1.6), (-1.4, 3.8), (0.6, 3.4), (1.2, 3.0), (3.0, 3.8), (3.2, 1.6), (1.4, 2.4)], "C3", edge="C0")          # a bow
        c.poly([(-3.0, 12.4), (4.4, 12.4), (6.0, 20.2), (3.4, 21.4), (0.8, 20.6), (-1.8, 21.4), (-4.6, 20.2)], "T3", edge="T1")
        folds(c, [[(2.6, 12), (4.6, 12), (7, 21), (3.8, 22)], [(-0.4, 14), (0.8, 22), (-1.6, 22)]], "T2", "T"); folds(c, [[(-2.8, 13), (-1.4, 13), (-2.8, 20.6), (-4.4, 20.4)]], "T4", "T")
        c.poly([(1.4, 15.4), (4.2, 15.2), (4.8, 18.4), (1.8, 18.8)], "T2", edge="T1")
        c.poly([(-v - 1, 10.8), (v + 1, 10.8), (v + 1, 12.8), (-v - 1, 12.8)], "T4", same=True); c.line(-v - 1, 12.6, v + 1, 12.6, "T1", 0.25)
    else:
        c.poly([(-3.6, -1.8), (3.6, -1.8), (2.8, 1.4), (0, 2.2), (-2.8, 1.4)], "T4", edge="T1")
        c.poly([(-v - 1, 10.8), (v + 1, 10.8), (v + 1, 12.8), (-v - 1, 12.8)], "T4", same=True)
        s = g.p["sway"]
        for d in (-1, 1):
            c.poly([(0, 12.0), (d * 1.6, 12.4), (d * 3.4 + s, 21.4), (d * 1.0 + s, 20.6)], "T3" if d < 0 else "T2", edge="T0")
            c.blob([(0, 11.6), (d * 3.4, 9.4), (d * 4.6, 12.0), (d * 3.2, 14.0), (0, 12.6)], "T4" if d < 0 else "T3", edge="T0")
        c.blob([(-1, 10.8), (1, 10.8), (1, 13), (-1, 13)], "T3", edge="T0")
    g.arm(True, "T", long=False, puff=1.0, roll="C3")


def o_rags(g, w):
    g.arm(False, "S", long=False, wrap="T2")
    legs(g, "P", (1, 2, 3), boot=None, wrap="T1")
    c, b, v = chest(g, w, "C", waist=4.6, broad=5.4)
    c.poly([(-v, 12), (v, 12), (v + 1, 18), (v - 1.2, 16.6), (1.6, 19.4), (0, 16.8), (-2, 19), (-3, 16.6), (-v - 1, 18.6)], "C1", edge="K")
    folds(c, [[(-v, 12), (-1.6, 12), (-2.4, 16), (-v - 0.4, 17)]], "C2", "C")
    c.line(-v - 0.4, 12.4, v + 0.4, 12.0, "T2", 0.7); c.poly([(1.6, 12.4), (2.6, 12.4), (3.2, 16.6), (2.2, 17)], "T2", edge="T0")
    if not g.back:
        neck(c, False, None, 1.2, 4.6)
        c.poly([(-4, 5), (-1, 4.4), (-1.4, 8), (-4, 8.4)], "T2", only="C"); c.poly([(2.4, 6.6), (4.4, 6.2), (4.0, 9.2), (2.2, 9.0)], "T1", only="C")
        for x, y in ((2.2, 6.2), (4.0, 6.0), (2.0, 8.8)):
            c.line(x, y, x + 0.6, y + 0.7, "T4", 0.25)
    else:
        c.poly([(1, 4), (4, 3.6), (4.2, 7), (1.6, 7.6)], "T2", only="C")
    g.arm(True, "S", long=False, wrap="T3")


def o_leather(g, w):
    """Miner, caravan guard and everybody's second star: a hard jerkin in bands, a skirt of straps, knee guards."""
    g.arm(False, "C", long=True, cuff="W", glove="W")
    legs(g, boot_h=6.0, cuff="W3", strap=True, knee="W")
    c, b, v = chest(g, w, "W", waist=4.5)
    folds(c, [[(-b, 0), (-2, -1.4), (-1.0, 3), (-2.0, 9), (-v, 10)]], "W4", "W")
    skirt(c, v, "C", hem=17.4, flare=1.2, n=5)
    n = 5
    for i in range(n):
        x = -v - 0.4 + (2 * v + 0.8) * i / n
        d = (i - 2) * 0.35
        c.poly([(x, 13.0), (x + 1.8, 13.0), (x + 1.9 + d, 17.6), (x + 0.9 + d, 18.6), (x + d, 17.6)], "W3" if i < 1 else "W2" if i < 3 else "W1", edge="W0")
        c.poly([(x + 0.5 + d * .8, 16.0), (x + 1.3 + d * .8, 16.0), (x + 1.3 + d * .8, 16.8), (x + 0.5 + d * .8, 16.8)], "M3" if i < 3 else "M2", same=True)
    if not g.back:
        for y in (4.2, 7.0, 9.8):                       # the bands of the jerkin
            c.line(-v - 1, y, v + 1, y + 0.3, "W0", 0.28, only="W"); c.line(-v - 1, y + 0.5, 0.6, y + 0.7, "W4", 0.25, only="W")
        c.line(1.0, 1.0, 1.0, 11.6, "W0", 0.3)
        for y in (2.8, 5.6, 8.4):
            c.poly([(0.0, y), (2.2, y), (2.2, y + 1.0), (0.0, y + 1.0)], "W1", same=True); c.poly([(1.4, y), (2.4, y), (2.4, y + 1.0), (1.4, y + 1.0)], "M3", same=True)
        c.poly([(-4.4, -2.4), (0.2, -0.4), (-0.4, 2.2), (-4.6, 0.8)], "C3", edge="C0"); c.poly([(5.6, -2.4), (1.8, -0.4), (2.4, 2.2), (5.6, 0.8)], "C2", edge="C0")
        c.poly([(-0.8, -2.2), (3.2, -2.2), (1.1, 0.2)], "S1", same=True)
        belt(c, v, 11.6, "W1", "M3", 1.0)
        pouch(c, 2.8, 13.0, "W3", 2.2, 2.6)
    else:
        for y in (4.2, 7.0, 9.8):
            c.line(-v - 1, y, v + 1, y, "W0", 0.28, only="W")
        c.line(0, -1, 0, 11.6, "W0", 0.3)
        c.blob([(-4.4, -2.4), (4.4, -2.4), (4, 0.4), (0, 1.2), (-4, 0.4)], "C3", edge="C0")
        belt(c, v, 11.6, "W1", back=True)
    g.arm(True, "C", long=True, cuff="W", glove="W")


def rings(c, x0, x1, y0, y1):
    """Links, two pixels to a ring."""
    y, k = y0, 0
    while y < y1:
        x = x0 + (k % 2) * 0.5
        while x < x1:
            c.poly([(x, y), (x + 0.5, y), (x + 0.5, y + 0.5), (x, y + 0.5)], "M0" if k % 2 else "M1", only="M")
            x += 1.0
        y += 0.5 if k % 2 else 1.0
        k += 1


def o_mail(g, w):
    """Order knight, engineer: a hauberk to the thigh under a split tabard, steel to the knee."""
    s = g.p["sway"]
    g.arm(False, "M", long=True, glove="W", cuff="W", r=2.05)
    legs(g, "P", (1, 2, 3), boot="M", boot_h=6.4, knee="M")
    c, b, v = chest(g, w, "M", broad=6.0, waist=5.0)
    c.poly([(-v, 12), (v, 12), (v + 1.4, 17.6), (-v - 1.4, 17.6)], "M1", edge="K")
    rings(c, -9, 9, 0, 18)
    if not g.back:
        c.poly([(-3.4, -1.6), (4.8, -1.6), (4.4, 12), (5.6 + s * .5, 20.4), (3.6 + s * .5, 19.4), (1.2 + s * .5, 22.4), (-1.4 + s * .5, 19.6), (-4.0 + s * .5, 20.6), (-3.2, 12)], "C2", edge="C0")
        folds(c, [[(-3.4, -1.6), (-1.0, -1.6), (-1.2, 12), (-2.0, 20), (-4.4, 21), (-3.4, 12)]], "C3", "C")
        folds(c, [[(3.4, -1.6), (5, -1.6), (5, 12), (6.4, 21), (3.6, 20), (3.0, 12)], [(0.6, 14), (1.8, 23), (0.0, 21)]], "C1", "C")
        c.line(-3.2, -1, -3.0, 12, "T3", 0.35, only="C"); c.line(4.6, -1, 4.2, 12, "T2", 0.35, only="C")
        c.line(-4.0 + s * .5, 19.8, -1.4 + s * .5, 18.8, "T3", 0.4, only="C"); c.line(-1.4 + s * .5, 18.8, 1.2 + s * .5, 21.6, "T3", 0.4, only="C"); c.line(1.2 + s * .5, 21.6, 3.6 + s * .5, 18.6, "T3", 0.4, only="C"); c.line(3.6 + s * .5, 18.6, 5.6 + s * .5, 19.6, "T2", 0.4, only="C")
        c.poly([(1.0, 3.0), (3.0, 5.6), (1.0, 9.6), (-1.0, 5.6)], "T4", only="C"); c.poly([(1.0, 4.4), (2.0, 5.7), (1.0, 7.8), (0.0, 5.7)], "C1", same=True)      # the order's sign
        c.blob([(-4.6, -2.6), (0.6, -1.2), (5.6, -2.6), (5.4, 0.4), (1.0, 2.2), (-4.4, 0.4)], "M2", edge="M0"); rings(c, -5, 6, -2.4, 2.4)
        c.line(-4.4, -2.2, 0.4, -1.0, "M4", 0.35, only="M")
    else:
        c.poly([(-4, -1.6), (4, -1.6), (4, 12), (5.0 + s, 20.6), (1.6 + s, 19.6), (0, 22 + 0), (-1.6 + s, 19.6), (-5.0 + s, 20.6), (-4, 12)], "C2", edge="C0")
        folds(c, [[(-4, -1.6), (-1.8, -1.6), (-1.8, 12), (-3.0, 21), (-5.4, 21), (-4, 12)]], "C3", "C"); folds(c, [[(2.4, -1.6), (4.2, -1.6), (4.2, 12), (6, 21), (2.6, 20)], [(-0.4, 13), (0.6, 13), (0.6, 22), (-0.6, 22)]], "C1", "C")
        c.line(-5.0 + s, 19.7, -1.6 + s, 18.8, "T3", 0.4, only="C"); c.line(1.6 + s, 18.8, 5.0 + s, 19.7, "T2", 0.4, only="C")
        c.blob([(-4.8, -2.6), (4.8, -2.6), (4.4, 1.0), (0, 2.0), (-4.4, 1.0)], "M2", edge="M0"); rings(c, -5, 5, -2.4, 2.0)
    belt(c, v + 0.2, 11.4, "W1", "T4", 1.0, g.back, loop=True)
    g.arm(True, "M", long=True, glove="W", cuff="W", r=2.1)


def o_plate(g, w):
    """Commanders: a full harness, edged in brass, with a cloth at the waist."""
    s = g.p["sway"]
    g.arm(False, "M", long=True, glove="M", r=2.4, cuff="M")
    legs(g, "M", (1, 2, 3), boot="M", boot_h=7.0, r=2.35, knee="M")
    c, b, v = chest(g, w, "M", broad=6.1, waist=4.8)
    c.poly([(-v, 12), (v, 12), (v + 1.6 + s * .4, 20.6), (3.4 + s * .5, 19.2), (1.2 + s * .5, 23.4), (-1.0 + s * .5, 19.4), (-v - 1.8 + s * .4, 21)], "C2", edge="C0")
    folds(c, [[(1.4, 12), (7, 12), (8, 22), (3.4, 19.2), (1.6, 23)]], "C1", "C"); folds(c, [[(-v, 12), (-v + 1.6, 12), (-v + 0.4, 21), (-v - 2, 21)]], "C3", "C")
    if not g.back:
        c.line(-1.0 + s * .5, 18.6, 1.2 + s * .5, 22.4, "T4", 0.4, only="C"); c.line(1.2 + s * .5, 22.4, 3.4 + s * .5, 18.4, "T3", 0.4, only="C")
        c.blob([(-5.8, 1.0), (-1, -0.6), (1.2, 0.2), (1.2, 8.0), (-3.0, 8.6), (-5.8, 5)], "M3", same=True)
        c.blob([(1.2, 0.2), (4.6, -0.4), (6.2, 1.8), (5.8, 6.2), (3.6, 8.6), (1.2, 8.0)], "M2", same=True); c.poly([(4.0, 0.4), (7, 1), (6, 7), (3.6, 8.8), (4.6, 4.6)], "M1", only="M")
        c.poly([(-4.8, 1.6), (-2.0, 0.6), (-2.6, 3.0), (-3.4, 5.4), (-4.8, 4.0)], "M4", same=True)
        c.line(1.2, 0.4, 1.2, 8.0, "M0", 0.28)
        c.line(-5.2, 7.0, -2.8, 8.9, "T4", 0.4); c.line(-2.8, 8.9, 1.2, 8.3, "T4", 0.4); c.line(1.2, 8.3, 3.6, 8.9, "T3", 0.4); c.line(3.6, 8.9, 5.4, 7.0, "T3", 0.4)
        c.line(-4.4, 10.2, 4.6, 10.2, "M0", 0.28); c.line(-4.4, 10.7, 1.0, 10.7, "M4", 0.25)
        c.blob([(-4.4, -3.0), (0.8, -1.6), (5.4, -3.0), (5.4, -0.2), (1.0, 1.4), (-4.2, -0.2)], "M3", edge="M0"); c.poly([(1.2, -1.8), (6, -3), (5.6, 0.4), (1.2, 1.6)], "M2", only="M")
        c.line(-4.0, -0.2, 1.0, 1.2, "T4", 0.35, only="M"); c.line(1.0, 1.2, 5.2, -0.2, "T3", 0.35, only="M")
        c.poly([(0.0, 2.6), (2.4, 2.6), (2.4, 4.6), (1.2, 6.0), (0.0, 4.6)], "T4", edge="M0"); c.poly([(0.8, 3.2), (1.6, 3.2), (1.6, 4.2), (0.8, 4.2)], "C3", same=True)
    else:
        c.line(0, -1, 0, 11, "M0", 0.3)
        c.blob([(-5.6, 1), (-0.8, 0.4), (-1.0, 8), (-4.4, 8)], "M3", same=True); c.poly([(-4.6, 1.4), (-2.4, 1), (-3, 4.6), (-4.6, 4)], "M4", same=True)
        c.line(-5.2, 8.6, 5.2, 8.6, "T3", 0.4); c.line(-4.6, 10.2, 4.6, 10.2, "M0", 0.28)
        c.blob([(-4.6, -2.8), (4.6, -2.8), (4.2, 0.4), (0, 1.2), (-4.2, 0.4)], "M3", edge="M0"); c.line(-4, 0.2, 4, 0.2, "T4", 0.35, only="M")
    for d in (-1, 1):                                    # plates over the hips
        x = d * (v - 0.6) + 0.2
        for k in (1, 0):
            y = 12.8 + k * 2.0
            c.poly([(x - 2.2, y), (x + 2.2, y), (x + 2.4 + d * 0.5, y + 2.6), (x + d * 0.5, y + 3.4), (x - 2.4 + d * 0.5, y + 2.6)], ("M2" if d < 0 else "M1") if not k else ("M1" if d < 0 else "M0"), edge="M0")
            c.line(x - 1.8, y + 0.4, x + 1.0, y + 0.4, "M4" if d < 0 else "M2", 0.25)
        c.line(x - 2.2 + d * 0.5, 17.2, x + d * 0.5, 18.0, "T4" if d < 0 else "T3", 0.35); c.line(x + d * 0.5, 18.0, x + 2.2 + d * 0.5, 17.2, "T3", 0.35)
    belt(c, v, 11.2, "W1", "T4", 1.2, g.back)
    g.arm(True, "M", long=True, glove="M", r=2.45, cuff="M")


OUTFITS = {"tunic": o_tunic, "apron": o_apron, "vest": o_vest, "robe": o_robe, "coat": o_coat, "dress": o_dress, "rags": o_rags,
           "leather": o_leather, "mail": o_mail, "plate": o_plate}


# ------------------------------------------------------------------ what a star adds
def spaulder(c, x, y, s, size, ramp, near, trim=None, plates=2, rivets=False):
    """A shoulder piece: a dome with plates that fan out over the arm. s is the side it leans to."""
    lo, mid, hi, top = (ramp + k for k in (("0", "2", "3", "4") if near else ("0", "1", "2", "3")))
    for k in range(plates, 0, -1):
        w, dy, dx = size * (1.0 - 0.13 * k), size * 0.42 * k, s * size * 0.10 * k
        q = [(x + dx - w * 0.92, y + dy - 0.4), (x + dx + w * 0.92, y + dy - 0.4), (x + dx + s * 0.5 + w * 0.80, y + dy + size * 0.42), (x + dx + s * 0.6, y + dy + size * 0.62), (x + dx + s * 0.3 - w * 0.80, y + dy + size * 0.42)]
        c.poly(q, mid if k % 2 == 0 else ramp + ("1" if near else "0"), edge="K" if k == plates else lo)
        c.line(q[4][0] + 0.4, q[4][1] - 0.3, q[3][0], q[3][1] - 0.4, trim or (hi if near else mid), 0.3, only=ramp)
    c.blob([(x - size, y + 0.9), (x - size * 0.92, y - size * 0.40), (x - s * size * 0.12, y - size * 0.80), (x + size * 0.92, y - size * 0.40), (x + size, y + 0.9), (x, y + size * 0.46)], mid, edge="K")
    c.blob([(x - size * 0.78, y - 0.1), (x - size * 0.62, y - size * 0.42), (x - size * 0.05, y - size * 0.66), (x + size * 0.18, y - size * 0.36), (x - size * 0.40, y + 0.1)], hi, same=True)
    c.poly([(x - size * 0.55, y - size * 0.32), (x - size * 0.15, y - size * 0.55), (x - size * 0.05, y - size * 0.40), (x - size * 0.48, y - size * 0.12)], top, same=True)
    c.poly([(x + size * 0.45, y - size * 0.6), (x + size * 1.1, y - size * 0.1), (x + size, y + 1.4), (x + size * 0.4, y + 1.2)], ramp + ("1" if near else "0"), only=ramp)
    if trim:
        c.line(x - size * 0.92, y + 0.6, x, y + size * 0.36, trim, 0.42, only=ramp)
        c.line(x, y + size * 0.36, x + size * 0.92, y + 0.6, trim[0] + str(max(0, int(trim[1]) - 1)), 0.42, only=ramp)
    if rivets:
        for d in (-0.6, 0.0, 0.6):
            c.poly([(x + d * size - 0.25, y + 0.1), (x + d * size + 0.25, y + 0.1), (x + d * size + 0.25, y + 0.6), (x + d * size - 0.25, y + 0.6)], top, same=True)


def gear(star):
    """Worn over any outfit. Each star is a new outline, so rank reads before colour does.
    2 one leather shoulder and a strap, 3 steel on both and a half cape, 4 a brass-edged harness, 5 winged, 6 with shards of light."""
    def draw(c, p, back):
        g = Fig(c, p, back)
        far, near = g.shoulder(False), g.shoulder(True)
        side = -1 if not back else 1
        s = p["sway"]
        t = g.torso()
        k = 1 if not back else -1
        if star == 2:
            strap(t, -4.4 * k, 0.2, 4.4 * k, 10.8, "W1", 0.7)
            if not back:
                t.poly([(0.2, 4.6), (1.8, 4.0), (2.6, 5.4), (1.0, 6.2)], "M3", edge="W0")
        if star == 3:                            # half a cape, off the far shoulder
            x = 4.6 * k
            t.poly([(x - 2.4 * k, -0.6), (x + 1.6 * k, 0.4), (x + (3.8 + s * .5) * k, 9), (x + (4.4 + s * .8) * k, 15.6), (x + 2.4 * k, 14.6), (x + 0.4 * k, 16.4), (x - 1.2 * k, 14.2), (x - 0.4 * k, 7)], "C1" if not back else "C2", edge="K")
            folds(t, [[(x - 1.6 * k, 0), (x - 0.2 * k, 0), (x + 1.2 * k, 14.6), (x + 0.2 * k, 16)], [(x + 1.6 * k, 4), (x + 2.6 * k, 5), (x + 3.6 * k, 15.6), (x + 2.6 * k, 15)]], "C2" if not back else "C3", "C")
            t.line(x + (4.4 + s * .8) * k, 14.8, x + 2.4 * k, 13.8, "T3", 0.4, only="C"); t.line(x + 2.4 * k, 13.8, x + 0.4 * k, 15.6, "T3", 0.4, only="C")
        if star >= 4 and not back:               # a short cuirass over whatever they came in
            t.poly([(-4.8, 0.2), (-2, -1.4), (3, -1.4), (5.0, 0.2), (5.0, 4.2), (3.6, 7.2), (0.8, 8.8), (-2.8, 7.2), (-4.8, 4.2)], "M2", edge="K")
            folds(t, [[(-5, 0), (0.8, -2), (0.8, 9), (-3, 7.4), (-5, 4)]], "M3", "M"); folds(t, [[(-4.2, 0.8), (-1.6, -0.2), (-2.2, 2.4), (-4.0, 3.6)]], "M4", "M")
            folds(t, [[(3.4, -1), (6, 0), (5.4, 5), (3.6, 7.6), (2.2, 8), (3.6, 4.4)]], "M1", "M")
            t.line(-4.6, 4.2, -2.6, 6.6, "T4", 0.4); t.line(-2.6, 6.6, 0.8, 8.1, "T4", 0.4); t.line(0.8, 8.1, 3.4, 6.6, "T3", 0.4); t.line(3.4, 6.6, 4.8, 4.2, "T3", 0.4)
            if star >= 5:
                t.line(-3.2, 5.0, 0.8, 1.6, "T4", 0.28); t.line(0.8, 1.6, 4.0, 4.6, "T3", 0.28)
            if star == 6:
                t.line(0.8, 4.4, 0.8, 7.4, "G3", 0.35); t.line(-2.4, 5.8, -0.6, 4.6, "G2", 0.3); t.line(2.2, 4.6, 3.6, 5.6, "G2", 0.3)
        if star >= 3 and not back:
            t.blob([(-4.4, -2.9), (0.8, -1.5), (5.2, -2.9), (5.0, -0.3), (1.0, 1.0), (-4.0, -0.3)], "M3", edge="M0"); t.poly([(1.0, -1.7), (6, -3), (5.2, 0.2), (1, 1.4)], "M2", only="M")
            if star >= 4:
                t.line(-3.8, -0.4, 1.0, 0.8, "T4", 0.35, only="M"); t.line(1.0, 0.8, 4.8, -0.4, "T3", 0.35, only="M")
        if star >= 5 and not back:
            t.blob([(-0.6, 1.8), (0.9, 0.5), (2.4, 1.8), (0.9, 4.2)], "G2", edge="T4"); t.poly([(0.2, 1.3), (1.1, 1.3), (1.1, 2.3), (0.2, 2.3)], "G4", same=True)
        g.abs()
        fx, fy, nx, ny = far[0] - side * 0.5, far[1] - 1.2, near[0] + side * 0.5, near[1] - 1.2
        if star == 2:
            spaulder(c, nx, ny, side, 3.2, "W", True, None, 2, True)
        elif star == 3:
            spaulder(c, fx, fy, -side, 2.7, "M", False, None, 1)
            spaulder(c, nx, ny, side, 3.5, "M", True, None, 2, True)
        else:
            for x, y, d, n in ((fx, fy, -side, False), (nx, ny, side, True)):
                size = (3.7 if n else 3.0) + (star - 4) * 0.25
                if star >= 5:                    # three blades like the feathers of a wing
                    for i, (a, b, r) in enumerate(((1.30, 0.15, 0.9), (1.75, -0.95, 1.0), (1.45, -2.05, 0.9))):
                        c.poly([(x + d * size * 0.2, y - 0.6 - i * 0.7), (x + d * size * 0.9, y + 0.9 - i * 1.2), (x + d * (size * a + 2.6 + (star - 5) * 0.8), y + size * b - 1.6 - (star - 5) * 0.8)], ("T4" if i != 1 else "T3") if n else ("T3" if i != 1 else "T2"), edge="K")
                spaulder(c, x, y, d, size, "M", n, "T4", 2)
                if star >= 5 and n:
                    c.blob([(x - 0.9, y - 0.8), (x, y - 1.7), (x + 0.9, y - 0.8), (x, y + 0.4)], "G3", edge="T3")
            if star == 6:                        # shards that hang in the air behind the shoulders
                bob = p["bob"] * 0.6 + s * 0.4
                for i, (dx, dy, h) in enumerate(((13.0, -5.5, 2.9), (15.2, 1.5, 2.2), (11.6, -13.0, 2.2))):
                    for d in (-1, 1):
                        x, y = CX + g.lean + d * dx, g.sy + dy + bob * (1 if i % 2 else -1)
                        c.poly([(x, y - h), (x + 1.0, y), (x, y + h), (x - 1.0, y)], "G3", edge="W1"); c.poly([(x - 1.0, y), (x, y - h), (x, y)], "G4", same=True)
    return draw


def cape(star):
    """Hangs from the shoulders and follows a moment late. Longer and richer with each star."""
    def draw(c, p, back):
        g = Fig(c, p, back)
        t = g.torso()
        s = p["sway"]
        n = {4: 23.0, 5: 25.6, 6: 26.6}[star]
        x0, x1 = -10.4 + s * 1.2, 10.0 + s * 0.8          # the lower corners
        if back:
            hem = [(x1, n - 1.4), (x1 * 0.62, n + 0.4), (x1 * 0.36, n - 1.2), (s * 0.9, n + 0.8), (x0 * 0.36, n - 1.2), (x0 * 0.62, n + 0.4), (x0, n - 1.4)]
            if star == 6:                                # split into two tails
                hem = [(x1 + 0.8, n + 0.6), (x1 * 0.62, n - 2.0), (x1 * 0.42, n - 0.4), (0.4 + s * 0.6, 15.5), (x0 * 0.42, n - 0.4), (x0 * 0.62, n - 2.0), (x0 - 0.8, n + 0.6)]
            t.poly([(-6.4, 0.2), (0, -1.8), (6.4, 0.2), (7.6, 9), *hem, (-7.6, 9)], "C2", edge="K")
            folds(t, [[(-6.4, 0), (-3.6, -1), (-4.4, 9), (x0 * 0.55, n + 1), (x0 - 1.4, n + 1), (-7.8, 9)], [(0.8, 5), (1.8, 5), (x1 * 0.38, n), (x1 * 0.2, n + 1)]], "C3", "C")
            folds(t, [[(-1.8, 4), (-0.6, 3), (s * 0.7, n + 1), (x0 * 0.30, n + 1)], [(4.4, 2), (7.2, 1), (x1 + 2, n + 1), (x1 * 0.66, n + 1)], [(-3.6, 9), (-3.0, 9), (x0 * 0.52, n + 1), (x0 * 0.62, n + 1)]], "C1", "C")
            folds(t, [[(6.0, 6), (7.8, 6), (x1 + 1.6, n + 1), (x1 * 0.86, n + 1)], [(-1.2, 9), (-0.8, 9), (s * 0.5, n + 1), (x0 * 0.14, n + 1)]], "C0", "C")
            if star >= 5:
                t.poly([(x0 - 2, n - 3.4), (x0 * 0.62, n - 1.8), (0, n - 2.4), (x1 * 0.62, n - 1.8), (x1 + 2, n - 3.4), (x1 + 2, n - 2.4), (x1 * 0.62, n - 0.8), (0, n - 1.4), (x0 * 0.62, n - 0.8), (x0 - 2, n - 2.4)], "T4", only="C")
                t.poly([(0, 6), (3.0, 9.6), (0, 14.6), (-3.0, 9.6)], "T4" if star == 5 else "G3", only="C"); t.poly([(0, 7.8), (1.6, 9.8), (0, 12.4), (-1.6, 9.8)], "C1", only="TG")
                fur(t, True)
            else:
                t.blob([(-6.0, 0.0), (0, -2.4), (6.0, 0.0), (4.4, 2.2), (0, 3.2), (-4.4, 2.2)], "C3", edge="C0"); t.line(-4.4, 2.0, 4.4, 2.0, "T3", 0.4, only="C")
        else:
            hem = [(x1 + 0.4, n - 2.0), (6.6, n - 0.4), (3.0, n - 2.4), (-1.0, n - 0.6), (-5.0, n - 2.0), (x0 + 1.0, n + 0.2), (x0 - 2.0, n - 1.6)]
            t.poly([(-7.2, 0.6), (7.0, 0.6), (8.2, 9), *hem, (-8.8 + s * 0.3, 9)], "C1", edge="K")
            folds(t, [[(-7.4, 1), (-5.8, 1), (-7.0, 10), (x0 + 1.8, n + 1), (x0 - 2.4, n + 1), (-9, 9)], [(7.0, 5), (8.0, 6), (x1, n), (x1 - 1.4, n)]], "C2", "C")
            folds(t, [[(-7.8, 7), (-7.0, 7), (x0 + 0.6, n + 1), (x0 - 0.6, n + 1)]], "C3", "C")
            folds(t, [[(-2.6, 13), (3, 13), (5, n + 1), (-5, n + 1)]], "C0", "C")
            if star >= 5:
                t.poly([(x0 - 3, n - 3.4), (x0 + 1, n - 1.8), (0, n - 3.2), (x1 + 2, n - 3.4), (x1 + 2, n - 2.4), (0, n - 2.2), (x0 + 1, n - 0.8), (x0 - 3, n - 2.4)], "T3" if star == 5 else "G2", only="C")
    return draw


def rune(strong):
    """The awakened engraving, burning through the cloth."""
    def draw(c, p, back):
        g = Fig(c, p, back)
        t = g.torso()
        x = 1.0 if not back else 0.0
        for a, b in (((x, 1.8), (x + 2.2, 5)), ((x + 2.2, 5), (x, 8.8)), ((x, 8.8), (x - 2.2, 5)), ((x - 2.2, 5), (x, 1.8))):
            t.line(*a, *b, "G3", 0.3)
        t.poly([(x, 3.6), (x + 1.0, 5), (x, 7.0), (x - 1.0, 5)], "G4")
        t.line(x - 3.8, 3.2, x - 2.6, 4.6, "G2", 0.28)
        t.line(x + 3.8, 3.2, x + 2.6, 4.6, "G2", 0.28)
        t.line(x, 9.4, x, 11.4, "G2", 0.28)
        if strong:
            for d in (-1, 1):
                t.line(x + d * 4.4, 7.0, x + d * 1.6, 9.2, "G3", 0.3); t.line(x + d * 4.4, 7.0, x + d * 4.0, 9.8, "G2", 0.28)
                t.poly([(x + d * 2.8 - 0.4, 1.4), (x + d * 2.8 + 0.4, 1.4), (x + d * 2.8 + 0.4, 2.2), (x + d * 2.8 - 0.4, 2.2)], "G4")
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
