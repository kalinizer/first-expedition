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
GORE, BLOOD = '4a0a14', '8a1420'                # the inside of a mouth; the accent ramp may be blue, so never use it there

# What makes one face differ from another. A style names only what it changes:   look = dict(brow='heavy', jaw=.08)
LOOK = dict(brow='stern',       # stern, flat, heavy, high, tired; also decides the stamp at figure size
            eye='sharp',        # sharp, narrow, open, soft, tired
            iris='glow',        # which ramp colours the eye: glow, under, gold, steel
            jaw=0.0,            # wider (+) or narrower (-) below the cheekbones
            chin=0.0,           # longer (+) or shorter (-), in units
            nose='straight',    # straight, broad, long, small
            mouth='line',       # line, wide, full, corner
            age=0,              # 0, 1 lines from nose to mouth, 2 also on brow and under the eyes
            beard=None,         # full, goatee, stubble
            scar=None,          # brow, cheek, lip
            shape=None,         # the jaw at figure size: square, point, round, long, firm, fine
            bald=False,         # no hair to shade the forehead
            ring=False)         # an earring


def look_of(style):
    v = dict(LOOK)
    if getattr(style, 'woman', False):
        v.update(eye='soft', brow='high', nose='small', mouth='full')
    v.update(getattr(style, 'look', {}))
    return v


def contour(woman, look):
    """The outline of the face, with the jaw and chin of this person."""
    out = []
    for x, y in (WOMAN if woman else MAN):
        k = max(0.0, min(1.0, (y - 215) / 90)); out.append((30 + (x - 30) * (1 + look['jaw'] * k), y + look['chin'] * max(0.0, (y - 300) / 94)))
    return out


def neck(p, woman=False, back=False):
    k = 12 if woman else 0
    if back:
        p.part([(-66 + k, 230, 1), (-62 + k, 352), (-84 + k, 398), (-112, 430, 1), (-50, 446), (50, 446), (116, 428, 1), (84 - k, 394), (68 - k, 340), (68 - k, 230, 1)], S[2], shadow=S[1], line=2.6, line_col=S[0],
               shade=[[(-80, 220), (80, 220), (80, 320), (40, 350), (-30, 346), (-80, 320)], [(30, 320), (90, 300), (150, 440), (60, 460), (44, 400)]])
        return
    p.part([(-50 + k, 250, 1), (-46 + k, 372), (-56 + k, 452), (-96, 548, 1), (106, 548, 1), (68 - k, 446), (58 - k, 340, 1)], S[2], shadow=S[1], line=2.6, line_col=S[0],
           shade=[[(-60, 290), (-20, 380), (30, 412), (66, 372), (84, 330), (70, 452), (30, 486), (-6, 440), (-40, 402)]])


def eye(p, x, y, w, far=False, iris=2, ramp='glow', open_=1.0):
    G = M.__getattr__(ramp); s = w / 70.0; p.push(x, y, 0, s * (.92 if far else 1), s * open_); m = -1 if far else 1
    P = lambda q: [(a * m, b) for a, b in q]
    top = P([(-36, 1), (-24, -10), (-4, -13), (16, -8), (33, 8)]); bot = P([(33, 8), (18, 13), (-2, 14), (-22, 9), (-36, 1)])
    white = curve([(*top[0], 1)] + top[1:-1] + [(*top[-1], 1)] + bot[1:-1]); c = p.c
    p.fill(white, M.steel[4]); c.save(); c.clipPath(white, doAntiAlias=not p.flat)
    ix = 1 if far else 3
    c.drawCircle(ix, -1, 14.6, p.paint(INK)); c.drawCircle(ix, -1, 13, p.paint(G[iris])); c.drawCircle(ix, 6, 8, p.paint(G[min(4, iris + 1)])); c.drawCircle(ix, -2, 5.4, p.paint(INK)); c.drawCircle(ix - 5, -5, 3.4, p.paint(M.steel[4]))
    c.restore()
    p.stroke(P([(-43, 3), (-36, -4), (-24, -12), (-4, -16), (16, -11), (35, 8)]), 7.4, INK, taper=(.25, .25), peak=.36)
    p.stroke(P([(-30, 8), (-12, 14), (8, 14.5), (24, 12)]), 1.8, S[0]); p.pop()


# brow -> (thickness, outer end lifted, inner end lowered, whole brow raised)
BROWS = dict(stern=(1.0, 0, 0, 0), flat=(.95, -9, -8, 0), heavy=(1.6, 2, 3, 2), high=(.72, 3, -4, -5), soft=(.85, -8, -12, -2), tired=(1.1, -14, -12, -2))


def brows(p, kind='stern', mood='calm', col=None):
    """Two tapered brows. A worried one lifts at the inner end, a hurt one is pulled down."""
    w, lift, low, up = BROWS[kind]
    if mood == 'worried':
        low, lift, up = low - 19, lift - 9, up - 4
    elif mood == 'hurt':
        low, up = low + 5, up + 4
    for a, k in (((-88, 180), (-58, 163), (-22, 172), (10, 190)), 1), (((106, 174), (88, 161), (66, 172), (48, 190)), .8):
        P = [np.array(v, float) for v in a]; P[0][1] -= lift; P[1][1] -= lift * .7; P[2][1] += low * .5; P[3][1] += low
        P = [(x, y + up) for x, y in P]
        p.stroke(P, 15 * w * k, col or M.hair[0], taper=(.12, .55), peak=.62)


def face(p, woman=False, mouth=0, iris=2, brow='hair', look=None, bare=False):
    """bare: leave eyes, brows and mouth out; the portrait sets those by hand."""
    L = look or dict(LOOK, **({'nose': 'small'} if woman else {})); F = contour(woman, L); B = M.__getattr__(brow)[0]
    p.part([(-98, 188), (-118, 180), (-127, 206), (-119, 250), (-103, 268), (-92, 246)], S[2], shade=[[(-112, 196), (-118, 214), (-110, 246), (-94, 250), (-98, 204)]], shadow=S[1], line=2.4, line_col=S[0])
    j = (-8 if woman else 0) - L['jaw'] * 90; c = L['chin']
    g, h = dict(straight=(0, 0), broad=(7, -2), long=(1, 7), small=(-4, -6), hook=(4, 4))[L['nose']]
    p.part(F, S[2], line=2.6, line_col=S[0], shadow=S[1], lit=S[4], light=[[(33, 222), (39, 252), (44 - g * .4, 274 + h), (36 - g * .6, 277 + h), (31, 250)]],
           shade=[[(-120, 0), (130, 0), (130, 128), (104, 160), (70, 140), (44, 168), (8, 146), (-56, 142), (-84, 168), (-110, 160)] if not L['bald'] else [(92, 0), (130, 0), (130, 200), (100, 190)],
                  [(-110 - 10 + j * .2, 214), (-94 + j, 262), (-73 + j, 304), (-43 + j, 336 + c * .3), (0, 373 + j * .4 + c), (34, 398 + c), (-60, 402 + c), (-150, 300)],
                  [(60, 204), (57, 236), (63 + g, 268 + h), (66 + g, 288 + h), (52, 296 + h), (46, 288 + h), (51, 262 + h), (44, 226), (42, 204)], [(24, 349 + c * .5), (44, 347 + c * .5), (62, 351 + c * .5), (48, 359 + c * .5), (32, 358 + c * .5)],
                  [(84, 262), (112, 232), (132, 320), (90, 372 + c), (74, 340), (82, 304)]])
    if L['age']:
        p.stroke([(12 - g, 284), (2, 304), (-2, 326)], 3.2, S[1] if not bare else S[0], taper=(.1, .1)); p.stroke([(74, 288), (80, 304), (80, 322)], 3, S[0], taper=(.1, .1))
    if L['age'] > 1:
        p.stroke([(-62, 238), (-40, 246), (-14, 240)], 3, S[1], taper=(.1, .1)); p.stroke([(-30, 132), (10, 128), (56, 134)], 4, S[0], taper=(.1, .1)); p.stroke([(-20, 110), (14, 107), (50, 112)], 3.4, S[0], taper=(.1, .1))
    p.stroke([(52, 250), (60 + g, 274 + h), (60 + g, 286 + h), (50, 292 + h)], 2.4, S[0], taper=(0, .4), peak=.75); p.stroke([(28 - g, 287 + h), (32 - g * .5, 293 + h), (39, 293 + h)], 2.4 + abs(g) * .1, S[0])
    if L['beard'] == 'stubble':
        p.part([(-102, 236, 1), (-92, 262), (-76, 306), (-44, 348), (4, 384 + c), (30, 390 + c), (52, 384 + c), (82, 340), (92, 304, 1), (84, 316), (64, 318), (44, 312), (14, 318), (-20, 330), (-60, 300), (-92, 240)], S[1], line=0)
    if not bare:
        if mouth < 2:
            p.stroke([(14, 334), (32, 331), (45, 333), (58, 330), (70, 332)], 3.4, S[0], taper=(.2, .1), peak=.45)
        else:
            p.part([(8, 328, 1), (28, 322), (46, 323), (68, 321, 1), (64, 342), (46, 356), (26, 352)], GORE, light=[[(12, 327), (66, 322), (62, 332), (38, 336), (16, 336)]], lit=M.steel[4], line=2.4, line_col=S[0])
        k = (80 if woman else 76) * dict(narrow=.95, open=1.04).get(L['eye'], 1); o = dict(narrow=.8, tired=.86).get(L['eye'], 1)
        eye(p, -34, 212, k, False, iris, L['iris'], o); eye(p, 78, 210, k * .72, True, iris, L['iris'], o)
        brows(p, L['brow'], col=B)
    if L['scar'] == 'cheek':
        p.stroke([(-52, 238), (-42, 268), (-26, 292)], 5.5, S[0], taper=(.2, .2)); p.stroke([(-47, 236), (-37, 266), (-22, 290)], 2.6, S[4], taper=(.2, .2))
    if L['scar'] == 'brow':
        p.stroke([(-66, 126), (-58, 160), (-50, 196)], 6.5, S[2], taper=(.4, .4)); p.stroke([(-68, 128), (-61, 160), (-54, 194)], 3, S[0], taper=(.2, .2)); p.stroke([(-46, 236), (-42, 258)], 5, S[0], taper=(.8, .1))
    if L['scar'] == 'lip':
        p.stroke([(56, 306), (62, 326), (58, 352)], 5, S[0], taper=(.2, .2))
    if L['beard'] in ('full', 'goatee'):
        beard(p, L['beard'], c)
    if L['ring']:
        p.part([(-116, 262), (-106, 262), (-102, 274), (-111, 282), (-120, 274)], M.gold[3], line=2, line_col=M.gold[0])


def beard(p, kind, c=0):
    H = M.hair
    if kind == 'full':
        p.part([(-106, 206, 1), (-96, 250), (-74, 292), (-36, 312), (4, 306), (22, 300), (44, 304), (64, 300), (82, 304), (92, 280), (104, 238, 1), (106, 290), (98, 350), (82, 392, 1), (74, 402), (62, 424, 1), (46, 418), (30, 436, 1), (14, 416), (-10, 416, 1), (-26, 392), (-56, 378, 1), (-70, 346), (-94, 316, 1), (-102, 262)],
               H[2], shadow=H[1], line=2.4, line_col=H[0], shade=[[(-110, 210), (-90, 268), (-62, 316), (-20, 350), (20, 372), (52, 360), (84, 330), (110, 260), (112, 440), (-110, 440)]],
               light=[[(-84, 288, 1), (-58, 306), (-40, 332, 1), (-62, 322)], [(-34, 318, 1), (-14, 326), (-6, 350, 1), (-24, 340)]], lit=H[3])
        for a in ([(-60, 330), (-44, 356), (-24, 386)], [(-10, 352), (0, 380), (14, 408)], [(40, 366), (44, 388), (46, 410)], [(78, 340), (74, 366), (66, 394)]):
            p.stroke(a, 5, H[0], taper=(.1, .1))
        p.part([(8, 328, 1), (28, 324), (46, 327), (74, 324, 1), (64, 340), (44, 345), (22, 342)], S[1], line=0)
        p.part([(-6, 330, 1), (10, 308), (32, 302), (45, 307), (60, 302), (76, 310), (86, 328, 1), (66, 322), (46, 324), (22, 322)], H[2], shade=[[(40, 300), (90, 300), (90, 330), (50, 326)]], shadow=H[1], line=2.2, line_col=H[0])
    else:
        p.part([(4, 326, 1), (12, 308), (34, 303), (45, 307), (58, 303), (74, 310), (80, 328, 1), (66, 320), (46, 321), (24, 321)], H[1], line=1.8, line_col=H[0])
        p.part([(16, 352, 1), (40, 348), (68, 352, 1), (66, 384 + c), (48, 412 + c, 1), (24, 396 + c)], H[2], shade=[[(46, 340), (74, 340), (70, 416), (46, 420)]], shadow=H[1], line=2, line_col=H[0])


# ---------------------------------------------------------------- eyes and mouth at figure size, set by hand
# Columns 1 to 11 run across the face, row 3 is the lash line. '.' leaves the drawing, '-' clears the far cheek, digits are skin.
KEY = {'1': 'skin0', '3': 'skin1', '4': 'skin2', '5': 'skin4', 'k': 'ink', 'h': 'hair0', 'H': 'hair1', 'G': 'hair2', 'w': 'steel4', 'v': 'steel3', 'r': 'gore', 's': 'steel1', 'y': 'gold3'}
# Two rows above the lash line. Level or lifted at rest: a brow that dives to the nose makes everybody glare.
BROW = dict(stern=['...........--', '..HHH44HHH43-'],           # one low level bar
            flat=['..HHH44HHH4--', '.44444444443-'],            # level, a row of skin under it
            heavy=['.HHHH44HHHH--', '..HHH44HHH43-'],           # thick
            high=['..HHH44HHH4--', '.H44444444H3-'],            # thin, arched, a clear gap over the eye
            soft=['...HH44HH44--', '..H444444H43-'],            # inner ends lifted: kind, or about to be hurt
            tired=['...HH44HH44--', '.HH444444HH3-'])
# Three rows, the middle one the iris row. B is the iris, b its lit side, k the lash and pupil. No whites: at this size one white
# pixel beside the iris is a blank stare, so the corner of the eye is the lightest skin instead.
EYES = dict(sharp=['.k44444444k4-', '.4kkk44kkk43-', '.45Bk44Bk543-'],     # tilted up at the outer corners
            narrow=['.44444444443-', '.4kkk44kkk43-', '.44Bk44Bk443-'],    # long, low slits
            open=['.4kkk44kkk43-', '.45Bk44Bk543-', '.45bB44bB543-'],      # tall, two rows of iris
            soft=['.4kkk44kkk43-', '.k5Bk44Bk5k3-', '.44444444443-'],      # outer corners drop: gentle
            lash=['.kkkk44kkkk3-', '.45Bk44Bk543-', '.44bB44bB443-'],      # heavy upper lash with a flick
            tired=['.44444444443-', '.4kkk44kkk43-', '.43Bk44Bk343-'],
            shut=['.44444444443-', '.4kkk44kkk43-', '.44444444443-'])
NOSE = dict(straight='.4444443433--', broad='.4444433433--', long='.4444413433--', small='.4444444433--', hook='.4444433333--')
# mouth and jaw by construction: the mouth row is slotted in second. Both sides close in towards the chin, or it reads as a muzzle.
JAWS = dict(square=['.3444444433--', None, '..344444433--', '..33444433---', '...133331----'],
            point=['.3444444433--', None, '..34444433---', '...344433----', '....1331-----'],
            round=['.3444444433--', None, '..34444443---', '..33444433---', '....3333-----'],
            long=['.3444444433--', None, '..34444433---', '...344433----', '....3331-----'],
            firm=['.3444444433--', None, '..34444443---', '...3444433---', '....13331----'],
            fine=['.3444444433--', None, '...3444433---', '....34433----', '.....331-----'])
MOUTH = dict(line='..344411433--', wide='..344111433--', full='..3444rr433--', corner='..344111433--', small='..344441433--', smile='..344111433--')
# the pixel above the mouth that turns a line into a smile or a smirk: column, what
LIFT = dict(corner=[(8, '1')], smile=[(4, '1'), (8, '1')])
SHOUT = {1: ['..344111133--', '...341vv1----'], 2: ['..344111133--', '...31wv13----', '...31rr13----', '....3113-----', '.....333-----']}
BEARD = dict(full=['.HG4444433H--', '.HGGGGGGHHH--', '..HGG11HHHh--', '..hHGGGHHh---', '...hHGHHh----', '....hhHh-----'], stubble=['.3444443333--', '..333311333--', '...3333331---', '....33331----', '.....111-----'],
             goatee=['.3444443333--', '..34HHHH333--', '..334113331--', '...3GHHh1----', '....hHh1-----', '.....h-------'])
_now = [None]                    # the style drawn last; set_face stamps the same person's face


def rows_for(look, mouth, shut, woman):
    eyes = list(EYES['shut' if shut else look['eye']]); rows = ['...........--'] + BROW[look['brow']] + eyes + [NOSE[look['nose']]]
    low = list(JAWS[look['shape'] or ('fine' if woman else 'firm')]); low[1] = MOUTH[look['mouth']]
    if look['mouth'] == 'full':
        low[2] = low[2][:6] + '33' + low[2][8:]
    if not mouth:
        for x, ch in LIFT.get(look['mouth'], ()):
            low[0] = low[0][:x] + ch + low[0][x + 1:]
    if look['beard']:
        low = list(BEARD[look['beard']])
        if mouth:
            low[2 if look['beard'] != 'stubble' else 1] = '..HG1rr1Hh---' if look['beard'] == 'full' else '..344111133--' if look['beard'] == 'stubble' else '..341rr1331--'
            if look['beard'] == 'stubble':
                low[2] = '...31vr13----'
    elif mouth == 2:
        low = low[:1] + SHOUT[2]
    elif mouth == 1:
        low[1:3] = SHOUT[1]
    if look['age'] and not look['beard'] and mouth < 2:
        low[0] = low[0][:4] + '3' + low[0][5:]
    if look['age'] > 1:
        rows[5] = rows[5][:2] + '333' + rows[5][5:]
    rows = [v[:11] + '-' + v[12:] for v in rows] + low              # the far cheek ends one pixel past the eye
    put = lambda y, x, ch: rows.__setitem__(y, rows[y][:x] + ch + rows[y][x + 1:])
    if look['scar'] == 'cheek':
        put(6, 2, '1'); put(7, 3, '1')
    if look['scar'] == 'brow':
        put(1, 3, '4'); put(2, 3, '1'); put(5, 2, '1')
    if look['scar'] == 'lip' and mouth < 2:
        put(8, 8, '1'); put(9, 8, '1')
    return rows


def set_face(a, ID, px, py, mouth=0, shut=False, woman=False):
    """Sets the face pixel by pixel. Skin never covers hair that falls over the forehead or cheeks, except where the eyes are."""
    style = _now[0]
    if hasattr(style, 'stamp'):                                       # a mark: its own few pixels, nothing else
        look, rows = LOOK, style.stamp(mouth, shut)
    else:
        if getattr(style, 'mask', False):
            return a
        look = look_of(style); rows = rows_for(look, mouth, shut, woman)
    n = dict(glow=1, under=2, gold=1, steel=1)[look['iris']]; key = dict(KEY, B='%s%d' % (look['iris'], n), b='%s%d' % (look['iris'], n + 1))
    skin, covers = (ID['skin0'], ID['skin4']), (ID['hair0'], ID['under4'])
    for j, row in enumerate(rows):
        for i, ch in enumerate(row + ('' if hasattr(style, 'stamp') else '--')):     # and nothing of the big drawing past the far cheek
            y, x = int(py) - 3 + j, int(px) - 6 + i
            if not (0 <= y < a.shape[0] and 0 <= x < a.shape[1]) or ch == '.':
                continue
            if ch == '-':
                if skin[0] <= a[y, x] <= skin[1]:
                    a[y, x] = -1
            elif ch in '1345' and not 3 <= j <= 5 and (covers[0] <= a[y, x] <= covers[1] or a[y, x] > skin[1] and j < 3):
                continue
            elif ch == 'H' and j < 3 and a[y, x] > covers[0] + 4:
                continue                                              # a band or a helmet covers the brow
            else:
                a[y, x] = ID[key[ch]]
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
    look = dict(brow='stern', eye='sharp', iris='under', shape='point', nose='straight', mouth='corner')

    def behind(p, w):
        p.part([(-108, 150), (-124, 60), (-90, -10), (-10, -44), (70, -34), (116, 24), (118, 140), (92, 210), (-70, 270), (-112, 230)], M.hair[0], line=0)
        locks(p, [((-60, 190), (-110, 290), (-92, 392), 90, .4, None, 1), ((-80, 140), (-180, 220), (-214, 344), 100, .6, None, 1), ((-80, 80), (-210, 110), (-290, 200), 100, .8, None, 1)], w)

    def front(p, w):
        cap(p)
        locks(p, [((26, -10), (-50, -130), (-168, -138), 100, 1, Z1, 2), ((0, 0), (-150, -60), (-282, -6), 110, 1, Z1, 2), ((-20, 40), (-156, 56), (-250, 150), 90, .9, Z1, 2), ((0, 10), (50, -100), (-16, -168), 94, .5, Z1, 2), ((40, 0), (130, -50), (170, 76), 80, .2, Z1, 2),
                  ((-30, -16), (-118, 70), (-94, 262), 56, 0, Z2, 2), ((52, -24), (126, 60), (114, 226), 46, 0, Z2, 2), ((66, -20), (98, 40), (96, 168), 50, 0, Z2, 2), ((-6, -30), (-92, 46), (-84, 196), 60, 0, Z2, 2),
                  ((14, -34), (-54, 36), (-44, 190), 62, 0, Z2, 2), ((36, -36), (70, 20), (58, 150), 44, 0, None, 2), ((26, -38), (-8, 40), (10, 184), 58, 0, Z2, 2)], w)

    def rear(p, w):
        skull_back(p)
        locks(p, [((-20, 100), (-120, 220), (-134, 388), 100, .3, None, 1), ((40, 100), (110, 220), (116, 380), 90, .2, None, 1), ((10, 80), (20, 250), (-12, 414), 100, .3, None, 2), ((-20, 30), (-160, 90), (-252, 250), 104, .7, Z1, 2), ((40, 30), (160, 90), (222, 242), 96, .3, Z1, 2),
                  ((0, 20), (-150, -40), (-270, 40), 110, 1, Z1, 2), ((40, 10), (150, -44), (232, 56), 96, .3, Z1, 2), ((10, 40), (-90, -80), (-124, -170), 104, .4, Z1, 2), ((30, 40), (110, -70), (122, -158), 96, .2, Z1, 2), ((14, 20), (-24, 90), (-30, 250), 90, .2, Z1, 2), ((30, 16), (80, 90), (66, 236), 80, .2, Z1, 2)], w)


class Long:
    """Straight, past the shoulder blades; lifts with every move."""
    woman = True
    look = dict(brow='high', eye='lash', iris='glow', shape='fine', nose='small', mouth='small')

    def behind(p, w):
        p.part([(-112, 150), (-150, 50), (-110, -30), (-10, -66), (80, -50), (140, 20), (170, 160), (206, 330), (248, 470, 1), (90, 450), (-100, 470), (-300 - w, 510, 1), (-250, 330), (-200, 180)], M.hair[1], line=2.2, line_col=M.hair[0])
        locks(p, [((60, 160), (140, 380), (150, 590), 100, .5, None, 1), ((-30, 200), (-70, 460), (-60, 700), 130, 1.2, None, 1), ((-70, 160), (-170, 420), (-200, 660), 130, 1.6, None, 2), ((-90, 110), (-200, 330), (-300, 540), 110, 1.8, Z1, 2)], w)

    def front(p, w):
        cap(p, 1, 0)
        z = (.22, .55)
        locks(p, [((10, -44), (-170, -30), (-216, 190), 120, .5, z, 2), ((34, -40), (170, -6), (186, 190), 92, .2, z, 2), ((-10, -20), (-180, 100), (-196, 400), 100, .6, z, 2), ((48, -24), (180, 100), (170, 380), 70, .2, z, 2),
                  ((-10, -44), (-86, 40), (-72, 206), 58, 0, z, 2), ((56, -40), (100, 40), (94, 190), 50, 0, z, 2), ((14, -48), (-46, 30), (-30, 156), 60, 0, z, 2), ((40, -48), (64, 20), (46, 154), 48, 0, z, 2), ((26, -50), (2, 30), (16, 158), 50, 0, z, 2)], w)

    def rear(p, w):
        skull_back(p); z = (.15, .36)
        p.part([(-130, 80), (-108, -30), (-10, -66), (80, -50), (144, 40), (184, 200), (240, 520), (262, 640, 1), (20, 600), (-290 - w, 650, 1), (-240, 430), (-188, 200)], M.hair[1], line=2.2, line_col=M.hair[0])
        locks(p, [((60, 100), (150, 380), (160, 690), 120, .6, None, 1), ((-60, 100), (-160, 400), (-214, 700), 130, 1.4, None, 1), ((40, -20), (90, 340), (60, 730), 120, .8, z, 2), ((-20, -20), (-100, 340), (-106, 770), 130, 1.2, z, 2), ((20, -40), (0, 340), (-20, 700), 120, 1, z, 2),
                  ((20, -50), (-140, 30), (-158, 340), 90, .6, z, 2), ((30, -50), (150, 30), (152, 330), 80, .3, z, 2)], w)


STYLES = dict(spiky=Spiky, long=Long)


def draw_behind(p, s, style):
    """The part of the hair that falls behind the body: only the view from the front needs it."""
    at(p, s); style.behind(p, s.wind * 1.6); done(p)


def draw(p, s, style, iris=2):
    _now[0] = style; at(p, s)
    if s.back:
        neck(p, style.woman, True); style.rear(p, s.wind * 1.6)
    else:
        neck(p, style.woman); face(p, style.woman, s.mouth, iris, look=look_of(style), bare=p.flat and abs(s.rot) < 1); style.front(p, s.wind * 1.6)
    done(p)


def at(p, s):
    p.push(s.neck[0], s.neck[1], s.head, SIZE); p.push(-6, -482); p.old = p.lw; p.lw = .8 / SIZE if p.flat else p.lw


def done(p):
    p.lw = p.old; p.pop(); p.pop()
