"""Goblins. Hunched and lean, arms too long, a heavy brow over burning eyes. Same skeleton as people with build=rig.GOBLIN."""
from parts import *
from held import WEAPONS
import heads

GH = .47           # a big head on a small body
G = M.skin        # the palette row makes it green


def claw(p, at, rot, far=False, grip=False, s=1.0):
    d, c, l = tone('skin', far); n = M.under[4]
    p.push(at[0], at[1], rot, s)
    if grip:
        p.part([(-20, -22), (12, -24), (26, -6), (24, 14), (4, 24), (-18, 18)], c, shadow=d, line=2.4, shade=[[(-24, 6), (30, 2), (30, 30), (-24, 30)]])
        for y in (-15, -2, 11):
            p.part([(0, y - 6), (22, y - 7), (31, y), (22, y + 6), (0, y + 6)], c, shadow=d, line=2)
            p.part([(27, y - 4, 1), (42, y + 3, 1), (27, y + 4, 1)], n, line=1.4)
    else:
        p.part([(-20, -20), (18, -22), (24, 6), (10, 24), (-12, 24), (-22, 6)], c, shadow=d, line=2.4, shade=[[(4, -24), (30, -20), (28, 30), (8, 30)]])
        for x, r in ((-13, 16), (-2, 4), (9, -8), (18, -34)):
            p.push(x, 14, r); p.part([(-7, -4), (7, -4), (6, 26), (0, 32), (-6, 26)], c, shadow=d, line=2); p.part([(-5, 25, 1), (6, 25, 1), (1, 46, 1)], n, line=1.6); p.pop()
    p.pop()


def raw_foot(p, a, rot, far):
    d, c, l = tone('skin', far); p.push(a[0], a[1], rot)
    p.part([(-22, -20, 1), (16, -20, 1), (34, 6), (70, 24), (76, 42, 1), (-24, 43, 1), (-32, 18)], c, shadow=d, line=2.8, shade=[[(-34, 26), (74, 30), (80, 50), (-34, 50)]])
    for x in (46, 62, 78):
        p.part([(x - 6, 26, 1), (x + 14, 43, 1), (x - 8, 42, 1)], M.under[4], line=1.8)
    for y in (-14, 0):
        p.stroke([(-26, y + 4), (0, y + 8), (26, y)], 8, M.under[4 if not far else 3], taper=(1, 1))
    p.pop()


def raider(p, s):
    b = s.back
    # far leg, far arm
    def lg(far):
        h, k, a = (s.far_hip, s.far_knee, s.far_foot) if far else (s.near_hip, s.near_knee, s.near_foot)
        limb(p, h, k, 41, 29, 'skin', far, bulge=.15); limb(p, k, a, 28, 17, 'skin', far, bulge=.2, folds=((.1, .9, -.2, .1),)); raw_foot(p, a, s.far_foot_rot if far else s.near_foot_rot, far)

    def am(far):
        sh, e, h = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand); w = wrist(e, h)
        limb(p, sh, e, 38 if not far else 33, 28, 'skin', far, bulge=.2, folds=((.6, -.9, .2, .12),)); limb(p, e, w, 29 if not far else 26, 18, 'skin', far, bulge=.16)
        e, w = A(e), A(w); v = w - e; n = np.array([v[1], -v[0]]) / max(np.hypot(*v), 1)
        for t in (.5, .64, .78):
            c = e + v * t; p.stroke([tuple(c - n * 25), tuple(c + v / max(np.hypot(*v), 1) * 5), tuple(c + n * 25)], 11, M.under[4 if not far else 3], taper=(1, 1))
    if not b:
        skirt(p, s, 0, (-58, 62), 250, 120, 'under', seed=21, tails=4, far=True)
    lg(True); am(True); claw(p, s.far_hand, math.degrees(math.atan2(s.far_hand[1] - s.far_elbow[1], s.far_hand[0] - s.far_elbow[0])) - 90, True)
    lg(False)
    p.push(s.neck[0], s.neck[1], s.lean)
    k = s.build['spine']
    p.c.scale(1, k)
    p.part([(-96, 4), (-40, -40), (40, -40), (92, 4), (86, 80), (60, 160), (62, 290), (-52, 290), (-58, 160), (-94, 90)], G[2], shadow=G[1], line=3, lit=G[3],
           shade=[[(26, -50), (110, -10), (110, 300), (34, 300), (30, 180), (44, 90), (28, 20)], [(-60, 150), (0, 172), (64, 150), (60, 260), (-60, 260)]], light=[[(-84, 6), (-40, -26), (-4, -22), (-40, 10), (-70, 50)]])
    if not b:
        for y in (76, 102, 128):
            p.stroke([(-56, y), (-22, y + 14), (10, y + 5)], 6, G[1], taper=(.2, .2)); p.stroke([(26, y + 5), (46, y + 9), (70, y - 4)], 6, G[0], taper=(.2, .2))
        panel(p, [(-90, 16, 1), (-60, -12, 1), (74, 170, 1), (64, 208, 1)], 'lea', step=3, shade=[[(-90, 26), (62, 200), (60, 214), (-96, 32)]])
        for t in (.2, .44, .68):
            x, y = -74 + 142 * t, 2 + 190 * t
            panel(p, [(x - 4, y - 20, 1), (x + 22, y + 4, 1), (x + 4, y + 28, 1), (x - 20, y + 2, 1)], 'steel', shade=[[(x + 2, y - 18), (x + 24, y + 4), (x + 4, y + 30), (x + 6, y)]], line=2.2)
    else:
        for y in (20, 60, 100, 140, 180):
            p.stroke([(-10, y), (2, y + 8), (12, y)], 10, G[1], taper=(.4, .4)); p.stroke([(-8, y - 5), (0, y - 3), (6, y - 5)], 6, G[3])
        panel(p, [(90, 16, 1), (60, -12, 1), (-74, 170, 1), (-64, 208, 1)], 'lea', step=3)
    p.pop()
    if b:
        skirt(p, s, 0, (-62, 62), 250, 110, 'under', seed=23, tails=4)
    else:
        skirt(p, s, -1, (-60, 16), 236, 60, 'under', seed=22, tails=3)
    belt(p, *s.on_torso(0, 210 * k + 6), s.lean, 62, back=b)
    am(False)
    x, y = s.near_sh; a = math.degrees(math.atan2(s.near_elbow[1] - y, s.near_elbow[0] - x)) - 90
    p.push(x - (4 if not b else -4), y - 8, max(-50, min(50, a * .6)), .95)
    for px, h in ((-26, 44), (0, 58), (26, 40)):
        p.part([(px - 11, -20, 1), (px + 11, -20, 1), (px + 4, -20 - h, 1)], M.under[4], shadow=M.under[3], line=2.2, shade=[[(px + 2, -10), (px + 14, -10), (px + 6, -90)]])
    panel(p, [(-54, 24), (-44, -14), (0, -34), (46, -14), (54, 24, 1), (0, 12)], 'lea', step=3, shade=[[(6, -40), (60, -16), (60, 30), (20, 18)]], light=[[(-38, -8), (-6, -24), (0, -18), (-28, 2)]])
    p.pop()


def head(p, s):
    x, y = s.on_torso(44, -58) if not s.back else s.on_torso(6, -44)
    lw = p.lw; p.push(x, y, s.head * .8 + (6 if not s.back else 0), GH)
    if p.flat:
        p.lw = .8 / GH
    ear = lambda pts, sh, far=False: p.part(pts, G[1 if far else 2], shade=[sh], shadow=G[0 if far else 1], line=2.6)
    if s.back:
        ear([(110, -60), (190, -150), (300, -190, 1), (250, -90), (190, -10)], [(130, -70), (200, -140), (290, -186), (230, -90), (180, -30)], True)
        p.part([(-150, -60), (-120, -170), (-30, -214), (70, -200), (130, -120), (130, 0), (70, 80), (-50, 90), (-130, 30)], G[2], shadow=G[1], line=2.8, shade=[[(20, -210), (150, -140), (150, 40), (60, 100), (40, 0)], [(-150, 0), (0, 50), (140, 0), (100, 110), (-120, 110)]], light=[[(-110, -120), (-60, -180), (0, -190), (-60, -150)]], lit=G[3])
        ear([(-90, -60), (-150, -130), (-250, -176, 1), (-330, -200, 1), (-300, -120), (-262, -100, 1), (-268, -70, 1), (-200, -20), (-110, 0)], [(-110, -40), (-200, -100), (-320, -196), (-262, -70), (-160, -10)])
        p.lw = lw; p.pop(); return
    ear([(150, -60), (190, -150), (262, -230, 1), (236, -120), (196, -20)], [(170, -70), (210, -150), (250, -210), (222, -110), (190, -40)], True)
    p.part([(-130, -10), (-150, -90), (-120, -170), (-40, -212), (60, -204), (140, -160), (176, -96), (236, -58), (262, -22), (232, 4), (196, 4), (190, 40), (150, 84), (90, 108), (20, 100), (-50, 60), (-100, 40)], G[2], shadow=G[1], line=2.8, lit=G[3],
           shade=[[(60, -108), (150, -100), (180, -84), (170, -50), (100, -46), (50, -66)], [(-160, -30), (-90, 0), (-30, 40), (40, 80), (100, 96), (90, 130), (-160, 120)], [(190, -2), (236, -10), (262, -22), (250, 20), (190, 20)], [(-150, -90), (-110, -100), (-90, -40), (-110, 10), (-160, 0)]],
           light=[[(-100, -150), (-30, -198), (60, -192), (120, -158), (60, -160), (-30, -158)], [(150, -92), (206, -68), (240, -34), (196, -44)]])
    bone, w = M.under[4], M.steel[4]
    if s.mouth:
        p.part([(40, 20, 1), (110, 10), (196, 14, 1), (182, 66), (140, 104), (80, 100), (46, 66)], M.accent[0], line=3, line_col=G[0], light=[[(80, 70), (130, 66), (150, 90), (100, 100)]], lit=M.accent[2])
        for tx, h in ((62, 30), (96, 20), (130, 22), (180, 30)):
            p.part([(tx - 11, 16, 1), (tx + 11, 16, 1), (tx + 2, 16 + h, 1)], w, line=0)
        for tx, h in ((84, 40), (150, 44)):
            p.part([(tx - 12, 98, 1), (tx + 12, 98, 1), (tx + 4, 98 - h, 1)], bone, line=0)
    else:
        p.stroke([(34, 36), (90, 30), (140, 34), (198, 14)], 9, G[0], taper=(.6, .6))
        for tx, h in ((86, 40), (150, 46)):
            p.part([(tx - 12, 40, 1), (tx + 12, 40, 1), (tx + 6, 40 - h, 1)], w, line=0)
    for ex, ey, k in ((74, -74, 1.0), (158, -80, .72)):
        p.push(ex, ey, 0, k, 1)
        p.fill([(-48, 0), (-20, -20), (24, -20), (46, 4), (18, 22), (-24, 20)], G[0])
        if not s.blink:
            p.part([(-32, -8, 1), (0, -6), (36, 10, 1), (6, 18), (-20, 12)], M.glow[2], light=[[(-6, -2), (12, 2), (10, 16), (-6, 12)]], lit=M.glow[4], line=0)
        p.pop()
    p.fill([(14, -112, 1), (60, -110), (124, -76, 1), (150, -72, 1), (180, -104), (190, -92), (156, -58), (118, -58), (60, -88), (14, -96, 1)], INK)
    ear([(-90, -60), (-150, -130), (-250 - s.wind * .4, -176, 1), (-330 - s.wind, -200, 1), (-300 - s.wind * .6, -120), (-262, -100, 1), (-268, -70, 1), (-200, -20), (-110, 0)], [(-110, -56), (-170, -110), (-300, -186), (-240, -100), (-160, -40)])
    p.part([(-214, -52), (-198, -60), (-190, -40), (-196, -18), (-212, -20), (-220, -36)], M.gold[2], line=2.4)
    p.lw = lw; p.pop()


def cleaver(p, L=330):
    panel(p, [(-8, -30, 1), (8, -30, 1), (9, 70, 1), (-9, 70, 1)], 'lea', line=2.4)
    b = [(-16, -34, 1), (-20, -L * .5), (-34, -L * .86, 1), (-8, -L * .96), (26, -L - 10, 1), (40, -L * .84, 1), (28, -L * .74, 1), (42, -L * .62, 1), (28, -L * .52, 1), (38, -L * .40, 1), (24, -L * .30, 1), (28, -L * .18, 1), (18, -34, 1)]
    r = M.steel
    p.part(b, r[2], shadow=r[1], line=2.8, shade=[[(-30, -20), (-36, -L), (-6, -L), (-2, -L * .5), (-4, -20)]], light=[[(16, -40), (22, -L * .8), (30, -L), (44, -L * .8), (40, -30)]], lit=r[3])
    for x, y, q in ((4, -L * .72, 10), (-8, -L * .40, 8)):
        p.fill([(x - q, y), (x, y - q), (x + q, y), (x, y + q * 1.6)], M.under[2])
    panel(p, [(-26, -40, 1), (28, -40, 1), (28, -26, 1), (-26, -26, 1)], 'steel', step=1, line=2.2)


WEAPONS['cleaver'] = cleaver


def held_by_goblin(p, s, kind):
    x, y = s.near_hand; p.push(x, y, s.wa); WEAPONS[kind](p); p.pop(); claw(p, s.near_hand, s.wa, grip=True)
