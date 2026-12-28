"""Portraits: head and shoulders in ink, drawn from the same vector heads and outfits as the sprites.
    python3 tools/art/portraits.py            packs assets/portraits.png and portraits_large.png with their .json (bake.py does this too)

One byte a pixel, the same as the sheet, so one drawing serves every colour of hair, skin and cloth. A portrait is a stack
of layers, back to front:
    cape_N, back_<head>, neck_m or neck_w, body_*, gear_N, head_<head>, face_<head>_<expression>, mark_*, hair_<head>, brow_<head>_<expression>
Clothes, armour, capes and hair are the sprite's own drawing functions painted larger, so a portrait cannot drift from its sprite.
Only the face is drawn again, because eyes, brows and mouth are set by hand on the sprite and need real shapes here.
The inking happens here too: shadow on cloth and hair is solid black, its edge is hatched on clothes, and faces stay clean.
The large atlas has three times the detail of the small one. The game takes whichever is nearer to the size on screen."""
import json, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
import skia
from PIL import Image, ImageFilter

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
import rig, heads                                                        # noqa: E402
from pen import Pen                                                      # noqa: E402
from mats import RAMPS, RAMP_OF, STEP_OF                                 # noqa: E402
from parts import M, INK                                                 # noqa: E402
from pix import ID, _exact, _lut                                       # noqa: E402
from cast import PARTS                                                   # noqa: E402

CELL_W, CELL_H = 156, 200
U = 5.3                              # head units in one portrait pixel; the sheet has 21
X0, Y0 = -405.0, -262.0              # head units at the top left corner of the cell
WIDTH, LIMIT, GAP = 2048, 4096, 3
LINE = 1.7                           # how heavy the pen is
EXPRESSIONS = ['neutral', 'happy', 'angry', 'sad', 'afraid', 'exhausted', 'hurt', 'determined']
S = M.skin
WHITE, DIM = M.steel[4], M.steel[3]
MOUTH_DARK, BLOOD = '4a0a14', '8a1420'


FINE = 6                             # drawn this many times larger than the small cell, then reduced
LARGE = 3
SKIN = list(RAMPS).index('skin')


def raw(draw, lw):
    """draw(pen) works in head units. Gives palette numbers, -1 where nothing is."""
    w, h = CELL_W * FINE, CELL_H * FINE
    p = Pen(CELL_W * U, CELL_H * U, FINE / U); p.flat = True
    p.c.translate(-X0, -Y0); p.lw = lw; draw(p)
    im = p.image().toarray(colorType=skia.kRGBA_8888_ColorType)[:h, :w]
    k = im[..., 0].astype(np.int32) << 16 | im[..., 1].astype(np.int32) << 8 | im[..., 2]
    u, inv = np.unique(k, return_inverse=True)
    t = np.array([_exact.get(int(c), _lut[(int(c) >> 19 & 31) << 10 | (int(c) >> 11 & 31) << 5 | (int(c) >> 3 & 31)]) for c in u])
    return np.where(im[..., 3] > 127, t[inv].reshape(k.shape), -1).astype(np.int16)


def blur(m, r):
    return np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255


def tapered(a):
    """Shoulders and capes run past the left of the cell. They end in a drawn, leaning edge there instead of a straight cut."""
    Y, X = np.mgrid[0:a.shape[0], 0:a.shape[1]] / FINE
    edge = 5 + 5 * np.clip((Y - 125) / 75, 0, 1) ** 2 + 1.1 * np.sin(Y * .55) + .7 * np.sin(Y * 1.7 + 1)
    return np.where(X < edge, -1, a)


def inked(a, hatched=False):
    """Shadow becomes solid black, small gaps in it close, and a pen line runs round the whole layer."""
    k = FINE / U / 2.4                                                     # the brush sizes below were set at 2.4 pixels a unit
    m = a >= 0; q = np.maximum(a, 0); step = STEP_OF[q]; skin = RAMP_OF[q] == SKIN
    dark = m & ((q == 0) | (step == 0) | ((step <= 1) & ~skin))
    black = dark | ((blur(dark, 13 * k) > .52) & m & ~skin)
    if hatched:
        Y, X = np.mgrid[0:a.shape[0], 0:a.shape[1]]
        near = blur(dark & ~skin, 16 * k)
        black |= m & ~skin & (near > .10) & ((X + Y * 1.25) % (44 * k) < 15 * k * np.clip(near * 2.2, 0, 1))
        black |= m & ~skin & (step < 4) & (X - Y * .35 > 1330 * k)         # the side away from the light
    out = np.where(black, 0, a)
    return np.where((blur(m, 7.2 * k) > .10) & ~m, 0, out)


def reduce(a, by):
    """The commonest number in each block; ink wins from a third on, so thin lines survive."""
    h, w = a.shape[0] // by, a.shape[1] // by
    b = a[:h * by, :w * by].reshape(h, by, w, by).swapaxes(1, 2).reshape(h, w, -1)
    best = np.full((h, w), -1, np.int16); most = (b < 0).sum(-1) * 1.0
    for v in np.unique(a[a >= 0]):
        n = (b == v).sum(-1) * (1.5 if v == 0 else 1.0)
        best = np.where(n > most, v, best); most = np.maximum(most, n)
    return best


def standing(build):
    s = rig.pose('idle', 0, False, build)
    s.head = 0.0; s.lean = 0.0
    return s


def curls(p, w):
    """Curly hair for a portrait: one mass with a ragged edge, then hooked strands of shadow and light inside it."""
    import math
    from sets.hair import Curly
    H = M.hair
    rim = [(x - w * .15, y, r) for x, y, r in Curly.RIM]
    import skia
    from pen import curve
    mass = curve([(120, 140), (92, 82), (40, 56), (-30, 60), (-84, 100), (-100, 190), (-130, 250), (-170, 200), (-160, 80), (-90, -40), (20, -90), (110, -40), (160, 60)])
    for i, (x, y, r) in enumerate(rim):
        q = skia.Path(); q.addCircle(float(x), float(y), float(r * (.86 + .22 * ((i * 5) % 7) / 6)))
        mass = skia.Op(mass, q, skia.PathOp.kUnion_PathOp)
    face_hole = skia.Path(); face_hole.addOval(skia.Rect.MakeLTRB(-84, 62, 150, 330))
    mass = skia.Op(mass, face_hole, skia.PathOp.kDifference_PathOp)
    p.part(mass, H[2], shadow=H[1], line=0, shade=[[(60, -260), (280, 0), (280, 260), (90, 160), (120, 30)], [(-280, 200), (-160, 140), (-90, 150), (-90, 290), (-280, 300)]])
    for i, (x, y, r) in enumerate(rim):                                    # an open hook on each, never a closed ring
        x -= w * .0
        p.stroke([(x - r * .8, y + r * .1), (x - r * .4, y + r * .75), (x + r * .35, y + r * .7), (x + r * .75, y + r * .15)], 8, H[0], taper=(.1, .1))
    spots = [(-150, 170), (-160, 90), (-140, 10), (-96, -50), (-30, -90), (44, -86), (110, -44), (140, 30), (-104, 110), (-100, 40), (-52, -10), (6, -42), (70, -10), (100, 46), (-44, 46), (16, 20), (64, 46), (-150, 220), (128, 110)]
    for i, (x, y) in enumerate(spots):
        x -= w * .15; f = -1 if i % 3 == 1 else 1
        p.stroke([(x - 20 * f, y - 16), (x + 14 * f, y - 20), (x + 24 * f, y + 4), (x + 6 * f, y + 22), (x - 12 * f, y + 14)], 9, H[0] if i % 2 else H[1], taper=(.1, .1))
        if x < 50:
            p.stroke([(x - 26, y - 2), (x - 18, y - 24), (x + 4, y - 32)], 11, H[4] if x < -40 else H[3], taper=(.1, .1))


def clothes(name):
    """An outfit or a piece of armour, exactly as the sheet draws it, moved so that its neck meets the head."""
    fn, build, _ = PARTS[name]
    s = standing(build)

    def d(p):
        k = 1 / heads.SIZE
        p.c.save(); p.c.translate(6, 448); p.c.scale(k, k); p.c.translate(-s.neck[0], -s.neck[1])
        fn(p, s); p.c.restore()
    return d


# ---------------------------------------------------------------- the head without a face
def contour(woman, look):
    out = []
    shape = look['shape'] or ('fine' if woman else 'firm')
    for x, y in heads.contour(woman, look):
        low = max(0.0, min(1.0, (y - 225) / 100))
        if shape == 'square':
            x = 30 + (x - 30) * (1 + .15 * low); y -= 12 * max(0.0, (y - 340) / 50)
        elif shape == 'point':
            x = 30 + (x - 30) * (1 - .12 * low); y += 14 * max(0.0, (y - 340) / 50)
        elif shape == 'round':
            x = 30 + (x - 30) * (1 + .12 * max(0.0, 1 - abs(y - 280) / 90)); y -= 14 * max(0.0, (y - 320) / 70)
        elif shape == 'long':
            y += 30 * max(0.0, (y - 280) / 110)
        out.append((x, y))
    return out


def neck(p, woman):
    k = 14 if woman else 0
    p.part([(-52 + k, 250, 1), (-48 + k, 372), (-58 + k, 450), (-100, 560, 1), (108, 560, 1), (70 - k, 446), (60 - k, 340, 1)], S[2], shadow=S[1], line=2.4, line_col=S[0],
           shade=[[(-70, 290), (-20, 384), (34, 418), (70, 372), (90, 330), (80, 460), (40, 500), (-4, 446), (-40, 408)]], light=[[(-42 + k, 388), (-30 + k, 420), (-40 + k, 468), (-52 + k, 470), (-44 + k, 424)]], lit=S[3])


def head(p, style, look):
    woman = style.woman; F = contour(woman, look); c = look['chin']
    p.part([(-98, 184), (-120, 178), (-132, 208), (-122, 254), (-102, 272), (-88, 246)], S[2], shadow=S[1], line=2.4, line_col=S[0],
           shade=[[(-116, 196), (-120, 216), (-112, 248), (-96, 254), (-106, 232), (-96, 212), (-100, 198)]])
    g, h = dict(straight=(0, 0), broad=(8, -2), long=(1, 8), small=(-4, -8), hook=(5, 4))[look['nose']]
    top = [(-130, -20), (140, -20), (140, 120), (108, 158), (74, 134), (44, 158), (6, 134), (-52, 130), (-84, 160), (-116, 150)] if not look['bald'] else [(90, -20), (140, -20), (140, 200), (100, 180), (94, 90)]
    far = [(100, 196), (93, 232), (80, 290), (58, 342 + c * .5), (40, 372 + c), (70, 400 + c), (150, 400), (150, 190)]           # the side away from the light
    under = [(-120, 250), (-90, 270), (-62, 320), (-22, 356 + c * .5), (14, 372 + c), (44, 368 + c), (40, 420), (-140, 420)]
    nose = [(57, 214), (55, 244), (64 + g, 270 + h), (68 + g, 288 + h), (52, 296 + h), (38, 292 + h), (50, 284 + h), (50, 262 + h), (46, 236)]
    p.part(F, S[2], line=2.4, line_col=S[0], shadow=S[1], lit=S[3],
           shade=[top, far, under, nose, [(26, 356 + c * .6), (44, 352 + c * .6), (64, 356 + c * .6), (50, 366 + c * .6), (34, 365 + c * .6)]],
           light=[[(-78, 236), (-56, 248), (-34, 252), (-44, 270), (-66, 266)], [(40, 222), (48, 250), (54 + g * .5, 272 + h), (44 + g * .4, 272 + h), (40, 248)]])
    p.fill([(44 + g * .5, 270 + h), (54 + g * .5, 268 + h), (52 + g * .5, 276 + h)], S[4])                                         # the tip of the nose
    p.stroke([(36 - g, 290 + h), (42 - g * .5, 297 + h), (50, 296 + h)], 3.6, S[0], taper=(.4, .6))                              # nostril
    if look['nose'] in ('hook', 'long'):
        p.stroke([(52, 222), (62 + g, 250), (68 + g, 280 + h)], 3, S[0], taper=(.1, .5))
    if look['age']:
        p.stroke([(14 - g, 286), (0, 310), (-2, 336)], 3, S[0], taper=(.2, .1)); p.stroke([(78, 292), (84, 310), (82, 330)], 3, S[0], taper=(.2, .1))
    if look['age'] > 1:
        p.stroke([(-30, 126), (10, 122), (56, 128)], 3.4, S[0], taper=(.1, .1)); p.stroke([(-18, 100), (16, 98), (48, 102)], 3, S[0], taper=(.1, .1))
        p.stroke([(-74, 250), (-58, 258), (-44, 256)], 3, S[0], taper=(.1, .1))
    if look['beard'] == 'stubble':
        p.part([(-100, 252, 1), (-82, 300), (-48, 346), (0, 382 + c), (34, 390 + c), (58, 380 + c), (84, 338), (90, 300, 1), (66, 310), (46, 306), (14, 314), (-30, 318), (-72, 286)], S[1], line=0)
    if look['ring']:
        p.part([(-120, 262), (-108, 260), (-102, 276), (-112, 288), (-124, 278)], M.gold[3], line=2, line_col=M.gold[0])


# ---------------------------------------------------------------- the face, one drawing for each expression
# Each eye: upper lid from the outer corner to the inner, then the lower lid back. y is measured from the eye line.
EYE = dict(sharp=([(-42, -10), (-28, -18), (-6, -19), (18, -10), (34, 8)], [(16, 14), (-4, 15), (-24, 8)]),
           narrow=([(-44, -1), (-24, -11), (0, -12), (22, -8), (36, 4)], [(14, 9), (-8, 9), (-30, 7)]),
           open=([(-38, -2), (-28, -21), (-4, -26), (20, -18), (33, 3)], [(20, 17), (-4, 21), (-26, 14)]),
           soft=([(-40, 6), (-30, -15), (-6, -21), (18, -15), (34, 1)], [(18, 14), (-6, 17), (-28, 13)]),
           lash=([(-42, -10), (-28, -22), (-4, -24), (20, -16), (34, 5)], [(18, 16), (-4, 18), (-26, 11)]),
           tired=([(-40, 1), (-26, -9), (-2, -11), (20, -8), (34, 4)], [(14, 13), (-6, 15), (-28, 10)]))
# How far the lids close (1 as drawn), slant of the upper lid (+ pulls the inner corner down), where the iris looks, its size
EXPRESS = dict(neutral=(1.0, 0, 0, 1.0), happy=(.82, -2, -1, 1.0), angry=(.80, 9, 0, .92), sad=(.84, -8, 6, 1.0), afraid=(1.34, -3, -1, .62),
               exhausted=(.56, -3, 4, .96), hurt=(.62, 7, 2, .9), determined=(.80, 9, -1, 1.02))
# Brows: whole brow raised (+ is down), inner end (+ down), outer end (+ down)
BROW_MOVE = dict(neutral=(0, 0, 0), happy=(-9, -4, 2), angry=(4, 24, -10), sad=(-4, -24, 10), afraid=(-22, -16, 2), exhausted=(8, -6, 10), hurt=(2, 16, -8), determined=(9, 22, -8))
BROW_SHAPE = dict(stern=([(-92, 160), (-60, 150), (-22, 164), (8, 178)], 15), flat=([(-92, 166), (-56, 162), (-20, 166), (8, 170)], 15), heavy=([(-96, 166), (-62, 154), (-22, 164), (14, 178)], 23),
                  high=([(-90, 152), (-62, 132), (-24, 138), (6, 160)], 10), soft=([(-88, 162), (-58, 148), (-24, 148), (6, 156)], 11), tired=([(-90, 176), (-58, 158), (-22, 156), (8, 160)], 14))


def one_eye(p, cx, cy, sx, m, look, expr, woman, iris_ramp):
    """m: 1 for the near eye, -1 mirrors the outline for the far one."""
    top, bot = EYE[look['eye']]; open_, slant, gaze, ik = EXPRESS[expr]
    shape = lambda x, y: (cx + x * m * sx, cy + y)
    T = [shape(x, y * (open_ if y < 0 else 1) + slant * (x + 4) / 40) for x, y in top]
    B = [shape(x, y * min(1.15, open_) - (7 if expr == 'happy' else 0)) for x, y in bot]
    inside = [(*T[0], 1)] + T[1:-1] + [(*T[-1], 1)] + B
    p.fill(inside, WHITE)
    from pen import curve
    c = p.c; c.save(); c.clipPath(curve(inside), doAntiAlias=False)
    I = M.__getattr__(iris_ramp)
    ix, iy = cx + (5 if m > 0 else -1), cy - 2 + gaze
    r = 15.5 * ik * (1 if look['eye'] != 'narrow' else .92)
    k = 1 if iris_ramp != 'under' else 0
    c.drawCircle(ix, iy, r + 2.6, p.paint(INK)); c.drawCircle(ix, iy, r, p.paint(I[1 + k])); c.drawCircle(ix, iy + r * .38, r * .68, p.paint(I[2 + k]))
    c.drawCircle(ix, iy - 1, r * .42, p.paint(INK))
    p.fill([(ix - r - 6, iy - r - 6), (ix + r + 6, iy - r - 6), (ix + r + 6, iy - r * .62), (ix - r - 6, iy - r * .62)], INK)        # the lid's shadow on the eye
    if expr != 'exhausted':
        c.drawRect(*_rect(ix - r * .62, iy - r * .46, 10.6 if expr != 'afraid' else 7, 10.6), p.paint(WHITE))
    if expr in ('determined', 'happy', 'neutral') and ik > .8:
        c.drawRect(*_rect(ix + r * .34, iy + r * .34, 5.4, 5.4), p.paint(I[4]))
    c.restore()
    lid = 12.5 if woman else 11
    flick = [shape(-52, T_y(top, open_, slant) - 6)] if woman or look['eye'] == 'lash' else []
    p.stroke(flick + T, lid, INK, taper=(.3, .35), peak=.35)
    if look['eye'] == 'lash' or (woman and look['eye'] == 'open'):
        p.stroke([shape(-34, T_y(top, open_, slant) - 6), shape(-48, T_y(top, open_, slant) - 18)], 6, INK, taper=(1, .1))
    p.stroke([T[0], B[-1], B[-2]], 5.6, S[0], taper=(.8, .2))                                  # outer half of the lower lid only
    crease = [(x, y - (13 if look['eye'] in ('tired', 'narrow') else 11)) for x, y in T[1:-1]]
    p.stroke(crease, 4.2, S[0] if look['eye'] == 'tired' else S[1], taper=(.3, .3))


def T_y(top, open_, slant):
    x, y = top[0]
    return y * (open_ if y < 0 else 1) + slant * (x + 4) / 40


def _rect(x, y, w, h):
    import skia
    return (skia.Rect.MakeXYWH(float(x), float(y), float(w), float(h)),)


def eyes(p, look, expr, woman):
    ramp = look['iris']
    y = 214
    if expr == 'hurt':                                  # the near eye is screwed shut, the far one only half open
        p.stroke([(-70, 202), (-44, 212), (-14, 217)], 11, INK, taper=(.3, .7)); p.stroke([(-70, 232), (-44, 222), (-14, 219)], 8, INK, taper=(.2, .8))
        p.stroke([(-74, 216), (-56, 217)], 5, S[0], taper=(.2, 1))
    elif expr != 'happy':
        one_eye(p, -34, y, 1.0, 1, look, expr, woman, ramp)
    if expr == 'happy':
        for x, k in ((-34, 1.0), (80, .68)):
            p.stroke([(x - 40 * k, y + 8), (x - 16 * k, y - 8), (x + 8 * k, y - 9), (x + 33 * k, y + 5)], 10.5 if woman else 9.5, INK, taper=(.35, .35))
            if woman:
                p.stroke([(x - 36 * k * (1 if x < 0 else -1), y + 5), (x - 50 * k * (1 if x < 0 else -1), y)], 5.6, INK, taper=(1, .1))
    else:
        one_eye(p, 80, y - 2, .70, -1, look, expr, woman, ramp)
    if expr == 'exhausted':
        for x, w in ((-34, 34), (80, 23)):
            p.fill([(x - w, 232), (x, 242), (x + w, 232), (x + w * .6, 250), (x, 256), (x - w * .6, 250)], S[1])
            p.stroke([(x - w * .8, 250), (x, 258), (x + w * .8, 250)], 3.6, S[0], taper=(.2, .2))


def brows(p, look, expr):
    pts, w = BROW_SHAPE[look['brow']]; up, inner, outer = BROW_MOVE[expr]
    ink = M.hair[0]
    move = lambda x, t: outer * (1 - t) + inner * t + up
    near = [(x, y + move(x, i / 3) * (1 if i != 1 else .9)) for i, (x, y) in enumerate(pts)]
    far = [(96 - x * .60 - 2 if False else 46 + (8 - x) * .66, y - 2 + move(x, i / 3)) for i, (x, y) in enumerate(pts)]
    p.stroke(near, w, ink, taper=(.15, .6), peak=.6)
    p.stroke(far, w * .82, ink, taper=(.15, .6), peak=.6)
    if expr in ('angry', 'determined') or (look['brow'] == 'heavy' and expr == 'neutral'):
        p.stroke([(26, 172), (30, 196)], 4, S[0], taper=(.6, .2))
        if expr == 'angry':
            p.stroke([(40, 170), (38, 192)], 3.6, S[0], taper=(.6, .2))


def mouth(p, look, expr, woman):
    c = look['chin'] * .4
    y = 332 + c
    wide = dict(wide=1.22, small=.72, full=.92, line=1.0, corner=1.0, smile=1.08)[look['mouth']]
    X = lambda x: 40 + (x - 40) * wide
    pts = lambda q: [(X(a), y + b, *r) for a, b, *r in q]
    full = look['mouth'] == 'full' or woman
    if expr == 'neutral':
        curl = dict(corner=[0, 0, 1, 0, -9], smile=[-7, 0, 2, 0, -7]).get(look['mouth'], [1, 0, 3, 0, 1])
        p.stroke(pts([(4, curl[0]), (22, curl[1]), (40, curl[2]), (58, curl[3]), (76, curl[4])]), 6.4, S[0], taper=(.35, .25))
        if full:
            p.fill(pts([(16, 6), (40, 8), (64, 5), (55, 18), (40, 21), (27, 18)]), S[1])
            p.fill(pts([(28, 9), (42, 9), (40, 13), (30, 13)]), S[3])
        else:
            p.stroke(pts([(24, 17), (40, 20), (56, 17)]), 4.4, S[1], taper=(.3, .3))
    elif expr == 'happy':
        p.part(pts([(0, -7, 1), (22, 0), (40, 1), (60, -1), (80, -10, 1), (66, 18), (44, 27), (20, 19)]), MOUTH_DARK, line=2.6, line_col=S[0])
        p.fill(pts([(10, -2), (40, 2), (70, -4), (64, 8), (40, 11), (18, 8)]), WHITE)
        p.stroke(pts([(-2, -10), (2, -4)]), 4.4, S[0]); p.stroke(pts([(82, -13), (78, -7)]), 4.4, S[0])
    elif expr == 'angry':
        p.part(pts([(6, -4, 1), (40, -10), (74, -6, 1), (70, 20, 1), (40, 24), (10, 22, 1)]), MOUTH_DARK, line=2.6, line_col=S[0])
        p.fill(pts([(10, -3), (40, -8), (70, -5), (68, 4), (40, 3), (12, 5)]), WHITE); p.fill(pts([(13, 20), (40, 17), (67, 18), (66, 12), (40, 11), (14, 14)]), DIM)
    elif expr == 'sad':
        p.stroke(pts([(8, 17), (24, 2), (42, -2), (60, 3), (72, 18)]), 7.2, S[0], taper=(.3, .3))
        p.stroke(pts([(22, 17), (40, 14), (56, 18)]), 4.6, S[1], taper=(.3, .3))
    elif expr == 'afraid':
        p.part(pts([(18, 2), (30, -8), (50, -8), (62, 3), (52, 24), (34, 26)]), MOUTH_DARK, line=2.6, line_col=S[0])
        p.fill(pts([(27, -4), (53, -4), (51, 2), (30, 2)]), WHITE)
    elif expr == 'exhausted':
        p.part(pts([(18, 2), (38, -2), (60, 1), (52, 14), (36, 15), (24, 11)]), MOUTH_DARK, line=2.4, line_col=S[0])
        p.stroke(pts([(26, 24), (42, 26), (54, 23)]), 4.4, S[1], taper=(.3, .3))
    elif expr == 'hurt':
        p.part(pts([(6, 6, 1), (24, -8), (46, -3), (72, -9, 1), (68, 14), (46, 20), (26, 14), (12, 18, 1)]), MOUTH_DARK, line=2.6, line_col=S[0])
        p.fill(pts([(12, 3), (26, -4), (46, 0), (68, -5), (66, 9), (46, 13), (26, 7), (15, 12)]), WHITE)
        p.stroke(pts([(12, 7), (26, 1), (46, 6), (68, 0)]), 3.4, S[1])
    else:  # determined
        p.stroke(pts([(6, 3), (22, -1), (42, 1), (58, -1), (72, -4)]), 7.4, S[0], taper=(.6, .5))
        p.stroke(pts([(72, -4), (78, 2)]), 4.4, S[0]); p.stroke(pts([(24, 14), (42, 17), (58, 13)]), 4.8, S[1], taper=(.3, .3))


def face(p, style, look, expr):
    woman = style.woman; p.lw = 1.0
    if expr == 'afraid':                                                   # the colour leaves the face
        for x in (-78, -64, -50, -36):
            p.stroke([(x, 246), (x - 7, 270)], 4.2, S[0], taper=(.3, .3))
    if expr == 'happy':
        for x in (-72, -58, -44):
            p.stroke([(x, 252), (x - 8, 265)], 4, BLOOD if woman else S[1], taper=(.3, .3))
    if expr == 'angry':
        p.fill([(-86, 244), (-40, 248), (-44, 258), (-80, 256)], S[1])
    eyes(p, look, expr, woman); mouth(p, look, expr, woman)
    if expr == 'sad':                                                      # one tear, and the eye that lets it go
        p.part([(-48, 236, 1), (-40, 254), (-39, 266), (-46, 274), (-55, 267), (-54, 254)], M.steel[4], shade=[[(-46, 230), (-30, 230), (-30, 290), (-46, 290)]], shadow=M.steel[3], line=1.6, line_col=M.steel[1])
        p.stroke([(-62, 232), (-44, 236), (-22, 232)], 4.6, M.steel[4], taper=(.3, .3))
    if expr == 'determined':                                               # the brow ridge throws a hard shadow
        p.fill([(-86, 186), (-40, 178), (8, 190), (4, 196), (-40, 190), (-84, 194)], S[1])
    if expr in ('afraid', 'exhausted'):                                    # sweat
        for x, y in ((-92, 150),) if expr == 'exhausted' else ((-94, 160), (102, 196)):
            p.part([(x, y - 22, 1), (x + 10, y - 2), (x + 8, y + 12), (x - 2, y + 17), (x - 10, y + 9), (x - 8, y - 4)], M.steel[4], shade=[[(x + 2, y - 30), (x + 20, y - 30), (x + 20, y + 30), (x + 2, y + 30)]], shadow=M.steel[3], line=2.2, line_col=M.steel[1])
    if expr == 'hurt':
        p.stroke([(-84, 250), (-62, 268), (-50, 284)], 6, BLOOD, taper=(.2, .4)); p.stroke([(-60, 270), (-58, 296), (-61, 318)], 5, BLOOD, taper=(.8, .2))
        p.stroke([(30, 118), (20, 146), (22, 170)], 6, BLOOD, taper=(.3, .6))
    scar = look['scar']
    if scar == 'cheek':
        p.stroke([(-60, 246), (-48, 274), (-30, 298)], 5.6, S[0], taper=(.2, .2)); p.stroke([(-54, 244), (-42, 270), (-25, 294)], 3.4, S[4], taper=(.2, .2))
    elif scar == 'brow':
        p.stroke([(-70, 128), (-62, 160), (-54, 190)], 6.4, S[4], taper=(.2, .2)); p.stroke([(-64, 134), (-58, 160), (-52, 186)], 3, S[0], taper=(.2, .2)); p.stroke([(-50, 242), (-44, 268)], 4.6, S[0], taper=(.6, .1))
    elif scar == 'lip':
        p.stroke([(58, 312), (66, 332), (62, 356)], 4.6, S[0], taper=(.2, .2))
    if look['beard'] in ('full', 'goatee'):
        heads.beard(p, look['beard'], look['chin'])
        if expr in ('angry', 'happy', 'hurt', 'afraid') and look['beard'] == 'full':
            p.part([(14, 332), (30, 326), (52, 327), (66, 331), (54, 346), (30, 347)], MOUTH_DARK, line=2.2, line_col=M.hair[0])
            p.fill([(20, 331), (40, 327), (60, 331), (58, 336), (24, 336)], WHITE)


# ---------------------------------------------------------------- packing
def jobs():
    """What to draw: (kind, name of the head or part)."""
    from sets import hair as wardrobe
    out = [('neck', 'm'), ('neck', 'w')] + [('head', n) for n in heads.STYLES] + [('mark', n) for n in wardrobe.MARKS]
    for name in PARTS:
        plain = name[:-5] if name.endswith('_slim') else name
        if (plain.startswith('body_') and 'goblin' not in plain and plain != 'body_chief') or plain.startswith(('gear_', 'cape_')):
            out.append(('worn', name))
    return out


def drawn(job):
    """name -> palette numbers at full size, for one job."""
    from sets import hair as wardrobe
    kind, name = job
    if kind == 'neck':
        return {'neck_' + name: inked(raw(lambda p: neck(p, name == 'w'), LINE))}
    if kind == 'worn':
        return {name: inked(tapered(raw(clothes(name), LINE * .4)), True)}
    if kind == 'mark':
        return {'mark_' + name: raw(wardrobe.MARKS[name].big, 1.0)}
    style = heads.STYLES[name]; look = heads.look_of(style); out = {}
    wind = standing(rig.WOMAN if style.woman else rig.MAN).wind * 1.6
    if hasattr(style, 'behind'):
        out['back_' + name] = inked(raw(lambda p: style.behind(p, wind), LINE))
    out['head_' + name] = inked(raw(lambda p: head(p, style, look), LINE))
    hair = raw(lambda p: curls(p, wind) if name == 'curly' else style.front(p, wind), LINE)
    out['hair_' + name] = inked(hair)
    for e in EXPRESSIONS:
        out['face_%s_%s' % (name, e)] = raw(lambda p: face(p, style, look, e), 1.0)
        brow = raw(lambda p: brows(p, look, e), 1.0)
        brow[(hair >= 0) & ((hair < ID['hair0']) | (hair > ID['hair4']))] = -1
        out['brow_%s_%s' % (name, e)] = brow
    return out


def both(job):
    return {k: (reduce(a, FINE), reduce(a, FINE // LARGE)) for k, a in drawn(job).items()}


def pack(layers, file, width, scale):
    trimmed = {}
    for k, a in layers.items():
        ys, xs = np.nonzero(a >= 0)
        if len(ys):
            trimmed[k] = (int(xs.min()), int(ys.min()), (a[ys.min():ys.max() + 1, xs.min():xs.max() + 1] + 1).astype(np.uint8))
    x, y, shelf, where = 2, 2, 0, {}
    for k in sorted(trimmed, key=lambda k: (-trimmed[k][2].shape[0], -trimmed[k][2].shape[1], k)):
        h, w = trimmed[k][2].shape
        if x + w + GAP > width:
            x, y, shelf = 2, y + shelf + GAP, 0
        where[k] = (x, y); x += w + GAP; shelf = max(shelf, h)
    height = (y + shelf + 4) // 4 * 4
    assert max(width, height) <= LIMIT, '%s is too large: %d x %d' % (file, width, height)
    img = np.zeros((height, width), np.uint8); parts = {}
    for k, (l, t, px) in trimmed.items():
        x, y = where[k]; h, w = px.shape
        img[y:y + h, x:x + w] = px; parts[k] = [x, y, w, h, l, t]
    out = HERE.parent.parent / 'assets'
    Image.fromarray(img).save(out / (file + '.png'), optimize=True)
    (out / (file + '.json')).write_text(json.dumps({'cell': [CELL_W * scale, CELL_H * scale], 'scale': scale, 'expressions': EXPRESSIONS, 'parts': parts}, separators=(',', ':')))
    print(file, img.shape, len(parts), 'layers')


def bake():
    small, large = {}, {}
    with ProcessPoolExecutor(3) as pool:
        for done in pool.map(both, jobs()):
            for k, (s, l) in done.items():
                small[k] = s; large[k] = l
    pack(small, 'portraits', WIDTH, 1); pack(large, 'portraits_large', LIMIT, LARGE)


if __name__ == '__main__':
    bake()
