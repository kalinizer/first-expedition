"""The head again, built on a construction: skull 400 high, eye line at half, nose base at 0.72, mouth at 0.83, turned 35 degrees.
The middle of the face runs down x = 44, so the far half is the narrow one."""
from pen import *

SKIN = dict(base='ecc6a8', shade='c08a76', deep='8f5650', light='fce6d2', line='55302f')
HAIR = dict(base='262338', dark='14111f', lite='6a6a94', mid='3f3c5c')


def contour():
    return [(-104, 120), (-105, 205), (-99, 262), (-86, 304), (-50, 348), (4, 387), (30, 394), (52, 388), (80, 346), (97, 302), (107, 252), (101, 212), (110, 172), (108, 92), (56, 22), (-26, 12), (-90, 60)]


def neck(p, S=SKIN):
    p.part([(-54, 250, 1), (-50, 372), (-72, 462), (-108, 560, 1), (110, 560, 1), (72, 452), (60, 340, 1)], S['base'], shadow=S['shade'],
           shade=[[(-60, 290), (-20, 380), (30, 412), (66, 372), (84, 330), (70, 452), (30, 486), (-6, 440), (-40, 402)]], line=2.6, line_col=S['line'])
    p.stroke([(-26, 408), (-6, 462), (10, 510)], 2.4, S['line'], .55); p.stroke([(50, 420), (38, 462), (22, 506)], 2, S['line'], .5)


def eye(p, x, y, w, far=False, iris='7f8fa6'):
    s = w / 70.0
    p.push(x, y, 0, s * (.92 if far else 1), s)
    m = -1 if far else 1                                  # outer corner is on the left for the near eye
    P = lambda q: [(a * m, b) for a, b in q]
    top = P([(-36, 1), (-24, -10), (-4, -13), (16, -8), (33, 8)]); bot = P([(33, 8), (18, 13), (-2, 14), (-22, 9), (-36, 1)])
    white = curve([(*top[0], 1)] + top[1:-1] + [(*top[-1], 1)] + bot[1:-1])
    p.fill(white, 'f3ecee'); c = p.c; c.save(); c.clipPath(white, doAntiAlias=not p.flat)
    ix = 3 if not far else 1; iy, r = -1, 13.0
    c.drawCircle(ix, iy, r + 1.6, p.paint('191320'))
    c.drawCircle(ix, iy, r, p.paint(iris, radial=((ix, iy + 9), r * 1.7, [(0, mix(iris, 'ffffff', .55), 1), (.5, iris, 1), (1, mix(iris, '100a18', .8), 1)])))
    c.drawCircle(ix, iy - 1, r * .40, p.paint('0d0a12'))
    p.fill([(-44, -30), (44, -30), (44, 2), (12, -6), (-12, -8), (-44, 2)], '2a1c30', .55)
    c.drawCircle(ix - 5, iy - 4, 3.1, p.paint('ffffff')); c.drawCircle(ix + 5, iy + 6, 1.7, p.paint('dfe8ff', .8))
    c.restore()
    lash = P([(-43, 3), (-36, -4), (-24, -12), (-4, -16), (16, -11), (35, 8)]) 
    p.stroke(lash, 8.4, '130d14', taper=(.25, .25), peak=.36)
    p.stroke(P([(-36, -2), (-44, 0), (-51, -5)]), 4.4, '130d14', taper=(.9, 0), peak=.1)
    p.stroke(P([(-30, 8), (-12, 14), (8, 14.5), (24, 12)]), 1.8, SKIN['line'], .75)
    p.stroke(P([(-34, -14), (-18, -23), (4, -25), (22, -18)]), 2.0, SKIN['line'], .7)
    p.pop()


def head(p, S=SKIN, iris='7f8fa6', mouth=0, scar=True):
    # ear: brow line to nose base
    p.part([(-98, 188), (-118, 180), (-127, 206), (-119, 250), (-103, 268), (-92, 246)], S['base'], shade=[[(-112, 196), (-118, 214), (-110, 246), (-94, 250), (-98, 204)]], shadow=S['shade'], line=2.4, line_col=S['line'])
    F = contour()
    p.part(F, S['base'], line=2.6, line_col=S['line'], shadow=S['shade'],
           shade=[[(-120, 0), (130, 0), (130, 128), (104, 160), (70, 140), (44, 168), (8, 146), (-56, 142), (-84, 168), (-110, 160)],
                  [(-110, 214), (-90, 262), (-70, 306), (-40, 336), (0, 373), (34, 398), (-60, 392), (-130, 300)],
                  [(60, 204), (57, 236), (63, 268), (66, 288), (52, 296), (46, 288), (51, 262), (44, 226), (42, 204)],
                  [(24, 349), (44, 347), (62, 351), (48, 359), (32, 358)],
                  [(84, 262), (112, 232), (112, 320), (84, 366), (74, 340), (82, 304)]],
           soft=[([(-74, 246), (-26, 262), (-18, 290), (-62, 292)], 'd98c78', .22, 14), ([(-70, 60), (40, 40), (60, 110), (-40, 120)], S['deep'], .30, 18)],
           light=[[(33, 222), (39, 252), (44, 276), (37, 278), (31, 250)]], lit=S['light'], rim=('a9c6ee', 1.4, 3, 1))
    p.stroke([(52, 250), (60, 274), (60, 286), (50, 292)], 2.2, S['line'], .75, taper=(0, .4), peak=.75)
    p.stroke([(28, 287), (32, 293), (39, 293)], 2.2, S['line'], .65)
    if mouth == 0:
        p.stroke([(14, 334), (32, 331), (45, 333), (58, 330), (70, 332)], 3.2, '5a2b2c', taper=(.2, .1), peak=.45)
    else:
        p.part([(8, 332, 1), (28, 327), (46, 328), (68, 325, 1), (64, 346), (46, 362), (26, 358)], '4a1420', light=[[(12, 331), (66, 326), (62, 336), (38, 340), (16, 340)]], lit='f1e8e4', line=2.4, line_col='3a141a')
    eye(p, -34, 212, 76, False, iris); eye(p, 78, 210, 55, True, iris)
    for q in ([(-86, 178), (-60, 161), (-24, 170), (8, 186), (4, 191), (-26, 179), (-60, 170)], [(104, 172), (88, 160), (66, 171), (50, 186), (54, 191), (70, 179), (90, 169)]):
        p.fill(q, '231c28')
    p.stroke([(24, 180), (28, 194)], 1.8, S['line'], .5)
    if scar:
        p.stroke([(-60, 146), (-54, 172), (-49, 192)], 3.6, 'a35a55', .9); p.stroke([(-44, 236), (-38, 262), (-28, 284)], 4.0, 'a35a55', .9)


def big_lock(p, root, mid, tip, w, H=HAIR, shine=None, line=2.2, tone=0, belly=.36):
    """A large, clean lock: three flat tones and one grouped highlight whose ends are cut into points."""
    P, N, t = _s(root, mid, tip); n = len(P)
    W = w * np.where(t < belly, .62 + .38 * np.sin(t / belly * math.pi / 2), np.clip((1 - t) / (1 - belly), 0, 1) ** .80)
    side = 1 if (N.mean(0) @ np.array(SHADOW_DIR)) > 0 else -1
    q = _p(P + N * W[:, None] / 2, P - N * W[:, None] / 2)
    base = [H['base'], mix(H['base'], H['dark'], .55), H['mid']][tone]
    c = p.c
    c.drawPath(q, p.paint(base, grad=(root, tip, [(0, mix(base, H['dark'], .5), 1), (.35, base, 1), (1, mix(base, H['dark'], .25), 1)])))
    c.save(); c.clipPath(q, doAntiAlias=not p.flat)
    k = .08 + .22 * np.sin(t * 7)
    c.drawPath(_p(P + N * (W * k * side)[:, None], P + N * (W * side)[:, None]), p.paint(mix(base, H['dark'], .75)))
    if shine:
        a, b, col = shine if len(shine) == 3 else (*shine, H['lite'])
        for o0, o1, da, db in ((-.40, -.20, .00, .02), (-.20, -.02, .05, -.05), (-.02, .10, -.02, -.10)):
            i0, i1 = int(n * (a + da)), int(n * (b + db))
            if i1 - i0 < 4:
                continue
            u = np.linspace(0, 1, i1 - i0); f = np.sin(u * math.pi) ** .6
            mid_ = (o0 + o1) / 2; h = (o1 - o0) / 2 * f
            c.drawPath(_p(P[i0:i1] + N[i0:i1] * (W[i0:i1] * (mid_ - h) * side)[:, None], P[i0:i1] + N[i0:i1] * (W[i0:i1] * (mid_ + h) * side)[:, None]), p.paint(col, .9))
    c.restore()
    if line:
        p.outline(q, line, low=.2)


def _s(root, mid, tip):
    P, T = sample(curve([root, mid, tip], False), 3)
    return P, np.stack([T[:, 1], -T[:, 0]], 1), np.linspace(0, 1, len(P))


def _p(a, b):
    q = skia.Path(); q.addPoly([skia.Point(*map(float, v)) for v in np.concatenate([a, b[::-1]])], True); return q


def hair_back(p, wind=0.0, H=HAIR):
    p.part([(-108, 150), (-124, 60), (-90, -10), (-10, -44), (70, -34), (116, 24), (118, 140), (92, 210), (-70, 270), (-112, 230)], H['dark'], line=0)
    for r, m, t, w in (((-60, 190), (-84, 280), (-64 - wind * .4, 356), 58), ((-90, 150), (-132, 240), (-124 - wind * .6, 324), 60), ((-104, 90), (-154, 176), (-170 - wind * .8, 256), 58)):
        big_lock(p, r, m, t, w, H, tone=1)


def hair_front(p, wind=0.0, H=HAIR):
    p.part([(-110, 200), (-122, 110), (-108, 14), (-56, -32), (20, -44), (82, -26), (118, 40), (116, 130), (100, 84), (40, 20), (-40, 26), (-86, 96), (-94, 190)], mix(H['base'], H['dark'], .4), line=2)
    s1, s2 = (.28, .56), (.32, .62)
    # crown, swept back in big masses
    for r, m, t, w, s in (((26, -22), (-60, -62), (-158 - wind, -22), 66, s1), ((6, -18), (-108, -18), (-182 - wind, 58), 74, s1), ((-14, -4), (-126, 44), (-168 - wind * .9, 166), 70, s1),
                          ((30, -24), (108, 4), (136 - wind * .2, 118), 70, s1)):
        big_lock(p, r, m, t, w, H, shine=s)
    # fringe: parted once, big locks that fall over the brow and frame the face
    for r, m, t, w, s in (((-30, -16), (-118, 70), (-94, 262), 52, s2), ((52, -24), (126, 60), (114, 226), 44, s2), ((66, -20), (98, 40), (96, 168), 50, s2), ((-6, -30), (-92, 46), (-84, 196), 58, s2),
                          ((14, -34), (-54, 36), (-44, 190), 60, s2), ((36, -36), (70, 20), (58, 150), 44, None), ((26, -38), (-8, 40), (10, 184), 58, s2)):
        big_lock(p, r, m, t, w, H, shine=s)
    p.stroke([(20, -36), (-40, -80), (-128 - wind, -72)], 5, H['dark'], taper=(.5, 0), peak=.3)
