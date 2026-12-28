"""Heads. Built large on a construction (skull 400 high, eye line at half height, nose base at .72, mouth at .83, the face turned 35
degrees so its middle runs down x = 44), then painted at figure size, where the eyes and mouth are set by hand from the stamps below.
The same drawing at full size is the portrait."""
import math
from pen import curve, sample
from parts import M, INK, A
import numpy as np, skia

S, G = M.skin, M.glow
SIZE = .372                     # head units to drawing units


def _path(a, b):
    q = skia.Path(); q.addPoly([skia.Point(*map(float, v)) for v in np.concatenate([a, b[::-1]])], True); return q


def lock(p, root, mid, tip, w, shine=None, tone=2, line=2.2, belly=.36, ramp='hair'):
    """One large tapered lock of hair. shine: (from, to) along its length for a grouped highlight that ends in points."""
    H = M.__getattr__(ramp); flat = p.flat
    P, T = sample(curve([root, mid, tip], False), 3); N = np.stack([T[:, 1], -T[:, 0]], 1); t = np.linspace(0, 1, len(P)); n = len(P)
    W = w * np.where(t < belly, .62 + .38 * np.sin(t / belly * math.pi / 2), np.clip((1 - t) / (1 - belly), 0, 1) ** .80)
    side = 1 if (N.mean(0) @ np.array([.62, .78])) > 0 else -1
    q = _path(P + N * W[:, None] / 2, P - N * W[:, None] / 2); c = p.c
    c.drawPath(q, p.paint(H[tone])); c.save(); c.clipPath(q, doAntiAlias=not flat)
    k = .08 + .22 * np.sin(t * 7)
    c.drawPath(_path(P + N * (W * k * side)[:, None], P + N * (W * side)[:, None]), p.paint(H[max(0, tone - 1)]))
    if shine:
        for o0, o1, da, db in ((-.42, -.20, .00, .02), (-.20, -.02, .05, -.05), (-.02, .10, -.02, -.10)):
            i0, i1 = int(n * (shine[0] + da)), int(n * (shine[1] + db))
            if i1 - i0 > 3:
                u = np.linspace(0, 1, i1 - i0); h = (o1 - o0) / 2 * np.sin(u * math.pi) ** .6; m = (o0 + o1) / 2
                c.drawPath(_path(P[i0:i1] + N[i0:i1] * (W[i0:i1] * (m - h) * side)[:, None], P[i0:i1] + N[i0:i1] * (W[i0:i1] * (m + h) * side)[:, None]), p.paint(H[4]))
    c.restore()
    if line:
        p.outline(q, line, H[0], low=.2)


def locks(p, rows, wind=0.0):
    """rows: (root, mid, tip, width, how much the wind moves the tip, shine or None, tone)."""
    for r, m, t, w, k, sh, tone in rows:
        lock(p, r, (m[0] - wind * k * .4, m[1]), (t[0] - wind * k, t[1] - abs(wind) * k * .3), w, sh, tone)


# ---------------------------------------------------------------- the face
MAN = [(-104, 120), (-105, 205), (-99, 262), (-86, 304), (-50, 348), (4, 387), (30, 394), (52, 388), (80, 346), (97, 302), (107, 252), (101, 212), (110, 172), (108, 92), (56, 22), (-26, 12), (-90, 60)]
WOMAN = [(-98, 120), (-98, 205), (-90, 258), (-70, 304), (-30, 344), (14, 378), (34, 384), (52, 378), (78, 338), (92, 298), (101, 252), (96, 212), (104, 172), (102, 92), (52, 22), (-26, 12), (-86, 60)]


def neck(p, woman=False):
    k = 10 if woman else 0
    p.part([(-50 + k, 250, 1), (-44 + k, 372), (-58 + k, 462), (-100, 560, 1), (110, 560, 1), (70 - k, 452), (58 - k, 340, 1)], S[2], shadow=S[1], line=2.6, line_col=S[0],
           shade=[[(-60, 290), (-20, 380), (30, 412), (66, 372), (84, 330), (70, 452), (30, 486), (-6, 440), (-40, 402)]])


def eye(p, x, y, w, far=False, iris=2):
    s = w / 70.0; p.push(x, y, 0, s * (.92 if far else 1), s); m = -1 if far else 1
    P = lambda q: [(a * m, b) for a, b in q]
    top = P([(-36, 1), (-24, -10), (-4, -13), (16, -8), (33, 8)]); bot = P([(33, 8), (18, 13), (-2, 14), (-22, 9), (-36, 1)])
    white = curve([(*top[0], 1)] + top[1:-1] + [(*top[-1], 1)] + bot[1:-1]); c = p.c
    p.fill(white, M.steel[4]); c.save(); c.clipPath(white, doAntiAlias=not p.flat)
    ix = 1 if far else 3
    c.drawCircle(ix, -1, 14.6, p.paint(INK)); c.drawCircle(ix, -1, 13, p.paint(G[iris])); c.drawCircle(ix, 6, 8, p.paint(G[min(4, iris + 1)])); c.drawCircle(ix, -2, 5.4, p.paint(INK)); c.drawCircle(ix - 5, -5, 3.4, p.paint(M.steel[4]))
    c.restore()
    p.stroke(P([(-43, 3), (-36, -4), (-24, -12), (-4, -16), (16, -11), (35, 8)]), 7.4, INK, taper=(.25, .25), peak=.36)
    p.stroke(P([(-30, 8), (-12, 14), (8, 14.5), (24, 12)]), 1.8, S[0]); p.pop()


def face(p, woman=False, mouth=0, iris=2, brow='hair'):
    F = WOMAN if woman else MAN; B = M.__getattr__(brow)[0]
    p.part([(-98, 188), (-118, 180), (-127, 206), (-119, 250), (-103, 268), (-92, 246)], S[2], shade=[[(-112, 196), (-118, 214), (-110, 246), (-94, 250), (-98, 204)]], shadow=S[1], line=2.4, line_col=S[0])
    j = -8 if woman else 0
    p.part(F, S[2], line=2.6, line_col=S[0], shadow=S[1], lit=S[4], light=[[(33, 222), (39, 252), (44, 276), (37, 278), (31, 250)]],
           shade=[[(-120, 0), (130, 0), (130, 128), (104, 160), (70, 140), (44, 168), (8, 146), (-56, 142), (-84, 168), (-110, 160)],
                  [(-110 - j, 214), (-90 - j, 262), (-70 - j, 304), (-40 - j, 336), (0, 373 + j), (34, 398 + j), (-60, 392), (-130, 300)],
                  [(60, 204), (57, 236), (63, 268), (66, 288), (52, 296), (46, 288), (51, 262), (44, 226), (42, 204)], [(24, 349), (44, 347), (62, 351), (48, 359), (32, 358)],
                  [(84, 262), (112, 232), (112, 320), (84, 366), (74, 340), (82, 304)]])
    p.stroke([(52, 250), (60, 274), (60, 286), (50, 292)], 2.4, S[0], taper=(0, .4), peak=.75); p.stroke([(28, 287), (32, 293), (39, 293)], 2.4, S[0])
    if mouth < 2:
        p.stroke([(14, 334), (32, 331), (45, 333), (58, 330), (70, 332)], 3.4, S[0], taper=(.2, .1), peak=.45)
    else:
        p.part([(8, 328, 1), (28, 322), (46, 323), (68, 321, 1), (64, 342), (46, 356), (26, 352)], M.accent[0], light=[[(12, 327), (66, 322), (62, 332), (38, 336), (16, 336)]], lit=M.steel[4], line=2.4, line_col=S[0])
    k = 80 if woman else 76
    eye(p, -34, 212, k, False, iris); eye(p, 78, 210, k * .72, True, iris)
    for q in ([(-86, 178), (-60, 161), (-24, 170), (8, 186), (4, 191), (-26, 179), (-60, 170)], [(104, 172), (88, 160), (66, 171), (50, 186), (54, 191), (70, 179), (90, 169)]):
        p.fill(q, B)


# ---------------------------------------------------------------- eyes and mouth at figure size
KEY = {'1': 'skin0', '2': 'skin0', '3': 'skin1', '4': 'skin2', '5': 'skin4', 'k': 'ink', 'h': 'hair0', 'w': 'steel4', 'v': 'steel3', 'b': 'glow2', 'B': 'glow1', 'r': 'accent1', 'R': 'accent0', 'l': 'accent2'}
TOP = ['...........--', '..hh4444hhh--', '.444hh4hh333-', '.4kkk44kkk33-', '.4wBk454bw33-', '.44334543333-', '.4444454333--']
SHUT = ['...........--', '..hh4444hh3--', '.444hh4hh333-', '.44444444333-', '.4kkk44kkk33-', '.44334543333-', '.4444454333--']
LOW = [['.3444442333--', '..344211333--', '...3443333---', '....33433----', '.....322-----'],
       ['.3444442333--', '..34wwv1333--', '...3411333---', '....33433----', '.....322-----'],
       ['...34442333--', '...342111333-', '...34wwv13---', '....31R13----', '....33113----', '.....332-----']]
SOFT = [['.3444443333--', '..34443333---', '...3ll333----', '....3433-----', '.....33------'],          # women: smaller mouth, shorter chin
        ['.3444443333--', '..34wv3333---', '...3ll333----', '....3433-----', '.....33------'],
        ['.3444442333--', '..34l11333---', '..34wwl33----', '...3lRl3-----', '....333------', '.....33------']]


def stamp(ids, a, px, py, back=False):
    """ids: name -> number. px, py: the pixel between the eyes."""
    rows, cx, cy = ids, 6, 3
    return rows


def set_face(a, ID, px, py, mouth=0, shut=False, woman=False):
    rows = (SHUT if shut else TOP) + (SOFT if woman else LOW)[mouth]
    skin = (ID['skin0'], ID['skin4'])
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            y, x = int(py) - 3 + j, int(px) - 6 + i
            if not (0 <= y < a.shape[0] and 0 <= x < a.shape[1]) or ch == '.':
                continue
            if ch == '-':
                if skin[0] <= a[y, x] <= skin[1]:
                    a[y, x] = -1
            else:
                a[y, x] = ID[KEY[ch]]
    return a


def eyes_at(s):
    """Where the point between the eyes falls, in drawing units, for a skeleton."""
    x, y = 50 * SIZE - 6 * SIZE, (212 - 482) * SIZE; r = math.radians(s.head)
    return s.neck[0] + x * math.cos(r) - y * math.sin(r), s.neck[1] + x * math.sin(r) + y * math.cos(r)


# ---------------------------------------------------------------- hair. Every style: behind(p, wind), front(p, wind), rear(p, wind) for the view from behind
def cap(p, tone=1, grow=0):
    p.part([(-110, 200), (-122, 110), (-108, 14), (-56, -32), (20, -44), (82, -26), (118, 40), (116, 130), (100, 84), (40, 20), (-40, 26), (-86, 96), (-94, 190)], M.hair[tone], line=2, line_col=M.hair[0])


def skull_back(p):
    p.part([(-110, 210), (-124, 110), (-108, 14), (-56, -34), (20, -44), (86, -26), (120, 50), (118, 180), (92, 270), (40, 312), (-40, 312), (-90, 270)], M.hair[1], line=2, line_col=M.hair[0])


Z1, Z2 = (.28, .56), (.32, .62)


class Spiky:
    """Swept back and up, fringe over the brow."""
    woman = False

    def behind(p, w):
        p.part([(-108, 150), (-124, 60), (-90, -10), (-10, -44), (70, -34), (116, 24), (118, 140), (92, 210), (-70, 270), (-112, 230)], M.hair[0], line=0)
        locks(p, [((-60, 190), (-84, 280), (-64, 356), 58, .4, None, 1), ((-90, 150), (-132, 240), (-124, 324), 60, .6, None, 1), ((-104, 90), (-154, 176), (-170, 256), 58, .8, None, 1)], w)

    def front(p, w):
        cap(p)
        locks(p, [((26, -22), (-60, -62), (-158, -22), 66, 1, Z1, 2), ((6, -18), (-108, -18), (-182, 58), 74, 1, Z1, 2), ((-14, -4), (-126, 44), (-168, 166), 70, .9, Z1, 2), ((30, -24), (108, 4), (136, 118), 70, .2, Z1, 2),
                  ((-30, -16), (-118, 70), (-94, 262), 52, 0, Z2, 2), ((52, -24), (126, 60), (114, 226), 44, 0, Z2, 2), ((66, -20), (98, 40), (96, 168), 50, 0, Z2, 2), ((-6, -30), (-92, 46), (-84, 196), 58, 0, Z2, 2),
                  ((14, -34), (-54, 36), (-44, 190), 60, 0, Z2, 2), ((36, -36), (70, 20), (58, 150), 44, 0, None, 2), ((26, -38), (-8, 40), (10, 184), 58, 0, Z2, 2)], w)

    def rear(p, w):
        skull_back(p)
        locks(p, [((0, 60), (-70, 200), (-60, 340), 70, .3, None, 1), ((30, 60), (60, 200), (50, 338), 70, .2, None, 1), ((10, 80), (0, 220), (-6, 362), 74, .3, None, 2), ((-20, 0), (-112, 80), (-150, 230), 74, .7, Z1, 2), ((50, 0), (124, 90), (134, 226), 66, .3, Z1, 2),
                  ((20, -20), (-90, -20), (-176, 80), 76, 1, Z1, 2), ((40, -20), (108, 0), (146, 100), 60, .3, Z1, 2), ((20, -26), (-60, 60), (-92, 206), 74, .4, Z1, 2), ((34, -26), (70, 70), (84, 210), 66, .2, Z1, 2), ((24, -30), (0, 70), (6, 232), 74, .2, Z1, 2)], w)


class Long:
    """Straight, past the shoulder blades; lifts with every move."""
    woman = True

    def behind(p, w):
        p.part([(-108, 150), (-124, 60), (-90, -10), (-10, -44), (70, -34), (116, 24), (118, 140), (108, 260), (60, 330), (-80, 330), (-124, 260)], M.hair[1], line=0)
        locks(p, [((40, 200), (100, 420), (74, 610), 80, .5, None, 1), ((-30, 200), (-70, 460), (-60, 740), 120, 1.2, None, 1), ((-70, 160), (-140, 420), (-140, 700), 110, 1.6, None, 2), ((-90, 110), (-166, 330), (-210, 560), 90, 1.8, Z1, 2)], w)

    def front(p, w):
        cap(p)
        z = (.22, .55)
        locks(p, [((10, -28), (-104, -14), (-128, 150), 84, .3, z, 2), ((34, -26), (110, 6), (124, 160), 66, .1, z, 2), ((-10, -20), (-130, 60), (-118, 350), 66, .4, z, 2), ((48, -24), (124, 70), (104, 340), 44, .2, z, 2),
                  ((-10, -30), (-86, 50), (-72, 206), 54, 0, z, 2), ((56, -26), (100, 50), (94, 190), 46, 0, z, 2), ((14, -34), (-46, 40), (-30, 186), 56, 0, z, 2), ((40, -36), (64, 30), (46, 158), 44, 0, z, 2), ((26, -38), (2, 40), (16, 180), 46, 0, z, 2)], w)

    def rear(p, w):
        skull_back(p); z = (.15, .36)
        locks(p, [((60, 100), (112, 380), (90, 640), 100, .6, None, 1), ((-60, 100), (-120, 400), (-150, 680), 110, 1.4, None, 1), ((40, 0), (80, 340), (50, 720), 110, .8, z, 2), ((-20, 0), (-90, 340), (-100, 760), 116, 1.2, z, 2), ((20, -20), (0, 340), (-20, 780), 110, 1, z, 2),
                  ((20, -30), (-110, 40), (-128, 330), 70, .6, z, 2), ((30, -30), (120, 40), (118, 320), 60, .3, z, 2)], w)


STYLES = dict(spiky=Spiky, long=Long)


def draw_behind(p, s, style):
    """The part of the hair that falls behind the body: only the view from the front needs it."""
    at(p, s); style.behind(p, s.wind * 1.6); done(p)


def draw(p, s, style, iris=2):
    at(p, s)
    if s.back:
        neck(p, style.woman); style.rear(p, s.wind * 1.6)
    else:
        neck(p, style.woman); face(p, style.woman, s.mouth, iris); style.front(p, s.wind * 1.6)
    done(p)


def at(p, s):
    p.push(s.neck[0], s.neck[1], s.head, SIZE); p.push(-6, -482); p.old = p.lw; p.lw = .8 / SIZE if p.flat else p.lw


def done(p):
    p.lw = p.old; p.pop(); p.pop()
