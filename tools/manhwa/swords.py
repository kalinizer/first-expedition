from body import *


def head_at(p, x, y, rot, wind, back, mouth=0, s=.35, iris='9a8f86'):
    """The neck joint sits at (x, y). Lines are thickened because the head is drawn small."""
    p.push(x, y, rot, s); p.push(0, -430)
    lw, p.lw = p.lw, p.lw * 1.35
    if back:
        hair_male_back(p, wind=wind); neck_male(p)
    else:
        head_male(p, mouth=mouth, iris=iris); hair_male_front(p, wind=wind)
    p.lw = lw
    p.pop(); p.pop()


def torso(p, x, y, rot, wind=0):
    """Origin at the pit of the neck. Vest, harness, coat fronts, collar."""
    C = COAT
    p.push(x, y, rot)
    # back of the coat, then the vest in the opening
    p.part([(-96, 6), (-40, -22), (40, -22), (92, 4), (84, 120), (66, 215), (70, 300, 1), (-64, 300, 1), (-66, 215), (-92, 120)], C['base'], shadow=C['shade'], line=3)
    p.part([(-34, -14, 1), (44, -14, 1), (58, 60), (54, 180), (58, 300, 1), (-34, 300, 1), (-30, 180), (-44, 60)], '61392e', shadow='3b2224', line=2.2,
           shade=[[(16, -20), (70, -20), (70, 310), (26, 310), (34, 200), (14, 100)], [(-50, 200), (0, 216), (60, 196), (60, 224), (0, 236), (-50, 224)]],
           light=[[(-30, 24), (-6, 34), (2, 80), (-26, 74)]], lit='8d5b3d')
    for yy in (66, 92, 118, 144, 170):
        p.stroke([(-14, yy), (8, yy + 7), (30, yy)], 3.4, 'b79a6c', taper=(.8, .8)); p.stroke([(-14, yy + 3), (8, yy + 10), (30, yy + 3)], 1.4, '1b1216')
    # harness
    p.part([(-86, 40, 1), (-70, 28, 1), (64, 186, 1), (56, 204, 1)], LEA['base'], shade=[[(-86, 46), (60, 200), (56, 210), (-90, 50)]], shadow=LEA['shade'], line=2.4)
    p.part([(-20, 96, 1), (4, 88, 1), (16, 112, 1), (-8, 122, 1)], STEEL['base'], line=2.2, shade=[[(0, 90), (20, 110), (-6, 124), (4, 108)]], shadow=STEEL['shade'])
    # open neck, over the end of the throat
    p.part([(-32, -30, 1), (-30, 6), (6, 60, 1), (42, 6), (44, -30, 1)], SKIN['base'], shade=[[(-40, -40), (50, -40), (44, 4), (22, 0), (8, -10), (-6, -12), (-40, -20)], [(20, 10), (40, 0), (10, 60), (6, 40)]], shadow=SKIN['shade'], line=0)
    p.stroke([(-34, -4), (-14, 4), (2, 12)], 2, SKIN['line'], .8); p.stroke([(40, -4), (22, 5), (10, 12)], 2, SKIN['line'], .8)
    p.stroke([(-31, 2), (6, 60)], 2.6, taper=(1, 1)); p.stroke([(42, 2), (6, 60)], 2.6, taper=(1, 1))
    # coat fronts with lapels
    near = [(-98, 8, 1), (-56, -20), (-34, -18, 1), (-46, 60), (-34, 150), (-30, 228), (-34, 300, 1), (-76, 300, 1), (-72, 220), (-96, 120)]
    far = [(92, 4, 1), (62, -18), (44, -18, 1), (62, 60), (54, 150), (54, 230), (60, 300, 1), (78, 300, 1), (74, 215), (90, 120)]
    p.part(near, C['base'], shadow=C['shade'], line=3, shade=[[(-52, 60), (-42, 150), (-34, 300), (-20, 300), (-28, 60)], [(-100, 100), (-74, 150), (-66, 224), (-80, 230), (-100, 150)], [(-90, 196), (-60, 214), (-36, 206), (-40, 226), (-64, 232)]],
           light=[[(-88, 30), (-72, 40), (-74, 100), (-84, 90)]], lit=C['lite'], rim=('7b9693', 1.2, 6, 1))
    p.part(far, C['base'], shadow=C['shade'], line=3, shade=[[(60, -10), (100, 10), (100, 310), (66, 310), (66, 200), (74, 100)]])
    p.part([(-60, -26, 1), (-36, -30), (-28, -12), (-44, 62, 1), (-84, 44, 1), (-70, 26, 1), (-88, 18)], mix(C['base'], 'ffffff', .07), shadow=C['shade'], shade=[[(-46, -26), (-28, -20), (-40, 64), (-52, 50)]], line=2.8)
    p.part([(66, -24, 1), (44, -28), (38, -12), (60, 60, 1), (86, 40, 1), (76, 24, 1), (88, 14)], mix(C['base'], '000000', .12), shadow=C['shade'], shade=[[(50, -26), (90, -20), (90, 50), (66, 54), (60, 10)]], line=2.8)
    p.stroke([(-34, -16), (-46, 60), (-34, 150), (-30, 228), (-34, 300)], 5, C['trim'], taper=(1, 1)); p.stroke([(46, -14), (62, 60), (54, 150), (54, 230), (60, 300)], 4, C['trim'], .8, taper=(1, 1))
    # belt
    p.part([(-78, 214, 1), (0, 226), (78, 212, 1), (78, 240, 1), (0, 256), (-76, 242, 1)], LEA['base'], shade=[[(-80, 238), (0, 246), (80, 232), (80, 262), (-80, 262)]], shadow=LEA['shade'], line=2.6, light=[[(-74, 219), (-10, 229), (-10, 233), (-74, 223)]], lit='8b6a52')
    p.part([(0, 220, 1), (30, 221, 1), (30, 256, 1), (0, 258, 1)], STEEL['base'], line=2.4, shade=[[(14, 218), (34, 218), (34, 262), (18, 262)]], shadow=STEEL['shade']); p.part([(8, 229, 1), (22, 229, 1), (22, 248, 1), (8, 250, 1)], '2a1c1c', line=0)
    p.part([(-66, 240, 1), (-34, 246, 1), (-36, 286), (-62, 284)], LEA['base'], shade=[[(-50, 240), (-30, 240), (-30, 290), (-46, 290)]], shadow=LEA['shade'], line=2.4); p.stroke([(-66, 256), (-50, 262), (-35, 258)], 2.4, '150d10')
    p.pop()


def pauldron(p, x, y, rot, s=1.0):
    p.push(x, y, rot, s)
    S = STEEL
    for k in (2, 1, 0):
        yy = k * 24
        p.part([(-52 + k * 4, 26 + yy), (-44 + k * 4, -10 + yy), (0, -36 + yy), (44 - k * 4, -14 + yy), (54 - k * 5, 24 + yy, 1), (0, 12 + yy)], S['base'], shadow=S['shade'], line=2.6,
               shade=[[(10, -40 + yy), (60, -20 + yy), (60, 30 + yy), (26, 20 + yy), (24, -6 + yy)], [(-56, 18 + yy), (0, 4 + yy), (56, 16 + yy), (56, 34 + yy), (-56, 34 + yy)]],
               light=[[(-38, -6 + yy), (-8, -27 + yy), (2, -25 + yy), (-26, 0 + yy)]], lit=S['lite'], rim=('bfe0ff', 1, 3, 2))
    p.pop()


def boot_leg(p, hip, knee, ankle, far=False, foot=0.0, plate=True):
    T = '383a4c' if not far else '252432'
    limb(p, hip, knee, 45, 32, T, folds=((.08, -.9, .5, .10), (.26, .9, -.3, .09), (.80, -.8, .7, .08), (.9, .9, -.2, .07)), shadow='17151f')
    k = A(knee, float); a = A(ankle, float); m = k * .74 + a * .26
    limb(p, tuple(k - (a - k) * .02), tuple(m + (a - k) * .1), 32, 28, T, folds=((.2, .9, -.6, .3),), shadow='17151f')
    L = mix(LEA['base'], '000000', .30 if far else .08)
    limb(p, tuple(m), ankle, 34, 21, L, folds=((.55, -.9, .6, .10), (.74, .9, -.6, .09), (.88, -.8, .8, .07)), shadow=LEA['shade'], bulge=.10)
    v = (a - m) / np.hypot(*(a - m)); n = A([v[1], -v[0]]); n = n if n[0] > 0 else -n
    D = np.hypot(*(a - m))
    q = lambda t, s: tuple(m + v * t + n * s)
    p.push(*ankle, foot); x, y = 0, 0
    p.part([(x - 24, y - 16, 1), (x + 18, y - 18, 1), (x + 30, y + 6), (x + 60, y + 22), (x + 84, y + 36), (x + 82, y + 43, 1), (x + 16, y + 43, 1), (x + 8, y + 37, 1), (x - 4, y + 37, 1), (x - 6, y + 46, 1), (x - 28, y + 46, 1), (x - 29, y + 14)], L, shadow=LEA['shade'], line=2.8,
           shade=[[(x - 30, y + 28), (x + 76, y + 33), (x + 76, y + 48), (x - 30, y + 48)], [(x + 6, y - 20), (x + 34, y + 10), (x + 20, y + 26), (x + 4, y + 10)]], light=[[(x + 20, y + 4), (x + 36, y + 12), (x + 58, y + 24), (x + 50, y + 26), (x + 26, y + 16)]], lit='8d5b3d')
    p.part([(x - 28, y + 4, 1), (x + 28, y + 2, 1), (x + 34, y + 14, 1), (x - 29, y + 18, 1)], mix(L, '000000', .3), line=2, shade=[[(x + 6, y - 2), (x + 40, y - 2), (x + 40, y + 20), (x + 8, y + 20)]], shadow='160d10')
    p.part([(x - 4, y + 1, 1), (x + 10, y + 1, 1), (x + 10, y + 17, 1), (x - 4, y + 17, 1)], STEEL['base'], line=2)
    p.stroke([(x + 14, y + 42), (x + 50, y + 43), (x + 84, y + 41)], 5, '100b10', taper=(1, .8)); p.pop()
    if plate:                                           # shin guard, strapped on
        S = STEEL
        p.part([(*q(-2, -14), 1), q(-14, 8), (*q(0, 32), 1), q(D * .45, 27), (*q(D * .84, 14), 1), q(D * .7, -6), q(D * .3, -14)], S['base'], shadow=S['shade'], line=2.6,
               shade=[[q(-20, 14), q(D * .3, 12), q(D * .9, 6), q(D * .9, 40), q(-20, 44)]], light=[[q(10, -6), q(D * .4, -4), q(D * .4, 0), q(10, 0)]], lit=S['lite'], rim=('bfe0ff', 1, 3, 0))
        for t in (.30, .62):
            p.part([(*q(D * t, -36), 1), (*q(D * t + 3, 34), 1), (*q(D * t + 14, 32), 1), (*q(D * t + 11, -34), 1)], LEA['base'], shade=[[q(D * t - 2, 6), q(D * t, 40), q(D * t + 18, 40), q(D * t + 14, 6)]], shadow=LEA['shade'], line=2)
        kx, ky = tuple(k + (a - k) * .02)
        p.part([(kx - 26, ky - 20), (kx + 2, ky - 34), (kx + 30, ky - 18), (kx + 32, ky + 12), (kx + 4, ky + 30, 1), (kx - 24, ky + 12)], S['base'], shadow=S['shade'], line=2.6, shade=[[(kx + 6, ky - 40), (kx + 40, ky - 20), (kx + 40, ky + 30), (kx + 6, ky + 34)]],
               light=[[(kx - 18, ky - 14), (kx, ky - 26), (kx, ky - 18), (kx - 14, ky - 6)]], lit=S['lite'])


def scarf(p, pts, col='86282f', w=34, seed=3):
    """A long torn cloth in the wind: pts is its spine."""
    P, T = sample(curve(pts, False), 6)
    n = len(P); t = np.linspace(0, 1, n); N = np.stack([T[:, 1], -T[:, 0]], 1)
    W = w * (.55 + .9 * t ** .8) * (1 + .18 * np.sin(t * 9))
    a, b = P + N * W[:, None] / 2, P - N * W[:, None] / 2
    R = np.random.default_rng(seed)
    end = [P[-1] + T[-1] * r + N[-1] * o * W[-1] for r, o in ((34, .3), (4, .12), (52, -.05), (10, -.25), (30, -.42))]
    q = skia.Path(); q.addPoly([skia.Point(*map(float, v)) for v in np.concatenate([a, end, b[::-1]])], True)
    d = '521a28'
    def fold(p):
        for o in (-.28, .02, .30):
            i0, i1 = int(n * R.uniform(.05, .3)), int(n * R.uniform(.75, .98))
            L = P[i0:i1:4] + N[i0:i1:4] * (W[i0:i1:4] * o)[:, None]
            p.stroke([tuple(v) for v in L], w * .34, d, .9, taper=(0, .3), peak=.6)
            p.stroke([tuple(v + N[0] * 3) for v in L], 2.2, '14080e', .9)
    p.part(q, col, inner=fold, line=2.6, soft=[([tuple(v) for v in a[::8]] + [tuple(v) for v in P[::8][::-1]], mix(col, 'ffffff', .4), .22, 6)])


def slash(p, cx, cy, r, a0, a1, thick, col='7cc4ff', tilt=.42, rot=-12, core='f3fbff'):
    """A crescent of light along an ellipse, from a0 to a1 degrees, sharpest at both ends."""
    p.push(cx, cy, rot)
    def cres(k, r_):
        t = np.linspace(0, 1, 90); a = np.radians(a0 + (a1 - a0) * t)
        o = np.stack([np.cos(a) * r_, np.sin(a) * r_ * tilt], 1)
        w = thick * k * np.sin(np.clip(t, 0, 1) ** 1.7 * math.pi) ** .9
        i = np.stack([np.cos(a) * (r_ - w), np.sin(a) * (r_ - w) * tilt], 1)
        return _q(o, i)
    def _q(o, i):
        q = skia.Path(); q.addPoly([skia.Point(*map(float, v)) for v in np.concatenate([o, i[::-1]])], True); return q
    P = skia.BlendMode.kPlus
    p.c.drawPath(cres(1.5, r * 1.02), p.paint(col, .40, blur=30, mode=P)); p.c.drawPath(cres(1.1, r), p.paint(mix(col, '1d4fd0', .35), .55, blur=8, mode=P))
    p.c.drawPath(cres(.62, r * 1.0), p.paint(col, .9, blur=1.5)); p.c.drawPath(cres(.30, r * .997), p.paint(core))
    R = np.random.default_rng(8)
    for _ in range(16):
        s = R.uniform(.72, 1.12); b0 = R.uniform(.1, .75); t = np.linspace(b0, b0 + R.uniform(.1, .25), 12); a = np.radians(a0 + (a1 - a0) * t)
        p.stroke([(float(math.cos(x) * r * s), float(math.sin(x) * r * s * tilt)) for x in a], R.uniform(1.5, 5), core if R.random() < .5 else col, .8)
    p.pop()


def swordsman_stand():
    p = Pen(1000, 1160, 1.0)
    C = COAT
    w = 46
    p.push(0, 24)
    scarf(p, [(470, 262), (380, 300), (300, 270), (196, 330), (96, 300)], w=40)
    # coat, inside and tails behind the legs, blown to the left
    cloth_panel(p, [(420, 470, 1), (580, 470, 1), (620, 640), (636, 830), (600, 930, 1), (566, 896, 1), (520, 946, 1), (470, 898, 1), (398, 950, 1), (330, 896, 1), (246, 930, 1), (300, 720)], C['lining'],
                [((470, 520), (400, 940), 54), ((520, 520), (520, 940), 46), ((560, 520), (590, 920), 30), ((440, 540), (300, 910), 40)], '2d1118', seed=5)
    head_at(p, 508, 258, -3, w, True)
    boot_leg(p, (548, 536), (586, 762), (612, 1000), True)
    boot_leg(p, (456, 540), (430, 774), (420, 1004))
    # far arm, hand resting on the hip
    limb(p, (592, 296), (646, 404), 38, 29, mix(C['base'], '000000', .15), folds=((.2, .9, -.4, .12), (.62, -.9, .6, .12), (.8, .9, -.4, .1)), shadow=C['shade'])
    torso(p, 500, 258, -2.5)
    limb(p, (650, 398), (586, 486), 30, 22, mix(C['base'], '000000', .1), folds=((.02, -.9, .8, .16), (.3, .9, -.5, .12)), shadow=C['shade'])
    limb(p, (624, 436), (588, 484), 27, 22, STEEL['base'], shadow=STEEL['shade'], bulge=.02)
    fist(p, 574, 498, 58, .9)
    cloth_panel(p, [(420, 494, 1), (476, 504, 1), (470, 640), (430, 790), (372, 962, 1), (330, 918, 1), (286, 960, 1), (236, 890, 1), (170, 908, 1), (268, 760), (360, 610)], C['base'],
                [((446, 510), (350, 950), 44), ((424, 520), (268, 948), 36), ((404, 560), (206, 910), 30), ((462, 520), (420, 800), 18)], C['shade'], lite=C['lite'], rim=('9cc3e6', 1.4, 5, 0),
                hem=[(476, 504), (470, 640), (430, 790), (372, 962)], seed=11)
    cloth_panel(p, [(536, 502, 1), (580, 492, 1), (622, 610), (646, 760), (650, 916, 1), (622, 890, 1), (592, 934, 1), (562, 900, 1), (564, 770), (556, 640)], mix(C['base'], '000000', .1),
                [((560, 506), (584, 930), 30), ((574, 506), (634, 916), 26)], C['shade'], hem=[(538, 502), (556, 640), (564, 770), (562, 900)], seed=9)
    sword(p, 322, 552, 206, 500, power=.55)
    limb(p, (404, 298), (356, 420), 43, 32, C['base'], folds=((.14, -.9, .5, .12), (.42, .9, -.2, .12), (.66, -.9, .5, .1), (.84, .9, -.6, .1)), shadow=C['shade'], rim=('9cc3e6', 1.4, 5, 0))
    limb(p, (358, 412), (328, 528), 32, 24, C['base'], folds=((.02, .9, -.8, .14), (.2, -.9, .6, .12)), shadow=C['shade'], rim=('9cc3e6', 1.2, 4, 0))
    bracer(p, (348, 456), (330, 526))
    fist(p, 322, 552, 20, .96)
    pauldron(p, 398, 288, -16, .98)
    head_at(p, 508, 258, -3, w, False)
    p.pop()
    return p


def bracer(p, a, b, r0=29, r1=24):
    limb(p, a, b, r0, r1, STEEL['base'], shadow=STEEL['shade'], bulge=.04, rim=('bfe0ff', 1, 3, 1))
    a, b = A(a, float), A(b, float); v = b - a; n = A([v[1], -v[0]]) / np.hypot(*v)
    for t in (.1, .5, .9):
        c = a + v * t; r = r0 + (r1 - r0) * t
        p.stroke([tuple(c - n * r), tuple(c + v / np.hypot(*v) * 5), tuple(c + n * r)], 3, '2a2c3c', taper=(1, 1))


def swordsman_attack():
    p = Pen(1560, 1160, 1.0)
    C = COAT
    w = 150
    scarf(p, [(740, 400), (620, 380), (500, 440), (360, 380), (190, 430)], w=44)
    slash(p, 800, 520, 640, -205, 18, 130)
    cloth_panel(p, [(560, 590, 1), (690, 650, 1), (640, 800), (520, 900), (430, 1000, 1), (392, 926, 1), (300, 968, 1), (282, 880, 1), (150, 880, 1), (176, 800, 1), (96, 760, 1), (300, 700)], C['lining'],
                [((620, 660), (420, 980), 60), ((590, 640), (300, 940), 60), ((570, 620), (170, 850), 50)], '2d1118', seed=5)
    head_at(p, 776, 404, 12, w, True)
    boot_leg(p, (585, 650), (452, 836), (262, 964), foot=38)
    boot_leg(p, (660, 668), (872, 762), (858, 1006), True)
    limb(p, (828, 470), (930, 552), 36, 29, mix(C['base'], '000000', .15), folds=((.2, .9, -.4, .12), (.62, -.9, .6, .12)), shadow=C['shade'])
    limb(p, (926, 548), (1006, 486), 29, 22, mix(C['base'], '000000', .1), folds=((.1, .9, -.4, .14),), shadow=C['shade'])
    torso(p, 768, 402, 34)
    cloth_panel(p, [(552, 570, 1), (606, 610, 1), (560, 740), (470, 830), (330, 906, 1), (318, 838, 1), (214, 862, 1), (222, 780, 1), (110, 776, 1), (300, 690), (440, 630)], C['base'],
                [((580, 610), (330, 880), 52), ((566, 600), (230, 830), 44), ((556, 590), (140, 780), 34)], C['shade'], lite=C['lite'], rim=('9cc3e6', 1.4, 0, 6), hem=[(606, 610), (560, 740), (470, 830), (330, 906)], seed=11)
    cloth_panel(p, [(664, 640, 1), (706, 660, 1), (760, 740), (742, 850), (690, 930, 1), (672, 872, 1), (610, 912, 1), (640, 780)], mix(C['base'], '000000', .1),
                [((684, 660), (650, 900), 34), ((698, 670), (708, 900), 26)], C['shade'], hem=[(664, 640), (640, 780), (610, 912)], seed=9)
    sword(p, 1030, 470, 84, 520, power=1.0)
    fist(p, 994, 476, 84, .92)
    limb(p, (676, 386), (838, 420), 44, 33, C['base'], folds=((.14, -.9, .5, .12), (.42, .9, -.2, .12), (.66, -.9, .5, .1), (.84, .9, -.6, .1)), shadow=C['shade'], rim=('bfe0ff', 1.4, 0, 6))
    limb(p, (832, 420), (1008, 464), 33, 24, C['base'], folds=((.02, .9, -.8, .14), (.2, -.9, .6, .12)), shadow=C['shade'], rim=('bfe0ff', 1.2, 0, 5))
    bracer(p, (900, 438), (1004, 462))
    fist(p, 1036, 470, 84, 1.0)
    pauldron(p, 668, 374, 18, 1.0)
    head_at(p, 776, 404, 12, w, False, mouth=1)
    return p


if __name__ == '__main__':
    for n, f in (('stand', swordsman_stand), ('attack', swordsman_attack)):
        p = f(); im = p.image(); im.save('/tmp/sw_%s.png' % n, skia.kPNG)
        q = Pen(im.width(), im.height(), 1, '3f4550'); q.c.drawImage(im, 0, 0); q.save('/tmp/sw_%s_bg.png' % n)
