"""Anime heads, drawn at twice the rig's detail. Everything here is in fine pixels, measured from the middle of the skull.

The hero looks right and toward the camera (front) or away (back). Hair is built from pointed locks, each with its own dark
edge, then one light band is cut across the crown. Faces are stamps, because an eye is decided pixel by pixel.
"""
import math
from rig import CX
from canvas import TONES

TONES.update({"E1": (0, 1), "E2": (0, 2), "E3": (0, 3)})          # the iris: dark, own colour, light
SH = 31
KEY = {"K": "K", "k": "K1", "1": "E1", "2": "E2", "3": "E3", "w": "X3", "s": "M3", "h": "H1", "H": "H0", "a": "S0", "b": "S1", "c": "S2", "d": "S4", "r": "X1"}

NEAR = {
    "open": ["..KKKKKK..",
             ".KKKKKKKKK",
             "KKK11111KK",
             "K.ww1111K.",
             "..ww11112s",
             "..wwK1112s",
             "..s1KK122s",
             "..s1KK122s",
             "..s112233s",
             "..s22w33s.",
             "...22333..",
             "...bKKKb.."],
    "sharp": ["K.........",
              "KKKKK.....",
              ".KKKKKKKK.",
              "..K111111K",
              "..ww11111K",
              "..wwK111s.",
              "..s1KK12s.",
              "..s1K122s.",
              "..s2233s..",
              "...2w33s..",
              "...bKKb...",
              ".........."],
    "soft": ["...KKKKK..",
             ".KKKKKKKK.",
             "KKK1111KK.",
             "K.ww111K..",
             "..ww1112s.",
             "..wwK112s.",
             "..s1KK12s.",
             "..s1K122s.",
             "..s12233s.",
             "...2w33...",
             "...bKKb...",
             ".........."],
    "shut": ["..........", "..........", "..........", "..........", "..........", "..........", "K.......KK", "KKK...KKK.", "..KKKKK...", "...K.K....", "..........", ".........."],
    "wince": ["..........", "..........", "..........", ".KKK......", "...KKK....", ".....KKKK.", "...KKK....", ".KKK......", "..........", "..........", "..........", ".........."],
}
FAR = {
    "open": [".KKKKK.",
             "KKKKKKK",
             "K1111KK",
             "ww1111.",
             "ww1112.",
             "wK1112.",
             "s1K122.",
             "s1K122.",
             "s12233.",
             ".2w33..",
             ".2233..",
             ".bKK..."],
    "sharp": [".......",
              "....KKK",
              ".KKKKKK",
              "K11111.",
              "ww1111.",
              "wK1112.",
              "s1K12s.",
              "s1K22s.",
              ".2233s.",
              ".2w3...",
              ".bKK...",
              "......."],
    "soft": [".KKKK..", "KKKKKK.", "K111KK.", "ww111..", "ww112..", "wK112..", "s1K12..", "s1K22..", "s2233..", ".2w3...", ".bKK...", "......."],
    "shut": [".......", ".......", ".......", ".......", ".......", ".......", "K....K.", "KK..KK.", ".KKKK..", "..K....", ".......", "......."],
    "wince": [".......", ".......", ".......", "...KKK.", ".KKK...", "KK.....", ".KKK...", "...KKK.", ".......", ".......", ".......", "......."],
}
MOUTH = {0: ["b....", ".aaa."], 1: ["KKKKK", ".www."], 2: [".KKKK.", "KrrrrK", "KrrrrK", ".KKKK."]}


class AHead:
    def __init__(self, c, p, back, kind="open", girl=False, dy=0):
        self.c, self.p, self.back, self.kind, self.girl = c, p, back, kind, girl
        self.x = round((CX + p["lean"] + p["hx"] + (0.6 if not back else -0.4)) * 2) / 2
        self.y = round((SH + p["bob"] - 10.0 + p["hy"] + dy) * 2) / 2
        self.s = p["sway"] * 2.0
        c.at(lambda a, b: (self.x + a / 2.0, self.y + b / 2.0))

    def stamp(self, x, y, rows, swap=None):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != ".":
                    self.c.pix2(x + i, y + j, KEY[(swap or {}).get(ch, ch)])

    def skull(self):
        c = self.c
        if self.back:
            c.blob([(-6, 11), (5, 11), (5, 21), (-6, 21)], "S1")
            c.blob([(-14, -4), (-11, -14), (0, -18), (12, -13), (15, -2), (13, 8), (6, 15), (-5, 15), (-12, 8)], "S2")
            return
        c.blob([(-4, 10), (3.4, 12), (3.4, 21), (-4.4, 21)], "S1")
        c.blob([(-14, -4), (-12, -13), (0, -18), (12, -13), (16, -3), (16, 4.6), (13.2, 10.4), (6.6, 15.8), (3.0, 16.0), (-4.4, 13.0), (-11, 8), (-13.4, 3)], "S3", edge="S0")
        c.poly([(-14, 3), (-10, 5), (-6, 10.6), (3.6, 16.8), (-6, 15), (-14, 8)], "S2", only="S")
        c.poly([(-14, -18), (17, -18), (17, -2.6), (-14, -1.4)], "S2", only="S")
        c.blob([(-13, 0), (-9.4, -0.4), (-8.6, 4.4), (-10.6, 7), (-13, 4.8)], "S3", edge="S0")
        c.pix2(-11, 2, "S1"); c.pix2(-11, 3, "S1"); c.pix2(-12, 3, "S1")

    def face(self):
        if self.back:
            return
        p, k = self.p, self.kind
        if p["mouth"] == 2 and p["blink"]:
            k = "wince"
        elif p["blink"]:
            k = "shut"
        elif p["mouth"] and k == "open":
            k = "sharp"
        self.stamp(-5, -4, NEAR[k])
        self.stamp(9, -4, FAR[k])
        if self.girl and k in ("open", "soft"):
            self.stamp(-7, -3, ["KK", ".KK"])
        fierce = p["mouth"] > 0
        self.stamp(-3, -8 if not fierce else -7, ["..hhhhh", "hh....."] if not fierce else ["hh.....", ".hhhhh.", "....hhh"])
        self.stamp(9, -8 if not fierce else -7, ["hhhh.", "....h"] if not fierce else ["...hhh", ".hhhh.", "hh...."])
        self.stamp(8, 8, ["b"])
        m = p["mouth"]
        self.stamp(4 if m != 2 else 3, 12 if m != 2 else 10, MOUTH[m])
        if self.girl:
            self.stamp(-7, 8, ["c.c.", ".c.c"])

    # -- hair
    def lock(self, pts, tone="H2", light=None, dark=None):
        """One pointed tuft with an edge of its own."""
        c = self.c
        c.blob(pts, tone, edge="H0")
        if light:
            c.poly(light, "H3", only="H")
        if dark:
            c.poly(dark, "H1", only="H")

    def spike(self, a, b, tip, tone="H2", bow=0.0):
        """A tuft from the root a..b to its tip, bowed sideways, with its own shaded side."""
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        dx, dy = tip[0] - mx, tip[1] - my
        n = math.hypot(dx, dy) or 1
        ox, oy = -dy / n * bow, dx / n * bow
        q = lambda s, t: (s[0] + (tip[0] - s[0]) * t + ox * 4 * t * (1 - t), s[1] + (tip[1] - s[1]) * t + oy * 4 * t * (1 - t))
        left = [q(a, t / 6) for t in range(7)]
        right = [q(b, t / 6) for t in range(6)]
        self.c.poly(left + right[::-1], tone, edge="H0")
        dark = "H1" if tone in ("H2", "H3") else "H0"
        mid = [q((a[0] * 0.35 + b[0] * 0.65, a[1] * 0.35 + b[1] * 0.65), t / 6) for t in range(7)]
        self.c.poly(mid + right[::-1], dark, only="H")

    def ring(self, pts):
        """The band of light over the crown."""
        self.c.poly(pts, "H4", only="H")


def spiky(h):
    """Swept back and to one side: a few big locks read better than many small ones."""
    c, s = h.c, h.s
    if h.back:
        for a, b, t, w in (((-14, 4), (-7, 9), (-19 - s * .2, 15), 1), ((8, 9), (14, 2), (19 - s * .2, 12), -1)):
            h.spike(a, b, t, "H1", w)
        c.blob([(-16, -2), (-14, -13), (-4, -20), (6, -20), (15, -12), (17, -1), (14, 8), (0, 12), (-13, 8)], "H2", edge="H0")
        for a, b, t, w in (((-16, 0), (-7, 6), (-12 - s * .3, 20), 2), ((-8, 5), (3, 7), (-2 - s * .3, 23), 1.6), ((2, 6), (13, 3), (9 - s * .3, 20), -1.6),
                           ((15, -12), (17, -1), (26 - s * .3, -4), -2), ((8, -18), (16, -10), (25 - s * .3, -17), -2.4), ((-1, -20), (9, -18), (15 - s * .3, -29), -2.6),
                           ((-10, -16), (0, -20), (-1 - s * .3, -30), -2), ((-16, -8), (-9, -16), (-19 - s * .3, -21), 1.6)):
            h.spike(a, b, t, "H2", w)
        h.ring([(-13, -7), (-7, -12), (-1, -9.6), (5, -13), (13, -8), (13, -5.4), (5, -9.6), (-1, -6.2), (-7, -8.6), (-13, -3.6)])
        return
    for a, b, t, w in (((-14, 2), (-7, 10), (-18 - s, 17), 1.6), ((-16, -6), (-11, 5), (-26 - s, 7), 2.4), ((-14, -14), (-13, -3), (-28 - s, -8), 3)):
        h.spike(a, b, t, "H1", w)


def spiky_front(h):
    c, s = h.c, h.s
    c.blob([(-15.8, 0), (-16.4, -8), (-11, -17), (-2, -20.8), (8, -19.4), (15, -12.4), (17.4, -4), (12, -8.6), (4, -9.4), (-4, -8.6), (-9, -4), (-11.4, 1.6)], "H2", edge="H0")
    for a, b, t, w in (((-16, -8), (-9, -17), (-26 - s, -20), 2.4), ((-11, -15), (0, -20), (-14 - s, -32), 3), ((-2, -20), (9, -18.6), (3 - s, -33), 2.4), ((7, -19), (15.6, -10), (19 - s, -25), 1.6)):
        h.spike(a, b, t, "H2", w)
    for a, b, t, w in (((-16, -5), (-10, -8), (-12.5, 12), 1.6), ((-11, -9), (-1, -12), (-9.4, 3), 2.2), ((-3, -12), (7, -12.4), (0.6, 1.6), 2.4), ((5, -12.4), (13, -11), (9.6, -0.6), 1.4), ((12, -11), (17.4, -5), (17.6, 5), 0.8)):
        h.spike(a, b, t, "H2", w)
    h.ring([(-13, -9.4), (-9, -14), (-6, -11.6), (-1, -16), (3, -13), (7, -15.6), (13.4, -10.4), (13, -8), (7, -12.4), (3, -10), (-1, -12.6), (-6, -8.4), (-9, -10.8), (-12.6, -6)])


def long_(h):
    c, s = h.c, h.s
    if h.back:
        c.blob([(-16, -2), (-14, -13), (-4, -20), (6, -20), (15, -12), (17, 0), (18 + s, 18), (15 + s * 1.4, 34), (8 + s * 1.4, 30), (3 + s * 1.5, 38), (-3 + s * 1.5, 32), (-9 + s * 1.4, 37), (-15 + s * 1.2, 30), (-17, 14)], "H2", edge="H0")
        for x, w in ((-10, 1.4), (-3, 1.6), (5, 1.4), (11.5, 1.6)):
            c.poly([(x - w * .4, 0), (x + w * .6, 0), (x + w + s * .7, 18), (x + s * 1.3, 33), (x - w * .6 + s * .7, 18)], "H1", only="H")
        for x in (-13, -6.4, 1.4, 8.6):
            c.poly([(x, -2), (x + 1.4, -2), (x + 1.6 + s * .5, 14), (x + .4 + s, 26)], "H3", only="H")
        h.ring([(-13, -8), (-7, -12), (0, -10), (6, -13), (13, -9), (13, -5.6), (6, -9.4), (0, -6.4), (-7, -8.6), (-13, -4.4)])
        return
    c.blob([(-15, -8), (-4, -18), (6, -16), (12, 0), (10 + s * .5, 16), (4 + s, 26), (-3 + s * 1.3, 24), (-9 + s * 1.5, 34), (-16 + s * 1.5, 30), (-20 + s, 14), (-18, 0)], "H1", edge="K")
    for x in (-16, -11):
        c.poly([(x, 0), (x + 1.6, 0), (x + 2 + s * .7, 16), (x + .4 + s * 1.4, 28)], "H2", only="H")


def long_front(h):
    c, s = h.c, h.s
    if h.back:
        return
    c.blob([(-16, 2), (-16.4, -8), (-11, -17), (-2, -20.6), (8, -19.2), (15, -12.4), (17, -3), (12, -8), (4, -9), (-4, -8), (-9, -3), (-11, 3)], "H2", edge="H0")
    h.spike((-16.4, -4), (-10, -6), (-13 + s * .8, 24), "H2", 1.6)
    h.spike((13.4, -10), (17.4, -4), (15.4 + s * .5, 15), "H2", -1.0)
    for a, b, t, w in (((-11, -9), (-3, -12), (-8, 1.5), 1.6), ((-4, -12), (3, -13), (0.4, -1.4), 1.2), ((2, -13), (9, -12), (6.6, -0.4), 0.8), ((8, -12), (14.4, -8.6), (13.6, 0), -0.6)):
        h.spike(a, b, t, "H2", w)
    h.ring([(-13, -9), (-9, -13), (-5, -11.6), (0, -15), (5, -12.6), (9, -14), (13.4, -10), (13, -7.6), (9, -11), (5, -9.8), (0, -12), (-5, -8.4), (-9, -10), (-13, -6)])


STYLES = {"spiky": (spiky, spiky_front, "sharp", False), "long": (long_, long_front, "open", True)}


def head(kind):
    def draw(c, p, back):
        behind, front, eyes, girl = STYLES.get(kind) or STYLES["long" if kind in ("pony", "bun", "braid", "bob") else "spiky"]
        h = AHead(c, p, back, eyes, girl)
        behind(h)
        if not back:
            h.skull()
            h.face()
            front(h)
    return draw
