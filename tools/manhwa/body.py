from face import *

A = np.array


def limb_path(a, b, ra, rb, bulge=0.12, side=0.0):
    a, b = A(a, float), A(b, float)
    v = b - a; L = np.hypot(*v); v /= L; n = A([v[1], -v[0]])
    q = []
    for s in (1, -1):
        r = [ra, ra * (1 + bulge) + side * s * 2, (ra + rb) / 2 * (1 + bulge * .5), rb]
        pts = [a + v * L * t + n * s * r_ for t, r_ in zip((0.0, .3, .66, 1.0), r)]
        q += pts if s == 1 else pts[::-1]
    q.insert(4, b + v * rb * .55); q.append(a - v * ra * .55)
    return curve([tuple(x) for x in q]), v, n, L


def limb(p, a, b, ra, rb, col, line=2.6, bulge=.12, folds=(), rim=None, shadow=None, cut=.18, lite=None):
    """Sleeve or trouser leg between two joints: shade on the far side, folds as dark wedges, light on the near edge."""
    path, v, n, L = limb_path(a, b, ra, rb, bulge)
    side = 1 if n @ A(SHADOW_DIR) > 0 else -1
    a, b = A(a, float), A(b, float)
    at = lambda t, s: tuple(a + v * L * t + n * side * s * (ra * (1 - t) + rb * t))
    shade = [[at(-.1, .15), at(.25, cut + .1), at(.5, cut - .12), at(.8, cut + .06), at(1.1, .1), at(1.1, 1.6), at(-.1, 1.6)]]
    for t, s0, s1, w in folds:
        shade.append([(*at(t, s0), 1), at(t + w * .4, (s0 + s1) / 2), (*at(t + w * 1.1, s1), 1), at(t + w, (s0 + s1) / 2 + .1), at(t + w * .8, s0 + .1)])
    soft = [([at(-.05, -1.2), at(1.05, -1.2), at(1.05, -.5), at(-.05, -.5)], mix(col, 'ffffff', .35), .30, ra * .25)]
    p.part(path, col, shade=shade, shadow=shadow, line=line, rim=rim, soft=soft, grad=(tuple(a), tuple(b), mix(col, '14101c', .5), .35))
    for t, s0, s1, w in folds:
        p.stroke([at(t, s0), at(t + w * .4, (s0 + s1) / 2), at(t + w * 1.1, s1)], line * .75, mix(col, '0c0a12', .75), .9)
    return at


def fist(p, x, y, rot, s=1.0, glove='4a3428', line=2.4, far=False):
    """A gloved hand closed round something that runs along its local y axis."""
    p.push(x, y, rot, s)
    g, d = glove, mix(glove, '100c14', .55)
    p.part([(-17, -20), (6, -25), (21, -17), (24, 2), (18, 21), (-4, 25), (-19, 17), (-22, -2)], g, shade=[[(4, -28), (30, -20), (30, 26), (0, 30), (12, 4)]], shadow=d, line=line)
    for yy in (-9, 3, 14):
        p.stroke([(-1, yy - 1), (12, yy + 1), (22, yy - 2)], 2.2, d)
    p.part([(-20, -16), (-8, -22), (8, -12), (6, -3), (-8, -5), (-18, -4)], mix(g, 'ffffff', .1), shade=[[(-20, -8), (8, -9), (8, 0), (-20, 0)]], shadow=d, line=line * .8)
    p.pop()


def sword(p, x, y, rot, L=560, glow='8fd0ff', power=0.5, s=1.0, line=2.6):
    """Origin is the hand; the blade runs up along -y before turning."""
    p.push(x, y, rot, s)
    if power:
        p.glow([(-16, -40), (0, -L - 60), (16, -40)], glow, .45 * power, 22)
    blade = [(-13, -46, 1), (-12, -L * .5), (-10, -L * .86), (2, -L - 26, 1), (11, -L * .84), (13, -L * .5), (13, -46, 1)]
    p.part(blade, 'b9c2cf', shade=[[(1, -30), (1, -L), (2, -L - 40), (30, -L * .8), (30, -30)]], shadow='66708a', line=line,
           light=[[(-13, -46), (-12, -L * .8), (-7, -L * .9), (-8, -46)]], lit='f4f8ff',
           soft=[([(-20, -L * .55), (20, -L * .62), (20, -L * .70), (-20, -L * .63)], 'ffffff', .8, 3)])
    p.stroke([(0, -52), (0, -L * .62)], 4.0, '4c5570', .8, taper=(1, .1), peak=.1)
    if power:
        p.stroke([(-13, -60), (-12, -L * .6), (1, -L - 24)], 3.2, 'e4f6ff', .95 * min(1, power * 1.6))
    p.part([(-7, -46, 1), (7, -46, 1), (8, 60, 1), (-8, 60, 1)], '35241f', line=line * .8, shade=[[(1, -50), (12, -50), (12, 70), (1, 70)]])
    for yy in range(-28, 58, 13):
        p.stroke([(-8, yy + 5), (8, yy - 3)], 2, '120c10', .8, taper=(1, 1))
    p.part([(-52, -52), (-44, -60), (-12, -56), (0, -64), (12, -56), (44, -60), (52, -52), (44, -44), (12, -42), (0, -34), (-12, -42), (-44, -44)], '8d8f9c', shade=[[(-60, -48), (60, -50), (60, -30), (-60, -30)]], shadow='474a60', line=line * .9, lit='e6eaf4', light=[[(-46, -57), (-14, -54), (-14, -51), (-46, -53)]])
    p.part([(-10, 60), (0, 55), (10, 60), (12, 72), (0, 82), (-12, 72)], '8d8f9c', shade=[[(0, 50), (20, 50), (20, 90), (2, 90)]], shadow='474a60', line=line * .8)
    p.pop()


COAT = dict(base='414a4e', shade='1f222c', lite='7d8c92', lining='5d2328', trim='9a7b4c')
LEA = dict(base='5a3d2e', shade='2c1b1a')
STEEL = dict(base='8f98a8', shade='454b61', lite='eaf1fb')


def cloth_panel(p, pts, col, folds, shadow, line=2.8, lite=None, rim=None, hem=None):
    """folds: (top point, bottom point, width at the bottom): wedges of shadow running down the cloth."""
    sh = []
    for (x0, y0), (x1, y1), w in folds:
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        sh.append([(x0, y0, 1), (mx - w * .22, my), (x1 - w * .5, y1, 1), (x1 + w * .5, y1 + 4, 1), (mx + w * .38, my)])
    path = p.part(pts, col, shade=sh, shadow=shadow, line=line, rim=rim)
    p.c.save(); p.c.clipPath(path, doAntiAlias=True)
    for (x0, y0), (x1, y1), w in folds:
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        p.stroke([(x0, y0), (mx - w * .22, my), (x1 - w * .5, y1)], line * .7, mix(col, '08060c', .8), .85, taper=(0, .8), peak=.7)
        p.stroke([(x0 - w * .3, y0 + 20), (mx - w * .62, my), (x1 - w * .95, y1 - 6)], line * 1.6, lite or mix(col, 'ffffff', .25), .35, taper=(0, .3), peak=.6)
    if hem:
        p.stroke(hem, 7, COAT['trim'], .95, taper=(1, 1)); p.stroke(hem, 2, mix(COAT['trim'], '000000', .6), .8, taper=(1, 1))
    p.c.restore()
    return path
