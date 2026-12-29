"""Hair as painted locks. A style is a cap that hides the scalp and rows of locks laid over it, each lock from one place on the skull to another and then falling.
Places on the skull are (round, up) in degrees: round 0 is the middle of the forehead, 90 the left ear, 180 the back; up 90 is the crown.
To add a style: write a function that returns pieces, and put it in STYLES. Nothing else needs to know."""
import numpy as np
from base import MIDDLE
from mesh import GROWN, Part, clip, lock, join, grid, ball, tube, unit


class Skull:
    def __init__(self, c):
        az, el = np.radians(np.arange(-180, 181, 6)), np.radians(np.arange(-84, 91, 6))
        a, e = np.meshgrid(az, el); d = self.way(np.degrees(a.ravel()), np.degrees(e.ravel()))
        r = c["rays"].cast(MIDDLE, d).reshape(a.shape)
        ear = (np.abs(np.abs(np.degrees(a)) - 95) < 40) & (np.degrees(e) < 26) & (np.degrees(e) > -30)      # hair lies on the head, not on the ears
        first = c["rays"].cast(MIDDLE, d, far=False).reshape(a.shape)
        r[ear] = np.clip(first[ear], .78, .98)
        r = np.where(np.isnan(r), 1.0, r)
        for _ in range(2): r[1:-1, 1:-1] = r[1:-1, 1:-1] * .5 + (r[:-2, 1:-1] + r[2:, 1:-1] + r[1:-1, :-2] + r[1:-1, 2:]) * .125
        self.r = r

    @staticmethod
    def way(az, el):
        a, e = np.radians(np.asarray(az, float)), np.radians(np.asarray(el, float))
        return np.stack([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)], -1)

    def at(self, az, el, lift=0.0):
        az, el = np.asarray(az, float), np.asarray(el, float); x, y = ((az + 180) % 360) / 6, np.clip((el + 84) / 6, 0, 28.999)
        i, j = np.floor(x).astype(int) % 60, np.floor(y).astype(int); u, v = x - np.floor(x), y - j
        r = self.r[j, i] * (1 - u) * (1 - v) + self.r[j, i + 1] * u * (1 - v) + self.r[j + 1, i] * (1 - u) * v + self.r[j + 1, i + 1] * u * v
        return MIDDLE + self.way(az, el) * (r + lift)[..., None] if np.ndim(r) else MIDDLE + self.way(az, el) * (r + lift)


LIFT = .035                                     # locks start above the cap, or it would swallow them
HAIRLINE = ([0, 22, 40, 52, 60, 68, 78, 88, 96, 112, 140, 180], [25, 25, 21, 12, 0, -15, -22, -12, 4, -18, -36, -42])          # down in front of the ear, or the temple is bare


def line(az, high=0.0):
    a = np.abs((np.asarray(az, float) + 180) % 360 - 180)
    return np.interp(a, *HAIRLINE) + high * np.clip(1 - a / 70, 0, 1)


def cap(s, lift=.055, high=0.0, edge=None, shade=.22):
    az = np.arange(-180, 180, 5.0); rows = 12; p = []
    lo = line(az, high) + 1.8 * np.sin(az * .09) + 1.2 * np.sin(az * .23 + 2) if edge is None else edge(az)
    for k in range(rows):
        f = k / (rows - 1); p.append(s.at(az, lo + (89.5 - lo) * f, lift * min(1, .08 + f * 6) * np.ones_like(az)))
    p = np.concatenate(p); return p, grid(rows, len(az), loop=True), np.stack([np.repeat(np.linspace(0, 1, rows), len(az)), np.full(len(p), shade), np.tile(-1.0 - np.arange(len(az)), rows)], 1)


def strand(s, a, b, lift=(.03, .07), fall=0.0, lean=(0, 0), wide=.16, thick=.05, shade=.5, bend=0.0, wave=0.0, n=11, turn=0.0):
    """From a to b on the skull, then fall that far down. lean: how it drifts while falling, bend: curls in (+) or out (-) at the end."""
    t = np.linspace(0, 1, n if fall == 0 else 8); u, v = s.way(*a), s.way(*b); w = max(1e-3, np.arccos(np.clip(u @ v, -1, 1)))
    d = (u * np.sin((1 - t) * w)[:, None] + v * np.sin(t * w)[:, None]) / np.sin(w) + np.cross(u, v) * (bend * .12 * np.sin(np.pi * t))[:, None]; d = unit(d)
    p = s.at(np.degrees(np.arctan2(d[:, 0], d[:, 2])), np.degrees(np.arcsin(np.clip(d[:, 1], -1, 1))), LIFT + lift[0] + (lift[1] - lift[0]) * t ** 1.5)
    if fall > 0:
        v = unit(p[-1] - p[-2]); m = 11 if fall < 1.2 else 18; step = fall / m; q = [p[-1]]
        for i in range(1, m + 1):
            f = i / m; v = unit(v * .55 + np.array([lean[0], -1.0, lean[1]]) * .45)
            q.append(q[-1] + v * step + np.array([np.cos(np.radians(b[0])), 0, -np.sin(np.radians(b[0]))]) * wave * np.cos(f * 7 + turn) * step)
        p = np.concatenate([p, np.array(q[1:])])
        if bend:
            f = np.clip(np.linspace(0, 1, len(p)) - .5, 0, 1)[:, None]; p = p - unit((p[-1] - MIDDLE) * [1, 0, 1]) * bend * f ** 2
    out = unit(p - MIDDLE - np.array([0, 1, 0]) * np.minimum(0, p[:, 1:2] - MIDDLE[1]))
    return lock(p, out, wide * 1.45, thick * .72, shade)


def rows(s, rng, table):
    """table rows: from up, to up, how many, from round, to round, width, thickness, lift at start, lift at end, sweep in degrees, looseness."""
    out = []
    for e0, e1, n, a0, a1, w, th, l0, l1, sw, loose in table:
        for i in range(n):
            f = (i + .5) / n; az = a0 + (a1 - a0) * f; j = rng.uniform(-1, 1, 6) * loose
            end = max(e1 + 9 * j[1], line(az + sw) - 8 - 9 * max(0, loose - .9))
            out.append(strand(s, (az * .85 + 6 * j[0], e0), (az + sw + 7 * j[2], end), (l0, l1 * (1 + .5 * j[3])), wide=w * (1 + .3 * j[4]), thick=th, shade=np.clip(.5 + .3 * j[5], 0, 1), bend=.25 * j[0]))
    return out


def fringe(s, rng, part, deep, n=10, wide=.16, reach=58, l=.10, root=62):
    """Locks over the forehead, falling away from the parting. deep: how low they come, in degrees."""
    out = []
    for i in range(n):
        f = (i + .5) / n; az = -reach + 2 * reach * f; away = np.sign(az - part) * 14; j = rng.uniform(-1, 1, 4)
        low = deep + 8 * j[0] - 8 * abs(az - part) / reach + (12 if abs(az - part) < 10 else 0)
        out.append(strand(s, (part + (az - part) * (.45 if root > 50 else .9), root + 5 * j[1]), (az + away, low), (.05, l + .02 * j[2]), wide=wide * (1 + .25 * j[3]), thick=.045, shade=.5 + .3 * j[1], bend=.4 * np.sign(az - part)))
    return out


def curtain(s, rng, part, drop, n=20, wide=.21, lean=0.0, bend=0.0, wave=0.0, front=34, ears_free=False):
    """Long hair from a parting over the top, round the back and down. Leaves the face open between -front and front."""
    out = []
    for layer, l in enumerate((.035, .095)):
        for i in range(n):
            az = front + (360 - 2 * front) * (i + .5 * (layer % 2) + .25) / n; side = 1 if az < 180 else -1; j = rng.uniform(-1, 1, 5)
            a = az if az < 180 else az - 360
            if ears_free and 60 < abs(a) < 105: continue
            d = drop * (1 + .10 * j[0]) * (1.0 if abs(a) > 60 else .86)
            root = np.interp(abs(a), [front, 70, 120, 180], [31, 52, 78, 88]) - 6 * layer
            out.append(strand(s, (part + side * (3 + 3 * layer), root), (a + 4 * j[1], 2 if abs(a) < 100 else -8), (l, l + .06), fall=d, lean=(lean * side + .03 * j[2], .02 if abs(a) < 90 else -.05),
                              wide=wide * (1 + .2 * j[3]), thick=.055, shade=np.clip(.5 + .3 * j[4], 0, 1), bend=bend, wave=wave, turn=j[1] * 3))
    return out


def back(s, rng, to, n=28, l=.05, e0=None, wide=.15):
    """Combed from the hairline to one place at the back."""
    out = []
    for i in range(n):
        az = -175 + 350 * (i + .5) / n; j = rng.uniform(-1, 1, 3); lo = line(az) + 1
        out.append(strand(s, (az, lo), (to[0] + (az - to[0]) * .10 if az > 0 else to[0] - (az + to[0]) * -.10, to[1]), (.022, l), wide=wide, thick=.032, shade=.5 + .3 * j[0]))
    return out


def tail(rng, start, drop, spread, n=9, wide=.15, out=(0, 0, -1), wave=.2):
    pieces = []
    for i in range(n):
        k = 2 * np.pi * i / n; j = rng.uniform(-1, 1, 3); t = np.linspace(0, 1, 13)[:, None]
        side = np.array([np.cos(k), 0, np.sin(k) * .6]) * spread
        p = np.array(start) + np.array(out) * .32 * np.sin(np.clip(t * 2.2, 0, 1) * np.pi / 2) + side * np.sin(np.clip(t * 1.5 + .12, 0, 1) * np.pi / 2) + np.array([0, -1, 0]) * drop * (1 + .12 * j[0]) * t ** 1.25 + np.array([wave * .2, 0, 0]) * np.sin(t * 4 + j[1])
        pieces.append(lock(p, side + np.array(out) * .3 * spread, wide, .06, .5 + .3 * j[2]))
    return pieces


def plait(path, r):
    """A braid: lobes that cross, left over right."""
    path = np.asarray(path, float); n = 15; out = []; s = np.linspace(0, len(path) - 1, n + 2)
    at = np.stack([np.interp(s, np.arange(len(path)), path[:, k]) for k in range(3)], 1); way = unit(np.gradient(at, axis=0)); side = unit(np.cross(way, [0, .1, 1])); front = unit(np.cross(side, way))
    for i in range(n):
        g = r * (1 - .45 * i / n); w = 1 if i % 2 else -1; t = np.linspace(0, 1, 8)[:, None]; L = np.linalg.norm(at[1] - at[0])
        p = at[i] + side[i] * w * g * (1.0 - 1.5 * t) + way[i] * L * 2.1 * t + front[i] * g * .65 * np.sin(np.pi * t)
        out.append(lock(p, np.tile(front[i] + side[i] * w * .5, (8, 1)), g * 1.45, g * .55, .5 + .2 * w))
    out += [lock(at[-2] + way[-1] * np.linspace(0, .3, 6)[:, None] + side[-1] * k * np.linspace(0, .06, 6)[:, None], np.tile(front[-1], (6, 1)), .09, .03, .5) for k in (-1, 0, 1)]
    return out


def make(c):
    s = c["skull"] = Skull(c); parts = []
    def rng(k): return np.random.RandomState(k)
    def add(name, pieces, slot="hair", line=.55, kind="hair", **k): parts.append(Part(kind, name, slot, *join(pieces), line=line, **k))
    whole = [(12, -34, 12, 100, 260, .15, .04, .0, .03, 4, .8), (34, -10, 19, 62, 298, .17, .045, .01, .05, 6, .9), (58, 10, 19, 48, 312, .19, .05, .03, .08, 8, .9), (80, 34, 15, -180, 180, .21, .05, .05, .10, 10, .8)]

    def tops(seed): return rows(s, rng(seed), whole)

    def swept(seed, part, low, n, wide, l):
        """Big soft locks thrown to one side over the forehead, no two the same length."""
        r = rng(seed); out = []
        for i in range(n):
            f = (i + .5) / n; j = r.uniform(-1, 1, 4); az = -64 + 128 * f; far = abs(az - part) / 90
            out.append(strand(s, (part * .8 + (az - part) * .25, 74 + 4 * j[0]), (az + (16 if az > part else -16) * (.6 + .5 * j[1]), low + 13 * j[2] - 14 * far), (.05, l + .03 * j[3]), wide=wide * (1 + .35 * j[0]), thick=.06, shade=.5 + .32 * j[1], bend=.9 * np.sign(az - part) * (1 + .4 * j[2])))
        return out
    add("crop", [cap(s)] + tops(1) + swept(2, 26, 10, 11, .22, .13) + swept(42, 26, 17, 7, .16, .17))
    add("shag", [cap(s)] + tops(31) + rows(s, rng(33), [(40, -26, 11, 66, 294, .20, .055, .05, .15, 9, 1.4), (20, -44, 10, 100, 260, .19, .055, .05, .13, 6, 1.4)]) + swept(32, -12, 3, 12, .20, .14) + swept(43, -12, 12, 6, .14, .19))        # over the ears and down the neck
    add("open", [cap(s)] + tops(3) + [strand(s, (a + 3 * np.sin(a), line(a) + 1), (a * 1.25 + 24, 78), (.0, .13 + .04 * np.sin(a * 1.7)), wide=.17, thick=.06, shade=.5 + .25 * np.sin(a * 2.3), bend=.5) for a in np.linspace(-66, 66, 15)])                        # brushed up off the forehead
    up = []
    r = rng(5)
    for e, n, l, w in ((30, 13, .16, .17), (50, 11, .26, .19), (68, 8, .30, .19), (4, 9, .10, .15)):
        for i in range(n):
            az = 360 * (i + .5 * (e == 50)) / n; j = r.uniform(-1, 1, 4)
            if e < 20 and not 80 < az < 280: continue
            lo = max(e, line(az) + 4); up.append(strand(s, (az, lo + 16), (az + 14 * j[0], lo + 2 - 8 * (e < 40)), (.03, l * (1 + .35 * j[1])), wide=w, thick=.07, shade=.5 + .3 * j[2]))
    add("spiky", [cap(s, .05)] + up + fringe(s, rng(6), -8, 14, 7, .15, 50, .17))
    side = []
    r = rng(7)
    for i in range(13):
        j = r.uniform(-1, 1, 3); f = i / 12; side.append(strand(s, (-52 + 20 * f, 38 + 34 * f), (62 + 40 * f + 5 * j[0], 38 + 10 * f + 5 * j[1]), (.07, .13), wide=.19, thick=.06, shade=.5 + .3 * j[2], bend=.3))
    add("undercut", [cap(s, .07, edge=lambda a: np.maximum(line(a), 36))] + side + rows(s, rng(8), [(62, 26, 22, -180, 180, .19, .05, .04, .05, 9, 1.0), (78, 36, 12, 90, 270, .19, .05, .06, .09, 0, .6)]))
    small = []; r = rng(9)
    for e, n in ((82, 5), (66, 11), (50, 16), (34, 20), (18, 15), (2, 13), (-14, 9)):
        for i in range(n):
            az = 360 * (i + .5 * ((e // 16) % 2)) / n - 180 + r.uniform(-4, 4); j = r.uniform(-1, 1, 4)
            if e < line(az) + 1: continue
            a = np.linspace(0, 5.2, 11) + j[0] * 3; k = .085 * (1 + .25 * j[1]); mid = s.at(az, e, .085 + .03 * j[2]); o = unit(mid - MIDDLE); x = unit(np.cross(o, [0, 1, .3])); y = np.cross(o, x)
            small.append(lock(mid + (np.cos(a)[:, None] * x + np.sin(a)[:, None] * y) * (k * np.linspace(1.15, .55, 11))[:, None] + o * (np.linspace(-.02, .07, 11))[:, None], np.tile(o, (11, 1)), .125, .055, .5 + .35 * j[3]))
    add("curly", [cap(s, .07)] + small)
    add("topknot", [cap(s, .03)] + back(s, rng(10), (180, 74), 34, .07)); knot = s.at(180, 72, .22)
    add("topknot", [ball(knot, (.23, .20, .23), 7, 12, .45)] + [lock(knot + np.array([np.sin(a) * .25 * np.cos(t - .4), .22 * np.sin(t - .4) + .02, np.cos(a) * .25 * np.cos(t - .4)]).T, np.tile([np.sin(a), .3, np.cos(a)], (8, 1)), .13, .04, .5 + .2 * np.sin(a * 3)) for a in np.linspace(0, 5.6, 8) for t in [np.linspace(0, 1.9, 8)]], rigid=True)
    add("topknot", [tube(s.at(180, 72, .06) + np.array([np.cos(np.linspace(0, 6.28, 14)) * .15, np.zeros(14), np.sin(np.linspace(0, 6.28, 14)) * .15]).T, .035, 6)], slot="accent", rigid=True)
    loose = lambda k, a=44, d=.62: [strand(s, (x * 20, 58), (x * a, 14), (.05, .10), fall=d, lean=(.05 * x, .05), wide=.085, thick=.035, shade=.6, wave=.3, turn=x) for x in k]
    add("pony", [cap(s, .03)] + back(s, rng(11), (180, 34), 34, .06) + tail(rng(12), s.at(180, 36, .06), 1.75, .17) + loose((-1, 1), 50, .62) + loose((-1, 1), 58, .35) + fringe(s, rng(13), 14, -8, 13, .15, 54, .12) + fringe(s, rng(66), 14, -2, 6, .11, 44, .15))
    add("pony", [tube(s.at(180, 34, .10) + np.array([np.cos(np.linspace(0, 6.28, 14)) * .13, np.sin(np.linspace(0, 6.28, 14)) * .13, np.zeros(14)]).T, .04, 6)], slot="accent", rigid=True)
    knot = s.at(180, 22, .17)
    add("bun", [cap(s, .035)] + back(s, rng(14), (180, 22), 34, .06) + loose((-1, 1), 50, .75) + [ball(knot, (.31, .29, .24), 7, 12, .45)] + [lock(knot + np.array([.31 * np.cos(t + a), .30 * np.sin(t + a), -.05 - .20 * np.sin(np.linspace(0, 3.14, 9))]).T, np.tile([0, 0, -1.], (9, 1)), .15, .05, .6) for a in np.linspace(0, 5.2, 6) for t in [np.linspace(0, 1.8, 9)]])
    add("bob", [cap(s)] + curtain(s, rng(15), 10, .62, 20, .21, bend=.24, front=36) + fringe(s, rng(16), 10, 5, 7, .15, 40, .09))
    add("long", [cap(s)] + curtain(s, rng(17), -6, 1.95, 20, .22, .10, wave=.35, front=40) + loose((-1, 1), 40, .95))
    add("half", [cap(s, .03)] + curtain(s, rng(18), 0, 2.0, 18, .20, .10, wave=.15, front=78) + back(s, rng(19), (180, 40), 14, .10) + loose((-1, 1), 44, .8))
    p = np.array([s.at(-120, -20, .08), [-.78, 6.55, -.12], [-.86, 6.20, .30], [-.76, 5.85, .78], [-.66, 5.45, 1.02], [-.62, 5.0, 1.16], [-.60, 4.6, 1.22]])
    add("braid", [cap(s, .035)] + [strand(s, (18 + 3 * np.sign(a - 18), np.interp(abs(a), [20, 70, 120, 180], [31, 52, 78, 88])), (a, max(line(a) + 2, -20)), (.05, .06), wide=.18, thick=.045, shade=.5 + .2 * np.sin(a)) for a in np.concatenate([np.arange(-172, -20, 11), np.arange(48, 185, 11)])] + plait(p, .20) + loose((-1, 1), 46, .55))
    # Parted in the middle and thrown out to both sides, down to the cheekbones
    def parted(seed, part, low, n, wide, l, reach=74, base=.05):
        r = rng(seed); out = []
        for k in (-1, 1):
            for i in range(n):
                f = (i + .5) / n; j = r.uniform(-1, 1, 4); az = part + k * (15 + (reach - 15) * f)
                out.append(strand(s, (part + k * (3 + 8 * f), 58 + 16 * f), (az, low - 20 * np.sin(f * 1.7) + 6 * j[0]), (base, l + .03 * j[1]), wide=wide * (1 + .25 * j[2]), thick=.055, shade=.5 + .32 * j[3], bend=-1.0 * k * (1 + .3 * j[0])))
        return out
    nape = lambda seed, fall: [strand(s, (a, 6), (a + 4 * np.sin(a), -26), (.05, .12), fall=fall * (1 + .25 * np.sin(a * 1.9)), lean=(.35 * np.sin(np.radians(a)), .28), wide=.17, thick=.05, shade=.5 + .3 * np.sin(a * 2.7 + seed), bend=-.25) for a in np.linspace(104, 256, 15)]
    over_ear = lambda seed, low: [strand(s, (k * a, 44), (k * (a + 8), low + 9 * np.sin(a * 1.3 + seed)), (.06, .15), wide=.17, thick=.05, shade=.5 + .3 * np.sin(a * 2.1 + seed), bend=-.4 * k) for k in (-1, 1) for a in np.linspace(66, 104, 6)]
    add("curtains", [cap(s)] + tops(51) + over_ear(1, -14) + parted(52, 4, 12, 9, .19, .15) + parted(53, 4, 20, 5, .14, .19, 60))
    add("wolf", [cap(s)] + tops(54) + over_ear(2, -22) + nape(3, .34) + swept(55, 18, 5, 12, .20, .15) + swept(56, 18, 14, 7, .14, .20))
    add("swept", [cap(s)] + tops(57) + over_ear(4, -6) + [strand(s, (a, line(a) + 1 + 3 * (k == 1) * abs(np.sin(a))), (a * .8 + 34 + 6 * np.sin(a * 1.3), 70 - 16 * k), (.01, .27 - .07 * k + .04 * np.sin(a * 1.7)), wide=.18, thick=.07, shade=.5 + .32 * np.sin(a * 2.3 + k), bend=.8) for k in (0, 1) for a in np.linspace(-58 + 4 * k, 58, 13)] + swept(58, -34, 6, 4, .11, .14))
    add("waves", [cap(s)] + curtain(s, rng(59), 24, 1.75, 22, .23, .16, bend=.35, wave=.75, front=44) + parted(60, 24, 16, 6, .20, .17, 74, .12) + loose((-1, 1), 50, 1.0))
    add("hime", [cap(s)] + curtain(s, rng(61), 0, 2.05, 24, .19, .03, front=58) + fringe(s, rng(62), 0, -10, 17, .15, 56, .13) + fringe(s, rng(63), 0, -6, 9, .12, 46, .16) + [strand(s, (k * 40, 40), (k * (56 + 5 * i), 4), (.08, .13), fall=.62, wide=.15, thick=.05, shade=.5 + .12 * i) for k in (-1, 1) for i in range(3)])
    add("lob", [cap(s)] + curtain(s, rng(64), -14, 1.05, 22, .22, .06, bend=.30, wave=.25, front=46) + parted(65, -14, 17, 6, .19, .17, 72, .12) + loose((-1, 1), 48, .55))
    add("receding", [cap(s, .035, 22)] + rows(s, rng(20), [(74, 40, 9, 70, 290, .18, .04, .04, .07, 6, .7), (52, 12, 14, 62, 298, .16, .04, .035, .06, 6, .8), (28, -14, 13, 76, 284, .15, .04, .025, .05, 4, .8), (4, -34, 10, 108, 252, .14, .035, .02, .04, 2, .7)]))
    add("under", rows(s, rng(21), [(22, -16, 13, 74, 286, .15, .04, .02, .06, 4, .9), (0, -36, 10, 106, 254, .15, .04, .02, .06, 2, .9)]) + fringe(s, rng(22), 12, 6, 8, .14, 46, .05, 27))             # what shows below a cloth or a hood

    jaw(c, add, rng)
    return parts


def jaw(c, add, rng):
    """Beards: locks fastened to the jaw. The mouth stays free."""
    s, m = c["skull"], c["mouth"]; my = m[12, 1]; r = rng(30)
    def on(az, el, lift): return s.at(az, el, lift)
    def patch(azs, els, length, wide, lift=.03, down=.8):
        out = []
        for e in els:
            for az in azs:
                j = r.uniform(-1, 1, 4); a = az + 4 * j[0]; p0 = on(a, e + 2 * j[1], .0); o = unit(p0 - MIDDLE - np.array([0, -.35, 0])); t = np.linspace(0, 1, 7)[:, None]; L = length * (1 + .25 * j[2])
                out.append(lock(p0 + o * lift * np.sin(t * np.pi * .75) + (unit(np.array([-.25 * np.sin(np.radians(a)), -down, .22])) * L) * t, np.tile(o, (7, 1)), wide, .035, .5 + .35 * j[3]))
        return out
    chin = lambda n: np.linspace(-34, 34, n); side = np.concatenate([np.linspace(-68, -36, 7), np.linspace(36, 68, 7)])
    tache = [lock(np.array([[k * (.02 + .26 * t), my + .115 - .13 * t ** 1.6, 0] for t in np.linspace(0, 1, 8)]) + [0, 0, float(np.nanmax(m[:, 2])) + .045] - np.array([[0, 0, .22 * t ** 2] for t in np.linspace(0, 1, 8)]), np.tile([0, .2, 1.], (8, 1)), .10, .04, .5) for k in (-1, 1)]
    add("tache", tache, kind="beard")
    h, skin, N = c["head"], c["skin"], c["normals"]
    def grown(f, lift, soft=.13):
        """Hair too short for locks: the skin itself, raised a little, with a torn edge."""
        from clothes import finer
        t = skin[(h[skin][:, :, 1].min(1) > 5.95) & (h[skin][:, :, 1].max(1) < 7.7) & (h[skin][:, :, 2].min(1) > -.15)]; used = np.unique(t); at = np.full(len(h), -1); at[used] = np.arange(len(used))
        q, t, n = finer(h[used], at[t], N[used]); x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        v = f(x, y, z) + .022 * np.sin(q[:, 0] * 11 + q[:, 1] * 7) + .035
        P, T, _, n, v = clip(q, t, v, n, v); return P + n * lift, T, np.stack([np.clip(v / soft, 0, 1), np.full(len(P), .42), np.full(len(P), GROWN)], 1)
    lip = lambda x: np.interp(x, np.abs(m[12:, 0]), m[12:, 1])
    under_lip = lambda x, y, z: np.where(x < .30, lip(x) - .115 - y + .10 * np.clip((x - .16) / .1, 0, 1), 1.0)
    cheeks = lambda x, y, z: np.minimum(6.60 + 1.05 * np.clip((x - .30) / .45, 0, 1) ** 1.3 - y, .84 - x)
    throat = lambda x, y, z: y - 6.16 - .22 * np.clip(x / .7, 0, 1)
    add("goatee", [grown(lambda x, y, z: np.minimum(np.minimum(under_lip(x, y, z), .17 - x), np.minimum(y - 6.27, z - 1.0)), .022)], kind="beard", line=0); add("goatee", patch(chin(5) * .20, (-45, -48), .15, .10), kind="beard", line=.5)
    add("short", [grown(lambda x, y, z: np.minimum(np.minimum(under_lip(x, y, z), cheeks(x, y, z)), throat(x, y, z)), .024)], kind="beard", line=0)
    add("full", [grown(lambda x, y, z: np.minimum(np.minimum(under_lip(x, y, z), cheeks(x, y, z)), throat(x, y, z)), .03)], kind="beard", line=0); add("full", patch(side, (-24, -31, -38), .24, .09, .03) + patch(chin(9), (-46, -49, -52, -55), .42, .15, .06) + tache, kind="beard", line=.5)
