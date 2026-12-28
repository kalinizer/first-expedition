"""Weapons and shields beyond the plain sword and staff (those are in held.py). The hand is the origin, up is the business end, one game
pixel is 8 units. Every weapon has one thing you remember it by, and all of them stay apart when filled black.
Reach above the hand stays under 470, below it under 330, so no pose leaves the cell."""
import math
import held
from parts import *

S = M.steel


def shaft(p, top, low, w=9, ramp='lea', bend=0, step=2):
    """A straight or slightly crooked pole. One lit edge on the left, shadow on the right."""
    q = lambda t: bend * math.sin(t * math.pi)
    ys = [top + (low - top) * i / 4 for i in range(5)]
    left = [(q(i / 4) - w, y) for i, y in enumerate(ys)]; right = [(q(i / 4) + w, y) for i, y in enumerate(ys)]
    left[0] += (1,); right[0] += (1,); left[-1] += (1,); right[-1] += (1,)
    sh = [(q(i / 4) + w * .15, y) for i, y in enumerate(ys)]
    panel(p, right + left[::-1], ramp, step=step, line=2, shade=[sh + [(60, low), (60, top)]])


def band(p, y, w=13, h=14, ramp='gold', x=0):
    panel(p, [(x - w, y, 1), (x + w, y, 1), (x + w, y + h, 1), (x - w, y + h, 1)], ramp, line=2, shade=[[(x + 1, y - 2), (x + 40, y - 2), (x + 40, y + h + 2), (x + 1, y + h + 2)]])


def blade(p, pts, dark, light, line=2.6, base=3, shadow=2, lit=4):
    """Steel: a lit plane, a shadow plane, a glint along the edge."""
    p.part(pts, S[base], shade=dark, shadow=S[shadow], light=light, lit=S[lit], line=line)


# ------------------------------------------------------------------ blades
def greatsword(p, L=470):
    """A slab of steel with a clipped point, lugs above the guard and a strip of cloth knotted on the ricasso."""
    b = [(-30, -40, 1), (-30, -96, 1), (-50, -122, 1), (-33, -132, 1), (-38, -L * .60, 1), (-36, -L * .86, 1), (2, -L, 1), (36, -L * .78, 1), (38, -L * .5, 1), (33, -132, 1), (50, -122, 1), (30, -96, 1), (30, -40, 1)]
    blade(p, b, [[(8, -36, 1), (8, -L * .78, 1), (2, -L - 10, 1), (80, -L, 1), (80, -30, 1)]], [[(-60, -140, 1), (-30, -140, 1), (-28, -L * .84, 1), (6, -L - 4, 1), (-60, -L, 1)]])
    p.fill([(-9, -112, 1), (9, -112, 1), (7, -L * .66, 1), (0, -L * .72, 1), (-7, -L * .66, 1)], S[1])                   # the fuller
    p.fill([(-9, -112, 1), (-1, -112, 1), (-1, -L * .69, 1), (-7, -L * .66, 1)], S[0])
    panel(p, [(-10, -30, 1), (10, -30, 1), (9, 128, 1), (-9, 128, 1)], 'lea', line=2, shade=[[(2, -30), (30, -30), (30, 130), (2, 130)]])
    for y in (44, 72, 100):
        p.stroke([(-12, y + 8), (12, y - 4)], 7, M.lea[0], taper=(1, 1))
    g = [(-96, -58, 1), (-84, -66), (-30, -52), (30, -52), (84, -66), (96, -58, 1), (86, -36), (30, -26), (-30, -26), (-86, -36)]
    p.part(g, S[2], shadow=S[1], line=2.6, shade=[[(-100, -44), (0, -38), (100, -46), (100, -10), (-100, -10)]], light=[[(-92, -62), (-30, -54), (20, -54), (20, -46), (-30, -45), (-90, -54)]], lit=S[3])
    p.part([(0, 120), (19, 136), (13, 160), (0, 172, 1), (-13, 160), (-19, 136)], M.gold[2], shade=[[(3, 116), (30, 120), (20, 176), (3, 176)]], shadow=M.gold[1], line=2.4)
    a = M.accent
    p.part([(-32, -98, 1), (32, -90, 1), (32, -74, 1), (-32, -82, 1)], a[2], shade=[[(4, -110), (40, -100), (40, -60), (4, -66)]], shadow=a[1], line=2)
    p.part([(22, -96, 1), (52, -100), (84, -72), (110, -78, 1), (92, -48), (62, -56), (24, -74, 1)], a[2], shade=[[(40, -78), (70, -62), (120, -70), (90, -30), (30, -50)]], shadow=a[1], line=2.2)
    p.part([(20, -84, 1), (44, -66), (58, -30), (80, -6, 1), (52, -4), (36, -36), (18, -60, 1)], a[1], line=2.2)


def knife(p, L=196):
    """A hunter's knife: deep belly, clipped back, a ring at the end of the grip."""
    blade(p, [(-15, -32, 1), (-14, -L * .56, 1), (-2, -L * .70), (16, -L, 1), (30, -L * .66), (28, -L * .36), (15, -32, 1)],
          [[(-20, -26), (-20, -L * .6), (0, -L * .72), (16, -L - 6), (12, -L * .6), (6, -26)]], [[(18, -40), (22, -L * .5), (17, -L), (50, -L * .7), (44, -30)]])
    panel(p, [(-25, -40, 1), (22, -40, 1), (22, -27, 1), (-25, -27, 1)], 'gold', line=2)
    panel(p, [(-10, -28, 1), (10, -28, 1), (12, 40), (9, 58, 1), (-9, 58, 1)], 'under', step=3, line=2, shade=[[(1, -30), (20, -30), (20, 60), (1, 60)]])
    ring(p, 0, 72, 17, 8, S)


def ring(p, x, y, r, w, ramp):
    n = [(x + r * math.cos(a), y + r * math.sin(a)) for a in [i * math.pi / 5 for i in range(11)]]
    p.stroke(n, w + 5, ramp[0], taper=(1, 1)); p.stroke(n, w, ramp[2], taper=(1, 1))
    p.stroke(n[5:9], w * .8, ramp[3], taper=(1, 1))


def stub(p, L=216):
    """What is left of a sword: the good hilt, a hand of blade and a break with teeth. Rust where it cracked."""
    b = [(-20, -46, 1), (-20, -L * .66, 1), (-10, -L * .60, 1), (-6, -L * .84, 1), (4, -L * .74, 1), (14, -L, 1), (20, -L * .70, 1), (21, -46, 1)]
    blade(p, b, [[(3, -30, 1), (3, -L, 1), (60, -L, 1), (60, -30, 1)]], [[(-40, -40, 1), (-40, -L, 1), (-11, -L, 1), (-11, -40, 1)]])
    p.stroke([(6, -L * .70), (-1, -L * .52), (6, -L * .40)], 8, S[0], taper=(1, .3))
    p.part([(-24, -34, 1), (24, -34, 1), (22, -78, 1), (8, -64), (-6, -84), (-22, -62, 1)], M.under[3], shade=[[(4, -20), (4, -120), (30, -120), (30, -20)]], shadow=M.under[2], line=0)
    held.hilt(p, bent=True)


# ------------------------------------------------------------------ poles
def spear(p, L=470):
    """A long leaf on an ash shaft, two hooks at the socket and a red horse tail under them."""
    shaft(p, -L + 130, 318, 10, 'under', step=3)
    panel(p, [(-10, 286, 1), (10, 286, 1), (0, 330, 1)], 'steel', line=2)
    a = M.accent
    p.part([(-11, -L + 146, 1), (11, -L + 146, 1), (15, -L + 176), (34, -L + 206), (44, -L + 252, 1), (28, -L + 232, 1), (22, -L + 268, 1), (10, -L + 238, 1), (-2, -L + 284, 1), (-10, -L + 236, 1), (-26, -L + 256, 1), (-26, -L + 212), (-14, -L + 178)], a[2],
           shade=[[(4, -L + 140), (50, -L + 150), (60, -L + 270), (16, -L + 290), (12, -L + 210)], [(-14, -L + 262, 1), (-4, -L + 196, 1), (0, -L + 262, 1)]], shadow=a[1], light=[[(-30, -L + 210), (-12, -L + 170), (-6, -L + 176), (-18, -L + 224)]], lit=a[3], line=2.4)
    b = [(-10, -L + 128, 1), (-13, -L + 104), (-29, -L + 74), (0, -L, 1), (29, -L + 74), (13, -L + 104), (10, -L + 128, 1)]
    blade(p, b, [[(2, -L + 140), (2, -L - 6), (50, -L), (50, -L + 140)]], [[(-22, -L + 78), (0, -L - 2), (-6, -L + 60), (-12, -L + 92)]])
    for s in (-1, 1):
        p.part([(s * 8, -L + 116, 1), (s * 30, -L + 122), (s * 44, -L + 98, 1), (s * 40, -L + 132), (s * 8, -L + 144, 1)], S[2 if s < 0 else 1], line=2)
    band(p, -L + 126, 13, 20, 'gold')


def fork(p, L=450):
    """A farmer's pitchfork: three long tines out of a bowed yoke, on a branch that was never quite straight."""
    shaft(p, -L + 170, 324, 10.5, 'under', bend=9, step=3)
    for y in (-96, 214):
        p.fill([(-2, y), (10, y - 8), (12, y + 8), (2, y + 12)], M.under[1])                       # knots in the wood
    def tine(x0, x1, tip):
        p.part([(x0 - 10, -L + 150), (x1 - 9, -L + 100), (x1 - 8, tip + 40), (x1, tip, 1), (x1 + 8, tip + 40), (x1 + 10, -L + 104), (x0 + 10, -L + 164)], S[2], line=2.4,
               shade=[[(x1 + 1, tip - 5), (x1 + 30, tip), (x1 + 30, -L + 180), (x1 + 1, -L + 120)]], shadow=S[1], light=[[(x1 - 20, tip), (x1 - 2, tip), (x1 - 3, -L + 100), (x1 - 20, -L + 100)]], lit=S[3])
    tine(-18, -56, -L + 6); tine(18, 56, -L + 18); tine(0, 0, -L - 14)
    panel(p, [(-54, -L + 122), (0, -L + 142), (54, -L + 122), (40, -L + 152), (12, -L + 166, 1), (12, -L + 206, 1), (-12, -L + 206, 1), (-12, -L + 166, 1), (-40, -L + 152)], 'steel', line=2.4,
          shade=[[(2, -L + 130), (70, -L + 118), (60, -L + 180), (16, -L + 210), (2, -L + 210)]])
    band(p, -L + 206, 14, 34, 'lea')


def crook(p, L=470):
    """A shepherd's staff, curled over at the top, with a small bell."""
    shaft(p, -L + 150, 322, 10.5, 'under', step=3)
    pts = [(0, -L + 170), (-4, -L + 100), (4, -L + 40), (44, -L + 6), (88, -L + 24), (100, -L + 70), (76, -L + 104), (48, -L + 90), (54, -L + 62)]
    r = M.under
    p.stroke(pts, 27, r[0], taper=(1, .75), peak=.4); p.stroke(pts, 18, r[3], taper=(1, .6), peak=.4)
    p.stroke([(5, -L + 160), (3, -L + 100), (12, -L + 50), (46, -L + 14), (84, -L + 30), (92, -L + 68), (74, -L + 96)], 6, r[2], taper=(1, 1))
    band(p, -L + 150, 14, 34, 'lea')
    p.stroke([(76, -L + 108), (80, -L + 130)], 5, M.lea[1], taper=(1, 1))
    g = M.gold
    p.part([(80, -L + 122), (96, -L + 136), (100, -L + 160, 1), (62, -L + 160, 1), (66, -L + 136)], g[2], shade=[[(84, -L + 118), (110, -L + 120), (110, -L + 170), (84, -L + 170)]], shadow=g[1], line=2.2)
    p.fill([(74, -L + 160, 1), (88, -L + 160, 1), (81, -L + 172, 1)], g[0])


# ------------------------------------------------------------------ chopping and breaking
def axe(p, L=360):
    """One bearded bit that hangs far down the haft, an empty window behind it, a haft with a curve."""
    haft(p, L)
    b = [(4, -L + 26, 1), (44, -L + 18), (108, -L - 26, 1), (136, -L + 40), (132, -L + 112), (100, -L + 178, 1), (92, -L + 128), (58, -L + 98), (4, -L + 92, 1)]
    blade(p, b, [[(0, -L + 60), (60, -L + 54), (106, -L + 60), (100, -L + 190), (0, -L + 190)]],
          [[(104, -L - 40), (112, -L + 20), (114, -L + 104), (94, -L + 190), (170, -L + 180), (170, -L - 40)]], base=2, shadow=1)
    p.part([(-6, -L + 30, 1), (-40, -L + 40, 1), (-46, -L + 74, 1), (-6, -L + 86, 1)], S[2], shade=[[(-60, -L + 60), (0, -L + 58), (0, -L + 100), (-60, -L + 100)]], shadow=S[1], line=2.4)
    panel(p, [(-14, -L + 18, 1), (18, -L + 18, 1), (18, -L + 100, 1), (-14, -L + 100, 1)], 'steel', step=1, line=2.2)
    p.fill([(60, -L + 40), (72, -L + 50), (64, -L + 74), (52, -L + 62)], M.gold[2])


def haft(p, L, low=150, ramp='under'):
    pts = [(-11, -L, 1), (13, -L, 1), (6, -L * .55), (10, -40), (8, 60), (16, low - 24), (24, low, 1), (-8, low + 6, 1), (-8, 70), (-9, -40), (-14, -L * .5)]
    panel(p, pts, ramp, step=3, line=2.2, shade=[[(1, -L), (40, -L), (40, low + 10), (6, low + 10), (0, 40), (-3, -L * .5)]])
    for y in (-28, -8, 12, 32, 52, 72):
        p.stroke([(-13, y + 9), (12, y - 3)], 9, M.lea[2 if (y // 20) % 2 else 1], taper=(1, 1))


def pick(p, L=360):
    """A miner's pick: one long curved iron, a point on one side and a chisel on the other."""
    haft(p, L)
    b = [(-158, -L + 104, 1), (-116, -L + 38), (-50, -L + 4), (0, -L - 6), (56, -L + 4), (112, -L + 34), (150, -L + 78, 1), (128, -L + 96, 1), (92, -L + 66), (44, -L + 48), (0, -L + 44), (-52, -L + 50), (-104, -L + 72)]
    p.part(b, S[2], shadow=S[1], line=2.6, shade=[[(-170, -L + 120), (-108, -L + 58), (-50, -L + 30), (0, -L + 22), (60, -L + 32), (110, -L + 60), (140, -L + 100), (60, -L + 120)]],
           light=[[(-120, -L + 40), (-50, -L), (0, -L - 14), (40, -L - 6), (30, -L + 6), (0, -L + 4), (-50, -L + 14)], [(-164, -L + 110), (-140, -L + 66), (-128, -L + 74), (-150, -L + 104)], [(128, -L + 100), (118, -L + 88), (150, -L + 66), (160, -L + 84)]], lit=S[3])
    panel(p, [(-19, -L - 12, 1), (21, -L - 12, 1), (18, -L + 58, 1), (-16, -L + 58, 1)], 'steel', step=1, line=2.2)
    p.fill([(-10, -L - 24, 1), (12, -L - 24, 1), (10, -L - 6, 1), (-8, -L - 6, 1)], M.under[4])


def hammer(p, L=400):
    """A war hammer you feel in your own arms: a block of iron, gold straps, a beak behind."""
    haft(p, L, low=190, ramp='lea')
    y = -L + 14
    p.part([(-40, y + 26, 1), (-84, y + 30), (-128, y + 72, 1), (-86, y + 68), (-40, y + 82, 1)], S[2], shade=[[(-140, y + 60), (-80, y + 50), (-30, y + 56), (-30, y + 100), (-140, y + 100)]], shadow=S[1], line=2.6)
    p.part([(-44, y - 2, 1), (60, y - 2, 1), (74, y - 18, 1), (122, y - 18, 1), (130, y - 8, 1), (130, y + 114, 1), (122, y + 124, 1), (74, y + 124, 1), (60, y + 106, 1), (-44, y + 106, 1)], S[2], line=2.8,
           shade=[[(-50, y + 60, 1), (66, y + 60, 1), (80, y + 72, 1), (140, y + 72, 1), (140, y + 130, 1), (-50, y + 130, 1)], [(60, y - 4, 1), (74, y - 20, 1), (74, y + 126, 1), (60, y + 108, 1)]], shadow=S[1],
           light=[[(-40, y + 2, 1), (56, y + 2, 1), (56, y + 14, 1), (-40, y + 14, 1)], [(80, y - 14, 1), (118, y - 14, 1), (118, y + 0, 1), (80, y + 0, 1)]], lit=S[4])
    for x in (-26, 30):
        panel(p, [(x, y - 7, 1), (x + 19, y - 7, 1), (x + 19, y + 111, 1), (x, y + 111, 1)], 'gold', line=2.2, shade=[[(x - 4, y + 58), (x + 30, y + 58), (x + 30, y + 120), (x - 4, y + 120)]])
    panel(p, [(-8, y - 40, 1), (20, y - 40, 1), (24, y - 4, 1), (-12, y - 4, 1)], 'steel', step=1, line=2.2)
    p.part([(6, 180), (24, 194), (16, 216), (-4, 216), (-14, 196)], S[2], shade=[[(8, 176), (40, 180), (30, 220), (8, 220)]], shadow=S[1], line=2.4)


def club(p, L=350):
    """Half a tree root with nails through it and an iron hoop that does not quite fit."""
    b = [(-11, 84, 1), (13, 86, 1), (12, -40), (24, -130), (46, -L * .66), (40, -L * .84), (50, -L + 14), (16, -L - 8), (-8, -L + 6), (-34, -L + 2), (-44, -L * .78), (-34, -L * .60), (-24, -130), (-12, -40)]
    for x, y, a in ((40, -L * .58, 104), (44, -L * .86, 70), (-40, -L * .72, -84), (-28, -L * .50, -108), (8, -L + 2, 14), (-32, -L * .95, -44)):
        p.push(x, y, a); p.part([(-17, 14, 1), (17, 14, 1), (4, -46, 1), (-4, -46, 1)], S[4], shade=[[(4, -60), (30, -50), (30, 20), (4, 20)]], shadow=S[3], line=0); p.pop()
    r = M.under
    p.part(b, r[2], line=2.8, shadow=r[1], shade=[[(8, 90), (4, -100), (14, -L * .6), (10, -L - 10), (80, -L), (70, -100), (30, 90)]], light=[[(-46, -L * .8), (-32, -L), (-14, -L + 4), (-22, -L * .74), (-20, -140), (-40, -L * .6)]], lit=r[3])
    p.stroke([(-6, -L * .92), (-10, -L * .74), (0, -L * .60)], 8, r[1], taper=(.4, .4)); p.stroke([(2, -120), (-2, -80), (3, -40)], 7, r[1], taper=(.4, .4))
    panel(p, [(-33, -150, 1), (31, -168, 1), (32, -138, 1), (-29, -120, 1)], 'steel', step=2, line=2.4, shade=[[(2, -180), (50, -180), (50, -110), (2, -110)]])
    for y in (-20, 2, 24, 46):
        p.stroke([(-14, y + 10), (14, y - 4)], 11, M.lea[3 if y == 2 else 2], taper=(1, 1))


# ------------------------------------------------------------------ the bow
def bow(p, bend=0.0, string=None, nock=False, squeeze=1.0):
    """A recurve bow round the hand: limbs up and down, belly toward +x, the string behind it. bend 0 to 1 is how far it is drawn,
    string is where the fingers hold it (None: at rest). Only `draw_bow` passes these."""
    k = squeeze
    tip = lambda s: ((-62 - 74 * bend) * k, s * (300 - 52 * bend))
    r = M.under; g = M.gold
    if string is None or bend < .02:
        string = None
    a, b = tip(-1), tip(1); st = lambda q0, q1: p.stroke([q0, q1], 8.5, S[0], taper=(1, 1))
    if string:
        st(a, string); st(string, b)
    else:
        st(a, b)
    for s in (-1, 1):
        t = tip(s)
        c = [(0, s * 20), ((26 - 6 * bend) * k, s * 96), ((4 - 46 * bend) * k, s * (206 - 14 * bend)), ((-48 - 78 * bend) * k, s * (272 - 46 * bend)), t]
        curl = [c[-1], (t[0] + 20 * k, t[1] + s * 26), (t[0] + 40 * k, t[1] + s * 30)]
        p.stroke(c + curl[1:], 34, r[0], taper=(.8, .38), peak=.15)
        p.stroke(c + curl[1:], 23, r[3 if s < 0 else 2], taper=(.8, .34), peak=.15)
        p.stroke([(x + 5 * k, y) for x, y in c[:-1]], 7, r[4 if s < 0 else 3], taper=(.3, .2))
        for i in (1, 2):
            x, y = c[i]; p.push(x, y, (10 if i == 1 else -24) * -s); panel(p, [(-14, -8, 1), (14, -8, 1), (14, 8, 1), (-14, 8, 1)], 'gold', line=1.8); p.pop()
    panel(p, [(-15, -44, 1), (13, -44, 1), (17, 0), (13, 44, 1), (-15, 44, 1), (-11, 0)], 'accent', line=2.2, shade=[[(2, -50), (30, -50), (30, 50), (2, 50)]])
    if nock:
        x = string[0] if string else -62 * k
        y0 = string[1] if string else 0
        head = 66 if x > -90 else 58
        yy = lambda q: y0 * (q - 8) / (x - 8) if abs(x - 8) > 1 else 0
        p.stroke([(x, y0), (head, 0)], 9, M.under[4], taper=(1, 1))
        p.part([(head - 8, -17, 1), (head + 44, 0, 1), (head - 8, 17, 1), (head + 4, 0, 1)], S[3], shade=[[(head - 10, 1), (head + 50, 1), (head + 50, 20), (head - 10, 20)]], shadow=S[1], line=2.2)
        for s in (-1, 1):
            p.part([(x + 8, y0, 1), (x - 2, y0 + s * 21, 1), (x + 34, y0 + s * 20, 1), (x + 52, y0, 1)], M.accent[3 if s < 0 else 2], line=1.8)


# ------------------------------------------------------------------ shields
def oval(cx, cy, rx, ry, n=14):
    return [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]


def grow(pts, k, kx=None, dx=0, dy=0):
    cx = sum(q[0] for q in pts) / len(pts); cy = sum(q[1] for q in pts) / len(pts); kx = kx or k
    return [(cx + (q[0] - cx) * kx + dx, cy + (q[1] - cy) * k + dy, *q[2:]) for q in pts]


def boss(p, x, y, r=30):
    p.part(oval(x, y, r * .86, r), S[2], line=2.4, shadow=S[1], shade=[[(x - r * .2, y + r * .9), (x + r * .3, y), (x + r * .2, y - r * 1.1), (x + r * 1.4, y - r), (x + r * 1.2, y + r * 1.3), (x - r, y + r * 1.2)]],
           light=[oval(x - r * .34, y - r * .40, r * .30, r * .28, 8)], lit=S[4])


def face(p, pts, back, rim='steel', thick=16, field='accent', emblem=None, rk=.86):
    """One shield, a little from the side: its thickness shows on the edge that is nearer to us."""
    r = M.__getattr__(rim)
    if back:
        pts = [(-q[0], *q[1:]) for q in pts]
        p.part(grow(pts, 1, dx=thick * .8), r[1], line=2.6)
        p.part(pts, r[2], line=2.6, shade=[grow(pts, 1, dx=26, dy=22)], shadow=r[1])
        inner = grow(pts, rk)
        w = M.under

        def boards(p):
            for x in (-90, -44, 2, 48, 94):
                p.stroke([(x, -400), (x + 3, 400)], 7, w[0], taper=(1, 1))
        p.part(inner, w[2], line=2.4, inner=boards, shade=[grow(inner, 1, dx=40, dy=30)], shadow=w[1])
        for y in (-34, 40):
            panel(p, [(-70, y - 12), (0, y - 20), (72, y - 10), (72, y + 12), (0, y + 4), (-70, y + 12)], 'lea', step=3, line=2.4)
        return
    p.part(grow(pts, 1, dx=-thick * .8), r[1], line=2.6)
    p.part(pts, r[2], line=2.6, shade=[grow(pts, 1, dx=-20, dy=-24)] and [], light=[], shadow=r[1])
    lit = grow(pts, .985, dx=5, dy=6)
    import skia
    from pen import curve as cv
    top = skia.Op(cv(pts), cv(lit), skia.PathOp.kDifference_PathOp)
    p.c.save(); p.c.clipPath(cv(pts), doAntiAlias=False); p.c.drawPath(top, p.paint(r[4] if rim == 'steel' else r[3])); p.c.restore()
    f = M.__getattr__(field); q = grow(pts, rk)

    def art(p):
        if emblem:
            emblem(p)
        cx = sum(v[0] for v in q) / len(q); cy = sum(v[1] for v in q) / len(q)
    p.part(q, f[2], line=2.4, inner=art, shadow=f[1], shade=[grow(q, 1.02, dx=0, dy=0)[0:0]] and [])


def rivets(p, pts, k=.93, ramp='gold'):
    for x, y, *_ in grow(pts, k):
        p.fill([(x - 6, y - 6, 1), (x + 6, y - 6, 1), (x + 6, y + 6, 1), (x - 6, y + 6, 1)], M.__getattr__(ramp)[4])


def split(p, field, x=8):
    """The far half of a painted face lies in shadow."""
    f = M.__getattr__(field)
    p.fill([(x, -500, 1), (300, -500, 1), (300, 500, 1), (x - 6, 500, 1)], f[1])


def round_(p, back):
    """The militia's round shield: quartered paint, an iron boss, a hoof mark's worth of dents."""
    o = oval(14, 20, 128, 158)

    def emblem(p):
        f, g = M.accent, M.gold
        p.fill([(14, 20, 1), (14, -200, 1), (200, -200, 1), (200, 20, 1)], g[2]); p.fill([(14, 20, 1), (14, 240, 1), (-200, 240, 1), (-200, 20, 1)], g[2])
        p.fill([(200, 20, 1), (200, 240, 1), (14, 240, 1), (14, 20, 1)], f[1])
        p.fill([(80, -200), (160, -90), (150, 30, 1), (90, 26, 1), (92, -60)], g[1])
        p.fill([(-10, 200), (-60, 120), (-30, 90), (20, 130), (18, 190)], g[1])
        p.stroke([(14, -200), (14, 240)], 9, f[0], taper=(1, 1)); p.stroke([(-200, 20), (200, 20)], 9, f[0], taper=(1, 1))
        p.stroke([(-74, -60), (-46, -34), (-40, -10)], 7, f[1], taper=(.6, .3))
    face(p, o, back, 'steel', 18, 'accent', emblem, .87)
    if not back:
        boss(p, 14, 20, 38)


def buckler(p, back):
    """A fist's worth of steel with a spike."""
    o = oval(10, 4, 82, 98, 12)

    def emblem(p):
        s = M.steel
        p.fill(oval(24, 18, 84, 100), s[1])
        for a in range(6):
            r = math.radians(a * 60 + 8); p.stroke([(10, 4), (10 + 90 * math.cos(r), 4 + 100 * math.sin(r))], 8, s[0], taper=(1, 1))
    face(p, o, back, 'gold', 14, 'steel', emblem, .82)
    if not back:
        boss(p, 10, 4, 34)
        p.part([(2, -6, 1), (18, 10, 1), (52, 20, 1)], S[4], line=2)


def kite(p, back):
    """A knight's kite: a gold moon holding a star, on the owner's colour."""
    k = [(12, -150), (76, -138), (122, -104, 1), (118, -10), (78, 130), (16, 262, 1), (-54, 130), (-94, -10), (-98, -104, 1), (-52, -138)]

    def emblem(p):
        f, g = M.accent, M.gold
        split(p, 'accent', 16)
        p.part([(-60, -40, 1), (-44, 26), (12, 66), (68, 26), (84, -40, 1), (92, 24), (66, 92), (12, 116), (-42, 92), (-68, 24)], g[3], shade=[[(14, 40), (60, 20), (84, -50), (120, -40), (110, 120), (14, 130)]], shadow=g[2], line=2.4)
        p.part([(12, -88, 1), (34, -38, 1), (12, 12, 1), (-10, -38, 1)], g[3], shade=[[(12, -100, 1), (50, -100, 1), (50, 30, 1), (12, 30, 1)]], shadow=g[2], line=2.4)
        p.stroke([(12, 116), (12, 260)], 9, f[0], taper=(1, 1))
    face(p, k, back, 'steel', 16, 'accent', emblem, .87)


def tower(p, back):
    """A wall to stand behind: planks, two iron straps, one eye slit and a gold sun."""
    t = [(-104, -160, 1), (-60, -178), (10, -186), (80, -178), (124, -160, 1), (128, 80), (120, 296, 1), (60, 314), (10, 318), (-44, 314), (-100, 296, 1), (-108, 80)]

    def emblem(p):
        c, g = M.accent, M.gold
        split(p, 'accent', 56)
        for x in (-50, 4, 60):
            p.stroke([(x, -260), (x + 2, 400)], 7, c[0], taper=(1, 1))
        for y in (-104, 214):
            p.fill([(-200, y, 1), (10, y + 8, 1), (200, y, 1), (200, y + 30, 1), (10, y + 38, 1), (-200, y + 30, 1)], S[2]); p.fill([(20, y + 8, 1), (200, y, 1), (200, y + 30, 1), (20, y + 38, 1)], S[1])
        p.push(12, 72)
        for i in range(8):
            p.push(0, 0, i * 45); p.fill([(-13, -36, 1), (0, -(78 if i % 2 == 0 else 58), 1), (13, -36, 1)], g[3 if i in (0, 6, 7, 5) else 2]); p.pop()
        p.pop()
    face(p, t, back, 'steel', 20, 'accent', emblem, .90)
    if not back:
        boss(p, 12, 72, 34)


def register(cast):
    held.WEAPONS.update(greatsword=greatsword, knife=knife, spear=spear, fork=fork, axe=axe, pick=pick, hammer=hammer, bow=bow, crook=crook, stub=stub, club=club)
    held.SHIELDS.update(round=round_, buckler=buckler, kite=kite, tower=tower)
    held.BOW = bow
    # a goblin holds and draws the same things with its own claws
    g = cast.monsters
    g.held_by_goblin = lambda p, s, kind: held.draw(p, s, kind, lambda p, at, a: g.claw(p, at, a, grip=True), second=False)
