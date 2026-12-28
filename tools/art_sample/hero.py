"""The sample hero, a gravedigger. Original design. Facing right, ground at y=136 in a 192x152 cell."""
import math
from px import Canvas, rot, add, lerp

W, H, GROUND = 192, 152, 138
OFF = (8, 4)                                        # pose coordinates are written for a ground at y=134
MATS = {                 # base, shade, light, line
    "coat": ("2f7370", "1f4a55", "4fa392", "10242f"),
    "lining": ("7d3340", "55202f", "a54a4c", "260d18"),
    "hair": ("ddd5d2", "a596aa", "faf6ee", "4b3652"),
    "skin": ("f7c7a6", "cf8583", "ffe3c8", "5e2a3c"),
    "amber": ("e2902c", "a94a20", "ffcb5c", "4d1c16"),
    "cloth": ("40324a", "2a2035", "5d4a66", "140e1c"),
    "leather": ("58344a", "3a2136", "7e5068", "1a0c18"),
    "iron": ("8d98a8", "555c76", "d5dfe4", "1f1e30"),
    "rust": ("9d5b39", "6b352c", "c4824c", "2a1214"),
    "wood": ("8a5a39", "5b3628", "b07e4e", "26130f"),
    "eye": ("2a1626", "2a1626", "ffffff", "2a1626"),
}

# ------------------------------------------------------------------ hand-placed pixels
FACE_KEY = {"s": ("skin", "base"), "d": ("skin", "shade"), "h": ("skin", "light"), "o": ("skin", "line"),
            "K": ("eye", "base"), "w": ("eye", "light"), "a": ("amber", "base"), "A": ("amber", "shade"), "y": ("amber", "light")}
# Each face: 23 wide. The chin's point is at column 13 of the last row.
FACE = {
    "calm": """
.....ssssssssssss......
...ssssssssssssssss....
..dsssssssssssssssss...
..dssssssssssssssssss..
.ddssssssssssssssssss..
.ddsssssssssssssssssss.
.ddsKKsssssssssssKKsss.
.ddssKKKKKssssKKKKssss.
.ddsssssssKsssKssssss..
.ddssKKKKKKsssKKKKKss..
.ddsKKKKKKKKssKKKKKKs..
.ddssKwwAAAKssKwAAKss..
.ddssKwwAaAKssKwaAKss..
.ddsssKaaaKsssKaaaKss..
.dddssKyyaKssssKyaKss..
..ddsssKKKssssssKKsss..
..ddshhsssssssssoshh...
...ddsssssssssssssss...
....ddssssssoooosss....
......ddssssssssss.....
.........ddsssss.......
""",
    "shout": """
.....ssssssssssss......
...ssssssssssssssss....
..dsssssssssssssssss...
..dssssssssssssssssss..
.ddssssssssssssssssss..
.ddsKKsssssssssssKKsss.
.ddssKKKsssssssKKKssss.
.ddsssKKKKKsssKKKKssss.
.ddssKKKKKKKssKKKKKss..
.ddsKKKwwAAKssKKwAKKs..
.ddssKwwaaaKssKwaaKss..
.ddssKwAaaAKssKAaaKss..
.ddsssKyyaKsssKyyaKss..
.dddsssKKKssssssKKsss..
..ddssssssssssssssss...
..ddshhssssooooooshh...
...ddssssssoKKKKKoss...
....ddsssssoKddKKos....
......ddssssoooooo.....
.........ddsssss.......
""",
    "pain": """
.....ssssssssssss......
...ssssssssssssssss....
..dsssssssssssssssss...
..dssssssssssssssssss..
.ddssssssssssssssssss..
.ddsssssssssssssssssss.
.ddsssssKKsssssKKsssss.
.ddsssKKKssssssssKKsss.
.ddssssssssssssssssss..
.ddssKKsssssssssssKKs..
.ddsssKKKsssssssKKKss..
.ddssssssKKsssssKKsss..
.ddssssKKKsssssssKKss..
.ddssKKsssssssssssKKs..
.dddssssssssssssssss...
..ddsdsdsssssssssdsd...
..ddssssssoooooooss....
...ddsssssoKwKwKos.....
....ddsssssoooooss.....
......ddssssssssss.....
.........ddsssss.......
""",
    "shut": """
.....ssssssssssss......
...ssssssssssssssss....
..dsssssssssssssssss...
..dssssssssssssssssss..
.ddssssssssssssssssss..
.ddsssssssssssssssssss.
.ddsssssssssssssssssss.
.ddssKKKKKssssKKKKssss.
.ddssssssssssssssssss..
.ddssssssssssssssssss..
.ddssssssssssssssssss..
.ddssssssssssssssssss..
.ddssKsssssKsssKssKss..
.ddsssKKKKKsssssKKsss..
.dddssssssssssssssss...
..ddssssssssssssssss...
..ddssssssssssssssss...
...ddssssssssooosss....
....ddssssssssssss.....
......ddssssssssss.....
.........ddsssss.......
""",
}
HAND_KEY = {"s": ("skin", "base"), "d": ("skin", "shade"), "h": ("skin", "light"), "o": ("skin", "line")}
FIST = """
..oooo...
.ohhsso..
ohssosso.
osssosoo.
odsssssso
odssooso.
.oddddo..
..oooo...
"""
OPEN = """
.....oo..
..o.oso..
.osooso..
.ossosooo
.ossssosso
ohssssssso
odssssoo.
.oddddo..
..oooo...
"""


# ------------------------------------------------------------------ parts
def spade(c, grip, ang, length=40.0, smear=None):
    """grip: where the near hand holds the shaft. ang: direction toward the blade, degrees, 0 = right, 90 = down."""
    def at(u, v=0.0):
        return rot((grip[0] + u, grip[1] + v), ang, grip)
    end = length - 24
    if smear:
        a0, a1, r0, r1 = smear
        pts = [rot((grip[0] + r1, grip[1]), a0 + (a1 - a0) * i / 14, grip) for i in range(15)]
        pts += [rot((grip[0] + r0 + (r1 - r0) * (1 - i / 14) * 0.85, grip[1]), a0 + (a1 - a0) * i / 14, grip) for i in range(14, -1, -1)]
        c.part("hair", polys=[pts], tone="base", sep=False, light=[[pts[i] for i in range(6, 15)] + [pts[15], pts[20]]])
    c.part("wood", caps=[(at(-12), 2.0, at(end), 2.0)], light=[[at(-12, -2), at(end, -2), at(end, -1), at(-12, -1)]])
    c.part("leather", caps=[(at(-4), 2.6, at(5), 2.6)], lines=[[at(-1, -3), at(1, 3)], [at(3, -3), at(5, 3)]])
    c.part("iron", polys=[[at(-12, -3), at(-19, -8), at(-23, -6), at(-23, 6), at(-19, 8), at(-12, 3)]])      # D grip
    hole = c.mask([[at(-15, -2), at(-19, -4), at(-19, 4), at(-15, 2)]])
    c.rgb[hole] = c.col("iron", "line")
    c.part("iron", polys=[[at(end - 6, -3.5), at(end + 4, -3.5), at(end + 4, 3.5), at(end - 6, 3.5)]], shade=[[at(end - 6, 0), at(end + 4, 0), at(end + 4, 4), at(end - 6, 4)]])
    blade = [at(end + 2, -5), at(end + 5, -12), at(end + 20, -12), at(end + 31, -5), at(end + 35, 0), at(end + 31, 5), at(end + 20, 12), at(end + 5, 12), at(end + 2, 5)]
    c.part("iron", polys=[blade],
           shade=[[at(end + 2, 1), at(end + 36, 0), at(end + 20, 13), at(end + 2, 13)]],
           light=[[at(end + 6, -11), at(end + 19, -11), at(end + 33, -1), at(end + 29, -2), at(end + 18, -8), at(end + 6, -8)]])
    c.part("rust", polys=[[at(end + 4, -6), at(end + 10, -5), at(end + 8, -2), at(end + 13, 1), at(end + 7, 3), at(end + 4, 1)],
                          [at(end + 17, 5), at(end + 23, 6), at(end + 19, 10), at(end + 15, 9)]], sep=False)
    c.line("iron", [at(end + 6, 0), at(end + 26, 0)], "line")


def leg(c, hip, knee, foot, far, toe=1):
    t = "shade" if far else "base"
    c.part("cloth", caps=[(hip, 7.5, knee, 5.2)], tone=t)
    if not far:
        c.part("skin", caps=[(lerp(hip, knee, 0.55), 4.6, lerp(hip, knee, 0.86), 4.2)], sep=False,
               shade=[[lerp(hip, knee, 0.5), add(lerp(hip, knee, 0.55), (8, -1)), add(lerp(hip, knee, 0.68), (0, 1))]])
        c.line("cloth", [add(lerp(hip, knee, 0.55), (-5, -1)), add(lerp(hip, knee, 0.55), (5, -2))], "line", 2)
    ankle = lerp(knee, foot, 0.8)
    top = lerp(knee, foot, 0.12)
    c.part("leather", caps=[(top, 5.6, ankle, 4.6)], tone=t)
    fx, fy = foot
    c.part("leather", polys=[[(fx - 6, fy - 8), (fx + 3, fy - 8), (fx + 7 * toe, fy - 4), (fx + 12 * toe, fy - 2), (fx + 12 * toe, fy + 2), (fx - 6, fy + 2)]], tone=t, sep=False,
           shade=[[(fx - 7, fy), (fx + 13, fy), (fx + 13, fy + 3), (fx - 7, fy + 3)]],
           light=[] if far else [[(fx + 2, fy - 5), (fx + 7, fy - 3), (fx + 6, fy - 1), (fx + 2, fy - 3)]])
    c.part("iron", polys=[[add(top, (-7, -1)), add(top, (6, -2)), add(top, (7, 2)), add(top, (-6, 3))]], tone=t)      # cuff plate
    if not far:
        c.part("amber", polys=[[add(ankle, (-1, -3)), add(ankle, (3, -3)), add(ankle, (3, 1)), add(ankle, (-1, 1))]])


def sleeve(c, sh, el, wr, far, hand="fist", droop=(0, 0), hflip=False):
    """An oversized sleeve: narrow at the shoulder, a huge hanging bell at the wrist."""
    t = "shade" if far else "base"
    dx, dy = wr[0] - el[0], wr[1] - el[1]
    d = math.hypot(dx, dy) or 1.0
    u = (dx / d, dy / d)
    n = (-u[1], u[0])
    if n[1] < 0:
        n = (-n[0], -n[1])                      # n points to the lower side, where the cloth hangs
    top = (el[0] - n[0] * 5.5, el[1] - n[1] * 5.5)
    mouth_up = (wr[0] - n[0] * 8, wr[1] - n[1] * 8)
    mouth_dn = (wr[0] + n[0] * 11, wr[1] + n[1] * 11)
    tip = (wr[0] + n[0] * 10 - u[0] * 8 + droop[0], wr[1] + n[1] * 10 - u[1] * 8 + 17 + droop[1])
    low = (el[0] + n[0] * 9, el[1] + n[1] * 9 + 4)
    mouth_dn, tip, low = ((q[0], min(q[1], 135)) for q in (mouth_dn, tip, low))      # cloth pools on the floor
    c.part("coat", caps=[(sh, 5.5, el, 6.0)], tone=t)
    bell = [top, mouth_up, mouth_dn, lerp(mouth_dn, tip, 0.5), tip, lerp(tip, low, 0.45), low]
    c.part("coat", polys=[bell], tone=t, sep=False,
           shade=[[lerp(top, low, 0.62), lerp(mouth_up, mouth_dn, 0.6), mouth_dn, tip, low]],
           light=[] if far else [[top, mouth_up, lerp(mouth_up, mouth_dn, 0.14), lerp(top, low, 0.2)]],
           lines=[[lerp(el, low, 0.4), lerp(tip, mouth_dn, 0.45)]])
    c.part("coat", caps=[(sh, 5.0, lerp(sh, el, 0.6), 5.4)], tone=t, sep=False)
    # the lining shows inside the mouth of the sleeve
    inner = [(wr[0] - u[0] * 3 - n[0] * 4, wr[1] - u[1] * 3 - n[1] * 4), mouth_up, mouth_dn, (wr[0] + n[0] * 6 - u[0] * 4, wr[1] + n[1] * 6 - u[1] * 4)]
    c.part("lining", polys=[inner], tone=t)
    c.line("amber", [mouth_up, mouth_dn], "shade" if far else "base", 2)
    if hand:
        g = FIST if hand == "fist" else OPEN
        c.stamp(g, (wr[0] + u[0] * 4 - 4, wr[1] + u[1] * 4 - 4), HAND_KEY, flip=hflip)


def hair_back(c, o, sway, fly):
    """The mane: big separate clumps, each with one hard shadow and one lit streak."""
    ox, oy = o
    s, f = sway, fly

    def P(x, y, k=0.0, j=0.0):
        return (ox + x + s * k, oy + y + f * j)
    main = [P(6, -34), P(-6, -37), P(-15, -34), P(-21, -41, 0.4, 0.2), P(-23, -31), P(-35, -34, 1, 0.6), P(-30, -23), P(-46, -19, 1.6, 1),
            P(-33, -13, 0.6), P(-45, -2, 1.8, 1.2), P(-32, -2, 0.8), P(-41, 13, 2.2, 1.3), P(-28, 8, 1), P(-31, 24, 2.4, 1), P(-19, 12, 1), P(-17, 21, 1.6),
            P(-9, 5), P(-2, -2), P(14, -4), P(17, -22), P(13, -31)]
    c.part("hair", polys=[main],
           shade=[[P(-15, -18), P(-33, -13, 0.6), P(-45, -2, 1.8, 1.2), P(-32, -2, 0.8), P(-41, 13, 2.2, 1.3), P(-28, 8, 1), P(-31, 24, 2.4, 1), P(-19, 12, 1), P(-17, 21, 1.6), P(-9, 5), P(-2, -2), P(10, -4), P(0, -16)],
                  [P(-30, -23), P(-46, -19, 1.6, 1), P(-33, -13, 0.6), P(-24, -16)]],
           light=[[P(-19, -37, 0.3), P(-20, -30), P(-31, -31, 0.8, 0.4), P(-23, -27), P(-16, -31)],
                  [P(-27, -20), P(-42, -18, 1.4, 1), P(-30, -17)],
                  [P(-6, -35), P(-14, -32), P(-20, -26), P(-10, -28)]],
           lines=[[P(-30, -23), P(-20, -19)], [P(-33, -13, 0.6), P(-22, -12)], [P(-28, 8, 1), P(-19, 0)]])
    for a, b, t in (((-24, -25), (-12, -21), "shade"), ((-27, -12), (-15, -11), "light"), ((-31, 1), (-18, -7), "base"), ((-22, 8), (-12, -3), "base"), ((-36, -15), (-27, -14), "base"), ((-34, 6), (-27, 2), "light")):
        c.line("hair", [P(*a), P(*b)], t, 1)


def head(c, o, face, sway, fly):
    ox, oy = o                                   # o is the chin
    s = sway * 0.6

    def P(x, y, k=0.0):
        return (ox + x + s * k, oy + y)
    c.stamp(FACE[face], (ox - 9, oy - len(FACE[face].strip().split("\n")) + 1), FACE_KEY)
    bangs = [P(-12, -16), P(-14, -28), P(-8, -35), P(4, -38), P(1, -34), P(12, -33), P(17, -27), P(19, -15), P(21, -8, 1), P(15, -14),
             P(14, -18), P(12, -12), P(9, -19), P(6, -13, 0.5), P(3, -20), P(-1, -12, 0.5), P(-3, -20), P(-7, -14), P(-8, -20)]
    c.part("hair", polys=[bangs],
           shade=[[P(-12, -16), P(-13, -27), P(-7, -24), P(-8, -20)], [P(9, -19), P(14, -24), P(14, -18), P(12, -12)],
                  [P(-3, -20), P(4, -26), P(3, -20), P(-1, -12)], [P(16, -26), P(19, -15), P(21, -8), P(15, -14), P(13, -24)]],
           light=[[P(-7, -33), P(3, -37), P(-1, -33), P(-9, -28)], [P(2, -31), P(10, -32), P(14, -28), P(6, -29)]],
           )
    for pts in ([P(3, -37), P(-4, -29), P(-7, -17)], [P(5, -31), P(3, -22)], [P(10, -30), P(12, -23)]):
        c.line("hair", pts, "shade")
    # near side lock, in front of the cheek
    lock = [P(-11, -26), P(-5, -22), P(-6, -8), P(-3, 6, 1.6), P(-8, 2, 1), P(-10, 12, 2), P(-14, -2, 0.8), P(-15, -16)]
    c.part("hair", polys=[lock], shade=[[P(-9, -12), P(-6, -8), P(-3, 6, 1.6), P(-8, 2, 1), P(-10, 12, 2), P(-12, -2)]],
           light=[[P(-13, -20), P(-10, -23), P(-11, -15), P(-13, -13)]])
    c.line("hair", [P(1, -38), P(-2, -44), P(4, -47), P(9, -45)], "base", 2)          # the one stubborn strand
    c.line("hair", [P(2, -38), P(-1, -43), P(4, -45), P(8, -44)], "line", 1)
    c.part("iron", polys=[[P(-13, -26), P(-7, -28), P(-6, -23), P(-12, -21)]], shade=[[P(-13, -23), P(-6, -25), P(-6, -22), P(-12, -20)]])   # hair clasp


def figure(p):
    c = Canvas(W, H, MATS, OFF)
    neck, hip, sway = p["neck"], p["hip"], p.get("sway", 0.0)
    fly = p.get("fly", 0.0)
    chin = add(neck, p.get("head", (2, -1)))
    nx, ny = neck
    hx, hy = hip
    behind = p.get("spade_back", False)
    if behind and "spade" in p:
        spade(c, *p["spade"], smear=p.get("smear"))
    # back scarf tail
    tail = p.get("tail", 0.0)
    sc = [(nx - 5, ny - 1), (nx - 20, ny + 2 + tail * 0.4), (nx - 34, ny - 2 + tail), (nx - 45, ny + 3 + tail * 1.5), (nx - 36, ny + 5 + tail), (nx - 42, ny + 11 + tail * 1.4),
          (nx - 30, ny + 7 + tail * 0.8), (nx - 18, ny + 9 + tail * 0.4), (nx - 5, ny + 5)]
    c.part("amber", polys=[sc], shade=[[sc[4], sc[5], sc[6], sc[7], sc[8], (nx - 20, ny + 5 + tail * 0.4)]], light=[[sc[1], sc[2], sc[3], (nx - 32, ny + 1 + tail)]])
    hair_back(c, chin, sway, fly)
    # back coat tails
    k = p.get("skirt", 0.0)
    back = [(hx - 7, hy - 8), (hx - 14, hy + 2), (hx - 24 - k, hy + 16 - k * 0.3), (hx - 17 - k, hy + 14), (hx - 20 - k * 1.3, hy + 24 - k * 0.6), (hx - 10 - k * 0.6, hy + 17),
            (hx - 9 - k * 0.5, hy + 22), (hx - 2, hy + 8), (hx + 6, hy - 8)]
    back = [(x, min(y, 135)) for x, y in back]        # tails lie on the floor when she kneels
    c.part("coat", polys=[back], tone="shade")
    c.part("lining", polys=[[back[2], back[3], back[4], back[5], back[6], (hx - 4, hy + 8), (hx - 10, hy + 2), (hx - 16, hy + 8)]], sep=False,
           shade=[[back[4], back[5], back[6], (hx - 4, hy + 8), (hx - 12, hy + 14)]], light=[[back[2], back[3], (hx - 14, hy + 9)]])
    if "far_arm" in p:
        a = p["far_arm"]
        sleeve(c, (nx - 4, ny + 4), a[0], a[1], True, a[2] if len(a) > 2 else "fist", (-sway, 0))
    leg(c, (hx - 3, hy), p["far_leg"][0], p["far_leg"][1], True)
    leg(c, (hx + 3, hy + 1), p["near_leg"][0], p["near_leg"][1], False)
    # torso
    torso = [(nx - 9, ny + 1), (nx + 6, ny), (nx + 11, ny + 7), (nx + 8, ny + 14), (hx + 6, hy - 6), (hx + 9, hy + 1), (hx - 9, hy + 2), (hx - 7, hy - 7), (nx - 10, ny + 12)]
    c.part("coat", polys=[torso],
           shade=[[(nx - 10, ny + 2), (nx - 3, ny + 8), (nx - 2, ny + 16), (hx, hy - 6), (hx - 9, hy + 2), (nx - 11, ny + 12)], [(nx - 4, ny + 14), (nx + 9, ny + 12), (nx + 6, ny + 17), (nx - 2, ny + 17)]],
           light=[[(nx + 5, ny + 2), (nx + 10, ny + 7), (nx + 8, ny + 11), (nx + 5, ny + 8)]],
           lines=[[(nx + 3, ny + 3), (hx + 2, hy - 7)]])
    for i in (8, 14):
        c.part("amber", polys=[[(nx + 4 - i * 0.05, ny + i), (nx + 6, ny + i), (nx + 6, ny + i + 2), (nx + 4, ny + i + 2)]])
    # belt, pouch and the front flap
    c.part("leather", polys=[[(hx - 9, hy - 6), (hx + 8, hy - 8), (hx + 9, hy - 2), (hx - 9, hy)]], light=[[(hx - 8, hy - 5), (hx + 7, hy - 7), (hx + 7, hy - 6), (hx - 8, hy - 4)]])
    c.part("amber", polys=[[(hx + 1, hy - 8), (hx + 7, hy - 8), (hx + 7, hy - 1), (hx + 1, hy - 1)]], shade=[[(hx + 3, hy - 6), (hx + 5, hy - 6), (hx + 5, hy - 3), (hx + 3, hy - 3)]])
    front = [(hx - 2, hy - 1), (hx + 8, hy - 3), (hx + 8 - k * 0.3, hy + 6), (hx + 9 - k * 0.5, hy + 14), (hx + 4 - k * 0.4, hy + 11), (hx + 1 - k * 0.4, hy + 16), (hx - 4 - k * 0.3, hy + 9)]
    c.part("coat", polys=[front], shade=[[(hx - 2, hy - 1), (hx + 2, hy + 4), (hx + 1, hy + 17), (hx - 5, hy + 9)]],
           light=[[(hx + 6, hy - 2), (hx + 8, hy + 6), (hx + 8, hy + 11), (hx + 4, hy + 4)]])
    c.line("amber", [front[3], front[4], front[5], front[6]], "base", 2)
    side = [(hx - 9, hy - 1), (hx - 2, hy - 1), (hx - 5 - k * 0.3, hy + 9), (hx - 13 - k, hy + 17 - k * 0.3), (hx - 14 - k * 0.6, hy + 9)]
    c.part("coat", polys=[side], light=[[(hx - 9, hy), (hx - 6, hy), (hx - 13 - k * 0.7, hy + 12), (hx - 13 - k * 0.6, hy + 9)]])
    c.part("leather", ells=[(hx - 7, hy + 3, 4.5, 5)], shade=[[(hx - 12, hy + 4), (hx - 2, hy + 3), (hx - 2, hy + 9), (hx - 12, hy + 9)]])
    c.line("amber", [(hx - 9, hy + 1), (hx - 5, hy + 1)], "base", 2)
    raised = p.get("raised", False)
    a = p["near_arm"]
    near = (c, (nx + 2, ny + 6), a[0], a[1], False, a[2] if len(a) > 2 else "fist", (-sway * 1.5, 0))
    if raised:
        sleeve(*near)
    head(c, chin, p.get("face", "calm"), sway, fly)
    # scarf wrap sits over the chin
    wrap = [(nx - 9, ny - 2), (nx - 2, ny + 1), (nx + 6, ny + 1), (nx + 11, ny - 2), (nx + 12, ny + 3), (nx + 7, ny + 8), (nx - 2, ny + 8), (nx - 10, ny + 4)]
    c.part("amber", polys=[wrap], shade=[[(nx - 10, ny + 3), (nx - 1, ny + 5), (nx + 12, ny + 2), (nx + 7, ny + 9), (nx - 2, ny + 9)]],
           light=[[(nx + 3, ny + 1), (nx + 10, ny - 2), (nx + 11, ny), (nx + 6, ny + 3)]], lines=[[(nx - 6, ny + 2), (nx + 2, ny + 4), (nx + 9, ny + 2)]])
    if not behind and "spade" in p:
        spade(c, *p["spade"], smear=p.get("smear"))
    if not raised:
        sleeve(*near)
    for fx in p.get("fx", []):
        fx(c)
    return c.finish()


# ------------------------------------------------------------------ poses
def stance(bob=0, sway=0.0, **kw):
    """Feet apart, weight back, one hand resting on the planted spade."""
    p = dict(neck=(82, 75 + bob), hip=(78, 102 + bob), sway=sway, tail=sway, head=(2, -1),
             far_leg=((66, 117), (56, 132)), near_leg=((93, 112 + bob), (99, 132)),
             spade=((128, 86 + bob), 90), near_arm=((99, 100 + bob), (123, 89 + bob)),
             far_arm=((55, 89 + bob), (50, 103 + bob)), face="calm", skirt=sway)
    p.update(kw)
    return p


IDLE = [stance(0, 0.0), stance(1, 1.0), stance(2, 2.0), stance(1, 1.0, face="calm")]
IDLE_MS = [240, 170, 240, 170]


def walk_pose(i):
    # contact, down, pass, up, then the other leg
    near = [((97, 114), (112, 131)), ((91, 116), (97, 132)), ((82, 116), (80, 132)), ((76, 115), (59, 126)), ((87, 108), (68, 118)), ((99, 108), (98, 123))]
    far = near[3:] + near[:3]
    bob = [1, 3, 0, 1, 3, 0][i]
    swing = [4, 2, -1, -4, -2, 1][i]
    fl = far[i]
    nl = near[i]
    return dict(neck=(86, 76 + bob), hip=(80, 101 + bob), sway=[2, 3, 1, 2, 3, 1][i], tail=[-3, 0, 2, -3, 0, 2][i], fly=[-1, 1, 0, -1, 1, 0][i], skirt=[5, 3, 2, 5, 3, 2][i],
                near_leg=nl, far_leg=((fl[0][0] - 3, fl[0][1] - 1), (fl[1][0] - 3, fl[1][1] - 1)),
                spade=((80 + swing, 103 + bob), 157), spade_back=True, near_arm=((89, 94 + bob), (80 + swing, 103 + bob)),
                far_arm=((72 - swing, 89 + bob), (72 - swing * 3, 101 + bob - abs(swing)), "open"), head=(3, 0))


WALK = [walk_pose(i) for i in range(6)]
WALK_MS = [110] * 6


def _impact(c):
    """Dirt and sparks where the blade lands."""
    for x, y, r in ((150, 128, 5), (162, 131, 3), (140, 133, 4), (168, 123, 2), (156, 118, 2)):
        c.part("leather", polys=[[(x - r, y), (x, y - r), (x + r, y), (x, y + r)]], light=[[(x - r, y), (x, y - r), (x, y)]])
    for a, b in (((146, 124), (139, 112)), ((157, 122), (163, 109)), ((163, 129), (176, 126))):
        c.line("amber", [a, b], "light", 2)


ATTACK = [
    # gather: crouch, spade drawn back low
    dict(neck=(78, 80), hip=(78, 106), head=(3, 0), sway=-2, tail=-4, skirt=-2, far_leg=((64, 118), (56, 132)), near_leg=((94, 116), (99, 132)),
         spade=((68, 104), 176), spade_back=True, near_arm=((84, 98), (68, 104)), far_arm=((62, 92), (58, 100)), face="calm"),
    # wind up: overhead, back arched, on the toes
    dict(neck=(78, 73), hip=(80, 100), head=(1, 0), sway=-4, tail=-8, fly=-2, skirt=-4, far_leg=((68, 115), (60, 131)), near_leg=((92, 110), (94, 132)),
         spade=((80, 36), 193), spade_back=True, raised=True, near_arm=((101, 58), (84, 38)), far_arm=((60, 58), (74, 36)), face="calm"),
    # the held beat before it falls
    dict(neck=(75, 74), hip=(80, 100), head=(0, 0), sway=-5, tail=-10, fly=-3, skirt=-5, far_leg=((68, 115), (60, 131)), near_leg=((94, 108), (99, 130)),
         spade=((66, 40), 168), spade_back=True, raised=True, near_arm=((95, 60), (70, 42)), far_arm=((50, 62), (60, 38)), face="shout"),
    # the cut, with a smear
    dict(neck=(92, 79), hip=(84, 104), head=(3, 1), sway=7, tail=-13, fly=-4, skirt=9, far_leg=((68, 116), (52, 131)), near_leg=((104, 112), (108, 132)),
         spade=((116, 80), -8), smear=(-140, -8, 16, 50), near_arm=((106, 86), (117, 80)), far_arm=((104, 68), (114, 75)), face="shout"),
    # impact
    dict(neck=(98, 89), hip=(84, 110), head=(4, 2), sway=9, tail=-15, fly=-6, skirt=11, far_leg=((66, 120), (48, 131)), near_leg=((106, 116), (108, 132)),
         spade=((116, 108), 36), near_arm=((111, 99), (117, 108)), far_arm=((104, 92), (108, 101)), face="shout", fx=[_impact]),
    # recover
    dict(neck=(91, 83), hip=(81, 107), head=(3, 1), sway=4, tail=-6, fly=-1, skirt=5, far_leg=((66, 118), (54, 131)), near_leg=((101, 115), (105, 132)),
         spade=((112, 102), 38), near_arm=((105, 98), (112, 102)), far_arm=((82, 96), (92, 102)), face="calm"),
]
ATTACK_MS = [70, 90, 120, 50, 170, 180]          # the blade lands 330 ms in, when the game says a swing touches

HURT = [
    dict(neck=(72, 77), hip=(78, 103), head=(-2, 0), sway=8, tail=10, fly=3, skirt=7, far_leg=((66, 117), (58, 132)), near_leg=((94, 113), (102, 129)),
         spade=((112, 86), 68), near_arm=((92, 92), (110, 86)), far_arm=((56, 82), (50, 70), "open"), face="pain"),
    dict(neck=(68, 79), hip=(76, 105), head=(-3, 1), sway=10, tail=12, fly=4, skirt=9, far_leg=((64, 119), (54, 132)), near_leg=((91, 115), (100, 132)),
         spade=((108, 87), 72), near_arm=((88, 93), (106, 87)), far_arm=((52, 90), (44, 82), "open"), face="pain"),
    dict(neck=(76, 79), hip=(78, 104), head=(0, 1), sway=4, tail=4, fly=1, skirt=3, far_leg=((66, 118), (59, 132)), near_leg=((92, 115), (98, 132)),
         spade=((122, 82), 86), near_arm=((98, 93), (118, 82)), far_arm=((62, 92), (66, 103)), face="pain"),
]
HURT_MS = [90, 130, 160]


def lying(settle):
    """Flat on her back, head to the left, the spade fallen beside her. Its own small layout."""
    c = Canvas(W, H, MATS, OFF)
    y = 117 + (0 if settle else -3)
    # pooled hair
    mane = [(58, y - 9), (44, y - 13), (34, y - 8), (20, y - 12), (26, y - 2), (8, y + 2), (23, y + 5), (10, y + 13), (30, y + 11), (28, y + 16), (46, y + 12), (62, y + 12), (66, y - 4)]
    c.part("hair", polys=[mane], shade=[[(8, y + 2), (23, y + 5), (10, y + 13), (30, y + 11), (28, y + 16), (62, y + 12), (50, y + 4), (30, y + 3)]],
           light=[[(34, y - 7), (21, y - 11), (30, y - 3), (44, y - 7)]], lines=[[(26, y - 2), (44, y - 1)], [(23, y + 5), (40, y + 5)]])
    spade(c, (112, y - 34), 90 if settle else 74)
    c.part("leather", polys=[[(100, y - 4), (106, y - 10), (118, y - 10), (126, y - 4)]], light=[[(102, y - 5), (107, y - 9), (112, y - 9)]])
    # legs, the near knee still a little up while falling
    for far in (True, False):
        t = "shade" if far else "base"
        knee = (122, y + 2 - (0 if far else (2 if settle else 14)))
        foot = (146 - (0 if far else 4), y + (7 if far else 10))
        c.part("cloth", caps=[((102, y + 2), 7, knee, 5)], tone=t)
        c.part("leather", caps=[(knee, 5.6, foot, 4.6)], tone=t)
        c.part("leather", polys=[[(foot[0] - 2, foot[1] - 9), (foot[0] + 7, foot[1] - 6), (foot[0] + 8, foot[1] + 5), (foot[0] - 2, foot[1] + 5)]], tone=t)
        c.part("iron", polys=[[(knee[0] + 1, knee[1] - 6), (knee[0] + 5, knee[1] - 6), (knee[0] + 5, knee[1] + 6), (knee[0] + 1, knee[1] + 6)]], tone=t)
    torso = [(72, y - 7), (90, y - 6), (104, y - 5), (107, y + 11), (90, y + 12), (72, y + 11)]
    c.part("coat", polys=[torso], shade=[[(72, y + 4), (107, y + 5), (107, y + 12), (72, y + 12)]], light=[[(74, y - 6), (90, y - 5), (90, y - 3), (74, y - 4)]])
    tails = [(98, y - 5), (108, y - 7), (122, y + 6), (116, y + 8), (124, y + 15), (108, y + 13), (104, y + 16), (96, y + 9)]
    c.part("coat", polys=[tails], shade=[[(104, y + 8), (124, y + 15), (104, y + 16)]])
    c.line("amber", [tails[2], tails[3], tails[4], tails[5], tails[6]], "base", 2)
    c.part("leather", polys=[[(98, y - 6), (103, y - 6), (105, y + 12), (100, y + 12)]])
    # the standing face turned a quarter turn, so no pixel is resampled
    c.stamp(FACE["shut"], (52, y - 12), FACE_KEY, rot=1)
    bang = [(52, y - 13), (46, y - 8), (45, y + 6), (50, y + 14), (58, y + 12), (56, y + 6), (61, y + 4), (55, y), (62, y - 4), (56, y - 7), (60, y - 12)]
    c.part("hair", polys=[bang], shade=[[(45, y + 6), (50, y + 14), (58, y + 12), (52, y + 5)]], light=[[(52, y - 12), (47, y - 7), (50, y - 3), (54, y - 10)]])
    c.part("amber", polys=[[(70, y - 9), (78, y - 7), (79, y + 11), (70, y + 13), (68, y + 2)]], shade=[[(68, y + 3), (79, y + 4), (79, y + 14), (68, y + 14)]])
    c.part("amber", polys=[[(72, y + 9), (64, y + 16), (50, y + 17), (56, y + 13), (46, y + 12), (66, y + 8)]])
    sleeve(c, (80, y + 1), (89, y + 3), (100, y + 1 + (0 if settle else -6)), False, "open", (0, -9))
    return c.finish()


DEATH = [
    HURT[1],
    # buckling
    dict(neck=(74, 93), hip=(78, 116), head=(1, 3), sway=3, tail=2, fly=2, skirt=-6, far_leg=((66, 126), (54, 132)), near_leg=((94, 118), (92, 132)),
         spade=((116, 86), 80), near_arm=((92, 102), (112, 88)), far_arm=((62, 108), (64, 124), "open"), face="pain"),
    # on the knees, head down, the spade let go
    dict(neck=(84, 105), hip=(74, 122), head=(5, 5), sway=0, tail=-1, skirt=-9, far_leg=((74, 132), (48, 130)), near_leg=((96, 132), (66, 133)),
         spade=((126, 83), 88), spade_back=True, near_arm=((98, 118), (104, 130), "open"), far_arm=((74, 120), (74, 130), "open"), face="shut"),
    lambda: lying(False),
    lambda: lying(True),
]
DEATH_MS = [120, 150, 260, 130, 900]

ANIMS = {"idle": (IDLE, IDLE_MS, True), "walk": (WALK, WALK_MS, True), "attack": (ATTACK, ATTACK_MS, False),
         "hurt": (HURT, HURT_MS, False), "death": (DEATH, DEATH_MS, False)}


def frames(name):
    return [p() if callable(p) else figure(p) for p in ANIMS[name][0]]
