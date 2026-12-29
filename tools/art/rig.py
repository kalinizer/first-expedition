"""One skeleton for everyone. Ground is y = 0 and up is minus; x runs toward where the figure looks. Units: 1010 is a grown man,
about seven and a quarter heads. The main hand is the near one in both views.

pose(state, frame, back) gives a Skel: every joint as a point, plus the mood of the face, the wind in the cloth and the weapon's angle
(0 up, 90 forward, 180 down)."""
import json, math
from pathlib import Path
import oldposes as old

# ready: weight low, weapon toward the enemy; what people do in a fight between blows
TABLE = json.loads((Path(__file__).resolve().parents[2] / 'data/sprite_frames.json').read_text())
STATES = [(k, len(TABLE['states'][k]['drawings'])) for k in TABLE['order']]
WALKS = ('walk', 'limp_walk', 'panicked')
FPV = sum(n for _, n in STATES)
SPINE, UPPER, LOWER, THIGH, SHIN, ANKLE = 279, 142, 130, 244, 236, 43
HIP = 514


class Skel:
    def __init__(s, **k):
        s.__dict__.update(k)

    def on_torso(s, x, y):
        """A point given from the pit of the neck, turned with the chest."""
        r = math.radians(s.lean)
        return s.neck[0] + x * math.cos(r) - y * math.sin(r), s.neck[1] + x * math.sin(r) + y * math.cos(r)


def legs(a, b, state, THIGH, SHIN):
    """Someone at rest stands with straight legs; only the farther foot looks shorter."""
    d = math.hypot(b[0] - a[0], b[1] - a[1]) * 1.006
    k = min(1.0, d / (THIGH + SHIN)) if state in ('idle', 'shoot', 'cast', 'block') and THIGH > 200 else 1.0
    return THIGH * k, SHIN * k


def two_bones(a, b, l1, l2, side):
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = max(math.hypot(dx, dy), 1.0)
    k = max(1.0, d / ((l1 + l2) * .995)); l1, l2 = l1 * k, l2 * k           # a reach in a hurry may stretch a little
    d = min(d, (l1 + l2) * .995)
    t = (l1 * l1 - l2 * l2 + d * d) / (2 * d); h = math.sqrt(max(l1 * l1 - t * t, 0))
    ux, uy = dx / math.hypot(dx, dy) if d else 0, dy / max(math.hypot(dx, dy), 1.0)
    return a[0] + ux * t + uy * h * side, a[1] + uy * t - ux * h * side


# The cut is the pose people look at most, so it is set by hand: hip x, drop, lean, twist, main hand, weapon, near foot, far foot.
SWING = [dict(hx=-10, lean=-5, tw=0, mh=(-170, -640), wa=-40, nf=(-90, 0, 0), ff=(120, 0, 0), oh=(110, -640)),
         dict(hx=-34, lean=-11, tw=-14, mh=(-216, -800), wa=-74, nf=(-110, 0, 0), ff=(130, 6, 0), oh=(170, -690)),
         dict(hx=-46, lean=-14, tw=-20, mh=(-214, -862), wa=-96, nf=(-120, 0, 0), ff=(150, 40, -14), oh=(190, -720)),
         dict(hx=30, lean=12, tw=40, mh=(190, -930), wa=26, nf=(-190, 8, 18), ff=(230, 16, -10), oh=(90, -560)),
         dict(hx=70, lean=30, tw=62, mh=(420, -596), wa=86, nf=(-270, 30, 38), ff=(300, 0, 0), oh=(20, -500)),
         dict(hx=80, lean=33, tw=66, mh=(352, -392), wa=136, nf=(-270, 30, 38), ff=(300, 0, 0), oh=(10, -510)),
         dict(hx=30, lean=13, tw=24, mh=(120, -470), wa=150, nf=(-150, 6, 10), ff=(190, 0, 0), oh=(130, -540))]
SMEAR = {3: (-96, 26), 4: (-10, 86), 5: (70, 136)}


MAN = dict(leg=1.0, spine=1.0, arm=1.0, hunch=0.0, wide=1.0)
WOMAN = dict(leg=.985, spine=.955, arm=.94, hunch=0.0, wide=.86)
GOBLIN = dict(leg=.68, spine=.80, arm=1.24, hunch=40.0, wide=1.04)


def drawing(state, i, back=False, build=MAN):
    """The i-th drawing of a movement, as data/sprite_frames.json has it."""
    return pose(state, TABLE['states'][state]['drawings'][i], back, build)


def pose(state, f, back=False, build=MAN):
    """The moment f of a movement; whole numbers are its key poses. Every walk calls itself 'walk' to whoever draws clothes on it."""
    HIP, SPINE, UPPER, LOWER, THIGH, SHIN = 43 + 471 * build['leg'], 279 * build['spine'], 142 * build['arm'], 130 * build['arm'], 244 * build['leg'], 236 * build['leg']
    wide, tall = build['wide'], (43 + 471 * build['leg'] + 279 * build['spine']) / 793
    o = old.pose('idle' if state == 'ready' else state, f)
    k = 21.0
    tuned = state == 'weapon_swing' and not back
    if back:
        o = old.turned(o, 'idle' if state == 'ready' else state)
    lean = o['lean'] * (5.5 if not back else 3.2) + build['hunch'] * (1 if not back else .6)
    hx = o['lean'] * (11 if state in old.ACTIONS else 3)
    tw = 0.0
    nf, ff = (o['nf'][0] - 32) * k, (o['ff'][0] - 32) * k
    # the far foot stands a little deeper in the picture, so a little higher
    near, far = [nf, o['nf'][1] * 16, 0.0], [ff, o['ff'][1] * 16, 0.0]
    if state in WALKS:
        lean += 4 if state == 'walk' else 2
        for q, s in ((near, 1), (far, -1)):
            q[0] *= 1.12; q[1] *= 1.25; q[2] = min(34, q[1] * .55)
        state = 'walk'
    if state == 'idle':
        near[0], far[0] = -72, 100
        if back:
            near[0], far[0] = 78, -84
    if state == 'ready':
        near[0], far[0], near[2] = (-150, 142, 4) if not back else (128, -120, 0)
        lean, hx = build['hunch'] * (1 if not back else .6) + (9 if not back else 5), -6
    if tuned:
        a, z = int(f), SWING[(int(f) + 1) % len(SWING)]
        t = {k: tuple(x + (y - x) * (f - a) for x, y in zip(v, z[k])) if isinstance(v, tuple) else v + (z[k] - v) * (f - a) for k, v in SWING[a].items()}
        hx, lean, tw = t['hx'], t['lean'] + build['hunch'], t['tw']; near, far = list(t['nf']), list(t['ff'])
    depth = 22
    na, fa = (near[0], -ANKLE - near[1]), (far[0], -ANKLE - far[1] - depth)
    if back:
        na, fa = (na[0], na[1] - depth * .5), (fa[0], fa[1] + depth * .5)
    # the hip hangs as high as both legs allow, with a little spring left in the knees
    top = HIP - o['bob'] * 9 - (26 * build['leg'] if state == 'ready' else 0)
    for a, s in ((na, -1), (fa, 1)):
        reach = (THIGH + SHIN) * .975
        dx = a[0] - hx - s * (42 if not back else -42) * wide
        top = min(top, -a[1] + math.sqrt(max(reach * reach - dx * dx, 90000)))
    hip = (hx, -top)
    top0 = (top - 43) / build['leg'] + 43
    r = math.radians(lean)
    chest = SPINE - (6 if state == 'idle' and o['bob'] else 0)
    neck = (hip[0] + math.sin(r) * chest, hip[1] - math.cos(r) * chest)
    s = Skel(state=state, frame=f, back=back, hip=hip, neck=neck, lean=lean, twist=tw, head=(lean - build['hunch']) * .35 + o['hy'] * 5, mouth=o['mouth'], blink=o['blink'],
             wind=-o['sway'] * 26 + (0 if state in ('death',) else 18), glow=o['glow'], two=o['two'], pull=o['pull'], nock=o['nock'], smear=None,
             build=build, rot=math.degrees(o['rot']), shift=(o['shift'][0] * 17, o['shift'][1] * 14))
    side = -1 if not back else 1
    s.near_sh = s.on_torso(side * 92 * wide + tw, 48 * build['spine']); s.far_sh = s.on_torso(-side * 88 * wide - tw * .5, 44 * build['spine'])
    osy = old_shoulder(o)
    if tuned:
        r0 = math.radians(t['lean']); n0 = (hx + math.sin(r0) * 279, min(-top0 if build is not MAN else hip[1], hip[1]) - math.cos(r0) * 279)
        s.near_hand, s.far_hand, s.wa = tuple((neck[0] + (h[0] - n0[0]) * build['arm'], neck[1] + (h[1] - n0[1]) * build['arm']) for h in (t['mh'], t['oh'])) + (t['wa'],); s.smear = SMEAR.get(f)
    else:
        g = 22.5 * build['arm']
        s.near_hand = (s.near_sh[0] + (o['mh'][0] - osy[0][0]) * g, s.near_sh[1] + (o['mh'][1] - osy[0][1]) * g)
        s.far_hand = (s.far_sh[0] + (o['oh'][0] - osy[1][0]) * g, s.far_sh[1] + (o['oh'][1] - osy[1][1]) * g)
        s.wa = o['wa'] + 90
        if o['smear']:
            s.smear = (o['smear'][0] + 90, o['smear'][1] + 90)
    if state == 'idle' and not back:
        k = build['arm']; s.near_hand = (s.near_sh[0] - 60 * k, s.near_sh[1] + 262 * k); s.far_hand = (s.far_sh[0] + 40 * k, s.far_sh[1] + 256 * k); s.wa = 206
    if state == 'idle' and back:
        k = build['arm']; s.near_hand = (s.near_sh[0] + 56 * k, s.near_sh[1] + 260 * k); s.far_hand = (s.far_sh[0] - 40 * k, s.far_sh[1] + 254 * k); s.wa = 154
    if state == 'ready':
        k, d = build['arm'], (0, 1, 2, 3, 2, 1)[int(f)] * 3
        if not back:
            s.near_hand = (s.near_sh[0] + 96 * k, s.near_sh[1] + 150 * k + d); s.far_hand = (s.far_sh[0] + 86 * k, s.far_sh[1] + 116 * k + d); s.wa = 48
        else:
            s.near_hand = (s.near_sh[0] + 70 * k, s.near_sh[1] + 140 * k + d); s.far_hand = (s.far_sh[0] - 50 * k, s.far_sh[1] + 130 * k + d); s.wa = 40
    s.near_elbow = two_bones(s.near_sh, s.near_hand, UPPER, LOWER, 1 if not back else (-1 if state in ('idle', 'walk', 'block', 'hit', 'death') else 1))
    s.far_elbow = two_bones(s.far_sh, s.far_hand, UPPER, LOWER, 1 if not back else (-1 if state in ('idle', 'walk', 'block', 'hit', 'death') else 1))
    s.near_hip = (hip[0] + side * 42 * wide, hip[1] + 18); s.far_hip = (hip[0] - side * 42 * wide, hip[1] + 14)
    s.near_foot, s.far_foot = na, fa; s.near_foot_rot, s.far_foot_rot = near[2], far[2]
    s.near_knee = two_bones(s.near_hip, na, *legs(s.near_hip, na, state, THIGH, SHIN), 1); s.far_knee = two_bones(s.far_hip, fa, *legs(s.far_hip, fa, state, THIGH, SHIN), 1)
    return s


def old_shoulder(o):
    """Where the small rig kept its shoulders, so its hand positions carry over."""
    x = old.CX + o['lean']
    y = 31 + o['bob'] + 2.2
    return ((x - 5.6, y), (x + 5.4, y)) if not o.get('_b') else ((x + 5.6, y), (x - 5.4, y))


FRAMES = [(b, st, f) for b in (False, True) for st, n in STATES for f in range(n)]
