"""The sample goblin, a hook-man in a hood too big for him. Original design. Facing right, same cell and ground as the hero."""
import math
from px import Canvas, rot, add, lerp

W, H, GROUND = 192, 152, 138
OFF = (8, 4)
MATS = {                 # base, shade, light, line
    "hood": ("9c412f", "69242e", "c96a3c", "2b0d18"),
    "skin": ("8ea352", "566e40", "bccb70", "1b2a1c"),
    "ear": ("c2766a", "8c4a52", "e2a08a", "3a1520"),
    "rag": ("b09670", "776056", "d6c298", "2e1e24"),
    "dark": ("453040", "2c1e2e", "62485a", "150c18"),
    "iron": ("8a8f9c", "54586c", "ccd4d8", "1e1c2a"),
    "rust": ("a8603a", "70362a", "d08a48", "2a1012"),
    "wood": ("7a4e34", "4e2e24", "a3704a", "22100e"),
    "bone": ("e6dcc0", "aa967e", "fff8e0", "4a3430"),
    "eye": ("ffd63a", "d8791c", "fff9b8", "2a0e14"),
}

FACE_KEY = {"s": ("skin", "base"), "d": ("skin", "shade"), "h": ("skin", "light"), "o": ("skin", "line"),
            "K": ("eye", "line"), "y": ("eye", "base"), "Y": ("eye", "shade"), "w": ("eye", "light"),
            "t": ("bone", "light"), "T": ("bone", "shade"), "m": ("hood", "line"), "r": ("hood", "shade")}
# 28 wide. The chin is at column 15 of the last row.
FACE = {
    "grin": """
......dddddddddddd..........
....ddddddddddddddddd.......
...ddsssssssssssssssddd.....
..ddsssssssssssssssssssd....
..dsKKKKsssssssssssKKKKs....
..dsssKKKKKsssssKKKKKsss....
..dsKyyyyKKKKssKKKyyyKss....
..dKwwyyKyyYKssKyyKyYKss....
..dKwyyyKyyYKhsKyyKyYKss....
..dsKyyyKyYKshhsKyKYKsss....
..dssKKKKKKsshhssKKKKssss...
..dsssddddssshhhsssssssss...
..dsssssssssssshhhhssssssd..
..dssssssssssssssddddssdd...
..dsKsssssssssssssssssKs....
..ddsKmmmmmmmmmmmmmmmKss....
...ddsKtTmtTmmmTtmmtKss.....
....ddsKmmmmrrrrmmtKsss.....
.....dsshKtmtmtTtKssss......
.......dsssKKKKKsssd........
..........ddddddd...........
""",
    "snarl": """
......dddddddddddd..........
....ddddddddddddddddd.......
...ddsssssssssssssssddd.....
..ddsssssssssssssssssssd....
..dsKKsssssssssssssssKKs....
..dsssKKKKsssssssKKKKsss....
..dsssyyKKKKKssKKKKyyKss....
..dsKwwyKyyYKssKyKyyKsss....
..dsKwyyKyYKshsKyKyYKsss....
..dssKKKKKKsshhssKKKKsss....
..dssssssssshhhhsssssssss...
..dsKKKKKKKKKKKKKKKKKKss....
..dKmtTtTmtTmmmTtmTtTtKsd...
..dKmmtmmmmmmmmmmmmmtmKs....
..dKmmmmmmmrrrrrmmmmmmKs....
..dKmmmmmrrrrrrrrrmmmKss....
...dKmtmtmrrrrrrrmtmKss.....
....dKTtTtmtmtTtTtTKss......
.....dsKKKKKKKKKKKKss.......
.......dssssssssssd.........
..........ddddddd...........
""",
    "pain": """
......dddddddddddd..........
....ddddddddddddddddd.......
...ddsssssssssssssssddd.....
..ddsssssssssssssssssssd....
..dsssssKKsssssssKKsssss....
..dsssKKKsssssssssKKKsss....
..dssKssssssssssssssssKs....
..dsKKssssssssssssssssKK....
..dsssKKKKssssssssKKKKss....
..dssssssKKKsssssKKssssss...
..dssssKKKsshhhhsssKKKsss...
..dsssssssssshhhhhsssssssd..
..dssssssssssssssddddssdd...
..dsssssKKKKKKKKKKKsssss....
..ddssKKmtTtmtTtmTmKKss.....
...ddsKmmmmmmmmmmmmmKss.....
....ddsKtmrrrrrrrtmKss......
.....dssKTtmtTtTtTKss.......
.......dsKKKKKKKKKsd........
..........ddddddd...........
""",
    "dead": """
......dddddddddddd..........
....ddddddddddddddddd.......
...ddsssssssssssssssddd.....
..ddsssssssssssssssssssd....
..dsssssssssssssssssssss....
..dsssssssssssssssssssss....
..dssKsssKsssssssKssKsss....
..dsssKsKsssssssssKKssss....
..dssssKssssssssssKKssss....
..dsssKsKsssssssssKsKsss....
..dssKsssKsshhhhsKsssKsss...
..dsssssssssshhhhhsssssssd..
..dssssssssssssssddddssdd...
..dssssssssssssssssssssss...
..ddsssKKKKKKKKKKKKssss.....
...ddssmmmmmmmtTmmmsss......
....ddsssssssTeeTssss.......
.....dssssssssssssss........
.......dsssssssssd..........
..........ddddddd...........
""",
}
FACE_KEY["e"] = ("ear", "base")
CLAW = """
..ooo....
.ohhso.o.
ohssssooho
osdsssso.
odsdsso..
.odddso..
..oooo...
"""


def hook(c, grip, ang, smear=None, flat=False):
    """A reaping hook as long as he is tall. ang: direction of the haft."""
    def at(u, v=0.0):
        return rot((grip[0] + u, grip[1] + (-v if flat else v)), ang, grip)      # flat: dropped, the blade curving up
    if smear:
        a0, a1 = smear
        outer = [rot((grip[0] + 46, grip[1]), a0 + (a1 - a0) * i / 12, grip) for i in range(13)]
        inner = [rot((grip[0] + 46 - 22 * (i / 12), grip[1]), a0 + (a1 - a0) * i / 12, grip) for i in range(12, -1, -1)]
        c.part("bone", polys=[outer + inner], sep=False, light=[outer[5:] + inner[:6]])
    c.part("wood", caps=[(at(-10), 2.0, at(26), 2.4)], light=[[at(-10, -2), at(26, -2), at(26, -1), at(-10, -1)]])
    c.part("rag", caps=[(at(-3), 2.8, at(6), 2.8)], lines=[[at(-1, -3), at(1, 3)], [at(3, -3), at(5, 3)]])
    c.part("iron", polys=[[at(22, -4), at(30, -4), at(30, 4), at(22, 4)]])
    blade = [at(27, -3), at(33, -9), at(43, -9), at(49, -2), at(50, 9), at(45, 19), at(36, 25), at(39, 18), at(41, 9), at(39, 3), at(34, 2), at(30, 5)]
    c.part("iron", polys=[blade],
           shade=[[at(50, 9), at(45, 19), at(36, 25), at(39, 18), at(41, 9), at(39, 3), at(34, 2), at(30, 5), at(30, 1), at(40, -1), at(45, 6)]],
           light=[[at(32, -8), at(43, -8), at(48, -2), at(44, -4), at(40, -6), at(33, -6)]])
    c.part("rust", polys=[[at(31, -2), at(37, -5), at(39, -1), at(34, 1)], [at(45, 6), at(48, 8), at(45, 14), at(42, 13), at(44, 10)]], sep=False)
    hole = c.mask(ells=[(at(36, -2)[0], at(36, -2)[1], 1.6, 1.6)])
    c.rgb[hole] = c.col("iron", "line")


def arm(c, sh, el, wr, far, claw=True):
    """A sleeve meant for someone twice his size."""
    t = "shade" if far else "base"
    dx, dy = wr[0] - el[0], wr[1] - el[1]
    d = math.hypot(dx, dy) or 1.0
    u = (dx / d, dy / d)
    n = (-u[1], u[0])
    if n[1] < 0:
        n = (-n[0], -n[1])
    top = (el[0] - n[0] * 4.5, el[1] - n[1] * 4.5)
    up = (wr[0] - n[0] * 7, wr[1] - n[1] * 7)
    dn = (wr[0] + n[0] * 8, wr[1] + n[1] * 8)
    low = (el[0] + n[0] * 7, el[1] + n[1] * 7 + 3)
    tip = (wr[0] + n[0] * 6 - u[0] * 6, wr[1] + n[1] * 6 - u[1] * 6 + 10)
    c.part("skin", caps=[(wr, 3.0, add(wr, (u[0] * 3, u[1] * 3)), 3.0)], tone=t)
    c.part("hood", caps=[(sh, 4.5, el, 5.0)], tone=t)
    c.part("hood", polys=[[top, up, lerp(up, dn, 0.35), add(lerp(up, dn, 0.5), (-u[0] * 3, -u[1] * 3)), dn, lerp(dn, tip, 0.6), tip, lerp(tip, low, 0.5), low]], tone=t, sep=False,
           shade=[[lerp(top, low, 0.6), lerp(up, dn, 0.55), dn, tip, low]],
           light=[] if far else [[top, up, lerp(up, dn, 0.15), lerp(top, low, 0.22)]],
           lines=[[lerp(el, low, 0.3), lerp(tip, dn, 0.4)]])
    c.line("rag", [up, dn], "shade" if far else "base", 2)
    c.part("hood", caps=[(sh, 4.0, lerp(sh, el, 0.7), 4.4)], tone=t, sep=False)
    if not far:
        m = lerp(el, wr, 0.3)
        c.part("rag", polys=[[add(m, (-3, -3)), add(m, (3, -4)), add(m, (4, 2)), add(m, (-2, 3))]])     # a patch
        c.line("hood", [add(m, (-4, 0)), add(m, (-2, 0))], "line")
    if claw:
        c.stamp(CLAW, (wr[0] + u[0] * 5 - 4, wr[1] + u[1] * 5 - 3), FACE_KEY, flip=u[0] < -0.3)


def leg(c, hip, knee, foot, far):
    t = "shade" if far else "base"
    c.part("dark", caps=[(hip, 6.0, knee, 4.0)], tone=t)
    c.part("skin", caps=[(knee, 3.4, (foot[0], foot[1] - 3), 2.8)], tone=t,
           light=[] if far else [[(knee[0] + 1, knee[1]), (knee[0] + 3, knee[1]), (foot[0] + 2, foot[1] - 5), (foot[0] + 1, foot[1] - 5)]])
    c.part("rag", caps=[((lerp(knee, foot, 0.6)), 3.4, lerp(knee, foot, 0.82), 3.4)], tone=t)
    x, y = foot
    c.part("skin", polys=[[(x - 4, y - 4), (x + 3, y - 5), (x + 8, y - 2), (x + 13, y - 1), (x + 15, y + 2), (x - 3, y + 2), (x - 5, y)]], tone=t,
           shade=[[(x - 6, y), (x + 16, y), (x + 16, y + 3), (x - 6, y + 3)]], lines=[[(x + 8, y), (x + 8, y + 2)], [(x + 11, y + 1), (x + 11, y + 2)]])


def head(c, o, face, flap, drop=0.0):
    ox, oy = o                                    # o is the chin

    def P(x, y, k=0.0, j=0.0):
        return (ox + x + flap * k, oy + y + drop * j)
    # far ear, then the hood's bag behind
    c.part("skin", polys=[[P(12, -18), P(22, -25), P(36, -28, -0.3, 1), P(28, -19, 0, 0.5), P(15, -9)]], tone="shade")
    c.part("ear", polys=[[P(16, -17), P(30, -25, -0.3, 1), P(24, -18), P(16, -13)]], tone="shade", sep=False)
    bag = [P(-2, -30), P(-16, -28), P(-24, -20), P(-34, -20, 1, 0.3), P(-44, -8, 2.2, 1), P(-32, -12, 1.2, 0.5), P(-27, -6, 1), P(-31, 3, 1.6, 0.6), P(-20, -1, 0.6),
           P(-18, 6, 0.8), P(-6, 2), P(8, 2), P(14, -10), P(14, -24), P(8, -30)]
    c.part("hood", polys=[bag],
           shade=[[P(-14, -12), P(-27, -6, 1), P(-31, 3, 1.6, 0.6), P(-20, -1, 0.6), P(-18, 6, 0.8), P(-6, 2), P(8, 2), P(0, -8)], [P(-24, -20), P(-34, -20, 1, 0.3), P(-44, -8, 2.2, 1), P(-32, -12, 1.2, 0.5), P(-27, -6, 1), P(-20, -14)]],
           lines=[[P(-24, -20), P(-19, -10), P(-20, -1, 0.6)], [P(-27, -6, 1), P(-18, -8)]])
    c.stamp(FACE[face], (ox - 14, oy - len(FACE[face].strip().split("\n")) + 1), FACE_KEY)
    cowl = [P(-13, 0), P(-17, -14), P(-13, -27), P(-2, -34), P(10, -33), P(17, -26), P(18, -14), P(13, -18), P(12, -22), P(8, -19), P(5, -23), P(0, -19),
            P(-4, -23), P(-8, -18), P(-10, -11), P(-9, -4), P(-6, 2)]
    c.part("hood", polys=[cowl],
           shade=[[P(-10, -11), P(-9, -4), P(-6, 2), P(-12, 0), P(-15, -10)], [P(-8, -18), P(-4, -23), P(0, -19), P(5, -23), P(8, -19), P(12, -22), P(13, -18), P(18, -14), P(16, -21), P(6, -26), P(-6, -24), P(-11, -14)]],
           light=[[P(-11, -26), P(-2, -33), P(8, -32), P(6, -30), P(-2, -30), P(-10, -23)], [P(11, -31), P(15, -26), P(12, -27)]],
           lines=[[P(-13, -27), P(-6, -29), P(4, -28), P(13, -25)]])
    for x, y in ((-12, -22), (-10, -25)):                              # stitches where it was mended
        c.line("rag", [P(x, y), P(x + 3, y + 2)], "base")
    # near ear sticks out through a slit, with a ring in it
    ear = [P(-9, -13), P(-21, -19, 0.5), P(-37, -22, 1, 1.6), P(-29, -13, 0.7, 1), P(-21, -7), P(-10, -5)]
    c.part("skin", polys=[ear], shade=[[P(-10, -7), P(-21, -9), P(-29, -13, 0.7, 1), P(-21, -5), P(-10, -4)]], light=[[P(-19, -18, 0.4), P(-35, -22, 1, 1.6), P(-22, -16)]])
    c.part("ear", polys=[[P(-12, -12), P(-30, -19, 0.8, 1.3), P(-21, -11), P(-12, -8)]], sep=False, shade=[[P(-12, -10), P(-23, -12), P(-21, -10), P(-12, -7)]])
    c.line("bone", [P(-24, -8, 0.3), P(-25, -4, 0.3), P(-22, -3, 0.3), P(-21, -6, 0.3)], "base", 1)


def figure(p):
    c = Canvas(W, H, MATS, OFF)
    neck, hip = p["neck"], p["hip"]
    nx, ny = neck
    hx, hy = hip
    chin = add(neck, p.get("head", (6, 3)))
    flap = p.get("flap", 0.0)
    if p.get("behind") and "hook" in p:
        hook(c, *p["hook"], smear=p.get("smear"), flat=p.get("dropped", False))
    a = p["far_arm"]
    arm(c, (nx + 2, ny + 3), a[0], a[1], True)
    leg(c, (hx - 3, hy), p["far_leg"][0], p["far_leg"][1], True)
    leg(c, (hx + 4, hy + 1), p["near_leg"][0], p["near_leg"][1], False)
    torso = [(nx - 10, ny - 2), (nx + 6, ny), (nx + 9, ny + 8), (hx + 9, hy + 2), (hx - 10, hy + 3), (hx - 13, hy - 6)]
    c.part("rag", polys=[torso], shade=[[(nx - 12, ny + 2), (nx - 2, ny + 8), (hx + 1, hy + 3), (hx - 14, hy + 3)]], light=[[(nx + 4, ny + 1), (nx + 8, ny + 7), (nx + 4, ny + 8)]])
    k = p.get("skirt", 0.0)
    cloth = [(hx - 11, hy - 2), (hx + 10, hy - 4), (hx + 13 - k * 0.3, hy + 8), (hx + 7, hy + 5), (hx + 4 - k * 0.3, hy + 11), (hx - 2, hy + 6), (hx - 9 - k, hy + 11), (hx - 10 - k * 0.5, hy + 5), (hx - 17 - k, hy + 6)]
    c.part("hood", polys=[cloth], shade=[[(hx - 17 - k, hy + 6), (hx - 4, hy), (hx - 2, hy + 6), (hx - 9 - k, hy + 11)]])
    c.part("dark", polys=[[(hx - 11, hy - 3), (hx + 10, hy - 5), (hx + 10, hy - 1), (hx - 11, hy + 1)]])
    c.part("iron", polys=[[(hx, hy - 5), (hx + 5, hy - 5), (hx + 5, hy), (hx, hy)]])
    for bx, by in ((hx - 8, hy + 1), (hx - 4, hy + 2)):                # teeth on a string
        c.part("bone", polys=[[(bx - 1, by), (bx + 2, by), (bx, by + 6)]])
    head(c, chin, p.get("face", "grin"), flap, p.get("drop", 0.0))
    if not p.get("behind") and "hook" in p:
        hook(c, *p["hook"], smear=p.get("smear"), flat=p.get("dropped", False))
    a = p["near_arm"]
    arm(c, (nx - 4, ny + 4), a[0], a[1], False)
    return c.finish()


# ------------------------------------------------------------------ poses
def stance(bob=0, flap=0.0, **kw):
    """Low and coiled, hook held out to the side."""
    p = dict(neck=(80, 101 + bob), hip=(74, 115 + bob), flap=flap, head=(7, 4), drop=bob,
             far_leg=((65, 124), (56, 132)), near_leg=((88, 121 + bob), (87, 132)),
             near_arm=((80, 119 + bob), (98, 118 + bob)), hook=((102, 118 + bob), -58),
             far_arm=((95, 110 + bob), (110, 118 + bob)), face="grin")
    p.update(kw)
    return p


IDLE = [stance(0, 0.0), stance(1, 1.0), stance(2, 2.0), stance(1, 1.0)]
IDLE_MS = [170, 130, 170, 130]


def walk_pose(i):
    near = [((90, 120), (100, 131)), ((86, 123), (90, 132)), ((78, 123), (76, 132)), ((76, 121), (60, 126)), ((84, 115), (68, 120)), ((93, 115), (90, 123))]
    far = near[3:] + near[:3]
    bob = [0, 3, -1, 0, 3, -1][i]
    sw = [5, 2, -2, -5, -2, 2][i]
    fl = far[i]
    return dict(neck=(84, 102 + bob), hip=(75, 116 + bob), head=(9, 4), flap=[-3, 1, 2, -3, 1, 2][i], drop=[2, -2, 0, 2, -2, 0][i], skirt=5,
                near_leg=near[i], far_leg=((fl[0][0] - 3, fl[0][1] - 1), (fl[1][0] - 3, fl[1][1] - 1)),
                near_arm=((72 - sw, 115 + bob), (73 - sw * 2, 126 + bob)), hook=((73 - sw * 2, 126 + bob), 186), behind=True,
                far_arm=((93 + sw, 112 + bob), (104 + sw * 2, 112 + bob - sw)), face="grin")


WALK = [walk_pose(i) for i in range(6)]
WALK_MS = [90] * 6


def _chips(c):
    for x, y, r in ((142, 130, 4), (154, 126, 2), (132, 133, 3), (160, 133, 2)):
        c.part("wood", polys=[[(x - r, y), (x, y - r), (x + r, y), (x, y + r)]])
    for a, b in (((142, 122), (136, 111)), ((150, 123), (158, 112))):
        c.line("eye", [a, b], "base", 2)


ATTACK = [
    dict(neck=(74, 106), hip=(72, 119), head=(7, 5), flap=-2, far_leg=((62, 126), (52, 132)), near_leg=((90, 123), (91, 132)),
         near_arm=((64, 112), (58, 118)), hook=((58, 118), 194), behind=True, far_arm=((88, 115), (98, 120)), face="snarl"),
    # off the ground, hook high
    dict(neck=(80, 82), hip=(74, 96), head=(7, 4), flap=-1, drop=6, skirt=-3, far_leg=((60, 106), (52, 118)), near_leg=((92, 100), (84, 114)),
         near_arm=((68, 72), (70, 56)), hook=((70, 56), 232), behind=True, far_arm=((94, 90), (108, 84)), face="snarl"),
    dict(neck=(82, 76), hip=(74, 90), head=(6, 3), flap=1, drop=8, skirt=-5, far_leg=((58, 98), (50, 110)), near_leg=((94, 92), (90, 108)),
         near_arm=((64, 68), (62, 50)), hook=((62, 50), 208), behind=True, far_arm=((98, 82), (112, 74)), face="snarl"),
    dict(neck=(94, 96), hip=(82, 108), head=(8, 5), flap=-6, drop=-8, skirt=8, far_leg=((66, 112), (52, 122)), near_leg=((100, 118), (106, 130)),
         near_arm=((106, 98), (118, 100)), hook=((118, 100), 10), smear=(-135, 14), far_arm=((76, 104), (66, 96)), face="snarl"),
    dict(neck=(96, 108), hip=(82, 119), head=(8, 6), flap=-7, drop=-7, skirt=9, far_leg=((64, 122), (48, 132)), near_leg=((102, 124), (106, 132)),
         near_arm=((102, 114), (112, 109)), hook=((112, 108), 2), far_arm=((80, 116), (70, 110)), face="snarl", fx=True),
    dict(neck=(86, 106), hip=(77, 118), head=(7, 5), flap=-3, far_leg=((64, 124), (54, 132)), near_leg=((95, 123), (96, 132)),
         near_arm=((96, 118), (108, 119)), hook=((108, 119), -12), far_arm=((94, 114), (105, 123)), face="grin"),
]
ATTACK_MS = [80, 80, 120, 50, 170, 160]

HURT = [
    dict(neck=(72, 100), hip=(74, 114), head=(0, 2), flap=9, drop=-6, skirt=6, far_leg=((64, 122), (58, 132)), near_leg=((90, 117), (98, 128)),
         near_arm=((66, 110), (54, 100)), hook=((98, 116), -16), far_arm=((90, 96), (104, 88)), face="pain"),
    dict(neck=(67, 103), hip=(72, 116), head=(-1, 3), flap=12, drop=-4, skirt=8, far_leg=((60, 124), (52, 132)), near_leg=((88, 119), (97, 131)),
         near_arm=((58, 114), (46, 108)), hook=((102, 120), -8), far_arm=((86, 98), (100, 92)), face="pain"),
    dict(neck=(76, 105), hip=(73, 118), head=(5, 6), flap=3, drop=2, far_leg=((63, 125), (55, 132)), near_leg=((89, 122), (90, 132)),
         near_arm=((80, 119), (92, 122)), hook=((100, 120), -26), far_arm=((90, 114), (102, 121)), face="pain"),
]
HURT_MS = [90, 130, 150]


def sat(face, hook_ang):
    return dict(neck=(70, 112), hip=(72, 126), head=(-2, 4), flap=6, drop=6, far_leg=((88, 122), (102, 130)), near_leg=((92, 126), (110, 132)),
                near_arm=((60, 124), (60, 131)), hook=((116, 130), hook_ang), dropped=True, far_arm=((82, 122), (90, 128)), face=face)


def lying(settle):
    c = Canvas(W, H, MATS, OFF)
    y = 122 + (0 if settle else -4)
    hook(c, (118, 130), 0, flat=True)
    for far in (True, False):
        t = "shade" if far else "base"
        knee = (96, y + 3 - (0 if far else (1 if settle else 9)))
        foot = (112 - (0 if far else 6), y + (6 if far else 9))
        c.part("dark", caps=[((80, y + 3), 6, knee, 4)], tone=t)
        c.part("skin", caps=[(knee, 3.4, foot, 3)], tone=t)
        c.part("skin", polys=[[(foot[0] - 1, foot[1] - 10), (foot[0] + 4, foot[1] - 9), (foot[0] + 5, foot[1] + 2), (foot[0] + 1, foot[1] + 4), (foot[0] - 3, foot[1] + 2)]], tone=t)
    c.part("rag", polys=[[(58, y - 4), (80, y - 2), (83, y + 11), (60, y + 12)]], shade=[[(58, y + 5), (83, y + 5), (83, y + 12), (58, y + 12)]])
    c.part("hood", polys=[[(76, y - 3), (86, y - 3), (92, y + 4), (86, y + 5), (90, y + 12), (76, y + 12)]], shade=[[(76, y + 6), (90, y + 7), (76, y + 13)]])
    # the hood slid off behind him, his face turned up to the ceiling
    bag = [(50, y - 6), (38, y - 2), (26, y + 6), (8, y + 9), (22, y + 11), (18, y + 15), (40, y + 13), (60, y + 12), (62, y)]
    c.part("hood", polys=[bag], shade=[[(8, y + 9), (22, y + 11), (18, y + 15), (60, y + 12), (40, y + 8)]], light=[[(38, y - 2), (50, y - 6), (46, y - 2), (34, y + 2)]])
    c.stamp(FACE["dead"], (36, y - 17), FACE_KEY, rot=1)
    c.part("skin", polys=[[(46, y - 8), (36, y - 16), (20, y - 19 + (0 if settle else -5)), (32, y - 8), (44, y - 1)]], shade=[[(32, y - 8), (44, y - 1), (46, y - 5)]])
    c.part("ear", polys=[[(42, y - 9), (28, y - 16), (36, y - 7)]], sep=False)
    arm(c, (68, y + 3), (77, y + 2), (90, y - 1 + (0 if settle else -8)), False)
    return c.finish()


DEATH = [HURT[1], sat("pain", 2), sat("pain", 0), lambda: lying(False), lambda: lying(True)]
DEATH_MS = [120, 140, 200, 120, 900]

_fx = ATTACK[4]
_fx["fx"] = [_chips]
ANIMS = {"idle": (IDLE, IDLE_MS, True), "walk": (WALK, WALK_MS, True), "attack": (ATTACK, ATTACK_MS, False),
         "hurt": (HURT, HURT_MS, False), "death": (DEATH, DEATH_MS, False)}


def _draw(p):
    im = figure({k: v for k, v in p.items() if k != "fx"})
    return im


def frames(name):
    out = []
    for p in ANIMS[name][0]:
        if callable(p):
            out.append(p())
        elif p.get("fx"):
            im = figure(p)
            c = Canvas(W, H, MATS, OFF)
            for f in p["fx"]:
                f(c)
            im.alpha_composite(c.finish())
            out.append(im)
        else:
            out.append(figure(p))
    return out
