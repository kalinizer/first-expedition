#!/usr/bin/env python3
"""Large faces for cards and dialogues.   python3 tools/art/portraits.py          bakes assets/portraits.png and .json
                                          python3 tools/art/portraits.py look out.png    shows twelve people

The same heads as on the figures (heads.py, sets/hair.py), drawn four times as large, with eyes and mouth set by hand for this size.
One byte a pixel, as in sprites.png. A portrait is a stack of layers, all on the same 128 by 157 canvas, from the bottom up:
  back_<style>                 hair behind the shoulders
  bust_<family>[_slim]         neck, shoulders and chest: cloth, coat, robe, leather, mail, plate
  head_<style>_<mood>          calm, worried, hurt
  mark_<kind>[_slim]           the same six marks as on the figures
  wound_head[_slim], wound_face[_slim], wound_arm[_slim]     bandages"""
import json, sys, math
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
import cast, heads, parts                                                              # noqa: E402
from heads import look_of, BLOOD                                                       # noqa: E402
from parts import M, INK, tone, panel                                                  # noqa: E402
from pix import paint, clean, edge, over, ID, NAMES                                    # noqa: E402

W, H = 128, 157
U = 700 / W                       # head units in one pixel; on the figures it is 21
OX, OY = 322, 146                 # where the head's own zero lies on the canvas
MOODS = ('calm', 'worried', 'hurt')
FAMILIES = ('cloth', 'coat', 'robe', 'leather', 'mail', 'plate')
OUTFIT = dict(tunic='cloth', vest='leather', apron='cloth', rags='cloth', dress='robe', coat='coat', robe='robe', leather='leather', mail='mail', plate='plate')
S = M.skin


def layer(draw, passes=1):
    def d(p):
        p.push(OX, OY); draw(p); p.pop()
    return edge(clean(paint(d, W, H + 6, U, 2.3, ink_at=.42), passes))[:H]            # a little is drawn below, so the cut has no outline


# ---------------------------------------------------------------- faces, set by hand
# k ink, K B b the eye from dark to light, w white, v white in shade, 1 3 4 6 5 skin from dark to light, r gore, d blood, '.' leaves the drawing
NEAR = dict(
    sharp=['.....1111111...', '..kkkkkkkkk....', '.kkkKKkkKkkkk..', 'k..vwKkkBwwkk1.', '....wKBbBww1...', '....34bbb33....', '.....33333.....'],
    narrow=['...111111111...', '..kkkkkkkkkkk..', '.kkvKkkKvwwkkk.', 'k...wKBbBww1...', '....3444433....', '.....33333.....', '...............'],
    open=['....11111111...', '..kkkkkkkkkk...', '.kkvwKKKKwwkkk.', '.k.wwKkkBwwk...', '...vwKBbBww1...', '....4wbbw44....', '.....33333.....'],
    soft=['...11111111....', 'k.kkkkkkkkkk...', '.kkkKKkkKkkkk..', '.kkvwKkkBwwkk..', '...wwKBbBww1...', '....4wbbbw4....', '......333......'],
    tired=['...1111111.....', '....kkkkkkkk...', '..kkkkkkkkkkkk.', '.k.vwKkkBww1...', '....4KBbB44....', '..1..33333..1..', '...111...111...'],
    shut=['...............', '....33333333...', '...3.......33..', '.k..........kk.', '..kkk....kkkk..', '....kkkkkk..1..', '...3..33..33...'])
FAR = dict(
    sharp=['..111111..', '...kkkkkk.', '..kkKKkKkk', '.kwwKkkBwk', '..wwKBbBw.', '...4bbb4..', '....333...'],
    narrow=['.11111111.', '.kkkkkkkk.', '.kwKkkKvkk', '..wKBbBw..', '...4444...', '...3333...', '..........'],
    open=['..111111..', '..kkkkkkk.', '.kwKKKKwkk', '..wKkkBww.', '..wKBbBw..', '...4bb4...', '...3333...'],
    soft=['..111111..', '..kkkkkk.k', '.kkKKkKkk.', '.kwKkkBwk.', '..wKBbBw..', '...4bb4...', '....333...'],
    tired=['..11111...', '..kkkkkk..', '.kkkkkkkk.', '..wKkkBw..', '..4KBbB4..', '.1.3333...', '..11.11...'])
MOUTHS = dict(
    line=['.111111111111.', '1.....3......1', '..............', '....333333....', '..............'],
    wide=['1111111111111.', '1.............', '...3333333....', '..............', '..............'],
    full=['...333.333....', '.111111111111.', '...3433443....', '....333333....', '......55......'],
    corner=['........11111.', '.11111111.....', '1.............', '....333333....', '..............'],
    worried=['...111111111..', '..1rrrrrrrr1..', '.11vvvvvvr1...', '1..1111111..1.', '.....333......'],
    hurt=['.1111111111111', '1rwwvwwvwwvr1.', '1rwwvwwvwwr1..', '.11111111111..', '....33333.....'])
NOTE = {'k': 'ink', '1': 'skin0', '3': 'skin1', '4': 'skin2', '6': 'skin3', '5': 'skin4', 'w': 'steel4', 'v': 'steel3', 'r': 'gore', 'd': 'blood'}
IRIS = dict(glow='012', lea='134', gold='013', steel='012')


def put(a, rows, x, y, cx, cy, key):
    px, py = int((OX + x) / U) - cx, int((OY + y) / U) - cy
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != '.':
                a[py + j, px + i] = ID[key[ch]]


def set_face(a, look, mood, woman):
    r, n = look['iris'], IRIS[look['iris']]
    key = dict(NOTE, K=r + n[0], B=r + n[1], b=r + n[2])
    near, far = NEAR[look['eye']], FAR[look['eye']]
    if mood == 'worried':                                       # the lid lifts off the iris
        near = near[:2] + ['.kkwwKKKKwwkk..'] + near[3:]; far = far[:2] + ['.kkwKKKwkk'] + far[3:]
    if mood == 'hurt':
        near = NEAR['shut']
    put(a, near, -34 if not woman else -32, 212, 7, 3, key); put(a, far, 78 if not woman else 76, 210, 5, 3, key)
    m = MOUTHS[look['mouth'] if mood == 'calm' else mood]
    if look['beard'] == 'full':
        m = [v.replace('3', '.').replace('5', '.') for v in m]
    put(a, m, 43, 331 if not woman else 326, 7, 1, key)
    return a


def head(style, mood='calm'):
    look = look_of(style); w = style.woman

    def lower(p):
        heads.face(p, w, look=look, bare=True, big=True)
        if getattr(style, 'skin', False):
            style.front(p, 0)
        heads.brows(p, look['brow'], mood, M.hair[1], .74 if w else .8)
        if not w:
            p.stroke([(18, 196), (22, 208)], 2.4, S[1], taper=(.2, .2))
        if mood == 'worried':
            p.stroke([(26, 160), (22, 178)], 3, S[0], taper=(.2, .2)); p.stroke([(38, 162), (40, 176)], 2.6, S[0], taper=(.2, .2))
        if mood == 'hurt':
            p.stroke([(18, 172), (24, 190)], 3, S[0], taper=(.2, .2)); p.stroke([(40, 174), (38, 190)], 3, S[0], taper=(.2, .2))
            p.part([(-78, 252, 1), (-52, 264), (-30, 262, 1), (-34, 284), (-58, 290)], S[1], line=0)
    a = set_face(layer(lower), look, mood, w)
    if not getattr(style, 'skin', False):
        a = over(a, layer(lambda p: style.front(p, 6)))
    if mood == 'hurt':
        def blood(p):
            p.part([(-46, 150, 1), (-34, 156, 1), (-52, 170), (-70, 184), (-78, 212), (-74, 244), (-80, 288, 1), (-86, 246), (-90, 210), (-80, 178), (-62, 162)], BLOOD, line=0); p.part([(-62, 296, 1), (-54, 296, 1), (-56, 316, 1), (-62, 312, 1)], BLOOD, line=0)
            p.part([(70, 336, 1), (80, 336, 1), (78, 356), (72, 372, 1)], BLOOD, line=0)
        a = np.where(a >= 0, over(a, layer(blood, 0)), a)
    return a


def back(style):
    return layer(lambda p: style.behind(p, 6)) if hasattr(style, 'behind') else np.full((H, W), -1)


# ---------------------------------------------------------------- shoulders. The pit of the neck is at (6, 500); near shoulder left
OUTER = [(-106, 470, 1), (-160, 484), (-232, 502), (-284, 548), (-308, 630), (-316, 800, 1), (312, 800, 1), (298, 630), (268, 544), (218, 496), (160, 480), (112, 464, 1)]


def chest(p, ramp, neckline, far_step=0):
    """The big shape under every outfit: round shoulders, upper arms that run out of the picture. neckline: points from right to left."""
    d, c, l = tone(ramp)
    p.part(OUTER + neckline, c, shadow=d, lit=l, line=3, line_col=M.__getattr__(ramp)[0],
           shade=[[(150, 470), (320, 500), (320, 810), (90, 810), (132, 690), (118, 600), (176, 560), (196, 520)], [(-210, 604, 1), (-196, 660), (-206, 810, 1), (-168, 810, 1), (-160, 690), (-180, 640)],
                  [(-300, 690), (-262, 700), (-250, 810), (-320, 810)]],
           light=[[(-262, 580, 1), (-222, 536), (-150, 500, 1), (-196, 540), (-232, 588), (-250, 640, 1)]])
    p.stroke([(-206, 604), (-196, 660), (-204, 800)], 3, M.__getattr__(ramp)[0], taper=(.2, 1)); p.stroke([(206, 590), (204, 660), (210, 800)], 3, M.__getattr__(ramp)[0], taper=(.2, 1))


def throat(p):
    """Neck and the skin in the opening of a collar. Narrower than the jaw; the head's shadow falls across it."""
    p.part([(-46, 250, 1), (-44, 360), (-52, 426), (-88, 470), (-190, 506, 1), (-90, 640), (10, 800, 1), (110, 640), (206, 500, 1), (100, 462), (66, 420), (56, 340), (54, 250, 1)], S[2], shadow=S[1], lit=S[3], line=3, line_col=S[0],
           shade=[[(-60, 240), (70, 240), (70, 400), (112, 456), (190, 500), (120, 640), (70, 640), (88, 540), (52, 500), (44, 452), (0, 424), (-34, 392), (-54, 366)]], light=[[(-60, 480, 1), (-30, 470), (-10, 500, 1), (-36, 500)]])
    p.stroke([(-36, 402), (-16, 452), (0, 498)], 3.4, S[1], taper=(.1, .3)); p.stroke([(-8, 508), (-44, 498), (-104, 502)], 3.4, S[0], taper=(.1, .1)); p.stroke([(22, 508), (56, 496), (116, 494)], 3.4, S[0], taper=(.1, .1))


def crease(p, ramp, *rows):
    for q in rows:
        p.part(q, M.__getattr__(ramp)[1], line=0)


def cloth(p):
    """A tunic with a laced slit over an undershirt."""
    C, L = M.cloth, M.lea
    throat(p)
    panel(p, [(-92, 478, 1), (-50, 560), (2, 660, 1), (16, 660, 1), (70, 560), (108, 470, 1), (128, 490, 1), (90, 600), (40, 800, 1), (-20, 800, 1), (-80, 600), (-116, 494, 1)], 'under', shade=[[(60, 470), (140, 470), (100, 640), (20, 800), (6, 700)]])
    chest(p, 'cloth', [(92, 560), (44, 640), (14, 716, 1), (-8, 720, 1), (-40, 640), (-86, 560)])
    crease(p, 'cloth', [(-150, 520, 1), (-120, 570), (-92, 640, 1), (-130, 584)], [(-190, 590, 1), (-140, 640), (-60, 672, 1), (-130, 660)], [(-180, 660, 1), (-120, 700), (-90, 810, 1), (-140, 720)], [(-262, 620, 1), (-236, 650), (-214, 660, 1), (-240, 664)])
    p.stroke([(-104, 474), (-84, 560), (-38, 640), (-6, 722)], 11, C[3], taper=(1, .7)); p.stroke([(110, 468), (92, 560), (46, 640), (16, 718)], 10, C[1], taper=(1, .7))
    for x0, y0, x1, y1 in ((-52, 620, 52, 634), (-34, 660, 34, 652), (-22, 690, 24, 694)):
        p.stroke([(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2 + 8), (x1, y1)], 5, L[3], taper=(1, 1))
    p.stroke([(-196, 516), (-226, 570), (-222, 604)], 4, C[3], taper=(.2, .2)); p.stroke([(180, 500), (214, 546), (212, 590)], 4, C[0], taper=(.2, .2))


def coat(p):
    """A long coat with a standing collar, gold edges and one steel shoulder."""
    C, G = M.cloth, M.gold
    p.part([(-92, 480, 1), (-104, 400), (-84, 380, 1), (-20, 420), (60, 410), (92, 376, 1), (112, 396), (110, 480, 1)], C[1], shade=[[(0, 380), (120, 370), (120, 490), (0, 490)]], shadow=C[0], line=3, line_col=C[0])
    throat(p)
    panel(p, [(-84, 540, 1), (-40, 560), (4, 620, 1), (52, 556), (98, 530, 1), (100, 800, 1), (-90, 800, 1)], 'under', shade=[[(20, 600), (110, 520), (110, 810), (30, 810)]], light=[[(-66, 580), (-30, 600), (-14, 660), (-50, 650)]])
    for y in (664, 704):
        p.stroke([(-24, y), (8, y + 10), (40, y - 2)], 7, G[2], taper=(.8, .8))
    chest(p, 'cloth', [(74, 560), (92, 650), (84, 800, 1), (-72, 800, 1), (-84, 650), (-66, 560)])
    p.part([(-108, 470, 1), (-116, 392), (-96, 372, 1), (-74, 420), (-60, 500), (-44, 560), (-66, 650, 1), (-128, 604, 1), (-110, 566, 1), (-152, 540, 1)], C[3], shadow=C[1], shade=[[(-90, 370), (-70, 420), (-40, 560), (-62, 660), (-80, 620), (-72, 560), (-88, 470)]], line=3, line_col=C[0])
    p.part([(112, 464, 1), (122, 390), (98, 368, 1), (80, 420), (70, 500), (60, 556), (84, 640, 1), (136, 594, 1), (120, 558, 1), (156, 528, 1)], C[2], shadow=C[1], shade=[[(110, 370), (130, 390), (124, 470), (166, 530), (124, 560), (140, 600), (90, 650), (104, 560), (94, 470)]], line=3, line_col=C[0])
    p.stroke([(-96, 374), (-72, 430), (-58, 500), (-42, 560), (-66, 648)], 7, G[2], taper=(1, 1)); p.stroke([(98, 370), (80, 426), (70, 500), (60, 556), (84, 638)], 6, G[1], taper=(1, 1))
    p.stroke([(-70, 650), (-84, 800)], 7, G[2], taper=(1, 1)); p.stroke([(88, 640), (92, 800)], 6, G[1], taper=(1, 1))
    shoulder(p, -240, 594, -18, 1.75)


def shoulder(p, x, y, rot, s, ramp='steel', plates=3, trim=None):
    """Overlapping plates on a shoulder, each with one lit patch."""
    r = M.__getattr__(ramp); p.push(x, y, rot, s, s)
    for k in range(plates - 1, -1, -1):
        yy = k * 24
        p.part([(-54 + k * 4, 28 + yy, 1), (-46 + k * 3, -8 + yy), (-20, -32 + yy), (12, -34 + yy), (44 - k * 3, -12 + yy), (54 - k * 4, 24 + yy, 1), (0, 14 + yy)], r[2], shadow=r[1], lit=r[4], line=2.2, line_col=r[0],
               shade=[[(16, -40 + yy), (60, -20 + yy), (60, 32 + yy), (28, 22 + yy), (28, -4 + yy)], [(-60, 18 + yy), (0, 4 + yy), (60, 14 + yy), (60, 40 + yy), (-60, 40 + yy)]],
               light=[[(-38, -4 + yy, 1), (-24, -20 + yy), (-8, -25 + yy, 1), (-16, -10 + yy), (-30, 6 + yy, 1)]] if k == 0 else [[(-44 + k * 4, 6 + yy, 1), (-30, 2 + yy, 1), (-30, 8 + yy, 1), (-44 + k * 4, 12 + yy, 1)]])
        if trim:
            p.stroke([(-54 + k * 4, 28 + yy), (0, 13 + yy), (54 - k * 4, 24 + yy)], 3.6, M.gold[2], taper=(1, 1))
    p.pop()


def robe(p):
    """A mantle over a fitted bodice, held by a clasp."""
    C, G = M.cloth, M.gold
    p.part([(-84, 490, 1), (-98, 404), (-70, 392, 1), (-20, 430), (60, 420), (82, 388, 1), (106, 398), (100, 490, 1)], C[1], shade=[[(0, 380), (120, 370), (120, 490), (0, 490)]], shadow=C[0], line=3, line_col=C[0])
    throat(p)
    panel(p, [(-110, 560, 1), (-60, 588), (-16, 584), (8, 604, 1), (36, 582), (76, 580), (120, 548, 1), (124, 800, 1), (-120, 800, 1)], 'under', shade=[[(10, 600), (60, 640), (130, 540), (130, 810), (50, 810), (20, 690)], [(-120, 690), (-60, 700), (0, 690), (0, 810), (-120, 810)]],
          light=[[(-86, 606), (-50, 612), (-36, 650), (-66, 668)]])
    p.stroke([(-108, 562), (-60, 588), (-16, 584), (8, 604), (36, 582), (76, 580), (120, 550)], 7, G[2], taper=(1, 1))
    chest(p, 'cloth', [(74, 560), (112, 640), (120, 800, 1), (-104, 800, 1), (-100, 640), (-62, 560)])
    crease(p, 'cloth', [(-178, 530, 1), (-150, 620), (-150, 800, 1), (-124, 800, 1), (-132, 620)], [(-262, 620, 1), (-240, 670), (-236, 800, 1), (-222, 800, 1), (-226, 670)])
    p.part([(-106, 472, 1), (-112, 400), (-92, 384, 1), (-72, 430), (-58, 500), (-40, 540, 1), (-66, 566), (-92, 548)], C[3], shadow=C[1], shade=[[(-88, 380), (-66, 430), (-36, 540), (-60, 560), (-78, 500)]], line=3, line_col=C[0])
    p.part([(112, 466, 1), (118, 396), (96, 380, 1), (80, 430), (68, 500), (52, 538, 1), (78, 560), (102, 540)], C[2], shadow=C[1], shade=[[(108, 380), (130, 390), (124, 470), (110, 550), (80, 564), (94, 480)]], line=3, line_col=C[0])
    p.stroke([(-92, 386), (-70, 430), (-56, 500), (-38, 540)], 6, G[2], taper=(1, 1)); p.stroke([(96, 382), (80, 430), (68, 500), (52, 538)], 6, G[1], taper=(1, 1))
    p.stroke([(-60, 562), (-98, 640), (-102, 800)], 9, G[2], taper=(1, 1)); p.stroke([(74, 562), (110, 640), (118, 800)], 7, G[1], taper=(1, 1))
    p.stroke([(-44, 546), (6, 572), (58, 544)], 6, G[3], taper=(1, 1))
    p.part([(6, 548, 1), (30, 574, 1), (6, 606, 1), (-18, 574, 1)], G[3], shade=[[(6, 540), (40, 574), (6, 616)]], shadow=G[1], line=2.4, line_col=G[0]); p.part([(6, 560, 1), (18, 575, 1), (6, 594, 1), (-6, 575, 1)], M.glow[2], light=[[(-4, 574, 1), (6, 562, 1), (6, 578, 1)]], lit=M.glow[4], line=0)


def leather(p):
    """Boiled leather over a shirt: straps, rivets, a hard collar."""
    L, G, T = M.lea, M.gold, M.steel
    throat(p); chest(p, 'under', [(80, 516), (46, 552), (14, 610, 1), (2, 610, 1), (-34, 556), (-76, 516)])
    p.stroke([(-104, 474), (-74, 518), (-34, 558), (2, 608)], 8, M.under[3], taper=(1, 1)); p.stroke([(110, 468), (80, 516), (46, 554), (14, 608)], 7, M.under[1], taper=(1, 1))
    crease(p, 'under', [(-262, 610, 1), (-240, 650), (-212, 664, 1), (-240, 670)], [(-280, 670, 1), (-250, 700), (-214, 700, 1), (-250, 716)])
    p.part([(-168, 494, 1), (-110, 476, 1), (-84, 540), (-34, 612), (8, 642, 1), (44, 612), (90, 540), (112, 470, 1), (166, 488, 1), (184, 580), (182, 800, 1), (-186, 800, 1), (-192, 590)], L[2], shadow=L[1], lit=L[3], line=3.2, line_col=L[0],
           shade=[[(60, 600), (120, 470), (200, 480), (200, 810), (40, 810), (52, 680)], [(-190, 690), (-90, 706), (10, 690), (10, 720), (-90, 810), (-200, 810)]], light=[[(-160, 520, 1), (-128, 500), (-112, 530, 1), (-124, 600), (-140, 640, 1), (-150, 580)]])
    p.stroke([(8, 644), (4, 800)], 4, L[0], taper=(1, 1))
    for x0, x1 in ((-52, -8), (18, 56)):
        for y in (668, 706):
            p.part([(x0, y, 1), (x1, y + 2, 1), (x1, y + 16, 1), (x0, y + 14, 1)], L[3] if x0 < 0 else L[2], line=2.2, line_col=L[0])
    for y in (668, 706):
        p.part([(-10, y - 3, 1), (20, y - 2, 1), (20, y + 20, 1), (-10, y + 19, 1)], T[3], line=2.2, line_col=T[0]); p.part([(0, y + 5, 1), (11, y + 5, 1), (11, y + 13, 1), (0, y + 13, 1)], L[1], line=0)
    p.stroke([(-104, 480), (-78, 546), (-32, 614), (8, 646), (46, 614), (90, 546), (110, 474)], 10, L[3], taper=(1, 1))
    for x, y in ((-92, 556), (-62, 602), (-24, 636), (42, 634), (74, 596), (100, 548)):
        p.part([(x - 4, y - 4, 1), (x + 5, y - 4, 1), (x + 5, y + 5, 1), (x - 4, y + 5, 1)], G[3] if x < 30 else G[2], line=0)
    for m, f in ((1, 0), (-1, 1)):
        p.push(-226 if m == 1 else 226, 566 if m == 1 else 558, -20 if m == 1 else 20)
        p.part([(-66, 50, 1), (-58, -8), (-20, -44), (26, -42), (60, -6), (64, 44, 1), (0, 62)], L[3 - f], shadow=L[2 - f], lit=L[4], line=3, line_col=L[0], shade=[[(20 if m == 1 else -10, -50), (80, -40), (80, 70), (-10, 80), (30, 30)]], light=[] if f else [[(-46, -2, 1), (-22, -28), (4, -32, 1), (-14, -10), (-36, 16, 1)]])
        p.stroke([(-60, 34), (0, 46), (60, 28)], 4, L[1 - f], taper=(1, 1)); p.pop()


def rings(a, k):
    """Mail, set by hand: rows of short dark arcs, every other row shifted by half a ring. Only the sleeves, not the collar."""
    st = ID['steel0']
    for y, x in zip(*np.nonzero((a >= st + 1) & (a <= st + 4))):
        u = (x * U - OX - 6) / k
        if (u < -112 or u > 122) and y % 3 == 0 and (x + (2 if y % 2 else 0)) % 4 < 2:
            a[y, x] -= 1
    return a


def mail(p):
    """A mail shirt with a coif collar under a surcoat."""
    C, T, G = M.cloth, M.steel, M.gold
    throat(p)
    shape = OUTER + [(84, 500), (40, 536), (8, 548, 1), (-30, 536), (-76, 506)]
    p.part(shape, T[2], shadow=T[1], lit=T[3], line=3, line_col=T[0], shade=[[(110, 440), (320, 440), (320, 810), (110, 810)], [(-206, 610, 1), (-190, 680), (-200, 810, 1), (-176, 810, 1), (-172, 690)], [(-320, 690), (-262, 706), (-230, 810), (-320, 810)]],
           light=[[(-300, 640, 1), (-262, 520), (-180, 484, 1), (-156, 560), (-176, 610), (-230, 640)]])
    p.part([(-96, 470, 1), (-60, 520), (8, 560, 1), (70, 516), (106, 462, 1), (124, 486, 1), (92, 540), (10, 594, 1), (-76, 546), (-116, 494, 1)], T[2], shade=[[(20, 540), (110, 460), (130, 490), (90, 550), (10, 600)]], shadow=T[1], light=[[(-90, 500), (-60, 532), (-54, 524), (-84, 490)]], lit=T[4], line=2.8, line_col=T[0])
    p.part([(-150, 506, 1), (-100, 506, 1), (-72, 552), (10, 598, 1), (90, 546), (118, 498, 1), (156, 498, 1), (150, 600), (152, 800, 1), (-160, 800, 1), (-152, 600)], C[2], shadow=C[1], lit=C[3], line=3, line_col=C[0],
           shade=[[(50, 580), (120, 490), (170, 490), (170, 810), (70, 810), (90, 660)], [(-120, 560, 1), (-96, 640), (-100, 810, 1), (-72, 810, 1), (-80, 640)]], light=[[(-138, 540, 1), (-120, 530, 1), (-124, 620), (-136, 660, 1)]])
    p.stroke([(-102, 510), (-72, 554), (10, 600), (90, 548), (118, 502)], 8, G[2], taper=(1, 1))
    A = M.accent
    p.part([(10, 640, 1), (52, 690, 1), (10, 744, 1), (-32, 690, 1)], A[2], shade=[[(10, 630), (60, 690), (10, 750)]], shadow=A[1], line=2.6, line_col=A[0]); p.part([(10, 664, 1), (32, 690, 1), (10, 718, 1), (-12, 690, 1)], G[3], shade=[[(10, 650), (40, 690), (10, 724)]], shadow=G[1], line=0)


def plate(p):
    """Breastplate, gorget, and a heavy shoulder on each side."""
    T, G = M.steel, M.gold
    throat(p); chest(p, 'under', [(84, 530), (8, 560, 1), (-76, 530)])
    p.part([(-176, 520, 1), (-110, 540), (8, 560), (120, 534), (176, 512, 1), (196, 600), (190, 800, 1), (-196, 800, 1), (-206, 610)], T[2], shadow=T[1], lit=T[4], line=3.2, line_col=T[0],
           shade=[[(34, 540), (200, 500), (210, 810), (60, 810), (44, 660)], [(-200, 700), (-100, 726), (20, 716), (20, 810), (-200, 810)]], light=[[(-160, 590, 1), (-120, 566), (-60, 580, 1), (-96, 604), (-120, 650, 1), (-150, 640)], [(16, 580, 1), (26, 580, 1), (24, 800, 1), (16, 800, 1)]])
    p.stroke([(8, 566), (12, 650), (10, 800)], 4, T[0], taper=(1, 1)); p.stroke([(-150, 700), (-90, 660), (-30, 690), (10, 706), (60, 688), (110, 652), (160, 690)], 6, G[2], taper=(.3, .3))
    p.part([(-86, 440, 1), (-50, 476), (8, 492), (64, 474), (98, 432, 1), (122, 486), (118, 526, 1), (62, 560), (8, 578, 1), (-60, 562), (-120, 530, 1), (-112, 486)], T[2], shadow=T[1], lit=T[4], line=3, line_col=T[0], shade=[[(30, 480), (100, 420), (140, 500), (60, 580), (20, 584)], [(-86, 440), (-50, 476), (8, 492), (8, 504), (-56, 490), (-96, 456)]],
           light=[[(-96, 486, 1), (-76, 498), (-50, 508, 1), (-56, 530), (-90, 514, 1)]])
    p.stroke([(-86, 442), (-50, 478), (8, 494), (64, 476), (98, 434)], 7, G[2], taper=(1, 1)); p.stroke([(-118, 530), (-60, 562), (8, 578), (62, 560), (118, 528)], 5, G[2], taper=(1, 1))
    shoulder(p, 236, 578, 20, 1.7, trim=True); shoulder(p, -236, 584, -20, 1.95, trim=True)


BUST = dict(cloth=cloth, coat=coat, robe=robe, leather=leather, mail=mail, plate=plate)


def bust(family, slim):
    def d(p):
        k = .84 if slim else 1.0
        p.c.translate(6 * (1 - k), -34 if slim else -26); p.c.scale(k, 1); BUST[family](p)
    a = layer(d)
    return rings(a, .84 if slim else 1.0) if family == 'mail' else a


# ---------------------------------------------------------------- marks and bandages
def linen(p, pts, shade=(), light=True):
    return p.part(pts, M.steel[4], shade=shade, shadow=M.steel[3], line=2.6, line_col=M.steel[1])


def wound_head(p):
    T = M.steel
    linen(p, [(-116, 118), (-150, 150), (-160, 214, 1), (-140, 200, 1), (-132, 226, 1), (-122, 160), (-104, 130)], [[(-130, 130), (-110, 120), (-124, 240), (-140, 210)]])
    linen(p, [(-122, 82, 1), (-60, 74), (20, 62), (120, 52, 1), (119, 108, 1), (40, 116), (-40, 124), (-116, 134, 1)], [[(60, 40), (130, 40), (130, 120), (70, 124)], [(-124, 120), (-40, 110), (120, 94), (120, 116), (-40, 130), (-124, 140)]])
    p.stroke([(-120, 104), (-40, 88), (118, 84)], 3, T[2], taper=(1, .4)); p.stroke([(-60, 128), (20, 96), (70, 60)], 3, T[2], taper=(.4, .8))
    p.part([(-104, 106, 1), (-88, 92, 1), (-66, 98, 1), (-50, 92, 1), (-56, 110, 1), (-70, 126, 1), (-96, 130, 1)], BLOOD, line=0); p.part([(-90, 108, 1), (-70, 108, 1), (-74, 124, 1), (-92, 128, 1)], heads.GORE, line=0)


def wound_face(p):
    linen(p, [(-90, 246, 1), (-62, 236), (0, 252), (4, 292), (-24, 304, 1), (-78, 288, 1)], [[(-90, 278), (-20, 290), (10, 280), (0, 310), (-80, 300)]])
    p.stroke([(-82, 262), (-40, 266), (0, 272)], 3, M.steel[2], taper=(.4, .8)); p.part([(-60, 260, 1), (-40, 250, 1), (-20, 262, 1), (-34, 274, 1), (-52, 284, 1)], BLOOD, line=0)


def wound_arm(p):
    """A sling over the far shoulder and a wrapped arm."""
    T = M.steel
    linen(p, [(130, 474, 1), (172, 482, 1), (70, 610), (-60, 800, 1), (-136, 800, 1), (20, 590)], [[(176, 480), (74, 616), (-50, 810), (-90, 810), (50, 600), (148, 474)]])
    linen(p, [(-292, 640, 1), (-250, 652), (-200, 640, 1), (-196, 800, 1), (-306, 800, 1)], [[(-230, 640), (-190, 630), (-190, 810), (-226, 810)]])
    p.stroke([(-296, 672), (-250, 690), (-198, 668)], 4, T[2], taper=(1, 1)); p.stroke([(-300, 716), (-250, 712), (-197, 700)], 4, T[2], taper=(1, 1))
    p.part([(-286, 670, 1), (-262, 660, 1), (-226, 668, 1), (-232, 688, 1), (-250, 692, 1), (-254, 730, 1), (-264, 728, 1), (-266, 694, 1), (-284, 690, 1)], BLOOD, line=0); p.part([(-276, 674, 1), (-242, 670, 1), (-250, 684, 1), (-272, 686, 1)], heads.GORE, line=0)


def everything():
    """name -> picture"""
    out, styles = {}, {k[5:]: o['face'] for k, (_, _, o) in cast.PARTS.items() if k.startswith('head_') and 'face' in o}
    for k, st in styles.items():
        b = back(st)
        if (b >= 0).any():
            out['back_' + k] = b
        for m in MOODS:
            out['head_%s_%s' % (k, m)] = head(st, m)
    for f in FAMILIES:
        for slim in (False, True):
            out['bust_%s%s' % (f, '_slim' if slim else '')] = bust(f, slim)
    from sets.hair import MARKS
    for slim, x in ((False, ''), (True, '_slim')):
        k = .94 if slim else 1

        def fit(fn, k=k):
            def d(p):
                p.c.scale(k, 1); fn(p)
            return d
        for n, m in MARKS.items():
            out['mark_%s%s' % (n, x)] = flat(fit(m.big))
        out['wound_head' + x] = layer(fit(wound_head)); out['wound_face' + x] = layer(fit(wound_face)); out['wound_arm' + x] = layer(lambda p, f=wound_arm, k=.84 if slim else 1: (p.c.translate(0, -34 if k < 1 else -26), p.c.scale(k, 1), f(p)))
    return out


def flat(draw):
    """No outline: a mark lies on the skin."""
    def d(p):
        p.push(OX, OY); draw(p); p.pop()
    return paint(d, W, H, U, 1.5, ink_at=.42)


def bake():
    from PIL import Image
    parts_, boxes, x, y, shelf, wide = everything(), {}, 1, 1, 0, 1024
    cut = {}
    for k, a in parts_.items():
        ys, xs = np.nonzero(a >= 0); cut[k] = (a[ys.min():ys.max() + 1, xs.min():xs.max() + 1], int(xs.min()), int(ys.min()))
    for k in sorted(cut, key=lambda k: (-cut[k][0].shape[0], k)):
        h, w = cut[k][0].shape
        if x + w + 1 > wide:
            x, y, shelf = 1, y + shelf + 1, 0
        boxes[k] = [x, y, w, h, cut[k][1], cut[k][2]]; x += w + 1; shelf = max(shelf, h)
    img = np.zeros(((y + shelf + 4) // 4 * 4, wide), np.uint8)
    for k, (bx, by, w, h, _, _) in boxes.items():
        img[by:by + h, bx:bx + w] = cut[k][0] + 1
    out = HERE.parent.parent / 'assets'; Image.fromarray(img, 'L').save(out / 'portraits.png', optimize=True)
    (out / 'portraits.json').write_text(json.dumps(dict(cell=[W, H], eyes=[int((OX + 22) / U), int((OY + 212) / U)], moods=MOODS, outfits=OUTFIT, parts=boxes), separators=(',', ':')))
    print(img.shape, len(boxes), 'layers')


def palette(skin, hair, cloth_, trim):
    from mats import RAMPS, HEX
    w = json.loads((HERE.parent.parent / 'data/worlds.json').read_text()); t = w['trims'][trim]
    R = dict(RAMPS, skin=w['skins'][skin], hair=w['hairs'][hair], cloth=w['cloths'][cloth_], under=t['under'], accent=t['accent'])
    return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in [HEX[0]] + [c for r in R.values() for c in r] + HEX[-2:]], np.uint8)


def person(style, family, mood='calm', extra=(), slim=None):
    st = heads.STYLES[style]; a = over(back(st), bust(family, st.woman)); a = over(a, head(st, mood))
    return a


#        style, family, skin, hair, cloth, trim, mood, extras
CAST = [('spiky', 'coat', 4, 0, 7, 0, 'calm', ()), ('pony', 'leather', 3, 2, 2, 1, 'calm', ('mark_freckles',)), ('beard', 'plate', 5, 4, 1, 2, 'calm', ()), ('hood', 'cloth', 2, 1, 5, 3, 'calm', ()),
        ('braid', 'mail', 5, 3, 0, 0, 'worried', ()), ('bald', 'leather', 0, 0, 3, 1, 'calm', ('mark_paint',)), ('long', 'robe', 4, 4, 5, 2, 'calm', ()), ('undercut', 'coat', 3, 3, 1, 1, 'hurt', ('wound_arm',)),
        ('curly', 'cloth', 1, 0, 4, 1, 'worried', ()), ('bun', 'robe', 2, 4, 2, 0, 'calm', ()), ('helm', 'plate', 4, 1, 0, 0, 'calm', ()), ('topknot', 'mail', 3, 0, 1, 2, 'hurt', ('wound_head',)),
        ('bob', 'coat', 4, 5, 6, 3, 'calm', ()), ('crop', 'cloth', 4, 1, 0, 0, 'calm', ('mark_scar',)), ('bandana', 'leather', 2, 1, 3, 0, 'calm', ())]


def look(path, who=None, z=3, across=6):
    from PIL import Image
    pics = everything(); tiles = []
    for i, (st, fam, sk, hr, cl, tr, mood, extra) in enumerate(who or CAST[:12]):
        x = '_slim' if heads.STYLES[st].woman else ''; a = np.full((H, W), -1)
        for k in ['back_' + st, 'bust_%s%s' % (fam, x)] + [e + x for e in extra if e == 'wound_arm'] + ['head_%s_%s' % (st, mood)] + [e + x for e in extra if e != 'wound_arm']:
            if k in pics:
                a = over(a, pics[k])
        o = np.zeros((H, W, 3), np.uint8) + np.array([[38, 46, 60], [52, 48, 62], [44, 56, 60]][i % 3], np.uint8); pl = palette(sk, hr, cl, tr); o[a >= 0] = pl[a[a >= 0]]; tiles.append(o)
    tiles += [np.zeros((H, W, 3), np.uint8)] * (-len(tiles) % across)
    im = np.vstack([np.hstack(tiles[i:i + across]) for i in range(0, len(tiles), across)])
    Image.fromarray(im).resize((im.shape[1] * z, im.shape[0] * z), 0).save(path)


if __name__ == '__main__':
    look(sys.argv[2]) if sys.argv[1:2] == ['look'] else bake()
