"""Weapons and shields. A weapon is drawn with the hand at the origin and its business end up; the rig turns it to the arm's angle.
The gloved hand is drawn over the grip here, so the fingers always close round it."""
from parts import *
from pix import UNIT


def sword(p, L=470, glow=False):
    B = M.glow if glow else M.steel
    blade = [(-13, -46, 1), (-12, -L * .5), (-10, -L * .86), (2, -L - 26, 1), (11, -L * .84), (13, -L * .5), (13, -46, 1)]
    p.part(blade, B[4], shade=[[(1, -30), (1, -L), (2, -L - 40), (30, -L * .8), (30, -30)]], shadow=B[3], line=2.6, line_col=B[1] if glow else INK)
    p.stroke([(0, -52), (0, -L * .62)], 4.4, B[2], taper=(1, .1), peak=.1)
    panel(p, [(-7, -46, 1), (7, -46, 1), (8, 60, 1), (-8, 60, 1)], 'lea', line=2)
    p.part([(-52, -52), (-44, -60), (-12, -56), (0, -64), (12, -56), (44, -60), (52, -52), (44, -44), (12, -42), (0, -34), (-12, -42), (-44, -44)], M.steel[2], shade=[[(-60, -48), (60, -50), (60, -30), (-60, -30)]], shadow=M.steel[1], line=2.4)
    p.part([(-10, 60), (0, 55), (10, 60), (12, 72), (0, 82), (-12, 72)], M.steel[2], line=2.2)


def staff(p, L=470):
    """A dark shaft with a floating crystal held in a gold crescent."""
    panel(p, [(-9, -L + 90, 1), (9, -L + 90, 1), (8, 300, 1), (0, 326, 1), (-8, 300, 1)], 'lea', shade=[[(1, -L), (14, -L), (14, 330), (1, 330)]], light=[[(-9, -L), (-5, -L), (-5, 300), (-9, 300)]])
    for y in (-L + 110, -60, 60, 276):
        panel(p, [(-13, y, 1), (13, y, 1), (13, y + 14, 1), (-13, y + 14, 1)], 'gold', line=2)
    g = M.gold
    p.part([(-10, -L + 96, 1), (10, -L + 96, 1), (30, -L + 60), (54, -L - 10), (30, -L - 86, 1), (36, -L - 16), (12, -L + 36), (-12, -L + 36), (-36, -L - 16), (-30, -L - 86, 1), (-54, -L - 10), (-30, -L + 60)], g[2], shade=[[(0, -L + 100), (60, -L), (30, -L - 90), (44, -L), (10, -L + 60)]], shadow=g[1], light=[[(-50, -L), (-34, -L - 70), (-42, -L), (-26, -L + 44)]], lit=g[4], line=2.6)
    c = M.glow
    p.part([(0, -L - 84, 1), (20, -L - 34, 1), (0, -L + 16, 1), (-20, -L - 34, 1)], c[3], shade=[[(0, -L - 90), (24, -L - 34), (0, -L + 20)]], shadow=c[2], light=[[(-14, -L - 40), (0, -L - 76), (0, -L - 36)]], lit=c[4], line=2.4, line_col=c[1])


WEAPONS = dict(sword=sword, staff=staff)
SHIELDS = {}                    # name -> draw(pen, back); origin at the far hand, upright


def shield(p, s, kind):
    x, y = s.far_hand; p.push(x, y, s.lean * .5); SHIELDS[kind](p, s.back); p.pop()



def draw(p, s, kind):
    x, y = s.near_hand; p.push(x, y, s.wa); WEAPONS[kind](p); p.pop(); hand(p, s.near_hand, s.wa)
    if s.two:
        r = math.radians(s.wa); d = 74
        hand(p, (x - math.sin(r) * d, y + math.cos(r) * d) if s.state != 'attack' else s.far_hand, s.wa)
