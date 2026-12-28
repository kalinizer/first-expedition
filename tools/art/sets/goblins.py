"""The rest of the goblin family. Told apart by outline first: the bowman is thin and hooded with arrows over the hump, the raider is wide
and plated, the shaman is a heap of rags under a stag's skull."""
from monsters import *
import monsters as mo


# ---------------------------------------------------------------- the bowman
def quiver(p, s, front):
    x, y = s.on_torso(-104 if front else -34, 84 if front else 132)
    p.push(x, y, s.lean * .45 + (-52 if front else -46), 1.12)
    for i, (ax, ay, q) in enumerate(((-24, -112, -20), (0, -142, 0), (24, -106, 20))):
        fl = BONE if i != 1 else M.accent
        p.push(ax * .6, -40, q); box(p, -4, ay + 40, 9, 90, BONE[3])
        p.part([(-12, ay + 34, 1), (0, ay + 22, 1), (12, ay + 34, 1), (12, ay + 74, 1), (0, ay + 62, 1), (-12, ay + 74, 1)], fl[4 if i != 1 else 3], shadow=fl[3 if i != 1 else 2], line=2.2, line_col=INK, shade=[[(1, ay), (20, ay), (20, ay + 90), (1, ay + 90)]]); p.pop()
    panel(p, [(-24, -50, 1), (24, -54, 1), (20, 74), (10, 92, 1), (-12, 92, 1), (-20, 70)], 'lea', step=2, shade=[[(4, -60), (30, -60), (30, 96), (0, 96), (8, 20)]], light=[[(-20, -44), (-10, -45), (-9, 60), (-17, 60)]])
    panel(p, [(-28, -54, 1), (28, -58, 1), (27, -36, 1), (-27, -32, 1)], 'cloth', step=3)
    p.pop()


def bowman(p, s):
    stance(s); b = s.back
    if not b:
        quiver(p, s, True)
    leg_raw(p, s, True, r=(39, 24, 26, 13)); arm_raw(p, s, True, r=(31, 21, 27, 15)); bands(p, s.far_elbow, s.far_hand, (.42, .56, .70), True, 20, 'lea', 3)
    claw(p, s.far_hand, turn(s.far_elbow, s.far_hand), True, s=1.08)
    leg_raw(p, s, False, r=(39, 24, 26, 13), wrap=(.36, .50, .64))
    trunk(p, s, .9, ribs=True)
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(.92, s.build['spine'])
    if not b:                                                                             # a stiff hide jerkin, open over the ribs
        panel(p, [(-124, 60), (-108, -12), (-58, -58), (-26, -50, 1), (-34, 30), (-20, 120), (-8, 250, 1), (-40, 240, 1), (-56, 270, 1), (-76, 246, 1), (-74, 190), (-100, 130)], 'cloth', shade=[[(-130, 120), (-60, 160), (-10, 150), (0, 280), (-90, 280)], [(-46, -40), (-20, -50), (-20, 130), (-44, 60)]], light=[[(-110, 40), (-98, -6), (-66, -40), (-60, -20), (-90, 40)]])
        panel(p, [(62, -44, 1), (100, 10), (94, 76), (64, 132), (74, 200), (66, 262, 1), (44, 244, 1), (50, 150), (72, 70), (52, 0)], 'cloth', step=1, shade=[[(80, -40), (110, 0), (110, 280), (60, 280), (84, 100)]])
        for y in (60, 110, 160):
            p.stroke([(-32 + (y - 60) * .12, y), (4, y + 12), (52, y - 6)], 9, M.lea[3], taper=(1, 1))
    else:
        panel(p, [(-108, 30), (-92, -36), (-20, -64), (50, -60), (106, -22), (110, 50), (86, 140), (62, 214), (68, 280, 1), (36, 262, 1), (10, 286, 1), (-20, 262, 1), (-66, 282, 1), (-66, 214), (-90, 130)], 'cloth', shade=[[(30, -70), (120, -30), (120, 300), (22, 300), (34, 190), (60, 90), (50, 10)]], light=[[(-92, 24), (-74, -28), (-24, -50), (-14, -30), (-52, 10), (-66, 60)]])
    p.pop()
    rags(p, s, -52, 40 if not b else 52, 130, 14, 'cloth', 31, 2, leg=.6)
    cord(p, s, 58, trophies=(('bag', 20),) if not b else (('bag', -30),))
    if b:
        quiver(p, s, False)
    arm_raw(p, s, False, r=(33, 22, 29, 15))
    e, w = s.near_elbow, wrist(s.near_elbow, s.near_hand); bracer(p, e, w, 'lea', False, .30, .95, (27, 20))


def hood_head(p, s):
    lw = p.lw; p.lw = 1.3; on_head(p, s); C = M.cloth
    if s.back:
        p.part([(-11, 6), (-13, -6), (-8, -14), (-2, -19, 1), (6, -14), (12, -7), (13, 4), (11, 11), (13, 15, 1), (6, 14, 1), (1, 18, 1), (-5, 14, 1), (-12, 17, 1)], C[2], shadow=C[1], line=.34, lit=C[3],
               shade=[[(2, -20), (16, -10), (16, 20), (3, 20), (7, 6), (6, -6)], [(-8, 4), (-3, 10), (-6, 18), (-10, 18)]], light=[[(-10, -4), (-7, -12), (-2, -16.6), (-3, -8), (-7, 0)]])
        ears_back(p, s)
        p.stroke([(1, -17), (2, -4), (0, 14)], 1.1, C[0], taper=(.6, .6))
    else:
        mo.ears(p, s, near=False); skull(p, s); eyes(p, s); maw(p, s)
        p.part([(13.6, -5.4, 1), (11, -11), (4, -15), (-4, -16), (-13, -19 - s.wind * .03, 1), (-13, -10), (-15, 0), (-13, 9), (-15, 14, 1), (-8, 13, 1), (-4, 17, 1), (-2, 12, 1), (-5, 7), (-5, 0), (-2, -5.6), (3, -7.6), (9, -6.8)], C[2], shadow=C[1], line=.34, lit=C[3],
               shade=[[(-16, 4), (-9, 5), (-6, -2), (-3, -7), (4, -9.4), (14, -6), (6, -4), (-3, 4), (-2, 20), (-18, 20)]], light=[[(-11, -12), (-4, -14.4), (4, -13.4), (9, -10.4), (0, -12), (-8, -7)]])
        for x, y in ((8, -8.6), (2, -9.8), (-3.6, -7.6)):
            box(p, x, y, 1.4, 2.6, M.lea[4])                                              # rough stitches along the hem
        mo.ears(p, s, far=False)
    off_head(p); p.lw = lw


def ears_back(p, s):
    f = -s.wind / 24.0
    p.part([(10, -4), (15, -11), (23, -16), (27, -17, 1), (24, -9), (19, -4), (12, 1)], G[1], shadow=G[0], line=.32, shade=[[(12, -4), (20, -11), (26, -16), (18, -5)]])
    e = [(-9, -5), (-13, -11), (-20, -17), (-28, -21, 1), (-26, -14, 1), (-24, -14.4, 1), (-24, -9, 1), (-18, -3), (-13, 1.4), (-10, 1)]
    p.part([(x + f * max(0, -8 - x) * .05, y, *c) for x, y, *c in e], G[2], shadow=G[1], line=.32, shade=[[(-9, 3), (-10, -4), (-15, -8), (-24, -14), (-25, -4), (-14, 6)]], light=[[(-9, -7), (-13, -12), (-26, -20.6), (-20, -15), (-13, -9)]], lit=G[3])


# ---------------------------------------------------------------- the raider
def scrap(p, x, y, rot, s=1.0, far=False, spikes=True):
    """A shoulder plate hammered out of a pot lid, spikes driven through from the inside."""
    r = M.steel if not far else ['20243a', '20243a', '4c5570', '7f8ba5', 'b7c4d6']
    p.push(x, y, rot, s)
    if spikes:
        for px, py, q, h in ((-44, -14, -44, 46), (-12, -36, -12, 58), (26, -32, 18, 48)):
            p.push(px, py, q); p.part([(-12, 8, 1), (12, 8, 1), (1, -h, 1)], r[3], shadow=r[1], line=2.4, shade=[[(1, 14), (20, 14), (2, -h - 4)]]); p.pop()
    for k in (1, 0):
        yy = k * 30
        p.part([(-66 + k * 8, 30 + yy, 1), (-58 + k * 6, -8 + yy), (-20, -40 + yy), (30, -40 + yy), (60 - k * 5, -6 + yy), (64 - k * 8, 26 + yy, 1), (40, 20 + yy, 1), (22, 36 + yy, 1), (-10, 24 + yy), (-34, 38 + yy, 1)], r[2], shadow=r[1], line=2.8, lit=r[4],
               shade=[[(16, -50 + yy), (80, -20 + yy), (80, 50 + yy), (10, 50 + yy), (34, 4 + yy)]], light=[[(-52, -4 + yy), (-20, -32 + yy), (4, -34 + yy), (-22, -16 + yy), (-44, 12 + yy)]])
    for x, y in ((-36, 6), (30, 2)):
        p.part([(x - 8, y - 8), (x + 8, y - 8), (x + 8, y + 8), (x - 8, y + 8)], M.under[2], line=0)      # rust
    p.pop()


def brute(p, s):
    stance(s); b = s.back
    rags(p, s, -50, 66, 170, 30, 'cloth', 41, 3, far=True, leg=.5)
    leg_raw(p, s, True, r=(54, 33, 36, 20)); arm_raw(p, s, True, r=(46, 30, 40, 22)); bands(p, s.far_elbow, s.far_hand, (.40, .54, .68), True, 28)
    claw(p, s.far_hand, turn(s.far_elbow, s.far_hand), True, s=1.28)
    leg_raw(p, s, False, r=(54, 33, 36, 20))
    k, a = A(s.near_knee), A(s.near_foot); v = a - k
    bracer(p, k, a, 'steel', False, .16, .78, (36, 27)); bands(p, k, a, (.30, .66), False, 33, 'lea', 3, 12)
    x, y = s.far_sh; scrap(p, x + (10 if not b else -10), y - 8, 26 if not b else -30, .9, True, spikes=True) if b else None
    trunk(p, s, 1.16, belly=20, ribs=False)
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(1.16, s.build['spine'])
    r = M.steel
    if not b:
        for y in (150, 176):
            p.stroke([(-30, y), (4, y + 12), (40, y + 2)], 9, G[1], taper=(.3, .3))
        panel(p, [(-108, 0, 1), (-60, -40, 1), (92, 120, 1), (76, 176, 1)], 'lea', step=2, shade=[[(-108, 16), (74, 160), (60, 190), (-116, 30)]])
        p.part([(-66, -14, 1), (40, -26, 1), (74, 6, 1), (60, 70, 1), (70, 116, 1), (6, 132, 1), (-14, 112, 1), (-58, 116, 1), (-74, 60, 1)], r[2], shadow=r[1], lit=r[3], line=3, shade=[[(20, -30), (80, -10), (80, 140), (-10, 140), (20, 90), (10, 30)]], light=[[(-58, -6), (0, -14), (-8, 6), (-50, 40)]])
        p.stroke([(-40, 100), (-10, 60), (4, 50), (36, 6)], 10, r[0], taper=(.2, .2)); p.stroke([(-46, 30), (-14, 26), (20, 34)], 9, r[1], taper=(.3, .3))
        for x, y in ((-50, 4), (48, -2), (46, 98), (-46, 96)):
            box(p, x - 7, y - 7, 14, 14, r[4])
        p.part([(20, 60), (40, 54), (52, 84), (40, 108), (22, 100)], M.under[2], line=0)
    else:
        panel(p, [(98, -6, 1), (66, -40, 1), (-92, 120, 1), (-76, 172, 1)], 'lea', step=2); panel(p, [(-98, -2, 1), (-60, -40, 1), (92, 130, 1), (76, 176, 1)], 'lea', step=2)
        p.part([(-34, 18, 1), (32, 14, 1), (42, 84, 1), (4, 104, 1), (-40, 88, 1)], r[2], shadow=r[1], lit=r[3], line=2.8, shade=[[(6, 10), (50, 10), (50, 110), (0, 110)]], light=[[(-28, 24), (-4, 22), (-10, 40), (-28, 50)]])
    p.pop()
    rags(p, s, -70, 52 if not b else 70, 190, 26, 'cloth', 44, 3, leg=.6)
    cord(p, s, 78, trophies=(('skull', -10), ('skull', 34)) if not b else (('skull', -40), ('bag', 20)))
    arm_raw(p, s, False, r=(48, 31, 43, 23)); e, w = s.near_elbow, wrist(s.near_elbow, s.near_hand)
    bracer(p, e, w, 'steel', False, .30, .92, (39, 30)); bands(p, e, w, (.46, .76), False, 36, 'lea', 3, 12)
    x, y = s.near_sh; scrap(p, x - (26 if not b else -22), y - 14, max(-50, min(46, turn(s.near_sh, s.near_elbow) * .5 + (-8 if not b else 0))), 1.36)


def helm_head(p, s):
    lw = p.lw; p.lw = 1.3; on_head(p, s); r = M.steel
    if s.back:
        nape(p, s)
        p.part([(-12, -1, 1), (-12, -8), (-6, -15), (2, -17), (10, -13), (13, -6), (13, -1, 1), (6, 1, 1), (1, -1, 1), (-5, 1, 1)], r[2], shadow=r[1], lit=r[3], line=.36, shade=[[(3, -18), (16, -12), (16, 4), (2, 4), (7, -5)]], light=[[(-10, -6), (-5, -13), (0, -14.4), (-3, -8)]])
        panel(p, [(-13, -4, 1), (1, -2.4), (14, -4, 1), (13.6, -.6, 1), (1, 1.4), (-12.6, -.6, 1)], 'lea', step=2, line=.3)
        p.part([(-3, -16, 1), (4, -16, 1), (3, -25, 1)], r[3], shadow=r[1], line=.3, shade=[[(1, -14), (6, -14), (3.4, -26)]])
    else:
        ears(p, s, near=False); skull(p, s); eyes(p, s); maw(p, s)
        red = M.accent[3]                                                                  # war paint: a hand dragged down the cheek
        for a, q in (((-7, .6), (-4.4, 8)), ((-3.4, .8), (-1, 7)), ((.4, 2), (2.4, 6.6))):
            p.stroke([a, mid(a, q, .5), q], 2.0, red, taper=(.9, .25), peak=.2)
        p.stroke([(9.4, 2), (11, 4), (10.6, 6.6)], 1.8, red, taper=(.9, .3), peak=.2)
        # half a helmet: the front was hacked away on one side
        p.part([(-13, 1, 1), (-13, -7), (-8, -14), (0, -17), (8, -14.6), (13, -8), (13.6, -5, 1), (9.4, -5.6, 1), (4, -7.6, 1), (-2, -7.4, 1), (-4, -2, 1), (-6, 4, 1), (-10, 5, 1)], r[2], shadow=r[1], lit=r[4], line=.36,
               shade=[[(-14, 0), (-9, -1), (-5, -8), (4, -9.6), (14, -7), (14, 0), (-4, 6), (-14, 8)]], light=[[(-10, -8), (-6, -13), (0, -15), (4, -14), (-3, -11), (-8, -5)]])
        p.stroke([(-11, -2), (-6, -9), (3, -11.4), (12, -9)], 1.2, r[0], taper=(.6, .6))
        for x, y in ((-9.6, .4), (6, -9.8)):
            box(p, x, y, 1.6, 1.6, r[4])
        p.part([(-3, -15.4, 1), (4, -15.6, 1), (-2 - s.wind * .02, -26, 1)], r[3], shadow=r[1], line=.32, shade=[[(1, -14), (6, -14), (-1.4, -28)]])
        p.stroke([(5, -14), (3, -11), (4.4, -8)], 1.1, r[0], taper=(.5, .3))
        ears(p, s, far=False, size=.66)
    off_head(p); p.lw = lw


# ---------------------------------------------------------------- the shaman
def mystic(p, s):
    stance(s); b = s.back; C = M.cloth; k = s.build['spine']
    leg_raw(p, s, True, r=(38, 24, 25, 13)); leg_raw(p, s, False, r=(38, 24, 25, 13), wrap=(.70, .84))

    def sleeve(far):
        sh, e, h = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand); w = wrist(e, h)
        limb(p, e, w, 25, 14, 'skin', far); bands(p, e, w, (.72, .88), far, 18, 'gold', 3, 11)
        limb(p, sh, e, 42, 38, 'cloth', far, folds=((.4, -.9, .5, .14), (.7, .9, -.4, .12)))
        e, m = A(e), A(mid(e, w, .46)); v = m - e; u = v / max(np.hypot(*v), 1); n = np.array([v[1], -v[0]]) / max(np.hypot(*v), 1)
        lo = n if n[1] > 0 or (n[1] == 0 and n[0] < 0) else -n                              # the torn end hangs from the under side
        d, c, l = tone('cloth', far)
        p.part([tuple(e - u * 24 - lo * 34), tuple(m - lo * 26), (*(m + u * 14 - lo * 12), 1), (*(m - u * 6 + lo * 10), 1), (*(m + u * 4 + lo * 34 + (0, 26)), 1), (*(m - u * 22 + lo * 26 + (0, 22)), 1), (*(m - u * 40 + lo * 40 + (0, 46)), 1), tuple(e - u * 14 + lo * 38)], c, shadow=d, lit=l, line=2.8,
               shade=[[tuple(e - u * 40 + lo * 8), tuple(m + lo * 2), tuple(m + u * 30 + lo * 10), tuple(m + lo * 90 + (0, 60)), tuple(e - u * 60 + lo * 80)]], light=[[tuple(e - u * 10 - lo * 30), tuple(m - u * 8 - lo * 22), tuple(m - u * 14 - lo * 12), tuple(e - lo * 16)]])
    rags(p, s, -66, 74, 290, 74, 'cloth', 51, 4, far=True, leg=.5)
    sleeve(True); claw(p, s.far_hand, turn(s.far_elbow, s.far_hand), True, s=1.1)
    rags(p, s, -72, 40 if not b else 74, 284, 84, 'cloth', 52 if not b else 57, 4, leg=.6, up=40)
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(1.02, k)
    p.part([(-126, 66), (-110, -12), (-54, -60), (10, -66), (74, -42), (102, 14), (96, 80), (80, 150), (86, 260), (60, 300), (-66, 300), (-78, 210), (-100, 140)] if not b else [(-108, 30), (-92, -36), (-20, -66), (50, -62), (106, -22), (112, 50), (90, 140), (80, 214), (84, 296), (-84, 296), (-80, 214), (-96, 130)],
           C[2], shadow=C[1], lit=C[3], line=3, shade=[[(30, -70), (120, -20), (120, 300), (10, 310), (40, 200), (60, 100), (30, 20)], [(-60, 60), (-50, 150), (-60, 290), (-40, 200), (-34, 120)], [(-130, 130), (-90, 150), (-60, 230), (-80, 300), (-140, 240)]],
           light=[[(-110, 50), (-96, -6), (-54, -46), (-30, -44), (-70, 10), (-86, 60)]])
    # a cowl of fur and feathers, bones on a string
    fur = [(-122, 40, 1), (-126, 0), (-92, -50), (-20, -78), (60, -66), (108, -16), (112, 30, 1), (88, 22, 1), (82, 54, 1), (54, 34, 1), (38, 72, 1), (12, 44, 1), (-10, 80, 1), (-34, 46, 1), (-62, 76, 1), (-78, 42, 1), (-104, 66, 1)]
    p.part(fur, M.lea[2], shadow=M.lea[1], lit=M.lea[4], line=2.8, shade=[[(30, -80), (130, -20), (130, 90), (50, 90), (60, 10)], [(-130, 34), (-60, 30), (0, 36), (60, 26), (60, 90), (-130, 90)]], light=[[(-110, 0), (-84, -40), (-30, -64), (-20, -50), (-66, -20), (-92, 14)]])
    if not b:
        for t in range(6):
            x, y = -70 + t * 27, 60 + 46 * math.sin((t + .5) / 6 * math.pi)
            p.part([(x - 9, y - 12, 1), (x + 9, y - 12, 1), (x + 3, y + 28, 1)], BONE[4], shadow=BONE[3], line=2, shade=[[(x + 2, y - 14), (x + 12, y - 14), (x + 4, y + 30)]])
    p.pop()
    if not b:                                                                              # an apron strip with a painted eye
        x, y = s.hip; sway = -s.wind * .5
        p.part([(x - 10, y - 40, 1), (x + 34, y - 42, 1), (x + 38 + sway * .5, y + 60), (x + 34 + sway, y + 128, 1), (x + 12 + sway, y + 150, 1), (x - 12 + sway, y + 126, 1), (x - 10 + sway * .5, y + 60)], M.accent[2], shadow=M.accent[1], lit=M.accent[4], line=2.6, shade=[[(x + 16, y - 50), (x + 50, y - 50), (x + 50, y + 160), (x + 14 + sway, y + 160)]])
        p.part([(x - 2 + sway * .4, y + 44), (x + 12 + sway * .4, y + 32), (x + 28 + sway * .4, y + 44), (x + 12 + sway * .4, y + 58)], M.accent[4], line=0); box(p, x + 8 + sway * .4, y + 40, 10, 10, M.accent[0])
    cord(p, s, 72, 'gold', trophies=(('skull', -34), ('tooth', 46), ('tooth', 2)) if not b else (('skull', -20), ('tooth', 24), ('bag', 46)))
    sleeve(False)


def stag_head(p, s):
    """A dead stag's skull worn as a hood. His own jaw shows under its teeth."""
    lw = p.lw; p.lw = 1.3; on_head(p, s); B = BONE; back = s.back

    def antler(m, far):
        c, d = (B[4], B[3]) if not far else (B[3], B[2]); p.push(*m); p.c.scale(1 if not far else -.8, 1 if not far else .92)
        p.part([(1.6, 2, 1), (-2.4, 1, 1), (-6, -6), (-13, -10), (-17, -17), (-16.6, -24, 1), (-14, -17.6), (-10.6, -13.4), (-9, -20), (-6.4, -25, 1), (-6.6, -18), (-6.4, -11.4), (-3, -8), (-.6, -13, 1), (0, -6)], c, shadow=d, line=.36, shade=[[(1.6, 3), (-1, -2), (-5, -8), (-11, -11.6), (-15.6, -18), (-18, -12), (-8, -2), (-4, 4)]]); p.pop()
    if back:
        antler((8, -11), True); nape(p, s)
        p.part([(-13, 14, 1), (-13, 0), (-11, -9), (-4, -15), (4, -15), (11, -9), (13, 0), (13, 13, 1), (8, 10, 1), (4, 17, 1), (0, 12, 1), (-6, 18, 1), (-8, 12, 1)], M.lea[2], shadow=M.lea[1], lit=M.lea[3], line=.34, shade=[[(3, -16), (16, -8), (16, 20), (2, 20), (7, 4)]], light=[[(-11, -4), (-6, -12), (-1, -13), (-5, -4), (-9, 4)]])
        p.part([(-8, -6), (-6, -13), (1, -15.4), (8, -13), (9.4, -6), (5, -3, 1), (1, -5, 1), (-4, -3, 1)], B[4], shadow=B[3], line=.34, shade=[[(2, -16), (12, -12), (10, 0), (1, 0), (4, -7)]])
        antler((-5, -11), False)
    else:
        antler((8, -10), True); ears(p, s, near=False)
        p.part([(-10, -12), (-15, -4), (-15, 6), (-17, 15, 1), (-11, 13, 1), (-8, 18, 1), (-4, 13, 1), (0, 14), (0, -4)], M.lea[2], shadow=M.lea[1], lit=M.lea[3], line=.34, shade=[[(-10, 2), (-6, 20), (4, 20), (4, -6)]])
        skull(p, s); maw(p, s)
        p.part([(-10, 1), (-11.6, -6), (-7, -12), (0, -14.6), (7, -12), (11, -7.6), (17, -3), (22.6, 1.6), (23.4, 5, 1), (20, 6.4, 1), (15, 5, 1), (10, 5.4, 1), (7, 3.4, 1), (3, 4.4), (-2, 4), (-6, 6, 1)], B[4], shadow=B[3], line=.36, line_col=B[1],
               shade=[[(-12, -2), (-7, -2), (-3, 2), (6, 1), (12, 2.6), (20, 3.6), (24, 4), (24, 9), (-12, 10)], [(12, -5), (18, -1.4), (21, 1.8), (16, 1), (11, -2)]])
        for x in (9.6, 12.6, 15.6, 18.6):
            box(p, x, 4.6, 1.7, 2.6, B[4])
        p.fill([(17.6, .8, 1), (21, 2.4, 1), (20.6, 4), (17.4, 3)], INK); p.stroke([(-3, -13), (-1.4, -9), (-3.4, -6)], 1.1, B[2], taper=(.5, .3))
        g = M.glow
        p.fill([(-.6, -7.4), (4, -7.8), (8.4, -4.4), (8, .2), (3.4, 1.6), (-.6, -1.6)], INK); p.fill([(11, -5.6, 1), (13.4, -4.4), (13.6, -.8), (11, -1)], INK)
        if not s.blink:
            p.fill([(1.4, -4.4), (4.6, -4.8), (6.8, -2.6), (4.6, -.2), (1.8, -1)], g[2]); box(p, 3, -3.6, 2.2, 2.2, g[4]); box(p, 11.4, -3.6, 1.7, 2, g[3])
        ears(p, s, far=False, ring=True); antler((-5, -11), False)
    off_head(p); p.lw = lw


def register(cast):
    cast.monster('body_goblin_leather', bowman); cast.monster('head_goblin_cap', hood_head, snap=True)
    cast.monster('body_goblin_raider', brute); cast.monster('head_goblin_raider', helm_head, snap=True)
    cast.monster('body_goblin_robe', mystic); cast.monster('head_goblin_skull', stag_head, snap=True)
