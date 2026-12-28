"""Mail and plate, the rank gear worn over any body, capes, runes, and the dirt and blood of a hard life.

Gear lies on top of the whole body picture, so it cuts itself away (`wipe`) wherever an arm or the torso passes in front of it.
Shoulder shapes are given with the outer side toward minus x and mirrored for the other shoulder; light and shadow never are."""
import skia
from parts import *
from bodies import torso_space, hand_rot
from pix import UNIT

BLOOD, GORE = '8a1420', '4a0a14'


# ---------------------------------------------------------------- tools

def bone(a, b):
    """f(t, o): t along the bone, o across it, plus toward the light."""
    a, b = A(a), A(b); v = b - a; n = np.array([v[1], -v[0]]) / max(np.hypot(*v), 1)
    if n @ np.array(SHADOW_DIR) > 0:
        n = -n
    return lambda t, o=0: tuple(a + v * t + n * o)


def wipe(p, pts):
    """Takes away what this layer has drawn so far, so the body below shows through."""
    p.c.drawPath(pts if isinstance(pts, skia.Path) else curve(pts), skia.Paint(AntiAlias=False, BlendMode=skia.BlendMode.kClear))


def wipe_arm(p, s, far=False, r=(40, 30, 25), upper=True):
    sh, el, ha = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand)
    for a, b, q, w in ((sh, el, r[0], r[1]), (el, ha, r[1], r[2]))[0 if upper else 1:]:
        f = bone(a, b); wipe(p, [(*f(0, q), 1), (*f(1, w), 1), (*f(1, -w), 1), (*f(0, -q), 1)])
        for c, k in ((a, q), (b, w)):
            wipe(p, [(c[0] - k, c[1]), (c[0], c[1] - k), (c[0] + k, c[1]), (c[0], c[1] + k)])
    x, y = ha; wipe(p, [(x - 27, y), (x, y - 27), (x + 27, y), (x, y + 27)])


def in_torso(p, s):
    torso_space(p, s); p.c.scale(s.build['wide'], s.build['spine'])


def arm_of(s, far):
    return (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand)


def leg_of(s, far):
    return (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot)


def outer(s, far):
    """-1 when this shoulder's outer side is on the left of the picture."""
    return -1 if far == s.back else 1


def metal(p, pts, far=False, shade=(), light=(), glint=(), ramp='steel', line=2.6, trim=None, tw=9, dim=0):
    """A plate: colour, one hard shadow, a lit patch, a small glint, and a trimmed edge if wanted."""
    r = M.__getattr__(ramp); k = 1 if far else 0; k += dim

    def more(p):
        for g in glint:
            if not far:
                p.fill(g, r[4])
        for t in trim or ():
            p.stroke(t, tw, M.gold[1 if far else 2], taper=(1, 1))
            if not far:
                p.stroke([(x - 2, y - 3) for x, y, *_ in t[:max(2, len(t) // 2)]], tw * .6, M.gold[3], taper=(1, .4))
    return p.part(pts, r[max(0, 2 - k)], shade=shade, shadow=r[max(0, 1 - k)], light=light, lit=r[3 - k], line=line, inner=more, line_col=r[0] if not far else None)


# ---------------------------------------------------------------- body_mail

def rings(p, s, path, shade=(), light=(), far=False):
    """Chain mail: rows of short bright links on the pixel grid, thinning out in the shadow. The grid rides with the neck."""
    r = M.steel; ox, oy = (round(v / UNIT) * UNIT for v in s.neck); b = path.getBounds()
    base, link = (r[0], r[1]) if far else (r[1], r[2])

    def rows(col, thin=False):
        pt = skia.Paint(AntiAlias=False, Color=int('ff' + col, 16))
        for j in range(int((b.top() - oy) // UNIT) - 1, int((b.bottom() - oy) // UNIT) + 2):
            if j % 2:
                continue
            for i in range(int((b.left() - ox) // UNIT) - 4, int((b.right() - ox) // UNIT) + 4):
                if (i + (j // 2) * 2) % 4 < 2 and not (thin and (j // 2) % 2):
                    p.c.drawRect(skia.Rect.MakeXYWH(ox + i * UNIT, oy + j * UNIT, UNIT, UNIT), pt)

    def inner(p):
        rows(link)
        for q, c0, c1 in [(q, r[0], base if not far else None) for q in shade] + [(q, r[2], r[3]) for q in light if not far]:
            p.c.save(); p.c.clipPath(curve(q), doAntiAlias=False); p.c.drawPaint(p.paint(c0))
            if c1:
                rows(c1)
            p.c.restore()
    p.part(path, base, inner=inner, line=2.8, line_col=INK)


def tube(a, b, ra, rb):
    f = bone(a, b)
    return curve([f(0, ra), f(.3, ra * 1.06), f(.7, (ra + rb) / 2 * 1.04), f(1, rb), f(1.12, 0), f(1, -rb), f(.7, -(ra + rb) / 2 * 1.04), f(.3, -ra * 1.06), f(0, -ra), f(-.15, 0)])


def mail_arm(p, s, far):
    sh, el, ha = arm_of(s, far); wr = wrist(el, ha); f, g = bone(sh, el), bone(el, wr)
    limb(p, el, wr, 25, 19, 'under', far, folds=FORE)
    q = g(.42)
    rings(p, s, tube(el, q, 29, 31), [[g(-.2, -4), g(.6, -8), g(.6, -50), g(-.2, -50)]], (), far)
    rings(p, s, tube(sh, el, 38, 30), [[f(-.2, -8), f(.5, -2), f(1.2, -10), f(1.2, -60), f(-.2, -60)]], [[f(.25, 14), f(.6, 10), f(.7, 40), f(.2, 50)]], far)
    bracer(p, el, wr, 'lea', far, t0=.50, r=(25, 21))
    return el, wr


def flap(p, s, x0, x1, length, seed):
    """The tabard below the belt: a banner with a gold edge, cut to two points, that swings with legs and wind."""
    hx, hy = s.hip; y0 = hy - 28; kn = (s.near_knee[0] + s.far_knee[0]) / 2
    dx = (kn - hx) * .35 - s.wind * .9 - max(s.lean, 0) * 2.4; y1 = y0 + length - abs(s.wind) * .3 - abs(s.lean) * .8
    a, b, m = hx + x0 * 1.15 + dx, hx + x1 * 1.15 + dx, hx + (x0 + x1) / 2 + dx
    L = [(hx + x0, y0, 1), (hx + x0 - 5 + dx * .35, (y0 + y1) / 2), (a, y1 - 8, 1), ((a + m) / 2, y1 + 24, 1), (m, y1 - 14, 1), ((b + m) / 2, y1 + 18, 1), (b, y1 - 16, 1), (hx + x1 + 5 + dx * .35, (y0 + y1) / 2), (hx + x1, y0, 1)]
    cloth(p, L[::-1], 'cloth', [((hx + x0 * .4, y0 + 4), ((a + m) / 2 + 4, y1 + 10), 34), ((hx + x1 * .6, y0 + 10), ((b + m) / 2 + 8, y1 + 8), 40)], seed, hem=L)


def body_mail(p, s):
    b = s.back; k = s.build['wide']; T = s.on_torso
    (nh, nk, _), (fh, fk, _) = leg_of(s, False), leg_of(s, True)
    leg(p, s, True, 'under', plate='steel'); mail_arm(p, s, True)
    hand(p, s.far_hand, hand_rot(s, True), far=True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'))
    leg(p, s, False, 'under', plate='steel')
    # the skirt of the hauberk, split where the legs part, then the chest
    L, R, lx, rx = (nh, nk, -1, 1) if not b else (fh, fk, -1, 1), (fh, fk, 1, 1) if not b else (nh, nk, 1, 1), 0, 0
    l0, r0 = bone(L[0], L[1])(.46), bone(R[0], R[1])(.46)
    w = s.wind * .35; wl, wr_ = T(-66 * k, 200), T(66 * k, 200); hem = max(l0[1], r0[1])
    mid = ((l0[0] + r0[0]) / 2, (l0[1] + r0[1]) / 2 - 34)
    pts = [(*wl, 1), (*wr_, 1), (wr_[0] + 16 * k, s.hip[1] - 6), (r0[0] + 52 * k, r0[1] - 20), (r0[0] + 46 * k - w * .3, r0[1] + 14, 1), (r0[0], r0[1] + 18), (mid[0] + 22, mid[1] + 34, 1), (mid[0], mid[1] - 30, 1),
           (mid[0] - 16, mid[1] + 36, 1), (l0[0], l0[1] + 20), (l0[0] - 52 * k - w, l0[1] + 12, 1), (l0[0] - 50 * k - w * .5, l0[1] - 30), (wl[0] - 14 * k, s.hip[1] - 6)]
    rings(p, s, curve(pts), [[(s.hip[0] + 34, -900), (s.hip[0] + 24, s.hip[1]), (r0[0] + 14, r0[1] + 60), (r0[0] + 160, r0[1] + 60), (r0[0] + 190, -900)], [wl, wr_, (wr_[0], wr_[1] + 46), (wl[0], wl[1] + 40)]],
          [[(l0[0] - 40, l0[1] - 74), (l0[0] - 8, l0[1] - 60), (l0[0] - 6, l0[1] - 4), (l0[0] - 38, l0[1] - 10)]])
    ch = [(*T(x * k, y), c) for x, y, c in ((-94, 10, 0), (-40, -20, 0), (40, -20, 0), (92, 8, 0), (86, 110, 0), (66, 215, 1), (-66, 215, 1), (-90, 110, 0))]
    rings(p, s, curve(ch), [[T(x * k, y) for x, y in ((40, -30), (110, 0), (110, 230), (40, 230))]])
    # tabard: chest and flap are one length of cloth, held by the belt
    c = M.cloth; a = M.accent; torso_space(p, s); p.c.scale(k, s.build['spine'])
    if not b:
        p.part([(-66, -2, 1), (-30, -20), (38, -20), (66, -2, 1), (60, 70), (50, 140), (54, 240, 1), (-52, 240, 1), (-50, 140), (-62, 70)], c[2], shadow=c[1], line=3, lit=c[3],
               shade=[[(30, -30), (80, -20), (80, 250), (26, 250), (34, 170), (20, 90)], [(-46, 240), (-40, 150), (-14, 200), (-20, 240)], [(-70, 120), (-34, 150), (10, 150), (-34, 168), (-70, 150)]],
               light=[[(-52, 6), (-22, 2), (-18, 60), (-34, 96), (-52, 66)]])
        p.part([(4, 34, 1), (42, 74, 1), (4, 126, 1), (-32, 74, 1)], M.gold[2], shade=[[(4, 20), (60, 74), (4, 140), (12, 74)]], shadow=M.gold[1], line=2.2); p.part([(4, 54, 1), (24, 76, 1), (4, 104, 1), (-16, 76, 1)], a[2], shade=[[(6, 40), (40, 76), (6, 120)]], shadow=a[1], line=0)
        p.stroke([(-62, 0), (-57, 70), (-46, 140), (-48, 236)], 8, M.gold[2], taper=(1, 1)); p.stroke([(62, 0), (55, 70), (46, 140), (50, 236)], 7, M.gold[1], taper=(1, 1))
    else:
        p.part([(-66, -2, 1), (-30, -20), (30, -20), (66, -2, 1), (62, 90), (50, 150), (56, 240, 1), (-56, 240, 1), (-50, 150), (-62, 90)], c[2], shadow=c[1], line=3, lit=c[3],
               shade=[[(24, -30), (80, -20), (80, 250), (30, 250), (30, 150), (40, 80)], [(-60, 190), (0, 206), (60, 186), (60, 220), (-60, 220)], [(-10, 60), (0, 40), (6, 170), (-4, 180)]], light=[[(-52, 14), (-30, 10), (-36, 60), (-50, 74)]])
        p.stroke([(-61, 0), (-57, 90), (-46, 150), (-52, 236)], 8, M.gold[2], taper=(1, 1)); p.stroke([(61, 0), (57, 90), (46, 150), (52, 236)], 7, M.gold[1], taper=(1, 1))
    p.pop()
    if b:
        flap(p, s, -44 * k, 44 * k, 208, 31)
    else:
        flap(p, s, -30 * k, 50 * k, 214, 33)
    belt(p, *T(0, 214), s.lean, 72 * k, back=b)
    # mantle of the coif
    pt = lambda x, y, c=0: (*T(x * k, y), c)
    if b:
        col = [pt(-50, -44), pt(0, -54), pt(50, -44), pt(84, 0), pt(76, 34, 1), pt(44, 32), pt(26, 62, 1), pt(0, 46), pt(-26, 62, 1), pt(-44, 32), pt(-76, 34, 1), pt(-84, 0)]
    else:
        col = [pt(-46, -40), pt(-30, -52, 1), pt(4, -20), pt(44, -50, 1), pt(54, -36), pt(78, -4), pt(68, 26, 1), pt(44, 26), pt(28, 50, 1), pt(4, 38), pt(-22, 54, 1), pt(-42, 28), pt(-74, 32, 1), pt(-84, 0)]
    rings(p, s, curve(col), [[pt(26, -60), pt(100, -40), pt(100, 70), pt(18, 70), pt(34, 10)]], [[pt(-70, 0), pt(-46, -26), pt(-26, -10), pt(-40, 20), pt(-64, 20)]])
    mail_arm(p, s, False); hand(p, s.near_hand, s.wa)
    x, y = s.near_sh; f = bone(s.near_sh, s.near_elbow); q = M.steel       # a small round spaulder closes the shoulder
    shoulder(p, s, False, 'cap', .82)


# ---------------------------------------------------------------- shoulders, forearms, chests: used by plate and by the rank gear

def shoulder(p, s, far, kind, k=1.0):
    sh, el, _ = arm_of(s, far); o = outer(s, far); k *= .9 if far else 1
    a = math.degrees(math.atan2(el[1] - sh[1], el[0] - sh[0])) - 90
    a = (a + 180) % 360 - 180; across = a * o > 0; p.most = 1 if across and abs(a) > 66 else 9
    p.raised = abs(a) > 84 and not across            # an arm held high turns the plates up and drops the neck guard behind them
    q = 84 if p.raised else 52
    a = max(-q, min(q, a * (.8 if p.raised else .62)))
    if across:
        a = max(-20, min(20, a * .5))                                                # an arm across the body slides under the plates; they stay on the shoulder
    behind_arm(p, s, far)
    if kind != 'cap':
        seat(p, s, far, 'lea' if kind == 'leather' else 'steel', 2)
    p.push(sh[0] - o * 14, sh[1] - 18, a, k * .84)
    X = lambda pts: [(x * -o, *r) for x, *r in pts]
    dark = [(12, -140), (140, -120), (140, 160), (30, 160), (22, 30), (30, -10)]
    under = lambda y: [(-150, y + 14), (0, y), (150, y + 14), (150, y + 60), (-150, y + 60)]
    SH = {'cap': _cap, 'leather': _leather, 'steel': _steel, 'light': _light, 'knight': _knight, 'lord': _lord, 'king': _king}
    SH[kind](p, X, far, dark, under)
    p.pop(); p.c.restore()


def _lames(p, X, far, dark, n, y0, w, step=24, trim=False, ramp='steel', spike=0):
    for i in range(min(n, p.most) - 1, -1, -1):
        y = y0 + i * step; q = w - i * 6
        metal(p, X([(-q, y - 26, 1), (-q - 4 - spike, y + 14 + spike * .3, 1), (-q * .4, y + 27), (q * .30, y + 22), (q * .62, y + 8, 1), (q * .6, y - 26, 1)]), far, ramp=ramp, shade=[dark, [(-120, y - 12), (0, y + 6), (120, y - 12), (120, y - 40), (-120, y - 40)]],
              light=[[(-q * .72, y - 4), (-q * .2, y + 6), (-q * .2, y + 16), (-q * .7, y + 8)]] if o_left(X) else [], trim=[X([(-q - 4, y + 13), (-q * .4, y + 26), (q * .30, y + 21), (q * .62, y + 8)])] if trim else None, tw=7)


def o_left(X):
    return X([(-1, 0)])[0][0] < 0


def _cap(p, X, far, dark, under):
    metal(p, X([(-52, 22, 1), (-54, -14), (-22, -42), (22, -40), (50, -14), (48, 20, 1), (0, 32)]), far, shade=[dark, under(16)], light=[[(-40, -8), (-18, -32), (6, -34), (-8, -14), (-32, 6)]], glint=[[(-28, -16), (-10, -30), (-8, -20), (-24, -8)]])


def _leather(p, X, far, dark, under):
    """Rank two: a standing flange against the neck, one broad hide plate with a steel rim, and a pointed tab. Nobody at rank one has any of these."""
    r = M.lea; k = 1 if far else 0
    p.part(X([(8, -44, 1), (20, -112, 1), (44, -104), (66, -46), (50, 0, 1)]), r[2 - k], shade=[[X([(40, -130)])[0], X([(100, -130)])[0], X([(100, 20)])[0], X([(36, 20)])[0]]], shadow=r[1 - k], line=3)
    p.part(X([(-64, -4, 1), (-84, 54, 1), (-46, 36, 1), (-24, 70, 1), (6, 24, 1)]), r[1], shade=[dark], shadow=r[0], line=3)
    p.part(X([(-86, 14, 1), (-78, -32), (-36, -60), (24, -58), (58, -28), (56, 6, 1), (6, 22), (-44, 26)]), r[2 - k], shadow=r[1 - k], lit=r[3 - k], line=3.4,
           shade=[dark, under(8)], light=[[(-70, -20), (-40, -48), (-4, -52), (-18, -30), (-56, -2)]])
    p.stroke(X([(-84, 12), (-46, 24), (4, 22), (54, 5)]), 13, M.steel[1 if far else 2], taper=(1, 1))
    p.stroke(X([(20, -110), (44, -102), (64, -48)]), 11, M.steel[1 if far else 2], taper=(1, 1))
    for x, y in ((-50, -6), (-6, -8)):
        g = X([(x, y)])[0]; p.part([(g[0] - 9, g[1] - 9, 1), (g[0] + 9, g[1] - 9, 1), (g[0] + 9, g[1] + 9, 1), (g[0] - 9, g[1] + 9, 1)], M.gold[3 if not far else 1], line=0)


def _steel(p, X, far, dark, under):
    _lames(p, X, far, dark, 3, 36, 60, 27, spike=24)
    if not p.raised:
        metal(p, X([(30, -34, 1), (26, -84, 1), (52, -92), (66, -40), (54, 0, 1)]), far, shade=[[(44, -120), (90, -120), (90, 20), (40, 20)]], dim=0)                  # guards the neck
    metal(p, X([(-58, 28, 1), (-112, -62, 1), (-58, -50), (-10, -62), (32, -50), (54, -16), (50, 22, 1), (0, 34)]), far, shade=[dark, under(16)], light=[[(-92, -46), (-50, -38), (4, -52), (-10, -24), (-50, 6)]], glint=[[(-44, -18), (-16, -40), (-8, -32), (-34, -4)]])


def _light(p, X, far, dark, under):
    _lames(p, X, far, dark, 2, 30, 58)
    metal(p, X([(-62, 24, 1), (-72, -12), (-40, -48), (6, -56), (42, -36), (54, 16, 1), (0, 30)]), far, shade=[dark, under(14)], light=[[(-54, -10), (-26, -40), (4, -44), (-12, -20), (-44, 4)]], glint=[[(-36, -16), (-12, -34), (-8, -24), (-30, -6)]],
          trim=[X([(-62, 21), (0, 27), (54, 13)])])


def _knight(p, X, far, dark, under):
    _lames(p, X, far, dark, 3 if not far else 2, 40, 74, 25)
    if not far and not p.raised:
        metal(p, X([(26, -40, 1), (18, -96, 1), (50, -112), (76, -56), (62, 0, 1)]), far, shade=[[(44, -130), (100, -130), (100, 20), (46, 20)]], trim=[X([(20, -95), (50, -110), (74, -56)])], tw=8)
    metal(p, X([(-78, 32, 1), (-94, -10), (-60, -52), (-6, -68), (38, -52), (56, -12), (52, 24, 1), (0, 38)]), far, shade=[dark, under(18)], light=[[(-72, -10), (-36, -48), (6, -56), (-10, -26), (-56, 10)]], glint=[[(-52, -14), (-20, -42), (-8, -36), (-36, -4)]],
          trim=[X([(-78, 29), (0, 35), (52, 21)])])


def _lord(p, X, far, dark, under):
    _lames(p, X, far, dark, 3 if not far else 2, 46, 80, 26, trim=True)
    if not p.raised:
        metal(p, X([(20, -44, 1), (14, -104, 1), (54, -118), (78, -56), (62, 0, 1)]), far, shade=[[(44, -140), (100, -130), (100, 20), (46, 20)]], trim=[X([(16, -102), (52, -116), (76, -56)])], tw=9)
    metal(p, X([(-80, 40, 1), (-134, -34, 1), (-74, -48), (-8, -76), (38, -58), (56, -14), (50, 28, 1), (0, 42)]), far, shade=[dark, under(20)], light=[[(-104, -24), (-60, -40), (2, -64), (-14, -30), (-66, 10)]], glint=[[(-58, -14), (-22, -46), (-8, -40), (-40, 0)]],
          trim=[X([(-132, -33), (-80, 38), (0, 40), (50, 25)]), ], tw=11)


def _king(p, X, far, dark, under):
    g = M.glow
    if not p.raised:
        metal(p, X([(18, -44, 1), (6, -128, 1), (50, -108), (84, -56), (66, 0, 1)]), far, shade=[[(40, -140), (110, -130), (110, 20), (46, 20)]], trim=[X([(8, -124), (50, -108), (82, -56)])], tw=9)
    _lames(p, X, far, dark, 3 if not far else 2, 50, 84, 27, trim=True)
    metal(p, X([(-74, 36, 1), (-168, -84, 1), (-84, -62), (-10, -84), (40, -64), (58, -14), (52, 30, 1), (0, 44)]), far, shade=[dark, under(22)], light=[[(-140, -68), (-70, -50), (2, -72), (-14, -34), (-76, 4)]], glint=[[(-58, -18), (-22, -52), (-8, -46), (-40, -4)]],
          trim=[X([(-166, -83), (-76, 34), (0, 42), (52, 27)])], tw=11)
    q = X([(-120, -56), (-66, -14), (-6, 2), (36, -8)])
    p.stroke(q, 17, g[0], taper=(.2, .3), peak=.6); p.stroke(q, 11, g[2 if far else 3], taper=(.2, .3), peak=.6)


def forearm(p, s, far, ramp='steel', flare=1.0, trim=False, fin=0, glow=False):
    """A guard from below the elbow to the wrist, widest at the elbow."""
    _, el, ha = arm_of(s, far); f = bone(el, wrist(el, ha)); w = 30 * flare
    if fin:
        g = bone(el, wrist(el, ha)); d = 1 if g(0, 1)[0] < g(0, 0)[0] or not far else 1
        metal(p, [(*f(.55, 20), 1), (*f(-.20, 26 + fin), 1), (*f(.05, 20), 1)], far, ramp=ramp)
    metal(p, [(*f(.04, w), 1), f(.0, 0), (*f(.10, -w), 1), f(.55, -w * .80), (*f(1.0, -21), 1), f(1.03, 0), (*f(1.0, 21), 1), f(.5, w * .82)], far, ramp=ramp,
          shade=[[f(-.2, -3), f(.5, -7), f(1.2, -2), f(1.2, -70), f(-.2, -70)]], light=[[f(.2, 8), f(.7, 6), f(.75, 15), f(.2, 21)]], glint=[[f(.3, 11), f(.55, 9), f(.55, 16), f(.3, 18)]] if ramp == 'steel' else (),
          trim=[[f(.04, w), f(.0, 0), f(.10, -w)], [f(.95, 22), f(.98, 0), f(.95, -22)]] if trim else None, tw=8)
    if not trim:
        for t in (.28, .82):
            p.stroke([f(t, 28), f(t + .03, 0), f(t, -28)], 6, M.__getattr__(ramp)[0 if far else 1], taper=(1, 1))
    if glow:
        p.stroke([f(.22, 2), f(.84, 2)], 15, M.glow[0], taper=(.5, .5)); p.stroke([f(.22, 2), f(.84, 2)], 9, M.glow[2 if far else 3], taper=(.5, .5))


def elbow_spike(p, s, far, size=62):
    """A cop over the elbow that ends in a point away from the bend."""
    sh, el, ha = (A(v) for v in arm_of(s, far)); d = el - (sh + ha) / 2; L = np.hypot(*d)
    d = d / L if L > 12 else np.array([float(outer(s, far)), .2]); n = np.array([-d[1], d[0]]); q = lambda a, b: tuple(el + d * a + n * b)
    metal(p, [(*q(-6, 33), 1), (*q(size, -4), 1), (*q(-6, -33), 1), q(-24, 0)], far, shade=[[(el[0] + 6, el[1] - 90), (el[0] + 120, el[1] - 90), (el[0] + 120, el[1] + 120), (el[0] - 20, el[1] + 120)]], light=[[(el[0] - 18, el[1] - 14), (el[0], el[1] - 24), (el[0] + 2, el[1] - 8), (el[0] - 14, el[1] + 4)]])


def breast(p, back=False, full=True, trim=True, glow=False):
    """In torso space. A chest plate with a ridge, a second plate over the stomach, and lames down to a narrow waist."""
    r = M.steel
    if back:
        if full:
            for y, w in ((206, 62), (178, 60), (150, 64)):
                metal(p, [(-w, y - 16, 1), (0, y - 4), (w, y - 16, 1), (w + 2, y + 22, 1), (0, y + 36), (-w - 2, y + 22, 1)], shade=[[(18, y - 40), (90, y - 40), (90, y + 60), (24, y + 60)], [(-90, y - 20), (0, y + 4), (90, y - 20), (90, y - 40), (-90, y - 40)]], light=[[(-w + 8, y + 2), (-26, y + 10), (-26, y + 18), (-w + 8, y + 12)]])
        for sgn in (1, -1):
            metal(p, [(sgn * x, y, *c) for x, y, *c in ((4, 0, 1), (40, -20), (78, 0), (90, 60), (72, 130), (40, 164, 1), (4, 140, 1))], shade=[[(40, -40), (110, -40), (110, 190), (30, 190), (46, 90)] if sgn > 0 else [(-30, -40), (0, -40), (0, 200), (-22, 200), (-14, 90)]],
                  light=[[(-70, 14), (-34, 0), (-30, 50), (-60, 84)]] if sgn < 0 else [], glint=[[(-58, 20), (-42, 14), (-42, 44), (-56, 56)]] if sgn < 0 else [], trim=[[(sgn * 4, 140), (sgn * 40, 164), (sgn * 72, 130), (sgn * 90, 60)]] if trim else None, tw=8)
        return
    if full:
        for y, w in ((214, 64), (188, 60), (162, 62)):
            metal(p, [(-w, y - 20, 1), (14, y - 4), (w, y - 20, 1), (w + 3, y + 14, 1), (16, y + 32, 1), (-w - 3, y + 14, 1)], shade=[[(4, y - 40), (90, y - 40), (90, y + 60), (8, y + 60)], [(-90, y - 16), (14, y + 6), (90, y - 16), (90, y - 40), (-90, y - 40)]],
                  light=[[(-w + 8, y + 1), (-26, y + 9), (-26, y + 18), (-w + 8, y + 10)]])
    metal(p, [(-86, 20), (-64, -8), (-34, -20, 1), (-22, 8), (8, 22), (38, 8), (46, -20, 1), (66, -8), (84, 18), (88, 76), (74, 130), (50, 160, 1), (18, 176, 1), (-32, 162, 1), (-70, 134), (-90, 78)],
          shade=[[(12, 0), (22, 70), (10, 190), (110, 190), (110, -40), (40, -40)], [(-100, 100), (-64, 128), (-20, 112), (18, 130), (18, 200), (-100, 200)]], light=[[(-72, 26), (-46, 6), (-22, 30), (-18, 62), (-40, 92), (-68, 76)]], glint=[[(-60, 32), (-44, 20), (-34, 38), (-42, 58), (-58, 56)]],
          trim=[[(-34, -18), (-22, 9), (8, 23), (38, 9), (46, -18)]] if trim else None)
    if full:
        metal(p, [(-68, 134, 1), (-44, 112), (-10, 104), (18, 72, 1), (38, 106), (64, 112), (76, 128, 1), (52, 162, 1), (18, 180, 1), (-34, 164, 1)], shade=[[(16, 60), (20, 120), (10, 190), (110, 190), (110, 60)]], light=[[(-54, 132), (-30, 118), (-4, 112), (-10, 128), (-36, 146)]],
              trim=[[(-68, 134), (-44, 112), (-10, 104), (18, 72), (38, 106), (64, 112), (76, 128)]] if trim else None, tw=8)
    if glow:
        g = M.glow
        p.part([(16, 20, 1), (36, 42, 1), (16, 68, 1), (-4, 42, 1)], g[2], shade=[[(18, 10), (50, 42), (18, 80)]], shadow=g[1], light=[[(3, 42), (15, 27), (15, 47)]], lit=g[4], line=2.6, line_col=M.gold[0])


def gorget(p, back=False):
    if back:
        metal(p, [(-46, -44, 1), (0, -36), (46, -44, 1), (62, -2), (0, 16), (-62, -2)], shade=[[(16, -60), (80, -60), (80, 30), (20, 30)]], light=[[(-44, -26), (-20, -22), (-24, -2), (-48, -8)]], trim=[[(-46, -42), (0, -34), (46, -42)]], tw=8)
    else:
        metal(p, [(-42, -46, 1), (-24, -26), (10, -14), (40, -28), (52, -48, 1), (62, -4), (12, 24, 1), (-60, 0)], shade=[[(14, -60), (90, -60), (90, 40), (12, 40)]], light=[[(-46, -24), (-32, -18), (-10, -4), (-14, 6), (-46, -6)]], trim=[[(-42, -44), (-24, -24), (10, -12), (40, -26), (52, -46)]], tw=8)


def thigh_plate(p, s, far, n=3, w=46, trim=True, glow=False, reach=.60):
    """Overlapping plates hung from the belt over the outside of the thigh; they swing with the leg."""
    hip, kn, _ = leg_of(s, far); o = outer(s, far); hx = hip[0] + o * 10
    top = np.array([hx, hip[1] - 44.0]); f0 = A(kn) - A(hip); f0 = f0 / max(np.hypot(*f0), 1)
    v = np.array([f0[0] * .8 + o * .10, max(f0[1], .35)]); v = v / np.hypot(*v); n_ = np.array([v[1], -v[0]]); n_ = n_ if n_[0] < 0 else -n_
    q = lambda t, a: tuple(top + v * t + n_ * a)                                    # a: plus is left, toward the light
    H = 244 * reach / n + 8
    for i in range(n - 1, -1, -1):
        t = i * H; k = w * (1 - .03 * i); wl, wr_ = (k, k * .84) if o < 0 else (k * .84, k)
        last = i == n - 1; tip = 30 if last else 13
        metal(p, [(*q(t, wl * .92), 1), (*q(t, -wr_ * .92), 1), (*q(t + H + 4, -wr_), 1), (*q(t + H + 4 + tip, o * -6), 1), (*q(t + H + 4, wl), 1)], far, shade=[[q(t - 20, -6), q(t + H, -10), q(t + H + 60, -4), q(t + H + 60, -90), q(t - 20, -90)], [q(t - 10, 90), q(t + 12, 0), q(t - 10, -90), q(t - 30, 0)]],
              light=[[q(t + 14, wl * .74), q(t + 18, 10), q(t + H - 2, 12), q(t + H - 6, wl * .76)]], glint=[[q(t + 18, wl * .6), q(t + 20, 20), q(t + 30, 22), q(t + 28, wl * .6)]] if i == 0 else (),
              trim=[[q(t + H + 2, wl), q(t + H + 1 + tip, o * -6), q(t + H + 2, -wr_)]] if trim else None, tw=8)
    if glow:
        a, b = q(H * .5, 0), q(H * n - 4, 0); p.stroke([a, b], 15, M.glow[0], taper=(.3, .3)); p.stroke([a, b], 9, M.glow[2 if far else 3], taper=(.3, .3))


# ---------------------------------------------------------------- body_plate

def plate_leg(p, s, far):
    hip, k, a = leg_of(s, far); rot = s.far_foot_rot if far else s.near_foot_rot; f, g = bone(hip, k), bone(k, a)
    right = 1 if g(.5, 10)[0] < g(.5, 0)[0] else -1                             # so that x to the right is always known
    limb(p, hip, k, 44, 32, 'under', far, lit=False)
    metal(p, [(*f(.16, 44), 1), f(.5, 43), (*f(.90, 34), 1), f(.98, 0), (*f(.90, -34), 1), f(.5, -40), (*f(.16, -42), 1), f(.24, 0)], far, shade=[[f(.1, -4), f(.5, -10), f(1.1, -2), f(1.1, -70), f(.1, -70)]], light=[[f(.3, 14), f(.74, 10), f(.74, 26), f(.3, 34)]], glint=[[f(.36, 20), f(.56, 18), f(.56, 27), f(.36, 31)]])
    limb(p, k, a, 33, 21, 'under', far, lit=False)
    foot(p, a, rot, 'steel', far)
    metal(p, [(*g(.08, 34), 1), g(.3, 37), g(.6, 31), (*g(.93, 25), 1), (*g(.96, -25), 1), g(.6, -29), g(.3, -34), (*g(.08, -33), 1)], far, shade=[[g(-.1, 0), g(.4, -8), g(1.1, 0), g(1.1, -70), g(-.1, -70)]], light=[[g(.2, 10), g(.72, 8), g(.72, 20), g(.2, 26)]], glint=[[g(.26, 14), g(.48, 13), g(.48, 21), g(.26, 23)]])
    d = 1 if not s.back else -1
    if d > 0:
        p.stroke([g(.12, -10), g(.9, -4)], 6, M.steel[1 if far else 3], taper=(.6, .3))
    x, y = k
    metal(p, [(x - 34, y - 6), (x - 12, y - 32), (x + 16, y - 34), (x + 38, y - 14, 1), (x + 34, y + 14), (x + 8, y + 40, 1), (x - 26, y + 22)], far, shade=[[(x + 8, y - 50), (x + 60, y - 50), (x + 60, y + 60), (x + 2, y + 60)]], light=[[(x - 24, y - 6), (x - 6, y - 24), (x + 4, y - 24), (x - 8, y + 6)]], glint=[[(x - 16, y - 8), (x - 6, y - 18), (x, y - 16), (x - 8, y - 2)]],
          trim=[[(x - 26, y + 20), (x + 8, y + 37), (x + 34, y + 13)]], tw=7)


def plate_arm(p, s, far):
    sh, el, ha = arm_of(s, far); f = bone(sh, el)
    limb(p, sh, el, 34, 26, 'under', far, lit=False); limb(p, el, wrist(el, ha), 24, 18, 'under', far, lit=False)
    metal(p, [(*f(.2, 36), 1), f(.55, 35), (*f(.84, 29), 1), (*f(.84, -29), 1), f(.55, -34), (*f(.2, -36), 1)], far, shade=[[f(0, -2), f(.6, -8), f(1.1, 0), f(1.1, -70), f(0, -70)]], light=[[f(.4, 10), f(.76, 8), f(.76, 22), f(.4, 26)]])
    forearm(p, s, far, flare=1.14, trim=True)
    x, y = el; g = bone(sh, ha); o = 1 if g(.5, 5)[0] < g(.5)[0] else -1
    metal(p, [(x - 28, y - 8), (x - 6, y - 30), (x + 22, y - 22), (x + 31, y + 4), (x + 12, y + 28), (x - 18, y + 24)], far, shade=[[(x + 4, y - 40), (x + 50, y - 40), (x + 50, y + 50), (x - 6, y + 50)]], light=[[(x - 20, y - 6), (x - 4, y - 22), (x + 2, y - 18), (x - 10, y + 6)]], glint=[[(x - 14, y - 6), (x - 4, y - 15), (x - 2, y - 8), (x - 10, y + 1)]])


def body_plate(p, s):
    b = s.back; k = s.build['wide']; T = s.on_torso
    if not b:
        skirt(p, s, 0, (-60 * k, 60 * k), 300, 150, 'accent', seed=45, tails=4, far=True)
    plate_leg(p, s, True); plate_arm(p, s, True)
    hand(p, s.far_hand, hand_rot(s, True), 'steel', far=True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'))
    if not b:
        shoulder(p, s, True, 'light', 1.0)
    plate_leg(p, s, False)
    if b:
        skirt(p, s, 0, (-56 * k, 56 * k), 300, 130, 'cloth', seed=46, tails=4)
        shoulder(p, s, True, 'light', 1.0)
    else:
        skirt(p, s, 0, (-34 * k, 46 * k), 268, 46, 'cloth', seed=47, tails=2)
    in_torso(p, s); breast(p, b); gorget(p, b); p.pop()
    thigh_plate(p, s, True, 2, 42 * k, reach=.42); thigh_plate(p, s, False, 3, 46 * k, reach=.52)
    belt(p, *T(0, 216), s.lean, 70 * k, 'lea', 'gold', b)
    plate_arm(p, s, False); hand(p, s.near_hand, s.wa, 'steel')
    shoulder(p, s, False, 'knight', 1.0 if k == 1 else .9)


# ---------------------------------------------------------------- rank gear

def wipe_torso(p, s):
    in_torso(p, s); wipe(p, [(-90, 20), (-40, -20), (40, -20), (90, 20), (84, 120), (66, 215), (74, 300, 1), (-74, 300, 1), (-66, 215), (-84, 120)]); p.pop()


def gear_2(p, s):
    b = s.back; m = 1 if not b else -1
    in_torso(p, s)
    panel(p, [(m * -80, 16, 1), (m * -70, 0, 1), (m * 78, 112, 1), (m * 82, 138, 1)], 'lea', shade=[[(m * -84, 22), (m * 84, 146), (m * 80, 130)]])
    if not b:
        panel(p, [(2, 54, 1), (24, 70, 1), (14, 92, 1), (-10, 74, 1)], 'gold', shade=[[(14, 50), (30, 70), (10, 100)]], line=2.2)
    p.pop()
    wipe_arm(p, s); shoulder(p, s, False, 'leather', 1.08)
    forearm(p, s, False, 'lea', 1.0)
    f = bone(s.near_elbow, wrist(s.near_elbow, s.near_hand))
    for t_ in (.28, .82):
        x, y = f(t_, 4); p.part([(x - 8, y - 8, 1), (x + 8, y - 8, 1), (x + 8, y + 8, 1), (x - 8, y + 8, 1)], M.gold[3], line=0)


def gear_3(p, s):
    b = s.back; m = 1 if not b else -1
    in_torso(p, s); panel(p, [(m * -80, 16, 1), (m * -70, 0, 1), (m * 78, 112, 1), (m * 82, 138, 1)], 'lea', shade=[[(m * -84, 22), (m * 84, 146), (m * 80, 130)]]); p.pop()
    wipe_arm(p, s); shoulder(p, s, False, 'steel', 1.16); elbow_spike(p, s, False); forearm(p, s, False, flare=1.12)


def gear_4(p, s):
    b = s.back
    if b:
        shoulder(p, s, True, 'light', 1.08); wipe_torso(p, s)
        shoulder(p, s, False, 'light', 1.14); forearm(p, s, False, flare=1.05); return
    shoulder(p, s, True, 'light', 1.1)
    in_torso(p, s); breast(p, full=False)
    for x0, x1 in ((-62, -44), (52, 68)):
        panel(p, [(x0, -14, 1), (x1, -20, 1), (x1 + 2, 34, 1), (x0 + 2, 40, 1)], 'lea', shade=[[(x1 - 6, -30), (x1 + 20, -30), (x1 + 20, 50), (x1 - 6, 50)]])
    for y in (178,):
        panel(p, [(-64, y - 22, 1), (62, y - 22, 1), (60, y, 1), (-62, y, 1)], 'lea', shade=[[(10, y - 40), (80, y - 40), (80, y + 10), (10, y + 10)]]); panel(p, [(6, y - 27, 1), (34, y - 27, 1), (34, y + 5, 1), (6, y + 5, 1)], 'gold', line=2.2)
    p.pop()
    wipe_arm(p, s); shoulder(p, s, False, 'light', 1.14); forearm(p, s, False, flare=1.05)


def grand(p, s, kind, k, glow):
    b = s.back; w = s.build['wide']; far_k, near_k = k * .92, k
    if b:
        forearm(p, s, True, flare=1.14, trim=True); shoulder(p, s, True, kind, far_k); wipe_torso(p, s)
        thigh_plate(p, s, False, 3, 46 * w, glow=glow); wipe_cape(p, s, 6 if glow else 5)
        wipe_arm(p, s, upper=False)
    else:
        forearm(p, s, True, flare=1.14, trim=True); wipe_torso(p, s); shoulder(p, s, True, kind, far_k)
        thigh_plate(p, s, True, 3, 42 * w, glow=False); thigh_plate(p, s, False, 3, 50 * w, glow=glow)
        in_torso(p, s); breast(p, glow=glow); gorget(p); p.pop()
        belt(p, *s.on_torso(0, 222), s.lean, 72 * w, 'lea', 'gold')
        wipe_arm(p, s)
    forearm(p, s, False, flare=1.2, trim=True, fin=30 if glow else 12, glow=glow); shoulder(p, s, False, kind, near_k)


def gear_5(p, s):
    grand(p, s, 'lord', 1.02, False)


def gear_6(p, s):
    grand(p, s, 'king', 1.08, True)


# ---------------------------------------------------------------- capes

TORN = (0, -96, -14, -46, -4, -150, -22, -64, 8, -110, -30)              # the hem of the oldest cape, right to left: long tatters, short bites


def cape_shape(s, tier):
    """Points of the cloth, its folds and its hem. It hangs from the shoulders, falls straight however far the body leans, and trails."""
    b = s.back; T = s.on_torso; w = s.build['wide']; m = 1 if b else -1                        # m: the side of the weapon arm
    if tier == 4:
        a0, a1 = T(m * 96 * w, 26), T(m * -6 * w, 6)
    else:
        a0, a1 = T(m * 94 * w, 22), T(-m * 90 * w, 22)
    l, r = (a0, a1) if a0[0] < a1[0] else (a1, a0)
    drop = {4: 420, 5: 590, 6: 670}[tier]; spread = {4: (84, 60), 5: (92, 58), 6: (140, 92)}[tier]
    if not b:
        spread = (spread[0] + (40 if tier > 4 else 10), spread[1] + (48 if tier > 4 else -26))
    speed = s.wind * 2.0 + max(s.lean, 0) * 5.2; lift = speed * .55
    bot = min(min(l[1], r[1]) + drop - lift, -26.0)
    x0, x1 = l[0] - spread[0] - speed * 1.15, r[0] + spread[1] - speed * .62
    n = {4: 4, 5: 6, 6: len(TORN) - 1}[tier]; R = np.random.default_rng(60 + tier); low = []
    for i in range(n + 1):
        t = 1 - i / n; x = x0 + (x1 - x0) * t
        up = -lift * (1 - t) * .55
        notch = TORN[i] if tier == 6 else (0 if i % 2 == 0 else -1) * ({4: 34, 5: 26}[tier] + R.uniform(-6, 18)) + R.uniform(-12, 12)
        low.append((x + (R.uniform(-9, 9) if tier < 6 else (0, 22, -14, 6, -8, 20, -4, 12, -16, 8, 0)[i]), min(bot + notch + up, -14), 1))
    mid = lambda a, c, t, o: (a[0] + (c[0] - a[0]) * t + o, a[1] + (c[1] - a[1]) * t)
    right = [mid(r, low[0], .22, 12), mid(r, low[0], .6, 8)]; left = [mid(low[-1], l, .4, 6), mid(low[-1], l, .78, -14)]
    pts = [(*l, 1), (*r, 1)] + right + low + left
    folds = []; k = {4: 2, 5: 4, 6: 4}[tier]
    for i in range(k):
        t = (i + .5) / k
        folds.append(((l[0] + (r[0] - l[0]) * (.12 + .76 * t), l[1] + 26), (x0 + (x1 - x0) * (t + .05), bot - 6 - lift * (1 - t) * .5), abs(x1 - x0) / k * .5))
    return pts, folds, right, low, left


def wipe_cape(p, s, tier):
    wipe(p, cape_shape(s, tier)[0])


def cape(tier):
    def fn(p, s):
        b = s.back; pts, folds, right, low, left = cape_shape(s, tier); T = s.on_torso; w = s.build['wide']
        cloth(p, pts, 'accent', folds, seed=70 + tier, far=not b, hem=None, line=3)
        path = curve(pts); p.c.save(); p.c.clipPath(path, doAntiAlias=False)
        edge_ = [q[:2] for q in low]
        for (x0, y0), (x1, y1) in zip(edge_, edge_[1:]):
            if tier == 6:
                p.stroke([(x0, y0), (x1, y1)], 22, M.glow[0], taper=(1, .6))
            elif tier == 5:
                p.stroke([(x0, y0 - 26), (x1, y1 - 26)], 11, M.gold[2 if b else 1], taper=(1, 1))
        if tier == 6:
            for i, (x, y) in enumerate(edge_):                               # the tatters burn from the tips
                if i % 2 == 0:
                    p.part([(x - 44, y + 20), (x - 12, y - 30), (x + 2, y - 74 - 9 * (i % 3), 1), (x + 14, y - 26), (x + 44, y + 20)], M.glow[1], line=0)
                    p.part([(x - 28, y + 16), (x - 7, y - 24), (x + 2, y - 52, 1), (x + 9, y - 20), (x + 28, y + 16)], M.glow[3 if b else 2], line=0)
        p.c.restore()
        in_torso(p, s)
        if tier == 6:                                                    # a high collar that frames the head
            if b:
                p.part([(-84, 26, 1), (-78, -40), (-88, -104, 1), (-34, -66), (0, -60), (34, -66), (88, -104, 1), (78, -40), (84, 26, 1), (0, 44)], M.accent[2], shadow=M.accent[1], lit=M.accent[3], line=3,
                       shade=[[(20, -120), (100, -120), (100, 60), (30, 60), (34, -20)], [(-90, 20), (0, 30), (90, 14), (90, 60), (-90, 60)]], light=[[(-72, -76), (-46, -58), (-50, 0), (-68, 4)]])
                p.stroke([(-86, -102), (-34, -64), (0, -58), (34, -64), (86, -102)], 10, M.gold[2], taper=(1, 1))
            else:
                p.part([(-84, 26, 1), (-86, -40), (-104, -108, 1), (-40, -76), (0, -64), (44, -76), (98, -112, 1), (84, -40), (84, 26, 1)], M.accent[1], shade=[[(-30, -90), (120, -120), (120, 40), (-20, 40)]], shadow=M.accent[0], line=3)
                p.stroke([(-102, -106), (-40, -74), (0, -62), (44, -74), (96, -110)], 10, M.gold[2], taper=(1, 1))
        elif b:
            y = 14; xs = (-84, 84) if tier == 5 else (-14, 88)
            p.part([(xs[0], y - 4, 1), ((xs[0] + xs[1]) / 2, y - 26), (xs[1], y - 4, 1), (xs[1], y + 24, 1), ((xs[0] + xs[1]) / 2, y + 12), (xs[0], y + 26, 1)], M.accent[3], shade=[[(xs[0] - 4, y + 8), ((xs[0] + xs[1]) / 2, y - 4), (xs[1] + 4, y + 8), (xs[1] + 4, y + 40), (xs[0] - 4, y + 40)]], shadow=M.accent[1], line=2.8)
            if tier == 5:
                p.stroke([(xs[0], y - 2), (0, y - 24), (xs[1], y - 2)], 8, M.gold[2], taper=(1, 1))
        p.pop()
        if b:
            wipe_arm(p, s, r=(30, 28, 25), upper=False)
    return fn


# ---------------------------------------------------------------- runes, wear, blood

def lines(p, paths, w=11, far=False):
    """Bold strokes of light: a thin dark bed first, then the bright core. Strokes need three clear pixels between them or they melt together."""
    g = M.glow
    for q in paths:
        p.stroke(q, w * 2.0, g[0], taper=(.8, .8))
    for q in paths:
        p.stroke(q, w, g[2 if far else 3], taper=(1, 1))


def arm_runes(p, s, far, high):
    """Three slanted bars across the forearm, and a hooked one above the elbow for the highest ranks."""
    sh, el, ha = arm_of(s, far); f, g = bone(el, wrist(el, ha)), bone(sh, el)
    q = [[(*f(t - .07, 19), 1), (*f(t + .10, -17), 1)] for t in (.16, .50, .84)]
    if high:
        q += [[(*g(.60, 26), 1), (*g(.82, 2), 1), (*g(.60, -22), 1)]]
    lines(p, q, far=far)


def aura(high):
    def fn(p, s):
        b = s.back; x = 0 if b else 12
        if high:
            arm_runes(p, s, True, False); wipe_torso(p, s)
        in_torso(p, s)                                                   # a spear pointing down, held between open wings
        q = [[(x, 84, 1), (x, 184, 1)], [(x - 38, 50, 1), (x, 92, 1), (x + 38, 50, 1)]]
        if high:
            q += [[(x - 46, 104, 1), (x - 24, 130, 1)], [(x + 46, 104, 1), (x + 24, 130, 1)]]
        lines(p, q)
        p.part([(x, 14, 1), (x + 15, 34, 1), (x, 56, 1), (x - 15, 34, 1)], M.glow[4], shade=[[(x + 2, 0), (x + 30, 34), (x + 2, 70)]], shadow=M.glow[2], line=2.4, line_col=M.glow[0]); p.pop()
        wipe_arm(p, s); arm_runes(p, s, False, high)
    return fn


def slit(p, f, t, o, w, lean=.10):
    """A tear: an open eye of dark with one lifted lip."""
    p.part([(*f(t - lean, o - w), 1), f(t - .03, o - w * .1), (*f(t + lean, o + w), 1), f(t + .045, o + w * .1)], M.under[0], line=0)
    p.stroke([f(t + lean * .4 + .02, o - w * .3), f(t + lean + .02, o + w)], 7, M.lea[3], taper=(.2, .6))


def smear(p, f, t, o, w, h, col, seed):
    """An uneven flat patch with a bite taken out of it."""
    R = np.random.default_rng(seed); q = []
    for i in range(9):
        a = i / 9 * math.tau; r = R.uniform(.55, 1.1); q.append(f(t + math.cos(a) * r * h, o + math.sin(a) * r * w))
    p.fill(q, col)


def wrap(p, f, t0, t1, w):
    """Three turns of bandage with a loose end."""
    c = M.steel; k = (t1 - t0) * .16
    p.part([(*f(t0 + k, w), 1), (*f(t0 - k, -w), 1), (*f(t1 - k, -w), 1), (*f(t1 + k, w), 1)], M.gold[4], shade=[[f(t0 - .3, w * .1), f(t1 + .3, -w * .15), f(t1 + .3, -w * 3), f(t0 - .3, -w * 3)]], shadow=c[3], line=2.6, line_col=c[1])
    for i in (1, 2):
        t = t0 + (t1 - t0) * i / 3; p.stroke([f(t + k, w), f(t - k, -w)], 9, c[2], taper=(1, 1))
    p.part([(*f(t1 - .02, -w * .2), 1), (*f(t1 + .02, -w), 1), (*f(t1 + .22, -w * 1.5), 1), (*f(t1 + .17, -w * .8), 1)], M.gold[4], shade=[[f(t1, -w * .7), f(t1 + .3, -w * 1.1), f(t1 + .3, -w * 3), f(t1, -w * 3)]], shadow=M.steel[3], line=2.4, line_col=M.steel[1])


def torso_bone(s):
    k = s.build['wide']; a, b = s.on_torso(0, 0), s.on_torso(0, 279 * s.build['spine']); f = bone(a, b); g = f(0, 1)[0] < f(0, 0)[0]
    return lambda t, x: f(t, (-x if g else x) * k)                       # x to the right, t down the chest


def grime_worn(p, s):
    b = s.back; m = -1 if b else 1; c = torso_bone(s); far = bone(s.far_hip, s.far_knee); near = bone(s.near_hip, s.near_knee)
    smear(p, bone(s.near_knee, s.near_foot), .34, 2, 19, .16, M.lea[1], 5); smear(p, bone(s.far_knee, s.far_foot), .70, 0, 15, .15, M.lea[0], 8)
    slit(p, near, .60, 4, 30, .13); smear(p, far, .72, 2, 20, .12, M.lea[1], 3)
    slit(p, c, .56, m * 30, 34, .08); smear(p, c, .30, m * -36, 22, .10, M.lea[1], 11); smear(p, c, .74, m * -20, 26, .06, M.lea[1], 14)
    wipe_arm(p, s); f = bone(s.near_sh, s.near_elbow); wrap(p, f, .52, .92, 33)
    g = bone(s.near_elbow, wrist(s.near_elbow, s.near_hand)); smear(p, g, .55, 3, 13, .16, M.lea[1], 9)


def splash(p, f, t, o, r, seed, drip=0.0):
    """A blow's worth of blood: one torn blob, a darker heart, a few drops thrown the same way."""
    R = np.random.default_rng(seed); q = []
    n = 11
    for i in range(n):
        a = i / n * math.tau; k = r * (1.2 if i % 2 else .86) * R.uniform(.85, 1.2); x, y = f(t, o); q.append((x + math.cos(a) * k * 1.15, y + math.sin(a) * k * .85))
    x, y = f(t, o); p.part(q, BLOOD, shade=[[(x + dx * r, y + dy * r) for dx, dy in ((-.1, -.1), (.5, -.3), (.9, .4), (.2, .9), (-.4, .5))]], shadow=GORE, line=0)
    for i in range(3):
        d = r * (1.5 + .5 * i); a = -.7 + R.uniform(-.5, .5); u, v = x + math.cos(a) * d, y + math.sin(a) * d; k = 8 - i
        p.fill([(u - k, v - k, 1), (u + k, v - k, 1), (u + k, v + k, 1), (u - k, v + k, 1)], BLOOD)
    if drip:
        p.stroke([(x - r * .2, y), (x - r * .25, y + drip * .5), (x - r * .1, y + drip)], 11, BLOOD, taper=(1, .7)); p.stroke([(x + r * .4, y), (x + r * .42, y + drip * .6)], 10, GORE, taper=(1, .8))


def grime_blood(p, s):
    b = s.back; m = -1 if b else 1; c = torso_bone(s); near, far = bone(s.near_hip, s.near_knee), bone(s.far_hip, s.far_knee)
    splash(p, far, .62, 0, 20, 5); splash(p, near, .52, 2, 26, 21, 58)
    splash(p, c, .34, m * 24, 30, 7, 74); splash(p, c, .70, m * -28, 19, 12)
    wipe_arm(p, s); f = bone(s.near_elbow, wrist(s.near_elbow, s.near_hand)); g = bone(s.near_sh, s.near_elbow)
    splash(p, g, .74, 2, 22, 33); q = [f(.1, -4), f(.5, 4), f(.95, 0)]; p.stroke(q, 13, BLOOD, taper=(.7, .7)); p.stroke([f(.3, -10), f(.8, -8)], 9, GORE, taper=(.6, .6))


def register(cast):
    cast.body('mail', body_mail); cast.body('plate', body_plate)
    for name, fn in dict(gear_2=gear_2, gear_3=gear_3, gear_4=gear_4, gear_5=gear_5, gear_6=gear_6, cape_4=cape(4), cape_5=cape(5), cape_6=cape(6),
                         aura_rune=aura(False), aura_rune_high=aura(True), grime_worn=grime_worn, grime_blood=grime_blood).items():
        cast.PARTS[name] = (fn, cast.MAN, {}); cast.PARTS[name + '_slim'] = (fn, cast.WOMAN, {})
