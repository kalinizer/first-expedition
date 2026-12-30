"""Who lives below Floor 10, on a sheet of their own. The drowned are people the water kept: the goblins' bare limbs on a longer
skeleton, with weed, barnacles and what is left of a uniform. The drakes are one animal in five sizes, drawn whole like the warg:
low hips, a neck that does the hunting, a tail that does the rest."""
from monsters import *
from sets.beasts import beast, upright
import sets.goblins as gob
import held, math

DEAD = dict(leg=.95, spine=.97, arm=1.06, hunch=15.0, wide=1.0)
W = M.hair              # weed on the drowned, crest and pale side on the drakes


# ---------------------------------------------------------------- the drowned
def weed(p, x, y, L, seed, w=15, sway=0.0):
    """Two or three ribbons that hang and never quite dry."""
    R = np.random.default_rng(seed)
    for i in range(3):
        l = L * R.uniform(.6, 1.0); dx = (i - 1) * w * 1.1; q = sway * .6 + R.uniform(-12, 12); c = W[2 if i % 2 else 3]
        p.part([(x + dx - w * .5, y, 1), (x + dx + w * .5, y - 3, 1), (x + dx + w * .7 + q * .4, y + l * .4), (x + dx + w * .2 + q * .5, y + l * .65), (x + dx + w * .5 + q, y + l, 1), (x + dx - w * .5 + q * .6, y + l * .7), (x + dx - w * .2 + q * .3, y + l * .35)], c, shadow=W[1], line=2.2,
               shade=[[(x + dx + 1, y), (x + dx + w, y), (x + dx + w + q, y + l), (x + dx + 2 + q * .6, y + l * .6)]])


def barnacles(p, pts, r=11):
    for x, y in pts:
        p.part([(x - r, y + r * .6, 1), (x - r * .5, y - r * .7, 1), (x + r * .5, y - r * .8, 1), (x + r, y + r * .6, 1)], BONE[3], shadow=BONE[2], line=2, shade=[[(x, y - r), (x + r, y - r), (x + r, y + r), (x, y + r)]]); box(p, x - r * .3, y - r * .7, r * .6, r * .5, INK)


def drowned(p, s, kind=''):
    b = s.back; robe = kind == 'robe'; mail = kind == 'mail'
    long = 330 if robe else 210 if mail else 190
    rags(p, s, -58, 70, long, 40 if robe else 22, 'cloth', 71, 3, far=True, leg=.5)
    leg_raw(p, s, True, r=(44, 27, 30, 17)); arm_raw(p, s, True, r=(36, 24, 31, 17))
    if mail or robe:
        limb(p, s.far_sh, s.far_elbow, 44, 36, 'steel' if mail else 'cloth', True)
    claw(p, s.far_hand, turn(s.far_elbow, s.far_hand), True, s=1.14)
    leg_raw(p, s, False, r=(44, 27, 30, 17), wrap=None if mail else (.4, .56))
    if mail:
        bracer(p, s.near_knee, s.near_foot, 'steel', False, .10, .80, (36, 27))
    trunk(p, s, 1.02, belly=22)                                                          # the water has not all run out of him
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(1.02, s.build['spine'])
    if mail:
        r = M.steel
        p.part([(-108, 26), (-92, -30), (-30, -58), (46, -56), (92, -18), (100, 60), (82, 150), (88, 262, 1), (60, 250, 1), (30, 276, 1), (0, 254, 1), (-34, 278, 1), (-60, 252, 1), (-86, 266, 1), (-82, 150)], r[1], shadow=r[0], lit=r[2], line=3, shade=[[(30, -60), (110, -20), (110, 290), (20, 290), (50, 120)], [(-100, 200), (0, 226), (90, 200), (90, 290), (-100, 290)]], light=[[(-96, 10), (-80, -26), (-30, -46), (-40, -10), (-70, 40)]])
        for y in range(10, 240, 34):                                                       # rows of rings, some of them gone
            for x in range(-70 + (y // 34 % 2) * 14, 74, 28):
                if (x * 7 + y * 3) % 5:
                    p.fill([(x - 7, y, 1), (x + 5, y - 2, 1), (x + 4, y + 7, 1), (x - 6, y + 8, 1)], r[2 if x < 20 else 0])
        if not b:
            panel(p, [(-40, -40, 1), (38, -46, 1), (52, 30), (44, 190, 1), (20, 176, 1), (2, 206, 1), (-22, 180, 1), (-44, 196, 1), (-50, 40)], 'accent', step=2, shade=[[(10, -50), (60, -50), (60, 210), (0, 210), (24, 90)]])
            p.part([(-20, 50), (0, 32), (22, 50), (16, 92, 1), (0, 108, 1), (-16, 92, 1)], M.gold[2], shadow=M.gold[1], line=2.2, shade=[[(2, 30), (30, 40), (20, 110), (2, 110)]])      # a bell on his chest
    elif robe:
        p.part([(-118, 60), (-100, -14), (-48, -60), (40, -60), (92, -20), (98, 60), (84, 160), (92, 300), (-88, 300), (-80, 170)], M.cloth[2], shadow=M.cloth[1], lit=M.cloth[3], line=3, shade=[[(26, -66), (120, -20), (120, 310), (14, 310), (44, 180), (50, 60)], [(-60, 40), (-46, 140), (-56, 290), (-36, 200), (-30, 90)]], light=[[(-104, 40), (-88, -8), (-44, -46), (-28, -40), (-66, 20), (-84, 70)]])
        if not b:
            panel(p, [(-64, -46, 1), (-26, -56, 1), (16, 60), (30, 270, 1), (6, 290, 1), (-14, 80)], 'accent', step=2, line=2.4); panel(p, [(64, -48, 1), (36, -56, 1), (16, 60), (30, 270, 1), (52, 288, 1), (46, 80)], 'accent', step=3, line=2.4)
    else:
        q = [(-114, 50), (-98, -14), (-56, -52), (-30, -46, 1), (-40, 40), (-26, 130), (-40, 236, 1), (-62, 214, 1), (-84, 240, 1), (-86, 150)] if not b else [(-104, 30), (-88, -34), (-20, -62), (50, -58), (102, -22), (106, 50), (84, 140), (70, 230, 1), (40, 206, 1), (10, 240, 1), (-20, 208, 1), (-62, 236, 1), (-88, 130)]
        panel(p, q, 'cloth', shade=[[(-120, 110), (-60, 140), (-30, 130), (-30, 250), (-100, 250)]] if not b else [[(30, -70), (120, -30), (120, 250), (22, 250), (60, 90), (50, 10)]], light=[[(-100, 40), (-88, -8), (-60, -36), (-54, -16), (-82, 40)]])
        if not b:
            panel(p, [(58, -48, 1), (92, -4), (90, 70), (66, 130), (76, 220, 1), (50, 200, 1), (52, 90), (62, 20)], 'cloth', step=1)
    barnacles(p, [(-66, 20), (-50, 42), (-72, 52)] if not b else [(40, 60), (56, 84), (30, 92)])
    p.pop()
    rags(p, s, -66, 50 if not b else 70, long + 10, 44 if robe else 24, 'cloth', 74, 4 if robe else 3, leg=.6)
    cord(p, s, 70, 'lea', trophies=(('bag', 26),) if not b else (('bag', -30),)); hx, hy = s.hip
    weed(p, hx - 34, hy - 8, 170, 5, sway=-s.wind); weed(p, hx + 44, hy - 4, 120, 9, 12, sway=-s.wind)
    arm_raw(p, s, False, r=(38, 25, 32, 18)); e, w = s.near_elbow, wrist(s.near_elbow, s.near_hand)
    if mail or robe:
        limb(p, s.near_sh, s.near_elbow, 48, 39, 'steel' if mail else 'cloth', False, folds=((.4, -.9, .5, .14),))
    if mail:
        bracer(p, e, w, 'steel', False, .22, .92, (34, 26)); x, y = s.near_sh; gob.scrap(p, x - (20 if not b else -16), y - 10, max(-40, min(40, turn(s.near_sh, e) * .5)), 1.1, False, spikes=False); barnacles(p, [(x - 34, y - 26), (x - 12, y - 40)], 12)
    else:
        bands(p, e, w, (.5, .66), False, 25, 'cloth', 3, 12)
    x, y = s.near_sh; weed(p, x - 6, y - 26, 150, 3, 14, sway=-s.wind)


def face(p, s):
    """Swollen lids, no lips, a jaw that has come loose. The light in the eyes is the water's."""
    p.part([(-11, 3), (-12, -5), (-8, -12), (0, -15), (8, -13), (12, -7, 1), (11.6, -2), (14.6, 1.6, 1), (12.4, 3.4, 1), (12.8, 8), (11, 14.6), (5, 18.4), (-2, 16), (-8, 9)], G[3], shadow=G[2], line=.36, lit=G[4],
           shade=[[(-13, 2), (-6, 3), (-2, 9), (4, 12), (13, 11), (13, 20), (-13, 20)], [(-1, 3), (6, 4), (5, 9), (0, 8)], [(-13, -6), (-9, -8), (-8, 1), (-13, 3)]], light=[[(-7, -10), (0, -13.4), (6, -12), (0, -9)]])
    p.fill([(-.6, -5.6), (3, -7), (7.6, -5), (7.4, .4), (3, 1.8), (-.4, -.6)], INK); p.fill([(9.2, -5, 1), (12, -5.6), (12, -.4), (9.4, .2)], INK)
    if not s.blink:
        box(p, 2.4, -4, 3, 2.8, M.glow[2]); box(p, 3.2, -3.4, 1.6, 1.6, M.glow[4]); box(p, 9.8, -3.8, 1.8, 2.4, M.glow[3])
    d = 3.2 if s.mouth else 1.2
    p.fill([(1, 7.4, 1), (6, 6.6), (12, 7.4, 1), (12, 9.6 + d), (6, 11.4 + d), (1.6, 10 + d)], INK)
    for x in (2.6, 5.4, 8.2, 10.6):
        box(p, x, 7, 1.6, 2.2, BONE[4])
    for x in (4, 7.2):
        box(p, x, 9 + d, 1.6, 2, BONE[3])


def back_of(p, s):
    p.part([(-10, 0), (-11, -7), (-6, -14), (2, -15.4), (9, -12), (12, -5), (11, 4), (7, 12), (-3, 12), (-9, 7)], G[2], shadow=G[1], line=.34, lit=G[3], shade=[[(4, -16), (14, -10), (14, 14), (2, 14), (6, 0)]])


def lank(p, s, long=1.0, seed=2):
    """Hair, or weed. By now it is the same thing."""
    f = -s.wind * .05; b = s.back
    for x, y, a, l, c in (((-9, -8, -16, 22, 1), (-6, -12, -13, 26, 2), (-1, -14, -8, 16, 3), (8, -12, 13, 9, 2)) if not b else ((-8, -8, -12, 22, 1), (8, -9, 12, 20, 1), (3, -13, 6, 26, 2), (-3, -13, -5, 28, 3))):
        p.part([(x - 3, y + 3, 1), (x - 2, y - 2), (x + 3, y - 1, 1), (a + 3 + f, y + l * .5 * long), (a + 1 + f * 2, y + l * long, 1), (a - 2.4 + f, y + l * .6 * long)], W[c], shadow=W[max(0, c - 1)], line=.34, shade=[[(x + 1, y), (x + 4, y), (a + 4 + f, y + l), (a + f, y + l * .6)]])
    p.part([(-11, -3), (-11, -10), (-5, -16), (3, -17), (10, -13), (12, -8, 1), (6, -10.6, 1), (3, -8, 1), (-1, -10.6, 1), (-5, -5, 1), (-8, 0, 1)] if not b else [(-11, 0), (-11, -9), (-5, -16), (4, -17), (11, -11), (12, 0, 1), (7, -3, 1), (3, 5, 1), (0, -2, 1), (-5, 6, 1), (-7, -1, 1)], W[2], shadow=W[1], lit=W[3], line=.34, light=[[(-9, -8), (-4, -14), (2, -15), (-2, -11), (-7, -6)]])


def head_of(p, s, kind=''):
    lw = p.lw; p.lw = 1.3; on_head(p, s, 0, -3); b = s.back; r = M.steel
    if kind == 'helm':
        weedy = ((-9, 4, -14, 20), (-6, 6, -8, 17))
        for x, y, a, l in weedy:
            p.part([(x - 2, y, 1), (x + 2, y, 1), (a + 1.6, y + l * .6), (a, y + l, 1), (a - 1.4, y + l * .5)], W[2], shadow=W[1], line=.3)
        p.part([(-12.6, 10, 1), (-13.4, -4), (-9, -14), (0, -18), (9, -14.6), (13.4, -5), (15.6, 2, 1), (13, 13, 1), (7, 17, 1), (-2, 13, 1)], r[2], shadow=r[1], lit=r[4], line=.38, shade=[[(3, -20), (17, -12), (17, 20), (0, 20), (8, 4), (7, -8)], [(-14, 6), (-4, 9), (4, 14), (4, 20), (-14, 16)]], light=[[(-11, -4), (-7, -12), (0, -16), (0, -13), (-6, -8), (-9, -1)]])
        p.part([(-2.4, -18, 1), (3, -18.6, 1), (5, -7, 1), (-.6, -7, 1)], M.gold[2], shadow=M.gold[1], line=.3)
        if not b:
            p.fill([(-1, -5.6, 1), (14.4, -3.6, 1), (14.8, -.2, 1), (-1, .2, 1)], INK)
            if not s.blink:
                box(p, 3, -4, 3.2, 2.6, M.glow[3]); box(p, 3.8, -3.6, 1.4, 1.6, M.glow[4]); box(p, 10.4, -3.4, 2, 2.2, M.glow[3])
            for x, y in ((5, 5), (8.6, 5.4), (6.6, 9), (10.4, 9)):
                box(p, x, y, 1.5, 1.8, INK)
        for x, y in ((-7, -6), (-9.6, -2), (-5, -2)):
            box(p, x, y, 2.2, 2.2, BONE[3]); box(p, x + .6, y + .4, 1, 1, INK)
    elif kind == 'hood':
        C = M.cloth
        if not b:
            face(p, s)
        else:
            back_of(p, s)
        p.part([(13.6, -8, 1), (9, -16), (0, -21), (-9, -17), (-14, -6), (-14, 8), (-17, 18, 1), (-8, 16, 1), (-3, 21, 1), (0, 15, 1), (-5, 8), (-6, 0), (-2, -7), (5, -10), (11, -8.6)] if not b else [(-13, 16, 1), (-14, -4), (-9, -17), (0, -21), (9, -16), (14, -4), (14, 15, 1), (7, 13, 1), (1, 20, 1), (-6, 14, 1)], C[2], shadow=C[1], lit=C[3], line=.38,
               shade=[[(-16, 6), (-10, 6), (-7, -4), (-2, -10), (6, -13), (14, -8), (6, -6), (-4, 2), (-2, 22), (-18, 22)]] if not b else [[(2, -22), (16, -12), (16, 22), (2, 22), (7, 0)]], light=[[(-12, -6), (-8, -15), (0, -19), (4, -17), (-4, -13), (-9, -4)]])
        for x, y, h in ((-9, -16, 6), (-3, -20, 9), (4, -19.6, 7)):                         # a crown of coral, or candles once
            p.part([(x - 1.6, y + 2, 1), (x + 1.8, y + 2, 1), (x + 1.4, y - h, 1), (x - 1, y - h + 1.4, 1)], M.accent[3], shadow=M.accent[1], line=.3, shade=[[(x + .4, y + 2), (x + 3, y + 2), (x + 3, y - h), (x + .4, y - h)]])
    elif b:
        back_of(p, s); lank(p, s, 1.0 if kind else .62)
    else:
        face(p, s); lank(p, s, 1.0 if kind else .62)
    off_head(p); p.lw = lw


def held_by_dead(p, s, kind):
    grip = lambda p, at, rot: claw(p, at, rot, grip=True, s=1.14)
    if kind == 'bow':
        held.draw(p, s, kind, grip); return
    if kind in ('staff', 'spear') and round(s.wa / 9) * 9 in (207, 153):
        s.wa = 6 if not s.back else -6
    x, y = s.near_hand; p.push(x, y, s.wa); held.WEAPONS[kind](p); p.pop(); grip(p, s.near_hand, s.wa)


def tower_door(p, s):
    """A cellar door with the ring still on it."""
    x, y = s.far_hand; p.push(x, y, s.lean * .3, 1.12)
    for i, x in enumerate((-74, -25, 24)):
        t, bt = (-150, -166, -146)[i], (150, 164, 146)[i]
        panel(p, [(x, t, 1), (x + 48, t - 8, 1), (x + 48, bt, 1), (x + 20, bt + 10, 1), (x, bt - 6, 1)], 'under' if not s.back else 'lea', step=(2, 3, 2)[i], shade=[[(x + 32, t - 20), (x + 60, t - 20), (x + 60, bt + 20), (x + 28, bt + 20)]])
    for y in (-104, 84):
        panel(p, [(-82, y - 12, 1), (80, y - 18, 1), (80, y + 10, 1), (-82, y + 16, 1)], 'steel', step=2)
    if not s.back:
        p.part([(-26, -6), (0, -30), (26, -6), (20, 24), (0, 32), (-20, 24)], M.gold[2], shadow=M.gold[1], line=2.4); p.fill([(-12, -4), (0, -16), (12, -4), (8, 14), (-8, 14)], M.under[1])
        barnacles(p, [(-58, 40), (-40, 58), (-64, 66), (46, -60), (54, -40)], 13); weed(p, 40, 90, 90, 4, 13, -s.wind)
    p.pop()


# ---------------------------------------------------------------- drakes
def tube(p, pts, w0, w1, ramp='skin', far=False, belly=None, swell=0.0, line=2.8):
    """A neck or a tail: a line with a width. belly: a ramp for the plates along its under side."""
    P, T = sample(curve(pts, False), 7); n = len(P); t = np.linspace(0, 1, n); N = np.stack([T[:, 1], -T[:, 0]], 1)
    w = (w0 + (w1 - w0) * t ** .85) * (1 + swell * np.sin(t * math.pi)); a, b = P + N * w[:, None], P - N * w[:, None]
    k = max(1, n // 12); idx = list(range(0, n - 1, k)) + [n - 1]
    d, c, l = tone(ramp, far); low = 1 if N.mean(0)[1] > 0 else -1
    lo = lambda q: [tuple(P[i] + N[i] * w[i] * low * q) for i in idx]
    q = [tuple(a[i]) for i in idx] + [tuple(b[i]) for i in idx[::-1]]

    def inner(p):
        if belly:
            B = M.__getattr__(belly); p.fill(lo(.38) + lo(1.6)[::-1], B[2 if far else 3])
            for i in idx[1:]:
                p.stroke([tuple(P[i] + N[i] * w[i] * low * .38), tuple(P[i] + N[i] * w[i] * low * 1.2)], 6, B[1 if far else 2], taper=(1, 1))
    p.part(q, c, shadow=d, lit=l, line=line, shade=[lo(.12) + lo(1.6)[::-1]], light=[] if far else [lo(-.92) + lo(-.56)[::-1]], inner=inner)
    return P, N * -low, w


def ridge(p, P, N, w, h, step, ramp='hair', far=False, taper=.5):
    r = M.__getattr__(ramp)
    for j, i in enumerate(range(step // 2, len(P) - 2, step)):
        k = h * (1 - taper * i / len(P)) * (1.0 if j % 2 else .7); o = P[i] + N[i] * w[i] * .8; t = np.array([-N[i][1], N[i][0]]); t = t if t[0] < 0 else -t
        p.part([(*(o - t * k * .34), 1), (*(o + t * k * .34), 1), (*(o + N[i] * k + t * k * .55), 1)], r[2 if not far else 1], shadow=r[1 if not far else 0], line=2.2, shade=[[tuple(o - t * k * .4), tuple(o), tuple(o + N[i] * k + t * k * .5), tuple(o + N[i] * k - t * k * .5)]])


def scaly_leg(p, top, foot, H, hind, far, r, ramp='skin'):
    side = -1 if hind else 1
    ank = (foot[0] - (r * .3), foot[1] - r * .7); knee = rig.two_bones(top, ank, H * .56, H * .56, -side if hind else -1)
    limb(p, top, knee, r * (1.35 if hind else 1.1), r * .72, ramp, far, bulge=.16); limb(p, knee, ank, r * .72, r * .46, ramp, far, bulge=.1)
    d, c, l = tone(ramp, far); x, y = foot; k = r / 30
    p.part([(x - 26 * k, y - 30 * k), (x + 6 * k, y - 32 * k), (x + 44 * k, y - 14 * k), (x + 50 * k, y, 1), (x - 30 * k, y, 1)], c, shadow=d, line=2.4, shade=[[(x - 34 * k, y - 9 * k), (x + 54 * k, y - 7 * k), (x + 54 * k, y + 8), (x - 34 * k, y + 8)]])
    for t in (8, 27, 46):
        p.part([(x + t * k - 6 * k, y - 14 * k, 1), (x + t * k + 22 * k, y, 1), (x + t * k - 6 * k, y, 1)], BONE[3 if far else 4], shadow=BONE[2], line=1.8)


def wing(p, x, y, k, o, ramp, far, torn=0):
    """A hand with skin between its fingers. o: 0 folded, 1 spread."""
    d, c, l = tone('skin' if ramp != 'hair' else 'hair', far); m = M.accent if ramp != 'hair' else M.hair; ms = (1, 2, 3) if not far else (0, 1, 2)
    if ramp == 'hair':
        ms = (2, 3, 4) if not far else (1, 2, 3)
    at = lambda u, v: (x + u * k, y + v * k)
    el, wr = at(-70 - 20 * o, -120 - 40 * o), at(-10 - 50 * o, -270 - 110 * o)
    tips = [at(-150 - 210 * o, -300 - 180 * o), at(-250 - 230 * o, -160 - 170 * o), at(-300 - 160 * o, -10 - 110 * o), at(-250 - 60 * o, 70 - 40 * o)]
    root = at(-150, 26)
    edge_ = [(*wr, 1), (*tips[0], 1)]
    for u, v in zip(tips, tips[1:] + [root]):                                               # the hem hangs in between the fingers
        mx, my = (u[0] + v[0]) / 2, (u[1] + v[1]) / 2; edge_ += [(mx + (wr[0] - mx) * .26, my + (wr[1] - my) * .26), (*v, 1)]
    pts = edge_ + [at(-20, 10)]

    def inner(p):
        for a, t in enumerate(tips):
            p.fill([wr, t, ((t[0] + (tips + [root])[a + 1][0]) / 2, (t[1] + (tips + [root])[a + 1][1]) / 2), ((wr[0] * .7 + t[0] * .3), (wr[1] * .7 + t[1] * .3) + 20 * k)], m[ms[0]])
        for a in range(torn):
            u = tips[a + 1]; q = (u[0] + (wr[0] - u[0]) * (.30 + a * .12) + 26 * k, u[1] + (wr[1] - u[1]) * (.30 + a * .12) + 30 * k); p.stroke([(q[0] - 20 * k, q[1] - 16 * k), q, (q[0] + 26 * k, q[1] + 10 * k)], 15 * k, m[ms[2]], taper=(.1, .1))
    p.part(pts, m[ms[1]], shadow=m[ms[0]], line=3, inner=inner)
    for t in tips:
        p.stroke([wr, ((wr[0] + t[0]) / 2 - 8 * k, (wr[1] + t[1]) / 2 - 14 * k), t], 15 * k, c, taper=(1, .3), peak=.1); p.stroke([wr, ((wr[0] + t[0]) / 2 - 8 * k, (wr[1] + t[1]) / 2 - 18 * k), t], 5 * k, l, taper=(1, .1), peak=.1)
    limb(p, at(0, 0), el, 34 * k, 24 * k, 'skin' if ramp != 'hair' else 'hair', far); limb(p, el, wr, 24 * k, 16 * k, 'skin' if ramp != 'hair' else 'hair', far)
    p.part([(wr[0] - 12 * k, wr[1] + 6 * k, 1), (wr[0] + 14 * k, wr[1] + 4 * k, 1), (wr[0] + 40 * k, wr[1] - 46 * k, 1)], BONE[4 if not far else 3], shadow=BONE[2], line=2.2)


def snout(p, x, y, rot, k, jaw, shut, horns=1.0, glow=0.0, pale=False):
    """A long wedge of a head. The lower jaw swings from its hinge."""
    S, ho = M.skin, M.hair; p.push(x, y, rot, k)
    for far in (True, False):                                                                # horns sweep back
        if horns > 0:
            h = horns; c = BONE if not pale or far else ho; dy = -6 if far else 0; dx = 14 if far else 0
            if far:
                p.part([(-20 + dx, -34 + dy, 1), (6 + dx, -46 + dy, 1), (-30 * h + dx, -78 * h + dy), (-96 * h + dx, -92 * h + dy, 1), (-56 * h + dx, -64 * h + dy)], c[3], shadow=c[2], line=2.4)
    p.push(-6, 18, 6 + jaw * 34)
    p.part([(-22, -14, 1), (30, -8), (92, -10), (122, -12, 1), (120, 4), (84, 18), (24, 24), (-18, 16)], S[2], shadow=S[1], line=2.6, shade=[[(-24, 6), (124, 0), (124, 30), (-24, 30)]])
    p.fill([(0, -10, 1), (112, -14, 1), (100, -4), (16, 4)], M.accent[2])
    for tx, h in ((48, 13), (66, 11), (84, 13), (106, 24)):
        p.fill([(tx - 6, -9, 1), (tx + 6, -10, 1), (tx + 1, -10 - h, 1)], BONE[4])
    p.pop()
    if jaw > .35:
        p.fill([(10, 10, 1), (112, 4, 1), (96, 20 + jaw * 34), (20, 26 + jaw * 14)], M.accent[1])
        if glow > 0:
            p.part([(8, 10), (60, 8), (92, 16 + jaw * 14), (50, 26 + jaw * 16), (12, 24)], M.glow[2], line=0, light=[[(10, 12), (44, 12), (60, 18 + jaw * 8), (20, 22)]], lit=M.glow[4])
        else:
            p.part([(20, 22), (70, 18), (104, 30 + jaw * 14), (72, 34 + jaw * 12), (26, 32)], M.accent[3], line=0)
    p.part([(-40, -20), (-14, -48), (26, -50), (54, -34, 1), (104, -26), (132, -14), (134, 4, 1), (108, 12), (52, 16), (4, 24), (-32, 24)], S[2], shadow=S[1], lit=S[3], line=2.8,
           shade=[[(-44, 4), (20, 6), (70, 2), (136, -2), (138, 26), (-44, 34)], [(24, -30), (58, -26), (54, -8), (24, -10)]], light=[[(-28, -24), (-8, -42), (24, -44), (44, -32), (10, -30)], [(64, -28), (106, -20), (100, -14), (66, -18)]])
    if pale:                                                                                 # the light took hold of him by the face
        p.fill([(-40, -22), (-12, -50), (14, -52, 1), (2, -30, 1), (12, -14, 1), (-8, 2, 1), (0, 26, 1), (-34, 28)], ho[2]); p.fill([(-40, 4), (-10, 6, 1), (0, 28, 1), (-34, 30)], ho[1])
    p.fill([(112, -16, 1), (124, -14, 1), (120, -6, 1), (112, -8, 1)], INK)
    for tx, h in ((56, 13), (74, 11), (92, 14), (114, 26), (126, 15)):
        p.fill([(tx - 6, 12, 1), (tx + 7, 11, 1), (tx + 1, 14 + h, 1)], BONE[4])
    p.fill([(16, -30, 1), (56, -20, 1), (52, -8), (26, -8)], S[0])
    if not shut:
        p.fill([(24, -25, 1), (52, -18, 1), (46, -9), (30, -10)], M.glow[2]); p.fill([(38, -22, 1), (45, -20, 1), (42, -10, 1), (37, -11, 1)], INK); p.fill([(28, -20, 1), (36, -20, 1), (35, -14, 1), (29, -14, 1)], M.glow[4])
    p.part([(4, -40, 1), (34, -42, 1), (62, -24, 1), (30, -28)], S[3], shadow=S[1], line=2)      # a brow like a lintel
    if horns > 0:
        h = horns; c = BONE if not pale else ho
        p.part([(-26, -30, 1), (6, -44, 1), (-34 * h, -70 * h), (-108 * h, -76 * h, 1), (-62 * h, -50 * h)], c[4], shadow=c[3 if not pale else 2], line=2.6, shade=[[(-30, -26), (-60 * h, -48 * h), (-110 * h, -74 * h), (-50 * h, -60 * h), (-10, -36)]])
        p.part([(-36, -4, 1), (-24, -20, 1), (-66 * h, -26 * h, 1)], c[4], shadow=c[2], line=2.2)
    p.pop()


def reach(s, b):
    """-1 the neck drawn back like a bow, 1 thrown forward."""
    st, i = s.state, min(int(s.frame), 6)
    if st in ('attack', 'weapon_swing', 'shoot', 'cast', 'chop'):
        return (-.3, -.7, -1, .9, 1, .45, .1)[i]
    return {'hit': -.55, 'block': -.85, 'walk': .12 + .12 * math.sin(math.tau * s.frame / 4), 'ready': -.12 + .06 * math.sin(math.tau * s.frame / 6)}.get(st, .05 * math.sin(math.tau * s.frame / 6))


KIN = dict(
    hatchling=dict(big=.86, H=112, thick=.78, neck=.86, head=1.02, leg=21, horns=.42, spine=30, tail=.9),
    spitter=dict(big=1.02, H=140, thick=.76, neck=1.42, head=.92, leg=22, horns=.6, spine=40, tail=1.0, sac=1.0),
    drake=dict(big=1.50, H=206, thick=1.0, neck=.80, head=1.08, leg=33, horns=.9, spine=52, tail=1.0),
    brood_mother=dict(big=2.06, H=172, thick=1.42, neck=1.30, head=.86, leg=36, horns=.9, spine=58, tail=.86, sac=1.25, wing=.62, belly=1, lunge=.34),
    black_dragon=dict(big=2.02, H=214, thick=1.12, neck=1.42, head=.86, leg=36, horns=1.5, spine=54, tail=.80, wing=1.02, pale=True, lunge=.30),
)


def drake(p, s, name):
    K = KIN[name]; b = beast(s); f = b['fall']; H, th, pale = K['H'], K['thick'], K.get('pale', False); hot = s.state == 'block' or (s.state in ('attack', 'cast', 'shoot') and 1 <= s.frame <= 4)
    upright(p, s); p.push(-10 if K['big'] < 2 else -34, 0, 0, K['big']); r = reach(s, b); heavy = min(1.0, 1.3 / K['big'])       # the larger, the less it jumps about
    x0, y0 = b['fwd'] * .8 * heavy * K.get('lunge', 1) - 6, -H + b['low'] * H * .34 + f * (H - 62 * th)
    hip, sho = (x0 - 118, y0 + 6), (x0 + 96, y0 + 2); lp, lr = K['leg'], 'hair' if pale else 'skin'
    feet = [(-138, 0), (-84, 0), (104, 0), (150, 0)]; g = heavy * min(1.0, H / 170)
    F = [(feet[i][0] + b['legs'][i][0] * g + x0 * .2 + f * (74 if i < 2 else 64), -b['legs'][i][1] * g - (16 if i % 2 else 0) - f * (6 if i % 2 else 0)) for i in range(4)]
    o = {'attack': (.6, .8, .95, 1, .9, .7, .5), 'weapon_swing': (.6, .8, .95, 1, .9, .7, .5)}.get(s.state, (.42,) * 7)[min(int(s.frame), 6)] if s.state in ('attack', 'weapon_swing') else dict(block=1.0, hit=.75, walk=.42 + .10 * math.sin(math.tau * s.frame / 8), death=.5 - .5 * f).get(s.state, .38 + .05 * math.sin(math.tau * s.frame / 6))
    wk = K.get('wing', 0)
    if wk:
        wing(p, sho[0] - 2, sho[1] - 50 * th + f * 20, wk, o, 'skin', True, 1)
    scaly_leg(p, (hip[0] + 36, hip[1] + 14), F[1], H, True, True, lp, lr); scaly_leg(p, (sho[0] + 30, sho[1] + 16), F[3], H, False, True, lp)
    q = b['tail'] * 1.6; L = K['tail']; ground = -16                                          # the tail, down to the floor and along it
    T = tube(p, [(hip[0] + 30, hip[1] - 4), (hip[0] - 76 * L, hip[1] + 14 + H * .12), (hip[0] - 170 * L, min(ground - 20, y0 + H * .62) - q * .5), (hip[0] - 262 * L, ground - 14 - q - 24 * (1 - f)), (hip[0] - 330 * L, ground - 40 * (1 - f) - q * 1.6)], 46 * th, 5, lr, belly=None)
    ridge(p, *T, K['spine'] * .8, 6, 'under' if pale else 'hair')
    # the body
    body = [(-176, 4), (-160, -38 * th), (-96, -58 * th), (-10, -56 * th), (64, -64 * th), (122, -48 * th), (146, -4), (126, 44 * th), (70, 62 * th), (0, 58 * th + (26 if K.get('belly') else 0)), (-80, 50 * th + (14 if K.get('belly') else 0)), (-146, 40 * th)]
    p.push(x0, y0, b['pitch'] * .45 * heavy); S = M.skin

    def scales(p):
        p.fill([(-150, 34 * th), (-60, 40 * th), (40, 42 * th), (130, 16), (150, 90 * th), (-150, 120 * th)], BONE[3])
        for x in range(-130, 140, 26):
            p.stroke([(x, 30 * th), (x - 8, 90 * th)], 6, BONE[2], taper=(1, 1))
        if pale:                                                                         # where the light had hold of him
            p.fill([(-200, -100), (-6, -100, 1), (-30, -52, 1), (4, -30, 1), (-26, -4, 1), (10, 18, 1), (-22, 44, 1), (-6, 100, 1), (-200, 100)], W[2]); p.fill([(-200, 14), (-20, 10, 1), (-2, 22, 1), (-22, 44, 1), (-6, 100, 1), (-200, 100)], W[1]); p.fill([(-150, -40 * th), (-96, -54 * th), (-30, -50 * th), (-60, -36 * th), (-130, -22)], W[3])
        for i in range(9):                                                               # rows of scales
            for j in range(3):
                x, y = -132 + i * 28 + j * 12, -34 * th + j * 22 * th
                if (i * 5 + j * 3) % 4:
                    p.stroke([(x - 8, y), (x, y + 7), (x + 8, y - 1)], 5, (W[1] if x < -30 else W[3]) if pale and x < -4 else S[1] if j else S[3], taper=(.3, .3))
    p.part(body, S[2], shadow=S[1], lit=S[3], line=3, shade=[[(-190, 14), (-80, 18), (20, 16), (90, 20), (160, -20), (160, 120), (-190, 120)]], light=[[(-150, -34 * th), (-94, -52 * th), (-10, -50 * th), (62, -58 * th), (110, -44 * th), (40, -42 * th), (-60, -40 * th)]], inner=scales)
    P = np.array([(-150 + i * 9.0, -40 * th - 14 * th * math.sin(math.pi * i / 30)) for i in range(31)]); ridge(p, P, np.tile([0.0, -1.0], (31, 1)), np.full(31, 8.0), K['spine'], 4, 'under' if pale else 'hair', taper=-.15); p.pop()
    scaly_leg(p, hip, F[0], H, True, False, lp, lr)
    nk = K['neck']; back, fore = max(0, -r), max(0, r)                                        # the neck
    base = (x0 + 110, y0 - 18 * th)
    hx, hy = x0 + 150 + 62 * nk - 66 * nk * back + 128 * nk * fore * K.get('lunge', 1), y0 - 158 * nk - 26 * nk * back + 142 * nk * fore
    hx, hy = hx + (x0 + 150 + 170 * nk - hx) * f, hy + (-34 * K['head'] - hy) * f
    m1 = (base[0] + 66 + 14 * nk - 10 * back + 10 * fore, base[1] - 34 * nk * (1 - f) + 18 * fore); m2 = ((base[0] + hx) / 2 + 6 - 34 * back * nk + 20 * fore, (base[1] + hy) / 2 - 34 * nk * (1 - fore * .6) * (1 - f) + 20 * f)
    N = tube(p, [(base[0] - 40, base[1] + 14), m1, m2, (hx, hy)], 47 * th ** .7, 25 * K['head'], 'skin', belly='under')
    ridge(p, *N, K['spine'] * .8, 5, 'hair', taper=.3)
    if K.get('sac'):                                                                          # what she spits hangs under the jaw and shines when it is full
        z = K['sac'] * (1.35 if hot else 1.0); i = int(len(N[0]) * .62); cx, cy = N[0][i] - N[1][i] * N[2][i] * .9; V = M.glow
        p.part([(cx - 34 * z, cy - 12 * z), (cx + 6 * z, cy - 26 * z), (cx + 38 * z, cy - 8 * z), (cx + 34 * z, cy + 28 * z), (cx, cy + 42 * z), (cx - 32 * z, cy + 22 * z)], V[2 if hot else 1], shadow=V[1 if hot else 0], lit=V[3], line=2.6, line_col=M.skin[0], shade=[[(cx - 40 * z, cy + 14 * z), (cx + 44 * z, cy + 6 * z), (cx + 40 * z, cy + 50 * z), (cx - 40 * z, cy + 50 * z)]], light=[[(cx - 20 * z, cy - 8 * z), (cx + 4 * z, cy - 16 * z), (cx + 2 * z, cy + 2 * z), (cx - 18 * z, cy + 6 * z)]])
    elif pale and hot:                                                                       # the throat glows before he breathes
        for i in range(int(len(N[0]) * .25), len(N[0]) - 2, 3):
            u = N[0][i] - N[1][i] * N[2][i] * .62; box(p, u[0] - 8, u[1] - 9, 16, 18, M.glow[3])
    scaly_leg(p, sho, F[2], H, False, False, lp)
    jaw = max(b['jaw'], .55 if s.state == 'block' and pale else 0); snout(p, hx - 8, hy + 2, 8 + 16 * fore - 22 * back + b['head'] * .4 * heavy + 6 * f, K['head'], jaw, s.blink or f > .7, K['horns'], 1.0 if hot and (pale or K.get('sac')) else 0.0, pale)
    if wk:
        wing(p, sho[0] - 34, sho[1] - 44 * th + f * 30, wk, o, 'hair' if pale else 'skin', False, 2)
    p.pop(); p.pop(); p.pop()


def register(cast):
    D = cast.DEEP
    for name, kind in (('drowned', ''), ('drowned_mail', 'mail'), ('drowned_robe', 'robe')):
        D['body_' + name] = (lambda p, s, kind=kind: drowned(p, s, kind), DEAD, {})
    for name, kind in (('drowned', ''), ('drowned_weed', 'weed'), ('drowned_helm', 'helm'), ('drowned_hood', 'hood')):
        D['head_' + name] = (lambda p, s, kind=kind: head_of(p, s, kind), DEAD, dict(snap=True))
    for w in ('spear', 'axe', 'club', 'staff', 'bow'):
        D['main_' + w] = (lambda p, s, w=w: held_by_dead(p, s, w), DEAD, dict(snap=True, weapon=True))
    D['off_drowned'] = (tower_door, DEAD, dict(snap=True, off=True))
    for name in KIN:
        D['body_' + name] = (lambda p, s, name=name: drake(p, s, name), DEAD, {})
