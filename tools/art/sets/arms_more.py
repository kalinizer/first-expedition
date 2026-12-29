"""The weapons of round 6. Same rules as arms.py: the hand is the origin, up is the business end."""
import held
from parts import *
from sets.arms import S, blade, band, shaft, ring


def sabre(p, L=300):
    """Short, curved and quick, a closed guard over the knuckles. They come in pairs: the other one is a shield as far as the game knows."""
    blade(p, [(-15, -34, 1), (-20, -L * .45), (-14, -L * .78), (22, -L, 1), (18, -L * .74), (10, -L * .42), (15, -34, 1)],
          [[(2, -30), (-3, -L * .45), (6, -L * .8), (24, -L - 6), (60, -L * .7), (50, -30)]], [[(-40, -40), (-13, -40), (-17, -L * .45), (-10, -L * .78), (18, -L - 4), (-40, -L)]])
    p.part([(-34, -44, 1), (30, -44, 1), (42, -20), (40, 26), (24, 50, 1), (16, 42), (28, 18), (26, -18), (14, -28), (-34, -28, 1)], M.gold[2], shade=[[(4, -34), (60, -34), (60, 60), (30, 50), (34, 0)]], shadow=M.gold[1], line=2.4)
    panel(p, [(-10, -30, 1), (10, -30, 1), (12, 44), (0, 56), (-12, 44)], 'under', step=3, line=2, shade=[[(1, -30), (20, -30), (20, 60), (1, 60)]])


def crossbow(p):
    """Seen from above: a stock to the shoulder, a steel bow across the front, a bolt in the groove."""
    for s in (-1, 1):
        p.stroke([(s * 118, -168), (0, -96)], 7, S[0], taper=(1, 1))
    panel(p, [(-13, -262, 1), (13, -262, 1), (15, -90), (13, 40), (26, 112, 1), (-20, 122, 1), (-13, 40), (-15, -90)], 'lea', step=2, line=2.4, shade=[[(2, -264), (40, -264), (40, 124), (4, 124)]])
    p.part([(-128, -160, 1), (-92, -212), (-40, -238), (0, -244), (40, -238), (92, -212), (128, -160, 1), (112, -158), (80, -192), (36, -214), (0, -219), (-36, -214), (-80, -192), (-112, -158)], S[2],
           shade=[[(0, -226), (60, -214), (130, -150), (130, -240), (90, -190), (0, -214)]], shadow=S[1], light=[[(-124, -164), (-90, -206), (-20, -236), (-20, -244), (-90, -220)]], lit=S[4], line=2.4)
    band(p, -240, 17, 24)
    p.stroke([(0, -98), (0, -276)], 8, M.under[3], taper=(1, 1))
    p.part([(-10, -272, 1), (0, -312, 1), (10, -272, 1)], S[3], line=2)
    band(p, -100, 15, 12, 'steel')


def wand(p, L=214):
    """No longer than a forearm: pale wood, three gold rings and a shard that is not quite attached."""
    shaft(p, -L + 34, 62, w=9, ramp='lea', bend=6, step=3)
    for y in (-46, -96, 44):
        band(p, y, 13, 11)
    c = M.glow
    p.part([(2, -L - 62, 1), (24, -L - 14, 1), (6, -L + 24, 1), (-18, -L - 8, 1)], c[3], shade=[[(4, -L - 70, 1), (40, -L - 14, 1), (6, -L + 34, 1)]], shadow=c[2], light=[[(-18, -L - 10), (2, -L - 58), (1, -L - 12), (-8, -L - 2)]], lit=c[4], line=2.4)


def wraps(p):
    """Only cloth and studs. The fist itself is drawn over the grip, so these sit just past the knuckles."""
    a = M.accent
    p.part([(-26, -34, 1), (30, -36, 1), (36, -10), (34, 34), (-20, 38, 1), (-30, 6)], a[2], shade=[[(6, -40), (50, -40), (50, 50), (0, 44)]], shadow=a[1], line=2.4)
    p.stroke([(-28, 32), (-52, 62), (-44, 96)], 11, a[2], taper=(1, .5)); p.stroke([(-20, 34), (-26, 78)], 10, a[1], taper=(1, .5))
    for y in (-26, -6, 14):
        p.part([(28, y - 7, 1), (42, y, 1), (28, y + 7, 1)], S[3], line=1.8)


def other_hand(draw):
    """The second of a pair, in the hand a shield would use: point up and forward, closed fist over it."""
    def both(p, back):
        p.push(0, 0, 38 if not back else -30); draw(p); p.pop(); hand(p, (0, 0), 38 if not back else -30)
    return both


def register(cast):
    held.WEAPONS.update(sabre=sabre, crossbow=crossbow, wand=wand, wraps=wraps)
    held.SHIELDS.update(sabre=other_hand(sabre), wraps=other_hand(wraps))
    held.SECOND.update(crossbow=(130, 0))
