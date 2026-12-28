"""What people wear, drawn on the skeleton. Each function draws one whole outfit without head and weapon.
The coat is the reference: new outfits should be as rich and use the same order: tails, far leg, far arm, chest, near leg over it, fronts, near arm."""
from parts import *


def torso_space(p, s):
    p.push(s.neck[0], s.neck[1], s.lean)
    k = 1 - min(abs(s.twist), 60) / 60 * .10             # a turning chest looks narrower
    p.c.translate(s.twist * .25, 0); p.c.scale(k, 1)


def coat_chest(p, back):
    C, U, S = M.cloth, 'under', M.skin
    if back:
        p.part([(-98, 6), (-40, -24), (40, -24), (98, 6), (90, 120), (72, 215), (76, 300, 1), (-76, 300, 1), (-72, 215), (-90, 120)], C[2], shadow=C[1], line=3, lit=C[3],
               shade=[[(30, -30), (110, 0), (110, 310), (40, 310), (52, 200), (44, 90)], [(-80, 196), (0, 214), (80, 190), (80, 222), (0, 236), (-80, 224)], [(-6, 20), (4, 20), (3, 210), (-4, 210)], [(-60, 40), (-20, 110), (-26, 120), (-70, 60)]],
               light=[[(-88, 14), (-50, -8), (-46, 6), (-80, 40)]])
        panel(p, [(-46, -30, 1), (46, -30, 1), (58, 10), (0, 30), (-58, 10)], 'cloth', shade=[[(10, -34), (60, -34), (62, 20), (14, 30)]])
        return
    p.part([(-96, 6), (-40, -22), (40, -22), (92, 4), (84, 120), (66, 215), (70, 300, 1), (-64, 300, 1), (-66, 215), (-92, 120)], C[2], shadow=C[1], line=3)
    panel(p, [(-34, -14, 1), (44, -14, 1), (58, 60), (54, 180), (58, 300, 1), (-34, 300, 1), (-30, 180), (-44, 60)], U,
          shade=[[(16, -20), (70, -20), (70, 310), (26, 310), (34, 200), (14, 100)], [(-50, 200), (0, 216), (60, 196), (60, 224), (0, 236), (-50, 224)]], light=[[(-30, 24), (-6, 34), (2, 80), (-26, 74)]])
    for yy in (66, 94, 122, 150):
        p.stroke([(-14, yy), (8, yy + 7), (30, yy)], 4, M.gold[2], taper=(.8, .8))
    panel(p, [(-86, 40, 1), (-70, 28, 1), (64, 186, 1), (56, 204, 1)], 'lea', shade=[[(-86, 46), (60, 200), (56, 210), (-90, 50)]])
    panel(p, [(-20, 96, 1), (4, 88, 1), (16, 112, 1), (-8, 122, 1)], 'steel', shade=[[(0, 90), (20, 110), (-6, 124), (4, 108)]], line=2.2)
    p.part([(-32, -30, 1), (-30, 6), (6, 60, 1), (42, 6), (44, -30, 1)], S[2], shade=[[(-40, -40), (50, -40), (44, 4), (22, 0), (8, -10), (-6, -12), (-40, -20)], [(20, 10), (40, 0), (10, 60), (6, 40)]], shadow=S[1], line=0)
    p.stroke([(-31, 2), (6, 60)], 2.6, taper=(1, 1)); p.stroke([(42, 2), (6, 60)], 2.6, taper=(1, 1))
    near = [(-98, 8, 1), (-56, -20), (-34, -18, 1), (-46, 60), (-34, 150), (-30, 228), (-34, 300, 1), (-76, 300, 1), (-72, 220), (-96, 120)]
    far = [(92, 4, 1), (62, -18), (44, -18, 1), (62, 60), (54, 150), (54, 230), (60, 300, 1), (78, 300, 1), (74, 215), (90, 120)]
    p.part(near, C[2], shadow=C[1], line=3, shade=[[(-52, 60), (-42, 150), (-34, 300), (-20, 300), (-28, 60)], [(-100, 100), (-74, 150), (-66, 224), (-80, 230), (-100, 150)]], light=[[(-88, 30), (-72, 40), (-74, 100), (-84, 90)]], lit=C[3])
    p.part(far, C[2], shadow=C[1], line=3, shade=[[(60, -10), (100, 10), (100, 310), (66, 310), (66, 200), (74, 100)]])
    p.part([(-60, -26, 1), (-36, -30), (-28, -12), (-44, 62, 1), (-84, 44, 1), (-70, 26, 1), (-88, 18)], C[3], shadow=C[1], shade=[[(-46, -26), (-28, -20), (-40, 64), (-52, 50)]], line=2.8)
    p.part([(66, -24, 1), (44, -28), (38, -12), (60, 60, 1), (86, 40, 1), (76, 24, 1), (88, 14)], C[2], shadow=C[1], shade=[[(50, -26), (90, -20), (90, 50), (66, 54), (60, 10)]], line=2.8)
    p.stroke([(-34, -16), (-46, 60), (-34, 150), (-30, 228), (-34, 300)], 6, M.gold[2], taper=(1, 1)); p.stroke([(46, -14), (62, 60), (54, 150), (54, 230), (60, 300)], 5, M.gold[1], taper=(1, 1))


def coat(p, s):
    b = s.back
    w = s.wind
    n = s.on_torso(-34 if not b else 20, 6)
    if not b:
        scarf(p, [(n[0], n[1]), (n[0] - 78, n[1] + 26 - w * .5), (n[0] - 150, n[1] - 6 + w * .2), (n[0] - 236 - w, n[1] + 30), (n[0] - 316 - w, n[1] - 8 - w * .3)], w=38)
        skirt(p, s, 0, (-76, 76), 400, 250, 'accent', seed=5, tails=4)
    leg(p, s, True, 'under', plate='steel')
    arm(p, s, True)
    e, h = s.far_elbow, wrist(s.far_elbow, s.far_hand); bracer(p, e, h, far=True); hand(p, s.far_hand, hand_rot(s, True), far=True, open_=not s.two and s.state in ('idle', 'walk', 'hit', 'death'))
    leg(p, s, False, 'under', plate='steel')
    torso_space(p, s); coat_chest(p, b); p.pop()
    if b:
        skirt(p, s, 0, (-78, 78), 392, 230, 'cloth', seed=12, tails=5)
        belt(p, *s.on_torso(0, 224), s.lean, back=True)
        scarf(p, [(n[0] - 20, n[1] - 16), (n[0] - 70, n[1] + 40), (n[0] - 90 - w * .6, n[1] + 130), (n[0] - 130 - w, n[1] + 210)], w=36)
    else:
        skirt(p, s, 1, (48, 80), 372, 70, 'cloth', seed=9, far=False, tails=2, hem=True)
        skirt(p, s, -1, (-80, -38), 384, 140, 'cloth', seed=11, tails=3, hem=True)
        belt(p, *s.on_torso(0, 218), s.lean)
    e, h = arm(p, s, False); bracer(p, e, h)
    hand(p, s.near_hand, s.wa, open_=False)
    x, y = s.near_sh
    a = math.degrees(math.atan2(s.near_elbow[1] - y, s.near_elbow[0] - x)) - 90
    behind_arm(p, s, False); seat(p, s, False)
    pauldron(p, x + (10 if not b else -10), y - 16, max(-34, min(34, a * .45)) - (0 if b else 8), .80, plates=2); p.c.restore()


def hand_rot(s, far):
    e, h = (s.far_elbow, s.far_hand) if far else (s.near_elbow, s.near_hand)
    if s.two and far:
        return s.wa
    return math.degrees(math.atan2(h[1] - e[1], h[0] - e[0])) - 90


def robe_chest(p, s, back):
    """A fitted bodice under an open mantle, high collar, gold edging."""
    C, U = M.cloth, M.under
    if back:
        p.part([(-88, 8), (-36, -26), (36, -26), (88, 8), (78, 110), (58, 200), (70, 300, 1), (-70, 300, 1), (-58, 200), (-78, 110)], C[2], shadow=C[1], line=3, lit=C[3],
               shade=[[(26, -30), (100, 0), (100, 310), (34, 310), (40, 190), (40, 90)], [(-66, 180), (0, 200), (66, 176), (70, 214), (0, 226), (-66, 212)]], light=[[(-78, 14), (-44, -10), (-40, 8), (-70, 44)]])
        p.stroke([(-84, 30), (-40, 66), (0, 84), (40, 66), (84, 30)], 7, M.gold[2], taper=(1, 1)); p.stroke([(0, 84), (0, 200)], 5, M.gold[1], taper=(1, .3))
        return
    p.part([(-84, 8), (-36, -22), (40, -22), (82, 6), (74, 100), (54, 196), (62, 300, 1), (-54, 300, 1), (-52, 196), (-78, 100)], U[2], shadow=U[1], line=3, lit=U[3],
           shade=[[(18, -20), (90, 0), (90, 310), (26, 310), (22, 200), (40, 120), (14, 60)], [(-64, 120), (-20, 136), (26, 126), (20, 150), (-30, 152), (-70, 140)]], light=[[(-54, 56), (-26, 50), (-8, 76), (-30, 104), (-54, 92)]])
    p.part([(-24, -30, 1), (-20, 10), (6, 46, 1), (34, 10), (38, -30, 1)], M.skin[2], shade=[[(-30, -40), (46, -40), (40, 2), (20, -4), (4, -14), (-26, -18)]], shadow=M.skin[1], line=0)
    for y in (70, 100, 130, 160):
        p.stroke([(-10, y), (8, y + 8), (28, y)], 4, M.gold[2], taper=(.8, .8))
    # mantle fronts
    p.part([(-90, 8, 1), (-50, -22), (-24, -26, 1), (-30, 40), (-54, 120), (-50, 210), (-60, 300, 1), (-76, 300, 1), (-66, 200), (-88, 110)], C[2], shadow=C[1], line=2.8, lit=C[3], shade=[[(-40, -26), (-20, -26), (-34, 60), (-60, 150), (-60, 90)]], light=[[(-80, 24), (-60, 20), (-68, 90), (-78, 80)]])
    p.part([(86, 6, 1), (60, -20), (38, -26, 1), (46, 40), (62, 120), (56, 210), (62, 300, 1), (78, 300, 1), (70, 200), (84, 110)], C[1], shadow=C[0], line=2.8, shade=[[(66, -10), (96, 0), (96, 300), (70, 300), (72, 120)]])
    p.stroke([(-26, -24), (-31, 40), (-54, 120), (-50, 210), (-60, 300)], 7, M.gold[2], taper=(1, 1)); p.stroke([(40, -24), (47, 40), (62, 120), (56, 210), (62, 300)], 5, M.gold[1], taper=(1, 1))
    p.part([(-20, 26, 1), (6, 40), (32, 26, 1), (28, 44), (6, 58), (-16, 44)], M.gold[3], line=2); p.part([(-2, 40, 1), (6, 34, 1), (14, 42, 1), (6, 62, 1)], M.glow[2], line=2, line_col=M.glow[0])


def bell_sleeve(p, s, far):
    """Tight at the shoulder, wide at the wrist, lined in the accent colour."""
    sh, el, ha = (s.far_sh, s.far_elbow, s.far_hand) if far else (s.near_sh, s.near_elbow, s.near_hand)
    limb(p, sh, el, 34, 27, 'cloth', far, folds=SLEEVE)
    limb(p, el, wrist(el, ha), 18, 15, 'under', far, lit=False)
    e, w = A(el), A(ha); v = w - e; L = max(np.hypot(*v), 1); v = v / L; n = np.array([v[1], -v[0]]); n = n if n[1] < 0 else -n          # n points up, so the cloth hangs the other way
    end = e + v * L * .80; hang = 74 if abs(v[0]) > .35 else 44
    down = np.array([-s.wind * .5, hang])
    d, c, l = tone('cloth', far)
    a = M.accent
    p.part([tuple(end + n * 20), tuple(end + v * 10), tuple(end - n * 20 + down * .5), tuple(end + down + v * 4), tuple(end + down * .8 - v * 30), tuple(end - v * 26)], a[1], line=2.4)
    p.part([(*(e + n * 28), 1), tuple(e + v * L * .4 + n * 25), (*(end + n * 23), 1), tuple(end + v * 2 - n * 4), (*(end + down - v * 8), 1), tuple(e + v * L * .35 + down * .7), tuple(e - n * 28)], c, shadow=d, line=2.8, lit=l,
           shade=[[tuple(e - n * 40), tuple(e + v * L * .3 + down * .2), tuple(end + down * .55 - v * 16), tuple(end + down * 1.2), tuple(e + down * 1.2)], [tuple(e + v * L * .5 + n * 8), tuple(end - v * 10 + down * .3), tuple(end - v * 20 + down * .3)]],
           light=[] if far else [[tuple(e + n * 30 + v * 8), tuple(end + n * 26 - v * 20), tuple(end + n * 12 - v * 26), tuple(e + n * 16 + v * 10)]])
    p.stroke([tuple(end + n * 22), tuple(end + v * 2 - n * 4), tuple(end + down - v * 8)], 7, M.gold[2 if not far else 1], taper=(1, 1))


def robe(p, s):
    b = s.back; k = s.build['wide']
    if not b:
        skirt(p, s, 0, (-64 * k, 64 * k), 490, 250, 'cloth', seed=15, tails=5, far=True)
    leg(p, s, True, 'under', r=(38, 27), boot_top=.05); bell_sleeve(p, s, True)
    hand(p, s.far_hand, hand_rot(s, True), 'skin', True, open_=not s.two, s=.86)
    leg(p, s, False, 'under', r=(38, 27), boot_top=.05)
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(s.build['wide'] / .86, s.build['spine'] / .955 * .955); robe_chest(p, s, b); p.pop()
    if b:
        skirt(p, s, 0, (-66 * k, 66 * k), 496, 230, 'cloth', seed=16, tails=6)
    else:
        skirt(p, s, 0, (-30 * k, 36 * k), 250, 30, 'under', seed=17, tails=2, wind=.5)
        skirt(p, s, 1, (46 * k, 68 * k), 440, 80, 'cloth', seed=18, tails=2, hem=True)
        skirt(p, s, -1, (-68 * k, -36 * k), 450, 140, 'cloth', seed=19, tails=3, hem=True)
    belt(p, *s.on_torso(0, 206), s.lean, 64 * k, 'gold', None, back=b)
    bell_sleeve(p, s, False)
    hand(p, s.near_hand, s.wa, 'skin', s=.9)
