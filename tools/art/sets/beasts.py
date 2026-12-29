"""What lives beside the goblins on the Frontier: wargs and their riders, mire toads, and the hobgoblins who give the orders. Also what the
goblins' own newer trades carry: a plank shield, a standard, a fire pot. An animal is one part, drawn whole: it has no use for the human rig,
so it reads only the state and the frame."""
from monsters import *
import monsters as mo
import held, math

FUR, PALE, MANE = M.cloth, M.under, M.hair


# ---------------------------------------------------------------- how a beast moves
def beast(s):
    """crouch 0..1, reach forward, pitch in degrees (nose down is plus), jaw 0..1, four legs as (forward, up)."""
    f, st = s.frame, s.state                                                            # f may lie between two key poses
    n = int(f)
    b = dict(low=0.0, fwd=0.0, pitch=0.0, jaw=0.15, head=0.0, legs=[(0, 0)] * 4, fall=0.0, tail=0.0)
    if st == 'walk':
        w = [math.sin(math.tau * (f / 8 + o)) for o in (0, .12, .5, .62)]; u = [max(0, math.cos(math.tau * (f / 8 + o))) for o in (0, .12, .5, .62)]
        b.update(legs=[(q * 92, v * 56) for q, v in zip(w, u)], pitch=5 * math.sin(math.tau * f / 8), low=.12 + .10 * math.sin(math.tau * f / 4), tail=14 * math.sin(math.tau * f / 8), head=6)
    elif st in ('attack', 'weapon_swing', 'shoot', 'cast', 'chop'):
        i = min(n, 6)
        b.update(low=(.30, .55, .62, .10, .06, .25, .12)[i], fwd=(-10, -40, -62, 96, 130, 60, 10)[i], pitch=(4, 8, 10, -14, 6, 6, 0)[i], jaw=(.2, .3, .5, 1, .9, .1, .1)[i], head=(4, 10, 16, -22, -4, 8, 4)[i],
                 legs=[[(0, 0)] * 4, [(20, 0), (10, 0), (-16, 0), (-26, 0)], [(26, 0), (16, 0), (-20, 0), (-34, 0)], [(-90, 26), (-70, 14), (110, 74), (140, 52)], [(-60, 0), (-40, 0), (96, 0), (124, 6)], [(-20, 0), (-10, 0), (40, 0), (60, 0)], [(0, 0)] * 4][i])
    elif st == 'hit':
        b.update(low=.22, fwd=(-30, -46, -20)[min(n, 2)], pitch=-8, jaw=.8, head=-18, legs=[(-10, 0), (-20, 0), (20, 0), (34, 0)])
    elif st == 'block':
        b.update(low=.38, fwd=-14, pitch=6, jaw=.55, head=12, legs=[(14, 0), (4, 0), (-6, 0), (-16, 0)])
    elif st == 'death':
        K = (.1, .3, .55, .8, 1, 1, 1, 1); b.update(fall=K[min(n, 6)] + (K[min(n, 6) + 1] - K[min(n, 6)]) * (f - n), jaw=.6, head=10 + 6 * min(f, 6), low=0)
    else:
        q = math.sin(math.tau * f / 6)
        b.update(low=.05 + .03 * q + (.16 if st == 'ready' else 0), jaw=.10 + (.35 if st == 'ready' else 0), head=(2 if st == 'idle' else 12) + 2 * q, tail=8 * q)
    return b


def upright(p, s):
    """Undoes the turn the bake gives a falling man: a beast lies down in its own way."""
    p.push(0, 0, -s.rot); p.push(-s.shift[0], -s.shift[1] * .2)


def paw(p, x, y, far, toes=True, k=1.0):
    d, c, l = tone('cloth', far)
    p.part([(x - 24 * k, y - 26, 1), (x + 12 * k, y - 28), (x + 40 * k, y - 10), (x + 44 * k, y, 1), (x - 28 * k, y, 1)], c, shadow=d, line=2.4, shade=[[(x - 30 * k, y - 8), (x + 46 * k, y - 6), (x + 46 * k, y + 8), (x - 30 * k, y + 8)]])
    if toes:
        for t in (14, 28, 40):
            p.part([(x + t * k - 4, y - 9, 1), (x + t * k + 14, y, 1), (x + t * k - 4, y, 1)], BONE[3 if far else 4], line=0)


def beast_leg(p, top, foot, hind, far, r=(56, 26, 15)):
    """A hind leg has its hock behind it, a fore leg is nearly straight."""
    a, b = top, (foot[0] - 4, foot[1] - 24)
    if hind:
        k = rig.two_bones(a, (b[0] - 30, b[1] - 84), 120, 96, -1); h = (b[0] - 30, b[1] - 84)
        limb(p, a, k, r[0], r[1] + 8, 'cloth', far, bulge=.14); limb(p, k, h, r[1] + 6, r[2] + 2, 'cloth', far); limb(p, h, b, r[2] + 3, r[2], 'cloth', far)
    else:
        k = rig.two_bones(a, b, 118, 112, -1); limb(p, a, k, r[0] * .78, r[1], 'cloth', far, bulge=.12); limb(p, k, b, r[1], r[2], 'cloth', far)
    paw(p, foot[0], foot[1], far)


def spikes(p, pts, h, col, dark, lean=-14, w=17):
    """A ridge of stiff hair along a line."""
    for i, (x, y) in enumerate(pts):
        k = h * (1.0 if i % 2 else .72)
        p.part([(x - w, y + 12, 1), (x + w, y + 12, 1), (x + lean - (h * .2), y - k, 1)], col, shadow=dark, line=2.2, shade=[[(x + 2, y + 14), (x + w + 6, y + 14), (x + lean, y - k - 4)]])


BIG = 1.24                       # a warg's shoulder reaches a goblin's chin


def warg(p, s, saddle=False):
    b = beast(s); fall = b['fall']; upright(p, s); p.push(0, 0, 0, BIG)
    x0, y0 = b['fwd'] - 24, -262 + b['low'] * 90 + fall * 168
    p.push(0, 0)
    hip, sho = (x0 - 158, y0 + 26), (x0 + 122, y0 + 14)
    feet = [(-176, 0), (-120, 0), (128, 0), (176, 0)]                                        # near hind, far hind, near fore, far fore
    F = [(feet[i][0] + b['legs'][i][0] + x0 * .25 + fall * (70 if i < 2 else 60), -b['legs'][i][1] - (18 if i % 2 else 0) - fall * (6 if i % 2 else 0)) for i in range(4)]
    beast_leg(p, (hip[0] + 34, hip[1] + 8), F[1], True, True); beast_leg(p, (sho[0] + 26, sho[1] + 16), F[3], False, True)
    p.push(hip[0] - 40, hip[1] - 26, 26 + b['tail'] + fall * 30)                                # the tail hangs like a torn flag
    p.part([(10, -16), (-40, -4), (-96, 40), (-128, 104, 1), (-112, 92, 1), (-104, 128, 1), (-84, 96, 1), (-70, 112, 1), (-52, 66), (-12, 34)], FUR[2], shadow=FUR[0], lit=FUR[3], line=2.8, shade=[[(10, 12), (-40, 30), (-90, 84), (-100, 140), (-40, 130), (20, 50)]], light=[[(0, -10), (-40, 2), (-84, 36), (-60, 34), (-20, 14)]])
    p.pop()
    p.push(x0, y0, b['pitch'])
    spikes(p, [(-120, -48), (-84, -56), (-48, -62), (-10, -72), (28, -84), (66, -94), (100, -92)], 58, MANE[2], MANE[1])
    body = [(-216, -4), (-190, -52), (-120, -62), (-40, -58), (40, -84), (112, -96), (170, -62), (186, 0), (160, 66), (110, 104), (60, 96), (0, 62), (-70, 46), (-130, 62), (-190, 56)]
    p.part(body, FUR[2], shadow=FUR[1], lit=FUR[3], line=3,
           shade=[[(-222, 22), (-150, 30), (-70, 14), (0, 28), (60, 50), (120, 46), (190, 0), (200, 120), (-222, 90)], [(-30, -52), (0, -30), (-4, 30), (-22, 30), (-24, -20)]],
           light=[[(-180, -44), (-120, -54), (-50, -50), (30, -72), (110, -86), (140, -70), (60, -56), (-60, -34), (-150, -30)]])
    for i in range(4):                                                                       # hungry: the ribs show
        p.stroke([(-26 + i * 28, -26 - i * 5), (-34 + i * 28, 10), (-22 + i * 28, 44 + i * 6)], 8, FUR[1], taper=(.2, .2))
    p.part([(60, 70), (110, 88), (150, 58), (176, 10), (150, 96, 1), (128, 92, 1), (112, 122, 1), (92, 100, 1), (74, 114, 1)], PALE[3], shadow=PALE[2], line=0, shade=[[(60, 96), (150, 70), (150, 130), (60, 130)]])
    if saddle:
        panel(p, [(-54, -66, 1), (44, -88, 1), (58, -30, 1), (50, 24, 1), (-40, 30, 1), (-58, -10, 1)], 'accent', step=2, shade=[[(-60, 0), (60, -10), (60, 40), (-60, 40)]])
        p.stroke([(-6, 20), (0, 66)], 13, M.lea[1], taper=(1, 1))
    p.pop()
    beast_leg(p, hip, F[0], True, False); beast_leg(p, sho, F[2], False, False)
    q = math.radians(b['pitch']); nx, ny = x0 + 150 * math.cos(q) + 50 * math.sin(q), y0 + 150 * math.sin(q) - 50 * math.cos(q)
    warg_head(p, nx, ny, b['head'] + b['pitch'] * .5 + (8 if fall else 0), b['jaw'], s.blink or fall > .7)
    p.pop(); p.pop(); p.pop(); p.pop()
    return (x0 - 4) * BIG, (y0 - 74) * BIG, b


def warg_head(p, x, y, rot, jaw, shut):
    p.push(x, y, rot + 6, 1.16)
    p.part([(-60, -44), (-10, -70), (30, -54), (24, 30), (-10, 72), (-60, 74)], FUR[2], shadow=FUR[1], lit=FUR[3], line=2.6, shade=[[(-70, 30), (0, 20), (30, -10), (40, 90), (-70, 90)]], light=[[(-54, -36), (-10, -60), (10, -50), (-30, -24)]])
    spikes(p, [(-52, -40), (-26, -54), (0, -62)], 46, MANE[2], MANE[1], -26, 15)
    p.push(26, 26, 8 + jaw * 30)                                                             # the lower jaw swings from its hinge
    p.part([(-14, -12, 1), (30, -4), (84, -10), (104, -16, 1), (100, 4), (70, 18), (20, 22), (-12, 14)], FUR[2], shadow=FUR[1], line=2.6, shade=[[(-14, 6), (104, -2), (104, 30), (-14, 30)]])
    p.fill([(6, -8, 1), (96, -14, 1), (86, -4), (20, 4)], M.accent[1])
    for tx, h in ((40, 14), (58, 12), (76, 14), (94, 26)):
        p.fill([(tx - 6, -8, 1), (tx + 6, -9, 1), (tx + 1, -10 - h, 1)], BONE[4])
    p.pop()
    if jaw > .4:
        p.fill([(20, 14, 1), (100, 10, 1), (84, 22 + jaw * 26), (28, 26 + jaw * 10)], M.accent[0]); p.part([(34, 20), (80, 18), (100, 30 + jaw * 14), (70, 34 + jaw * 10), (36, 32)], M.accent[3], line=0)
    p.part([(-18, -40), (14, -58), (44, -50), (62, -26, 1), (112, -20), (128, -6), (122, 12, 1), (96, 16), (40, 22), (6, 30), (-20, 16)], FUR[2], shadow=FUR[1], lit=FUR[4], line=2.8,
           shade=[[(-20, 6), (40, 4), (124, 0), (130, 30), (-20, 40)], [(20, -30), (56, -24), (52, -6), (24, -8)]], light=[[(-8, -40), (16, -52), (40, -46), (54, -26), (30, -36)], [(66, -20), (108, -16), (100, -10), (70, -12)]])
    p.part([(108, -24), (128, -20), (132, -6), (116, -4)], INK, line=0)
    for tx, h in ((50, 14), (66, 12), (82, 14), (102, 30), (114, 18)):
        p.fill([(tx - 6, 14, 1), (tx + 7, 13, 1), (tx + 1, 16 + h, 1)], BONE[4])
    p.fill([(18, -28, 1), (52, -20, 1), (50, -8), (28, -8)], FUR[0])
    if not shut:
        p.fill([(26, -23, 1), (48, -18, 1), (44, -9), (30, -10)], M.glow[2]); p.fill([(36, -20, 1), (45, -18, 1), (43, -11, 1), (35, -12, 1)], M.glow[4])
    for m, c, d in ((0, FUR[2], FUR[1]), ):                                                   # ears back, one of them torn
        p.part([(-26, -40, 1), (4, -56, 1), (-20, -86), (-54, -112, 1), (-50, -92, 1), (-60, -90, 1), (-44, -62)], c, shadow=d, line=2.6, shade=[[(-6, -50), (4, -58), (-50, -114), (-40, -84)]], lit=FUR[3], light=[[(-30, -46), (-50, -88), (-40, -84)]])
    p.pop()


def rider(p, s):
    """A goblin tied to the saddle by his own belt, small on a large animal."""
    x, y, b = warg(p, s, True)
    if b['fall'] > .25:
        upright(p, s); p.push(x - 150 * b['fall'], min(y + 250 * b['fall'], -56), -70 * b['fall'], .62); fig = rig.pose('idle', 0, False, rig.GOBLIN); fig.mouth = True
    else:
        upright(p, s); p.push(x - 84, y + 26, b['pitch'] * .6 - 14, .68)
        fig = rig.pose(s.state if s.state in ('weapon_swing', 'hit', 'idle', 'ready', 'walk') else 'weapon_swing' if s.state in ('attack', 'chop', 'cast', 'shoot') else 'ready', s.frame if s.state != 'walk' else 0, False, rig.GOBLIN)
    if fig.state == 'walk':
        fig = rig.pose('ready', int(s.frame) % 6, False, rig.GOBLIN)
    p.push(-fig.hip[0], -fig.hip[1])
    hx, hy = fig.hip; fig.near_knee, fig.near_foot = (hx + 104, hy + 40), (hx + 44, hy + 150); fig.far_knee, fig.far_foot = fig.near_knee, fig.near_foot
    arm_raw(p, fig, True); claw(p, fig.far_hand, turn(fig.far_elbow, fig.far_hand), True)
    limb(p, (hx, hy + 6), fig.near_knee, 44, 27, 'skin'); limb(p, fig.near_knee, fig.near_foot, 30, 15, 'skin'); raw_foot(p, fig.near_foot, 10, False)
    trunk(p, fig, .94); cord(p, fig, 60, trophies=(('tooth', 10), ('tooth', 30)))
    mo.head(p, fig)
    if b['fall'] <= .25:
        fig.wa = {'weapon_swing': 92, 'hit': 60}.get(fig.state, 66); p.push(fig.near_hand[0], fig.near_hand[1], fig.wa, .86); held.WEAPONS['spear'](p); p.pop()
        claw(p, fig.near_hand, fig.wa, grip=True, s=1.1)
    arm_raw(p, fig, False)
    p.pop(); p.pop(); p.pop(); p.pop()


# ---------------------------------------------------------------- the mire toad
def toad(p, s):
    b = beast(s); f = b['fall']; upright(p, s); p.push(0, 0, 0, 1.42); SK = M.skin
    sit = s.state not in ('walk',); hop = max(0, math.sin(math.tau * s.frame / 8)) * 74 if not sit else 0
    puff = {'attack': (0, .5, 1, .2, 0, 0, 0)}.get(s.state if s.state in ('attack',) else 'attack' if s.state in ('shoot', 'cast', 'weapon_swing', 'chop') else '', (0,) * 8)[min(int(s.frame), 6)]
    x, y = b['fwd'] * .4, -118 - hop + b['low'] * 26 + f * 50
    p.push(x, y, -b['pitch'] * .8, 1.0, 1 - f * .42)
    d, c, l = SK[1], SK[2], SK[3]
    for far, ox in ((True, 40), (False, 0)):                                                 # hind legs folded like jacks, stretched in the air
        dd, cc, ll = tone('skin', far)
        if hop > 20:
            limb(p, (-120 + ox, 30), (-190 + ox, 60), 50, 30, 'skin', far); limb(p, (-190 + ox, 60), (-236 + ox, 118), 30, 16, 'skin', far); p.part([(-250 + ox, 104, 1), (-214 + ox, 110), (-232 + ox, 150, 1), (-252 + ox, 138, 1), (-272 + ox, 146, 1)], cc, shadow=dd, line=2.4)
    if hop <= 20:
        p.part([(10, 96, 1), (30, 60), (70, 60), (96, 100), (120, 118, 1), (16, 118, 1)], SK[1], shadow=SK[0], line=2.6)
    p.part([(-176, 40), (-164, -40), (-112, -98), (-40, -112), (30, -96), (96, -62), (152, -22), (160, 18), (128, 66), (60, 104), (-60, 112), (-140, 98)], c, shadow=d, lit=l, line=3,
           shade=[[(-180, 40), (-90, 60), (10, 40), (90, 34), (170, 4), (170, 120), (-180, 130)], [(-20, -60), (20, -40), (0, 0), (-40, -10)]], light=[[(-150, -30), (-104, -84), (-40, -100), (10, -90), (-50, -70), (-110, -30)]])
    for wx, wy, r in ((-128, -30, 17), (-96, -72, 21), (-52, -60, 14), (-46, -98, 18), (-4, -76, 16), (-88, -16, 13), (-140, 14, 12), (34, -80, 12)):
        p.part([(wx - r, wy + r * .6), (wx, wy - r), (wx + r, wy + r * .5), (wx, wy + r)], M.accent[3], shadow=M.accent[1], lit=M.accent[4], line=2, shade=[[(wx, wy), (wx + r * 1.4, wy - r), (wx + r * 1.4, wy + r * 1.4), (wx - r, wy + r * 1.4)]], light=[[(wx - r * .6, wy - r * .1), (wx - r * .1, wy - r * .7), (wx, wy - r * .3)]])
    g = 1 + puff * .5                                                                         # the sac under the jaw fills before it spits
    p.part([(20, 40), (150, 14), (150 + 16 * g, 50 * g), (100, 88 * g), (40, 90 * g), (10, 72)], PALE[4], shadow=PALE[2], lit=PALE[4], line=2.6, shade=[[(20, 62 * g), (90, 70 * g), (160, 34), (170, 110 * g), (10, 120 * g)]])
    J = b['jaw'] if s.state != 'block' else .1
    if J > .4:
        p.part([(44, 22), (160, -12, 1), (176, 20 + J * 20), (120, 44 + J * 22), (60, 44)], M.accent[1], line=2.4); p.part([(70, 34), (140, 18), (164, 26 + J * 10), (110, 42 + J * 12)], M.accent[3], line=0)
    p.stroke([(24, 30), (80, 28), (130, 12), (162, -8)], 11, SK[0], taper=(.4, .5))
    for ex, ey, r in ((92, -72, 30), (44, -90, 34)):
        p.part([(ex - r, ey + 20), (ex - r * .8, ey - 16), (ex, ey - 32), (ex + r * .9, ey - 14), (ex + r, ey + 22)], c, shadow=d, lit=l, line=2.6, shade=[[(ex, ey), (ex + r + 6, ey - 20), (ex + r + 6, ey + 30), (ex, ey + 30)]])
        if not (s.blink or f > .7):
            p.fill([(ex - 16, ey - 2), (ex, ey - 17), (ex + 20, ey - 4), (ex + 4, ey + 11)], M.glow[2]); p.fill([(ex - 9, ey - 5, 1), (ex + 14, ey - 5, 1), (ex + 14, ey + 2, 1), (ex - 9, ey + 2, 1)], INK)
        else:
            p.stroke([(ex - 16, ey + 2), (ex + 2, ey + 6), (ex + 20, ey)], 8, SK[0], taper=(.6, .6))
    if hop <= 20:
        p.part([(-168, 70), (-150, 14), (-92, -4), (-40, 26), (-34, 74), (-70, 104), (-140, 110)], c, shadow=d, lit=l, line=2.8, shade=[[(-170, 70), (-90, 60), (-40, 40), (-20, 120), (-180, 124)]], light=[[(-140, 18), (-92, 4), (-60, 18), (-110, 26)]])
        p.part([(-130, 96, 1), (-60, 88), (-20, 100), (16, 118, 1), (-10, 114, 1), (-20, 124, 1), (-46, 116, 1), (-60, 126, 1), (-140, 122, 1)], c, shadow=d, line=2.4)
        p.part([(58, 70), (96, 62), (112, 96), (142, 118, 1), (118, 114, 1), (110, 124, 1), (92, 116, 1), (74, 122, 1), (62, 100)], c, shadow=d, lit=l, line=2.6, shade=[[(84, 60), (120, 80), (140, 124), (80, 124)]])
    else:
        limb(p, (90, 60), (128, 104), 24, 14, 'skin'); p.part([(112, 96, 1), (140, 92), (168, 112, 1), (144, 112, 1), (136, 126, 1), (120, 116, 1)], c, shadow=d, line=2.4)
    p.pop(); p.pop(); p.pop(); p.pop()


# ---------------------------------------------------------------- hobgoblins: a head taller than a man, straight backed, and paid
HOB = dict(leg=.98, spine=1.02, arm=1.16, hunch=15.0, wide=1.30)


def mantle(p, s, ramp='accent', long=1.0):
    """A cloak that somebody else had made. Drawn behind everything on the front view, over everything from behind."""
    x, y = s.neck; hx, hy = s.hip; w = s.wind * 1.6; c = M.__getattr__(ramp)
    x0, x1, yy = hx - 150 - w, hx + 60 - w * .6, min(hy + 330 * long, -30)
    pts = [(x - 108, y + 6), (x - 20, y - 26, 1), (x + 84, y + 14), (hx + 74, hy), (x1 + 20, yy - 10, 1), (x1 - 24, yy - 50, 1), (x1 - 56, yy + 6, 1), (x0 + 96, yy - 44, 1), (x0 + 54, yy + 2, 1), (x0 + 26, yy - 40, 1), (x0 - 10, yy - 8, 1), (hx - 128 - w * .5, hy)]
    p.part(pts, c[2], shadow=c[1], lit=c[3], line=3, shade=[[(x - 30, y), (x - 10, y + 60), (hx - 40, hy), (x0 + 90, yy), (x0 + 130, yy), (hx + 10, hy), (x + 20, y + 40)], [(x + 60, y), (hx + 40, hy), (x1, yy + 10), (x1 + 60, yy), (hx + 110, hy), (x + 110, y)]], light=[[(x - 98, y + 20), (x - 80, y + 10), (hx - 90, hy), (x0 + 20, yy - 40), (hx - 116, hy)]])


def hob(p, s, lord=0):
    """0 a guard in coat plates, 1 the Warlord with his red mantle, 2 the last of them, in black iron with a fur collar."""
    b = s.back; r = M.steel
    if lord and not b:
        mantle(p, s)
    rags(p, s, -62, 76, 230, 26, 'cloth', 61, 3, far=True, leg=.5)
    for far in (True, False):
        leg_raw(p, s, far, r=(62, 40, 42, 26)); k, a = (s.far_knee, s.far_foot) if far else (s.near_knee, s.near_foot)
        bracer(p, k, a, 'steel', far, .06, .86, (44, 32)); x, y = k
        panel(p, [(x - 34, y - 26, 1), (x + 10, y - 38, 1), (x + 44, y - 8, 1), (x + 26, y + 32, 1), (x - 26, y + 28, 1)], 'steel', step=1 if far else 2)
        if far:
            arm_raw(p, s, True, r=(50, 34, 44, 26)); e, w = s.far_elbow, wrist(s.far_elbow, s.far_hand); bracer(p, e, w, 'steel', True, .20, .92, (42, 32)); claw(p, s.far_hand, turn(e, s.far_hand), True, s=1.34)
            x, y = s.far_sh; scrap_plate(p, x + (12 if not b else -12), y - 10, 24 if not b else -24, .98, True)
    trunk(p, s, 1.24, belly=10, ribs=False)
    p.push(s.neck[0], s.neck[1], s.lean); p.c.scale(1.24, s.build['spine'])
    st = 1 if lord == 2 else 2                                                               # coat plates: rows of iron on leather
    p.part([(-100, 0, 1), (-54, -46), (30, -58), (88, -20, 1), (84, 80), (76, 240, 1), (-70, 244, 1), (-92, 110)], M.lea[2], shadow=M.lea[1], lit=M.lea[3], line=3, shade=[[(30, -60), (110, -20), (100, 260), (20, 260), (50, 100)]])
    for i, yy in enumerate((-6, 44, 94, 144, 192)):
        w = 1 - abs(i - 1.4) * .06
        p.part([(-86 * w, yy, 1), (0, yy + 8), (80 * w, yy - 6, 1), (78 * w, yy + 38, 1), (30, yy + 46, 1), (0, yy + 40, 1), (-34, yy + 48, 1), (-82 * w, yy + 38, 1)], r[st], shadow=r[max(0, st - 1)], lit=r[st + 1], line=2.6, shade=[[(16, yy - 10), (100, yy - 10), (100, yy + 60), (0, yy + 60)], [(-90, yy + 28), (90, yy + 28), (90, yy + 60), (-90, yy + 60)]], light=[[(-78 * w, yy + 4), (-20, yy + 10), (-26, yy + 20), (-78 * w, yy + 14)]])
    if not b:
        panel(p, [(-92, -10, 1), (-54, -42, 1), (80, 190, 1), (54, 214, 1)], 'accent' if lord else 'lea', step=2)
        if lord:
            p.part([(-20, 60), (4, 40), (30, 62), (6, 88)], M.gold[3], shadow=M.gold[1], line=2.4, shade=[[(6, 30), (40, 60), (6, 96)]])
    if lord == 2:
        p.part([(-122, 34, 1), (-118, -20), (-70, -64), (10, -78), (86, -50), (116, 10, 1), (94, 6, 1), (86, 44, 1), (58, 20, 1), (34, 62, 1), (8, 30, 1), (-22, 66, 1), (-44, 30, 1), (-76, 62, 1), (-90, 26, 1)], M.hair[2], shadow=M.hair[0], lit=M.hair[3], line=2.8, shade=[[(20, -80), (130, -20), (110, 80), (40, 60)], [(-120, 30), (100, 24), (90, 80), (-110, 80)]], light=[[(-106, -14), (-64, -54), (0, -66), (-50, -30), (-80, 0)]])
    p.pop()
    rags(p, s, -80, 64 if not b else 84, 250, 24, 'accent' if lord else 'cloth', 64, 3, leg=.6)
    cord(p, s, 92, 'gold' if lord else 'lea', trophies=(('skull', -20), ('skull', 26), ('skull', 62)) if lord else (('bag', -30), ('tooth', 40)))
    if lord and b:
        mantle(p, s)
    arm_raw(p, s, False, r=(54, 36, 47, 27)); e, w = s.near_elbow, wrist(s.near_elbow, s.near_hand)
    bracer(p, e, w, 'steel', False, .16, .92, (46, 34)); bands(p, e, w, (.36, .76), False, 42, 'gold' if lord else 'lea', 3, 11)
    x, y = s.near_sh; scrap_plate(p, x - (22 if not b else -18), y - 14, max(-46, min(42, turn(s.near_sh, e) * .5 - 6)), 1.42 if not lord else 1.6)


def scrap_plate(p, x, y, rot, s, far=False):
    import sets.goblins as g
    g.scrap(p, x, y, rot, s, far, spikes=True)


def hob_face(p, s):
    """A slab of a face: a brow like a lintel, a broken nose, a jaw that comes out to meet you with two tusks standing up in it."""
    p.part([(-13, 3), (-14, -6), (-9, -13), (0, -15), (9, -12.6), (13.4, -7, 1), (13, -3), (15.6, 0), (16.4, 3.6), (14, 5), (16, 9, 1), (16.4, 15), (11, 18.6), (1, 18), (-7, 13)], G[2], shadow=G[1], line=.36, lit=G[3],
           shade=[[(-15, 2), (-8, 4), (-4, 10), (4, 14.6), (17, 13.6), (17, 22), (-15, 22)], [(12, 2.6), (17, 3), (17, 6), (11, 6.4)], [(-14, -6), (-10, -8), (-9, 0), (-14, 3)], [(1, -5), (9, -5), (9, .6), (2, 1.4)]], light=[[(-9, -11), (0, -13.6), (7, -12), (0, -10), (-6, -7)], [(12.6, -1.6), (15, 1), (13, 1.6)]])
    p.fill([(1, -6, 1), (9, -4.4, 1), (8.6, -.6), (3, .2)], G[0]); p.fill([(10, -4.4, 1), (13.2, -5.6, 1), (12.8, -1.6), (10.2, -1)], G[0])
    p.fill([(-2, -8.6, 1), (4, -7.4), (9.6, -4.8, 1), (13.8, -7.4, 1), (14.2, -5.4), (9.6, -2.8, 1), (3, -5.2), (-2, -6.4, 1)], INK)
    if not s.blink:
        box(p, 4.6, -4, 2.6, 2.2, M.glow[3]); box(p, 10.8, -4, 1.5, 1.8, M.glow[3])
    if s.mouth:
        p.part([(-1, 8), (7, 6.8), (15, 8, 1), (15.4, 13), (8, 15.6), (1, 13)], M.accent[0], line=.3, light=[[(3, 12), (10, 11.4), (14, 13.4), (8, 15.4)]], lit=M.accent[2])
    else:
        p.stroke([(-4, 11), (3, 9.6), (15, 9.8)], 1.6, G[0], taper=(.6, .9))
    for x in (3, 12.4):                                                                      # tusks
        p.part([(x - 1.8, 12.4, 1), (x + 2, 12.4, 1), (x + 2.2, 6), (x - .4, 1.8, 1), (x - .6, 7)], BONE[4], shadow=BONE[3], line=.3, shade=[[(x + .4, 14), (x + 3, 14), (x + 3, 2), (x, 2)]])
    p.stroke([(-4, 1), (0, 5), (-1, 10)], 1.4, G[1], taper=(.4, .3))                            # an old cut


def hob_head(p, s, kind=''):
    lw = p.lw; p.lw = 1.3; on_head(p, s, 0, -3); p.push(0, 0, 0, 1.10); r = M.steel; b = s.back

    def horn(m, far, k=1.0):
        c = BONE[3] if far else BONE[4]; p.push(m[0], m[1], 0, -k if far else k, k)
        p.part([(3, 3, 1), (-4, 3, 1), (-13, -1), (-20, -10), (-21, -23, 1), (-16, -14), (-10, -8), (-2, -6)], c, shadow=BONE[2 if far else 3], line=.36, shade=[[(4, 4), (-6, 1), (-16, -7), (-22, -20), (-24, -4), (-6, 8)]])
        for t in ((-7, -2), (-12, -6)):
            p.stroke([(t[0] - 1, t[1] + 3), (t[0] + 2, t[1] - 4)], 1.1, BONE[2], taper=(.5, .5))
        p.pop()
    if kind:
        horn((9, -9), True, 1.0 if kind == 'helm' else 1.25)
    if b:
        nape(p, s)
        if kind != 'helm':
            p.part([(-4, -14), (0, -18), (4, -14), (6, 0), (3, 14, 1), (0, 8, 1), (-3, 15, 1), (-5, 0)], M.hair[2], shadow=M.hair[1], lit=M.hair[3], line=.34, shade=[[(1, -18), (8, -10), (8, 18), (0, 18)]])
    else:
        ears(p, s, near=False); hob_face(p, s)
        if not kind:                                                                         # a topknot in a ring of brass
            p.part([(-5, -14, 1), (0, -15, 1), (0, -20), (-5, -24), (-13, -22), (-20, -14 - s.wind * .03), (-25, -2, 1), (-19, -7, 1), (-18, -1, 1), (-14, -10), (-9, -17)], M.hair[2], shadow=M.hair[1], lit=M.hair[4], line=.36, shade=[[(-4, -13), (-8, -16), (-16, -10), (-18, 0), (-26, 0), (-20, -10), (-10, -19), (0, -18)]], light=[[(-4, -22), (-12, -20), (-18, -13), (-10, -18)]])
            panel(p, [(-6, -16, 1), (1, -17, 1), (2, -14, 1), (-5, -12.6, 1)], 'gold', step=3, line=.3)
    if kind == 'helm':
        p.part([(-14, 4, 1), (-14.6, -7), (-9, -15), (0, -18), (9, -15), (14.4, -8), (14.6, -4.6, 1), (4 if not b else 13, -6.4 if not b else -1, 1), (-3 if not b else 0, -4 if not b else 1, 1), (-5 if not b else -8, 6 if not b else 0, 1), (-11, 7, 1)], r[2], shadow=r[1], lit=r[4], line=.36,
               shade=[[(-15, 0), (-8, -3), (3, -9), (15, -8), (15, 2), (-4, 10), (-15, 10)], [(4, -18), (14, -14), (14, -6), (7, -8)]], light=[[(-11, -7), (-7, -13), (0, -16), (3, -15), (-4, -11), (-8, -5)]])
        p.part([(-2, -20, 1), (3, -20, 1), (5, -6, 1), (0, -6, 1)], r[3], shadow=r[1], line=.3, shade=[[(1.6, -22), (7, -20), (7, -4), (2.6, -4)]])
    elif kind == 'crown':                                                                    # a crown hammered from other people's crowns
        p.part([(-14, -4, 1), (-15, -11, 1), (-17, -22, 1), (-11, -14.6, 1), (-7, -26, 1), (-2, -16, 1), (3, -29, 1), (6, -16, 1), (11, -24, 1), (13, -12.6, 1), (17, -17, 1), (15, -5, 1), (0, -8)], M.gold[2], shadow=M.gold[1], lit=M.gold[4], line=.38, shade=[[(2, -30), (18, -20), (18, -2), (2, -4), (6, -12)]], light=[[(-14, -12), (-15.6, -19), (-11, -11), (-7, -22), (-4, -12), (-8, -8)]])
        for x, y in ((-9, -9), (0, -11.4), (9, -10)):
            box(p, x, y, 2.6, 2.6, M.accent[3])
    if not b:
        ears(p, s, far=False, size=.7)
    if kind:
        horn((-6, -9), False, 1.0 if kind == 'helm' else 1.25)
    p.pop(); off_head(p); p.lw = lw


def held_by_hob(p, s, kind):
    if kind in ('staff', 'spear', 'crook', 'fork', 'banner') and round(s.wa / 9) * 9 in (207, 153):
        s.wa = 6 if not s.back else -6
    x, y = s.near_hand; p.push(x, y, s.wa, 1.18); held.WEAPONS[kind](p); p.pop(); claw(p, s.near_hand, s.wa, grip=True, s=1.36)


# ---------------------------------------------------------------- what the newer trades carry
def banner(p, L=520):
    """A red rag with a tooth-mark painted on it. Whoever stands under it hits harder."""
    a = M.accent
    panel(p, [(-10, -L, 1), (10, -L, 1), (10, 290, 1), (-10, 290, 1)], 'lea', step=3, shade=[[(1, -L), (16, -L), (16, 300), (1, 300)]])
    p.part([(-150, -L + 26, 1), (-6, -L + 14, 1), (-4, -L + 214, 1), (-30, -L + 188, 1), (-52, -L + 236, 1), (-78, -L + 196, 1), (-104, -L + 246, 1), (-126, -L + 200, 1), (-146, -L + 226, 1)], a[2], shadow=a[1], lit=a[3], line=2.8,
           shade=[[(-60, -L), (-46, -L), (-40, -L + 250), (-72, -L + 250)], [(-20, -L), (0, -L), (0, -L + 240), (-16, -L + 220)]], light=[[(-144, -L + 34), (-112, -L + 30), (-112, -L + 180), (-140, -L + 190)]])
    for x in (-118, -90, -62, -34):
        p.fill([(x, -L + 84, 1), (x + 22, -L + 82, 1), (x + 10, -L + 136, 1)], M.under[4])
    panel(p, [(-158, -L + 6, 1), (24, -L - 8, 1), (24, -L + 14, 1), (-156, -L + 30, 1)], 'lea', step=2)
    p.part([(-22, -L - 8), (-20, -L - 44), (0, -L - 58), (22, -L - 42), (22, -L - 8, 1), (12, -L + 8, 1), (-12, -L + 8, 1)], M.under[4], shadow=M.under[2], line=2.4, shade=[[(4, -L - 60), (30, -L - 40), (24, -L + 12), (4, -L + 10)]])
    box(p, -14, -L - 34, 10, 14, INK); box(p, 5, -L - 34, 10, 14, INK)


def pot(p):
    """A clay pot of lamp oil with a rag burning in its neck."""
    u, g = M.under, M.glow
    p.part([(-34, -12), (-46, -52), (-24, -86), (24, -86), (46, -52), (34, -12), (0, 2)], u[2], shadow=u[1], lit=u[4], line=2.6, shade=[[(6, -96), (56, -60), (44, 6), (-20, 6), (20, -30)]], light=[[(-34, -50), (-20, -76), (-8, -76), (-24, -44)]])
    panel(p, [(-20, -100, 1), (20, -100, 1), (22, -80, 1), (-22, -80, 1)], 'under', step=3)
    p.part([(-18, -98, 1), (-26, -128), (-8, -160, 1), (-4, -140), (10, -178, 1), (24, -136), (16, -98, 1)], g[2], shadow=g[1], lit=g[4], line=0, shade=[[(8, -180), (34, -130), (18, -96), (6, -110)]], light=[[(-10, -100), (-6, -126), (6, -134), (10, -100)]])


def planks(p, back):
    """Three boards off a barn door, a band of iron and a boss made from a bowl."""
    for i, x in enumerate((-78, -26, 26)):
        t, bt = (-128, -146, -120)[i], (126, 118, 138)[i]
        panel(p, [(x, t + 8, 1), (x + 24, t - 6, 1), (x + 50, t + 6, 1), (x + 50, bt - 8, 1), (x + 20, bt + 8, 1), (x, bt - 4, 1)], 'under', step=(3, 2, 3)[i], shade=[[(x + 34, t - 20), (x + 60, t - 20), (x + 60, bt + 20), (x + 30, bt + 20)]])
        p.stroke([(x + 16, t + 40), (x + 20, 0), (x + 14, bt - 40)], 5, M.under[1], taper=(.3, .3))
    r = M.steel if not back else M.lea
    for y in (-84, 78):
        panel(p, [(-84, y - 12, 1), (82, y - 18, 1), (82, y + 10, 1), (-84, y + 14, 1)], 'steel' if not back else 'lea', step=2)
    if not back:
        p.part([(-34, 0), (-24, -30), (0, -38), (26, -28), (36, 0), (24, 30), (0, 38), (-24, 30)], r[2], shadow=r[1], lit=r[4], line=2.6, shade=[[(8, -44), (44, -20), (40, 44), (-20, 44), (16, 14)]], light=[[(-24, -8), (-10, -28), (4, -28), (-10, -8)]])
        p.part([(-10, -8, 1), (10, -8, 1), (2, 16, 1)], r[3], line=1.6)


def register(cast):
    held.WEAPONS['banner'] = banner; held.WEAPONS['pot'] = pot
    cast.monster('body_warg', warg); cast.monster('body_warg_rider', rider); cast.monster('body_toad', toad)
    for name, lord in (('hob', 0), ('hob_warlord', 1), ('hob_overlord', 2)):
        cast.monster('body_' + name, lambda p, s, lord=lord: hob(p, s, lord), HOB)
    for name, kind in (('hob', ''), ('hob_helm', 'helm'), ('hob_crown', 'crown')):
        cast.monster('head_' + name, lambda p, s, kind=kind: hob_head(p, s, kind), HOB, snap=True)
    for w in ('greatsword', 'hammer', 'axe', 'cleaver', 'banner'):
        cast.PARTS['main_%s_hob' % w] = (lambda p, s, w=w: held_by_hob(p, s, w), HOB, dict(snap=True, weapon=True))
    cast.PARTS['off_planks_gob'] = (lambda p, s: shield_of(p, s, planks), cast.GOB, dict(snap=True, off=True))
    cast.PARTS['off_planks_hob'] = (lambda p, s: shield_of(p, s, planks, 1.3), HOB, dict(snap=True, off=True))


def shield_of(p, s, fn, k=1.0):
    x, y = s.far_hand; p.push(x, y, s.lean * .3, k); fn(p, s.back); p.pop()
