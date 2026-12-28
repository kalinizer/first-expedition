"""Everyday clothes: tunic, vest, apron, rags, dress, leather. Every one is told apart by its outline first: where it ends, what the
shoulders do, how the arms and shins are dressed. Same order as the coat in bodies.py, and like it drawn without head and weapon."""
from bodies import *


# -- shared cutting ------------------------------------------------------------------------------------------------------------------
def space(p, s):
    """Chest space on this person's build: neck pit at the origin, waist at 215, widths drawn for the man."""
    p.push(s.neck[0], s.neck[1], s.lean)
    p.c.translate(s.twist * .25, 0); p.c.scale((1 - min(abs(s.twist), 60) / 60 * .10) * s.build['wide'], s.build['spine'])


def at_waist(s, x=0, y=218):
    return s.on_torso(x * s.build['wide'], y * s.build['spine'])


def unit(v):
    return v / max(np.hypot(*v), 1)


def thighs(s, t):
    """The two thighs at t (0 hip, 1 knee), the one further left in the picture first: (point, outward direction, down the bone)."""
    q = []
    for h, k in ((s.near_hip, s.near_knee), (s.far_hip, s.far_knee)):
        h, k = A(h), A(k); q.append((h + (k - h) * t, unit(k - h)))
    q.sort(key=lambda v: v[0][0])
    (a, va), (b, vb) = q
    return (a, np.array([-va[1], va[0]]), va), (b, np.array([vb[1], -vb[0]]), vb)


def drape(p, s, ramp, x=(-66, 66), t=(.6, .6), out=(58, 58), sag=24, slits=(), seed=1, folds=4, far=False, trim=None, ragged=0, most=420, y=226, line=2.8, wind=1.0, step=0, cut=0):
    """Cloth that hangs from the waist and lies over the thighs, so a wide step stretches it and a raised knee lifts it.
    x: where it is sewn on; t: how far down each thigh it reaches (left one, right one); out: how far it stands off the leg.
    slits: where along the hem (0 to 1) it is cut open; ragged: how deep the hem is torn; cut: how much lower the right end hangs."""
    k = s.build['wide']; R = np.random.default_rng(seed); r = M.__getattr__(ramp)
    d, c, l = (r[0], r[1], r[2]) if far or step < 0 else (r[1], r[2], r[3])
    wl, wr = A(at_waist(s, x[0], y)), A(at_waist(s, x[1], y - 2))
    (a, na, va), (b, nb, vb) = thighs(s, t[0])[0], thighs(s, t[1])[1]
    blow = np.array([-s.wind * wind * .7, -abs(s.wind * wind) * .12])
    hl, hr = a + na * out[0] * k + blow, b + nb * out[1] * k + blow * .6 + np.array([0, cut])
    w = np.hypot(*(hr - hl))
    if w > most * k:
        m = (hl + hr) / 2; hl, hr = m + (hl - m) * most * k / w, m + (hr - m) * most * k / w
    n = 14; hem = []
    down = unit((hl + hr) / 2 - (wl + wr) / 2)
    for i in range(n + 1):
        u = i / n; q = hl + (hr - hl) * u + down * sag * (1 - (2 * u - 1) ** 2)
        if ragged and 0 < i < n:
            q = q + down * (ragged * (.5 if i % 2 else -.5) * R.uniform(.5, 1.5)) + np.array([R.uniform(-6, 6), 0])
        elif not ragged and 0 < i < n:
            q = q + down * 5 * math.sin(u * folds * 6.28 + seed)
        hem.append((*q, 1) if ragged or i in (0, n) else tuple(q))
    top = lambda u: wl + (wr - wl) * u
    low = lambda u: A(hem[int(round(u * n))])
    for u in slits:                                                          # a slit opens as a narrow wedge
        i = int(round(u * n)); q = top(u) + (low(u) - top(u)) * .42
        hem[i:i + 1] = [(*(low(u) + (-9, 0)), 1), (*q, 1), (*(low(u) + (11, 4)), 1)]
    side = lambda w_, h_, o, e: tuple(w_ + (h_ - w_) * e + o * 13)
    pts = [(*wl, 1), side(wl, hl, np.array([-1, 0]), .35), side(wl, hl, np.array([-.7, 0]), .7)] + hem + [side(wr, hr, np.array([.7, 0]), .7), side(wr, hr, np.array([1, 0]), .35), (*wr, 1)]
    sh, li = [], []
    for i in range(folds):
        u = (i + .55 + R.uniform(-.16, .16)) / folds; T, B = top(u * .8 + .1), low(min(1, u)); L = B - T; g = np.array([L[1], -L[0]]) / max(np.hypot(*L), 1)
        ln = np.hypot(*(hr - hl)) / folds; w0 = ln * R.uniform(.22, .42); u0 = R.uniform(.02, .34); be = R.uniform(-.08, .08) * ln
        P = lambda e, o: tuple(T + L * e + g * (o + be * math.sin(e * 3.1)))
        sh.append([(*P(u0, 0), 1), P(.6, w0 * .30), (*P(1.15, w0 * .8), 1), (*P(1.15, -w0 * .5), 1), P(.7, -w0 * .22)])
        if not far and step >= 0 and u < .72:
            li.append(([P(u0 + .12, -w0 * .5 - 5), P(.65, -w0 * .55 - 8), P(.93, -w0 * .6 - 12)], w0 * .42))
    v = wr - wl
    sh.append([tuple(top(.80)), tuple(top(.86) + (low(.9) - top(.86)) * .5), tuple(low(.80) + down * 60), tuple(hr + (120, 80)), tuple(wr + v * .5)])     # the side away from the light
    sh.append([tuple(top(-.1) - down * 6), tuple(top(1.1) - down * 6), tuple(top(1.1) + down * 26), tuple(top(.5) + down * 15), tuple(top(-.1) + down * 20)])      # below the belt

    def inner(p):
        for e, w_ in li:
            p.stroke(e, max(9, w_), l, taper=(0, .5), peak=.7)
        if trim:
            p.stroke([q[:2] for q in hem], 17, M.__getattr__(trim)[1 if far else 2], taper=(1, 1))
    return p.part(pts, c, shade=sh, shadow=d, line=line, inner=inner)


def upper(p, s, far, ramp, r=(38, 31), end=1.0, cuff=None, folds=SLEEVE):
    """The sleeve of the upper arm, ending at `end` of the way to the elbow and past it, with a rolled cuff if wanted."""
    sh, el, ha = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand)
    a, e = A(sh), A(el); k = .93 if far else 1
    b = a + (e - a) * min(end, 1)
    limb(p, a, b, r[0] * k, r[1] * k, ramp, far, folds=folds)
    if end > 1:
        q = e + (A(wrist(el, ha)) - e) * (end - 1); limb(p, e, q, r[1] * k, r[1] * k * .98, ramp, far, folds=()); b, v = q, unit(q - e)
    else:
        v = unit(e - a)
    if cuff:
        roll(p, b, v, r[1] * k + 5, cuff, far)


def roll(p, b, v, r, ramp, far, h=22):
    """A cuff turned back: a short thick band across a limb."""
    n = np.array([v[1], -v[0]]); d, c, l = tone(ramp, far)
    P = lambda t, o: tuple(b + v * t + n * o)
    dk = 1 if n @ np.array([.62, .78]) > 0 else -1
    p.part([(*P(-h * .5, -r), 1), P(-h * .62, 0), (*P(-h * .5, r), 1), P(0, r + 5), (*P(h * .5, r), 1), P(h * .72, 0), (*P(h * .5, -r), 1), P(0, -r - 5)], c, shadow=d, line=2.5,
           shade=[[P(-h, r * .15 * dk), P(h, r * .15 * dk), P(h, r * 2 * dk), P(-h, r * 2 * dk)]], light=[] if far else [[P(-h * .35, -r * .85 * dk), P(-h * .4, -r * .1 * dk), P(0, -r * .1 * dk), P(0, -r * .85 * dk)]], lit=l)


def skin_arm(p, s, far, r=(31, 25, 18), whole=False):
    """A bare arm: only the forearm, or all of it with a shoulder and a biceps."""
    sh, el, ha = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand)
    k = .92 if far else 1; w = wrist(el, ha); f = [M.skin[i] for i in ((1, 2, 3) if not far else (0, 1, 2))]
    if whole:
        limb(p, sh, el, r[0] * k, r[1] * k, 'skin', far, bulge=.16, folds=((.34, .9, .0, .12), (.88, -.9, .2, .08)))
    limb(p, el, w, r[1] * k, r[2] * k, 'skin', far, bulge=.16, folds=((.04, .9, -.2, .12),))
    return el, w


def wraps(p, a, b, r0, r1, ramp='under', far=False, turns=5, seed=1, loose=0):
    """Strips of pale cloth wound round a limb from a to b, each turn a little askew. loose: length of the end that hangs free."""
    a, b = A(a), A(b); v = b - a; L = max(np.hypot(*v), 1); v = v / L; n = np.array([v[1], -v[0]]); n = n if n[0] > 0 else -n
    R = np.random.default_rng(seed); r = M.__getattr__(ramp); d, c, l = (r[1], r[2], r[3]) if far else (r[2], r[3], r[4])
    if loose:
        q = b - n * r1 * .6; w = np.array([-.55, .84])
        p.part([(*(q + n * 6), 1), tuple(q + w * loose * .5 + (10, 0)), (*(q + w * loose + (8, 0)), 1), (*(q + w * loose * .86 + (-10, 0)), 1), tuple(q + w * loose * .4 + (-12, 0)), (*(q - n * 9), 1)], c, shadow=d, line=2.2, line_col=r[0])
    P = lambda t, o: tuple(a + v * L * t + n * o)
    rr = lambda t: r0 + (r1 - r0) * t
    p.part([(*P(0, -r0), 1), P(-.03, 0), (*P(0, r0), 1), P(.4, rr(.4) + 4), (*P(1, r1), 1), P(1.03, 0), (*P(1, -r1), 1), P(.4, -rr(.4) - 4)], c, shadow=d, line=2.6, line_col=r[0],
           shade=[[P(-.1, r0 * .2), P(.3, r0 * .42), P(.7, r1 * .2), P(1.1, r1 * .3), P(1.1, 80), P(-.1, 80)]], light=[] if far else [[P(.05, -r0 * .9), P(.3, -r0 * .6), P(.6, -r1 * .8), P(.6, -80), P(.05, -80)]], lit=l)
    for i in range(1, turns):
        t = i / turns; q = rr(t) + 4; o = R.uniform(5, 11); m = a + v * L * t
        p.stroke([tuple(m - n * q - v * o), tuple(m + v * 2), tuple(m + n * q + v * o)], 9, r[1] if not far else r[0], taper=(1, 1))


def pouch(p, at, rot=0, s=1.0, ramp='lea', far=False):
    p.push(at[0], at[1], rot, s); d, c, l = tone(ramp, far)
    p.part([(-24, 0, 1), (24, 0, 1), (30, 34), (22, 56), (-22, 56), (-30, 34)], c, shadow=d, line=2.6, shade=[[(6, 20), (40, 16), (40, 70), (-30, 70), (-26, 46), (4, 44)]])
    p.part([(-27, -6, 1), (27, -6, 1), (29, 16), (0, 30), (-29, 16)], c, shadow=d, line=2.4, shade=[[(10, -10), (40, -10), (40, 30), (6, 34)]], light=[[(-22, -1), (4, -1), (2, 8), (-22, 8)]], lit=l)
    p.part([(-6, 18, 1), (6, 18, 1), (6, 32, 1), (-6, 32, 1)], M.gold[2], line=1.8)
    p.pop()


def wide_belt(p, s, w=74, y=218, h=34, ramp='lea', buckle='gold', tail=True):
    """A broad belt with a tongue that hangs down from the buckle."""
    b = at_waist(s, 0, y); p.push(b[0], b[1], s.lean); k = s.build['wide']; p.c.scale(k, 1); d, c, l = tone(ramp); back = s.back
    if tail and not back:
        p.part([(34, 10, 1), (52, 8, 1), (56, 60), (48, 92, 1), (36, 84, 1), (38, 50)], c, shadow=d, line=2.4, shade=[[(46, 0), (70, 0), (70, 100), (48, 100)]])
    p.part([(-w, -6, 1), (0, 6), (w, -8, 1), (w + 1, h - 8, 1), (0, h + 8), (-w - 1, h - 6, 1)], c, shadow=d, line=2.6,
           shade=[[(-w - 4, h * .62), (0, h * .9), (w + 4, h * .5), (w + 4, h + 20), (-w - 4, h + 20)], [(w * .5, -20), (w + 9, -20), (w + 9, h + 10), (w * .42, h + 10)]], light=[[(-w + 4, 0), (-12, 9), (-12, 15), (-w + 4, 7)]], lit=l)
    if buckle and not back:
        g = M.__getattr__(buckle)
        p.part([(-4, -2, 1), (34, -2, 1), (34, h + 8, 1), (-4, h + 8, 1)], g[2], line=2.4, shade=[[(18, -8), (40, -8), (40, 60), (22, 60)]], shadow=g[1], light=[[(-2, 0), (12, 0), (12, 7), (-2, 7)]], lit=g[3]); p.part([(7, 9, 1), (23, 9, 1), (23, h - 3, 1), (7, h - 3, 1)], d, line=0)
    p.pop()


def angle(s, far=False):
    """How the upper arm hangs, for shoulder pieces."""
    x, y = s.far_sh if far else s.near_sh; e = s.far_elbow if far else s.near_elbow
    return max(-60, min(60, (math.degrees(math.atan2(e[1] - y, e[0] - x)) - 90 + 180) % 360 - 180))


def neck_skin(p, back, deep=44, w=32):
    """Throat and collar bones in the opening of a shirt."""
    S = M.skin
    if back:
        return
    p.part([(-w, -30, 1), (-w + 2, 2), (6, deep, 1), (w + 10, 2), (w + 12, -30, 1)], S[2], shadow=S[1], line=0,
           shade=[[(-50, -44), (60, -44), (46, 2), (24, 0), (8, -8), (-8, -10), (-40, -20)], [(22, 6), (40, 0), (10, deep + 6), (8, deep - 18)]])


# -- tunic: belted militia tunic to mid thigh, one leather shoulder, bare forearms, bound shins ------------------------------------------
def tunic_leg(p, s, far):
    k, a = (s.far_knee, s.far_foot) if far else (s.near_knee, s.near_foot)
    leg(p, s, far, 'under', r=(45, 33), boot_top=.60)
    e, b = A(k), A(a)
    wraps(p, e + (b - e) * .20, e + (b - e) * .78, 33, 25, 'under', far, 5, seed=3)


def tunic(p, s):
    b = s.back; C, U = M.cloth, M.under
    tunic_leg(p, s, True)
    skin_arm(p, s, True); hand(p, s.far_hand, hand_rot(s, True), 'skin', True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'), s=.95)
    upper(p, s, True, 'cloth', (40, 33), 1.06, 'cloth')
    tunic_leg(p, s, False)
    drape(p, s, 'cloth', (-72, 72), (.60, .60), (64, 60), sag=26, slits=(.36,) if not b else (.5,), seed=4 if not b else 8, folds=4, trim='accent')
    space(p, s)
    if b:
        p.part([(-96, 8), (-42, -26), (42, -26), (96, 8), (88, 116), (70, 206), (74, 240, 1), (-74, 240, 1), (-70, 206), (-88, 116)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(60, -30), (110, 0), (110, 250), (50, 250), (56, 180), (66, 90)], [(14, 60), (52, 74), (40, 110), (22, 100)], [(-70, 172), (-20, 196), (50, 170), (70, 214), (0, 222), (-72, 208)], [(-6, 34), (6, 30), (4, 150), (-3, 150)]],
               light=[[(-84, 14), (-52, -8), (-46, 8), (-76, 44)], [(-66, 90), (-54, 88), (-50, 150), (-60, 150)]])
        panel(p, [(-44, -34, 1), (44, -34, 1), (50, -8), (0, 8), (-50, -8)], 'accent', shade=[[(8, -40), (60, -40), (60, 10), (10, 14)]])
        panel(p, [(78, 4, 1), (96, 22, 1), (-56, 214, 1), (-72, 198, 1)], 'lea', shade=[[(90, 18), (96, 28), (-54, 220), (-62, 208)]], light=[[(60, 28), (66, 34), (10, 100), (4, 94)]])
    else:
        p.part([(-94, 8), (-40, -24), (42, -24), (90, 6), (82, 116), (66, 206), (72, 240, 1), (-72, 240, 1), (-68, 206), (-90, 116)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(66, -26), (100, 0), (100, 250), (44, 250), (52, 170), (62, 90)], [(20, 104), (50, 112), (90, 96), (80, 130), (40, 126)], [(-70, 170), (-30, 188), (10, 180), (50, 196), (60, 224), (-80, 224)], [(-84, 96), (-54, 116), (-28, 118), (-50, 132), (-86, 122)], [(10, 60), (22, 60), (14, 168), (8, 168)]],
               light=[[(-80, 18), (-54, 4), (-50, 60), (-74, 80)], [(-60, 140), (-44, 142), (-40, 172), (-56, 166)]])
        neck_skin(p, b, 74, 30)
        for x0, x1 in ((-30, 8), (42, 8)):                                  # the open neck, edged and laced
            p.stroke([(x0, -22), (x0 * .8 + 2, 14), (x1, 78)], 11, M.accent[2 if x0 < 0 else 1], taper=(1, .8))
        p.stroke([(-12, 30), (24, 40)], 6, M.under[4], taper=(1, 1)); p.stroke([(-4, 52), (18, 56)], 6, M.under[4], taper=(1, 1))
        panel(p, [(-82, 26, 1), (-66, 12, 1), (66, 196, 1), (54, 212, 1)], 'lea', shade=[[(-84, 32), (54, 206), (50, 220), (-92, 40)]], light=[[(-62, 26), (-56, 22), (-6, 92), (-12, 96)]])
        panel(p, [(-24, 88, 1), (-4, 76, 1), (12, 98, 1), (-8, 112, 1)], 'gold', shade=[[(-2, 80), (16, 98), (-6, 116), (0, 98)]], line=2.2)
        p.part([(-42, -36, 1), (-28, -34), (-26, -10), (-44, 14, 1), (-58, -8)], M.accent[2], shadow=M.accent[1], line=2.6, shade=[[(-34, -40), (-20, -30), (-40, 20), (-42, 0)]])
        p.part([(52, -34, 1), (40, -32), (38, -10), (54, 12, 1), (66, -8)], M.accent[1], shadow=M.accent[0], line=2.6)
    p.pop()
    wide_belt(p, s, 75)
    pouch(p, at_waist(s, -52 if not b else 44, 238), s.lean * .6 + (4 if not b else -4), .98)
    skin_arm(p, s, False); hand(p, s.near_hand, s.wa, 'skin', s=.97)
    upper(p, s, False, 'cloth', (42, 34), 1.06, 'cloth')
    pauldron(p, s.near_sh[0] + (-4 if not b else 4), s.near_sh[1] - 4, angle(s) * .7, .86 * (.92 if s.build['wide'] < .9 else 1), 'lea', 2)


# -- vest: a scout. Short open waistcoat, wide shirt sleeves caught in long bracers, narrow hips, boots over the knee ---------------------
def shirt_sleeve(p, s, far, ramp='under', r=(37, 38), into=.30):
    """A loose linen sleeve: it widens to the elbow, bags over it and is gathered into whatever sits on the forearm."""
    sh, el, ha = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand)
    a, e = A(sh), A(el); w = A(wrist(el, ha)); k = .92 if far else 1; b = e + (w - e) * into
    r_ = M.__getattr__(ramp); d, c, l = (r_[1], r_[2], r_[3]) if far else (r_[2], r_[3], r_[4])
    v, u = unit(e - a), unit(w - e); n, m = np.array([v[1], -v[0]]), np.array([u[1], -u[0]])
    if (m @ n) < 0:
        m = -m
    dk = 1 if n @ np.array([.62, .78]) > 0 else -1; bag = np.array([-s.wind * .2, 16])
    P = lambda q, o, x=0: tuple(q + n * o * k + v * x); Q = lambda q, o, x=0: tuple(q + m * o * k + u * x)
    out = 1 if (w - a) @ n < 0 else -1                                             # the outside of the bend
    j = (n + m) / max(np.hypot(*(n + m)), .4) * out
    p.part([P(a, -r[0]), P(a, 0, -22), P(a, r[0])] + ([P(a + (e - a) * .55, r[1])] if out < 0 else [P(a + (e - a) * .6, r[1] * 1.1), tuple(e + j * r[1] * 1.12 * k + bag * .6)]) +
           [(*Q(b, r[1] * .86), 1), Q(b, 0, 8), (*Q(b, -r[1] * .86), 1)] + ([P(a + (e - a) * .55, -r[1])] if out > 0 else [tuple(e + j * r[1] * 1.12 * k + bag * .6), P(a + (e - a) * .6, -r[1] * 1.1)]), c, shadow=d, line=2.8, line_col=r_[0], lit=l,
           shade=[[P(a, r[0] * .35 * dk), P(a + (e - a) * .5, r[1] * .45 * dk), P(e, r[1] * .1 * dk), P(e, 90 * dk, 30), P(a, 90 * dk)], [(*P(e, -r[1] * dk, -40), 1), P(e, 0, -26), (*P(e, r[1] * .5 * dk, -34), 1), P(e, 0, -14)],
                  [(*Q(b, -r[1] * .5, 6), 1), Q(e, -r[1] * .3, 6), (*Q(b, -r[1] * .12, 6), 1)], [(*Q(b, r[1] * .2, 6), 1), Q(e, r[1] * .3, 2), (*Q(b, r[1] * .6, 6), 1)]],
           light=[] if far else [[P(a, -r[0] * .8 * dk, 14), P(a + (e - a) * .4, -r[1] * .5 * dk), P(a + (e - a) * .75, -r[1] * .9 * dk), P(a + (e - a) * .4, -90 * dk)]])
    return e, w


def long_bracer(p, e, w, far=False, ramp='lea'):
    """Laced leather from under the elbow to the wrist, with a flared top edge."""
    bracer(p, e, w, ramp, far, .24, .97, (29, 20))
    e, w = A(e), A(w); v = unit(w - e); L = np.hypot(*(w - e))
    roll(p, e + v * L * .28, v, 27, ramp, far, 17)
    if not far:
        for t in (.5, .66, .82):
            q = e + v * L * t; n = np.array([v[1], -v[0]]); p.stroke([tuple(q - n * 9 - v * 5), tuple(q + n * 9 + v * 5)], 7, M.gold[2], taper=(1, 1))


def tall_leg(p, s, far, ramp='cloth', boot='lea', r=(43, 31), flare=15):
    """Tight breeches and a boot that ends in a wide turned cuff above the knee."""
    h, k, a = (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot); rot = s.far_foot_rot if far else s.near_foot_rot
    h, k, a = A(h), A(k), A(a); v = unit(k - h); L = np.hypot(*(k - h)); u = unit(a - k); D = np.hypot(*(a - k))
    limb(p, h, k, r[0], r[1] - 1, ramp, far, lit=not far, folds=((.08, -.9, .5, .10), (.24, .9, -.3, .09)))
    limb(p, k - v * 40, k, r[1] + 4, r[1] + 1, boot, far, lit=False)
    limb(p, k - u * 6, a, r[1] + 1, 21, boot, far, bulge=.13, folds=((.02, .9, -.6, .08), (.60, -.9, .6, .10), (.78, .9, -.6, .09)))
    foot(p, a, rot, boot, far)
    d, c, l = tone(boot, far); n = np.array([v[1], -v[0]]); n = n if n[0] > 0 else -n; q = r[1] + flare
    P = lambda t, o: tuple(k + v * t + n * o)
    p.part([(*P(-72, -q - 3), 1), P(-66, 0), (*P(-76, q + 5), 1), (*P(-34, q - 2), 1), P(-24, 4), (*P(-36, -q + 3), 1)], l if not far else c, shadow=d, lit=M.__getattr__(boot)[4], line=2.6,
           shade=[[P(-90, 8), P(-90, 80), P(-10, 80), P(-20, 4)]], light=[] if far else [[P(-70, -q), P(-66, -10), P(-58, -10), P(-60, -q)]])
    m = k + u * D * .52; n = np.array([u[1], -u[0]]); n = n if n[0] > 0 else -n                                              # a strap round the calf
    p.stroke([tuple(m - n * 34), tuple(m + u * 7), tuple(m + n * 34)], 11, d, taper=(1, 1)); p.part([(*(m - n * 4 - u * 5), 1), (*(m + n * 9 - u * 5), 1), (*(m + n * 9 + u * 14), 1), (*(m - n * 4 + u * 14), 1)], M.steel[2 if not far else 1], line=1.8)


def vest(p, s):
    b = s.back; C, U = M.cloth, M.under; pale = U
    tall_leg(p, s, True)
    e, h = shirt_sleeve(p, s, True); long_bracer(p, e, h, True); hand(p, s.far_hand, hand_rot(s, True), 'skin', True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'), s=.95)
    tall_leg(p, s, False)
    drape(p, s, 'under', (-62, 62), (.17, .15), (46, 44), sag=20, seed=5, folds=3, wind=.4)                        # the shirt tail under the belt
    space(p, s)
    if b:
        p.part([(-88, 8), (-38, -24), (38, -24), (88, 8), (78, 116), (60, 206), (64, 246, 1), (-64, 246, 1), (-60, 206), (-78, 116)], U[3], shadow=U[2], line=3, line_col=U[0], shade=[[(20, 0), (100, 0), (100, 250), (30, 250)], [(-70, 190), (70, 186), (70, 222), (-70, 222)]])
        p.part([(-70, -8, 1), (-34, -26), (34, -26), (70, -8, 1), (62, 70), (68, 176, 1), (0, 206, 1), (-68, 176, 1), (-62, 70)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(46, -30), (90, -30), (90, 210), (34, 210), (50, 90)], [(-30, 30), (-8, 60), (-10, 110), (-34, 80)], [(-5, 20), (5, 20), (4, 212), (-4, 212)], [(-60, 120), (-10, 150), (-4, 170), (-70, 150)]], light=[[(-58, 0), (-36, -10), (-36, 40), (-54, 60)], [(-56, 160), (-36, 164), (-36, 180), (-60, 184)]])
        p.stroke([(-68, 170), (0, 199), (68, 170)], 9, C[3], taper=(1, 1))
        p.stroke([(-34, 118), (34, 116)], 11, M.lea[2], taper=(1, 1)); p.part([(-8, 106, 1), (8, 106, 1), (8, 128, 1), (-8, 128, 1)], M.steel[2], line=2)
        p.part([(-46, -34, 1), (46, -34, 1), (54, -4), (18, 12), (4, 44, 1), (-20, 14), (-54, -2)], M.accent[2], shadow=M.accent[1], lit=M.accent[3], line=2.8, shade=[[(10, -40), (60, -40), (60, 20), (2, 60), (14, 4)]], light=[[(-44, -18), (-20, -14), (-20, -4), (-46, -8)]])
    else:
        p.part([(-88, 8), (-38, -24), (42, -24), (86, 6), (76, 110), (58, 206), (62, 246, 1), (-60, 246, 1), (-58, 206), (-80, 112)], U[3], shadow=U[2], lit=U[4], line=3, line_col=U[0],
               shade=[[(30, -20), (90, 0), (90, 250), (30, 250), (40, 180), (30, 100)], [(-60, 176), (0, 196), (60, 176), (60, 224), (-60, 224)], [(6, 60), (14, 60), (4, 196), (-3, 196)]], light=[[(-30, 60), (-8, 70), (-10, 120), (-26, 116)]])
        neck_skin(p, b, 70, 30)
        p.stroke([(-26, -14), (-16, 26), (6, 72)], 6, U[1], taper=(1, .7)); p.stroke([(42, -14), (32, 26), (8, 72)], 6, U[1], taper=(1, .7))
        p.stroke([(-6, 44), (20, 52)], 6, M.lea[2], taper=(1, 1))
        # the waistcoat hangs open and ends above the belt
        p.part([(-84, 10, 1), (-56, -16), (-38, -24, 1), (-32, 40), (-14, 110), (-14, 172), (-34, 208, 1), (-72, 190, 1), (-66, 130), (-80, 70)], C[2], shadow=C[1], lit=C[3], line=2.9,
               shade=[[(-44, 60), (-30, 110), (-30, 176), (-44, 214), (-12, 200), (-10, 60)], [(-84, 86), (-62, 116), (-60, 176), (-76, 200), (-96, 150)]], light=[[(-72, 14), (-54, 4), (-54, 60), (-68, 70)]])
        p.part([(82, 8, 1), (60, -14), (44, -24, 1), (52, 40), (48, 110), (50, 172), (62, 202, 1), (74, 188, 1), (68, 130), (80, 70)], C[1], shadow=C[0], line=2.9, shade=[[(66, -10), (100, 0), (100, 210), (66, 210), (64, 110)]])
        p.stroke([(-38, -22), (-32, 40), (-14, 110), (-14, 172), (-34, 208), (-72, 190)], 8, C[4], taper=(1, 1)); p.stroke([(44, -22), (52, 40), (48, 110), (50, 172), (62, 202), (74, 188)], 7, C[2], taper=(1, 1))
        panel(p, [(-64, 112, 1), (-36, 118, 1), (-34, 146, 1), (-62, 142, 1)], 'cloth', step=3, line=2.2, shade=[[(-46, 110), (-30, 110), (-30, 150), (-46, 150)]])                 # chest pocket
        p.part([(-48, -34, 1), (-30, -30), (4, 12), (44, -30), (58, -34, 1), (62, -8), (30, 20), (4, 34), (-26, 24), (-56, -4)], M.accent[2], shadow=M.accent[1], lit=M.accent[3], line=2.8,
               shade=[[(20, 0), (60, -40), (70, 0), (20, 40), (0, 40)], [(-40, -30), (0, 8), (0, 18), (-46, -14)]], light=[[(-46, -4), (-30, 8), (-16, 14), (-20, 22), (-50, 6)]])
    p.pop()
    wide_belt(p, s, 64, 214, 26, 'lea', 'steel')
    q = at_waist(s, 0, 230)
    a, o, v = [x for x in thighs(s, .46)][0 if not b else 1]                                                          # a pouch strapped to the near thigh
    n = o; r = 41 * s.build['wide']
    p.stroke([tuple(a + n * r - v * 6), tuple(a + v * 5), tuple(a - n * r * .9 - v * 4)], 11, M.lea[2], taper=(1, 1))
    x = a + n * r * .72; pouch(p, x - v * 20, math.degrees(math.atan2(v[1], v[0])) - 90, .80)
    p.stroke([at_waist(s, -56 if not b else 56, 236), tuple(x - v * 20)], 10, M.lea[2], taper=(1, 1))
    e, h = shirt_sleeve(p, s, False); long_bracer(p, e, h); hand(p, s.near_hand, s.wa, 'lea', s=.97)


# -- apron: smith, cook, mason. Bare arms, a heavy leather apron from chest to knee, tools on the belt, wide trousers in short boots ------
def work_leg(p, s, far):
    k, a = (s.far_knee, s.far_foot) if far else (s.near_knee, s.near_foot); k, a = A(k), A(a)
    leg(p, s, far, 'cloth', r=(48, 41), boot_top=.52)
    u = unit(a - k); D = np.hypot(*(a - k)); q = k + u * D * .46                                                  # trousers bag over the boot
    limb(p, k + u * D * .10, q, 41, 40, 'cloth', far, bulge=.16, folds=((.55, -.9, .5, .16), (.76, .9, -.5, .14)), lit=not far)
    limb(p, a - u * 58, a - u * 14, 32, 27, 'lea', far, bulge=.05, lit=not far)
    x, y = a; d, c, l = tone('steel', far); p.push(x, y, s.far_foot_rot if far else s.near_foot_rot)            # steel toe caps
    p.part([(48, 14, 1), (68, 24), (86, 36), (84, 43, 1), (46, 43, 1)], c, shadow=d, lit=l, line=2.4, light=[[(48, 14), (64, 22), (60, 28), (48, 24)]]); p.pop()


def hammer(p, at, rot):
    p.push(at[0], at[1], rot)
    panel(p, [(-6, -6, 1), (6, -6, 1), (7, 86, 1), (-7, 86, 1)], 'under', step=3, line=2.2, shade=[[(1, -10), (12, -10), (12, 90), (2, 90)]])
    panel(p, [(-26, -30, 1), (20, -30, 1), (28, -20, 1), (28, -4, 1), (-26, -4, 1)], 'steel', line=2.4, shade=[[(-30, -14), (30, -14), (30, 0), (-30, 0)]], light=[[(-24, -29), (10, -29), (10, -24), (-24, -24)]])
    p.pop()


def apron(p, s):
    b = s.back; C, L_ = M.cloth, M.lea; dx = 1 if not b else -1
    work_leg(p, s, True)
    if b:
        drape(p, s, 'lea', (-74, 74), (.80, .80), (62, 62), sag=20, seed=3, folds=2, far=True, wind=.4, most=330)
        work_leg(p, s, True)
    e, h = skin_arm(p, s, True, (37, 29, 20), True); bracer(p, e, h, 'lea', True, .46, .97, (25, 21)); hand(p, s.far_hand, hand_rot(s, True), 'skin', True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'))
    upper(p, s, True, 'cloth', (43, 40), .44, 'cloth', folds=())
    work_leg(p, s, False)
    space(p, s)
    if b:
        p.part([(-98, 8), (-42, -26), (42, -26), (98, 8), (92, 116), (72, 206), (76, 262, 1), (-76, 262, 1), (-72, 206), (-92, 116)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(56, -30), (110, 0), (110, 270), (50, 270), (60, 180), (64, 90)], [(-76, 180), (0, 200), (76, 176), (76, 222), (0, 226), (-76, 220)], [(-6, 40), (5, 36), (4, 180), (-4, 180)], [(-70, 60), (-26, 90), (-20, 110), (-66, 90)]],
               light=[[(-86, 16), (-54, -8), (-50, 10), (-78, 50)]])
        for q in ([(-66, -14, 1), (-44, -24, 1), (74, 196, 1), (50, 204, 1)], [(66, -14, 1), (44, -24, 1), (-74, 196, 1), (-50, 204, 1)]):
            panel(p, q, 'lea', shade=[[(q[1][0], q[1][1]), (q[2][0], q[2][1]), (q[2][0], q[2][1] + 30), (q[1][0] + 8, q[1][1] + 30)]] if q[0][0] < 0 else [], step=2)
        panel(p, [(-14, 80, 1), (14, 80, 1), (14, 106, 1), (-14, 106, 1)], 'steel', line=2.2, shade=[[(0, 80), (20, 80), (20, 110), (4, 110)]])
        p.part([(-40, -34, 1), (40, -34, 1), (46, -10), (0, 4), (-46, -10)], C[2], shadow=C[1], line=2.6, shade=[[(6, -40), (60, -40), (60, 10), (6, 10)]])
    else:
        p.part([(-96, 8), (-42, -24), (44, -24), (94, 6), (88, 116), (70, 206), (74, 262, 1), (-74, 262, 1), (-70, 206), (-94, 116)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(68, -26), (110, 0), (110, 270), (60, 270), (64, 120)], [(-90, 110), (-70, 120), (-66, 220), (-90, 220)]], light=[[(-82, 18), (-58, 4), (-56, 30), (-76, 60)]])
        neck_skin(p, b, 46, 32)
        for x in (-1, 1):                                                                                                  # collar left open
            p.part([(4 + x * 36, -32, 1), (4 + x * 48, -14), (4 + x * 40, 22, 1), (6 + x * 4, 52, 1), (4 + x * 30, 6)], C[3 if x < 0 else 2], shadow=C[1], line=2.6)
        panel(p, [(-64, -14, 1), (-44, -22, 1), (-36, 66, 1), (-54, 68, 1)], 'lea', step=3); panel(p, [(66, -14, 1), (48, -22, 1), (44, 66, 1), (62, 68, 1)], 'lea', step=1)
        p.part([(-60, 58, 1), (4, 64), (66, 56, 1), (72, 130), (76, 262, 1), (-78, 262, 1), (-74, 130)], L_[2], shadow=L_[1], lit=L_[3], line=3.2,
               shade=[[(46, 50), (90, 50), (90, 270), (36, 270), (48, 190), (38, 110)], [(-80, 184), (-20, 200), (60, 190), (60, 224), (-80, 222)], [(-50, 120), (-22, 140), (-24, 156), (-60, 136)]], light=[[(-56, 66), (-34, 70), (-44, 118), (-64, 124)]])
        p.stroke([(-58, 66), (4, 73), (66, 64)], 9, L_[4], taper=(1, 1))
        for x, y in ((-46, 62), (54, 61)):
            p.part([(x - 9, y - 9), (x + 9, y - 9), (x + 9, y + 9), (x - 9, y + 9)], M.steel[3], shadow=M.steel[1], line=2, shade=[[(x, y), (x + 12, y - 4), (x + 12, y + 12), (x - 4, y + 12)]])
        panel(p, [(-24, 108, 1), (30, 110, 1), (28, 156, 1), (-22, 152, 1)], 'lea', step=3, line=2.4, shade=[[(8, 100), (40, 100), (40, 160), (8, 160)], [(-24, 146), (30, 148), (30, 160), (-24, 158)]])     # chest pocket with chisels
        for x, r in ((-10, 'steel'), (8, 'gold')):
            panel(p, [(x - 5, 88, 1), (x + 5, 86, 1), (x + 5, 112, 1), (x - 5, 112, 1)], r, step=3, line=2)
    p.pop()
    if not b:
        drape(p, s, 'lea', (-76, 70), (.92, .92), (44, 40), sag=26, slits=(.5,), seed=6, folds=2, wind=.35, most=310, line=3.4, y=222)
        k = s.build['wide']; (a, na, va), (c, nc, vc) = thighs(s, .5)
        m = (a + c) / 2                                                                                                    # a scorched patch, riveted on
    wide_belt(p, s, 80, 214, 32, 'lea', 'steel', tail=False)
    x = -50 if not b else 50
    hammer(p, at_waist(s, x, 256), s.lean * .5 + (6 if not b else -6)); pouch(p, at_waist(s, -x * .9, 238), s.lean * .5, .82)
    if b:                                                                                                                  # the apron is tied behind
        q = at_waist(s, -4, 232)
        for a_, L in ((22, 86), (-14, 104)):
            p.push(q[0], q[1], a_ + s.lean * .4 + s.wind * .3); p.part([(-7, 0, 1), (7, 0, 1), (13, L, 1), (-8, L - 14, 1)], L_[3], shadow=L_[1], line=2.4, shade=[[(2, 0), (20, 0), (20, 120), (4, 120)]]); p.pop()
        for x_ in (-1, 1):
            p.part([(q[0], q[1] - 6, 1), (q[0] + x_ * 34, q[1] - 24), (q[0] + x_ * 40, q[1] + 6), (q[0], q[1] + 8, 1)], L_[3 if x_ < 0 else 2], shadow=L_[1], line=2.4)
    e, h = skin_arm(p, s, False, (39, 31, 21), True); bracer(p, e, h, 'lea', False, .46, .97, (27, 22)); hand(p, s.near_hand, s.wa, 'lea')
    upper(p, s, False, 'cloth', (45, 42), .44, 'cloth', folds=())


def register(cast):
    cast.body('tunic', tunic)
    cast.body('vest', vest)
    cast.body('apron', apron)
