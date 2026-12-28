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
    limb(p, a, b, r[0] * k, r[1] * k, ramp, far, folds=folds if far else folds[1:], cut=.15 if far else .40, line=2.6 if far else 3.2)
    if not far:                                                              # the light along the top parts it from the chest behind
        u = unit(b - a); n = np.array([u[1], -u[0]]); n = n if n @ np.array([.62, .78]) < 0 else -n; L = np.hypot(*(b - a))
        p.stroke([tuple(a + u * L * q + n * (r[0] + (r[1] - r[0]) * q) * o) for q, o in ((.05, .62), (.45, .50), (.9, .66))], 15, M.__getattr__(ramp)[3], taper=(.5, .3))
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
    drape(p, s, 'cloth', (-72, 72), (.62, .62), (78, 72), sag=24, slits=(.36,) if not b else (.5,), seed=4 if not b else 8, folds=4, trim='accent')
    space(p, s)
    if b:
        p.part([(-96, 8), (-42, -26), (42, -26), (96, 8), (88, 116), (70, 206), (74, 240, 1), (-74, 240, 1), (-70, 206), (-88, 116)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(60, -30), (110, 0), (110, 250), (50, 250), (56, 180), (66, 90)], [(14, 60), (52, 74), (40, 110), (22, 100)], [(-70, 172), (-20, 196), (50, 170), (70, 214), (0, 222), (-72, 208)], [(-6, 34, 1), (6, 30, 1), (4, 150, 1), (-3, 150, 1)]],
               light=[[(-84, 14), (-52, -8), (-46, 8), (-76, 44)], [(-66, 90), (-54, 88), (-50, 150), (-60, 150)]])
        panel(p, [(-44, -34, 1), (44, -34, 1), (50, -8), (0, 8), (-50, -8)], 'accent', shade=[[(8, -40), (60, -40), (60, 10), (10, 14)]])
        panel(p, [(78, 4, 1), (96, 22, 1), (-56, 214, 1), (-72, 198, 1)], 'lea', shade=[[(90, 18), (96, 28), (-54, 220), (-62, 208)]], light=[[(60, 28), (66, 34), (10, 100), (4, 94)]])
    else:
        p.part([(-94, 8), (-40, -24), (42, -24), (90, 6), (82, 116), (66, 206), (72, 240, 1), (-72, 240, 1), (-68, 206), (-90, 116)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(66, -26), (100, 0), (100, 250), (44, 250), (52, 170), (62, 90)], [(20, 104), (50, 112), (90, 96), (80, 130), (40, 126)], [(-70, 170), (-30, 188), (10, 180), (50, 196), (60, 224), (-80, 224)], [(-84, 96), (-54, 116), (-28, 118), (-50, 132), (-86, 122)], [(10, 60, 1), (22, 60, 1), (14, 168, 1), (8, 168, 1)]],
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
    behind_arm(p, s, False); seat(p, s, False)
    pauldron(p, s.near_sh[0] + (10 if not b else -10), s.near_sh[1] - 14, max(-30, min(30, angle(s) * .45)), .80 * (.92 if s.build['wide'] < .9 else 1), 'lea', 2); p.c.restore()


# -- vest: a scout. Short open waistcoat, wide shirt sleeves caught in long bracers, narrow hips, boots over the knee ---------------------
def shirt_sleeve(p, s, far, ramp='under', r=(39, 45), into=.32):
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


def tall_leg(p, s, far, ramp='cloth', boot='lea', r=(42, 31), flare=22):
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


def bedroll(p, s):
    """A blanket rolled up and strapped across the small of the back."""
    a = M.accent; g = M.lea; p.push(*at_waist(s, 0, 186), s.lean + (4 if not s.back else -4)); p.c.scale(s.build['wide'], 1)
    if s.back:
        p.part([(-84, -26, 1), (84, -28, 1), (94, 0), (86, 28, 1), (-84, 30, 1), (-94, 2)], a[2], shadow=a[1], lit=a[3], line=3, shade=[[(-100, 8), (0, 12), (100, 4), (100, 40), (-100, 40)], [(-70, -4, 1), (10, 2), (40, -4, 1), (10, 8)]], light=[[(-80, -20), (-10, -20), (-10, -12), (-80, -11)]])
        for x in (-46, 46):
            panel(p, [(x - 8, -31, 1), (x + 8, -31, 1), (x + 9, 33, 1), (x - 8, 33, 1)], 'lea', step=3, shade=[[(x + 2, -40), (x + 20, -40), (x + 20, 40), (x + 2, 40)]]); p.part([(x - 6, -4, 1), (x + 6, -4, 1), (x + 6, 10, 1), (x - 6, 10, 1)], M.steel[3], line=1.8)
    else:
        for x, q in ((-74, 1), (70, 0)):
            p.part([(x - 26, 0), (x, -30), (x + 26, 0), (x, 31)], a[1 + q], shadow=a[q], lit=a[2 + q], line=3, shade=[[(x + 4, -40), (x + 40, -10), (x + 30, 50), (x - 20, 40), (x + 6, 14)]])
            p.stroke([(x - 14, 8), (x - 6, -14), (x + 10, -10), (x + 8, 8), (x - 3, 8)], 8, a[q], taper=(1, .8))
    p.pop()


def vest(p, s):
    b = s.back; C, U = M.cloth, M.under
    if not b:
        bedroll(p, s)
    tall_leg(p, s, True)
    e, h = shirt_sleeve(p, s, True); long_bracer(p, e, h, True); hand(p, s.far_hand, hand_rot(s, True), 'skin', True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'), s=.95)
    tall_leg(p, s, False)
    drape(p, s, 'under', (-62, 62), (.17, .15), (46, 44), sag=20, seed=5, folds=3, wind=.4)                        # the shirt tail under the belt
    space(p, s)
    if b:
        p.part([(-88, 8), (-38, -24), (38, -24), (88, 8), (78, 116), (60, 206), (64, 246, 1), (-64, 246, 1), (-60, 206), (-78, 116)], U[3], shadow=U[2], line=3, line_col=U[0], shade=[[(20, 0), (100, 0), (100, 250), (30, 250)], [(-70, 190), (70, 186), (70, 222), (-70, 222)]])
        p.part([(-70, -8, 1), (-34, -26), (34, -26), (70, -8, 1), (62, 70), (68, 176, 1), (0, 206, 1), (-68, 176, 1), (-62, 70)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(46, -30), (90, -30), (90, 210), (34, 210), (50, 90)], [(-30, 30), (-8, 60), (-10, 110), (-34, 80)], [(-5, 20, 1), (5, 20, 1), (4, 212, 1), (-4, 212, 1)], [(-60, 120), (-10, 150), (-4, 170), (-70, 150)]], light=[[(-58, 0), (-36, -10), (-36, 40), (-54, 60)], [(-56, 160), (-36, 164), (-36, 180), (-60, 184)]])
        p.stroke([(-68, 170), (0, 199), (68, 170)], 9, C[3], taper=(1, 1))
        p.stroke([(-34, 118), (34, 116)], 11, M.lea[2], taper=(1, 1)); p.part([(-8, 106, 1), (8, 106, 1), (8, 128, 1), (-8, 128, 1)], M.steel[2], line=2)
        p.part([(-46, -34, 1), (46, -34, 1), (54, -4), (18, 12), (4, 44, 1), (-20, 14), (-54, -2)], M.accent[2], shadow=M.accent[1], lit=M.accent[3], line=2.8, shade=[[(10, -40), (60, -40), (60, 20), (2, 60), (14, 4)]], light=[[(-44, -18), (-20, -14), (-20, -4), (-46, -8)]])
    else:
        p.part([(-88, 8), (-38, -24), (42, -24), (86, 6), (76, 110), (58, 206), (62, 246, 1), (-60, 246, 1), (-58, 206), (-80, 112)], U[3], shadow=U[2], lit=U[4], line=3, line_col=U[0],
               shade=[[(30, -20), (90, 0), (90, 250), (30, 250), (40, 180), (30, 100)], [(-60, 176), (0, 196), (60, 176), (60, 224), (-60, 224)], [(6, 60, 1), (14, 60, 1), (4, 196, 1), (-3, 196, 1)]], light=[[(-30, 60), (-8, 70), (-10, 120), (-26, 116)]])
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
    if b:
        bedroll(p, s)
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
    b = s.back; C, L_ = M.cloth, M.lea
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
               shade=[[(56, -30), (110, 0), (110, 270), (50, 270), (60, 180), (64, 90)], [(-76, 180), (0, 200), (76, 176), (76, 222), (0, 226), (-76, 220)], [(-6, 40, 1), (5, 36, 1), (4, 180, 1), (-4, 180, 1)], [(-70, 60), (-26, 90), (-20, 110), (-66, 90)]],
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
    wide_belt(p, s, 80, 214, 32, 'lea', 'steel', tail=False)
    x = -72 if not b else 72
    pouch(p, at_waist(s, -x * .62, 238), s.lean * .5, .82); hammer(p, at_waist(s, x, 262), s.lean * .4 + (16 if not b else -16))
    if b:                                                                                                                  # the apron is tied behind
        q = at_waist(s, -4, 232)
        for a_, L in ((22, 86), (-14, 104)):
            p.push(q[0], q[1], a_ + s.lean * .4 + s.wind * .3); p.part([(-7, 0, 1), (7, 0, 1), (13, L, 1), (-8, L - 14, 1)], L_[3], shadow=L_[1], line=2.4, shade=[[(2, 0), (20, 0), (20, 120), (4, 120)]]); p.pop()
        for x_ in (-1, 1):
            p.part([(q[0], q[1] - 6, 1), (q[0] + x_ * 34, q[1] - 24), (q[0] + x_ * 40, q[1] + 6), (q[0], q[1] + 8, 1)], L_[3 if x_ < 0 else 2], shadow=L_[1], line=2.4)
    e, h = skin_arm(p, s, False, (39, 31, 21), True); bracer(p, e, h, 'lea', False, .46, .97, (27, 22)); hand(p, s.near_hand, s.wa, 'lea')
    upper(p, s, False, 'cloth', (45, 42), .44, 'cloth', folds=())


# -- rags: a wanderer. Torn half cloak over one shoulder, bandaged arms, one bare shoulder, trousers in holes --------------------------------
def torn(p, top, low, ramp, seed=1, depth=36, tears=4, step=2, far=False, bow=20):
    """A torn sheet between two ends of an edge above and two below; the lower edge hangs in uneven shreds."""
    R = np.random.default_rng(seed); r = M.__getattr__(ramp); d, c, l = (r[0], r[1], r[2]) if far else (r[step - 1], r[step], r[min(4, step + 1)])
    a, b, e, f = map(A, (*top, *low)); hem, n = [], tears * 2                                                    # a, b: upper left and right; e, f: lower left and right
    dn = unit((e + f) / 2 - (a + b) / 2)
    for i in range(n + 1):
        u = (i + (R.uniform(-.25, .25) if 0 < i < n else 0)) / n
        hem.append((*(f + (e - f) * u + dn * depth * ((R.uniform(.3, 1.0) if i % 2 == 0 else -R.uniform(.5, 1.1)))), 1))
    side = lambda q, w, o: [tuple(q + (w - q) * .35 + np.array([o, 0])), tuple(q + (w - q) * .7 + np.array([o * .5, 0]))]
    pts = [(*a, 1), (*((a + b) / 2 - dn * 5),), (*b, 1)] + side(b, f, bow * .5) + hem + side(a, e, -bow)[::-1]
    sh, li = [], []
    for i in range(tears):
        u = (i + .5 + R.uniform(-.2, .2)) / tears; T, B = a + (b - a) * (.1 + .8 * u), e + (f - e) * u + dn * depth; L = B - T; g = unit(np.array([L[1], -L[0]])); w = np.hypot(*(f - e)) / tears * R.uniform(.24, .46); t0 = R.uniform(0, .3)
        P = lambda q, o: tuple(T + L * q + g * o)
        sh.append([(*P(t0, 0), 1), P(.6, w * .35), (*P(1.1, w), 1), (*P(1.1, -w * .4), 1), P(.7, -w * .15)])
        if u < .75 and not far:
            li.append(([P(t0 + .1, w * .2 + 8), P(.6, w * .45 + 10), P(.95, w * .8 + 12)] if u < .3 else [P(t0 + .1, -10), P(.6, -w * .3 - 9), P(.9, -w * .5 - 10)], 10))
    sh.append([tuple(b - (b - a) * .16), tuple(b + (f - b) * .5 - (f - e) * .22), tuple(f - (f - e) * .2 + dn * 60), tuple(f + (90, 60)), tuple(b + (60, 0))])

    def inner(p):
        for q, w in li:
            p.stroke(q, w, l, taper=(0, .4), peak=.6)
    return p.part(pts, c, shade=sh, shadow=d, line=2.9, inner=inner)


def ragged_leg(p, s, far):
    h, k, a = (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot); h, k, a = A(h), A(k), A(a)
    rot = s.far_foot_rot if far else s.near_foot_rot; u, v = unit(a - k), unit(k - h); D = np.hypot(*(a - k)); n = np.array([v[1], -v[0]]); n = n if n[0] > 0 else -n; m = np.array([u[1], -u[0]]); m = m if m[0] > 0 else -m
    limb(p, k, a, 31, 20, 'skin', far, bulge=.16, lit=not far)
    limb(p, h, k, 47, 39, 'lea', far, lit=not far, folds=((.10, -.9, .5, .10), (.30, .9, -.3, .10), (.72, -.8, .7, .09)))
    d, c, l = tone('lea', far); P = lambda t, o: tuple(k + u * D * t + m * o)
    if far:                                                                                                                   # torn off under the knee
        p.part([(*P(-.06, -39), 1), P(-.10, 0), (*P(-.06, 39), 1), (*P(.20, 36), 1), (*P(.13, 20), 1), (*P(.27, 8), 1), (*P(.12, -8), 1), (*P(.22, -24), 1), (*P(.10, -38), 1)], c, shadow=d, line=2.6, shade=[[P(-.2, 4), P(-.2, 60), P(.4, 60), P(.3, 6)]])
    else:
        p.part([(*P(-.08, -39), 1), P(-.12, 0), (*P(-.08, 39), 1), P(.2, 40), (*P(.42, 33), 1), (*P(.33, 18), 1), (*P(.47, 4), 1), (*P(.34, -10), 1), (*P(.43, -26), 1), (*P(.28, -38), 1)], c, shadow=d, line=2.6, shade=[[P(-.2, 8), P(-.2, 60), P(.6, 60), P(.5, 4), P(.2, 14)]], light=[[P(-.05, -36), P(.05, -20), P(.24, -28), P(.24, -44)]], lit=l)
        q = lambda x, y: tuple(k + n * x + v * y)                                                                            # the knee has gone through
        p.part([(*q(-24, -20), 1), q(-4, -30), (*q(18, -18), 1), q(20, 2), (*q(8, 14), 1), q(-14, 12)], M.skin[2], shadow=M.skin[1], line=2.4, shade=[[q(2, -34), q(30, -30), q(30, 20), q(0, 20)]])
        p.stroke([q(-20, -8), q(0, -3), q(18, -8)], 6, M.lea[3], taper=(1, 1))
    wraps(p, k + u * D * (.50 if not far else .34), a - u * 6, 28, 23, 'under', far, 5 if not far else 6, seed=6 + far, loose=0 if far else 46)
    foot(p, a, rot, 'lea', far); wraps(p, a - u * 26, a + u * 6, 25, 25, 'under', far, 2, seed=2)


def cloak_back(p, s):
    """The part of the half cloak that hangs behind the body."""
    k = s.build['wide']; w = s.wind; a, b = at_waist(s, -100, 20), at_waist(s, 40, 0)
    y = min(-120, s.hip[1] + 130)
    torn(p, (a, b), ((a[0] - 34 * k - w * 2.4 - max(0, s.lean) * 4, y - abs(w) * .5), (s.hip[0] + 10 - w * 1.2, y - 40)), 'cloth', 21, 44, 4, far=True)


def rags(p, s):
    b = s.back; C, U, S = M.cloth, M.under, M.skin; k = s.build['wide']; w = s.wind
    if not b:
        cloak_back(p, s)
    ragged_leg(p, s, True)
    e, h = skin_arm(p, s, True, (34, 27, 19), True); wraps(p, A(e) + (A(h) - A(e)) * .02, h, 25, 21, 'under', True, 5, seed=4)
    sh, el = A(s.far_sh), A(s.far_elbow); wraps(p, sh + (el - sh) * .46, sh + (el - sh) * .74, 30, 28, 'under', True, 3, seed=9)
    hand(p, s.far_hand, hand_rot(s, True), 'skin', True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'), s=.95)
    ragged_leg(p, s, False)
    drape(p, s, 'under', (-66, 66), (.30, .12) if not b else (.14, .34), (52, 50), sag=22, seed=9, folds=3, ragged=34, wind=.6)
    space(p, s)
    if b:
        p.part([(-90, 14), (-40, -24), (40, -24), (90, 14), (82, 116), (64, 206), (70, 246, 1), (-70, 246, 1), (-64, 206), (-82, 116)], U[2], shadow=U[1], lit=U[3], line=3,
               shade=[[(50, -30), (110, 0), (110, 260), (40, 260), (54, 160)], [(-70, 180), (0, 200), (70, 178), (70, 224), (-70, 222)]], light=[[(-80, 30), (-60, 20), (-56, 90), (-74, 100)]])
        p.part([(-96, 16, 1), (-66, -6), (-42, -22, 1), (-52, 40), (-74, 78, 1)], S[2], shadow=S[1], line=2.6, shade=[[(-60, 20), (-30, -20), (-50, 60), (-80, 90), (-76, 50)]])                   # the bare shoulder
    else:
        p.part([(-88, 12), (-38, -22), (42, -22), (88, 10), (80, 112), (62, 206), (68, 246, 1), (-66, 246, 1), (-62, 206), (-84, 112)], U[2], shadow=U[1], lit=U[3], line=3,
               shade=[[(56, -20), (110, 0), (110, 260), (40, 260), (52, 170), (58, 90)], [(-70, 176), (0, 200), (70, 176), (70, 224), (-70, 224)], [(-30, 100), (10, 122), (50, 104), (44, 132), (4, 142), (-34, 124)]], light=[[(-70, 100), (-48, 104), (-46, 150), (-62, 150)]])
        p.part([(96, 12, 1), (66, -8), (40, -28, 1), (-30, -30, 1), (-16, 10), (10, 56, 1), (24, 40, 1), (42, 74, 1), (56, 50, 1), (76, 84, 1)], S[2], shadow=S[1], line=2.6,
               shade=[[(60, -16), (100, 0), (90, 100), (56, 90), (62, 40), (50, 10)], [(-40, -40), (50, -40), (44, 0), (20, -2), (4, -14), (-30, -20)], [(6, 34), (40, 20), (44, 30), (16, 46)]])
        panel(p, [(-10, 142, 1), (30, 136, 1), (36, 182, 1), (-4, 190, 1)], 'cloth', line=2.4, shade=[[(16, 130), (50, 130), (50, 200), (18, 200)]])                                # a patch, sewn on in haste
        for q in ([(-16, 156), (-2, 154)], [(6, 134), (8, 146)], [(12, 182), (14, 194)]):
            p.stroke(q, 8, U[4], taper=(1, 1))
    p.pop()
    q = at_waist(s, 0, 216); p.push(q[0], q[1], s.lean); p.c.scale(k, 1)                                                         # a rope for a belt
    for y in (0, 15):
        p.stroke([(-72, y), (0, y + 12), (72, y - 2)], 13, U[3 if y else 4], taper=(1, 1)); p.stroke([(-72, y + 6), (0, y + 18), (72, y + 4)], 5, U[1], taper=(1, 1))
    if not b:
        for x, L in ((26, 74), (40, 58)):
            p.stroke([(x, 14), (x + 6 - w * .1, L * .6), (x - w * .3, L + 12)], 10, U[3], taper=(1, .8))
        p.part([(18, 2), (34, -2), (46, 10), (40, 28), (22, 28)], U[4], shadow=U[2], line=2.4, shade=[[(30, 8), (50, 4), (50, 34), (20, 34)]])
    p.pop()
    if b:                                                                                                                      # the cloak falls from the near shoulder across the back
        a, c = at_waist(s, -54, -18), at_waist(s, 104, 14); y = min(-130, s.hip[1] + 112)
        torn(p, (a, c), ((s.hip[0] - 100 * k - w * 2.0, y - 66), (s.hip[0] + 92 * k - w * 1.1, y)), 'cloth', 33, 46, 4, bow=10)
    e, h = skin_arm(p, s, False, (35, 28, 20), True); wraps(p, A(e) + (A(h) - A(e)) * .02, h, 27, 22, 'under', False, 5, seed=5, loose=52 if not s.two else 0)
    hand(p, s.near_hand, s.wa, 'skin', s=.97)
    # the cloak on the shoulder and the wound cowl, over the arm
    x, y = s.near_sh; g = angle(s); i = 1 if not b else -1
    p.push(x, y, g * .5); p.c.scale(i * (.94 if k < .9 else 1), 1)
    p.part([(-50, 30), (-42, -22), (0, -52), (50, -46, 1), (60, 10), (50, 70, 1), (34, 52, 1), (24, 100, 1), (6, 74, 1), (-8, 118, 1), (-26, 82, 1), (-42, 96, 1)], C[2], shadow=C[1], lit=C[3], line=3,
           shade=[[(16, -40), (70, -50), (70, 120), (14, 120), (28, 40)] if i > 0 else [(-60, -10), (-22, -10), (-26, 50), (-12, 130), (-70, 130)], [(-6, 10, 1), (4, 60), (2, 120, 1), (-16, 120, 1), (-10, 60)]], light=[[(-34, -14), (-6, -36), (0, -26), (-28, 6)]] if i > 0 else [[(8, -40), (40, -40), (36, -20), (10, -20)]])
    p.pop()
    space(p, s)
    if b:
        p.part([(-58, -18), (-40, -44), (0, -36), (42, -46), (66, -14), (30, 20), (-20, 22)], C[3], shadow=C[1], lit=C[4], line=3, shade=[[(0, -30), (50, -50), (80, -10), (30, 30), (-30, 34), (20, 0)], [(-50, -16), (-10, -4), (30, -10), (-10, 6), (-50, -2)]])
    else:
        p.part([(-70, 2), (-52, -40, 1), (-32, -34), (-10, 2), (12, 10), (40, -28), (54, -36, 1), (64, -8), (36, 34), (0, 52), (-40, 40)], C[3], shadow=C[1], lit=C[4], line=3,
               shade=[[(10, 6), (44, -40), (76, -20), (40, 44), (-4, 60), (-30, 52), (20, 26)], [(-50, -24), (-24, 8), (4, 26), (-4, 34), (-40, 18), (-60, -6)]], light=[[(-62, 2), (-52, -8), (-30, 18), (-40, 24)]])
    p.pop()


# -- dress: made for fighting. High collar, tight waist, a long panel before and behind, open hips, breeches and high slim boots -------------
def fall(p, s, x, length, w0, w1, ramp, seed=1, step=2, far=False, trim='gold', tip=40, follow=.6, wind=1.0, folds=3):
    """A long panel sewn to the waist at x, w0 wide there and w1 at the bottom, cut to a point."""
    k = s.build['wide']; c = A(at_waist(s, x, 222)); ax = np.array([math.cos(math.radians(s.lean)), math.sin(math.radians(s.lean))])
    kn = (A(s.near_knee) + A(s.far_knee)) / 2; blow = -s.wind * wind
    m = np.array([c[0] + (kn[0] - s.hip[0]) * follow + blow * 1.5 - max(0, s.lean) * 2.2 * wind, min(-150, c[1] + length - abs(blow) * .5 - abs(s.lean) * 1.0)])
    a, b = c - ax * w0 * k, c + ax * w0 * k; e, f = m + np.array([-w1 * k, -tip * .2]), m + np.array([w1 * k, -tip * .5]); t = m + np.array([-w1 * .15 * k, tip])
    v = unit(m - c); R = np.random.default_rng(seed); r = M.__getattr__(ramp); d, col, l = (r[0], r[1], r[2]) if far else (r[step - 1], r[step], r[min(4, step + 1)])
    bend = np.array([blow * .35, 0]); M1 = lambda p0, p1, t_, o: tuple(p0 + (p1 - p0) * t_ - bend * math.sin(t_ * 3.1) + np.array([o, 0]))
    pts = [(*a, 1), (*b, 1), M1(b, f, .35, 5), M1(b, f, .72, 4), (*f, 1), (*t, 1), (*e, 1), M1(a, e, .72, -4), M1(a, e, .35, -5)]
    sh = [[tuple(b - (b - a) * .10), M1(b - (b - a) * .28, f - (f - e) * .3, .5, 0), tuple(f - (f - e) * .26 + v * 70), tuple(f + (70, 70)), tuple(b + (40, 0))]]
    li = []
    for i in range(folds):
        u = (i + .4 + R.uniform(-.15, .15)) / folds; T = a + (b - a) * u; B = e + (f - e) * u + v * tip; L = B - T; g = unit(np.array([L[1], -L[0]])); w = w1 * 2 * k / folds * R.uniform(.24, .46); t0 = R.uniform(0, .35)
        P = lambda q, o: tuple(T + L * q + g * o - bend * math.sin(q * 3.1))
        sh.append([(*P(t0, 0), 1), P(.6, w * .3), (*P(1.1, w * .8), 1), (*P(1.1, -w * .5), 1), P(.7, -w * .2)])
        if u < .7 and not far:
            li.append([P(t0 + .06, -9), P(.55, -w * .3 - 9), P(.92, -w * .55 - 10)])
    sh.append([tuple(a - v * 10), tuple(b - v * 10), tuple(b + v * 18), tuple(c + v * 26), tuple(a + v * 14)])

    def inner(p):
        for q in li:
            p.stroke(q, 11, l, taper=(0, .4), peak=.6)
        if trim:
            p.stroke([q[:2] for q in pts[2:]], 16, M.__getattr__(trim)[1 if far else 2], taper=(1, 1))
    return p.part(pts, col, shade=sh, shadow=d, line=2.9, inner=inner)


def slim_leg(p, s, far):
    h, k, a = (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot); h, k, a = A(h), A(k), A(a); u = unit(a - k); D = np.hypot(*(a - k)); q = s.build['wide'] ** .4
    leg(p, s, far, 'under', r=(45 * q, 31 * q), boot_top=-.02)
    m = np.array([u[1], -u[0]]); m = m if m[0] > 0 else -m; P = lambda t, o: tuple(k + u * D * t + m * o * q); d, c, l = tone('lea', far)
    p.part([(*P(-.03, -37), 1), P(-.17, -4), (*P(-.02, 37), 1), (*P(.09, 35), 1), P(.04, 0), (*P(.09, -35), 1)], c, shadow=d, lit=l, line=2.6, shade=[[P(-.3, 8), P(-.3, 60), P(.3, 60), P(.2, 4)]], light=[] if far else [[P(-.06, -34), P(-.13, -8), P(-.08, -4), P(.0, -32)]])     # the boot rises to a point over the knee
    p.stroke([P(.02, -36), P(-.03, 0), P(.02, 36)], 8, M.gold[1 if far else 2], taper=(1, 1))
    if not far:
        p.stroke([P(.14, 6), P(.45, 10), P(.84, 4)], 7, d, taper=(1, .6))
        for t in (.24, .40, .56):
            p.stroke([P(t, -4), P(t + .03, 18)], 7, M.gold[2], taper=(1, 1))


def dress(p, s):
    b = s.back; C, U = M.cloth, M.under; k = s.build['wide']; girl = k < .95
    if not b:
        fall(p, s, -26, 336, 60, 96, 'accent', seed=5, far=False, step=1, trim=None, tip=30, follow=.35, wind=1.2, folds=3)
    slim_leg(p, s, True)
    open_ = not s.two and s.state in ('idle', 'walk', 'hit', 'death')
    e, h = arm(p, s, True, 'under', (30, 24, 18)); bracer(p, e, h, 'lea', True, .40, .97, (23, 19)); hand(p, s.far_hand, hand_rot(s, True), 'skin', True, open_=open_, s=.9)
    puff(p, s, True)
    slim_leg(p, s, False)
    hip_flare(p, s)
    space(p, s)
    w = 60 if not girl else 58                                                                                                # half the waist
    if b:
        p.part([(-88, 10), (-36, -26), (36, -26), (88, 10), (80, 90), (w, 196), (w + 14, 250, 1), (-w - 14, 250, 1), (-w, 196), (-80, 90)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(44, -30), (100, 0), (100, 260), (34, 260), (40, 180), (54, 90)], [(-70, 178), (0, 200), (70, 176), (70, 214), (-70, 214)]], light=[[(-78, 16), (-50, -6), (-44, 12), (-68, 50)]])
        for y in (56, 84, 112, 140, 168):                                                                                    # laced down the spine
            p.stroke([(-15, y), (13, y + 16)], 7, M.gold[2], taper=(1, 1)); p.stroke([(15, y), (-13, y + 16)], 6, M.gold[1], taper=(1, 1))
        p.stroke([(-20, 40), (-19, 194)], 6, C[0], taper=(1, 1)); p.stroke([(20, 40), (19, 194)], 6, C[0], taper=(1, 1))
        p.part([(-36, -52, 1), (36, -52, 1), (46, -14, 1), (0, 0), (-46, -14, 1)], C[3], shadow=C[1], lit=C[4], line=2.8, shade=[[(6, -60), (60, -60), (60, 10), (12, 10)]])
        p.stroke([(-46, -16), (0, -3), (46, -16)], 8, M.gold[2], taper=(1, 1))
    else:
        p.part([(-84, 10), (-36, -24), (40, -24), (82, 8), (78, 88), (w - 2, 196), (w + 14, 250, 1), (-w - 14, 250, 1), (-w, 196), (-80, 92)], C[2], shadow=C[1], lit=C[3], line=3,
               shade=[[(62, -20), (100, 0), (100, 260), (34, 260), (42, 186), (58, 110)], ([(-66, 118), (-30, 132), (4, 124), (40, 134), (70, 112), (70, 140), (30, 152), (-30, 150), (-70, 140)] if girl else [(10, 110), (40, 120), (70, 104), (64, 140), (24, 132)]), [(-70, 180), (0, 198), (70, 178), (70, 216), (-70, 216)]],
               light=[[(-70, 34), (-50, 24), (-44, 78), (-62, 86)], [(-54, 146), (-40, 150), (-40, 178), (-52, 176)]])
        # a long front closing that runs from the collar over the chest to the side
        p.stroke([(8, -6), (24, 40), (52, 84), (46, 150), (34, 200)], 10, M.gold[2], taper=(1, 1))
        for x, y in ((14, 24), (38, 66), (48, 112), (42, 158)):
            p.part([(x - 20, y - 6, 1), (x + 5, y - 4, 1), (x + 5, y + 7, 1), (x - 20, y + 5, 1)], M.gold[3], line=2.2)
        p.part([(-34, -58, 1), (4, -46), (44, -58, 1), (50, -16, 1), (10, 6), (-42, -14, 1)], C[3], shadow=C[1], lit=C[4], line=2.8, shade=[[(14, -60), (60, -60), (60, 10), (10, 14)]], light=[[(-32, -52), (-14, -46), (-18, -14), (-36, -20)]])
        p.stroke([(-42, -16), (8, 4), (50, -18)], 8, M.gold[2], taper=(1, 1))
    p.pop()
    sash(p, s)
    e, h = arm(p, s, False, 'under', (31, 25, 19)); bracer(p, e, h, 'lea', False, .40, .97, (25, 20)); hand(p, s.near_hand, s.wa, 'lea', s=.92)
    puff(p, s, False)


def puff(p, s, far):
    """A gathered sleeve head, banded above the elbow."""
    sh, el = (A(s.far_sh), A(s.far_elbow)) if far else (A(s.near_sh), A(s.near_elbow)); v = unit(el - sh); L = np.hypot(*(el - sh)); n = np.array([v[1], -v[0]]); dk = 1 if n @ np.array([.62, .78]) > 0 else -1
    k = (.92 if far else 1) * s.build['wide'] ** .5; d, c, l = tone('cloth', far); P = lambda t, o: tuple(sh + v * L * t + n * o * dk * k)
    p.part([P(-.24, 0), P(-.16, 46), P(.24, 60), (*P(.60, 33), 1), P(.66, 0), (*P(.60, -33), 1), P(.24, -62), P(-.18, -48)], c, shadow=d, lit=l, line=2.9,
           shade=[[P(-.3, 16), P(.2, 22), P(.7, 8), P(.7, 80), P(-.3, 80)], [(*P(.62, -14), 1), P(.3, -24), (*P(.05, -20), 1), P(.3, -14), (*P(.62, -4), 1)]], light=[] if far else [[P(-.1, -34), P(.2, -46), P(.44, -40), P(.2, -30)]])
    roll(p, sh + v * L * .62, v, 32 * k, 'gold', far, 14)


def hip_flare(p, s):
    """Two short rounded skirts on the hips, open before and behind."""
    b = s.back
    drape(p, s, 'cloth', (-60, 60), (.34, .34), (60, 58), sag=-16, slits=(), seed=12, folds=4, trim='gold', y=216, wind=.6)
    if b:
        fall(p, s, -4, 318, 44, 76, 'cloth', seed=18, tip=60, follow=.5, wind=1.0, folds=4)
    else:
        fall(p, s, 10, 288, 38, 54, 'cloth', seed=8, tip=66, follow=.75, wind=.8, folds=3)


def sash(p, s):
    """A broad sash wound twice, knotted on the near hip, its ends hanging."""
    b = s.back; a = M.accent; x = -46 if not b else 46; w = s.wind; q = at_waist(s, x, 226)
    for dx, L, o in ((-16, 150, 26), (10, 118, 20)):
        z = (q[0] + dx - w * 1.1 - max(0, s.lean) * 1.5, q[1] + L)
        p.part([(q[0] - 9, q[1], 1), (q[0] + 12, q[1], 1), (q[0] + 14 + dx * .5 - w * .3, q[1] + L * .5), (z[0] + o * .7, z[1] - 10, 1), (z[0] - o * .2, z[1] + 16, 1), (z[0] - o * .8, z[1] - 6, 1), (q[0] - 14 + dx * .5 - w * .3, q[1] + L * .5)], a[2], shadow=a[1], lit=a[3], line=2.6,
               shade=[[(q[0] + 2, q[1]), (q[0] + 4 + dx * .5 - w * .3, q[1] + L * .5), (z[0] + 2, z[1] + 20), (z[0] + 60, z[1] + 10), (q[0] + 40, q[1])]])
    p.push(*at_waist(s, 0, 194), s.lean); p.c.scale(s.build['wide'], 1)
    p.part([(-61, -4, 1), (0, 8), (61, -6, 1), (67, 40, 1), (0, 56), (-68, 42, 1)], a[2], shadow=a[1], lit=a[3], line=2.8, shade=[[(30, -10), (80, -10), (80, 60), (22, 60)], [(-70, 22), (0, 34), (70, 20), (70, 27), (0, 42), (-70, 29)]], light=[[(-56, 2), (-20, 9), (-20, 17), (-57, 12)]])
    p.pop()
    p.part([(q[0] - 18, q[1] - 20), (q[0] + 12, q[1] - 22), (q[0] + 20, q[1]), (q[0] + 4, q[1] + 14), (q[0] - 18, q[1] + 8)], a[3], shadow=a[1], line=2.6, shade=[[(q[0], q[1] - 6), (q[0] + 30, q[1] - 10), (q[0] + 20, q[1] + 30), (q[0] - 14, q[1] + 20)]])


# -- leather: studded cuirass, layered guards on both shoulders and thighs, gorget, knee cops -------------------------------------------------
def studs(p, pts, r=6, col=None):
    for x, y in pts:
        p.part([(x - r, y - r), (x + r, y - r), (x + r, y + r), (x - r, y + r)], col or M.steel[3], line=1.6)


def plate_leg(p, s, far):
    h, k, a = (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot); h, k, a = A(h), A(k), A(a)
    leg(p, s, far, 'cloth', r=(45, 34), boot_top=.20)
    v, u = unit(k - h), unit(a - k); D = np.hypot(*(a - k)); m = np.array([u[1], -u[0]]); m = m if m[0] > 0 else -m; d, c, l = tone('lea', far)
    P = lambda t, o: tuple(k + u * D * t + m * o)                                                                               # a shin guard strapped over the boot
    p.part([(*P(.14, -20), 1), P(.10, 10), (*P(.14, 38), 1), P(.45, 36), (*P(.80, 22), 1), P(.84, 2), (*P(.76, -14), 1), P(.45, -22)], l if far else M.lea[3], shadow=c if far else M.lea[2], lit=M.lea[4], line=2.7, shade=[[P(.05, 14), P(.4, 16), P(.9, 6), P(.9, 60), P(.05, 60)]], light=[] if far else [[P(.18, -14), P(.45, -14), P(.45, -4), P(.18, -2)]])
    for t in (.30, .62):
        p.stroke([P(t, -34), P(t + .02, 0), P(t, 40)], 9, M.lea[0 if far else 1], taper=(1, 1)); q = P(t + .02, 6); studs(p, [q], 6, M.steel[2 if far else 3])
    x, y = k; d, c, l = tone('steel', far)
    p.part([(x - 34, y - 14), (x + 2, y - 36), (x + 36, y - 12), (x + 32, y + 16), (x + 4, y + 34, 1), (x - 28, y + 14)], c, shadow=d, lit=l, line=2.7, shade=[[(x + 6, y - 40), (x + 50, y - 20), (x + 50, y + 40), (x + 4, y + 40)]], light=[[(x - 22, y - 12), (x - 2, y - 26), (x, y - 16), (x - 16, y - 4)]])


def thigh_guard(p, s, far, plates=3):
    """Overlapping leather plates that hang from the belt along the thigh."""
    h, k = (A(s.far_hip), A(s.far_knee)) if far else (A(s.near_hip), A(s.near_knee)); v = unit(k - h); L = np.hypot(*(k - h)); o = np.array([-v[1], v[0]]); side = -1 if (far == s.back) else 1             # o points left for a leg that hangs down
    side = 1 if (not far) != s.back else -1; d, c, l = tone('lea', far); wd = s.build['wide'] ** .5
    P = lambda t, x: tuple(h + v * L * t + o * side * x * wd)
    for i in range(plates - 1, -1, -1):
        t = -.15 + i * .21; e = i * 4; right = -1 if side > 0 else 1                                                             # which way is away from the light
        p.part([(*P(t, 56 + e), 1), P(t - .02, 10), (*P(t, -32), 1), (*P(t + .22, -34), 1), P(t + .30, 8), (*P(t + .25, 62 + e), 1)], c, shadow=d, lit=l, line=3,
               shade=[[P(t - .1, right * 12 + 8), P(t + .2, right * 16 + 8), P(t + .4, right * 14 + 8), P(t + .4, right * 90 + 8), P(t - .1, right * 90 + 8)], [P(t - .05, 80), P(t + .02, 10), P(t - .05, -60), P(t + .03, -60), P(t + .08, 10), P(t + .04, 80)]] if i else [[P(t - .1, right * 12 + 8), P(t + .2, right * 16 + 8), P(t + .4, right * 14 + 8), P(t + .4, right * 90 + 8), P(t - .1, right * 90 + 8)]],
               light=[] if far else [[P(t + .17, 54 + e), P(t + .22, 12), P(t + .17, 8), P(t + .12, 52 + e)]])
        if not far:
            studs(p, [P(t + .15, 42), P(t + .15, -20)], 5.5, M.steel[2])


def shoulder_guard(p, s, far, plates=3):
    b = s.back; x, y = s.far_sh if far else s.near_sh; i = 1 if (not far) != b else -1; k = (1.0 if far else 1.14) * (.90 if s.build['wide'] < .9 else 1); r = M.lea; q = 1 if far else 2
    p.push(x - i * 12, y - 12, max(-62, min(62, angle(s, far) * .72))); p.c.scale(i * k, k)
    lit = i > 0
    for j in range(plates - 1, -1, -1):
        y_ = j * 27; w = 60 - j * 5
        p.part([(-w, 30 + y_, 1), (-w + 2, -8 + y_), (-6, -44 + y_), (40, -30 + y_, 1), (48 - j * 3, 12 + y_), (46 - j * 5, 28 + y_, 1), (0, 22 + y_)], r[q], shadow=r[q - 1], lit=r[q + 1] if j else r[q + 2], line=3,
               shade=[[(10, -50 + y_), (70, -50 + y_), (70, 40 + y_), (16, 40 + y_), (22, -6 + y_)] if lit else [(-80, -20 + y_), (-26, -20 + y_), (-22, 40 + y_), (-80, 40 + y_)]], light=[[(-46, 0 + y_), (-10, -32 + y_), (-2, -24 + y_), (-36, 10 + y_)] if lit else [(6, -34 + y_), (30, -30 + y_), (30, -18 + y_), (4, -20 + y_)]])
        p.stroke([(-w + 2, 24 + y_), (0, 15 + y_), (46 - j * 5, 22 + y_)], 7, r[q - 1], taper=(1, 1)); 
        if j == 0:
            studs(p, [(-w + 16, 12), (-6, 4), (30, 8)], 6, M.steel[q + (0 if far else 1)])
    p.pop()


def leather(p, s):
    b = s.back; C, L_, K = M.cloth, M.lea, M.steel
    plate_leg(p, s, True)
    e, h = arm(p, s, True, 'cloth', (38, 31, 23)); bracer(p, e, h, 'lea', True, .10, .97, (30, 22)); hand(p, s.far_hand, hand_rot(s, True), 'lea', True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'))
    shoulder_guard(p, s, True)
    plate_leg(p, s, False)
    drape(p, s, 'cloth', (-68, 68), (.42, .42), (48, 48), sag=18, seed=14, folds=5, wind=.5)
    thigh_guard(p, s, True, 3); thigh_guard(p, s, False, 3)
    space(p, s)
    if b:
        p.part([(-96, 10), (-42, -26), (42, -26), (96, 10), (88, 110), (68, 200), (76, 244, 1), (-76, 244, 1), (-68, 200), (-88, 110)], L_[2], shadow=L_[1], lit=L_[3], line=3.2,
               shade=[[(52, -30), (110, 0), (110, 260), (40, 260), (52, 180), (60, 90)], [(-76, 176), (0, 196), (76, 174), (76, 216), (-76, 216)]], light=[[(-84, 18), (-52, -4), (-48, 20), (-74, 50)]])
        for y, w in ((78, 84), (128, 76), (178, 66)):                                                                             # bands riveted across the back
            p.stroke([(-w, y - 6), (0, y + 9), (w, y - 8)], 9, L_[0], taper=(1, 1)); p.stroke([(-w, y - 14), (0, y + 1), (w * .4, y - 6)], 7, L_[3], taper=(1, 1)); studs(p, [(x, y - 24 + (w - abs(x)) * .14) for x in (-w + 18, w - 20)], 6, K[2])
        p.part([(-50, -46, 1), (0, -40), (50, -46, 1), (60, -8), (0, 14), (-60, -8)], L_[3], shadow=L_[1], lit=L_[4], line=2.9, shade=[[(8, -50), (70, -50), (70, 10), (14, 20)]])
    else:
        p.part([(-94, 10), (-40, -24), (44, -24), (90, 8), (84, 108), (66, 200), (74, 244, 1), (-74, 244, 1), (-68, 200), (-90, 110)], L_[2], shadow=L_[1], lit=L_[3], line=3.2,
               shade=[[(62, -20), (110, 0), (110, 260), (38, 260), (50, 180), (62, 90)], [(-70, 118), (-20, 132), (8, 122), (40, 132), (80, 112), (60, 146), (8, 140), (-30, 150)], [(-72, 184), (0, 202), (72, 180), (72, 216), (-72, 216)]], light=[[(-76, 34), (-50, 26), (-20, 40), (-26, 72), (-66, 84)], [(-58, 150), (-38, 156), (-38, 180), (-56, 176)]])
        p.stroke([(8, 20), (12, 110), (8, 206)], 7, L_[0], taper=(1, 1))                                                             # the cuirass opens down the front
        for y in (62, 104, 146, 188):
            p.part([(-20, y - 7, 1), (34, y - 5, 1), (34, y + 8, 1), (-20, y + 6, 1)], L_[4], shadow=L_[2], line=2.3, shade=[[(16, y - 10), (40, y - 10), (40, y + 12), (16, y + 12)]]); studs(p, [(14, y + 1)], 6, K[3])
        studs(p, [(-68, 96), (-46, 104), (56, 98), (-56, 164), (48, 164)], 6, K[2])
        p.part([(-50, -44, 1), (-30, -34), (6, -4), (46, -36), (60, -44, 1), (70, -6), (40, 26), (8, 42), (-34, 28), (-62, -4)], L_[3], shadow=L_[1], lit=L_[4], line=3,
               shade=[[(16, 2), (50, -44), (80, -20), (44, 34), (4, 50)], [(-36, -36), (4, 2), (0, 14), (-46, -20)]], light=[[(-52, -6), (-36, -8), (-14, 14), (-24, 20)]])
        p.stroke([(-60, -2), (-34, 24), (8, 38), (40, 22), (68, -4)], 7, K[2], taper=(1, 1))
    p.pop()
    wide_belt(p, s, 77, 212, 34, 'lea', 'steel', tail=False)
    e, h = arm(p, s, False, 'cloth', (39, 32, 24)); bracer(p, e, h, 'lea', False, .10, .97, (32, 23))
    hand(p, s.near_hand, s.wa, 'lea')
    shoulder_guard(p, s, False)


def register(cast):
    cast.body('tunic', tunic)
    cast.body('vest', vest)
    cast.body('apron', apron)
    cast.body('rags', rags)
    cast.body('dress', dress)
    cast.body('leather', leather)
