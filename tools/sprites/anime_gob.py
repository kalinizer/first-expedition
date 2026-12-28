"""Goblin faces in the anime style, and the small drawing kit that monsters.py and held.py share.

Heads are measured in fine pixels from the middle of the skull, two to a rig unit. Each kind has an outline of its own:
plain has a tufted crest and wide ears, the bowman a drooping hood and a feather, the shaman antlers, the raider an iron saw.
"""
import math
from rig import CX
from canvas import TONES

# extra cel steps between the ordinary ones: 5 is the hard shadow under an edge, 6 the hot rim of light
TONES.update({"S5": (1, 7), "S6": (3, 13), "M5": (12, 3), "M6": (13, 15), "W5": (14, 3), "C5": (7, 5), "T5": (10, 9), "T6": (11, 12), "G5": (15, 15)})

KEYS = {"K": "K", "k": "K1", "a": "S0", "b": "S1", "s": "S2", "S": "S3", "D": "S4", "g": "G1", "G": "G2", "l": "G3", "L": "G4", "w": "X3",
        "T": "T4", "t": "T3", "u": "T2", "v": "T1", "r": "X1", "R": "X0", "M": "M3", "m": "M2", "n": "M1", "c": "C2", "C": "C3", "d": "C1"}


# ------------------------------------------------------------------ the kit
def leaf(a, b, tip, bow=0.0, n=6):
    """A pointed shape from the root a..b to its tip, bowed sideways: tufts, claws, horns, feathers."""
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    dx, dy = tip[0] - mx, tip[1] - my
    d = math.hypot(dx, dy) or 1
    ox, oy = -dy / d * bow, dx / d * bow
    q = lambda s, t: (s[0] + (tip[0] - s[0]) * t + ox * 4 * t * (1 - t), s[1] + (tip[1] - s[1]) * t + oy * 4 * t * (1 - t))
    left = [q(a, t / n) for t in range(n + 1)]
    right = [q(b, t / n) for t in range(n)]
    mid = [q((a[0] * 0.4 + b[0] * 0.6, a[1] * 0.4 + b[1] * 0.6), t / n) for t in range(n + 1)]
    return left + right[::-1], mid + right[::-1], left + mid[::-1]


def tuft(c, a, b, tip, tones=("K1", "K", "H0"), bow=0.0, edge="K"):
    whole, dark, _ = leaf(a, b, tip, bow)
    c.poly(whole, tones[0], edge=edge)
    if tones[1] != tones[0]:
        c.poly(dark, tones[1], only=tones[0][0])


def bone(c, a, b, prof, ramp="S", lv=(1, 2, 3), edge="K", hot=False):
    """A limb with a silhouette: prof is [(how far along, bulge on the left of the way, bulge on the right)].
    Two hard cel steps, always lit from the upper left, whichever way the limb points."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = math.hypot(dx, dy) or 0.01
    ux, uy = dx / d, dy / d
    nx, ny = uy, -ux                                  # left of the way there, on screen
    at = lambda t, o: (a[0] + dx * t + nx * o, a[1] + dy * t + ny * o)
    left = [at(t, l) for t, l, _ in prof]
    right = [at(t, -r) for t, _, r in prof]
    cap0, cap1 = at(-0.02 - prof[0][1] * 0.5 / d, 0), at(1.02 + prof[-1][1] * 0.4 / d, 0)
    whole = [cap0] + left + [cap1] + right[::-1]
    lo, mid, hi = (ramp + str(k) for k in lv)
    c.blob(whole, mid, edge=edge)
    lit = nx * -0.5 + ny * -0.86                      # is the left edge the lit one
    s = 1 if lit >= 0 else -1
    A, B = (0, 1) if s > 0 else (1, 0)
    far = [at(t, -s * (r if s > 0 else l) * 1.25) for t, l, r in prof]
    inn = [at(t, -s * (r if s > 0 else l) * (0.12 if abs(lit) > 0.35 else 0.45)) for t, l, r in prof]
    c.poly(inn + far[::-1], lo, only=ramp)
    if hi != mid:
        rim = [at(t, s * (l if s > 0 else r) * 1.2) for t, l, r in prof[:-1]]
        rin = [at(t, s * (l if s > 0 else r) * 0.42) for t, l, r in prof[:-1]]
        c.poly(rim + rin[::-1], hi, only=ramp)
        if hot:
            c.poly([at(prof[1][0] - .08, s * prof[1][1 + A * 0 + (0 if s > 0 else 1)] * .95), at(prof[1][0] + .16, s * prof[1][1 + (0 if s > 0 else 1)] * .9),
                    at(prof[1][0] + .1, s * prof[1][1 + (0 if s > 0 else 1)] * .55), at(prof[1][0] - .06, s * prof[1][1 + (0 if s > 0 else 1)] * .6)], ramp + "6" if ramp in "SM" else ramp + "4", only=ramp)
    return at


class Head:
    """Where the skull is this frame. c is left in fine pixels around it."""

    def __init__(self, c, p, back, drop, fwd=1.4):
        self.c, self.p, self.back = c, p, back
        self.x = round((CX + p["lean"] * 1.1 + p["hx"] + (fwd if not back else fwd * 0.3)) * 2) / 2
        self.y = round((23.5 + p["bob"] + p["hy"] + drop) * 2) / 2
        self.f = p["sway"] * 1.4
        self.hurt = p["blink"] and p["mouth"] == 2
        self.dead = p["blink"] and bool(p["rot"])
        self.yell = p["mouth"] == 2 and not self.hurt
        self.snarl = p["mouth"] == 1 and not p["blink"]
        self.droop = 7.0 if self.hurt or self.dead else -3.0 if self.yell else 0.0
        c.at(lambda a, b: (self.x + a / 2.0, self.y + b / 2.0))

    def stamp(self, x, y, rows, swap=None):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != ".":
                    self.c.pix2(x + i, y + j, KEYS[(swap or {}).get(ch, ch)])

    def ear(self, s, pts, inside, near):
        c = self.c
        if self.dead and s < 0:                      # the ear he is lying on is crushed under him
            pts, inside = ([(s * (11 + max(0, abs(x) - 11) * .3) if abs(x) > 11 else x, y) for x, y in q] for q in (pts, inside))
        tone = ("S2" if near else "S1") if not self.back else ("S1" if near else "S2")
        c.blob(pts, tone, edge="K")
        if not self.back:
            c.poly(inside, "S0", only="S")


# eyes, two sizes: near one and far one
WINCE_N = ["............", "KK..........", ".KKKK.......", "...KKKKK....", ".....KKKKK..", "...KKKK.....", ".KKKK.......", "............"]
WINCE_F = ["........", "......KK", "...KKKK.", ".KKKK...", "KKKK....", "..KKKK..", "....KKK.", "........"]
SHUT_N = ["............", "............", "KK..........", ".KKKKK......", "...KKKKKK...", "............", "............", "............"]
SHUT_F = ["........", "........", "......KK", "...KKKK.", ".KKKK...", "........", "........", "........"]
DEAD_N = ["............", "..KK...KK...", "...KK.KK....", "....KKK.....", "...KK.KK....", "..KK...KK...", "............", "............"]
DEAD_F = ["........", "KK...KK.", ".KK.KK..", "..KKK...", ".KK.KK..", "KK...KK.", "........", "........"]


def eyes(h, near, far, at=(-8, -6), at2=(7, -6)):
    if h.dead:
        near, far = DEAD_N, DEAD_F
    elif h.hurt:
        near, far = WINCE_N, WINCE_F
    elif h.p["blink"]:
        near, far = SHUT_N, SHUT_F
    h.stamp(*at, near)
    h.stamp(*at2, far)


# ------------------------------------------------------------------ the plain goblin: a grinning thief
GOB_NEAR = ["KK..........", ".KKKK.......", "..KGGKKKK...", "..KgGGKGGKK.", "...gGGKGGgK.", "...lgGKGg...", "....lggl....", "............"]
GOB_FAR = ["......KK", "...KKKK.", ".KKGGGK.", "KGGKGGK.", ".gGKGg..", "..gKgl..", "...ll...", "........"]
MAD_NEAR = ["KKK.........", ".KKKKK......", "..KKKKKKK...", "..KlGGGKKKK.", "..KGGKKGGgK.", "...lGGKGGl..", "...glGGGl...", "....bbbb...."]
MAD_FAR = [".....KKK", "...KKKK.", ".KKKKKK.", "KKGGGlK.", "KGKKGGK.", ".lGKGGl.", "..lGGl..", "...bb..."]


def plain(h):
    c, p, f, back = h.c, h.p, h.f, h.back
    d = h.droop
    for s, near in ((-1, True), (1, False)):
        tip = (s * 34.0, -16.0 - f * s + d)
        h.ear(s, [(s * 11, -7), (s * 20, -13 + d * .3), tip, (s * 27, -4 + d * .7), (s * 23, -5 + d * .5), (s * 21, 0 + d * .3), (s * 11, 6)],
              [(s * 13, -3), (s * 21, -9 + d * .3), (s * 29, -12.6 - f * s + d), (s * 22, -3 + d * .4), (s * 13, 3)], near)
    ring = round(d * .4)
    if not h.dead:
        h.stamp(-25, -1 + ring, [".TT.", "T..T", "T..T", ".TT."])
    if back:
        c.blob([(-15, -2), (-12, -13), (0, -17), (13, -12), (16, -2), (11, 9), (0, 13), (-11, 9)], "S2", edge="K")
        c.poly([(-14, -2), (-10, -12), (0, -16), (-2, -10), (-9, -3), (-11, 5)], "S3", only="S")
        c.poly([(4, -16), (18, -8), (16, 8), (4, 14), (9, 2)], "S1", only="S")
        c.line(0, 4, 0.6, 12, "S1", 0.5, only="S")
    else:
        c.blob([(-15, -3), (-12, -13), (0, -17), (12, -13), (16.6, -3), (15.6, 5), (9, 11.6), (3, 13.6), (-6, 11), (-13, 5)], "S3", edge="K")
        c.poly([(-15, 2), (-9, 4), (-3, 9), (8, 10), (17, 5), (9, 14), (-6, 13), (-15, 6)], "S2", only="S")
        c.poly([(-15, -18), (18, -18), (17, -8), (6, -7), (-4, -8), (-15, -4)], "S2", only="S")
        c.poly([(-2, -17), (9, -15), (11, -11), (3, -10), (-2, -12)], "S3", only="S")
        mad = p["mouth"] > 0
        eyes(h, MAD_NEAR if mad else GOB_NEAR, MAD_FAR if mad else GOB_FAR)
        h.stamp(3, 1, ["..S.", ".SSb", "bbbb"])
        if h.dead:
            h.stamp(-3, 6, [".KKKKKKKKK.", "KwKKKwKKKwK", "KKrrrKKKKK.", "..RrrrK....", "...RrK....."])
        elif p["mouth"]:
            h.stamp(-5, 5, ["KKKKKKKKKKKKKKK", "KwKKwKKwKKwKKwK", ".KrKKrrrrKrrKK.", ".KKrrrrrrrrKwK.", "..KwKKwKKwKKK..", "...KKKKKKKK...."])
        else:
            h.stamp(-6, 6, ["K..............K", ".KKKKKKKKKKKKKK.", "..KwKKwKKwKKwK..", "...w..KKKK..w...", "................"])
    for a, t in ((-6, (-14 - f, -26)), (0, (-4 - f, -31)), (6, (7 - f, -26))):
        tuft(c, (a - 3.4, -14.6), (a + 3.4, -15), t, bow=1.6)
    c.blob([(-5, -14), (5, -14.6), (4, -18.6), (-4, -18)], "X1", edge="K")


# ------------------------------------------------------------------ the bowman: a sly one under somebody else's hood
SLY_NEAR = ["............", "KKKK........", ".KKKKKKKKK..", "..KKKKKKKKK.", "..KlGKKGGGK.", "...lGKKGGl..", "....glGgl...", "............"]
SLY_FAR = ["........", ".....KKK", "..KKKKK.", "KKKKKK..", "KGKKGK..", ".GKKGl..", "..glg...", "........"]
AIM_NEAR = SHUT_N


def cap(h):
    c, p, f, back = h.c, h.p, h.f, h.back
    d = h.droop
    # ears folded back by the hood: long, low, one with a bite out of it
    for s, near in ((-1, True), (1, False)):
        y = 2 + d * .8 - f * s * .6
        tip = (s * 31.0, y - 1) if near else (s * 28.0, y - 3)
        h.ear(s, [(s * 11, -5), (s * 20, -7 + d * .3), tip, (s * 23, 3 + d * .4), (s * 20.6, 1 + d * .3), (s * 18, 5.4 + d * .3), (s * 10, 6)],
              [(s * 13, -2), (s * 20, -4 + d * .3), (s * 27, y - 1), (s * 19, 2 + d * .3), (s * 12, 3)], near)
    # the tail of the hood hangs behind and swings
    q = f * 1.6
    if back:
        c.blob([(-16, 5), (-15.6, -8), (-8, -19), (3, -22), (13, -15), (17, -3), (15, 9), (7, 14), (-6, 14)], "C2", edge="K")
        c.poly([(-17, 4), (-15, -8), (-7, -19), (2, -22), (-1, -12), (-8, -4), (-11, 9)], "C3", only="C")
        c.poly([(8, -22), (19, -8), (17, 12), (4, 16), (9, 2)], "C1", only="C")
        c.line(1.5, -20, 2.4, 13, "C0", 0.5, only="C")
        c.blob([(-4, -19), (6, -20), (5 - q * .3, -8), (0 - q * .8, 6), (-6 - q * 1.2, 15), (-5.4 - q, 3), (-7 - q * .4, -8)], "C2", edge="K")
        c.poly([(1, -20), (7, -20), (5 - q * .3, -8), (0 - q * .8, 6), (-6 - q * 1.2, 15), (-1 - q * .8, -2)], "C1", only="C")
    else:
        c.blob([(-9, -15), (2, -21), (-8 - q * .4, -23), (-19 - q * .8, -18), (-25 - q, -6), (-23.6 - q * 1.4, 2), (-19 - q, -5), (-15, -9)], "C2", edge="K")
        c.poly([(-9, -14), (-15, -14), (-20 - q * .8, -9), (-23.6 - q * 1.4, 3), (-15, -8)], "C1", only="C")
        # narrow face, needle chin, a nose that arrives first
        c.blob([(-13, -4), (-11, -13), (0, -16), (12, -13), (15.6, -3), (14.6, 4), (9.4, 10), (5.4, 15.4), (3.4, 15), (-5, 9.6), (-12, 4)], "S3", edge="K")
        c.poly([(-14, 2), (-8, 4), (-2, 8), (7, 9), (16, 4), (8, 14), (4.6, 17), (-6, 11), (-14, 6)], "S2", only="S")
        c.poly([(-15, -18), (18, -18), (18, -5), (8, -3.4), (-3, -4), (-15, -1)], "S1", only="S")                      # what the hood hides
        aim = p["pull"] > 0 and not h.hurt
        eyes(h, AIM_NEAR if aim else SLY_NEAR, SLY_FAR, (-8, -6), (7, -6))
        c.poly([(2, -1), (6, -2), (13.6, 5.2), (11, 6.4), (6, 4.6), (2, 3.4)], "S3", edge="S0")
        c.poly([(3, 1.4), (12, 5.4), (11, 6.6), (5, 4.6)], "S2", only="S"); h.stamp(4, 0, ["DD", ".D"])
        if h.dead:
            h.stamp(-2, 8, ["KKKKKKK", "KwKKwKK", ".KrrK..", "..RK..."])
        elif h.hurt or h.yell:
            h.stamp(-4, 7, ["KKKKKKKKKK.", "KwKwKKwKwKK", ".KrrrrrrrK.", ".KKrrrrKK..", "..KwKKwK...", "...KKKK...."])
        elif p["mouth"]:
            h.stamp(-5, 6, ["K..........", ".KKKKKKKKKK", "..KwKwKwKK.", "...KKKKKK.."])
        else:                                                    # one corner up, one fang out
            h.stamp(-7, 4, ["KK...........", ".KK..........", "..KKKK......K", "...wKKKKKKKK.", "...w..wK....."])
        # the hood: a peak over the brow, edge turned out
        c.blob([(-16, 5), (-17, -6), (-12, -17), (-2, -23), (8, -21.6), (15.6, -13), (18.6, -1.6), (16.6, -2), (14, -7), (6.6, -6.4), (4.2, -3.4), (0, -7.4), (-8, -7.4), (-12, -1), (-12.6, 6)], "C2", edge="K")
        c.poly([(-17, 4), (-17, -6), (-12, -17), (-2, -23), (3, -22), (-3, -15), (-10, -8), (-13.4, 0)], "C3", only="C")
        c.poly([(6, -23), (17, -13), (20, 0), (13, -6), (10, -14)], "C1", only="C")
        for a, b in (((-15, 5), (-14.4, -2)), ((-14.4, -2), (-10, -9)), ((-10, -9), (0, -9)), ((0, -9), (4.4, -5.4)), ((4.4, -5.4), (7, -8.4)), ((7, -8.4), (15, -8))):
            c.line(*a, *b, "W1", 0.8, only="C")
        for x, y in ((-15, 2), (-13, -5), (-7, -9), (11, -8.4)):
            c.line(x, y, x + 1, y + 1.6, "T4", 0.5, only="CW")
    # a stolen feather, held by a stolen coin
    s = 1 if not back else -1
    r = f * 1.2
    c.poly([(s * 7, -15), (s * 6, -25), (s * 11 - r, -36), (s * 17 - r, -41), (s * 17 - r, -33), (s * 15.4 - r * .6, -29.4), (s * 16.4 - r * .6, -26), (s * 13, -20), (s * 10, -14)], "X1", edge="K")
    c.poly([(s * 9, -14), (s * 10.4, -26), (s * 16.4 - r, -40), (s * 18 - r, -30), (s * 14, -18)], "X0", only="K")
    c.line(s * 8.4, -15, s * 15.4 - r, -37, "T4", 0.45)
    c.blob([(s * 6, -14), (s * 8.6, -17), (s * 11.2, -14.4), (s * 8.6, -11.6)], "G2", edge="K")


# ------------------------------------------------------------------ the shaman: nobody has been home for a while
WILD_NEAR = ["....KKKKK....", "..KKwwwwwKK..", ".KwwwwwwwwwK.", ".KwwwGGGwwwK.", "KwwwGlKlGwwwK", "KwwwGKKKGwwwK", "KwwwGlKlGwwwK", ".KwwwGGGwwwK.", ".KKwwwwwwwKK.", "...KKKKKKK..."]
WILD_FAR = [".KKKK...", "KKKKKKK.", ".KwwwwKK", "KwGGGwwK", "KwGKGwwK", "KwGGGwK.", ".KKKKK..", "........"]
RAVE_NEAR = ["....KKKKK....", "..KKGGGGGKK..", ".KGGlllllGGK.", ".KGlLLLLLlGK.", "KGllLwwwLllGK", "KGllLwKwLllGK", "KGllLwwwLllGK", ".KGlLLLLLlGK.", ".KKGlllllGKK.", "...KKKKKKK..."]
RAVE_FAR = [".KKKKKK.", "KKGGGGKK", "KGlLLlGK", "KGLwwLGK", "KGLKwLGK", "KGlLLlGK", ".KGGGGK.", "..KKKK.."]


def antler(c, s, f, near):
    a, b = ("T4", "T3") if near else ("T3", "T2")
    q = f * .4
    x = lambda v: s * v
    main = [(x(5), -21), (x(9), -29), (x(17), -33), (x(20) - q, -40), (x(18) - q, -47), (x(23.4) - q, -40), (x(21.4), -31), (x(13), -26), (x(10), -20)]
    c.poly(main, a, edge="K")
    c.poly(leaf((x(11), -29.6), (x(15), -31.4), (x(9) - q, -42), -s * 1.2)[0], a, edge="K")
    c.poly(leaf((x(19), -35), (x(21), -31), (x(30) - q, -36), s * 1.4)[0], b, edge="K")
    c.poly([(x(8), -20), (x(12), -26.6), (x(20.8), -31), (x(22.4) - q, -40), (x(21), -31), (x(14), -25)], b, only="T")


def skull(h):
    c, p, f, back = h.c, h.p, h.f, h.back
    d = h.droop
    for s, near in ((-1, True), (1, False)):
        y = -2 + d * .8 - f * s
        h.ear(s, [(s * 11, -6), (s * 19, -7 + d * .3), (s * 30, y - 5), (s * 34, y + 2), (s * 28, y + 1), (s * 21, 3 + d * .4), (s * 10, 6)],
              [(s * 13, -2), (s * 20, -4 + d * .3), (s * 28, y - 2), (s * 20, 1 + d * .3), (s * 12, 3)], near)
    for s in (-1, 1) if not h.dead else (1,):                                # beads on wire
        x, y = s * 25, 3 + d * .6
        c.line(x, y, x - f * .4, y + 6, "K", 0.5)
        c.blob([(x - 2 - f * .4, y + 7), (x - f * .4, y + 5), (x + 2 - f * .4, y + 7), (x - f * .4, y + 9.4)], "X1" if s < 0 else "G2", edge="K")
    antler(c, 1 if not back else -1, f, False)
    if back:
        c.blob([(-14, -2), (-12, -13), (0, -17), (13, -12), (15, -2), (10, 9), (0, 13), (-10, 9)], "S1", edge="K")
        for x, l in ((-12, 14), (-7, 19), (-1, 16), (5, 20), (10, 13)):          # hair like wet string
            tuft(c, (x - 3.4, -6), (x + 3.4, -6), (x - 1 - f, l), ("C2", "C1", ""), bow=1)
        c.blob([(-14, -8), (-13, -19), (-5, -26), (6, -26), (14, -19), (15, -8), (8, -4.6), (0, -7), (-8, -4.6)], "T4", edge="K")
        c.poly([(4, -28), (16, -20), (17, -6), (6, -4), (9, -14)], "T3", only="T")
        c.poly([(0, -25), (2, -19), (-0.6, -15), (1.4, -8), (0.2, -8), (-2, -15), (0.4, -19)], "K1", only="T")
    else:
        for x, l in ((-14, 14), (-11, 19)):
            tuft(c, (x - 2.6, -6), (x + 3, -6), (x - 3 - f * 1.4, l), ("C2", "C1", ""), bow=1.4)
        tuft(c, (12, -6), (16, -6), (16 - f, 14), ("C1", "C1", ""), bow=-1)
        # a gaunt face, all cheekbone
        c.blob([(-14, -4), (-11, -13), (0, -16), (12, -13), (15.6, -4), (16, 3), (11.6, 8), (8, 14.6), (1, 16), (-6, 12.6), (-10, 6.6), (-14, 3)], "S3", edge="K")
        c.poly([(-15, 3), (-9, 5), (-6, 11), (1, 13), (9, 12), (17, 3), (9, 17), (-6, 15), (-15, 6)], "S2", only="S")
        c.poly([(-15, -18), (18, -18), (18, -6), (-15, -5)], "S1", only="S")
        c.poly([(-9.6, 5), (-6.6, 7.4), (-5, 12), (-9, 9)], "S1", only="S"); c.poly([(13, 4.6), (12, 9), (10, 11), (11, 7)], "S1", only="S")
        rave = p["glow"] > 0.4 and not h.hurt
        if h.dead or h.hurt or (p["blink"] and not rave):
            eyes(h, None, None, (-8, -4), (7, -4))
        else:
            h.stamp(-10, -7, RAVE_NEAR if rave else WILD_NEAR); h.stamp(7, -5, RAVE_FAR if rave else WILD_FAR)
        if not rave:
            h.stamp(-9, 4, ["b........b", ".bbb..bbb."])
        h.stamp(3, 1, ["..Sb", ".SSb", "KbbK"])
        c.line(-13, 1, -10.6, 7, "X1", 0.6, only="S"); c.line(15.4, 0, 13.6, 6, "X1", 0.6, only="S")
        if h.dead:
            h.stamp(-5, 7, ["KKKKKKKKKKKKK", "KwKwwKwKKwKwK", ".KKKKrrrKKKK.", "....KrrrK....", "....KrrRK....", ".....KKK....."])
        elif p["mouth"] or rave:                                             # laughing at something behind you
            h.stamp(-8, 4, ["KK..............KK", ".KKKKKKKKKKKKKKKK.", ".KwwKwKwwKwKwwKwK.", ".KKwKKKKKKKKKKKK..", "..KKRRrrrrrrRKwK..", "..KwKRrrrrrrRKK...", "...KKKwKwwKwKK....", ".....KKKKKKK......"])
        else:
            h.stamp(-8, 5, ["K................K", "KKKKKKKKKKKKKKKKKK", ".KwKwwKwKwKKwKwwK.", ".KwKKwKwKKKwKwKwK.", "..KKKKKKKKKKKKKK..", "......RrrrK.......", ".......KKK........"])
        # the skull of something that also trusted him
        c.blob([(-14, -8), (-14.6, -17), (-7, -25.4), (4, -26.6), (13, -21), (17, -12), (18, -7), (14, -5), (11, -9.6), (4, -10), (-3, -10), (-8, -8.4), (-10.4, -3.6), (-13, -4)], "T4", edge="K")
        c.poly([(7, -27), (17, -18), (20, -6), (13, -4), (12, -10), (9, -17)], "T3", only="T")
        c.poly([(-16, -9), (-9, -11), (-3, -12), (12, -11.6), (19, -8), (14, -4), (10, -9), (-3, -9), (-10, -3), (-16, -3)], "T3", only="T")
        c.poly([(-5, -25), (4, -26), (5, -23), (-3, -21), (-8, -17), (-10, -19)], "T6", only="T")
        c.poly([(-7, -18), (-2.4, -18.6), (0.4, -15), (-2, -12.4), (-6.4, -13)], "K"); c.poly([(7, -18.4), (11.4, -17), (12.6, -13.6), (9, -12.4), (6.6, -15)], "K")
        g = "G4" if rave else "G2"
        h.stamp(-4, -16, ["ll", "ll"] if not rave else ["LLL", "LLL", "LL."]); h.stamp(9, -16, ["ll", "ll"] if not rave else ["LL.", "LLL", ".LL"])
        c.poly([(3, -14.6), (4.6, -14.6), (5, -11), (2.8, -11)], "K")
        for x in (-7, -3, 1.4, 6, 10):
            c.poly([(x - 1.4, -10.4), (x + 1.4, -10.4), (x + .2, -6.6)], "T4", edge="K")
        c.line(1, -26, 3, -21, "T1", 0.5, only="T"); c.line(3, -21, 1, -18, "T1", 0.5, only="T")
    antler(c, -1 if not back else 1, f, True)


# ------------------------------------------------------------------ the raider: a jaw with a helmet on
BRUTE_NEAR = ["KKKK........", "KKKKKKK.....", ".KKKKKKKKKK.", ".KlGGGKKKKKK", ".KLlGKKGGGgK", ".KllGKKGGgK.", "..KgGKKGgK..", "...KKgggK...", ".....KKK...."]
BRUTE_FAR = ["......KK", "...KKKKK", ".KKKKKKK", "KKwwwwK.", "KwwtwwK.", "KwwwwwK.", ".KwwwK..", "..KKK..."]
RAGE_NEAR = ["KKKK........", "KKKKKKK.....", ".KKKKKKKKKK.", "KLLlGGKKKKKK", "KLLLlGKKlGGK", "KLLLlKKKlGGK", ".KLLlKKKlGK.", "..KllGGGGK..", "...KKKKKK..."]


def raider(h):
    c, p, f, back = h.c, h.p, h.f, h.back
    d = h.droop
    for s, near in ((-1, True), (1, False)):                                 # short, chewed ears
        y = -5 + d - f * s * .6
        h.ear(s, [(s * 13, -6), (s * 20, -8 + d * .4), (s * 28, y - 4), (s * 26, y + 1), (s * 23, y + 1), (s * 24, y + 5), (s * 18, 5 + d * .3), (s * 12, 7)],
              [(s * 14, -2), (s * 20, -4 + d * .4), (s * 24, y), (s * 18, 2 + d * .3), (s * 13, 4)], near)
    if back:
        c.blob([(-17, 0), (-14, -12), (0, -16), (15, -12), (18, 0), (16, 11), (7, 16), (-7, 16), (-15, 11)], "S2", edge="K")
        c.poly([(-16, -2), (-10, -4), (-9, 8), (-15, 12)], "S3", only="S"); c.poly([(9, -4), (20, -4), (18, 16), (3, 17), (10, 8)], "S1", only="S")
        c.line(0, 0, 0.6, 14, "S1", 0.8, only="S")                              # a neck like a bollard, and what hair the helmet left
        for x, l in ((-12, 9), (-6, 12), (0, 14), (6, 12), (12, 9)):
            tuft(c, (x - 3.6, -5), (x + 3.6, -5), (x - 1 - f, l), bow=1)
    else:
        c.blob([(-16, -4), (-13, -13), (0, -16), (14, -13), (18, -4), (19, 5), (17, 12), (10, 16), (0, 16), (-10, 13), (-15.6, 6)], "S2", edge="K")
        c.poly([(-13, 0), (-2, 2), (4, 1), (4, 6), (-8, 7), (-12, 4)], "S3", only="S"); c.poly([(8, 1), (15, 0), (17, 4), (9, 6)], "S3", only="S")
        c.poly([(-17, -17), (19, -17), (19, -4), (-17, -4)], "S1", only="S")
        eyes(h, RAGE_NEAR if p["mouth"] else BRUTE_NEAR, BRUTE_FAR, (-10, -6), (9, -6))
        c.blob([(1, 1.4), (4, -3), (7.6, -2.6), (11, 1.6), (10, 5), (2, 5)], "S3", edge="S0")                # a nose that met a shield
        h.stamp(3, 3, ["KK", "K."]); h.stamp(8, 3, ["KK", ".K"]); h.stamp(2, 5, ["TTTTTTTTT", "t.......t"])
        c.line(9.6, -9, 14.6, 5, "S4", 0.55, only="S"); c.line(12.6, -3, 9.4, -1.4, "S4", 0.45, only="S")
        c.poly([(-15, 1), (-8, 3), (-8, 5), (-15, 3)], "X1", only="S"); c.poly([(-14.6, 5), (-8, 6.4), (-8.6, 8.4), (-13, 7.6)], "X1", only="S")
        jaw = (4.0 if h.yell or h.hurt else 2.4) if p["mouth"] or h.dead else 0.0
        if jaw:
            c.blob([(-9, 6), (4, 7), (17, 5.6), (15, 13 + jaw), (4, 15 + jaw), (-8, 13 + jaw)], "K")
            c.poly([(-4, 11), (5, 9.6), (13, 11), (11, 13 + jaw), (-2, 13 + jaw)], "X1", only="K")
            for x in (-5, -1, 3.4, 8, 12):
                c.poly([(x - 1.6, 7), (x + 1.8, 7), (x + .2, 10.4)], "X3")
        # the underjaw is the face
        c.blob([(-12, 7 + jaw), (-6, 9 + jaw), (4, 10 + jaw), (14, 8.4 + jaw), (19, 6 + jaw), (18, 13 + jaw), (12, 18 + jaw * .8), (2, 19 + jaw * .8), (-8, 16.6 + jaw * .8)], "S3", edge="K")
        c.poly([(-13, 11 + jaw), (-4, 15 + jaw), (4, 16 + jaw), (12, 14 + jaw), (20, 8 + jaw), (18, 20 + jaw), (-10, 20 + jaw)], "S2", only="S")
        c.line(3.4, 15 + jaw, 4, 18 + jaw * .8, "S0", 0.5, only="S")
        for x, u in ((-6.4, 9.4), (13.6, 8.6)):
            c.poly([(x - 2.6, 10.4 + jaw), (x - 2.4, 5 + jaw), (x - .6, 10 + jaw - u), (x + 1.8, 5 + jaw), (x + 2.4, 10.4 + jaw)], "T4", edge="K")
            c.poly([(x + .2, 11 + jaw), (x - .2, 9 + jaw - u), (x + 2, 5 + jaw), (x + 2.6, 11 + jaw)], "T3", only="T")
        for x in (-1.4, 3.6, 8.4):
            c.poly([(x - 1.6, 9.6 + jaw), (x, 6.6 + jaw), (x + 1.8, 9.6 + jaw)], "X3", edge="K")
    # an iron pot, a saw for a crest, one cheek plate left
    if not back:
        c.poly([(-17.6, -6), (-10.6, -7), (-10.4, 2), (-13, 9), (-17, 5)], "M1", edge="K"); c.poly([(-16.6, -5), (-13.4, -6), (-13.6, 4), (-16.4, 3)], "M2", only="M")
    saw = [(-15, -14), (-19 - f * .3, -23), (-10, -21), (-10.4 - f * .3, -31), (-1, -25.4), (2 - f * .3, -34.6), (7, -24.4), (14 - f * .3, -29), (14, -16)]
    if back:
        saw = [(-x, y) for x, y in saw][::-1]
    c.poly(saw, "M2", edge="K")
    c.poly([(x, y + 4.4) if i % 2 == 0 or i in (0, len(saw) - 1) else (x + 1.4, y + 1.4) for i, (x, y) in enumerate(saw)], "M1", only="M")
    c.blob([(-18, -5), (-16.6, -14), (-8, -22), (4, -23), (14, -17.6), (19, -8), (19, -4.6), (6, -6), (-6, -6.4)], "M1", edge="K")
    c.poly([(-18, -5), (-16.4, -14), (-8, -22), (3, -23), (0, -15), (-5, -7)], "M2", only="M")
    c.poly([(-13, -13), (-8, -18.6), (-3, -20), (-6, -14), (-10, -9)], "M4", only="M"); c.poly([(-10.4, -13), (-7, -17), (-5.6, -17), (-9, -11)], "M6", only="M")
    c.poly([(9, -21), (20, -10), (20, -4), (11, -6), (12, -13)], "M5", only="M")
    c.poly([(-18.4, -8.6), (-6, -10), (6, -9.6), (19.4, -8), (19.6, -4), (6, -5.4), (-6, -5.8), (-18.4, -4)], "W1", edge="K"); c.poly([(-18, -8.4), (-6, -9.8), (0, -9.8), (0, -8.4), (-6, -8.4), (-18, -7)], "W3", only="W")
    for x in (-14, -7, 0, 14):
        h.stamp(x, -8 if abs(x) < 10 else -7, ["Mm", "mn"])
    if not back:
        c.poly([(3.6, -12), (8, -12), (7.4, -4), (6.2, 0), (4.6, 0), (3.8, -4)], "M2", edge="K"); c.line(4.8, -11, 5, -2, "M4", 0.5, only="M")
        c.line(12, -17, 15.4, -12.6, "K", 0.6, only="M"); c.line(15.4, -12.6, 13.6, -10.6, "K", 0.5, only="M")


HEADS = {"plain": (plain, 7.8, 1.4), "cap": (cap, 6.8, 2.2), "skull": (skull, 6.8, 2.6), "raider": (raider, 3.8, 2.6)}


def goblin_head(kind):
    fn, drop, fwd = HEADS[kind]

    def draw(c, p, back):
        fn(Head(c, p, back, drop, fwd))
    return draw
