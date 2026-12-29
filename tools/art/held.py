"""Weapons and shields. A weapon is drawn with the hand at the origin and its business end up; the rig turns it to the arm's angle.
The gloved hand is drawn over the grip here, so the fingers always close round it."""
from parts import *
from pix import UNIT


def hilt(p, bent=False):
    """Grip, drooping guard and a wheel pommel with a stone: shared by the sword and what is left of a broken one."""
    g = M.gold
    panel(p, [(-9, -44, 1), (9, -44, 1), (10, 62, 1), (-10, 62, 1)], 'lea', line=2, shade=[[(2, -50), (30, -50), (30, 70), (2, 70)]])
    r = 26 if bent else 0
    p.part([(-66, -66 + r, 1), (-52, -72 + r), (-14, -56), (14, -56), (52, -72), (66, -66, 1), (58, -48), (14, -32), (-14, -32), (-58, -48 + r)], g[2], line=2.6,
           shade=[[(-70, -50 + r), (0, -42), (70, -56), (70, -20), (-70, -20)]], shadow=g[1], light=[[(-62, -66 + r), (-14, -54), (6, -54), (6, -47), (-20, -46), (-56, -58 + r)]], lit=g[4])
    p.part([(0, 54), (18, 62), (21, 78), (10, 94), (-10, 94), (-21, 78), (-18, 62)], g[2], shade=[[(4, 50), (30, 54), (30, 100), (-6, 100)]], shadow=g[1], line=2.4)
    p.fill([(-2, 68), (7, 77), (-2, 86), (-10, 77)], M.accent[3])


def sword(p, L=470, glow=False):
    """An arming sword: broad at the guard, a short fuller, one bright edge."""
    B = M.glow if glow else M.steel
    blade = [(-19, -46, 1), (-17, -L * .5), (-13, -L * .87, 1), (0, -L, 1), (13, -L * .87, 1), (17, -L * .5), (19, -46, 1)]
    p.part(blade, B[3], shade=[[(3, -30, 1), (3, -L * .86, 1), (0, -L - 8, 1), (50, -L, 1), (50, -30, 1)]], shadow=B[2], light=[[(-40, -40, 1), (-11, -40, 1), (-8, -L * .86, 1), (0, -L - 4, 1), (-40, -L, 1)]], lit=B[4],
           line=2.6, line_col=B[1] if glow else INK)
    p.stroke([(0, -52), (0, -L * .52)], 9, B[1], taper=(1, .3), peak=.1)
    hilt(p)


def staff(p, L=384):
    """A dark shaft that opens into a gold crescent; the crystal floats in it and touches nothing. A paper charm hangs from the neck."""
    panel(p, [(-11, -L + 90, 1), (11, -L + 90, 1), (10, 306, 1), (0, 328, 1), (-10, 306, 1)], 'lea', step=3, shade=[[(1, -L), (16, -L), (16, 340), (1, 340)]])
    for y in (-54, 58, 282):
        panel(p, [(-15, y, 1), (15, y, 1), (15, y + 16, 1), (-15, y + 16, 1)], 'gold', line=2, shade=[[(2, y - 4), (30, y - 4), (30, y + 20), (2, y + 20)]])
    u = M.under
    p.part([(12, -L + 124, 1), (34, -L + 128, 1), (40, -L + 206, 1), (30, -L + 196, 1), (18, -L + 212, 1)], u[4], shade=[[(28, -L + 120), (50, -L + 120), (50, -L + 214), (32, -L + 214)]], shadow=u[3], line=2.2)
    p.stroke([(23, -L + 142), (27, -L + 184)], 8, M.accent[2], taper=(1, 1))
    g = M.gold
    p.part([(-14, -L + 118, 1), (14, -L + 118, 1), (18, -L + 84), (52, -L + 54), (66, -L + 4), (54, -L - 46), (30, -L - 82, 1), (38, -L - 30), (38, -L + 14), (20, -L + 46), (0, -L + 56, 1), (-20, -L + 46), (-38, -L + 14), (-38, -L - 24), (-26, -L - 62, 1), (-50, -L - 34), (-66, -L + 8), (-52, -L + 54), (-18, -L + 84)],
           g[2], shade=[[(2, -L + 130), (4, -L + 60), (30, -L + 50), (52, -L + 4), (40, -L - 90), (90, -L - 60), (90, -L + 130)]], shadow=g[1], light=[[(-64, -L + 10), (-48, -L - 28), (-30, -L - 60), (-40, -L - 24), (-46, -L + 14), (-34, -L + 50), (-48, -L + 50)]], lit=g[4], line=2.6)
    c = M.glow
    p.part([(2, -L - 66, 1), (24, -L - 14, 1), (2, -L + 34, 1), (-20, -L - 14, 1)], c[3], shade=[[(2, -L - 80, 1), (40, -L - 14, 1), (2, -L + 44, 1)]], shadow=c[2], light=[[(-18, -L - 18), (2, -L - 60), (0, -L - 14), (-8, -L - 2)]], lit=c[4], line=2.4, line_col=c[1])


WEAPONS = dict(sword=sword, staff=staff)        # name -> draw(pen); sets/arms.py adds the rest
SHIELDS = {}                    # name -> draw(pen, back); origin at the far hand, upright
BOW = None                      # the bow's own drawing, which can be bent

# How far along a weapon a second hand may close, from the first: up toward the point, down toward the butt. Others are held in one.
SECOND = dict(spear=(230, 200), fork=(200, 200), staff=(210, 200), crook=(200, 200), greatsword=(0, 104), axe=(0, 110), pick=(0, 110), hammer=(0, 130), club=(0, 62))
POLES = ('spear', 'fork', 'staff', 'crook')


def shield(p, s, kind):
    x, y = s.far_hand; p.push(x, y, s.lean * .5); SHIELDS[kind](p, s.back); p.pop()


def direction(a, b):
    """The weapon angle that points from a to b: 0 up, 90 forward."""
    return math.degrees(math.atan2(b[0] - a[0], a[1] - b[1]))


def hold(s, kind):
    """(angle, how far the weapon slides down through the hand, the second hand or None)."""
    wa, slide, near, far = s.wa, 0.0, s.near_hand, s.far_hand
    lance = kind in ('spear', 'fork')
    if kind in POLES and s.state == 'idle':                       # at rest a pole stands on its butt
        return (4 if not s.back else -4), max(0.0, -near[1] - 326), None
    if s.state == 'idle' and s.build['hunch']:                    # a goblin's hands hang so low that its weapon has to point backward
        a = 90 - math.degrees(math.asin(min(.9, max(0.0, -near[1] - 30) / 400)))
        wa = 180 + a if not s.back else 180 - a
    if s.state == 'ready' and s.build['hunch'] and kind != 'bow':
        wa = 82 if not s.back else 60                              # under the chin, not through it
    if kind == 'crook' and s.state == 'shoot':
        wa = 40
    if kind == 'bow' and s.state == 'ready':
        wa = 66 if not s.back else 52                              # low across the body, clear of the face
    if kind == 'crossbow':
        if s.state == 'shoot' and math.hypot(far[0] - near[0], far[1] - near[1]) > 60:
            wa = max(70, min(110, direction(near, far))) if not s.back else max(40, min(90, direction(near, far)))
            return wa, -20, (near[0] + math.sin(math.radians(wa)) * 130, near[1] - math.cos(math.radians(wa)) * 130)
        if s.state == 'ready':
            wa = 66 if not s.back else 52
    if kind == 'pick' and s.state == 'death' and abs(s.rot) > 80:
        wa = 6                                                     # its point would dig out of the picture
    if kind == 'greatsword' and s.state == 'weapon_swing' and s.frame in (1, 2):
        slide = -84                                                # choked down to the pommel, so the long grip stays off the face
    two = s.two
    if lance and s.state == 'ready':
        if s.back:
            return 72, -60, None
        two = True
    if not two or kind not in SECOND:
        return wa, slide, None
    ends = [direction(near, far), direction(far, near)]
    turn = min(((e - wa + 180) % 360 - 180 for e in ends), key=abs)
    if abs(turn) <= 46 and kind in POLES:                         # lay the shaft through both hands
        wa += turn * .9
    r = math.radians(wa); up = (math.sin(r), -math.cos(r))
    d = (far[0] - near[0]) * up[0] + (far[1] - near[1]) * up[1]
    hi, lo = SECOND[kind]
    d = min(max(d, -lo), hi)
    if abs(d) < 60 or not hi:
        d = -max(60, min(lo, abs(d))) if not hi or d <= 0 else 60
    return wa, slide, (near[0] + up[0] * d, near[1] + up[1] * d)


def draw_bow(p, s):
    """The bow sits in the far hand and bends with the string; the main hand is on the string."""
    (x, y), (nx, ny) = s.far_hand, s.near_hand
    k = 1.0 if not s.back else .72
    bend = min(1.0, max(0.0, (s.pull or 0) / 11))
    rot = direction(s.near_hand, s.far_hand) - 90 if bend > .3 and math.hypot(x - nx, y - ny) > 90 else (s.wa - 90) * .5
    rot = max(-24.0, min(24.0, rot))
    r = math.radians(-rot); dx, dy = nx - x, ny - y
    pull = (dx * math.cos(r) - dy * math.sin(r), dx * math.sin(r) + dy * math.cos(r))
    p.push(x, y, rot); BOW(p, bend, pull if bend > .02 else None, s.nock and (bend > .02 or s.frame > 0), k); p.pop()
    return rot


def draw(p, s, kind, grip=None, second=True):
    """grip(pen, at, angle) draws the closed hand; goblins bring their own."""
    grip = grip or hand
    if kind == 'bow' and s.state == 'shoot':
        rot = draw_bow(p, s); grip(p, s.far_hand, rot); grip(p, s.near_hand, rot + 6); return
    x, y = s.near_hand; wa, slide, other = hold(s, kind)
    p.push(x, y, wa); p.push(0, slide); WEAPONS[kind](p); p.pop(); p.pop()
    if other and second:
        grip(p, other, wa)
    grip(p, s.near_hand, wa)
