"""Anime heads, drawn at twice the rig's detail. Everything here is in fine pixels, measured from the middle of the skull.

The hero looks right and toward the camera (front) or away (back). Hair is built from pointed locks, each with its own dark
edge, then one light band is cut across the crown. Faces are stamps, because an eye is decided pixel by pixel.
A person is a hair style plus a face: eyes, brows, jaw, mouth and age. FACES says who has which. Every style has a second
person, named with _b, who wears it differently.
"""
import math
from rig import CX
from canvas import TONES

TONES.update({"E1": (0, 1), "E2": (0, 2), "E3": (0, 3), "H4": (6, 10)})          # the iris: dark, own colour, light
SH = 31
KEY = {"K": "K", "k": "K1", "1": "E1", "2": "E2", "3": "E3", "w": "X3", "s": "M3", "h": "H1", "H": "H0", "q": "H2", "a": "S0", "b": "S1", "c": "S2", "d": "S4", "r": "X1", "R": "X0", "C": "C2", "L": "C3"}

NEAR = {
    "open": ["..KKKKKK..", ".KKKKKKKKK", "KKK11111KK", "K.ww1111K.", "..ww11112s", "..wwK1112s", "..s1KK122s", "..s1KK122s", "..s112233s", "..s22w33s.", "...22333..", "...bKKKb.."],
    "sharp": ["K.........", "KKKKK.....", ".KKKKKKKK.", "..K111111K", "..ww11111K", "..wwK111s.", "..s1KK12s.", "..s1K122s.", "..s2233s..", "...2w33s..", "...bKKb...", ".........."],
    "soft": ["...KKKKK..", ".KKKKKKKK.", "KKK1111KK.", "K.ww111K..", "..ww1112s.", "..wwK112s.", "..s1KK12s.", "..s1K122s.", "..s12233s.", "...2w33...", "...bKKb...", ".........."],
    "round": ["...KKKK...", ".KKKKKKKK.", "KK.1111.KK", "..w11111..", ".ww111112.", ".wwK11122s", ".ws1KK122s", ".ws1KK123s", "..s112233s", "..s22w333.", "...22333..", "....KKK..."],
    "cat": ["K.........", "KKK.KKKK..", ".KKKKKKKKK", "..KK1111KK", "..ww11111.", "..wwK1112s", "..s1KK12s.", "..s1K122s.", "..s11233s.", "...2w33...", "....KKKb..", ".........."],
    "narrow": ["..........", "..........", "..........", "KKKKKKKK..", ".KKKKKKKKK", "..ww111K..", "..wwK12s..", "..s1K23s..", "...2233...", "...bbbb...", "..........", ".........."],
    "old": ["..........", "..........", "...bbbbb..", "..b.....b.", ".KKKKKKKK.", "b.KK111KK.", ".b.wK12s..", "b...2w3...", ".b..KKK...", "...b...b..", "....bbb...", ".........."],
    "half": ["..........", "..........", "..........", "..bbbbbb..", "KKKKKKKKK.", ".KKKKKKKKK", "..w1K112..", "..s1K122..", "..s2233s..", "...bKKb...", "..b...bb..", "...bbb...."],
    "wide": ["..KKKKKK..", ".KKwwwwKK.", "KKwwwwwwKK", "K.wwwwwww.", "..wwK1www.", "..ww1K2ww.", "..ww1K2ws.", "..www23ws.", "..swwwwws.", "...sssss..", "...bKKb...", ".........."],
    "shut": ["..........", "..........", "..........", "..........", "..........", "..........", "K.......KK", "KKK...KKK.", "..KKKKK...", "...K.K....", "..........", ".........."],
    "wince": ["..........", "..........", "..........", ".KKK......", "...KKK....", ".....KKKK.", "...KKK....", ".KKK......", "..........", "..........", "..........", ".........."],
    "smile": ["..........", "..........", "..........", "..........", "...KKKK...", ".KKKKKKKK.", "KKK....KKK", "K........K", "..........", "..........", "..........", ".........."],
}
FAR = {
    "open": [".KKKKK.", "KKKKKKK", "K1111KK", "ww1111.", "ww1112.", "wK1112.", "s1K122.", "s1K122.", "s12233.", ".2w33..", ".2233..", ".bKK..."],
    "sharp": [".......", "....KKK", ".KKKKKK", "K11111.", "ww1111.", "wK1112.", "s1K12s.", "s1K22s.", ".2233s.", ".2w3...", ".bKK...", "......."],
    "soft": [".KKKK..", "KKKKKK.", "K111KK.", "ww111..", "ww112..", "wK112..", "s1K12..", "s1K22..", "s2233..", ".2w3...", ".bKK...", "......."],
    "round": ["..KKK..", "KKKKKK.", "K.111KK", "w1111..", "w11112.", "wK1112.", "s1K122.", "s1K123.", "s11233.", ".2w33..", "..233..", ".bKK..."],
    "cat": ["......K", "..KKKKK", "KKKKKK.", "K1111K.", "ww1112.", "wK1112.", "s1K12s.", "s1122s.", "s1233..", ".2w3...", ".bKK...", "......."],
    "narrow": [".......", ".......", ".......", "..KKKKK", "KKKKKK.", "ww11K..", "wK12s..", "s1K3s..", ".233...", "..bb...", ".......", "......."],
    "old": [".......", ".......", "..bbb..", ".b...b.", "KKKKKK.", "K111KKb", "wK12..b", ".2w3.b.", ".KKK...", "b...b..", ".bbb...", "......."],
    "half": [".......", ".......", ".......", ".bbbb..", "KKKKKKK", "KKKKKK.", "w1K12..", "s1K22..", "s233s..", ".bKK...", "b..bb..", ".bb...."],
    "wide": [".KKKKK.", "KwwwwKK", "KwwwwwK", "wwwwww.", "wK1www.", "w1K2ww.", "w1K2ws.", "ww23ws.", "swwwws.", ".sss...", ".bKK...", "......."],
    "shut": [".......", ".......", ".......", ".......", ".......", ".......", "K....K.", "KK..KK.", ".KKKK..", "..K....", ".......", "......."],
    "wince": [".......", ".......", ".......", "...KKK.", ".KKK...", "KK.....", ".KKK...", "...KKK.", ".......", ".......", ".......", "......."],
    "smile": [".......", ".......", ".......", ".......", "..KKK..", "KKKKKK.", "K....KK", ".......", ".......", ".......", ".......", "......."],
}
# mouths: rows, and where their left top corner goes
MOUTHS = {
    "smile": (4, 12, ["b....", ".aaa."]), "flat": (4, 12, ["aaaa"]), "smirk": (3, 11, [".....a", "aaaaa."]), "pout": (5, 12, [".aa.", "b..b"]), "small": (5, 12, ["aa"]),
    "grin": (3, 11, ["KKKKKKK", "Kwwwwk.", ".kkkk.."]), "frown": (4, 12, [".aaa.", "a...a"]), "wobble": (3, 12, ["a.aa.a", ".a..a."]), "happy": (3, 11, ["KKKKKK", "KrrrrK", ".Kccb.", "..bb.."]),
    "gasp": (4, 11, [".KK.", "KRRK", "KrrK", ".KK."]), "teeth": (3, 11, ["KKKKKK", "KwkwwK", ".KKKK."]), "shout": (3, 10, [".KKKKK", "KRRRRK", "KrrrrK", "Krccr K".replace(" ", ""), ".KKKK."]),
}
# brows: near rows, far rows, and how far up from the eye
BROWS = {
    "thin": (["..hhhhh", "hh....."], ["hhhh.", "....h"]), "thick": (["..hhhhhh", "hhhhhhh.", "hh......"], ["hhhhh", "hhhhh", "....h"]), "flat": (["hhhhhhhh", "hhhhhhh."], ["hhhhh", ".hhhh"]),
    "round": (["..hhhh..", "hh....hh"], [".hhh.", "h...h"]), "bushy": ([".qqqqqq..", "qqqqqqqqq", "qh...hhqq", "q........"], ["qqqqqq", "qqqqqq", "hh..qq", ".....q"]),
    "down": (["hh.....", ".hhhhh.", "....hhh"], ["...hhh", ".hhhh.", "hh...."]), "up": ([".....hh", "..hhhh.", "hhh...."], ["hh...", ".hhh.", "...hh"]),
}
DOWN2 = (["hhh.....", "hhhhhh..", "..hhhhhh", ".....hhh"], ["...hhh", "hhhhhh", "hhhhh.", "hh...."])
JAWS = {
    "young": [(-14, -4), (-12, -13), (0, -18), (12, -13), (16, -3), (16, 4.6), (13.2, 10.4), (6.6, 15.8), (3.0, 16.0), (-4.4, 13.0), (-11, 8), (-13.4, 3)],
    "soft": [(-14, -4), (-12, -13), (0, -18), (12, -13), (16, -3), (16.4, 4.8), (13.6, 10.8), (7.4, 15.2), (2.4, 15.4), (-4.8, 13.0), (-11.2, 8.6), (-13.6, 3)],
    "lean": [(-14, -4), (-12, -13), (0, -18), (12, -13), (15.8, -3), (15.4, 5), (12.8, 11.6), (7.4, 17.6), (3.6, 17.8), (-4.0, 14.2), (-10.6, 8.6), (-13.4, 3)],
    "square": [(-14, -4), (-12, -13), (0, -18), (12, -13), (16, -3), (16, 5), (15.4, 11.4), (10.4, 17.0), (2.4, 17.4), (-5.4, 14.6), (-11.6, 9.4), (-13.6, 3)],
}
# style: eyes, brows, jaw, mouth, extras. l lashes, b blush, m mole, w lines of age, s stubble, f fang
FACES = {
    "crop": ("sharp", "thick", "lean", "flat", ""), "crop_b": ("round", "thin", "soft", "smile", "b"),
    "spiky": ("sharp", "thin", "young", "smirk", ""), "spiky_b": ("cat", "thin", "soft", "grin", "lf"),
    "long": ("open", "thin", "young", "smile", "lb"), "long_b": ("narrow", "thin", "lean", "flat", ""),
    "pony": ("cat", "thin", "young", "smirk", "l"), "pony_b": ("sharp", "thick", "lean", "smile", ""),
    "bun": ("soft", "round", "soft", "smile", "lm"), "bun_b": ("half", "thin", "lean", "flat", "lw"),
    "bald": ("narrow", "bushy", "square", "flat", "s"), "bald_b": ("round", "flat", "square", "smile", ""),
    "bob": ("round", "round", "soft", "small", "lb"), "bob_b": ("half", "flat", "young", "flat", "l"),
    "braid": ("soft", "round", "soft", "happy", "lb"), "braid_b": ("sharp", "thin", "lean", "pout", "l"),
    "hood": ("sharp", "thin", "young", "flat", ""), "hood_b": ("round", "round", "soft", "small", "l"),
    "curly": ("round", "thick", "soft", "grin", "b"), "curly_b": ("cat", "round", "young", "smile", "lm"),
    "topknot": ("narrow", "flat", "lean", "flat", "w"), "topknot_b": ("cat", "thin", "young", "pout", "l"),
    "undercut": ("sharp", "flat", "lean", "smirk", ""), "undercut_b": ("half", "thin", "young", "flat", "lm"),
    "beard": ("old", "bushy", "square", "flat", "w"), "beard_b": ("narrow", "thick", "square", "grin", ""),
    "bandana": ("sharp", "thick", "young", "grin", "f"), "bandana_b": ("open", "round", "soft", "happy", "l"),
    "helm": ("narrow", "flat", "lean", "flat", ""), "helm_b": ("cat", "thin", "young", "smirk", "l"),
}


class AHead:
    def __init__(self, c, p, back, kind="crop", dy=0):
        self.c, self.p, self.back, self.kind = c, p, back, kind
        self.alt = kind.endswith("_b")
        self.eyes, self.brow, self.jaw, self.mouth, self.extra = FACES.get(kind, FACES["crop"])
        self.x = round((CX + p["lean"] + p["hx"] + (0.6 if not back else -0.4)) * 2) / 2
        self.y = round((SH + p["bob"] - 10.0 + p["hy"] + dy) * 2) / 2
        self.s = round(p["sway"] * 5) / 5 * 2.0            # a few steps are enough, and equal frames are stored once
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
            c.blob([(12.4, -1), (15.4, -2), (15.6, 3), (13, 6)], "S3", edge="S0")          # the ear that shows from behind
            return
        jaw = JAWS[self.jaw]
        wide = 0.8 if self.jaw == "square" else 0.0
        c.blob([(-4 - wide, 10), (3.4 + wide, 12), (3.4 + wide, 21), (-4.4 - wide, 21)], "S1")
        c.blob(jaw, "S3", edge="S0")
        c.poly([(-14, 3), (-10, 5), (-6, 10.6), (3.6, 17), (-6, 15), (-14, 8)], "S2", only="S")
        c.poly([(-14, -18), (17, -18), (17, -2.6), (-14, -1.4)], "S2", only="S")
        c.blob([(-13, 0), (-9.4, -0.4), (-8.6, 4.4), (-10.6, 7), (-13, 4.8)], "S3", edge="S0")
        c.pix2(-11, 2, "S1"); c.pix2(-11, 3, "S1"); c.pix2(-12, 3, "S1")
        if self.jaw == "square":
            c.poly([(-9, 9), (-5, 12), (1, 15), (-4, 15.4)], "S1", only="S")

    def face(self):
        if self.back:
            return
        p, m, look = self.p, self.p["mouth"], self.p["look"]
        eyes, brow, mouth, drop = self.eyes, BROWS[self.brow], self.mouth, 0
        heavy = self.brow in ("thick", "bushy", "flat")
        fierce, sad = (DOWN2 if heavy else BROWS["down"]), BROWS["up"]
        if m == 2 and p["blink"]:
            eyes, brow, mouth = "wince", fierce, "teeth" if self.kind.startswith(("bald", "beard", "topknot")) else "shout"
        elif look == "shocked":
            eyes, brow, mouth, drop = "wide", sad, "gasp" if not m else "shout", -2
        elif look == "calm" or (p["blink"] and not m):
            eyes = "shut"
            mouth = "smile" if look == "calm" else mouth
        elif p["blink"]:
            eyes, mouth = "shut", "teeth" if m else mouth
        elif m or look == "angry":
            eyes = {"open": "sharp", "soft": "sharp", "round": "sharp", "half": "sharp"}.get(eyes, eyes)
            brow, mouth, drop = fierce, ("shout", "teeth")[m == 1] if m else "frown", 1
        elif look == "glad":
            eyes, mouth, drop = "smile" if self.kind in ("curly", "bob", "braid", "bandana_b", "crop_b", "bald_b", "beard") else eyes, "happy" if self.mouth != "flat" else "smile", -1
        elif look == "worried":
            brow, mouth = sad, "wobble"
        elif look == "tired":
            eyes, brow, mouth = "half", sad, "flat"
        self.stamp(-5, -4, NEAR[eyes])
        self.stamp(9, -4, FAR[eyes])
        if "l" in self.extra and eyes in ("open", "soft", "round", "cat", "sharp"):
            self.stamp(-7, -3 if eyes not in ("sharp", "cat") else -5, ["KK", ".KK"])
        high = {"narrow": 1, "old": 0, "half": 0, "sharp": 0, "round": -1, "cat": -1}.get(self.eyes, 0) + drop
        near, far = brow
        self.brows = [(-4 if len(near[0]) > 7 else -3, -6 - len(near) + high, near), (9, -6 - len(far) + high, far)]
        self.felt = brow in (fierce, sad)
        self.draw_brows()
        self.stamp(8, 7, ["c", ".b"] if "s" not in self.extra else ["c.", "cb", "bb"])
        if "w" in self.extra:
            self.stamp(-1, 8, ["b", ".b", ".b"]); self.stamp(12, 9, ["b", "b"])
        x, y, rows = MOUTHS[mouth]
        self.stamp(x, y + (1 if self.jaw in ("lean", "square") else 0), rows)
        if "f" in self.extra and mouth in ("grin", "happy", "shout"):
            self.c.pix2(x + 1, y + 1 + (mouth == "shout"), "X3")
        if "b" in self.extra or look == "glad":
            self.stamp(-6, 9, ["c.c.c", ".c.c."]); self.stamp(12, 9, ["c.c"])
        if "m" in self.extra:
            self.c.pix2(-3, 9, "K1")
        if look == "shocked":                       # a bead of sweat and the colour gone from the brow
            self.stamp(-8, -2, ["w", "ws", "ws"])

    def draw_brows(self, over=False):
        """A strong feeling shows through the fringe, as it does in any comic."""
        for x, y, rows in self.brows if self.felt or not over else ():
            self.stamp(x, y, rows, {"h": "H", "q": "H"} if over else None)

    # -- hair
    def spike(self, a, b, tip, tone="H2", bow=0.0, edge=None):
        """A tuft from the root a..b to its tip, bowed sideways, with its own shaded side."""
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        dx, dy = tip[0] - mx, tip[1] - my
        n = math.hypot(dx, dy) or 1
        ox, oy = -dy / n * bow, dx / n * bow
        q = lambda s, t: (s[0] + (tip[0] - s[0]) * t + ox * 4 * t * (1 - t), s[1] + (tip[1] - s[1]) * t + oy * 4 * t * (1 - t))
        left = [q(a, t / 6) for t in range(7)]
        right = [q(b, t / 6) for t in range(6)]
        r = tone[0] if tone[0] in "CMTWG" else "H"
        self.c.poly(left + right[::-1], tone, edge=edge or r + "0")
        dark = r + "1" if tone[1] in "23" else r + "0"
        mid = [q((a[0] * 0.35 + b[0] * 0.65, a[1] * 0.35 + b[1] * 0.65), t / 6) for t in range(7)]
        self.c.poly(mid + right[::-1], dark, only=r)

    def spikes(self, tone, *rows):
        for a, b, t, w in rows:
            self.spike(a, b, t, tone, w)

    def cap(self, top=0.0, side=1.6, tone="H2"):
        """The hair on the skull seen from the front, down to the hairline."""
        self.c.blob([(-15.8, side - 1.6), (-16.4, -8), (-11, -17 - top * .8), (-2, -20.8 - top), (8, -19.4 - top), (15, -12.4 - top * .5), (17.4, -4), (12, -8.6), (4, -9.4), (-4, -8.6), (-9, -4), (-11.4, side)], tone, edge="H0")

    def nape(self, low=8.0, tone="H2", wide=0.0):
        """The same from behind."""
        w = wide
        self.c.blob([(-16 - w, -2), (-14 - w, -13), (-4, -20), (6, -20), (15 + w, -12), (17 + w, -1), (14 + w, low), (0, low + 4), (-13 - w, low)], tone, edge="H0")

    def ring(self, pts):
        """The band of light over the crown."""
        self.c.poly(pts, "H4", only="H")

    def halo(self, y=0.0, dip=0.0):
        """The usual band: a zigzag, thick over the brow and thin at the sides."""
        o = [(-13, -8.6), (-9, -13), (-6, -11.2), (-1, -15.2), (3, -12.6), (7, -14.8), (13.4, -9.8)]
        u = [(13, -7.4), (7, -11.6), (3, -9.4), (-1, -12), (-6, -8), (-9, -10), (-12.6, -5.4)]
        self.ring([(a, b + y + dip * abs(a) / 13) for a, b in o + u])

    def halo_back(self, y=0.0):
        self.ring([(a, b + y) for a, b in ((-13, -7), (-7, -12), (-1, -9.6), (5, -13), (13, -8), (13, -5.4), (5, -9.6), (-1, -6.2), (-7, -8.6), (-13, -3.6))])

    def strands(self, tone, *lines):
        """Thin tapered lines that follow the hair."""
        for x0, y0, x1, y1, w in lines:
            self.c.poly([(x0 - w * .5, y0), (x0 + w * .5, y0), ((x0 + x1) / 2 + w * .5, (y0 + y1) / 2), (x1, y1), ((x0 + x1) / 2 - w * .5, (y0 + y1) / 2)], tone, only="H")

    def tie(self, x, y, tone="T4"):
        self.c.blob([(x - 3, y - 2), (x, y - 3), (x + 3, y - 1.6), (x + 2.6, y + 2), (x, y + 3), (x - 3, y + 2)], tone, edge="K")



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
    if h.alt:                                   # a girl's version: side locks down to the collar and a clip
        h.spikes("H2", ((-16.4, -4), (-10, -5), (-13.4 + s, 22), 2.0), ((14, -8), (17.4, -4), (15.6 + s * .5, 16), -1.2))
    h.ring([(-13, -9.4), (-9, -14), (-6, -11.6), (-1, -16), (3, -13), (7, -15.6), (13.4, -10.4), (13, -8), (7, -12.4), (3, -10), (-1, -12.6), (-6, -8.4), (-9, -10.8), (-12.6, -6)])
    if h.alt:
        c.poly([(-13, -4), (-8, -6), (-7.4, -4.4), (-12.6, -2.4)], "T4", edge="K")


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
    if h.alt:                                   # a man's: parted in the middle, no fringe
        c.poly([(-6, -10), (11, -10), (12, -1), (6, -5), (2, -8), (-2, -5), (-7, 1)], "S2")
        h.spikes("H2", ((-10, -14), (2, -19), (-10, 9), 3.4), ((2, -19), (12, -13), (15.4, 8), -3.0))
    h.ring([(-13, -9), (-9, -13), (-5, -11.6), (0, -15), (5, -12.6), (9, -14), (13.4, -10), (13, -7.6), (9, -11), (5, -9.8), (0, -12), (-5, -8.4), (-9, -10), (-13, -6)])


def crop(h):
    c, s = h.c, h.s
    if not h.back:
        h.spike((-15, -2), (-9, 8), (-16.6 - s * .3, 11), "H1", 1.0)
        return
    h.nape(6)
    h.spikes("H1", *(((x - 3.2, 4), (x + 3.2, 5), (x - .6 - s * .3, 14.5), .8) for x in (-9, -3.6, 2, 7.6)))
    h.spikes("H2", ((-15, -10), (-7, -17), (-15 - s * .3, -20.6), 1), ((-6, -18), (3, -20), (2 - s * .3, -26), -1.4), ((4, -19), (12, -15), (14 - s * .3, -22.6), -1.4))
    h.halo_back()


def crop_front(h):
    """Short and combed forward, with a cowlick. The other one parts it neatly to the side."""
    c, s = h.c, h.s
    h.cap(-0.6, 0.6)
    if h.alt:
        h.spikes("H2", ((-16, -6), (-11, -8), (-14 + s * .4, 9), 1.0), ((14, -10), (17.6, -4), (16.4, 5), -.6), ((-11, -12), (-3, -16), (-9.6, -1), 2.4))
        c.blob([(-6, -16), (4, -19.6), (13, -14), (17.4, -6), (17, -1.4), (12, -4.6), (5, -6.8), (-2, -6), (-6.6, -9)], "H2", edge="H0")
        h.strands("H1", (0, -15, 11, -5, 1.6), (4, -17, 15.6, -4, 1.4))
        h.spike((-5, -19), (0, -20), (2 - s * .5, -26), "H2", -2)
        h.halo(-.4)
        return
    h.spikes("H2", ((-13, -15), (-6, -19), (-14 - s * .4, -21.6), 1.2), ((-7, -18), (1, -20), (-3 - s * .5, -27), 1.6), ((0, -20), (8, -19), (8 - s * .5, -26.4), -1.6), ((7, -18), (14, -13), (17 - s * .4, -20), -1.2))
    h.spikes("H2", ((-15.6, -5), (-11, -7), (-13.4, 5.4), .8), ((-12, -9), (-5, -12), (-8, -2), 1.2), ((-6, -12), (1, -13), (-1, -3.4), 1.2), ((0, -13), (7, -13), (5.4, -3.6), .8), ((6, -13), (13, -11), (11.6, -3), .4), ((12, -11), (17.4, -5), (16.8, 2), .4))
    h.halo(-.8)


def pony(h):
    c, s = h.c, h.s
    if h.back:
        h.nape(5)
        h.strands("H1", (-10, 5, -4, -10, 1.6), (0, 7, 0, -10, 1.6), (10, 5, 4, -10, 1.6), (-14, -4, -6, -12, 1.4), (15, -4, 6, -12, 1.4))
        h.halo_back(-1)
        x = 0 if not h.alt else -1
        tail = [(-4, -13), (3, -13), (8 + s * .6, -4), (8 + s * 1.2, 12), (4 + s * 1.8, 28), (0 + s * 2.2, 35), (-3 + s * 1.8, 27), (-7 + s * 1.2, 14), (-7.6 + s * .5, -4)]
        if h.alt:
            tail = [(-3, 4), (3, 4), (5 + s * .6, 12), (3 + s * 1.4, 28), (s * 2, 33), (-3 + s * 1.4, 27), (-5 + s * .6, 12)]
        c.blob([(a + x, b) for a, b in tail], "H2", edge="H0")
        h.strands("H1", (3 + x, -8 if not h.alt else 7, 3 + s * 1.7, 28, 2.6), (-3 + x, -4 if not h.alt else 9, -1 + s * 1.7, 24, 1.4))
        h.strands("H3", (-5 + x, -6 if not h.alt else 9, -4 + s * 1.4, 16, 1.6))
        h.tie(x, -13 if not h.alt else 5)
        return
    if h.alt:                                   # low, tied at the nape, worn over the shoulder
        c.blob([(-15, 6), (-9, 8), (-9 + s * .5, 16), (-11 + s, 30), (-15 + s * 1.4, 35), (-18 + s, 26), (-19 + s * .5, 14)], "H1", edge="K")
        h.strands("H2", (-16, 10, -15 + s, 30, 1.8))
        h.tie(-13, 9)
        return
    c.blob([(-10, -17), (-17, -23), (-26 - s * .3, -20), (-31 - s * .6, -6), (-30 - s, 10), (-25 - s * 1.5, 25), (-24 - s * .8, 11), (-20 - s * .3, 0), (-14, -8)], "H2", edge="K")
    c.poly([(-13, -10), (-18, -14), (-24, -10), (-26 - s * .6, 4), (-26 - s * 1.2, 24), (-22 - s * .4, 8), (-17, -2)], "H1", only="H")
    h.strands("H3", (-23, -18, -28 - s * .8, 6, 1.8))
    h.spike((-28 - s * .6, -2), (-25 - s * .6, 6), (-33 - s * 1.4, 15), "H2", 1)


def pony_front(h):
    c, s = h.c, h.s
    h.cap(.4, 1)
    if h.alt:
        h.spikes("H2", ((-15.8, -4), (-11, -6), (-12.6 + s * .4, 9), 1), ((-10, -14), (0, -19), (-9, -1), 3), ((-1, -18), (8, -17), (12, -3), -2.6), ((9, -16), (16.6, -8), (17.6, 6), -1.2))
        h.halo(-.4)
        return
    h.spikes("H2", ((-16, -3), (-12, -5), (-13.4 + s * .7, 18), 1.2), ((14.4, -9), (17.6, -4), (16 + s * .5, 12), -1.2))
    c.blob([(-9, -14), (2, -19.4), (12, -14.6), (17.6, -5), (18.4, 1.6), (13, -3.6), (6, -6.4), (0, -6), (-5, -2.6), (-10, 1.4), (-11, -6)], "H2", edge="H0")
    h.strands("H1", (-3, -14, -8, -1, 1.8), (1, -16, 13, -4.6, 1.8), (5, -17, 17, -1, 1.4), (-1, -13, 4, -6.4, 1.2))
    h.halo(-.6)
    c.blob([(-12, -18), (-17, -26), (-22, -25), (-20, -18)], "T4", edge="K")
    c.blob([(-12, -14), (-9, -20), (-12, -26), (-5, -26), (-5, -18)], "T3", edge="K")
    c.blob([(-13.6, -18.6), (-10, -20), (-8, -16), (-11, -13.6)], "T4", edge="K")


def bun(h):
    c, s = h.c, h.s
    if h.back:
        h.nape(9)
        h.strands("H1", (-13, 6, -5, -4, 1.8), (-6, 11, -2, 0, 1.6), (7, 11, 3, 0, 1.6), (14, 5, 6, -4, 1.8), (-8, -17, -3, -8, 1.4), (8, -17, 4, -8, 1.4))
        h.halo_back(-2.6)
        y = -4 if not h.alt else -16
        r = 8.4
        c.blob([(-r, y), (-r * .7, y - r * .8), (0, y - r), (r * .7, y - r * .8), (r, y), (r * .7, y + r * .8), (0, y + r), (-r * .7, y + r * .8)], "H2", edge="K")
        c.blob([(-1, y - 6.6), (6.4, y - 2), (5, y + 5), (-1, y + 6.4), (3, y + 1)], "H1", only="H")
        h.strands("H3", (-6, y + 3, -1, y - 6, 2.0))
        c.line(-11.6, y - 5, 11.6, y + 4, "T4", .8)
        c.blob([(10.4, y + 2.4), (14, y + 3), (13, y + 6.2), (10, y + 5)], "G3", edge="K")
        h.spikes("H2", ((-15, 4), (-11, 7), (-13.6 + s * .8, 18), .8), ((11, 7), (15, 4), (13.6 + s * .8, 18), -.8))
        return
    x, y, r = (-17, -7, 8.2) if not h.alt else (-7, -25, 7.6)
    c.blob([(x - r, y), (x - r * .7, y - r * .8), (x, y - r), (x + r * .7, y - r * .8), (x + r, y), (x + r * .7, y + r * .8), (x, y + r), (x - r * .7, y + r * .8)], "H2", edge="K")
    c.blob([(x, y + 1), (x + 4, y - 3), (x + r, y), (x + r * .7, y + r * .9), (x - 3, y + r), (x - 2, y + 4)], "H1", only="H")
    h.strands("H4", (x - 5.4, y + 2, x - 1, y - 6, 2.2))
    if not h.alt:
        c.line(x - 8, y - 8, x + 6, y + 7, "T4", .9)
        c.blob([(x - 10.6, y - 11), (x - 7, y - 11.4), (x - 6.6, y - 7.6), (x - 10, y - 7.2)], "G3", edge="K")


def bun_front(h):
    """Curtain bangs parted in the middle, the rest pinned up."""
    c, s = h.c, h.s
    h.cap(-.8, .6)
    if h.alt:
        h.strands("H1", (-12, -4, -7, -18, 1.8), (-4, -9, -4, -19, 1.8), (5, -9.6, 1, -19, 1.6), (13, -9, 5, -18, 1.6))
        h.spikes("H2", ((-15.8, -3), (-13, -5), (-14.4 + s, 13), .6), ((12.6, -11), (17, -5), (16.6 + s * .4, 9), -1.4))
        h.halo(-1)
        h.tie(-5.4, -18)
        return
    c.poly([(-8, -11), (10, -11), (12, -4), (4, -9), (1, -11), (-3, -8), (-8, -2)], "S2")
    h.spikes("H2", ((-13, -14), (1.4, -19.4), (-12 + s * .6, 11), 5.0), ((0.4, -19.4), (14.6, -13), (16.6 + s * .4, 9), -4.0))
    h.strands("H1", (-3, -16, -11, 2, 1.8), (4, -16, 15, 1, 1.6), (-9, -14, -13, 0, 1.2))
    h.spike((-16, -1), (-12.4, -2), (-14.6 + s, 17), "H2", 1.0)
    h.halo(-1)


def bald(h):
    c = h.c
    if h.back:
        c.poly([(-11, -8), (-6, -15), (2, -16), (-3, -11), (-8, -4)], "S4", only="S")
        c.poly([(6, -16), (16, -6), (14, 9), (4, 16), (-8, 14), (6, 8), (10, -2)], "S1", only="S")
        if not h.alt:
            c.blob([(-13.4, 2), (-7, 6), (0, 7), (8, 6), (13.4, 1), (12, 9), (5, 14.4), (-5, 14.4), (-12, 9)], "H1", edge="H0")
            h.strands("H2", (-9, 7, -7, 13, 1.6), (-3, 8, -3, 14, 1.6), (3, 8, 3, 14, 1.6))


def bald_front(h):
    c, s = h.c, h.s
    c.poly([(-9, -8), (-5, -14), (2, -16), (4, -13), (-2, -11), (-6, -5)], "S4", only="S")
    c.poly([(9, -14), (16, -8), (16, -2), (12, -8)], "S1", only="S")
    if h.alt:                                   # clean shaven, with one ear ring and an old war stripe of stubble
        c.blob([(-14.6, 5), (-11.6, 5), (-11.2, 9), (-14.4, 9)], "T4", edge="K")
        c.poly([(-13.6, -5), (-8.6, -6), (-8.6, -1), (-13, -.6)], "H1", only="S")
        return
    c.poly([(-13.8, -5), (-9.4, -6), (-8.8, 5), (-11, 9), (-13.6, 5)], "H1")
    c.blob([(-10.6, 2), (-7, 7.4), (0, 10), (8, 9), (14.6, 9), (16.4, 5), (15.8, 13), (11, 20.4), (4, 21.6), (-4, 17.8), (-10, 11)], "H1", edge="H0")
    h.strands("H2", (-7, 8, -2, 17, 2.2), (-2, 10, 3, 19.6, 2.2), (4, 12, 6.6, 20, 2.0), (12, 11, 10, 18.6, 1.8))
    m = h.p["mouth"]
    c.poly([(3, 11.8), (10, 11.8), (9.4, 13.6 + m), (4, 13.6 + m)], "K1" if m else "S0")
    h.spikes("H2", ((3, 8.4), (8, 9.4), (-3, 14), -1.6), ((7, 9.4), (11.6, 8.4), (15.4, 13.4), 1.4))


def bob(h):
    c, s = h.c, h.s
    if h.back:
        c.blob([(-17, -2), (-14.6, -13), (-4, -20.6), (6, -20.6), (15.4, -13), (18, -1), (19 + s * .5, 9), (17 + s * .7, 17), (9, 15.6), (2, 17.4), (-6, 15.4), (-15 + s * .7, 17), (-18.6 + s * .5, 9)], "H2", edge="H0")
        h.strands("H1", (-9, -2, -10 + s * .5, 15, 1.8), (-2, -2, -2 + s * .5, 16, 2), (6, -2, 7 + s * .5, 15, 1.8), (13, -2, 14 + s * .5, 15, 1.8))
        h.strands("H3", (-13, 0, -14 + s * .5, 12, 1.6), (2, 0, 2 + s * .4, 12, 1.4))
        h.halo_back(-.4)
        return
    c.blob([(-13, -12), (4, -16), (13, -4), (12, 12), (4, 14), (-8, 14), (-17 + s * .6, 17), (-20.4 + s * .5, 8), (-18, -4)], "H1", edge="K")


def bob_front(h):
    """Cut in a straight line at the brow and at the jaw."""
    c, s = h.c, h.s
    h.cap(.4, 1)
    if h.alt:                                   # cut on a slant: longer toward the face, one eye half covered
        c.blob([(-16.6, -6), (-10, -8), (-9, 2), (-9 + s * .5, 10), (-14 + s * .6, 13.6), (-19.4 + s * .4, 9), (-18, 0)], "H2", edge="H0")
        c.blob([(-10, -15), (3, -20), (13, -15.6), (17.8, -6), (19 + s * .4, 8), (16.4 + s * .5, 20), (13.8, 8), (11, -1), (6, -4.6), (-2, -5.4), (-8, -2), (-11, -7)], "H2", edge="H0")
        h.strands("H1", (0, -15, 13, -2, 1.8), (4, -17, 16.6, 13, 2), (-6, -13, -9, -4, 1.4))
        h.halo(-.3)
        return
    c.blob([(-17, -5), (-11, -7), (-10, 2), (-7 + s * .5, 10), (-8 + s * .6, 13.4), (-14 + s * .6, 15), (-19.6 + s * .4, 10), (-18.6, 2)], "H2", edge="H0")
    c.poly([(-11, -4), (-9, 4), (-6 + s * .5, 12), (-12 + s * .6, 16), (-11, 6)], "H1", only="H")
    c.blob([(13.6, -8), (17.6, -5), (18.8 + s * .3, 4), (18 + s * .5, 11.6), (14 + s * .5, 12.4), (15.4, 5), (14.4, -1)], "H2", edge="H0")
    c.poly([(-13, -10), (-12, -2.6), (-7.4, -1.8), (-6.8, -3.4), (-5.6, -1.6), (1, -1.4), (1.8, -3.2), (2.8, -1.4), (8, -1.6), (8.8, -3.4), (9.8, -1.8), (15, -2.8), (16, -9), (8, -14), (-6, -14)], "H2", edge="H0")
    h.strands("H1", (-6.6, -12, -6.8, -3, 1.6), (1.6, -13, 1.8, -3, 1.6), (8.4, -13, 8.8, -3, 1.6))
    h.halo(.4)


def braid(h):
    c, s = h.c, h.s
    if h.back:
        h.nape(7)
        h.strands("H1", (-12, 5, -4, -6, 1.6), (-5, 8, -1, -4, 1.6), (6, 8, 3, -4, 1.6), (13, 4, 5, -6, 1.6))
        h.halo_back(-1)
        plait(h, 0, 6, 0, 38, 6)
        if h.alt:
            plait(h, -9, 6, -12, 34, 5)
        return
    if h.alt:                                   # two of them, the far one behind the shoulder
        plait(h, 14, 10, 17, 34, 4, "H1", 2.6)


def plait(h, x0, y0, x1, y1, n, tone="H2", r=4.0):
    c, s = h.c, h.s
    step = (y1 - y0) / (n + .6)
    for i in range(n):
        k = i / max(1, n - 1)
        x, y, w = x0 + (x1 - x0) * k + s * k * 1.7, y0 + step * i, r * (1 - .28 * k)
        c.blob([(x - w, y + 1), (x - w * .2, y - 1.6), (x + w, y + 1), (x + w * .7, y + step * .75), (x, y + step * 1.15), (x - w * .7, y + step * .75)], tone, edge="H0")
        d = -1 if i % 2 else 1
        c.poly([(x - w * d * .9, y + .6), (x + w * d * .5, y + step * .5), (x + w * d * .1, y + step)], "H3" if tone == "H2" else "H2", only="H")
        c.poly([(x + w * d, y + 1.6), (x + w * d * .1, y + step), (x + w * d * .9, y + step)], "H1" if tone == "H2" else "H0", only="H")
    ex, ey = x1 + s * 1.7, y1 - 1
    h.spike((ex - r * .6, ey), (ex + r * .6, ey), (ex + s * .7, ey + 8), tone, .6)
    c.blob([(ex - r * .7, ey - 2), (ex + r * .7, ey - 2), (ex + r * .7, ey + 1), (ex - r * .7, ey + 1)], "T4", edge="K")


def braid_front(h):
    """Parted in the middle with a plait laid round the head, and one long one over the shoulder."""
    c, s = h.c, h.s
    h.cap(0, 1)
    if h.alt:
        h.spikes("H2", ((-12, -12), (-3, -16), (-10, -.6), 1.6), ((-4, -15), (4, -16), (0, -2), 1.4), ((3, -16), (11, -14), (9, -1), -1.4), ((10, -14), (17.4, -7), (17, 3), -1.4))
        h.halo(-.4)
        plait(h, -14, 7, -17, 32, 5)
        return
    c.poly([(-7, -9), (9, -9), (11, -3), (4, -7.6), (1, -9), (-2, -7), (-7, -2)], "S2")
    h.spikes("H2", ((-11, -13), (1, -18), (-10, 2), 3.6), ((0, -18), (13, -13), (15.8, 3), -3.4), ((14, -10), (17.4, -5), (17 + s * .4, 13), -.8))
    for i, (x, y) in enumerate(((-13.6, -9.6), (-9.4, -13.4), (-4.4, -16), (1, -17), (6.4, -16), (11, -13))):
        c.blob([(x - 3.2, y + .4), (x, y - 2.4), (x + 3.2, y - .4), (x, y + 2.4)], "H3" if i % 2 else "H2", edge="H0")
        c.pix2(x - .6, y - 1, "H4"); c.pix2(x + .4, y - 1, "H4")
    plait(h, -14, 5, -13, 38, 6)


def hood(h):
    c, s = h.c, h.s
    if h.back:
        c.blob([(-18, 4), (-16.6, -10), (-6, -21.4), (6, -21), (16.6, -11), (18.6, 3), (16, 15), (8, 21), (-7, 21), (-16, 16)], "C2", edge="K")
        c.poly([(-18, 2), (-15, -11), (-6, -21), (0, -20), (-6, -8), (-10, 8), (-12, 18), (-17, 12)], "C3", only="C")
        c.poly([(4, -21), (17, -10), (19, 4), (15, 17), (6, 21), (9, 6), (8, -8)], "C1", only="C")
        for x0, y0, x1, y1 in ((-2, -14, -4, 12), (3, -10, 5, 16)):
            c.poly([(x0 - .8, y0), (x0 + .8, y0), (x1, y1)], "C1", only="C")
        h.spike((-4, -21), (5, -20.6), (-3 - s * .6, -28), "C2", 2)
        c.poly([(-15, 14), (-7, 19), (7, 19), (15.6, 13), (15.6, 15.4), (8, 21.4), (-7, 21.4), (-15.4, 16.6)], "T3", only="C")
        return
    c.blob([(-15, -13), (-4, -20), (8, -18), (16, -8), (15, 10), (6, 18), (-8, 18), (-17, 10)], "C0", edge="K")


def hood_front(h):
    """The hood throws half the face into shade. A few locks fall out of it."""
    c, s = h.c, h.s
    c.poly([(-14, -18), (17, -18), (17, 0), (4, 1.4), (-6, 0), (-14, 4)], "S1", only="S")
    h.spikes("H2", ((-12, -11), (-3, -15), (-9.6, 2), 1.8), ((-4, -14), (3, -15), (-.6, -1), 1.4), ((2, -15), (10, -14), (7.4, -1.4), -1), ((9, -14), (16, -8), (14.6, 1), -1))
    if h.alt:
        h.spikes("H2", ((-13, -4), (-8, -5), (-9 + s, 20), 1.4), ((13, -8), (16, -4), (14.6 + s * .5, 17), -1))
    rim = [(-9.6, 8), (-11, -2), (-8, -10), (0, -15), (9, -14), (15.4, -8), (16.4, 1), (15, 8)]
    out = [(18.6, 9), (20.4, 0), (18.4, -11), (10, -20.6), (0, -23.6), (-10, -20.4), (-17.6, -10), (-19.4, 3), (-16, 15), (-6, 21), (2, 21), (-5, 15.6)]
    c.poly([*rim, *out], "C2", edge="K")
    c.poly([(-9.6, 8), (-11, -2), (-8, -10), (-11, -12), (-15, -3), (-14, 9), (-8, 17), (-4, 20), (-5, 15.6)], "C1", only="C")
    c.poly([(9, -20.8), (18.4, -11), (20.4, 0), (18.6, 9), (17, 3), (16, -8), (9, -15)], "C1", only="C")
    c.poly([(-15, -12), (-9, -20), (0, -23), (6, -21.6), (-3, -18.4), (-10, -11), (-14, -2)], "C3", only="C")
    c.poly([(-9.6, 8), (-11, -2), (-8, -10), (0, -15), (9, -14), (15.4, -8), (16.4, 1), (15, 8), (16.8, 8), (18.2, 0), (17, -9.4), (10, -16.4), (0, -17.4), (-9.6, -11.8), (-12.8, -2), (-11.4, 9)], "T3", only="C")
    h.spike((-14, -17), (-5, -22), (-21 - s * .8, -23), "C2", 2.4)


def curly(h):
    puff(h, True)


def puff(h, behind):
    """A cloud of round curls. Each one has its own light."""
    c, s = h.c, h.s
    if behind:
        ring = ((-15, -9), (-9, -17), (0, -21), (9, -18), (16, -10), (17, -1), (-17, 0))
        if h.back:
            ring += ((-15, 8), (14, 8), (-7, 12), (6, 12))
        elif h.alt:
            ring += ((-19 + s * .3, 9), (-17 + s * .6, 18), (-11 + s * .6, 22), (17 + s * .3, 9), (16 + s * .5, 17))
        else:
            ring += ((-15, 8),)
        for x, y in ring:
            curl(h, x, y, 6.4 if y > -9 else 7, "H2" if y < 4 or h.back else "H1", "K")
        c.blob([(-14, 0), (-12, -14), (0, -20), (12, -15), (15, -3), (12, 9), (0, 13), (-11, 9)] if h.back else [(-14, 0), (-12, -14), (0, -20), (12, -15), (15, -6), (0, -8), (-10, 4)], "H2")
        if h.back:
            for x, y in ((-9, -11), (2, -13), (12, -8), (-12, 0), (-3, -3), (7, -2), (13, 3), (-7, 7), (3, 7), (0, 15) if h.alt else (0, 12)):
                curl(h, x, y, 7)
            if h.alt:
                for x, y in ((-12, 16), (-4, 19), (5, 19), (12, 15)):
                    curl(h, x + s * .5, y, 5.6)


def curl(h, x, y, r, tone="H2", edge="H0"):
    c = h.c
    c.blob([(x + math.cos(a) * r, y + math.sin(a) * r) for a in (0, .785, 1.571, 2.356, 3.142, 3.927, 4.712, 5.498)], tone, edge=edge)
    c.poly([(x + r * .9, y - r * .2), (x + r * .7, y + r * .8), (x - r * .5, y + r * .9), (x + r * .3, y + r * .4)], "H1" if tone != "H1" else "H0", only="H")
    c.poly([(x - r * .7, y + r * .1), (x - r * .4, y - r * .7), (x + r * .3, y - r * .75), (x - r * .1, y - r * .4), (x - r * .4, y + r * .3)], "H4" if -16 < y < -8 else "H3", only="H")
    c.poly([(x - r * .1, y + r * .1), (x + r * .3, y - r * .15), (x + r * .2, y + r * .35), (x - r * .3, y + r * .4)], "H1" if tone != "H1" else "H0", only="H")


def curly_front(h):
    c, s = h.c, h.s
    for x, y, r in ((-14.4, -4, 6), (-8, -13, 7.4), (3, -15, 7.6), (13, -10.6, 6.4), (16.4, -3, 4.2), (-5.6, -6.6, 5.4), (4.6, -7.8, 5.6)):
        curl(h, x, y, r)
    if h.alt:
        curl(h, -14.6 + s * .3, 5, 4.6); curl(h, -14 + s * .5, 12.6, 4.4); curl(h, 17 + s * .3, 3.6, 3.6)
    else:
        curl(h, -13.4, 4, 3.4)


def topknot(h):
    c, s = h.c, h.s
    x = -6 if not h.back else 0
    fan = ((-4, 0, -9 - s * .5, -15, 1), (-2, 2, -2 - s * .6, -19, -1), (0, 4, 6 - s * .6, -14, -1.6))
    if h.alt:                                   # a long tail falls from the knot
        c.blob([(x - 1, -24), (x - 9, -27), (x - 17 - s * .4, -20), (x - 20 - s * .8, -4), (x - 17 - s * 1.4, 14), (x - 14 - s * .6, -4), (x - 9, -16)] if not h.back else
               [(-4, -25), (4, -25), (7 + s * .5, -10), (5 + s, 8), (s * 1.6, 20), (-4 + s, 8), (-7 + s * .4, -10)], "H2", edge="K")
        h.strands("H1", (x - 7, -22, x - 16 - s, 6, 2.4) if not h.back else (2, -20, 1 + s * 1.3, 14, 2.6))
    else:
        for a, b, tx, ty, w in fan:
            h.spike((x + a - 2, -23), (x + b, -23), (x + tx, -23 + ty * .62), "H2", w)
    if h.back:
        h.nape(4)
        h.strands("H1", (-13, 2, -3, -17, 1.8), (-7, 6, -2, -16, 1.8), (0, 7, 0, -16, 1.8), (8, 6, 2, -16, 1.8), (14, 2, 4, -17, 1.8))
        h.strands("H4", (-9, -3, -5, -11, 2.4), (-2, -2, -1, -10, 2.0), (6, -3, 4, -11, 2.0))
        c.poly([(-13, 5), (0, 9), (14, 4), (12, 11), (0, 14), (-11, 11)], "S1", only="S")
        h.tie(x, -21)


def topknot_front(h):
    c, s = h.c, h.s
    c.blob([(-14.6, 1), (-15.4, -8), (-11, -15.6), (-3, -19), (7, -18), (14, -12), (16.4, -5), (13, -9.6), (5, -11.6), (-3, -10.6), (-9, -6), (-11.6, 2)], "H2", edge="H0")
    h.strands("H1", (-12, -2, -8, -17, 1.8), (-7, -7, -5, -18, 1.8), (0, -11, -3, -19, 1.6), (7, -11, 1, -18, 1.6), (13, -9, 6, -17, 1.4))
    h.ring([(-12.6, -7), (-9, -12), (-6, -11), (-3, -14.4), (1, -13), (6, -15), (11.6, -11.4), (10.6, -10.4), (6, -13), (1, -11.4), (-3, -12), (-6, -8.4), (-9, -9), (-12, -4.6)])
    c.blob([(-10, -18), (-7, -23.6), (-1, -23.6), (-1, -18)], "H2", edge="H0")
    c.blob([(-10, -21.6), (-6, -23.4), (-.6, -21.6), (-1, -18.6), (-6, -17.6), (-10, -18.6)], "T4", edge="K")
    h.spikes("H2", ((1, -12), (5, -12), (.4 + s * .4, 2), 2.2), ((-14, -1), (-11.4, -2), (-13.6 + s, 14), 1))
    if h.alt:
        h.spikes("H2", ((6, -12), (10, -11), (12 + s * .3, 1), -1.4), ((14, -8), (16.4, -4), (16 + s * .5, 13), -1))
    else:                                       # a small beard on the chin
        c.blob([(5.6, 15.4), (10.6, 15), (9.6, 20), (7, 21.6)], "H2", edge="H0")


def undercut(h):
    c, s = h.c, h.s
    if h.back:
        c.blob([(-14.4, 2), (-14, -9), (-6, -17), (7, -17), (14.6, -9), (15.4, 1), (12, 9), (0, 13), (-11, 9)], "H1", edge="H0")
        h.strands("H0", (-10, 0, -9, 9, 1), (-4, 1, -4, 11, 1), (2, 1, 2, 11, 1), (8, 0, 8, 9, 1))
        c.blob([(-16.4, -6), (-13, -17), (-3, -22.6), (9, -21), (17, -12), (17.4, -5), (10, -1), (3, -3.4), (-4, 0), (-11, -2.4)], "H2", edge="H0")
        h.strands("H1", (-6, -18, -9, -3, 1.8), (2, -20, -1, -2, 1.8), (9, -18, 9, -3, 1.8))
        h.spikes("H2", ((8, -20), (16, -12), (23 - s * .4, -19), -2), ((0, -22), (9, -20), (13 - s * .4, -29), -2.4))
        h.halo_back(-3)


def undercut_front(h):
    """Shaved at the side, everything else thrown over to the far eye."""
    c, s = h.c, h.s
    c.poly([(-14.6, -8), (-6, -12), (-8, -3), (-9.6, 1), (-11, 5), (-13.6, 2)], "H1", edge="H0")
    h.strands("H0", (-12, -7, -11.6, 1, 1), (-9.4, -8, -9.6, -1, 1))
    c.blob([(-15.6, -7), (-13.6, -16), (-5, -22.8), (6, -23), (15, -17), (19, -7), (19 + s * .4, 3), (15.4 + s * .4, 8.4), (13, 1), (7, -5), (-1, -7.6), (-9, -7)], "H2", edge="H0")
    h.strands("H1", (-9, -17, 11, -5, 2.2), (-3, -20, 16, 3, 2.4), (4, -21, 18, -3, 1.8), (-12, -13, 0, -8.4, 1.4))
    h.spikes("H2", ((-13, -14), (-6, -20), (-22 - s * .5, -20), 2.0), ((-9, -19), (0, -22.4), (-16 - s * .5, -28.4), 2.4), ((-2, -22), (8, -22), (-4 - s * .5, -31), 2.8))
    if h.alt:
        h.spike((12, -4), (18.6, -3), (15 + s * .7, 19), "H2", -1.6)
        c.blob([(-13.6, 5), (-11.6, 5), (-11.8, 10), (-13.4, 10)], "G3", edge="K")
    else:
        h.spike((-2, -8.4), (5, -7), (5, 1.4), "H2", -1)
    h.ring([(-12.6, -11), (-8, -16.4), (-3, -15), (3, -19), (8, -16), (14, -14), (17, -8), (16, -6.4), (12.6, -11.4), (7, -13), (3, -15.6), (-3, -11.8), (-8, -13), (-12, -8.6)])


def beard(h):
    c, s = h.c, h.s
    if h.back:
        h.nape(11)
        h.strands("H1", (-10, -2, -11, 13, 2), (-3, -4, -3, 14, 2), (5, -4, 5, 14, 2), (12, -2, 12, 12, 1.8))
        h.strands("H3", (-7, -4, -7, 9, 1.4), (1, -5, 1, 9, 1.4))
        h.halo_back()
        return
    c.blob([(-10, -14), (-16, -8), (-18.4, 3), (-17.6 + s * .4, 13), (-11, 14), (-8, 4)], "H1", edge="K")


def beard_front(h):
    """Combed back from a high brow. The old one's beard reaches the belt, the younger one's is a short square."""
    c, s = h.c, h.s
    low = 0.0 if not h.alt else -12.0
    c.blob([(-15.6, 4), (-16.4, -7), (-11, -16.4), (-2, -20), (8, -18.4), (14.6, -12), (16, -6), (11, -12.6), (4, -14), (-4, -13), (-8.6, -7), (-10.4, 4), (-12.6, 8)], "H2", edge="H0")
    h.strands("H1", (-13, 2, -9, -14, 1.8), (-8, -9, -4, -18, 1.6), (1, -14, 1, -19, 1.6), (9, -13, 6, -17.6, 1.4))
    h.ring([(-14, -5), (-11.6, -11), (-8, -13), (-3, -17.4), (2, -16.4), (8, -16.4), (8, -15), (2, -14.8), (-3, -15.4), (-7.4, -10.4), (-10.6, -8), (-12.6, -3)])
    c.blob([(-11.6, 3), (-7, 7.4), (0, 9.6), (7, 9), (15.6, 8), (17, 5), (16.8, 12), (13.4 + s * .3, 21 + low * .4), (8 + s * .8, 32 + low), (4.6 + s, 36 + low), (1 + s * .8, 30 + low), (-5 + s * .3, 21 + low * .4), (-10.4, 13)], "H2", edge="H0")
    h.strands("H1", (9, 13, 8 + s * .8, 31 + low, 3.4), (14, 10, 12 + s * .4, 22 + low * .4, 2.4), (-6, 11, 0 + s * .5, 27 + low, 1.8))
    h.strands("H3", (-3, 11, 3 + s * .7, 30 + low, 2.0), (-8, 7, -4, 17, 1.4))
    m = h.p["mouth"]
    c.poly([(3, 11.6), (10, 11.6), (9.4, 13.4 + m), (4, 13.4 + m)], "K1" if m else "S0")
    h.spikes("H3", ((3, 8.6), (7.6, 9.4), (-4.6 + s * .2, 15), -2.0), ((7, 9.4), (11.6, 8.6), (17.4, 14), 1.8))
    if low == 0:
        c.blob([(2.4 + s * .7, 26.4), (7.6 + s * .7, 26.4), (7.4 + s * .7, 29), (2.8 + s * .7, 29)], "T4", edge="K")


def bandana(h):
    c, s = h.c, h.s
    if h.back:
        h.nape(6)
        h.spikes("H1", *(((x - 3.4, 3), (x + 3.4, 4), (x - .8 - s * .3, 15.6), .8) for x in (-10, -4, 2, 8)))
        h.spikes("H2", ((-14, -13), (-6, -18), (-16 - s * .3, -23), 1.6), ((-7, -18), (3, -20), (-2 - s * .4, -29), 1.8), ((2, -20), (12, -16), (12 - s * .4, -26), -1.8))
        band(h, [(-16.8, -6), (0, -2), (17.6, -7), (16.4, -13), (0, -9), (-15.4, -12.6)])
        for x, y, tx, ty in ((-3, -5, -9 + s * 1.2, 13), (1, -5, 4 + s * 1.4, 16)):
            h.spike((x - 2, y), (x + 3, y), (tx, ty), "C2", 1.4, "K")
        c.blob([(-3, -8), (3, -8), (3, -2.6), (-3, -2.6)], "C3", edge="K")
        return
    h.spikes("H1", ((-15, 0), (-9, 8), (-19 - s * .4, 13), 1.4), ((-15, -4), (-11, 4), (-21 - s * .4, 5), 1.4))
    h.spikes("C2", ((-15, -12), (-14, -7), (-29 - s * 1.2, -3), 2.4), ((-15, -9), (-13, -5), (-26 - s * 1.5, 9), 2.0))


def band(h, pts):
    c = h.c
    c.poly(pts, "C2", edge="K")
    c.poly([(x, y + (2.6 if y > -9 else 1.0)) for x, y in pts[:3]] + [(x, y - 1.6) for x, y in pts[:3]][::-1], "C1", only="C")
    c.poly([pts[5], pts[4], ((pts[4][0] + pts[1][0]) / 2, (pts[4][1] * 2 + pts[1][1]) / 3), ((pts[5][0] + pts[0][0]) / 2, (pts[5][1] * 2 + pts[0][1]) / 3)], "C3", only="C")


def bandana_front(h):
    c, s = h.c, h.s
    h.cap(.6, 1.6)
    if h.alt:                                   # a kerchief over the whole crown, the hair falls out under it
        h.spikes("H2", ((-16, -4), (-10, -6), (-12 + s, 22), 2), ((13, -9), (17.4, -4), (15.6 + s * .5, 15), -1), ((-11, -9), (-3, -12), (-8, .6), 1.6), ((-4, -12), (4, -13), (.8, -1.8), 1), ((3, -13), (13, -11), (10.6, -1), -.8))
        c.blob([(-17, -5), (-15.6, -13), (-9, -20.4), (0, -23.6), (10, -21.4), (16.4, -14), (18.4, -7), (10, -12), (0, -12.6), (-10, -9.6)], "C2", edge="K")
        c.poly([(-15.4, -9), (-12, -17), (-2, -22.6), (4, -22), (-4, -17), (-10, -11)], "C3", only="C")
        c.poly([(9, -21), (19, -8), (12, -11.6), (6, -12.4), (10, -16)], "C1", only="C")
        for x, y in ((-8, -14), (-1, -18.6), (4, -15), (11, -15.6)):
            c.poly([(x - 1.2, y), (x, y - 1.2), (x + 1.2, y), (x, y + 1.2)], "T4", only="C")
        return
    c.blob([(-15.6, -10), (-14, -18), (-6, -24), (4, -25), (13, -20.6), (17, -12), (0, -12)], "H2", edge="H0")
    h.spikes("H2", ((-14, -12), (-10, -18), (-23 - s * .5, -17), 1.8), ((-11, -17), (-3, -23), (-19 - s * .6, -26), 2.4), ((1, -25), (9, -23), (13 - s * .6, -30), -2.4), ((10, -22), (16.4, -14), (22.6 - s * .5, -18), -1.8))
    h.spikes("H2", ((-15.6, -4), (-11, -6), (-13, 9), 1), ((-6, -9), (1, -9.6), (-3.4, .4), 1.2), ((5, -9.4), (12, -9), (11, -1), -.6), ((13, -8), (17.4, -4), (17, 4), -.4))
    h.ring([(-11, -17), (-5, -21.6), (2, -20.4), (8, -21), (13, -17), (8, -18), (2, -17.6), (-5, -18.6), (-10, -15)])
    band(h, [(-16.6, -4.6), (0, -7.4), (18, -4.8), (16.6, -11.8), (0, -14.6), (-15.4, -11.6)])
    for x, y in ((-12, -9), (-7, -10), (-2, -10.8), (3, -10.8), (8, -10.4), (13, -9)):          # stitches
        c.poly([(x - 1, y - 1.6), (x + .6, y - 1.6), (x + 1.4, y + 1.6), (x - .2, y + 1.6)], "T4", only="C")
    h.spikes("H2", ((-1, -14), (6, -14), (9 + s * .3, -3.4), -1.6), ((-9, -14), (-4, -14), (-8, -4), 1))


def helm(h):
    c, s = h.c, h.s
    if h.back:
        c.blob([(-16, 9), (-17, -4), (-12, -17), (0, -22), (12, -17), (17.4, -4), (16, 9), (7, 16), (-7, 16)], "M2", edge="K")
        c.poly([(-17, 6), (-17, -5), (-11, -17), (-3, -21), (-8, -4), (-9, 15)], "M3", only="M")
        c.poly([(6, -20), (18, -5), (16, 11), (7, 16), (9, 0)], "M1", only="M")
        c.poly([(-17, 5), (0, 9), (17, 4), (17, 7), (0, 12), (-17, 8)], "T4", only="M")
        c.poly([(-13, -4), (-11.4, -13), (-8.6, -15.4), (-10.6, -5)], "M4", only="M")
        c.blob([(-3, -18), (-1, -31), (4, -29), (5, -10), (5 + s * 1.2, 12), (2 + s * 2, 26), (-3 + s * 1.4, 12), (-4, -4)], "C2", edge="K")
        c.poly([(-3, -18), (-1, -30), (1, -10), (1 + s * 1.4, 20), (-3 + s, 8), (-4, -6)], "C3", only="C")
        return
    for tip, w, tone in (((-30 - s * 1.6, 14), 5, "C1"), ((-35 - s * 1.4, 3), 5, "C2"), ((-36 - s, -10), 5, "C2")):
        h.spike((-12, -15), (-5, -29), tip, tone, w)
    c.blob([(6, -22), (3, -30), (-6, -33), (-17 - s * .2, -29), (-23 - s * .4, -19), (-18, -14), (-8, -18)], "C2", edge="K")
    c.poly([(2, -29), (-6, -32), (-17 - s * .2, -28), (-22 - s * .4, -20), (-14, -24), (-4, -26)], "C3", only="C")
    for x in (-3, -9, -15):
        c.poly([(x, -30), (x + 1.4, -30), (x + 1, -20), (x - .4, -20)], "C1", only="C")


def helm_front(h):
    """An open helm with a crest: gold on the rim, a wing at the temple, and the face left free."""
    c, s = h.c, h.s
    h.spikes("H2", ((-9, -9), (-1, -11), (-5, 1), 1.4), ((-1, -11), (6, -11), (3, -1.4), 1), ((6, -11), (13, -10), (11.4, -1), -.8))
    if h.alt:
        h.spikes("H2", ((-13, 0), (-8, 0), (-13 + s, 26), 1.6))
    c.poly([(-16.4, 6), (-17, -6), (-11.6, -17), (0, -22.6), (10, -20), (17, -11), (18.6, -4), (16, -8.6), (8, -11.6), (0, -11.4), (-7, -7.4), (-8.6, 0), (-6, 9), (-1, 15), (-8, 14)], "M2", edge="K")
    c.poly([(-15, -5), (-11, -15), (-1, -21.6), (4, -20.6), (-4, -14), (-10, -6), (-11, 4), (-15, 3)], "M3", only="M")
    c.poly([(-11.4, -9), (-8, -14.6), (-3, -17.6), (-6, -11.8), (-9.6, -7)], "M4", only="M")
    c.poly([(9, -20), (19, -5), (15, -9), (8, -12)], "M1", only="M")
    c.poly([(18.6, -4), (16, -8.6), (8, -11.6), (0, -11.4), (-7, -7.4), (-8.6, 0), (-6, 9), (-1, 15), (-3, 15), (-8, 9.6), (-10.8, 0), (-8.6, -9), (0, -13.8), (9, -13.8), (17, -10)], "T4", only="M")
    c.blob([(-13, -3), (-9.6, -5), (-9.4, 1), (-12.6, 2)], "T3", edge="K")
    h.spikes("M3", ((-13, -4), (-10, 0), (-26 - s * .2, -13), 2), ((-13, -1), (-11, 2), (-24 - s * .2, -4), 1.4))
    c.poly([(5, -21.6), (9, -20.6), (9.6, -11.6), (6.4, -12)], "T4", only="M")


HAIR = ("crop", "spiky", "long", "pony", "bun", "bald", "bob", "braid", "hood", "curly", "topknot", "undercut", "beard", "bandana", "helm")
STYLES = {"spiky": (spiky, spiky_front), "long": (long_, long_front), "crop": (crop, crop_front), "pony": (pony, pony_front), "bun": (bun, bun_front), "bald": (bald, bald_front),
          "bob": (bob, bob_front), "braid": (braid, braid_front), "hood": (hood, hood_front), "curly": (curly, curly_front), "topknot": (topknot, topknot_front),
          "undercut": (undercut, undercut_front), "beard": (beard, beard_front), "bandana": (bandana, bandana_front), "helm": (helm, helm_front)}


def head(kind):
    behind, front = STYLES[kind.removesuffix("_b")]

    def draw(c, p, back):
        h = AHead(c, p, back, kind)
        if back:
            h.skull()
        behind(h)
        if not back:
            h.skull()
            h.face()
            front(h)
            if kind not in ("hood", "hood_b"):
                h.draw_brows(True)
        c.whole()
    return draw


def mark(kind):
    """Faces have histories. Drawn over the head, front view only."""
    def draw(c, p, back):
        h = AHead(c, p, back)
        if back:
            c.pix2(13, 2, "S1")            # never shown: nothing to see from here
            return
        if kind == "scar":
            h.stamp(-2, -9, ["ab.....", ".ab....", "..a....", ".......", ".......", ".......", ".......", ".......", ".......", ".......", ".......", ".......", ".......", ".......", ".......", ".......", "....ab.", "....ab.", ".....ab", "......a"])
        elif kind == "paint":
            h.stamp(-8, 9, ["CCCCCCCC", ".LLLLLL.", "........", "..CCCCC.", "...LLL.."]); h.stamp(11, 9, ["CCCC", ".LL.", "....", "CC.."])
        elif kind == "patch":
            c.poly([(-16, -11), (-14, -12.4), (0, -5), (-1, -3.4)], "K1"); c.poly([(5, -4), (15, -9), (16.4, -8), (6, -2)], "K1")
            c.blob([(-6, -4.6), (0, -6), (6.4, -4.6), (6, 3), (1, 8.6), (-4.6, 4.6)], "K")
            c.poly([(-4.4, -3.4), (0, -4.6), (3, -4), (-1, -1), (-3.6, 1)], "W1", only="K")
        elif kind == "freckles":
            for x, y in ((-5, 9), (-3, 10), (-1, 9), (1, 10), (6, 8), (8, 10), (11, 9), (13, 10)):
                c.pix2(x, y, "S1")
        elif kind == "burn":
            h.stamp(-11, 2, ["..bbb....", ".bRbb....", "bbbabb...", "bRbbbbb..", ".bbbRbbb.", ".babbbbb.", "..bbbabb.", "...bbbb.."])
        elif kind == "ink":
            h.stamp(-6, 9, ["k.....k", ".k...k.", "..k.k..", "...k...", "...k..."]); h.stamp(5, -12, [".k.", "k.k", ".k."])
    draw.bare = True
    return draw
