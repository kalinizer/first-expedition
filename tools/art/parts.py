"""Pieces shared by everybody's clothes. Everything takes points in drawing units (see rig.py) and colours from mats.M.
Shadow falls to the right and down; light comes from the upper left."""
import math
import numpy as np, skia
from pen import curve, sample, SHADOW_DIR
from mats import M, INK

A = lambda v: np.array(v[:2], float)


def tone(ramp, far=False):
    """(shadow, base, lit) of a ramp. Things on the far side sit one step lower."""
    r = M.__getattr__(ramp)
    return (r[0], r[1], r[2]) if far else (r[1], r[2], r[3])


def limb(p, a, b, ra, rb, ramp, far=False, line=2.6, bulge=.08, folds=(), lit=True, cut=.15):
    a, b = A(a), A(b); v = b - a; L = max(np.hypot(*v), 1.0); v = v / L; n = np.array([v[1], -v[0]])
    q = []
    for s in (1, -1):
        r = [ra, ra * (1 + bulge), (ra + rb) / 2 * (1 + bulge * .5), rb]
        e = [a + v * L * t + n * s * r_ for t, r_ in zip((0, .3, .66, 1), r)]
        q += e if s == 1 else e[::-1]
    q.insert(4, b + v * rb * .55); q.append(a - v * ra * .55)
    side = 1 if n @ np.array(SHADOW_DIR) > 0 else -1
    at = lambda t, s: tuple(a + v * L * t + n * side * s * (ra * (1 - t) + rb * t))
    d, c, l = tone(ramp, far)
    sh = [[at(-.1, .2), at(.25, cut + .15), at(.5, cut - .1), at(.8, cut + .1), at(1.15, .15), at(1.15, 1.7), at(-.1, 1.7)]]
    for t, s0, s1, w in folds:
        sh.append([(*at(t, s0), 1), at(t + w * .4, (s0 + s1) / 2), (*at(t + w * 1.1, s1), 1), at(t + w, (s0 + s1) / 2 + .1), at(t + w * .8, s0 + .1)])
    li = [[(*at(.02, -.9), 1), at(.3, -.72), (*at(.72, -.86), 1), at(.72, -1.4), at(.0, -1.4)]] if lit and not far else []
    p.part([tuple(x) for x in q], c, shade=sh, shadow=d, light=li, lit=l, line=line)
    return at


SLEEVE = ((.16, -.9, .5, .12), (.70, -.9, .4, .10), (.86, .9, -.6, .10))
FORE = ((.03, .9, -.8, .14), (.2, -.9, .5, .1))


def arm(p, s, far, ramp='cloth', r=(37, 26, 19), sleeve=True, folds=True):
    """Shoulder to wrist. Give sleeve=False for bare skin below the elbow, or another ramp name for the forearm."""
    sh, el, ha = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand)
    wr = wrist(el, ha)
    k = .92 if far else 1.0
    low = ramp if sleeve is True else 'skin' if sleeve is False else sleeve
    limb(p, sh, el, r[0] * k, r[1] * k, ramp, far, folds=SLEEVE if folds else ())
    limb(p, el, wr, r[1] * k * (1 if low == ramp else .86), r[2] * k, low, far and low != 'skin', folds=FORE if folds and low == ramp else ())
    return el, wr


def wrist(el, ha):
    v = A(ha) - A(el); return tuple(A(ha) - v / max(np.hypot(*v), 1) * 20)


def bracer(p, el, wr, ramp='steel', far=False, t0=.30, t1=.94, r=(24, 19)):
    e, w = A(el), A(wr); a, b = e + (w - e) * t0, e + (w - e) * t1
    limb(p, a, b, r[0], r[1], ramp, far, bulge=.04)
    v = b - a; n = np.array([v[1], -v[0]]) / max(np.hypot(*v), 1)
    for t in (.12, .88):
        c = a + v * t; q = r[0] + (r[1] - r[0]) * t
        p.stroke([tuple(c - n * q), tuple(c + v / max(np.hypot(*v), 1) * 5), tuple(c + n * q)], 4, tone(ramp, far)[0], taper=(1, 1))


def hand(p, at, rot, ramp='lea', far=False, open_=False, s=1.0):
    """A hand closed round a grip that runs along its own y, or hanging open. ramp 'skin' for bare hands."""
    p.push(at[0], at[1], rot, s)
    d, c, l = tone(ramp, far and ramp != 'skin')
    if open_:
        p.part([(-15, -24, 1), (14, -24, 1), (18, -2), (14, 22), (8, 42), (-6, 44), (-14, 20), (-18, -2)], c, shadow=d, line=2.4, shade=[[(2, -26), (22, -26), (22, 50), (6, 50), (8, 10)]])
        for x in (-5, 4):
            p.stroke([(x, 12), (x + 1, 26), (x, 40)], 2.4, d)
        p.part([(12, -14), (22, 2), (20, 20), (12, 16), (8, 0)], c, shadow=d, line=2)
    else:
        p.part([(-20, -24, 1), (8, -27), (22, -14), (24, 12), (12, 27), (-14, 26, 1), (-24, 4)], c, shadow=d, line=2.4, shade=[[(-26, 12), (30, 6), (26, 34), (-26, 34)]])
        for i, y in enumerate((-20, -7, 6, 18)):
            p.part([(2, y - 6), (20, y - 7), (27 - i * 1.6, y), (20, y + 6), (2, y + 6)], c, shadow=d, line=1.8, light=[[(8, y - 5), (20, y - 5), (22, y - 1), (8, y - 1)]], lit=l)
        p.part([(-16, -24), (0, -30), (16, -24), (20, -15), (8, -13), (-10, -10)], c, shadow=d, line=2, light=[[(-6, -25), (10, -24), (12, -20), (-6, -21)]], lit=l)
    p.pop()


def leg(p, s, far, ramp='under', r=(45, 32), boot='lea', boot_top=.26, plate=None, bare=False):
    """Hip to ground. boot_top: where the boot starts between knee and ankle (0 at the knee). plate: a ramp for shin guards."""
    hip, k, a = (A(s.far_hip), A(s.far_knee), A(s.far_foot)) if far else (A(s.near_hip), A(s.near_knee), A(s.near_foot))
    rot = s.far_foot_rot if far else s.near_foot_rot
    limb(p, hip, k, r[0], r[1], ramp, far, lit=False, folds=((.08, -.9, .5, .10), (.26, .9, -.3, .09), (.80, -.8, .7, .08)))
    limb(p, k - (a - k) * .02, k + (a - k) * (boot_top + .1), r[1], r[1] - 4, 'skin' if bare else ramp, far, lit=False)
    m = k + (a - k) * boot_top
    if boot:
        limb(p, m, a, r[1] + 2, 21, boot, far, bulge=.10, folds=((.55, -.9, .6, .10), (.74, .9, -.6, .09)))
        foot(p, a, rot, boot, far)
        v = (a - m) / max(np.hypot(*(a - m)), 1); n = np.array([v[1], -v[0]])
        d, c, l = tone(boot, far)
        q = r[1] + 5
        p.part([(*(m - n * q), 1), (*(m + n * q), 1), (*(m + v * 20 + n * q), 1), (*(m + v * 20 - n * q), 1)], l if not far else c, shadow=d, line=2.2, shade=[[tuple(m + v * -4), tuple(m - n * 60 if n[0] < 0 else m + n * 60), tuple(m + v * 30 + n * (60 if n[0] > 0 else -60)), tuple(m + v * 30)]])
    if plate:
        v = (a - m); D = np.hypot(*v); v = v / max(D, 1); n = np.array([v[1], -v[0]]); n = n if n[0] > 0 else -n
        q = lambda t, o: tuple(m + v * t + n * o); d, c, l = tone(plate, far)
        p.part([(*q(-2, -14), 1), q(-14, 8), (*q(0, 32), 1), q(D * .45, 27), (*q(D * .84, 14), 1), q(D * .7, -6), q(D * .3, -14)], c, shadow=d, line=2.6,
               shade=[[q(-20, 14), q(D * .3, 12), q(D * .9, 6), q(D * .9, 40), q(-20, 44)]], light=[[q(10, -8), q(D * .4, -6), q(D * .4, 3), q(10, 3)]], lit=l if far else M.steel[4])
        x, y = k + (a - k) * .02
        p.part([(x - 26, y - 20), (x + 2, y - 34), (x + 30, y - 18), (x + 32, y + 12), (x + 4, y + 30, 1), (x - 24, y + 12)], c, shadow=d, line=2.6, shade=[[(x + 6, y - 40), (x + 40, y - 20), (x + 40, y + 30), (x + 6, y + 34)]],
               light=[[(x - 18, y - 14), (x, y - 26), (x, y - 16), (x - 14, y - 4)]], lit=l)


def foot(p, a, rot, ramp='lea', far=False):
    d, c, l = tone(ramp, far); x = y = 0
    p.push(a[0], a[1], rot)
    p.part([(-24, -16, 1), (18, -18, 1), (30, 6), (60, 22), (84, 36), (82, 43, 1), (16, 43, 1), (8, 37, 1), (-4, 37, 1), (-6, 46, 1), (-28, 46, 1), (-29, 14)], c, shadow=d, line=2.8,
           shade=[[(-30, 28), (76, 33), (90, 48), (-30, 50)], [(6, -20), (34, 10), (20, 26), (4, 10)]], light=[[(20, 4), (36, 12), (58, 24), (50, 26), (26, 16)]], lit=l)
    p.stroke([(14, 42), (50, 43), (84, 41)], 5, INK, taper=(1, .8))
    p.part([(-28, 4, 1), (28, 2, 1), (34, 14, 1), (-29, 18, 1)], d, line=2); p.part([(-4, 1, 1), (10, 1, 1), (10, 17, 1), (-4, 17, 1)], M.steel[2], line=2)
    p.pop()


def cloth(p, pts, ramp, folds, seed=1, far=False, line=2.8, hem=None, trim='gold', lit=True):
    """A hanging panel. folds: (top point, bottom point, width at the bottom). Each fold is a wedge that starts at a point where the
    cloth is held, bends, and sometimes forks; no two are the same width."""
    R = np.random.default_rng(seed); sh, li, ed = [], [], []
    d, c, l = tone(ramp, far)
    for (x0, y0), (x1, y1), w in folds:
        dx, dy = x1 - x0, y1 - y0; L = max(math.hypot(dx, dy), 1); nx, ny = -dy / L, dx / L
        b1, b2 = R.uniform(-.10, .10) * L, R.uniform(-.07, .07) * L
        at = lambda t, o: (x0 + dx * t + nx * (b1 * 4 * t * (1 - t) + b2 * t * t * (1 - t) * 3 + o), y0 + dy * t + ny * (b1 * 4 * t * (1 - t) + b2 * t * t * (1 - t) * 3 + o))
        w0 = w * R.uniform(.7, 1.35)
        sh.append([(*at(0, 0), 1), at(.3, w0 * .10), at(.65, w0 * .30), (*at(1.02, w0 * .55), 1), (*at(1.02, -w0 * .55), 1), at(.7, -w0 * .22), at(.35, -w0 * .16)])
        li.append(([at(t, w0 * o) for t, o in ((.12, .2), (.4, .38), (.7, .62), (.95, .9))], w0))
        if R.random() < .7:
            t0 = R.uniform(.05, .2); s = R.choice([-1, 1])
            sh.append([(*at(t0, s * w0 * .5), 1), at(t0 + .14, s * w0 * .62), (*at(t0 + .34, s * w0 * .95), 1), at(t0 + .16, s * w0 * .86)])
    path = p.part(pts, c, shade=sh, shadow=d, line=line)
    p.c.save(); p.c.clipPath(path, doAntiAlias=not p.flat)
    if lit:
        for e, w0 in li:
            p.stroke(e, w0 * .34, l, taper=(0, .5), peak=.7)
    if hem:
        p.stroke(hem, 8, M.__getattr__(trim)[1 if far else 2], taper=(1, 1))
    p.c.restore()
    return path


def skirt(p, s, side, top, length, spread, ramp='cloth', wind=1.0, seed=1, far=False, tails=3, hem=False, trim='gold', wrap=0.0):
    """A coat front or tail hung from the hips. side -1 near, +1 far, 0 the whole back. top: two x offsets from the hip centre;
    length: how far it hangs; spread: how wide it opens at the bottom. It rides over the legs and trails against the movement."""
    hx, hy = s.hip
    x0, x1 = hx + top[0], hx + top[1]
    y0 = hy - 28
    kn, kf = s.near_knee, s.far_knee
    legx = (kn[0] if side < 0 else kf[0] if side > 0 else (kn[0] + kf[0]) / 2)
    push = (legx - hx - side * 50) * (.55 if side else .3)
    blow = -s.wind * wind
    drop = min(length, -hy + 4)
    lift = abs(s.lean) * 2.2 + abs(blow) * .5                      # speed carries the hem back and up
    c0 = x0 + push - spread * (.5 if side <= 0 else .1) + blow * 1.4 - (s.lean * 5 if s.lean > 0 else 0)
    c1 = x1 + push + spread * (.5 if side >= 0 else .1) + blow - (s.lean * 3 if s.lean > 0 else 0)
    n = tails * 2
    low = []
    R = np.random.default_rng(seed + 50)
    for i in range(n + 1):
        t = 1 - i / n
        x = c0 + (c1 - c0) * t
        y = y0 + drop - lift * (1 - t) * 1.5 - (0 if i % 2 == 0 else 38 + R.uniform(-8, 12)) + R.uniform(-8, 8)
        low.append((x, y, 1))
    m = lambda a, b, t, o=0: (a[0] + (b[0] - a[0]) * t + o, a[1] + (b[1] - a[1]) * t)
    right = [m((x1, y0), low[0], .35, 10 * (side + .2)), m((x1, y0), low[0], .7, 6 * side)]
    left = [m(low[-1], (x0, y0), .3, -4), m(low[-1], (x0, y0), .65, -10)]
    pts = [(x0, y0, 1), (x1, y0, 1)] + right + low + left
    folds = []
    for i in range(tails):
        t = (i + .5) / tails
        folds.append(((x0 + (x1 - x0) * (.15 + .7 * t), y0 + 6), (c0 + (c1 - c0) * (t + .06), y0 + drop - 8 - lift * (1 - t)), abs(c1 - c0) / tails * .55))
    h = None
    if hem:
        h = [(x1, y0)] + right + [low[0][:2]] if side < 0 or side == 0 else [(x0, y0)] + left[::-1] + [low[-1][:2]]
    return cloth(p, pts, ramp, folds, seed, far, hem=h, trim=trim)


def belt(p, x, y, rot, w=78, ramp='lea', buckle='gold', back=False):
    p.push(x, y, rot); d, c, l = tone(ramp)
    p.part([(-w, -2, 1), (0, 10), (w, -4, 1), (w, 24, 1), (0, 40), (-w + 2, 26, 1)], c, shade=[[(-w - 2, 20), (0, 29), (w + 2, 15), (w + 2, 46), (-w - 2, 46)]], shadow=d, line=2.6, light=[[(-w + 4, 3), (-10, 13), (-10, 18), (-w + 4, 8)]], lit=l)
    if buckle and not back:
        b = M.__getattr__(buckle)
        p.part([(0, 4, 1), (30, 5, 1), (30, 40, 1), (0, 42, 1)], b[2], line=2.4, shade=[[(16, 0), (34, 0), (34, 46), (20, 46)]], shadow=b[1]); p.part([(9, 14, 1), (21, 14, 1), (21, 31, 1), (9, 32, 1)], d, line=0)
    p.pop()


def scarf(p, pts, ramp='accent', w=34, seed=3):
    P, T = sample(curve(pts, False), 6); n = len(P); t = np.linspace(0, 1, n); K = np.stack([T[:, 1], -T[:, 0]], 1)
    W = w * (.55 + .9 * t ** .8) * (1 + .18 * np.sin(t * 9)); a, b = P + K * W[:, None] / 2, P - K * W[:, None] / 2
    R = np.random.default_rng(seed); d, c, l = tone(ramp)
    end = [P[-1] + T[-1] * r + K[-1] * o * W[-1] for r, o in ((34, .3), (4, .12), (52, -.05), (10, -.25), (30, -.42))]
    import skia
    q = skia.Path(); q.addPoly([skia.Point(*map(float, v)) for v in np.concatenate([a, end, b[::-1]])], True)

    def fold(p):
        for o in (-.28, .02, .30):
            i0, i1 = int(n * R.uniform(.05, .3)), int(n * R.uniform(.75, .98))
            L = P[i0:i1:4] + K[i0:i1:4] * (W[i0:i1:4] * o)[:, None]
            if len(L) > 2:
                p.stroke([tuple(v) for v in L], w * .34, d, taper=(0, .3), peak=.6)
    p.part(q, c, inner=fold, line=2.6)


def seat(p, s, far, ramp='lea', step=1):
    """A strap of the shoulder piece from the collar over the top of the shoulder to under the arm, so the plate is worn and not floating."""
    sh = s.far_sh if far else s.near_sh; o = -1 if far == s.back else 1
    r = M.__getattr__(ramp); k = max(0, step - (1 if far else 0))
    a, e = s.on_torso(o * 30, -12), s.on_torso(o * 40, 34)
    p.part([(*a, 1), (sh[0] - o * 8, sh[1] - 40), (sh[0] + o * 22, sh[1] - 30), (sh[0] + o * 34, sh[1] - 4, 1), (sh[0] - o * 4, sh[1] + 30, 1), (*e, 1)], r[k], shadow=r[max(0, k - 1)], line=2.6,
           shade=[[(sh[0] - 120, sh[1] + 2), (sh[0] + 120, sh[1] + 2), (sh[0] + 120, sh[1] + 90), (sh[0] - 120, sh[1] + 90)]])


def behind_arm(p, s, far):
    """Until p.c.restore(), nothing is painted where the forearm and hand are: an arm brought forward passes in front of its shoulder."""
    p.c.save()
    if s.back:
        return
    el, ha = (s.far_elbow, s.far_hand) if far else (s.near_elbow, s.near_hand)
    sh = s.far_sh if far else s.near_sh
    q = skia.Path(); o = -1 if far == s.back else 1
    m = ((sh[0] + el[0]) / 2, (sh[1] + el[1]) / 2)
    pts = [el, ha] if (el[0] - sh[0]) * o > -30 and el[1] > sh[1] - 40 else [m, el, ha]          # reaching across or up: the upper arm too
    line = skia.Path(); line.moveTo(*map(float, pts[0]))
    for v in pts[1:]:
        line.lineTo(*map(float, v))
    skia.Paint(Style=skia.Paint.kStroke_Style, StrokeWidth=44, StrokeCap=skia.Paint.kRound_Cap, StrokeJoin=skia.Paint.kRound_Join).getFillPath(line, q)
    q.addCircle(float(ha[0]), float(ha[1]), 28)
    p.c.clipPath(q, skia.ClipOp.kDifference, False)


def pauldron(p, x, y, rot, s=1.0, ramp='steel', plates=3):
    p.push(x, y, rot, s); r = M.__getattr__(ramp)
    for k in range(plates - 1, -1, -1):
        yy = k * 24
        p.part([(-52 + k * 4, 26 + yy), (-44 + k * 4, -10 + yy), (0, -36 + yy), (44 - k * 4, -14 + yy), (54 - k * 5, 24 + yy, 1), (0, 12 + yy)], r[2], shadow=r[1], line=2.6,
               shade=[[(10, -40 + yy), (60, -20 + yy), (60, 30 + yy), (26, 20 + yy), (24, -6 + yy)], [(-56, 18 + yy), (0, 4 + yy), (56, 16 + yy), (56, 34 + yy), (-56, 34 + yy)]],
               light=[[(-38, -6 + yy), (-8, -27 + yy), (2, -25 + yy), (-26, 0 + yy)]], lit=r[4] if ramp == 'steel' else r[3])
    p.pop()


def panel(p, pts, ramp, shade=(), light=(), step=2, line=2.6):
    """A plain painted shape: base at step, shadow one below, light one above."""
    r = M.__getattr__(ramp)
    return p.part(pts, r[step], shade=shade, shadow=r[max(0, step - 1)], light=light, lit=r[min(4, step + 1)], line=line)
