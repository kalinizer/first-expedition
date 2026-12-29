"""Goblins. Creatures, not small men: a hump, a low slung head with a jaw too big for it, ears like torn leaves, arms to the knees and
hands like rakes. Same skeleton as people with build=rig.GOBLIN. The rest of the family is in sets/goblins.py and is built from these pieces."""
from parts import *
from pix import UNIT
from held import WEAPONS
import rig

G = M.skin        # the palette row makes it green
BONE = M.under


def mid(a, b, t):
    return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t


def turn(a, b):
    """The angle that lays a drawing's own y along a to b."""
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) - 90


def stance(s):
    """On guard a goblin keeps the weapon low, so that it never hides the face. It depends on the angle alone, because the bake stores
    a weapon once for every angle."""
    if not s.back and round(s.wa / 9) * 9 == 45 and not s.two and not getattr(s, 'low', False):
        s.low = True
        s.near_hand = (s.near_hand[0] - 46, s.near_hand[1] + 84); s.wa = 78; s.near_elbow = rig.two_bones(s.near_sh, s.near_hand, 176, 161, 1)
        s.far_hand = (s.far_hand[0] + 74, s.far_hand[1] + 40); s.far_elbow = rig.two_bones(s.far_sh, s.far_hand, 176, 161, 1)
    return s


def claw(p, at, rot, far=False, grip=False, s=1.0):
    """A hand like a rake: knuckles that stand out, long fingers, nails of bone."""
    d, c, l = tone('skin', far); n = BONE[3 if far else 4]
    p.push(at[0], at[1], rot, s)
    if grip:
        p.part([(-24, -26), (12, -30), (30, -8), (28, 18), (6, 30), (-22, 22)], c, shadow=d, line=2.4, shade=[[(-28, 8), (34, 4), (34, 36), (-28, 36)]], light=[[(-20, -22), (8, -26), (10, -16), (-18, -12)]], lit=l)
        for y in (-18, -1, 16):
            p.part([(0, y - 8), (24, y - 9), (34, y), (24, y + 7), (0, y + 7)], c, shadow=d, line=2.4, light=[[(8, y - 8), (24, y - 8), (26, y - 2), (8, y - 2)]], lit=l)
            p.part([(28, y - 6, 1), (48, y + 5, 1), (28, y + 6, 1)], n, line=0)
    else:
        p.part([(-24, -24), (18, -28), (30, 4), (16, 26), (-16, 28), (-28, 8)], c, shadow=d, line=2.4, shade=[[(8, -28), (36, -24), (34, 34), (8, 34)]])
        for x, r, L in ((-19, 24, 44), (-5, 6, 52), (10, -12, 46), (24, -50, 26)):
            p.push(x, 14, r)
            p.part([(-9, -4), (9, -4), (10, L * .4), (6, L), (-6, L), (-7, L * .4)], c, shadow=d, line=2.2, shade=[[(2, -6), (14, -6), (12, L), (3, L)]])
            p.part([(-7, L - 6, 1), (8, L - 6, 1), (-2, L + 24, 1)], n, line=0); p.pop()
        for x, y in ((-14, 14), (2, 16), (15, 10)):
            p.part([(x - 6, y - 7), (x + 5, y - 7), (x + 5, y + 2), (x - 6, y + 2)], l, line=0)
    p.pop()


def raw_foot(p, a, rot, far, s=1.0):
    d, c, l = tone('skin', far); p.push(a[0], a[1], rot, s, 1)
    p.part([(-20, -24, 1), (18, -22, 1), (36, 0), (66, 16), (80, 43, 1), (-30, 43, 1), (-40, 24), (-28, 2)], c, shadow=d, line=2.8, shade=[[(-44, 28), (78, 32), (84, 50), (-44, 50)]], light=[[(16, -8), (36, 4), (58, 18), (30, 16)]], lit=l)
    for x in (40, 60, 80):
        p.part([(x - 12, 16), (x + 4, 18), (x + 6, 43, 1), (x - 14, 43, 1)], c, shadow=d, line=2.4)
        p.part([(x - 2, 28, 1), (x + 20, 43, 1), (x - 4, 43, 1)], BONE[3 if far else 4], line=0)
    p.pop()


def leg_raw(p, s, far, r=(46, 27, 30, 15), wrap=None):
    """Bandy legs: a heavy thigh, a knob of a knee, a shin like a stick."""
    h, k, a = (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot)
    d, c, l = tone('skin', far)
    limb(p, h, k, r[0], r[1], 'skin', far, bulge=.12); limb(p, k, a, r[2], r[3], 'skin', far, bulge=.16)
    x, y = k; p.part([(x - 22, y - 16), (x + 8, y - 26), (x + 30, y - 6), (x + 24, y + 18), (x - 6, y + 24), (x - 24, y + 8)], c, shadow=d, line=2, shade=[[(x + 2, y - 2), (x + 40, y - 14), (x + 40, y + 34), (x - 24, y + 34), (x - 20, y + 8)]], light=[[(x - 10, y - 14), (x + 8, y - 20), (x + 16, y - 10), (x - 4, y - 4)]], lit=l)
    raw_foot(p, a, s.far_foot_rot if far else s.near_foot_rot, far)
    if wrap:
        bands(p, k, a, wrap, far, 25)


def bands(p, a, b, ts, far, w, ramp='under', step=3, thick=15):
    a, b = A(a), A(b); v = b - a; u = v / max(np.hypot(*v), 1); n = np.array([v[1], -v[0]]) / max(np.hypot(*v), 1)
    for i, t in enumerate(ts):
        c = a + v * t; o = u * (6 if i % 2 else -5)
        p.stroke([tuple(c - n * w + o), tuple(c + u * 5), tuple(c + n * w - o)], thick, M.__getattr__(ramp)[step - 1 if far else step], taper=(1, 1))


def arm_raw(p, s, far, r=(36, 24, 33, 17), hand=1.18):
    sh, e, h = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand); w = wrist(e, h); k = .9 if far else 1
    limb(p, sh, e, r[0] * k, r[1] * k, 'skin', far, bulge=.12, folds=((.55, -.9, .2, .12),))
    limb(p, e, w, r[2] * k, r[3] * k, 'skin', far, bulge=.22, folds=((.35, .9, -.2, .12),))
    d, c, l = tone('skin', far); x, y = e; q = turn(e, h)
    p.push(x, y, q); p.part([(-r[2] * k - 14, -12), (-10, -24), (10, -6), (-8, 16), (-r[2] * k - 4, 8)], c, shadow=d, line=2, light=[[(-r[2] * k - 8, -10), (-14, -18), (-8, -8), (-22, 0)]], lit=l); p.pop()       # the elbow is a spike of bone under skin
    return e, w


def trunk(p, s, w=1.0, belly=0.0, ribs=True):
    """Hump, ribs, a small hard belly. Drawn along the spine from the pit of the neck."""
    k = s.build['spine']; b = s.back
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(w, k)
    if b:
        p.part([(-104, 30), (-88, -34), (-20, -62), (48, -58), (102, -22), (108, 50), (84, 140), (60, 214), (64, 290), (-62, 290), (-64, 214), (-88, 130)], G[2], shadow=G[1], line=3, lit=G[3],
               shade=[[(30, -70), (120, -30), (120, 300), (22, 300), (34, 190), (60, 90), (50, 10)], [(-70, 200), (0, 230), (70, 200), (70, 300), (-70, 300)]],
               light=[[(-92, 24), (-74, -28), (-24, -50), (-14, -30), (-52, 10), (-66, 60)]])
        for y in (-40, 0, 42, 86, 130, 172, 212):                                        # the backbone stands out
            q = 1 - abs(y - 60) / 420
            p.part([(-15 * q, y), (0, y - 17 * q), (15 * q, y), (0, y + 15 * q)], G[3], line=2.2, line_col=G[1], shadow=G[1], shade=[[(2, y - 20), (22, y), (4, y + 20)]])
        for y in (86, 116, 146):
            p.stroke([(-20, y), (-46, y + 8), (-76, y - 2)], 9, G[1], taper=(.3, .3)); p.stroke([(20, y), (44, y + 8), (72, y - 4)], 9, G[0], taper=(.3, .3))
    else:
        g = belly
        p.part([(-122, 62), (-106, -10), (-54, -56), (10, -62), (70, -40), (98, 10), (92, 74), (62, 130), (76 + g, 186), (66 + g, 246), (50, 292), (-56, 292), (-66, 210), (-96, 140)], G[2], shadow=G[1], line=3, lit=G[3],
               shade=[[(40, -60), (112, -20), (112, 100), (70, 130), (44, 96), (54, 40), (28, 0)], [(-126, 110), (-60, 150), (-6, 152), (40, 134), (70, 140), (40, 172), (-20, 186), (-70, 230), (-130, 200)], [(50, 190), (100 + g, 170), (90 + g, 300), (0, 300), (52, 262)]],
               light=[[(-108, 40), (-96, -6), (-52, -42), (-6, -46), (-46, -10), (-76, 40)], [(-10, 206), (24, 190), (40, 204), (10, 236)]])
        if ribs:
            for i, y in enumerate((52, 82, 112)):
                p.stroke([(-34, y + 6), (0, y + 16), (34, y + 6), (54, y - 8)], 10, G[1], taper=(.3, .3)); p.stroke([(-24, y - 6), (0, y + 2), (22, y - 4)], 8, G[3], taper=(.2, .2))
            p.stroke([(-50, 6), (0, 16), (56, -6)], 10, G[1], taper=(.2, .2))
    p.pop()


def rags(p, s, x0, x1, length, spread, ramp, seed, tails=3, far=False, sway=1.0, leg=0.0, up=26):
    """Torn cloth from the belt. It hangs, and only the hem trails."""
    hx, hy = s.hip; R = np.random.default_rng(seed)
    fast = max(-14, min(30, s.lean - s.build['hunch'] * (1 if not s.back else .6)))
    drift = (-fast * 1.5 - s.wind * .45) * sway + leg * ((s.near_knee[0] + s.far_knee[0]) / 2 - hx) * .5
    y0, y1 = hy - up, min(hy - up + length, -14)
    a, b = hx + x0 + drift - spread * .5, hx + x1 + drift + spread * .5
    low = []
    for i in range(tails * 2 + 1):
        t = 1 - i / (tails * 2)
        low.append((a + (b - a) * t + R.uniform(-7, 7), y1 - (0 if i % 2 == 0 else R.uniform(24, 46)) - R.uniform(0, 22) - abs(drift) * .3 * (1 - t), 1))
    m = lambda u, v, t, o: (*mid(u, v, t), )[:1] + (mid(u, v, t)[1] + o,)
    pts = [(hx + x0, y0, 1), (hx + x1, y0, 1), m((hx + x1, y0), low[0], .5, 6)] + low + [m(low[-1], (hx + x0, y0), .5, 6)]
    folds = [((hx + x0 + (x1 - x0) * (.12 + .76 * t), y0 + 4), (a + (b - a) * (t + .08), y1 - 6), (b - a) / tails * .5) for t in [(i + .5) / tails for i in range(tails)]]
    return cloth(p, pts, ramp, folds, seed, far)


def cord(p, s, w=66, ramp='lea', trophies=(), back=False):
    """A rope belt with things hanging from it: 'skull', 'bag', 'tooth'."""
    k = s.build['spine']; x, y = s.hip; r = math.radians(s.lean); x += math.sin(r) * 26; y -= math.cos(r) * 26
    p.push(x, y, s.lean * .45); c = M.__getattr__(ramp)
    p.part([(-w, -14, 1), (0, -4), (w, -16, 1), (w, 8, 1), (0, 20), (-w, 12, 1)], c[2], shadow=c[1], line=2.4, shade=[[(-w, 6), (0, 12), (w, 0), (w, 24), (-w, 24)]], light=[[(-w, -10), (-8, 0), (-8, 6), (-w, -3)]], lit=c[3])
    for kind, tx in trophies:
        p.push(tx, 10, -s.lean * .45 - s.wind * .3)
        if kind == 'skull':
            p.part([(-20, 14), (-14, -4), (8, -6), (22, 8), (20, 24), (10, 30, 1), (8, 42, 1), (-10, 42, 1), (-12, 30, 1)], BONE[4], shadow=BONE[3], line=2.4, shade=[[(6, -10), (30, 4), (26, 46), (4, 46)]]); p.fill([(-13, 12, 1), (-3, 12, 1), (-3, 23, 1), (-13, 23, 1)], INK); p.fill([(5, 12, 1), (14, 12, 1), (14, 23, 1), (5, 23, 1)], INK)
        elif kind == 'bag':
            p.part([(-10, 0, 1), (10, 0, 1), (22, 26), (12, 46), (-14, 46), (-22, 24)], c[3], shadow=c[1], line=2.4, shade=[[(4, -4), (30, 10), (24, 54), (-10, 54), (8, 30)]])
        else:
            p.stroke([(0, 0), (0, 16)], 7, c[1], taper=(1, 1)); p.part([(-8, 12, 1), (9, 12, 1), (2, 44, 1)], BONE[4], line=0)
        p.pop()
    p.pop()


def raider(p, s):
    """The plain goblin: skin and bones, a rag, a strap of scrap."""
    stance(s); b = s.back
    rags(p, s, -46, 56, 150, 26, 'under', 21, 3, far=True, leg=.5)
    leg_raw(p, s, True); arm_raw(p, s, True); bands(p, s.far_elbow, s.far_hand, (.62, .74), True, 21)
    claw(p, s.far_hand, turn(s.far_elbow, s.far_hand), True, s=1.15)
    leg_raw(p, s, False, wrap=(.5, .64))
    trunk(p, s)
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(1, s.build['spine'])
    if not b:
        panel(p, [(-104, 10, 1), (-70, -26, 1), (78, 168, 1), (62, 206, 1)], 'lea', step=2, shade=[[(-104, 24), (60, 200), (50, 216), (-110, 34)]])
        for t in (.40, .66):                                                              # plates cut from somebody's shield
            x, y = -88 + 158 * t, -8 + 196 * t
            panel(p, [(x - 8, y - 26, 1), (x + 26, y - 2, 1), (x + 10, y + 32, 1), (x - 26, y + 8, 1)], 'steel', shade=[[(x + 4, y - 26), (x + 30, y), (x + 10, y + 36), (x + 4, y + 6)]], line=2.6)
    else:
        panel(p, [(96, 0, 1), (70, -34, 1), (-76, 168, 1), (-62, 206, 1)], 'lea', step=2)
    p.pop()
    rags(p, s, -60, 44 if not b else 58, 176 if not b else 190, 20, 'under', 24, 3, leg=.6)
    cord(p, s, trophies=(('skull', 14),) if not b else (('bag', -34),))
    arm_raw(p, s, False); bands(p, s.near_elbow, s.near_hand, (.56, .68, .80), False, 24)
    shoulder_bones(p, s)


def shoulder_bones(p, s, k=.95):
    x, y = s.near_sh; a = turn(s.near_sh, s.near_elbow)
    p.push(x - (6 if not s.back else -6), y - 6, max(-46, min(46, a * .5)), k)
    for px, h, q in ((-32, 40, -26), (-4, 60, -8), (26, 40, 14)):
        p.push(px, -16, q); p.part([(-12, 0, 1), (12, 0, 1), (2, -h, 1)], BONE[4], shadow=BONE[3], line=2.2, shade=[[(2, 6), (18, 6), (2, -h)]]); p.pop()
    panel(p, [(-56, 28), (-48, -10), (0, -34), (48, -12), (56, 26, 1), (30, 18), (0, 34, 1), (-26, 18)], 'lea', step=3, shade=[[(8, -40), (62, -16), (62, 40), (14, 40), (24, 8)]], light=[[(-40, -6), (-6, -26), (2, -18), (-28, 6)]])
    p.pop()


# ---------------------------------------------------------------- heads. One unit here is one game pixel, so what is drawn is what is seen.
def on_head(p, s, dx=0.0, dy=0.0):
    """Moves the pen to the middle of the skull. off_head() puts it back."""
    x, y = s.on_torso(66, -26) if not s.back else s.on_torso(30, -34)
    p.push(x, y, s.head * .9 + (4 if not s.back else 0), UNIT * 1.0); p.push(dx, dy)


def off_head(p):
    p.pop(); p.pop()


EAR = [(-6, -6), (-11, -13), (-18, -18), (-27, -23, 1), (-26, -16, 1), (-24, -16.4, 1), (-24.6, -11, 1), (-20, -6), (-14, -1), (-8, 1)]
FAR_EAR = [(7, -8), (13, -14), (22, -18, 1), (21, -11), (18, -6), (13, -3)]


def ears(p, s, near=True, far=True, ring=True, size=1.0):
    f = -s.wind / 24.0
    if far:
        p.part(FAR_EAR, G[1], shadow=G[0], shade=[[(10, -7), (14, -11), (20, -15), (18, -9), (14, -5)]], line=.3)
    if near:
        p.push(-6 * (1 - size), -1 * (1 - size), 0, size)
        e = [(x + f * max(0, -8 - x) * .06, y - f * max(0, -8 - x) * .07, *c) for x, y, *c in EAR]
        p.part(e, G[2], shadow=G[1], line=.32, lit=G[3], light=[[(-6, -7), (-11, -13.6), (-18, -18.6), (-27, -23.4), (-19, -16.6), (-12, -11)]])
        p.part([(-8, -3.4), (-12.6, -8.6), (-18.6, -13), (-24, -17.6, 1), (-22, -12), (-17, -6), (-11, -1.8)], M.accent[1], line=0, shade=[[(-8, -3), (-14, -8), (-24, -17), (-20, -14), (-12, -8.6), (-7, -4)]], shadow=G[0])
        if ring:
            p.part([(-21, -7, 1), (-18.8, -7, 1), (-18.8, -3, 1), (-21, -3, 1)], M.gold[3], line=0)
        p.pop()


def skull(p, s):
    p.part([(-11, 1), (-12, -5), (-9, -10), (-2, -13), (5, -12.4), (10, -9), (14, -5, 1), (12.6, -2), (16, .6), (19, 4.4), (17, 6.6), (12.6, 5.6), (13, 8), (15.4, 9.6, 1), (15, 13.4), (10, 16.4), (3, 16), (-4, 12.6), (-9, 7)], G[2], shadow=G[1], line=.34, lit=G[3],
           shade=[[(-14, 0), (-8, 2), (-4, 7), (2, 11), (9, 12.6), (16, 11.4), (16, 20), (-14, 20)], [(12.4, 3.4), (16, 3.6), (20, 4.4), (18, 8), (12, 8)], [(-12, -6), (-9, -7), (-8, -2), (-10, 2), (-14, 2)], [(0, -4), (8, -4.4), (9, 0), (5, 2.4), (0, 1)]],
           light=[[(-8, -9), (-2, -12), (5, -11.4), (9, -8.6), (3, -9), (-4, -8)], [(12.4, -.6), (15.6, 1.4), (17.4, 3.4), (14, 2.6)], [(-2, 3), (3, 3.4), (6, 5.4), (1, 5.4)]])


def box(p, x, y, w, h, col):
    p.fill([(x, y, 1), (x + w, y, 1), (x + w, y + h, 1), (x, y + h, 1)], col)


def eyes(p, s, glow=None):
    """Two coals under a shelf of bone."""
    g = glow or M.glow
    p.fill([(0, -5.4, 1), (8.4, -3.6, 1), (8.4, .4), (5, 1.4), (1, -.6)], G[0]); p.fill([(9.8, -3.4, 1), (13, -5, 1), (12.6, -.6), (10, 0)], G[0])
    p.fill([(-2, -7, 1), (3, -6.4), (9, -3.6, 1), (13.4, -6.6, 1), (13.8, -5), (9.4, -2, 1), (2, -4.8), (-2, -5.6, 1)], INK)
    if not s.blink:
        p.fill([(2, -3.6, 1), (7.8, -2.6, 1), (7, .4), (4, .2)], g[2]); box(p, 4.4, -2.6, 2.2, 2.2, g[4])
        p.fill([(10, -2.6, 1), (12.6, -3.4, 1), (12.4, -.4, 1), (10, -.2, 1)], g[2]); box(p, 10.6, -2.4, 1.2, 1.4, g[4])


def maw(p, s):
    W = BONE[4]
    if s.mouth:
        p.part([(-3, 6.6, 1), (5, 5.6), (13, 6.6, 1), (15, 9), (13.6, 14), (8, 15.4), (1, 13)], M.accent[0], line=.3, line_col=G[0], light=[[(2, 11), (8, 10.6), (13, 12.4), (8, 15)]], lit=M.accent[2])
        for x, w, h in ((0, 2, 2.4), (4, 2.2, 3.6), (8, 2, 2.4), (11, 2.2, 3.4)):
            p.fill([(x, 5.8, 1), (x + w, 5.8, 1), (x + w * .5, 6 + h, 1)], W)
        for x, y, h in ((1.4, 13.6, 5.4), (11.6, 14.6, 5.4)):
            p.fill([(x, y, 1), (x + 2.8, y, 1), (x + 1.2, y - h, 1)], W)
    else:
        p.stroke([(-6, 10), (-2, 8.2), (6, 8.4), (13.6, 7.6)], 1.5, G[0], taper=(.6, .8))
        for x, h in ((0, 4.6), (4.2, 2.4), (7.6, 2.4), (10.6, 4.8)):
            p.fill([(x, 9.6, 1), (x + 2.6, 9.6, 1), (x + 1.4, 9.4 - h, 1)], W)


def nape(p, s):
    """The skull from behind, ears spread, the end of the nose just showing on the far side."""
    f = -s.wind / 24.0
    p.part([(8, -3), (14, -10), (23, -15), (28, -16, 1), (25, -9), (20, -4), (12, 2)], G[1], shadow=G[0], line=.32, shade=[[(12, -4), (20, -11), (26, -15), (18, -5)]])
    p.part([(-10, 0), (-11, -7), (-6, -13), (2, -14.4), (9, -11), (12, -5), (12, 2), (14.6, 5), (12, 8), (7, 12), (-3, 12), (-9, 7)], G[2], shadow=G[1], line=.34, lit=G[3],
           shade=[[(5, -16), (14, -10), (16, 14), (2, 14), (6, 4), (7, -6)], [(-12, 4), (0, 8), (12, 6), (10, 16), (-10, 16)]], light=[[(-8, -6), (-4, -11), (2, -12.6), (0, -9), (-5, -5)]])
    e = [(-8, -5), (-12, -11), (-19, -17), (-27, -21, 1), (-25, -14, 1), (-23, -14.4, 1), (-23, -9, 1), (-17, -3), (-12, 1.4), (-9, 1)]
    p.part([(x + f * max(0, -8 - x) * .05, y, *c) for x, y, *c in e], G[2], shadow=G[1], line=.32, shade=[[(-9, 3), (-9.4, -4), (-14, -8), (-23, -14), (-24, -4), (-14, 6)]], light=[[(-9, -7), (-13, -12), (-26, -20.6), (-20, -15), (-13, -9)]], lit=G[3])
    p.stroke([(-9.6, 1), (-8.6, -3), (-8.8, -6)], 1.2, G[0], taper=(.5, .5)); p.stroke([(-4, 12), (-3, 7), (-4, 3)], 1.2, G[0], taper=(.8, .2)); p.stroke([(3, 12), (2.6, 7), (4, 2)], 1.2, G[0], taper=(.8, .2)); p.stroke([(0, -10), (1, -5), (.4, 0)], 1.2, G[1], taper=(.2, .2))


def head(p, s):
    lw = p.lw; p.lw = 1.3; on_head(p, s)
    H = M.hair
    if s.back:
        nape(p, s)
        for a in ((-3, -13, -8, -19), (0, -14, -2, -22), (3, -13.6, 5, -19)):
            p.part([(a[0] - 1.6, a[1] + 3, 1), (a[0] + 1.8, a[1] + 3, 1), (a[2], a[3], 1)], H[1], line=0)
    else:
        ears(p, s)
        for a in ((-5, -11, -13, -16), (-2, -12, -7, -20), (1, -12.4, 0, -19)):                 # what is left of his hair
            p.part([(a[0] - 1.8, a[1] + 3, 1), (a[0] + 1.8, a[1] + 2, 1), (a[2] - s.wind * .04, a[3], 1)], H[1], line=0)
        skull(p, s); eyes(p, s); maw(p, s)
    off_head(p); p.lw = lw


def cleaver(p, L=330):
    panel(p, [(-8, -30, 1), (8, -30, 1), (9, 70, 1), (-9, 70, 1)], 'lea', line=2.4)
    b = [(-16, -34, 1), (-20, -L * .5), (-34, -L * .86, 1), (-8, -L * .96), (26, -L - 10, 1), (40, -L * .84, 1), (28, -L * .74, 1), (42, -L * .62, 1), (28, -L * .52, 1), (38, -L * .40, 1), (24, -L * .30, 1), (28, -L * .18, 1), (18, -34, 1)]
    r = M.steel
    p.part(b, r[2], shadow=r[1], line=2.8, shade=[[(-30, -20), (-36, -L), (-6, -L), (-2, -L * .5), (-4, -20)]], light=[[(16, -40), (22, -L * .8), (30, -L), (44, -L * .8), (40, -30)]], lit=r[3])
    for x, y, q in ((4, -L * .72, 10), (-8, -L * .40, 8)):
        p.fill([(x - q, y), (x, y - q), (x + q, y), (x, y + q * 1.6)], M.under[2])
    panel(p, [(-26, -40, 1), (28, -40, 1), (28, -26, 1), (-26, -26, 1)], 'steel', step=1, line=2.2)


WEAPONS['cleaver'] = cleaver


def held_by_goblin(p, s, kind):
    if kind in ('staff', 'spear', 'crook', 'fork', 'banner') and round(s.wa / 9) * 9 in (207, 153):
        s.wa = 6 if not s.back else -6                     # at rest a long shaft stands on the ground beside him
    stance(s); x, y = s.near_hand; p.push(x, y, s.wa); WEAPONS[kind](p); p.pop(); claw(p, s.near_hand, s.wa, grip=True, s=1.12)
