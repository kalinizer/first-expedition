"""Moggash Gate-Eater. Nearly two men high and as wide as the gate he tore down to carry. Drawn at man's scale on his own skeleton and then
enlarged S times before the pixels are cut, so his pixels are as fine as everyone else's.

    python3 boss.py out.png [scale] [front|back|both]        shows him in the main poses, in his own colours"""
import sys
from parts import *
from pix import UNIT
import rig
from monsters import mid, turn, box, bands

BUILD = dict(leg=.60, spine=1.06, arm=1.27, hunch=24.0, wide=1.62)
S = 2.42
CELL, FOOT = 640, 64
UP, LOW = 142 * BUILD['arm'], 130 * BUILD['arm']
G, BONE, FUR, IRON = M.skin, M.under, M.hair, M.steel


def pose(state, f, back=False):
    """The common pose, then what only he does: the cleaver drags behind him, the door stays up before him, a thrust is a blow with the door."""
    s = rig.pose(state, f, back, BUILD); d = -1 if back else 1; low = s.build['spine'] * 293
    o = dict(idle=0, walk=0, ready=0, block=1).get(state)
    n = lambda x, y: (s.near_sh[0] + x * d, s.near_sh[1] + y)
    g = lambda x, y: (s.far_sh[0] + x * d, s.far_sh[1] + y)
    if state in ('idle', 'walk'):
        sw = (0, 4, 8, 10, 7, 3)[f] if state == 'idle' else 22 * math.cos(2 * math.pi * f / 8)
        s.near_hand = n(-70 - sw * .5, 262 + (sw if state == 'idle' else 0)); s.wa = (238 + sw * .3) if not back else (122 - sw * .3)
        s.far_hand = g(112 + sw * .5, 188 + sw * .5)
    elif state == 'ready':
        q = (0, 3, 6, 8, 6, 3)[f]
        s.near_hand = n(-128, 90 + q); s.wa = -28 if not back else 28; s.far_hand = g(150, 150 + q)
    elif state == 'block':
        s.far_hand = g(150 - f * 12, 96); s.near_hand = n(-70, 200); s.wa = 238 if not back else 122
    elif state == 'attack':                                                    # the door goes first
        out, up = [(120, 170), (40, 180), (20, 176), (210, 150), (262, 140), (250, 146), (150, 170)][f]
        s.far_hand = g(out, up); s.near_hand = n([-80, -120, -130, -110, -120, -110, -80][f], [220, 170, 160, 190, 210, 210, 240][f]); s.wa = [250, 262, 268, 256, 246, 244, 240][f] if not back else [110, 98, 92, 104, 110, 112, 112][f]
    elif state in ('weapon_swing', 'chop', 'cast', 'shoot'):
        s.far_hand = g(*[(112, 180), (128, 160), (134, 150), (110, 200), (54, 250), (50, 256), (104, 196)][f])
        if state in ('weapon_swing', 'chop'):                                  # the ground stops the blade
            if back:
                s.wa = min(s.wa, 110)
            elif f >= 4:
                s.wa = {4: 88, 5: 112, 6: 118}[f]; s.near_hand = (s.near_hand[0], min(s.near_hand[1], -150 if f == 5 else -190))
        if state == 'shoot':
            s.near_hand = n(-120, 80); s.wa = -30 * d
        if state == 'cast':                                                    # he roars, everything thrown wide
            a = [0, .4, .9, 1, 1, .8, .3][f]; s.near_hand = n(-90 - 110 * a, 230 - 190 * a); s.wa = (-100 + 62 * a) * d; s.far_hand = g(112 + 130 * a, 180 - 60 * a); s.head -= 12 * a; s.mouth = 2 if a > .5 else s.mouth
    s.two = False
    if not back and not state == 'weapon_swing':                               # elbows hang outward: he is too wide for them to lie close
        s.near_elbow = rig.two_bones(s.near_sh, s.near_hand, UP, LOW, 1); s.far_elbow = rig.two_bones(s.far_sh, s.far_hand, UP, LOW, 1 if s.far_hand[1] < s.far_sh[1] + 230 else -1)
    else:
        s.near_elbow = rig.two_bones(s.near_sh, s.near_hand, UP, LOW, 1 if not back or state in ('weapon_swing', 'chop', 'cast') else -1); s.far_elbow = rig.two_bones(s.far_sh, s.far_hand, UP, LOW, 1)
    return s


# ---------------------------------------------------------------- flesh
def fist(p, at, rot, far=False, grip=False, s=1.0):
    d, c, l = tone('skin', far); nail = BONE[2 if far else 3]
    p.push(at[0], at[1], rot, s)
    p.part([(-40, -34), (6, -44), (40, -28), (46, 10), (30, 40), (-24, 42), (-46, 8)], c, shadow=d, line=2.6, shade=[[(-50, 14), (50, 4), (50, 50), (-50, 50)]], light=[[(-32, -28), (2, -38), (8, -24), (-26, -14)]], lit=l)
    if grip:
        for i, y in enumerate((-30, -9, 12, 32)):
            p.part([(0, y - 11), (36, y - 12), (54 - i * 2, y - 2), (46, y + 9), (0, y + 9)], c, shadow=d, line=2.6, shade=[[(0, y + 2), (60, y), (60, y + 14), (0, y + 14)]], light=[[(26, y - 10), (42, y - 8), (44, y - 3), (28, y - 4)]], lit=l)
        p.part([(-34, -36), (-4, -52), (30, -46), (40, -34), (20, -26), (-20, -20)], c, shadow=d, line=2.6, light=[[(-14, -44), (14, -46), (14, -38), (-12, -34)]], lit=l)
    else:
        for x, r, L in ((-28, 14, 56), (-6, 2, 66), (18, -12, 58), (40, -44, 36)):
            p.push(x, 24, r)
            p.part([(-14, -8), (14, -8), (15, L * .4), (10, L), (-10, L), (-13, L * .4)], c, shadow=d, line=2.6, shade=[[(3, -10), (20, -10), (18, L), (3, L)]], light=[[(-10, -2), (2, -2), (2, 10), (-9, 10)]], lit=l)
            p.part([(-10, L - 8, 1), (10, L - 8, 1), (2, L + 20, 1)], nail, shadow=BONE[1], line=2, shade=[[(2, L - 10), (12, L - 10), (4, L + 22)]]); p.pop()
    p.pop()


def big_foot(p, a, rot, far):
    d, c, l = tone('skin', far); p.push(a[0], a[1], rot)
    p.part([(-44, -36, 1), (36, -36, 1), (66, 0), (98, 22), (108, 43, 1), (-52, 43, 1), (-60, 16)], c, shadow=d, line=2.8, shade=[[(-64, 24), (100, 30), (112, 52), (-64, 52)], [(30, -40), (76, 2), (60, 20), (30, 4)]], light=[[(30, -12), (60, 4), (86, 20), (50, 14)]], lit=l)
    for x in (48, 76, 102):
        p.part([(x - 18, 10), (x + 4, 12), (x + 10, 43, 1), (x - 20, 43, 1)], c, shadow=d, line=2.8, light=[[(x - 12, 14), (x, 14), (x + 1, 22), (x - 12, 22)]], lit=l)
        p.part([(x - 8, 26, 1), (x + 6, 26, 1), (x + 22, 43, 1), (x - 10, 43, 1)], BONE[2 if far else 3], shadow=BONE[1], line=2, shade=[[(x - 10, 38), (x + 24, 38), (x + 24, 46), (x - 10, 46)]])
    p.pop()


def pillar(p, s, far):
    h, k, a = (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot); q = .93 if far else 1
    limb(p, h, k, 92 * q, 66 * q, 'cloth', far, bulge=.08, folds=((.1, -.9, .5, .14), (.34, .9, -.3, .12), (.72, -.8, .6, .10)), lit=False)
    limb(p, k, a, 60 * q, 46 * q, 'skin', far, bulge=.10)
    A_, B_ = A(k), A(a); u = (B_ - A_) / max(np.hypot(*(B_ - A_)), 1); n = np.array([u[1], -u[0]]); n = n if n[0] > 0 else -n
    at = lambda t, o: tuple(A_ + u * t + n * o)
    r = M.lea; e = 1 if far else 0
    p.part([(*at(-26, -62), 1), at(-34, 0), (*at(-20, 64), 1), (*at(20, 60), 1), at(12, 20), (*at(34, 0), 1), at(16, -30), (*at(26, -60), 1)], r[3 - e], shadow=r[1], lit=r[4 - e], line=2.8, shade=[[at(-40, 14), at(-30, 80), at(40, 80), at(30, 20), at(0, 26)]], light=[[at(-20, -50), at(-26, -10), at(-14, -10), at(-6, -46)]])
    big_foot(p, a, s.far_foot_rot if far else s.near_foot_rot, far)
    w = np.hypot(*(B_ - A_))
    p.part([(*at(w * .30, -44), 1), at(w * .22, 6), (*at(w * .34, 60), 1), at(w * .70, 58), (*at(w * 1.0, 46), 1), (*at(w * .92, 8), 1), (*at(w * .98, -34), 1)], IRON[2 - e], shadow=IRON[1 - e], lit=IRON[4 - 2 * e], line=2.8, shade=[[at(w * .1, 22), at(w * 1.1, 14), at(w * 1.1, 90), at(w * .1, 90)]], light=[[at(w * .40, -34), at(w * .34, -6), at(w * .66, -8), at(w * .70, -30)]])
    for t in (.42, .84):
        p.stroke([at(w * t, -42), at(w * t + 6, 8), at(w * t, 56)], 7, IRON[0], taper=(1, 1)); box(p, at(w * t, 4)[0] - 4, at(w * t, 4)[1] - 12, 7, 7, IRON[4 - 2 * e])


def trunk_arm(p, s, far):
    sh, e, h = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand); q = .92 if far else 1
    v = A(h) - A(e); w = tuple(A(h) - v / max(np.hypot(*v), 1) * 26)
    limb(p, sh, e, 84 * q, 56 * q, 'skin', far, bulge=.12, folds=((.30, -.9, .1, .10), (.62, .9, -.2, .12)))
    limb(p, e, w, 70 * q, 42 * q, 'skin', far, bulge=.16, folds=((.30, -.9, .2, .10),))
    d, c, l = tone('skin', far); x, y = e; p.push(x, y, turn(e, h)); p.part([(-70 * q, -14), (-30, -40), (4, -20), (-6, 22), (-50 * q, 18)], c, shadow=d, line=2.4, light=[[(-60 * q, -12), (-30, -32), (-16, -20), (-44, 0)]], lit=l); p.pop()
    if not far:                                                                # old cuts
        a, b = A(sh), A(e)
        for t in (.60, .76):
            m = a + (b - a) * t; p.stroke([(m[0] - 34, m[1] - 8), (m[0] - 8, m[1] + 2), (m[0] + 16, m[1] - 4)], 6, G[0], taper=(.3, .3)); p.stroke([(m[0] - 30, m[1] - 13), (m[0] - 8, m[1] - 4)], 4, G[4], taper=(.3, .3))
    bracer(p, e, w, 'steel', far, .34, .98, (70 * q, 52 * q)); bands(p, e, w, (.46, .84), far, 62 * q, 'lea', 2, 12)
    if not far:
        a, b = A(e), A(w); u = (b - a) / max(np.hypot(*(b - a)), 1); n = np.array([u[1], -u[0]]); n = n if n[0] < 0 else -n
        for t in (.50, .66, .82):                                              # spikes along the forearm
            m = a + (b - a) * t + n * 52; p.part([(*(m - u * 12), 1), (*(m + n * 34 - u * 2), 1), (*(m + u * 12), 1)], IRON[3], shadow=IRON[1], line=2.4)
    return w


def plate(p, s, far=False):
    """The shoulder: three iron plates and what is left of a wolf."""
    x, y = s.far_sh if far else s.near_sh; b = s.back; e = 1 if far else 0
    a = turn(s.far_sh, s.far_elbow) if far else turn(s.near_sh, s.near_elbow)
    p.push(x, y - 8, max(-52, min(52, a * .5 + s.lean * .15)), 1 if not far else .92)
    for px, py, q, h in ((-74, -26, -52, 58), (-36, -64, -24, 84), (14, -74, 2, 92), (58, -48, 26, 66)):
        p.push(px, py, q); p.part([(-19, 14, 1), (19, 14, 1), (9, -h * .5), (3, -h, 1), (-7, -h * .5)], BONE[3 - e], shadow=BONE[2 - e], lit=BONE[4 - e], line=2.6, shade=[[(4, 20), (30, 20), (3, -h - 4)]], light=[[(-14, 8), (-8, 8), (-2, -h * .7)]]); p.pop()
    for k in (2, 1, 0):
        yy = k * 38
        p.part([(-104 + k * 10, 34 + yy, 1), (-94 + k * 8, -20 + yy), (-40, -66 + yy), (28, -70 + yy), (82 - k * 6, -28 + yy), (100 - k * 10, 28 + yy, 1), (60, 34 + yy), (10, 50 + yy), (-50, 46 + yy)], IRON[2 - e], shadow=IRON[1 - e], lit=IRON[3 - e], line=3,
               shade=[[(30, -80 + yy), (120, -20 + yy), (120, 60 + yy), (0, 70 + yy), (40, 20 + yy), (52, -20 + yy)], [(-110, 22 + yy), (-40, 34 + yy), (20, 38 + yy), (20, 60 + yy), (-110, 60 + yy)]],
               light=[[(-84, -14 + yy), (-38, -54 + yy), (6, -58 + yy), (-20, -40 + yy), (-66, 0 + yy)]])
        p.stroke([(-98 + k * 10, 26 + yy), (-48, 38 + yy), (10, 42 + yy), (60, 26 + yy), (92 - k * 10, 20 + yy)], 6, IRON[4 - 2 * e], taper=(.5, .2), peak=.3)
        for rx in (-66, 60 - k * 6):
            box(p, rx, 8 + yy, 9, 9, IRON[4 - 2 * e])
    p.stroke([(-52, -40), (-30, -14), (-38, 14)], 6, IRON[0], taper=(.3, .3)); p.pop()


def human_skull(p, x, y, k=1.0, rot=0):
    """Old, brown and turned aside. No jaw."""
    p.push(x, y, rot, k); B = BONE
    p.part([(-27, 2), (-22, -20), (-2, -30), (20, -22), (28, -4), (27, 10, 1), (22, 14), (22, 30, 1), (2, 33, 1), (-2, 20), (-16, 18)], B[3], shadow=B[2], lit=B[4], line=2.8, line_col=B[0],
           shade=[[(-30, 2), (-14, 4), (0, 12), (2, 24), (30, 24), (30, 40), (-30, 40)], [(-30, -4), (-20, -8), (-16, 6), (-30, 10)]], light=[[(-14, -20), (-2, -26), (12, -21), (0, -17)]])
    p.fill([(1, -8, 1), (12, -6, 1), (12, 5), (5, 8), (0, 3)], INK); p.fill([(18, -6, 1), (26, -9, 1), (26, 2), (19, 5)], INK); p.fill([(14, 8, 1), (18, 8, 1), (17, 17, 1), (12, 16, 1)], INK)
    p.stroke([(4, 23), (13, 24), (22, 22)], 4, B[1], taper=(1, 1)); p.stroke([(-14, -14), (-8, -8), (-12, 0)], 4, B[1], taper=(.3, .3)); p.pop()


def chain(p, a, b, sag, n=7):
    for i in range(n + 1):
        t = i / n; x, y = mid(a, b, t); y += sag * 4 * t * (1 - t)
        p.part([(x - 10, y), (x, y - 8), (x + 10, y), (x, y + 8)], IRON[3 if i % 2 else 2], line=2.2, line_col=IRON[0])


def ragged(p, s, x0, x1, length, spread, ramp, seed, tails, far=False, up=40):
    hx, hy = s.hip; R = np.random.default_rng(seed)
    fast = max(-12, min(26, s.lean - BUILD['hunch'] * (1 if not s.back else .6))); drift = -fast * 1.6 - s.wind * .5
    y0, y1 = hy - up, min(hy - up + length, -16); a, b = hx + x0 + drift - spread * .5, hx + x1 + drift + spread * .5; low = []
    for i in range(tails * 2 + 1):
        t = 1 - i / (tails * 2); low.append((a + (b - a) * t + R.uniform(-9, 9), y1 - (0 if i % 2 == 0 else R.uniform(30, 60)) - R.uniform(0, 26), 1))
    pts = [(hx + x0, y0, 1), (hx + x1, y0, 1), (mid((hx + x1, y0), low[0], .5)[0] + 8, mid((hx + x1, y0), low[0], .5)[1])] + low + [(mid(low[-1], (hx + x0, y0), .5)[0] - 8, mid(low[-1], (hx + x0, y0), .5)[1])]
    return cloth(p, pts, ramp, [((hx + x0 + (x1 - x0) * (.10 + .8 * t), y0 + 6), (a + (b - a) * (t + .05), y1 - 4), (b - a) / tails * .5) for t in [(i + .5) / tails for i in range(tails)]], seed, far)


def girdle(p, s):
    """The belt is a gate chain, and what hangs on it was people. In front the belly hangs over it."""
    x, y = s.hip; b = s.back; y -= 40 if b else 14
    p.part([(x - 134, y - 26, 1), (x, y - 2), (x + 132, y - 30, 1), (x + 134, y + 10, 1), (x, y + 40), (x - 136, y + 16, 1)], M.lea[2], shadow=M.lea[1], lit=M.lea[3], line=3, shade=[[(x - 140, y + 4), (x, y + 24), (x + 140, y - 4), (x + 140, y + 50), (x - 140, y + 50)]], light=[[(x - 126, y - 18), (x - 10, y + 4), (x - 10, y + 10), (x - 126, y - 8)]])
    sw = -s.wind * .25
    if not b:
        chain(p, (x - 120, y + 4), (x + 116, y), 40)
        human_skull(p, x - 96 + sw, y + 56, 1.05, 10 + sw * .5); human_skull(p, x - 40 + sw, y + 82, 1.2, -6 + sw * .5)
        p.push(x + 20 + sw, y + 92, 14 + sw)                                    # somebody's helmet
        p.part([(-30, 22, 1), (-30, -10), (0, -32), (30, -10), (30, 22, 1), (12, 16, 1), (0, 22, 1), (-12, 16, 1)], M.gold[2], shadow=M.gold[1], lit=M.gold[4], line=2.6, shade=[[(6, -36), (40, -10), (40, 30), (4, 30)]], light=[[(-22, -6), (-4, -24), (-4, -14), (-16, 0)]]); p.fill([(-18, 0, 1), (18, 0, 1), (18, 8, 1), (-18, 8, 1)], INK); p.pop()
    else:
        chain(p, (x - 120, y + 2), (x + 120, y - 2), 34, 9); human_skull(p, x + 70 + sw, y + 60, 1.0, -8); human_skull(p, x + 14 + sw, y + 76, 1.1, 5)


def body(p, s):
    b = s.back; p.push(0, 0, 0, S); lw = p.lw; p.lw = 1.2; w = 1.0
    ragged(p, s, -110, 130, 250, 40, 'accent', 61, 5, far=True)
    pillar(p, s, True)
    if b:
        trunk_arm(p, s, True); fist(p, s.far_hand, turn(s.far_elbow, s.far_hand), True, grip=True, s=.95); plate(p, s, True)
    else:
        trunk_arm(p, s, True); fist(p, s.far_hand, turn(s.far_elbow, s.far_hand), True, s=.95); plate(p, s, True)
    pillar(p, s, False)
    ragged(p, s, -140, 40 if not b else 140, 246, 30, 'accent', 67, 4 if not b else 6)
    if not b:
        girdle(p, s)
    p.push(s.neck[0], s.neck[1], s.lean)
    if not b:
        p.part([(-196, 90), (-190, -20), (-128, -104), (-30, -124), (70, -96), (150, -40), (178, 50), (166, 130), (182, 210), (170, 290), (110, 338), (-90, 338), (-150, 280), (-172, 190)], G[2], shadow=G[1], lit=G[3], line=3.2,
               shade=[[(60, -130), (200, -60), (210, 340), (120, 340), (150, 220), (120, 130), (140, 40), (96, -20)], [(-200, 130), (-150, 180), (-120, 260), (-60, 330), (-160, 350)], [(-120, 96), (-50, 128), (30, 124), (110, 92), (90, 130), (20, 150), (-60, 152)]],
               light=[[(-176, 60), (-168, -16), (-118, -84), (-60, -96), (-110, -40), (-140, 40)], [(-96, 6), (-30, -10), (0, 30), (-30, 70), (-90, 60)]])
        p.stroke([(10, -20), (4, 40), (10, 110)], 9, G[1], taper=(.3, .3))
        for q in ([(-70, 34), (-40, 58), (-24, 90)], [(48, 20), (72, 52), (70, 80)]):
            p.stroke(q, 8, G[0], taper=(.3, .3)); p.stroke([(x - 6, y - 6) for x, y in q], 5, G[4], taper=(.3, .3))
        # straps, then the belly plate: a cauldron lid, dented by everybody who tried
        for u in ([(-150, -84, 1), (-118, -104, 1), (30, 140, 1), (-4, 160, 1)], [(120, -66, 1), (150, -40, 1), (40, 156, 1), (6, 142, 1)]):
            panel(p, u, 'lea', step=2, shade=[[(u[3][0], u[3][1]), (u[0][0], u[0][1]), (u[0][0] + 10, u[0][1] - 10), (u[3][0] + 14, u[3][1] - 6)]], line=2.8)
        for x, y in ((-104, -46), (-66, 18), (104, -14), (76, 42)):
            p.part([(x - 13, y - 11), (x + 11, y - 13), (x + 13, y + 11), (x - 11, y + 13)], IRON[3], shadow=IRON[1], line=2.4, shade=[[(x + 2, y - 16), (x + 18, y - 16), (x + 18, y + 18), (x - 6, y + 18)]])
        p.part([(-128, 200), (-104, 134), (-30, 106), (56, 108), (132, 138), (162, 206), (150, 280), (96, 330), (0, 346), (-84, 328), (-124, 272)], IRON[2], shadow=IRON[1], lit=IRON[3], line=3.4,
               shade=[[(60, 100), (180, 140), (180, 350), (-40, 356), (60, 310), (108, 240), (96, 160)], [(-130, 260), (-60, 306), (20, 320), (20, 360), (-130, 350)]], light=[[(-106, 196), (-84, 148), (-28, 126), (14, 126), (-36, 156), (-74, 214)]])
        p.stroke([(-114, 208), (-92, 148), (-28, 122), (54, 124), (120, 150), (146, 208)], 7, IRON[4], taper=(.3, .1), peak=.3)
        p.stroke([(-112, 216), (-100, 270), (-70, 312), (4, 330), (88, 314), (136, 270)], 7, IRON[0], taper=(.3, .3))
        p.part([(-6, 168), (34, 160), (64, 186), (66, 234), (34, 262), (-4, 252), (-26, 214)], IRON[1], shadow=IRON[0], lit=IRON[4], line=2.6, shade=[[(-10, 160), (30, 164), (4, 200), (-10, 250), (-40, 240)]])      # a maw beaten into it
        for x, y, h in ((-12, 190, 22), (8, 176, 26), (30, 172, 26), (50, 186, 22)):
            p.part([(x - 8, y - 6, 1), (x + 9, y - 8, 1), (x + 3, y + h, 1)], IRON[4], line=0)
        for x, y, h in ((-4, 244, 22), (18, 256, 26), (40, 250, 24)):
            p.part([(x - 8, y + 4, 1), (x + 9, y + 4, 1), (x + 2, y - h, 1)], IRON[3], line=0)
        for x, y in ((-96, 178), (-104, 232), (-72, 290), (110, 168), (128, 226), (104, 288), (-40, 134), (76, 134)):
            box(p, x - 6, y - 6, 12, 12, IRON[4]); box(p, x - 6, y + 4, 12, 4, IRON[0])
        for q in ([(-70, 170), (-48, 210), (-58, 236)], [(84, 200), (100, 232)]):
            p.stroke(q, 7, IRON[0], taper=(.2, .2))
    else:
        p.part([(-178, 70), (-166, -36), (-84, -108), (30, -118), (130, -84), (190, -10), (190, 100), (168, 200), (156, 290), (110, 338), (-104, 338), (-150, 290), (-164, 190)], G[2], shadow=G[1], lit=G[3], line=3.2,
               shade=[[(50, -130), (210, -60), (210, 350), (60, 350), (110, 230), (90, 120), (120, 20)], [(-170, 240), (-60, 290), (60, 290), (60, 350), (-170, 350)], [(-20, -60), (-4, 60), (-16, 180), (12, 180), (22, 60), (10, -60)]],
               light=[[(-156, 40), (-146, -30), (-80, -88), (-50, -84), (-110, -20), (-130, 60)], [(-104, 100), (-60, 90), (-50, 140), (-90, 160)]])
        for y in (-20, 30, 80, 130, 180, 226):
            p.part([(-19, y), (2, y - 22), (22, y), (2, y + 20)], G[3], shadow=G[1], line=2.6, line_col=G[0], shade=[[(4, y - 24), (30, y), (6, y + 24)]])
        for u in ([(-150, -64, 1), (-120, -90, 1), (140, 200, 1), (120, 236, 1)], [(170, -30, 1), (146, -66, 1), (-134, 190, 1), (-116, 230, 1)]):
            panel(p, u, 'lea', step=2, line=2.8)
        p.part([(-26, 40), (4, 26), (34, 40), (36, 72), (6, 88), (-26, 74)], IRON[2], shadow=IRON[1], lit=IRON[4], line=2.8, shade=[[(6, 20), (44, 30), (44, 90), (0, 92)]], light=[[(-18, 44), (2, 34), (2, 44), (-14, 54)]])
        for a, q in (((-110, -20), (-70, 40)), ((-86, -34), (-46, 26))):
            p.stroke([a, mid(a, q, .5), q], 7, G[0], taper=(.2, .2)); p.stroke([(a[0] - 7, a[1]), (q[0] - 7, q[1])], 4, G[4], taper=(.2, .2))
    # a pelt over the hump: a whole wolf
    f = [(-206, 26, 1), (-204, -40), (-140, -122), (-40, -152), (60, -132), (140, -76), (172, -16, 1), (140, -22, 1), (134, 14, 1), (104, -14, 1), (84, 20, 1), (58, -20, 1), (30, 16, 1), (2, -22, 1), (-30, 24, 1), (-56, -14, 1), (-88, 34, 1), (-112, -4, 1), (-140, 48, 1), (-160, 8, 1), (-186, 56, 1)]
    if b:
        f = [(-190, 30, 1), (-176, -50), (-96, -132), (30, -148), (140, -110), (206, -30), (212, 50, 1), (184, 20, 1), (170, 80, 1), (140, 40, 1), (120, 110, 1), (90, 60, 1), (60, 140, 1), (30, 80, 1), (4, 156, 1), (-24, 84, 1), (-52, 136, 1), (-80, 60, 1), (-106, 108, 1), (-130, 40, 1), (-160, 76, 1)]
    p.part(f, FUR[2], shadow=FUR[1], lit=FUR[4], line=3, shade=[[(40, -160), (230, -100), (230, 160), (40, 160), (90, 20), (90, -60)], [(-210, 16), (-120, -10), (0, -20), (120, -30), (120, 170), (-210, 170)]] if not b else [[(40, -160), (230, -100), (230, 170), (60, 170), (110, 40), (90, -60)], [(-200, 40), (-60, 40), (60, 60), (60, 170), (-200, 170)]],
           light=[[(-184, -20), (-128, -104), (-50, -134), (-30, -116), (-96, -84), (-150, -16)]] if not b else [[(-162, -20), (-92, -112), (0, -128), (0, -106), (-70, -70), (-130, 10)]])
    tufts = [(-196, -52), (-176, -84), (-150, -112), (-118, -132), (-84, -146), (-50, -153), (-14, -148), (22, -141), (56, -133), (90, -112)] if not b else [(-180, -30), (-164, -66), (-136, -100), (-104, -126), (-66, -140), (-26, -149), (16, -150), (56, -143), (96, -128), (132, -114), (164, -88), (190, -58)]
    for i, (x, y) in enumerate(tufts):                                          # bristles along the skyline
        h = (30, 16, 38, 22, 34, 14, 28, 18, 32, 20)[i % 10]; p.part([(x + 4, y + 20, 1), (x + 24, y + 6, 1), (x - 26, y - h * .5, 1), (x - 16, y + 8)], FUR[2 if i < 7 else 1], shadow=FUR[1], line=2.4, shade=[[(x + 4, y + 20), (x + 22, y + 4), (x - 8, y - 6)]])
    R = np.random.default_rng(5)
    for i in range(34):
        x = R.uniform(-176, 140) + (24 if b else 0); y = -112 + abs(x + 30) ** 1.25 * .10 + R.uniform(-10, 74) + (10 if b else 0)
        p.part([(x - 8, y - 12, 1), (x + 8, y - 8, 1), (x - 14, y + 24, 1)], FUR[(2 if i % 3 else 3) if x < 30 else 1], line=0)
    p.pop()
    if b:
        girdle(p, s)
    trunk_arm(p, s, False); plate(p, s)
    p.lw = lw; p.pop()


# ---------------------------------------------------------------- the head. One unit is one game pixel.
def on_head(p, s):
    x, y = s.on_torso(58, -46) if not s.back else s.on_torso(26, -74)
    p.push(0, 0, 0, S); p.push(x, y, s.head * .9 + (8 if not s.back else 0), UNIT / S * 1.06)


def ear(p, far=False):
    if far:
        p.part([(17, -12), (27, -18), (40, -20, 1), (36, -13, 1), (38, -9, 1), (28, -4), (20, -2)], G[1], shadow=G[0], line=.4, shade=[[(20, -10), (30, -14), (38, -18), (30, -8), (22, -4)]])
    else:
        p.part([(-14, -10), (-24, -18), (-36, -21), (-45, -20, 1), (-41, -13, 1), (-37, -14, 1), (-37, -8, 1), (-28, -2), (-16, 4)], G[2], shadow=G[1], lit=G[3], line=.42, shade=[[(-16, 6), (-20, -4), (-30, -10), (-44, -17), (-36, 0)]], light=[[(-15, -10), (-24, -17), (-42, -20), (-34, -16), (-24, -12)]])
        p.part([(-18, -5), (-25, -11), (-36, -16, 1), (-34, -10), (-26, -4)], M.accent[1], line=0)
        for x in (-31, -26):
            p.part([(x - 2, -6, 1), (x + 2, -5, 1), (x + 2, 2, 1), (x - 2, 1, 1)], M.gold[3], shadow=M.gold[1], line=0, shade=[[(x + .6, -8), (x + 4, -8), (x + 4, 4), (x + .6, 4)]])


def jaws(p, s):
    W, w2 = BONE[4], BONE[3]
    op = s.mouth
    drop = (0, 5, 9)[op]
    # the lower jaw is a separate block of bone, wider than the skull
    p.push(0, drop, 0)
    p.part([(-20, 8), (-10, 15), (6, 17), (20, 15), (31, 16, 1), (35, 21), (33, 30), (24, 37), (8, 40), (-8, 36), (-19, 26)], G[2], shadow=G[1], lit=G[3], line=.44,
           shade=[[(-24, 20), (-6, 29), (10, 31), (24, 29), (37, 24), (37, 44), (-24, 44)], [(27, 16), (38, 16), (36, 32), (28, 30)]], light=[[(0, 19), (14, 20), (26, 18), (20, 24), (6, 25)]])
    p.stroke([(4, 33), (12, 35), (20, 33)], 1.4, G[0], taper=(.3, .3)); p.stroke([(-8, 24), (-3, 28), (-5, 33)], 1.4, G[0], taper=(.3, .3)); p.pop()
    if op:
        p.fill([(-9, 12, 1), (6, 13), (30, 11, 1), (32, 16 + drop), (24, 19 + drop), (6, 20 + drop), (-7, 17 + drop)], INK)
        p.fill([(0, 18 + drop, 1), (8, 14 + drop), (22, 14 + drop), (27, 18 + drop, 1), (12, 20 + drop)], M.accent[2])
        for x, h in ((-4, 5), (1, 6), (7, 5), (13, 6), (19, 5), (24, 6)):
            p.fill([(x, 11.6, 1), (x + 4, 11.6, 1), (x + 2, 12 + h, 1)], W)
    else:
        p.stroke([(-14, 19), (-4, 16), (10, 16.6), (22, 14.6), (31, 16)], 2.4, INK, taper=(.4, .7))
    p.push(0, drop, 0)
    for x, h in ((-7, 5), (12, 6), (17.4, 5)):
        p.fill([(x, 18, 1), (x + 4, 18, 1), (x + 2, 18 - h, 1)], W)
    for x, k, h in ((1, -1, 20), (25, 1, 17)):                                  # tusks
        p.part([(x - 1, 21, 1), (x + 7, 21, 1), (x + 7.4 + k, 10), (x + 3 + k * 5, 20 - h, 1), (x + k * 2, 9)], W, shadow=w2, line=.42, shade=[[(x + 4, 22), (x + 11, 20), (x + 9 + k, 8), (x + 3 + k * 5, 19 - h), (x + 5 + k, 10)]])
        p.stroke([(x - 1, 19.6), (x + 3, 21), (x + 7.4, 19.6)], 1.3, M.gold[2] if x < 9 else G[0], taper=(1, 1))
    p.pop()


def face(p, s, helm):
    ear(p, True)
    p.part([(-21, 8), (-24, -6), (-19, -19), (-6, -25), (9, -24), (20, -18), (26, -10, 1), (24, -5), (29, 0), (33, 7), (30, 12), (30, 16, 1), (10, 18), (-8, 17), (-17, 15)], G[2], shadow=G[1], lit=G[3], line=.44,
           shade=[[(-26, -2), (-16, -8), (-13, 4), (-8, 12), (-10, 20), (-26, 20)], [(0, -8), (12, -10), (25, -9), (24, 0), (16, 3), (4, 3)], [(24, 6), (33, 7), (32, 16), (22, 15)], [(4, 9), (12, 11), (22, 11), (22, 20), (0, 20)]],
           light=[[(-14, -16), (-4, -22), (9, -21.4), (15, -17), (4, -17), (-8, -12)], [(25, -3), (30, 3), (30, 6), (25, 3)], [(2, 5), (9, 4), (14, 7), (6, 8.6)]])
    p.fill([(27, 8, 1), (31.4, 7.4), (30, 10.6), (27, 11)], G[0]); p.stroke([(20, 4), (21, 9), (24, 12)], 1.3, G[0], taper=(.2, .4))
    # two sparks at the bottom of two holes
    p.fill([(1, -9, 1), (9, -7), (15, -4, 1), (14, 1), (8, 3), (2, 0)], INK); p.fill([(18, -5, 1), (22, -7.4), (25.4, -8, 1), (25, -1), (20, 1)], INK)
    p.part([(-6, -13, 1), (4, -12.6), (12, -8.6), (16.6, -5.4, 1), (21, -9.6), (27, -11.6, 1), (27.6, -7.6), (22, -5.6), (17, -1.8, 1), (11, -4.6), (3, -7.8), (-5, -7.6, 1)], G[2], shadow=G[1], lit=G[3], line=.4, shade=[[(-6, -9), (4, -9), (12, -5.6), (17, -3), (24, -7), (30, -9), (28, -4), (16, 0), (-6, -6)]], light=[[(-3, -12), (4, -11.6), (10, -8.8), (2, -10)]])
    if not s.blink:
        g = M.glow
        p.fill([(5, -3.4, 1), (12, -1.6, 1), (10.6, 1.2), (6, .6)], g[2]); box(p, 7.6, -2.2, 2.6, 2.4, g[4]); p.fill([(19.6, -2.2, 1), (24, -4.2, 1), (23.6, -.8), (20.2, .2)], g[2]); box(p, 21, -2.6, 1.7, 1.8, g[4])
    jaws(p, s)


def bare_head(p, s):
    lw = p.lw; p.lw = 1.3; on_head(p, s); H = FUR
    knot = lambda: p.part([(-8, -22, 1), (4, -23, 1), (2, -30), (-8, -40), (-24 - s.wind * .1, -42), (-36 - s.wind * .2, -32, 1), (-26 - s.wind * .1, -33), (-30 - s.wind * .15, -24, 1), (-20, -28), (-14, -26)], H[1], shadow=H[0], lit=H[3], line=.42, shade=[[(-4, -20), (6, -24), (2, -34), (-12, -36), (-28, -30), (-16, -28)]], light=[[(-4, -32), (-14, -38), (-28, -38), (-16, -35)]])
    if s.back:
        ear(p, True); skull_back(p); knot(); ear(p); p.stroke([(6, -20), (10, -8), (6, 2)], 1.6, G[0], taper=(.3, .3))
        for y in (-15, -8, -1):
            p.stroke([(4, y), (8, y + 1), (13, y - 1)], 1.3, G[4], taper=(.6, .6))
    else:
        knot(); face(p, s, False); ear(p)
        p.stroke([(-6, -21), (0, -15), (-2, -9)], 1.7, G[0], taper=(.3, .3))      # where the helm was struck off
        p.fill([(6, -21), (10, -20), (12, -14), (9, -9), (7, -14)], '8a1420'); p.stroke([(8, -10), (8.6, -4), (3, 4), (3, 9)], 1.5, '8a1420', taper=(.8, .4))
        for x, y in ((-7, -17), (-3, -12)):
            p.stroke([(x - 2, y + 1), (x + 3, y - 1)], 1.2, G[4], taper=(.6, .6))
    p.lw = lw; p.pop(); p.pop()


def skull_back(p):
    p.part([(-20, 10), (-22, -6), (-15, -19), (-2, -25), (10, -23), (20, -14), (22, 0), (27, 8), (26, 20), (18, 28), (0, 31), (-15, 26)], G[2], shadow=G[1], lit=G[3], line=.44, shade=[[(8, -26), (26, -14), (30, 32), (0, 34), (12, 12), (12, -8)], [(-24, 12), (-6, 18), (10, 16), (20, 34), (-20, 34)]], light=[[(-17, -6), (-11, -17), (-2, -22), (-5, -14), (-12, -4)]])
    for x in (-7, 1, 8):
        p.stroke([(x, 30), (x + 1, 22), (x - 1, 15)], 1.7, G[0], taper=(.8, .2))


def horn(p, far=False):
    """A bull's horn, ringed at the root and chipped at the tip."""
    c, d, l = (BONE[3], BONE[2], BONE[4]) if not far else (BONE[2], BONE[1], BONE[3])
    if far:
        p.push(0, 0, 0, -.82, .92); p.push(-30, 0)
    p.part([(-11, -23), (-20, -31), (-35, -33), (-47, -42), (-51, -56), (-46, -71, 1), (-59, -60), (-64, -43), (-56, -25), (-38, -13), (-17, -9)], c, shadow=d, lit=l, line=.46,
           shade=[[(-10, -8), (-20, -18), (-38, -22), (-52, -34), (-57, -50), (-47, -72), (-66, -60), (-70, -40), (-50, -10)]] if far else [[(-10, -6), (-22, -14), (-40, -19), (-55, -32), (-61, -44), (-70, -44), (-60, -14), (-20, -2)]],
           light=[[(-20, -29.4), (-35, -31), (-46, -41), (-50, -56), (-53, -50), (-49, -36), (-36, -26), (-22, -25)]])
    for a, q in (((-24, -31), (-24, -11)), ((-32, -32.6), (-34, -15.4)), ((-41, -36.6), (-45, -19)), ((-48, -45), (-56, -27))):
        p.stroke([a, (mid(a, q, .5)[0] - 2, mid(a, q, .5)[1]), q], 1.5, d if a[0] < -30 else BONE[1], taper=(.3, .8))
    p.part([(-9, -26), (-17, -31), (-21, -30, 1), (-20, -9, 1), (-15, -7), (-9, -8)], IRON[2 if not far else 1], shadow=IRON[1 if not far else 0], lit=IRON[4 if not far else 2], line=.44, shade=[[(-8, -14), (-22, -16), (-22, -4), (-8, -4)]], light=[[(-18, -28), (-13, -27), (-14, -20), (-19, -21)]])
    if far:
        p.pop(); p.pop()


def helm_head(p, s):
    lw = p.lw; p.lw = 1.3; on_head(p, s); I = IRON
    horn(p, True)
    if s.back:
        ear(p, True)
        p.part([(-23, 2, 1), (24, 2, 1), (27, 20), (24, 30, 1), (18, 27, 1), (13, 34, 1), (6, 29, 1), (-1, 35, 1), (-8, 29, 1), (-15, 32, 1), (-22, 24, 1)], I[1], shadow=I[0], line=.46, shade=[[(8, 2), (30, 2), (30, 40), (2, 40), (12, 20)]])
        for i, y in enumerate((14, 19, 24)):
            for x in range(-19 + i % 2 * 3, 22, 6):
                box(p, x, y, 2.6, 1.6, I[2 if x < 8 else 1])
        p.part([(-25, 6, 1), (-25, -8), (-17, -23), (-3, -30), (12, -27), (23, -16), (25, 5, 1), (16, 9, 1), (0, 11, 1), (-14, 9, 1)], I[2], shadow=I[1], lit=I[3], line=.46, shade=[[(8, -32), (30, -16), (30, 12), (0, 14), (12, 2), (12, -14)]], light=[[(-20, -6), (-13, -20), (-3, -26), (-6, -16), (-13, -4)]])
        panel(p, [(-4, -30, 1), (4, -30, 1), (4, 11, 1), (-3, 11, 1)], 'steel', step=3, shade=[[(1, -32), (8, -32), (8, 14), (1, 14)]], line=.4)
        p.part([(-26, 0, 1), (0, 5), (26, 0, 1), (26, 6, 1), (0, 12), (-26, 7, 1)], I[1], shadow=I[0], line=.4, shade=[[(-26, 5), (0, 9), (26, 4), (26, 14), (-26, 14)]])
        for x in (-20, -10, 10, 20):
            box(p, x - 1, 3.6, 2.4, 2.4, I[4])
    else:
        face(p, s, True)
        p.part([(-25, 12, 1), (-26, -6), (-19, -22), (-5, -30), (11, -28.6), (23, -20), (29, -9, 1), (24, -9.6), (18, -5, 1), (11, -8.4), (0, -11, 1), (-7, -10, 1), (-8, 0), (-3, 10), (-5, 19, 1), (-14, 22, 1)], I[2], shadow=I[1], lit=I[3], line=.46,
               shade=[[(-28, 6), (-17, 2), (-11, -10), (0, -14), (12, -12), (19, -8), (30, -12), (30, 0), (0, -2), (0, 26), (-28, 26)], [(12, -32), (20, -24), (22, -12), (32, -10), (30, -30)]], light=[[(-21, -8), (-15, -20), (-4, -27), (5, -26.4), (-5, -21), (-14, -9)]])
        p.part([(9, -30, 1), (16, -28, 1), (20.4, -12), (22.6, 4, 1), (17.6, 6.4, 1), (14.6, -4), (12, -14)], I[3], shadow=I[1], lit=I[4], line=.42, shade=[[(14, -32), (24, -30), (26, 8), (19.6, 8), (17.6, -10)]])      # the nose guard
        p.stroke([(-23, -2), (-8, -14.6), (2, -15.4), (12, -13.4)], 1.6, I[0], taper=(.6, .4)); p.stroke([(-8, -28), (-3, -21), (-6, -17)], 1.5, I[0], taper=(.3, .3))
        for x, y in ((-19, -9), (-11, -15.6), (-1, -18), (-16, 12), (-9, 14), (24, -14)):
            box(p, x, y, 2.6, 2.6, I[4])
        ear(p)
    horn(p); p.lw = lw; p.pop(); p.pop()


# ---------------------------------------------------------------- what he carries
def cleaver(p, s):
    x, y = s.near_hand; p.push(0, 0, 0, S); lw = p.lw; p.lw = 1.2; p.push(x, y, s.wa); I = IRON
    if s.back and s.wa > 114:                                                 # dragged with the edge up, swung with the edge first
        p.c.scale(-1, 1)
    panel(p, [(-15, -60, 1), (15, -60, 1), (15, 118, 1), (-15, 118, 1)], 'lea', step=2, shade=[[(3, -70), (20, -70), (20, 130), (3, 130)]])
    for yy in range(-40, 116, 22):
        p.stroke([(-17, yy + 6), (0, yy), (17, yy - 6)], 6, M.lea[4], taper=(1, .6))
    p.part([(-20, 112, 1), (20, 112, 1), (26, 132), (0, 154, 1), (-26, 132)], I[2], shadow=I[1], line=2.6, shade=[[(2, 108), (30, 108), (30, 160), (2, 160)]])
    b = [(-46, -56, 1), (-52, -140), (-60, -300), (-68, -436, 1), (-20, -466), (50, -474), (108, -456, 1), (116, -412, 1), (92, -398, 1), (118, -378, 1), (122, -300), (118, -268, 1), (82, -252, 1), (98, -238, 1), (92, -226, 1), (116, -208, 1), (112, -172, 1), (96, -166, 1), (108, -150, 1), (98, -96), (60, -58, 1)]
    p.part(b, I[2], shadow=I[1], lit=I[3], line=3.4, shade=[[(-60, -40), (-72, -440), (-24, -440), (-22, -240), (-16, -40)], [(-20, -300), (10, -320), (20, -200), (0, -100), (-20, -100)]], light=[[(-4, -430), (30, -446), (44, -300), (30, -120), (18, -200), (20, -330)]])
    path = curve(b); p.c.save(); p.c.clipPath(path, doAntiAlias=False)
    p.fill([(108, -470, 1), (90, -446), (94, -412), (72, -398, 1), (96, -372), (100, -300), (96, -274), (60, -252, 1), (92, -204), (92, -178), (78, -166, 1), (86, -148), (78, -100), (46, -56, 1), (62, -50), (140, -100), (140, -470)], I[4])
    p.stroke([(90, -446), (94, -412), (72, -398, 1), (96, -372), (100, -300), (96, -274), (60, -252, 1), (92, -204), (92, -178), (78, -166, 1), (86, -148), (78, -100), (46, -56)], 5, I[1], taper=(.5, .5))
    for q, w in (([(124, -352), (92, -346), (60, -330), (18, -334)], 17), ([(124, -326), (84, -322), (40, -308), (-8, -312)], 12), ([(124, -300), (90, -300), (64, -290)], 14), ([(124, -196), (84, -190), (44, -178), (20, -182)], 13), ([(116, -440), (84, -432), (50, -436)], 13)):
        p.stroke(q, w, '4a0a14', taper=(1, .2), peak=.05); p.stroke([(a, c - 2) for a, c in q[:3]], w * .55, '8a1420', taper=(1, .2), peak=.05)
    p.c.restore()
    p.part([(-42, -404), (-20, -418), (4, -404), (2, -374), (-20, -362), (-42, -376)], INK, line=2.6, line_col=I[0])
    for q in ([(-40, -330), (-10, -300), (-18, -270)], [(-30, -220), (4, -190)], [(-44, -160), (-20, -130), (-26, -104)]):
        p.stroke(q, 7, I[0], taper=(.2, .2)); p.stroke([(a + 6, c + 3) for a, c in q], 4, I[3], taper=(.2, .2))
    p.part([(-58, -74, 1), (66, -70, 1), (64, -44, 1), (-56, -44, 1)], I[1], shadow=I[0], lit=I[3], line=3, shade=[[(-60, -56), (70, -56), (70, -40), (-60, -40)]], light=[[(-54, -72), (40, -70), (40, -64), (-54, -65)]])
    for x_ in (-42, 0, 44):
        box(p, x_ - 5, -66, 10, 10, I[4])
    p.pop(); fist(p, s.near_hand, s.wa if not s.back else s.wa, grip=True, s=1.0) if not s.back else back_fist(p, s)
    p.lw = lw; p.pop()


def back_fist(p, s):
    p.push(s.near_hand[0], s.near_hand[1], s.wa); d, c, l = tone('skin')
    p.part([(-38, -34), (0, -46), (36, -34), (44, 6), (30, 40), (-26, 42), (-44, 8)], c, shadow=d, line=2.6, shade=[[(0, -50), (50, -40), (50, 50), (-50, 50), (-10, 20)]], light=[[(-32, -26), (-4, -38), (0, -22), (-26, -8)]], lit=l)
    for y in (-22, -2, 18):
        p.stroke([(-40, y), (-20, y + 2), (0, y - 2)], 6, d, taper=(.8, .2))
    p.pop()


def door(p, s):
    """Half of the gate he is named after: oak planks, iron bands, the ring still in it."""
    x, y = s.far_hand; b = s.back; p.push(0, 0, 0, S); lw = p.lw; p.lw = 1.2
    p.push(x + (26 if not b else -16), y + 6, (s.lean * .22 - 4 if s.lean < 50 else -34) if not b else s.lean * .22); W, I = M.lea, IRON
    tops = [(-124, -204), (-84, -250), (-38, -236), (6, -268), (52, -222), (94, -196), (128, -150)]
    ends = [212, 236, 206, 240, 222, 196]
    if b:                                                                      # seen from inside
        p.c.scale(-1, 1)
    for i in range(6):
        x0, x1 = tops[i][0], tops[i + 1][0]; t0, t1 = tops[i][1], tops[i + 1][1]; e = ends[i]
        m = (x0 + x1) / 2; far = b
        pts = [(x0, t0 + 18, 1), (x0 + 12, t0 - 14 + i % 3 * 8, 1), (m - 4, t0 + 22, 1), (m + 8, min(t0, t1) - 10 + i % 2 * 16, 1), (x1 - 6, t1 + 14, 1), (x1, t1 + 26, 1), (x1, e - 16, 1), (m + 8, e + 6, 1), (m - 4, e - 18, 1), (x0 + 8, e + 10 - i % 3 * 10, 1), (x0, e - 20, 1)]
        k = 2 if far or i in (2, 4) else 3
        p.part(pts, W[k], shadow=W[k - 1], lit=W[k + 1], line=3, line_col=W[0], shade=[[(x1 - 12, -300), (x1 + 6, -300), (x1 + 6, 300), (x1 - 9, 300)], [(x0 - 4, 150), (x1 + 4, 170 - i * 6), (x1 + 4, 260), (x0 - 4, 260)]], light=[[(x0 + 3, t0), (x0 + 12, t0), (x0 + 11, 120), (x0 + 3, 130)]] if i not in (2, 4) else [])
        R = np.random.default_rng(i + 3)
        for j in range(3):
            yy = R.uniform(-170, 170); xx = R.uniform(x0 + 14, x1 - 12); p.stroke([(xx, yy - 34), (xx + 4, yy), (xx - 2, yy + 34)], 5, W[k - 1], taper=(.1, .1))
    if not b:
        paint = M.accent                                                       # the crest of whoever lost the gate, clawed through
        p.fill([(-46, -86), (0, -104), (46, -86), (44, -8), (0, 34, 1), (-44, -8)], paint[2]); p.fill([(-30, -72), (0, -84), (0, 14, 1), (-28, -14)], paint[3]); p.fill([(-6, -78, 1), (6, -78, 1), (6, -52, 1), (28, -52, 1), (28, -40, 1), (6, -40, 1), (6, 6, 1), (-6, 6, 1), (-6, -40, 1), (-28, -40, 1), (-28, -52, 1), (-6, -52, 1)], M.gold[2])
    for y0, y1 in ((-150, -112), (110, 150)):
        p.part([(-134, y0 + 6, 1), (0, y0, 1), (124, y0 + 14, 1), (132, y1 + 8, 1), (0, y1, 1), (-136, y1 + 4, 1)], I[2 if not b else 1], shadow=I[1 if not b else 0], lit=I[3], line=3, shade=[[(-140, y1 - 12), (0, y1 - 14), (140, y1 - 4), (140, y1 + 14), (-140, y1 + 14)]], light=[[(-126, y0 + 12), (0, y0 + 6), (60, y0 + 10), (60, y0 + 16), (-126, y0 + 19)]])
        for xx in (-112, -62, -14, 34, 84, 112):
            p.part([(xx - 9, y0 + 20), (xx, y0 + 11), (xx + 9, y0 + 20), (xx, y0 + 29)], I[4 if not b else 2], shadow=I[1], line=2.2, shade=[[(xx + 1, y0 + 8), (xx + 12, y0 + 16), (xx + 4, y0 + 32)]])
    if not b:
        p.part([(60, 10), (84, 0), (106, 14), (108, 44), (84, 60), (60, 46)], I[1], line=3, line_col=INK); p.part([(70, 20), (84, 13), (97, 22), (98, 40), (84, 48), (70, 40)], W[2], line=2, line_col=I[0]); box(p, 76, -8, 16, 16, I[4])
        for a, q in (((-104, -70), (-30, 70)), ((-74, -84), (2, 60)), ((-42, -92), (30, 44))):       # claws
            m = mid(a, q, .5); p.stroke([a, (m[0] + 6, m[1] - 4), q], 13, W[0], taper=(.1, .1)); p.stroke([(a[0] - 7, a[1] + 4), (m[0] - 3, m[1]), (q[0] - 6, q[1])], 5, W[4], taper=(.1, .1))
        for ax, ay, r in ((-96, 66, 62), (18, 84, 36)):                         # arrows nobody has pulled out
            p.push(ax, ay, r); box(p, -5, -84, 9, 86, BONE[3]); p.part([(-14, -112, 1), (0, -100, 1), (14, -112, 1), (13, -76, 1), (0, -66, 1), (-13, -76, 1)], BONE[4], shadow=BONE[2], line=2.4, shade=[[(1, -120), (20, -120), (20, -60), (1, -60)]]); p.pop()
        p.part([(-140, -176, 1), (-120, -190, 1), (-112, -100, 1), (-136, -92, 1)], I[1], shadow=I[0], line=2.8, shade=[[(-122, -190), (-108, -190), (-108, -90), (-122, -90)]])                 # the torn hinge
    else:
        p.part([(-116, -10, 1), (110, -26, 1), (112, 22, 1), (-114, 36, 1)], W[3], shadow=W[1], lit=W[4], line=3, shade=[[(-120, 16), (116, 2), (116, 40), (-120, 44)]], light=[[(-110, -4), (100, -19), (100, -12), (-110, 4)]])
    p.pop()
    if not b:                                                                   # knuckles over the edge
        p.push(x - 112, y + 4, 0); d, c, l = tone('skin')
        for i, yy in enumerate((-36, -12, 12, 35)):
            p.part([(-26, yy - 11), (14, yy - 12), (24, yy), (14, yy + 10), (-26, yy + 10)], c, shadow=d, lit=l, line=2.6, shade=[[(-30, yy + 2), (30, yy + 1), (30, yy + 14), (-30, yy + 14)]], light=[[(-4, yy - 9), (12, yy - 9), (14, yy - 3), (-4, yy - 3)]])
        p.pop()
    p.lw = lw; p.pop()


PARTS = dict(body_chief=(body, {}), head_chief=(helm_head, dict(snap=True)), head_chief_bare=(bare_head, dict(snap=True)), off_door=(door, dict(snap=True, off=True)), main_cleaver=(cleaver, dict(snap=True, weapon=True)))
ORDER = dict(body_chief=(0, 0), head_chief=(4, 4), head_chief_bare=(4, 4), off_door=(6, -3), main_cleaver=(7, 7))


def canvas(fn, s):
    """Material numbers on the whole cell, -1 where empty."""
    from pix import paint, clean, edge

    def d(p):
        p.push(CELL / 2 * UNIT + s.shift[0] * S, (CELL - FOOT) * UNIT + s.shift[1] * S); p.push(0, 0, s.rot); fn(p, s); p.pop(); p.pop()
    return edge(clean(paint(d, CELL, CELL, n=4)))


def whole(names, st, f, back=False):
    out = np.full((CELL, CELL), -1)
    for k in sorted(names, key=lambda k: ORDER[k][int(back)]):
        a = canvas(PARTS[k][0], pose(st, f, back)); out = np.where(a >= 0, a, out)
    return out


if __name__ == '__main__':
    import re, json
    from PIL import Image
    from pix import rgba
    t = open(__file__.rsplit('/', 1)[0] + '/../../render/hero/Palettes.gd' if '/' in __file__ else '../../render/hero/Palettes.gd').read()
    env = {n: json.loads(v) for n, v in re.findall(r'const (\w+): Array = (\[.*?\])\n', t)}
    m = eval(re.search(r'"chieftain": (\[.*\]),\n', t).group(1), env)
    cols = ['0e0b14'] + [x for q in m[:5] for x in q] + env['LEATHER'] + m[6] + env['GOLD'] + m[5] + env['BLOOD']
    pal = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in cols], np.uint8)
    z = float(sys.argv[2]) if len(sys.argv) > 2 else 1; which = sys.argv[3] if len(sys.argv) > 3 else 'idle:0,walk:2,weapon_swing:2,weapon_swing:4,bidle:0,attack:4,cast:3,-idle:3,bweapon_swing:4,death:5'
    full = ['body_chief', 'head_chief', 'off_door', 'main_cleaver']; ims = []
    for q in which.split(','):
        names = full if q[0] != '-' else ['body_chief', 'head_chief_bare']; q = q.lstrip('-'); back = q[0] == 'b' and not q.startswith('block'); st, f = q[1 if back else 0:].split(':')
        ims.append(rgba(whole(names, st, int(f), back), pal)[190:, 70:570])
    c = 5 if len(ims) > 4 else len(ims); ims += [np.zeros_like(ims[0])] * (-len(ims) % c)
    o = np.vstack([np.hstack(ims[i:i + c]) for i in range(0, len(ims), c)])
    im = Image.new('RGBA', (o.shape[1], o.shape[0]), (63, 69, 80, 255)); im.alpha_composite(Image.fromarray(o)); im.resize((int(im.width * z), int(im.height * z)), 0).convert('RGB').save(sys.argv[1])
