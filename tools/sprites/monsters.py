"""Goblins and the Hobgoblin Chieftain. They share the human skeleton, folded down, so every weapon still fits."""
import math
from rig import CX, FOOT, bend
from anime_gob import bone, leaf, tuft, goblin_head                                   # noqa: F401  (goblin_head is asked for here)


def folds(c, pts_list, tone, ramps):
    for q in pts_list:
        c.poly(q, tone, only=ramps)


# ------------------------------------------------------------------ goblins
class Gob:
    """Where a goblin's joints are. They stand folded: spine pushed forward, knees out, arms a size too long."""

    def __init__(self, c, p, back, drop, wide=0.0, hunch=1.0, splay=1.0):
        self.c, self.p, self.back, self.wide, self.splay = c, p, back, wide, splay
        self.sy = 31 + p["bob"] + drop
        self.hy = min(45 + p["bob"] * 0.8 + drop * 0.38, 55)
        self.x = CX + p["lean"] + hunch * (1 if not back else 0.4)
        self.hx = CX + p["lean"] * 0.2 - hunch * 0.5

    def abs(self):
        return self.c.at(lambda x, y: (x, y))

    def torso(self):
        """x from the spine, y from the shoulders. The spine curves from the hips up to the shoulders."""
        span = self.hy - self.sy

        def w(x, y):
            t = max(0.0, 1 - y / span)
            low = max(0.0, y - span)
            return self.hx + (self.x - self.hx) * t ** 0.8 + x + self.p["sway"] * low * 0.10, self.sy + y
        return self.c.at(w), span

    def shoulder(self, near):
        s = (4.6 if near else 4.4) + self.wide
        return self.x + (-s if near != self.back else s), self.sy + 2.0

    def leg(self, near, r=1.0, tone="S"):
        c = self.abs()
        fx, lift = self.p["nf"] if near else self.p["ff"]
        fx = CX + (fx - CX) * self.splay
        s = -1 if near != self.back else 1
        hx, hy = self.hx + s * (2.5 + self.wide * 0.4), self.hy - 0.2
        ax, ay = fx - 0.6, FOOT - 2.2 - lift
        l = max(6.1, math.hypot(ax - hx, ay - hy) / 1.9)
        kx, ky = bend(hx, hy, ax, ay, l * 1.02, l * 0.98, 1)
        lv = (1, 2, 3) if near else (0, 1, 2)
        bone(c, (kx, ky), (ax, ay), [(0, 1.3 * r, 1.5 * r), (.3, 1.4 * r, 2.0 * r), (.75, 0.9 * r, 1.1 * r), (1, 1.0 * r, 1.0 * r)], tone, lv)
        bone(c, (hx, hy), (kx, ky), [(0, 2.3 * r, 2.2 * r), (.4, 2.5 * r, 2.0 * r), (.85, 1.6 * r, 1.6 * r), (1, 1.4 * r, 1.4 * r)], tone, lv)
        c.line(kx + 0.2, ky + 0.9 * r, kx + 1.5 * r, ky + 0.4, tone + "0", 0.25, only=tone)
        return (kx, ky), (ax, ay), lv

    def foot(self, a, lv, size=1.0, claws="T"):
        """A wide splayed foot with three claws."""
        c = self.abs()
        ax, ay = a
        lift = FOOT - 2.2 - ay
        g = ay + 2.2
        k = size
        c.blob([(ax - 2.1 * k, g - 0.1), (ax - 2.3 * k, g - 1.7), (ax - 0.8, ay - 0.8), (ax + 1.3, ay - 0.6), (ax + 3.4 * k, g - 1.8), (ax + 4.9 * k, g - 0.7), (ax + 4.7 * k, g - 0.1)], "S" + str(lv[1]), edge="K")
        c.poly([(ax - 0.6, ay - 0.6), (ax + 1.2, ay - 0.4), (ax + 3.6 * k, g - 1.6), (ax + 1.4, g - 1.0)], "S" + str(lv[2]), only="S")
        for i, x in enumerate((2.0, 3.4, 4.7)):
            x = ax + x * k
            c.poly([(x - 0.45, g - 1.0), (x + 0.6, g - 1.0), (x + 1.0, g + 0.1), (x - 0.1, g + 0.1)], claws + ("4" if lv[1] == 2 else "3"))
            c.line(x - 0.7, g - 1.1, x - 0.6, g, "K", 0.2, only="S")

    def arm(self, near, r=1.0, tone="S", grip=True, wraps=None):
        """Thin above, thick below, and a hand full of nails."""
        c = self.abs()
        p = self.p
        sx, sy = self.shoulder(near)
        hx, hy = p["mh"] if near else p["oh"]
        hy += p["bob"] * 0.5
        d = math.hypot(hx - sx, hy - sy)
        l = max(4.9, d / 1.94)
        raised = hy < sy + 1
        side = (-1 if near else 1) * (1 if not self.back else -1)
        if raised:
            side = -side if near else side
        if p["two"] and not near:
            side = -1
        ex, ey = bend(sx, sy, hx, hy, l, l, -side)
        lv = (1, 2, 3) if near else (0, 1, 2)
        bone(c, (sx, sy), (ex, ey), [(0, 2.0 * r, 2.0 * r), (.25, 2.1 * r, 2.1 * r), (.6, 1.4 * r, 1.4 * r), (1, 1.2 * r, 1.2 * r)], tone, lv, hot=near and tone == "S" and r > 1.1)
        bone(c, (ex, ey), (hx, hy), [(0, 1.2 * r, 1.3 * r), (.28, 1.7 * r, 1.9 * r), (.7, 1.2 * r, 1.2 * r), (1, 1.0 * r, 1.0 * r)], tone, lv)
        at = lambda t, o: (ex + (hx - ex) * t + (hy - ey) / max(math.hypot(hx - ex, hy - ey), .1) * o, ey + (hy - ey) * t - (hx - ex) / max(math.hypot(hx - ex, hy - ey), .1) * o)
        if wraps:
            w, a, b = wraps
            bone(c, at(a, 0), at(b, 0), [(0, 1.75 * r, 1.8 * r), (1, 1.4 * r, 1.4 * r)], w, lv if w != "T" else tuple(k + 1 for k in lv))
            n = max(2, int((b - a) * math.hypot(hx - ex, hy - ey) / 1.3))
            for i in range(1, n):
                t = a + (b - a) * i / n
                c.line(*at(t - .06, 1.8 * r), *at(t + .08, -1.8 * r), w + ("1" if near or w != "T" else "1"), 0.24, only=w)
        dx, dy = (hx - ex), (hy - ey)
        n = math.hypot(dx, dy) or 1
        dx, dy = dx / n, dy / n
        f = str(lv[1])
        if grip:
            c.limb(hx, hy, hx + dx * .2, hy + dy * .2, 1.75 * r ** .5, 1.7 * r ** .5, "S", lv, edge="K")
            for k in (-.7, .4):
                c.line(hx + k, hy + .3, hx + k + .1, hy + 1.6, "S0", 0.2, only="S")
        else:                                                     # an open claw
            c.limb(hx - dx * .4, hy - dy * .4, hx + dx * .4, hy + dy * .4, 1.45 * r ** .5, 1.4 * r ** .5, "S", lv, edge="K")
            for a, m in ((-0.95, 2.5), (-0.3, 3.3), (0.35, 3.1), (1.0, 2.5)):
                ca, sa = math.cos(a), math.sin(a)
                fx, fy = dx * ca - dy * sa, dx * sa + dy * ca
                q = 1.0 * side * (1 if not raised else -1)
                bx, by = hx + fx * 1.2, hy + fy * 1.2
                tx, ty = hx + fx * m, hy + fy * m
                c.line(bx, by, tx, ty, "S" + f, 0.42)
                c.poly([(tx - fy * .5, ty + fx * .5), (tx + fy * .5, ty - fx * .5), (tx + fx * 1.4, ty + fy * 1.4 + .3)], "T4" if near else "T3")
        return (ex, ey), at


def goblin(kind):
    drop, wide, hunch, splay = {"plain": (7.6, 0.2, 1.2, 1.12), "leather": (6.6, -0.1, 1.6, 1.05), "robe": (6.8, 0.0, 2.0, 1.0), "raider": (3.6, 2.4, 1.8, 1.3)}[kind]

    def draw(c, p, back):
        g = Gob(c, p, back, drop, wide, hunch, splay)
        {"plain": thief, "leather": poacher, "robe": seer, "raider": butcher}[kind](c, p, back, g)
    return draw


def bare(c, n, b, w, back, gut=0.0, rib=True):
    """A naked goblin's chest: collarbones, ribs, a hard little belly. b broad, w waist, n length."""
    c.blob([(-b + .4, .2), (-2, -1.6), (2, -1.6), (b - .4, .2), (b + .3, 3), (w + gut * .5, n * .55), (w + gut, n * .8), (w - .2, n + 1.2), (-w + .2, n + 1.2), (-w - .2, n * .75), (-w - .3, n * .5), (-b - .3, 3)], "S2", edge="K")
    if back:
        folds(c, [[(-b - 1, 1), (-1, -1.6), (-1.2, 3.6), (-3.4, 5.4), (-b - 1, 4.4)]], "S3", "S")
        folds(c, [[(b - 1.4, 0), (b + 2, 1), (w + 2, n + 2), (w - 1.6, n + 2), (w - .6, 5)], [(-w - 1, n - 2.6), (0, n - 1.6), (w + 1, n - 2.6), (w + 1, n + 1), (-w - 1, n + 1)]], "S1", "S")
        for i in range(4):                                                              # a spine you can count
            y = .8 + i * (n - 2) / 4
            c.poly([(-.5, y), (.6, y), (.8, y + .7), (.1, y + 1.2), (-.7, y + .7)], "S0" if i % 2 else "S1", only="S"); c.line(-.4, y, .3, y, "S4", 0.22, only="S")
        c.line(-1.6, 1.0, -3.6, 4.4, "S0", 0.26, only="S"); c.line(1.6, 1.0, 3.6, 4.4, "S0", 0.26, only="S")
        return
    folds(c, [[(-b - 1, .4), (-1.4, -1.6), (.2, 1.4), (-1.4, 3.6), (-b - 1, 4)], [(-w - .4, n * .55), (.6, n * .5), (2.2 + gut * .4, n * .72), (1.0, n * .95), (-w, n * .9)]], "S3", "S")
    folds(c, [[(b - 1.6, 0), (b + 2, 1), (w + 2 + gut, n + 2), (w - .8 + gut, n + 2), (w - .6 + gut * .6, n * .6), (b - 2.2, 4.2)], [(-w - 1, n - .4), (w + 2, n - .6), (w + 2, n + 2), (-w - 1, n + 2)]], "S1", "S")
    c.line(-b + 1.4, 1.0, -.4, 1.7, "S0", 0.26, only="S"); c.line(.8, 1.7, b - 1.2, .9, "S0", 0.26, only="S")
    c.line(-b + .8, 4.0, -.6, 4.4, "S0", 0.28, only="S"); c.line(1.2, 4.4, b - .8, 3.7, "S0", 0.28, only="S")
    if rib:
        for y in (5.3,):
            c.line(-w - .2, y, -1.8, y + .5, "S1", 0.25, only="S"); c.line(2.4, y + .4, w + .4, y - .1, "S0", 0.25, only="S")
    c.poly([(-b + .6, .3), (-2.6, -.8), (-2.4, .2), (-b + 1, 1.4)], "S4", only="S")
    c.poly([(.4 + gut * .3, n * .74), (1.3 + gut * .3, n * .74), (1.2 + gut * .3, n * .84), (.5 + gut * .3, n * .84)], "S0", only="S")


def rags(c, n, w, hem, back, seed=0):
    """A loincloth in strips, no two the same length."""
    cuts = ((-1.18, .62), (-.8, .92), (-.52, .66), (-.2, 1.0), (.06, .7), (.36, .96), (.62, .6), (.95, .86), (1.2, .55))
    cuts = cuts[seed:] + cuts[:seed]
    xs = [-1.18, -.86, -.52, -.2, .08, .38, .64, .95, 1.2]
    c.poly([(-w, n - .8), (w, n - .8)] + [(x * (w + .8), n + hem * k[1]) for x, k in zip(xs[::-1], cuts[::-1])], "C2", edge="K")
    folds(c, [[(-w - 1, n - 1), (-w * .45, n - 1), (-w * .7, n + hem), (-w - 2, n + hem)], [(w * .02, n), (w * .28, n), (w * .3, n + hem), (w * .08, n + hem)]], "C3", "C")
    folds(c, [[(w * .55, n - 1), (w + 1, n - 1), (w + 2, n + hem), (w * .7, n + hem)], [(-w * .34, n + .6), (-w * .12, n + .6), (-w * .1, n + hem), (-w * .44, n + hem)], [(-w, n), (w, n), (w, n + 1.0), (-w, n + .9)]], "C1", "C")


def tooth(c, x, y, h=2.4, w=.75, tone="T4"):
    c.poly([(x - w, y), (x + w, y), (x + .1, y + h)], tone, edge="K")


def thief(c, p, back, g):
    """The plain one. Everything he has on belonged to someone: a scarf, a key, one legging."""
    red = lambda pts, t="X1", e="K": c.poly(pts, t, edge=e)
    g.arm(False, wraps=("T", .42, .86) if back else None, grip=p["two"] or back)
    for near in (False, True):
        k, a, lv = g.leg(near)
        if near != back:                                               # a stolen legging, laced with string
            q = (k[0] * .7 + a[0] * .3, k[1] * .7 + a[1] * .3)
            bone(g.abs(), q, a, [(0, 1.9, 1.9), (1, 1.3, 1.3)], "W", tuple(i + 1 for i in lv))
            for t in (.3, .65):
                x, y = q[0] + (a[0] - q[0]) * t, q[1] + (a[1] - q[1]) * t
                c.line(x - 1.6, y - .5, x + 1.6, y + .4, "T4" if near else "T3", 0.25, only="W")
        g.foot(a, lv)
    c, n = g.torso()
    bare(c, n, 5.0, 4.3, back, gut=.9)
    c, n = g.torso()
    rags(c, n, 4.9, 5.6, back)
    c.poly([(-5.2, n - 1.5), (5.4, n - 1.5), (5.4, n + .3), (-5.2, n + .3)], "W1", edge="K"); c.line(-5, n - 1.1, 5, n - 1.1, "W3", 0.22, only="W")
    if not back:
        c.line(-4.9, .6, 4.6, n - 1.4, "W1", 0.85); c.line(-4.8, .1, 4.4, n - 2.0, "W3", 0.25, only="W")
        c.poly([(-1.0, n - 1.9), (1.6, n - 1.9), (1.6, n + .7), (-1.0, n + .7)], "M2", edge="K"); c.poly([(-.3, n - 1.2), (.9, n - 1.2), (.9, n), (-.3, n)], "K")
        s = p["sway"] * .5
        c.line(3.4, n, 3.6 + s, n + 2.4, "K", 0.2)                                      # the key to a door that is gone
        c.blob([(2.8 + s, n + 2.6), (3.7 + s, n + 1.8), (4.6 + s, n + 2.6), (3.7 + s, n + 3.5)], "M3", edge="K"); c.line(3.7 + s, n + 3.4, 3.8 + s, n + 5.6, "M3", 0.4); c.line(3.8 + s, n + 5.2, 4.8 + s, n + 5.2, "M3", 0.3)
    else:
        c.line(4.6, .2, -4.6, n - 1.6, "W1", 0.85); c.line(4.4, -.2, -4.6, n - 2.2, "W3", 0.25, only="W")
    # the scarf, and its two loose ends
    s = p["sway"]
    e = -1 if not back else 1
    red([(e * 3, -.4), (e * 5.6 + s * 1.2, 1.6), (e * 8.4 + s * 2.2, 1.0 + abs(s) * -.6), (e * 9.8 + s * 2.6, 3.4), (e * 7.4 + s * 2, 4.0), (e * 4.6 + s, 3.6), (e * 2, 1.8)])
    c.poly([(e * 3, 1), (e * 6 + s * 1.4, 2.6), (e * 9 + s * 2.4, 2.6), (e * 9.8 + s * 2.6, 3.6), (e * 5 + s, 3.8), (e * 2, 2)], "X0", only="K")
    red([(-4.6, -.6), (-1, -2.4), (3, -2.4), (5, -.6), (3.6, 1.6), (.4, 2.4), (-3.4, 1.6)])
    c.poly([(-4, .6), (0, 1.0), (4.6, -.4), (3.4, 1.7), (.4, 2.4), (-3.4, 1.6)], "X0", only="K")
    g.arm(True, wraps=("T", .42, .86) if not back else None)


def poacher(c, p, back, g):
    """The bowman. Long and stooped, a jerkin cut for a taller person, arrows over the shoulder."""
    far = g.shoulder(not back)
    c = g.abs()
    qx, qy = g.x + (-5.0 if not back else -1.0), g.sy + 2.4                               # quiver: behind him, or on show
    def quiver():
        for i, x in enumerate((-1.6, -.2, 1.2)):
            y = -6.4 - (i % 2) * 1.3
            c.line(qx + x - .9, qy - 1, qx + x - 2.0, qy + y, "T3", 0.32)
            c.poly([(qx + x - 3.2, qy + y - 1.4), (qx + x - 1.9, qy + y - 2.4), (qx + x - .5, qy + y - .8), (qx + x - 1.0, qy + y + 2.0), (qx + x - 2.4, qy + y + 1.6)], "X1" if i == 1 else "T4", edge="K")
            c.line(qx + x - 1.9, qy + y - 1.6, qx + x - 1.6, qy + y + 1.6, "K", 0.16)
        c.poly([(qx - 3.2, qy - 2.6), (qx + 1.0, qy - 4.0), (qx + 4.2, qy + 5.6), (qx + .4, qy + 7.0)], "W2", edge="K")
        c.poly([(qx - .6, qy - 3.6), (qx + 1.4, qy - 4.2), (qx + 4.6, qy + 5.6), (qx + 2.6, qy + 6.4)], "W1", only="W")
        c.poly([(qx - 3.4, qy - 2.8), (qx + 1.0, qy - 4.2), (qx + 1.6, qy - 2.4), (qx - 2.8, qy - 1.0)], "W4", only="W")
        c.line(qx - .8, qy + 3.6, qx + 3.4, qy + 2.2, "W0", 0.3, only="W")
    if not back:
        quiver()
    g.arm(False, .9, wraps=("W", .3, .88))
    for near in (False, True):
        k, a, lv = g.leg(near, .92)
        t = tuple(i + 1 for i in lv)
        q = (k[0] * .45 + a[0] * .55, k[1] * .45 + a[1] * .55)
        bone(g.abs(), q, a, [(0, 1.4, 1.5), (1, 1.2, 1.2)], "T", t)
        for u in (.25, .7):
            x, y = q[0] + (a[0] - q[0]) * u, q[1] + (a[1] - q[1]) * u
            c.line(x - 1.5, y + .4, x + 1.5, y - .5, "T1", 0.2, only="T")
        g.foot(a, lv)
    c, n = g.torso()
    bare(c, n, 4.6, 3.7, back)
    s = p["sway"]
    # jerkin with a split tail
    hem = [(5.4, n + 4.2), (3.6, n + 3.2), (2.4, n + 5.4), (.8, n + 1.8), (-.6, n + 1.8), (-2.2, n + 5.6), (-3.8, n + 3.4), (-5.8 + s * .4, n + 5.0)]
    c.poly([(-4.9, -.2), (-2.2, -1.6), (.4, 3.0), (3.0, -1.6), (5.0, -.2), (4.6, 4), (4.3, n - 1)] + hem + [(-4.4, n - 1), (-4.8, 4)] if not back else
           [(-4.9, -.2), (-2, -1.6), (2, -1.6), (5.0, -.2), (4.6, 4), (4.3, n - 1)] + hem + [(-4.4, n - 1), (-4.8, 4)], "C2", edge="K")
    folds(c, [[(-6, -1), (-2.4, -1.6), (-1.2, 3), (-2.4, n), (-3.4, n + 6), (-7, n + 6)]], "C3", "C")
    folds(c, [[(2.6, -2), (6, -1), (6, n + 6), (2.8, n + 6), (2.6, 5)], [(-1.4, n + .4), (.8, n + .4), (.4, n + 6), (-2.6, n + 6)], [(-5, n + .2), (5, n + .2), (5, n + 1.1), (-5, n + 1.1)]], "C1", "C")
    if not back:
        c.line(.4, 3.0, .5, n - 1.4, "C0", 0.3, only="C")
        for y in (3.8, 5.6):
            c.line(-.9, y, 1.7, y + .8, "T4", 0.26); c.line(-.9, y + .8, 1.7, y, "T3", 0.22)
        c.poly([(-4.6, 4.6), (-2.2, 4.4), (-2.0, 6.8), (-4.4, 7.0)], "C1", only="C"); c.line(-4.6, 5.6, -3.6, 5.6, "T3", 0.2, only="C"); c.line(-2.8, 6.2, -1.6, 6.2, "T3", 0.2, only="C")     # a patch
        c.line(-4.6, .4, 3.8, n - 2.2, "W1", 0.7); c.line(-4.6, 0, 3.8, n - 2.7, "W3", 0.2, only="W")
    c.poly([(-4.8, n - 1.4), (4.8, n - 1.4), (4.8, n + .3), (-4.8, n + .3)], "W1", edge="K"); c.line(-4.6, n - 1, 4.6, n - 1, "W3", 0.2, only="W")
    if not back:
        c.poly([(-.7, n - 1.8), (1.5, n - 1.8), (1.5, n + .7), (-.7, n + .7)], "T4", edge="K"); c.poly([(0, n - 1.0), (.8, n - 1.0), (.8, n), (0, n)], "K")
        c.blob([(2.2, n), (4.4, n), (4.9, n + 2.6), (3.4, n + 3.6), (1.9, n + 2.6)], "W2", edge="K"); c.line(2.2, n + 1.2, 4.6, n + 1.2, "W0", 0.25, only="W")
        for x in (-3.6, -2.2):                                                              # what he shot this week
            c.line(x, n, x + s * .3, n + 1.6, "K", 0.18); c.blob([(x - .8 + s * .3, n + 1.8), (x + s * .3, n + 1.0), (x + .8 + s * .3, n + 1.8), (x + .3 + s * .3, n + 3.4), (x - .3 + s * .3, n + 3.4)], "T4", edge="K")
    else:
        c.line(4.6, .4, -3.8, n - 2.2, "W1", 0.7)
        c = g.abs(); quiver()
    # the hood's collar
    c, n = g.torso()
    c.blob([(-5.4, 1.4), (-4.2, -1.6), (0, -2.8), (4.4, -1.6), (5.4, 1.2), (2.6, 2.4), (.6, 3.8), (-2.2, 2.6)], "C2", edge="K")
    folds(c, [[(-6, 1.6), (-4.2, -1.8), (-.6, -2.8), (-1.6, .6), (-3.4, 2.4)]], "C3", "C"); folds(c, [[(2.2, -2.8), (6, -1), (6, 2), (1.4, 4.2)]], "C1", "C")
    g.arm(True, .9, wraps=("W", .3, .88), grip=p["pull"] > 0 or p["nock"])


def seer(c, p, back, g):
    """The shaman. A pile of somebody's curtains walking about on two thin legs."""
    s = p["sway"]
    glow = p["glow"] > .4

    def sleeve(near):
        (e, at) = g.arm(near, .84, grip=near or back and not glow or not (p["two"] or glow or not near) and False)
        c = g.abs()
        hx, hy = p["mh"] if near else p["oh"]
        hy += p["bob"] * .5
        sx, sy = g.shoulder(near)
        lv = (1, 2, 3) if near else (0, 1, 2)
        bone(c, (sx, sy), e, [(0, 2.2, 2.2), (.5, 2.2, 2.2), (1, 2.2, 2.2)], "C", lv)
        q = at(.72, 0)
        ux, uy = hx - e[0], hy - e[1]
        d = math.hypot(ux, uy) or 1
        ux, uy = ux / d, uy / d
        hang = 3.6                                                       # cloth falls whatever the arm does
        pts = [at(0, 2.2), at(.5, 2.0), at(.74, 2.2), (q[0] + 1.6, q[1] + hang * .5), (q[0] + .8, q[1] + hang + 1.4), (q[0] - .4, q[1] + hang * .6), (q[0] - 1.6, q[1] + hang + .6), at(.3, -2.2 if ux * (1) >= 0 else 2.0), at(0, -2.2)]
        pts = [at(0, 2.1), at(.76, 2.2), (q[0] + ux * .8 + .9, q[1] + 1.8), (q[0] + 1.0, q[1] + hang + 1.6), (q[0] - .2, q[1] + hang), (q[0] - 1.4, q[1] + hang + .8), (e[0] * .6 + q[0] * .4 - .6, e[1] * .6 + q[1] * .4 + 2.6), at(0, -2.1)]
        c.poly(pts, "C" + str(lv[1]), edge="K")
        c.poly([(q[0] + 2, q[1] + 1), (q[0] + 1.2, q[1] + hang + 2), (q[0] - 2, q[1] + hang + 1), (e[0], e[1] + 1.2)], "C" + str(lv[0]), only="C")
        c.line(q[0] + ux * .6 + 1.4, q[1] + 1.4, q[0] + 1.0, q[1] + hang + 1.2, "T4" if near else "T2", 0.3, only="C")
        c.limb(hx, hy, hx, hy, 1.5, 1.5, "S", lv, edge="K") if near else None
    sleeve(False)
    for near in (False, True):
        k, a, lv = g.leg(near, .82)
        g.foot(a, lv, .95)
    c, n = g.torso()
    hem = [(6.8, 13.6), (5.4, 16.4), (4.2, 14.2), (2.6, 17.6), (1.0, 14.4), (-.8, 17.0), (-2.4, 14.6), (-4.0, 17.8), (-5.4, 14.8), (-7.6, 16.4)]
    c.poly([(-5.0, .2), (0, -1.8), (5.0, .2), (5.0, 6), (6.0, 11)] + hem + [(-6.2, 11), (-5.2, 6)], "C1", edge="K")
    # the over robe: open in front, trimmed with bone
    side = [(-5.0, .2), (-1.6, -1.6), (-.6, 4), (-1.4, 9), (-1.8, 13.2), (-3.4, 12.4), (-4.4, 14.6), (-5.8, 12.6), (-7.8, 14.0), (-6.2, 8), (-5.4, 5)]
    c.poly(side, "C2", edge="K"); folds(c, [[(-6, 0), (-3.4, -1), (-3.2, 6), (-4.6, 15), (-9, 15)]], "C3", "C")
    if not back:
        c.poly([(5.0, .2), (2.6, -1.6), (1.6, 4), (2.6, 9), (3.4, 12.8), (4.6, 12.0), (5.6, 14.0), (7.0, 12.4), (6.0, 8), (5.2, 5)], "C1", edge="K"); folds(c, [[(4.4, 0), (7, 2), (8, 14), (5, 14)]], "C0", "C")
        c.line(-1.0, 1.6, -1.7, 12.8, "T3", 0.32, only="C"); c.line(2.0, 2, 3.2, 12.4, "T2", 0.32, only="C")
        for i, y in enumerate((3.4, 5.2, 7.0)):                                       # a small ribcage, worn as a breastplate
            w = 3.0 - i * .35
            c.line(.5, y - .5, .5 - w, y + .5, "T4", 0.42); c.line(.5, y - .5, .5 + w, y + .5, "T3", 0.42)
        c.line(.5, 2.6, .5, 8.2, "T4", 0.5)
        c.poly([(-.6, 9.4), (1.6, 9.4), (1.4, 14.4), (.5, 15.6), (-.5, 14.4)], "T4", edge="K")            # a written charm
        c.line(.5, 10.2, .5, 11.6, "X1", 0.3); c.line(0, 12.2, 1.1, 12.8, "X1", 0.25); c.line(0, 13.6, 1.1, 13.4, "X1", 0.25)
    else:
        c.poly([(5.0, .2), (0, -1.8), (-2, 0), (-1, 9), (-.6, 14.8), (1, 12.6), (2.4, 14.4), (3.8, 12.4), (5.4, 14.2), (7.0, 12.4), (6.0, 8), (5.2, 5)], "C2", edge="K")
        folds(c, [[(2.8, -1), (7, 1), (8, 15), (3.8, 15)], [(-.6, 5), (.8, 5), (.6, 15), (-1, 15)]], "C1", "C")
        c.blob([(-1.8, 7), (.6, 4.6), (3, 7), (.6, 9.4)], "T3", only="C"); c.blob([(-.8, 7), (.6, 5.6), (2, 7), (.6, 8.4)], "C1", only="T"); c.poly([(.1, 6.4), (1.1, 6.4), (1.1, 7.6), (.1, 7.6)], "G3")     # an eye sewn on the back
        c.line(.6, 9.4, .6, 11.4, "T3", 0.3); c.line(-1.2, 8.8, -2, 10.4, "T3", 0.25); c.line(2.4, 8.8, 3.2, 10.4, "T3", 0.25)
    # collar: fur, and crow feathers standing out of it
    for x, y, tx, ty in ((-4.4, 1.6, -8.4, -.6), (-4.8, 2.6, -8.8, 3.2), (4.6, 1.4, 8.2, -.4)):
        c.poly(leaf((x, y - 1), (x, y + 1), (tx - s * .3, ty))[0], "K1", edge="K")
    c.poly([(-5.8, 2.0), (-5.4, -.8), (-2.6, -2.6), (2.6, -2.6), (5.4, -1), (6.0, 1.6), (4.4, 1.4), (4.6, 3.6), (2.8, 2.4), (2.4, 4.8), (.6, 3.0), (-.6, 5.2), (-1.8, 3.0), (-3.4, 4.6), (-3.8, 2.6), (-5.6, 3.8)], "W3", edge="K")
    folds(c, [[(1.8, -3), (7, -1), (6, 4), (1.6, 5)], [(-6, 2.4), (-3.6, 1.6), (-1, 2.2), (1, 2), (1, 5), (-6, 5)]], "W2", "W"); folds(c, [[(-5, -.6), (-2.6, -2.2), (-1, -2.2), (-2.6, -.6), (-4.8, .8)]], "W4", "W")
    sleeve(True)


def butcher(c, p, back, g):
    """The raider. Wide as a door, wearing pieces of the people who stood in front of him."""
    g.arm(False, 1.42, wraps=("W", .34, .84), grip=p["two"])
    for near in (False, True):
        k, a, lv = g.leg(near, 1.3)
        bl = (1, 2, 3) if near else (0, 1, 2)
        c = g.abs()
        q = (k[0] * .62 + a[0] * .38, k[1] * .62 + a[1] * .38)
        bone(c, q, a, [(0, 2.2, 2.3), (.6, 1.8, 1.9), (1, 1.7, 1.7)], "W", bl)
        x, y = a[0], a[1] + 2.2
        c.blob([(x - 2.4, y), (x - 2.6, y - 2.2), (x - .6, y - 3.2), (x + 1.8, y - 3.0), (x + 4.6, y - 1.8), (x + 5.6, y - .4), (x + 5.2, y)], "W" + str(bl[1]), edge="K")
        c.poly([(x + 2.6, y - 2.6), (x + 4.6, y - 1.8), (x + 5.6, y - .4), (x + 5.2, y), (x + 3.0, y)], "M" + ("2" if near else "1"), edge="K"); c.line(x + 3.2, y - 1.8, x + 4.6, y - 1.0, "M4" if near else "M2", 0.3, only="M")
        c.poly([(q[0] - 3.0, q[1] + .8), (q[0] - 2.2, q[1] - 1.4), (q[0] + 2.4, q[1] - 1.6), (q[0] + 3.0, q[1] + .4), (q[0] + 1.8, q[1] + .2), (q[0] + 1.2, q[1] + 1.6), (q[0], q[1] + .6), (q[0] - 1.2, q[1] + 1.8), (q[0] - 1.8, q[1] + .6)], "T" + ("3" if near else "2"), edge="K")
        if near != back:                                                        # one greave, from a knight
            bone(c, (k[0] + .4, k[1] - .4), (k[0] * .4 + a[0] * .6 + .4, k[1] * .4 + a[1] * .6), [(0, 1.7, 1.9), (.4, 1.9, 2.0), (1, 1.3, 1.4)], "M", (1, 2, 4) if near else (0, 1, 2))
    c, n = g.torso()
    b, w = 7.2, 5.2
    bare(c, n, b, w, back, rib=False)
    if not back:
        folds(c, [[(-6.4, .8), (-.6, 1.6), (-.4, 4.6), (-3.4, 5.6), (-6.6, 4.0)]], "S3", "S"); c.line(.4, 1.8, .4, n - 3, "S0", 0.3, only="S")
        c.line(-5.8, 5.2, -.4, 5.2, "S0", 0.35, only="S"); c.line(1.2, 5.2, 6.0, 4.6, "S0", 0.35, only="S")
        c.poly([(-5.6, 1.4), (-2.6, .8), (-2.8, 2), (-5.4, 2.6)], "S4", only="S")
        for y in (7.2, 9.2):
            c.line(-3, y, 3.6, y, "S1", 0.3, only="S")
        for x in (3.0, 4.6):                                                                 # paint: two fingers dragged down
            c.poly([(x - .5, .6), (x + .5, .6), (x + .3, 6.4), (x - .4, 7.4)], "X1", only="S")
    # half a coat of scales, strapped on
    k = -1 if not back else 1
    X = lambda v: v * k * -1 if back else v
    plate = [(-7.4, .6), (-1.6, -1.2), (.6, n - 1.4), (-5.6, n - .8), (-7.0, 5)]
    if back:
        plate = [(7.4, .6), (-5, -1.2), (-5.2, n - 1.4), (5.6, n - .8), (7.0, 5)]
    c.poly(plate, "W1", edge="K")
    ys = [0.4 + 1.9 * i for i in range(int(n / 1.9) + 1)]
    for i, y in enumerate(ys):
        for j in range(8):
            x = -7.4 + j * 2.0 + (i % 2)
            q = [(x - .9, y - .4), (x + .9, y - .4), (x + .8, y + .9), (x, y + 1.7), (x - .8, y + .9)]
            c.poly(q, "M2" if (x < -2) != back else "M1", only="W")
            c.poly([(x - .9, y - .4), (x - .1, y - .4), (x - .2, y + .7), (x - .8, y + .7)], "M4" if (x < -4) and not back and i < 3 else "M3" if x < -2 else "M2", only="M")
    c.line(*((-1.6, -1.2, .6, n - 1.4) if not back else (-5, -1.2, -5.2, n - 1.4)), "W3", 0.5)
    rags(c, n, 6.0, 6.8, back, 3)
    c.poly([(-6.4, n - 2), (6.6, n - 2), (6.6, n + .7), (-6.4, n + .7)], "W2", edge="K"); c.line(-6, n - 1.4, 6, n - 1.4, "W4", 0.25, only="W"); c.line(-6, n + .3, 6, n + .3, "W1", 0.35, only="W")
    if not back:
        c.blob([(-2.0, n - .6), (-1.4, n - 2.8), (.6, n - 3.3), (2.6, n - 2.8), (3.2, n - .6), (2.0, n + 1.5), (-.8, n + 1.5)], "M2", edge="K"); c.poly([(-1.4, n - .8), (-1, n - 2.4), (.8, n - 2.8), (0, n - 1)], "M4", only="M")
        c.poly([(-.6, n - 1.3), (.2, n - 1.3), (.2, n - .4), (-.6, n - .4)], "K"); c.poly([(1.0, n - 1.3), (1.8, n - 1.3), (1.8, n - .4), (1.0, n - .4)], "K"); c.line(-.3, n + .7, 1.6, n + .7, "K", 0.22)
        for x in (-4.6, 4.8):                                                              # ears, his counting system
            c.poly([(x - 1.0, n + .6), (x + 1.0, n + .6), (x + 1.2 + p["sway"] * .3, n + 3.6)], "S3" if x < 0 else "S2", edge="K")
    g.arm(True, 1.42, wraps=("W", .34, .84))
    # one pauldron: a buckler with other people's nails through it
    x, y = g.shoulder(True)
    c = g.abs()
    s = -1 if not back else 1
    for a, b_, t in (((x + s * 1.6, y - 3.4), (x + s * 3.8, y - 1.4), (x + s * 7.0, y - 6.0)), ((x - s * 1.0, y - 4.0), (x + s * 1.4, y - 4.0), (x + s * 1.8, y - 8.8)), ((x + s * 3.4, y - .8), (x + s * 3.8, y + 1.2), (x + s * 7.6, y + .2))):
        w_, d_, _ = leaf(a, b_, t, .4 * s)
        c.poly(w_, "T4", edge="K"); c.poly(d_, "T3", only="T")
    c.blob([(x - 4.6, y + 1.4), (x - 3.8, y - 2.6), (x, y - 4.6), (x + 3.8, y - 2.6), (x + 4.6, y + 1.4), (x + 2.4, y + 2.8), (x - 2.4, y + 2.8)], "M2", edge="K")
    c.poly([(x - 4.4, y + .6), (x - 3.6, y - 2.6), (x - .4, y - 4.2), (x - .8, y - 1.6), (x - 3, y + .4)], "M3", only="M"); c.poly([(x - 3.2, y - 1.4), (x - 1.8, y - 3), (x - .6, y - 3.2), (x - 2, y - 1.2)], "M6", only="M")
    c.poly([(x + 2.6, y - 4), (x + 5, y - 1), (x + 5, y + 3), (x + .6, y + 3), (x + 3, y)], "M1", only="M")
    c.line(x - 4.4, y + 1.6, x + 4.4, y + 1.6, "W1", 0.5, only="M")
    for k_ in (-3, 0, 3):
        c.poly([(x + k_ - .45, y + 1.2), (x + k_ + .45, y + 1.2), (x + k_ + .45, y + 2.1), (x + k_ - .45, y + 2.1)], "T4")


# ------------------------------------------------------------------ the Chieftain, on a sheet of his own
def chief_pose(p, back):
    """The common poses, played by someone four times as heavy: deeper crouch, wider feet, everything held longer and further out."""
    q = dict(p)
    s = -1 if not back else 1
    q["L"] = p["lean"] * 1.45
    q["B"] = p["bob"] * 1.25
    wide = 1.62 if not p["blink"] or not p["mouth"] else 1.5
    q["nf"] = (CX + (p["nf"][0] - CX) * wide, p["nf"][1] * 1.3)
    q["ff"] = (CX + (p["ff"][0] - CX) * wide, p["ff"][1] * 1.3)
    q["H"] = (p["mh"][0] + s * 2.8, p["mh"][1] + q["B"] * 0.5)                # the hand with the cleaver
    q["O"] = (p["oh"][0] - s * (5.0 if not p["two"] else 2.8), p["oh"][1] + q["B"] * 0.5)               # the hand with the gate
    q["yell"] = p["mouth"] == 2 and not p["blink"]
    q["hurt"] = p["mouth"] == 2 and p["blink"]
    q["dead"] = bool(p["rot"])
    q["wa"] = p["wa"]
    (hx, hy), (ox, oy) = q["H"], q["O"]
    if p["smear"]:
        if p["wa"] < -45:                                                    # over the top: the slab clears his own horns
            hx, hy = hx + 4, hy - 6
        ox, oy = ox - 3, oy + 2.5                 # and the gate drops out of the way of the shout
    if not p["rot"] and p["wa"] > 25 and not p["blink"]:                      # it stops in the ground, not under it
        hy, q["wa"] = hy - 3, 15
    if back and p["wa"] > -60 and not p["blink"]:
        hx = min(hx, 45.6)
    q["H"], q["O"] = (hx, hy), (ox, oy)
    q["tx"], q["sy"] = CX + q["L"], 24.6 + q["B"]
    return q


def settle(c, p, more=0.0):
    """Someone this thick falls onto the ground, not halfway through it."""
    d = abs(math.degrees(p["rot"]))
    if d > 1:
        k = min(1.0, d / 80)
        c.shift = (c.shift[0] + min(9, 14 * k), c.shift[1] - 4 - (6.5 + more) * k)


def chief_arm(c, q, back, near):
    s = (-1 if near else 1) * (1 if not back else -1)
    sx, sy = q["tx"] + s * 10.8, q["sy"] + 3.4
    hx, hy = q["H"] if near else q["O"]
    c.at(lambda x, y: (x, y))
    d = math.hypot(hx - sx, hy - sy)
    l = max(8.4, d / 1.93)
    ex, ey = bend(sx, sy, hx, hy, l, l, -s if hy > sy else s)
    lv = (1, 2, 3) if near else (0, 1, 2)
    bone(c, (sx, sy), (ex, ey), [(0, 4.6, 4.6), (.3, 5.2, 5.0), (.6, 4.0, 4.2), (1, 3.2, 3.2)], "S", lv, hot=near)
    bone(c, (ex, ey), (hx, hy), [(0, 3.2, 3.2), (.3, 4.6, 4.4), (.7, 3.2, 3.2), (1, 2.6, 2.6)], "S", lv)
    n = math.hypot(hx - ex, hy - ey) or 1
    ux, uy = (hx - ex) / n, (hy - ey) / n
    at = lambda t, o: (ex + (hx - ex) * t + uy * o, ey + (hy - ey) * t - ux * o)
    vx, vy = ex - sx, ey - sy
    m = math.hypot(vx, vy) or 1
    b = lambda t, o: (sx + vx * t + vy / m * o, sy + vy * t - vx / m * o)
    c.line(*b(.45, -1.6), *b(.85, .6), "S0", 0.32, only="S")                    # the cut between two muscles
    c.line(*b(.86, 1.8), *at(.18, .8), "S0", 0.3, only="S")
    # bracer: iron over hide, one row of teeth
    bone(c, at(.40, 0), at(.86, 0), [(0, 4.3, 4.2), (.5, 4.0, 3.9), (1, 3.4, 3.4)], "W", lv)
    bone(c, at(.50, 0), at(.74, 0), [(0, 4.5, 4.4), (1, 4.0, 4.0)], "M", (1, 2, 3) if near else (0, 1, 2))
    for o in (-2.4, 0, 2.4):
        x, y = at(.62, o)
        c.poly([(x - .55, y - .55), (x + .55, y - .55), (x + .55, y + .55), (x - .55, y + .55)], "T4" if near else "T2")
    c.limb(hx - ux * .3, hy - uy * .3, hx + ux * .4, hy + uy * .4, 3.2, 3.2, "S", lv, edge="K")
    for k in (-1.4, 0, 1.4):
        c.line(hx + k, hy + .2, hx + k - .2, hy + 2.8, "S0", 0.24, only="S")


def pauldron(c, x, y, s, near):
    """Another captain's shield, cut in half, with three tusks through it."""
    hi, mid, lo = ("M4", "M2", "M1") if near else ("M2", "M1", "M0")
    for a, b, t, bow in (((x - s * 3.2, y - 2.4), (x + s * .2, y - 3.4), (x - s * 2.0, y - 11.0), .6), ((x + s * .4, y - 3.4), (x + s * 3.6, y - 2.4), (x + s * 4.6, y - 11.4), -.8), ((x + s * 3.8, y - 2.2), (x + s * 5.4, y + .8), (x + s * 10.0, y - 5.4), -.9)):
        w, d, _ = leaf(a, b, t, bow * s)
        c.poly(w, "T4" if near else "T3", edge="K"); c.poly(d, "T3" if near else "T2", only="T")
    c.blob([(x - 5.4, y + 4.8), (x - 3, y + 7.2), (x, y + 6.0), (x + 3, y + 7.2), (x + 5.4, y + 4.8), (x + 4, y + 1), (x - 4, y + 1)], "M0" if not near else "M1", edge="K")
    c.blob([(x - 6.6, y + 3.6), (x - 5.8, y - 2.0), (x - 1.4, y - 5.0), (x + 3, y - 4.4), (x + 6.4, y - .6), (x + 6.6, y + 3.6), (x + 2.4, y + 5.2), (x - 2.4, y + 5.2)], mid, edge="K")
    c.poly([(x - 7, y + 3), (x - 5.8, y - 2), (x - 1.4, y - 5), (x + 1.6, y - 5), (x - 1.8, y - .6), (x - 3.6, y + 4)], hi if near else mid, only="M")
    c.poly([(x + 3.0, y - 5), (x + 7, y - 1), (x + 7, y + 5.6), (x - 1, y + 5.6), (x + 3.4, y + 1.6)], lo, only="M")
    if near:
        c.poly([(x - 4.8, y - .8), (x - 2.6, y - 3.6), (x - .8, y - 4.2), (x - 3.0, y - .6), (x - 4.4, y + 1.0)], "M6", only="M")
    c.line(x - 6.2, y + 3.4, x + 6.2, y + 3.4, "W2" if near else "W1", 0.7, only="M")
    for k in (-4.4, -1.5, 1.5, 4.4):
        c.poly([(x + k - .5, y + 2.9), (x + k + .5, y + 2.9), (x + k + .5, y + 3.9), (x + k - .5, y + 3.9)], "T4" if near else "T2")
    c.line(x + 1.0, y - 3.4, x + 2.2, y - .6, "K", .3, only="M"); c.line(x + 2.2, y - .6, x + 1.2, y + 1.2, "K", .3, only="M")


def banner(c, q, back):
    """A torn war flag tied round the neck. It says which way he is going before he does."""
    x0, y0, s = q["tx"], q["sy"], q["sway"]
    c.at(lambda x, y: (x0 + x + s * max(0, y) * .16 - q["L"] * max(0, min(1, y / 24)) * .7, y0 + y))
    if not back:
        c.poly([(-9, 1), (9, 1), (11.6, 14), (12.6, 24), (10.6, 22.6), (9.8, 27.4), (7.4, 24), (4, 28), (-3, 25), (-6.4, 29.6), (-8.6, 24.6), (-11.6, 28.4), (-12.4, 22), (-14.6, 24.4), (-12.6, 12)], "C1", edge="K")
        folds(c, [[(-10, 2), (-7, 2), (-9, 14), (-10, 30), (-16, 26), (-13, 12)]], "C2", "C"); folds(c, [[(7, 2), (13, 2), (14, 28), (9, 28), (9, 14)]], "C0", "C")
        return
    c.poly([(-9.4, -.6), (0, -2.2), (9.4, -.6), (12, 10), (12.8, 21), (10.2, 19.6), (9.6, 25), (6.6, 21), (4.8, 26.4), (1.4, 22.4), (-1.6, 27), (-4, 22.2), (-7, 26), (-9, 20.6), (-12.6, 22.4), (-12, 10)], "C2", edge="K")
    folds(c, [[(-10, 0), (-5.6, -1), (-7.4, 10), (-7.6, 28), (-14, 24), (-12.6, 10)]], "C3", "C")
    folds(c, [[(5.4, -1), (10, 0), (14, 22), (8, 26), (7.4, 10)], [(-1.4, 3), (.8, 3), (1.8, 27), (-2.6, 27)], [(-9, -1), (9, -1), (9, 2.4), (0, 3.6), (-9, 2.4)]], "C1", "C")
    c.blob([(-4.4, 9.4), (0, 6.6), (4.4, 9.4), (3.4, 13.4), (1.6, 15.8), (-1.6, 15.8), (-3.4, 13.4)], "T3", only="C")               # his sign: a horned skull, painted by hand
    for k in (-1, 1):
        c.poly([(k * 3, 8), (k * 6.4, 6.4), (k * 7.2, 2.2), (k * 8.6, 6.6), (k * 7, 9.8), (k * 3.8, 10.8)], "T3", only="C"); c.poly([(k * .7, 10.4), (k * 3, 9.8), (k * 2.6, 12.4), (k * .9, 12.4)], "C0", only="T")
    c.line(-1.2, 14.6, 1.2, 14.6, "C0", .3, only="T"); c.line(5, 12, 8.6, 16, "C0", .4, only="CT")


def chief_body(c, p, back):
    settle(c, p)
    q = chief_pose(p, back)
    tx, sy, B = q["tx"], q["sy"], q["B"]
    if not back:
        banner(c, q, back)
    chief_arm(c, q, back, False)
    c.at(lambda x, y: (x, y))
    hip = 45.4 + B * 0.9
    far = -1 if back else 1
    if not back:
        pauldron(c, tx + far * 11.8, sy + .6, far, False)
    for near in (False, True):
        fx, lift = q["nf"] if near else q["ff"]
        hx = CX + q["L"] * .15 + (-5 if near != back else 5)
        ax, ay = fx, 56 - lift
        l = max(6.2, math.hypot(ax - hx, ay - hip) / 1.92)
        kx, ky = bend(hx, hip, ax, ay, l, l, 1)
        lv = (1, 2, 3) if near else (0, 1, 2)
        c.at(lambda x, y: (x, y))
        bone(c, (kx, ky), (ax, ay), [(0, 3.4, 3.6), (.35, 3.6, 4.6), (.8, 2.8, 3.0), (1, 3.0, 3.0)], "S", lv)
        bone(c, (hx, hip), (kx, ky), [(0, 5.0, 4.8), (.4, 5.4, 5.0), (.9, 3.8, 3.8), (1, 3.6, 3.6)], "S", lv)
        c.line(kx - .6, ky + 1.6, kx + 3, ky + .8, "S0", .35, only="S")
        a, b = (kx * .5 + ax * .5, ky * .5 + ay * .5), (ax, ay + .4)
        bone(c, a, b, [(0, 4.0, 4.2), (.5, 3.7, 3.9), (1, 3.5, 3.6)], "W", lv)
        for t in (.2, .6):
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            c.line(x - 4, y + .6, x + 4, y - .4, "T3" if near else "T1", .35, only="W")
        c.blob([(ax - 4.2, ay + 4), (ax - 4.4, ay + 1.4), (ax - 1, ay - .8), (ax + 3, ay - .4), (ax + 7, ay + 1.6), (ax + 8.4, ay + 3.4), (ax + 8, ay + 4)], "S" + str(lv[1]), edge="K")
        c.poly([(ax - 1, ay - .4), (ax + 3, ay - .2), (ax + 6.6, ay + 1.6), (ax + 2, ay + 1.6)], "S" + str(lv[2]), only="S")
        for k in (3.2, 5.4, 7.6):
            c.poly([(ax + k - .9, ay + 2.2), (ax + k + .8, ay + 2.2), (ax + k + 1.4, ay + 4.1), (ax + k - .7, ay + 4.1)], "T4" if near else "T2", edge="K")
    c.at(lambda x, y: (tx - q["L"] * .85 * max(0, min(1, y / 19)) + x, sy + y))
    n = hip - sy                                                                         # shoulders to hips, about 19
    c.blob([(-11.8, 2.2), (-9.4, -2.0), (-4, -4.4), (4, -4.4), (9.4, -2.0), (11.8, 2.2), (11.4, 7), (8.8, 11.4), (7.8, 15), (8.4, n), (0, n + 2), (-8.4, n), (-7.8, 15), (-8.8, 11.4), (-11.4, 7)], "S2", edge="K")
    if not back:
        # hard light from the left, hard shadow from the jaw and under every muscle
        folds(c, [[(-12, 2), (-8, -2), (-1.4, .6), (-.4, 5), (-3.4, 8.2), (-8, 8.6), (-11.4, 7)], [(1.8, .8), (6, .4), (6.6, 4), (4.4, 7), (1.6, 5.4)], [(-6.4, 11), (-1, 10.4), (-1.2, 13), (-6, 13.2)], [(-6, 14), (-1.2, 13.8), (-1.2, 16.4), (-5.6, 16.4)]], "S3", "S")
        folds(c, [[(7.4, -2), (13, 1), (12, 8), (9, 12), (8.6, n + 2), (4.6, n + 2), (5.8, 13), (6.4, 9), (9, 5)], [(-11.4, 7.2), (-7.6, 8.8), (-3, 8.4), (.4, 5.8), (4.2, 8), (9.4, 6.4), (8.4, 10), (4, 9.6), (.8, 9), (-3, 10.4), (-9, 10.8)]], "S1", "S")
        folds(c, [[(-6, -3.4), (6.6, -3.4), (8.6, .4), (5, 3.0), (1.4, 1.6), (-3.4, 1.2)]], "S0", "S")
        c.poly([(-9.8, 1.2), (-6.4, -.4), (-4.4, .6), (-6.4, 2.4), (-9.8, 4)], "S6", only="S")
        c.line(.6, 2, .8, 8.6, "S0", .45, only="S")
        for y in (10.6, 13.4, 16.2):
            c.line(-5, y + .2, -.2, y, "S0", .32, only="S"); c.line(1.6, y, 5.6, y - .2, "S0", .32, only="S")
        c.line(.7, 9, .5, n, "S0", .32, only="S"); c.line(-7.4, 12, -5.4, 16, "S1", .5, only="S")
        c.line(-8.4, 2.6, -.8, 9.4, "S0", .75, only="S"); c.line(-7.8, 2.2, -.4, 8.8, "S4", .28, only="S")                        # the scar somebody left
        for k in (.18, .42, .66, .9):
            x, y = -8.2 + 7.4 * k, 2.6 + 6.6 * k
            c.line(x - 1.1, y + 1.3, x + 1.1, y - 1.3, "S0", .3, only="S")
        for x in (4.6, 6.8, 9.0):                                                                                                # and the paint he puts on himself
            c.poly([(x - .7, 1.0), (x + .7, .8), (x + .3, 7.0), (x - .5, 9.0)], "X1", only="S")
    else:
        folds(c, [[(-12, 1), (-5, -3), (-1, -1), (-1.4, 7), (-5, 10), (-11, 7)]], "S3", "S"); folds(c, [[(5, -4), (13, 1), (11, 9), (9, n + 2), (3.6, n + 2), (6, 9)]], "S1", "S"); c.line(0, 6, 0, n, "S0", .5, only="S")
    # skirt of torn hide and flags, belt of everyone who tried
    h = n + p["sway"] * 0
    c.poly([(-9, h - 1), (9, h - 1), (11.6, h + 5), (10.4, h + 10.4), (7.8, h + 7.4), (6, h + 12), (3.6, h + 8), (1.2, h + 11.6), (-1.6, h + 8.4), (-4, h + 12.4), (-6.4, h + 7.6), (-9.4, h + 11.4), (-11.8, h + 5)], "C2", edge="K")
    folds(c, [[(-10, h - 1), (-5.4, h - 1), (-6.4, h + 8), (-7.4, h + 13), (-13, h + 12)], [(-1.4, h), (1, h), (1.6, h + 12), (-1, h + 9)]], "C3", "C")
    folds(c, [[(4.6, h - 1), (10, h - 1), (13, h + 12), (6.4, h + 13)], [(-4.6, h), (-2.4, h), (-2.6, h + 13), (-5, h + 12)], [(-10, h - 1), (10, h - 1), (10.6, h + 2.4), (-10.6, h + 2.4)]], "C1", "C")
    for x in (-7.6, 3.4, 7.8):
        c.line(x, h + 2.4, x * 1.12, h + 8, "K", .28, only="C")
    c.poly([(-9.6, h - 2.4), (9.6, h - 2.4), (9.8, h + 1.4), (-9.8, h + 1.4)], "W1", edge="K"); c.line(-9.2, h - 1.8, 9.2, h - 1.8, "W4", .32, only="W"); c.line(-9.2, h + .8, 9.2, h + .8, "W0", .4, only="W")
    if not back:
        for x, r, t in ((-6.8, 1.9, "T3"), (7.0, 1.7, "T2")):
            y = h + 1.4
            c.blob([(x - r, y), (x, y - r * .9), (x + r, y), (x + r * .6, y + r * 1.7), (x - r * .6, y + r * 1.7)], t, edge="K")
            c.poly([(x - r * .7, y), (x - .2, y), (x - .2, y + 1.1), (x - r * .7, y + 1.1)], "K"); c.poly([(x + .3, y), (x + r * .7, y), (x + r * .7, y + 1.1), (x + .3, y + 1.1)], "K")
        c.blob([(-3.0, h - 1.6), (-2.2, h - 4.4), (.6, h - 5.4), (3.4, h - 4.4), (4.2, h - 1.6), (2.8, h + 1.4), (2.4, h + 3.4), (-1.2, h + 3.4), (-1.6, h + 1.4)], "T4", edge="K")            # a champion for a buckle
        c.poly([(1.4, h - 6), (5, h - 4), (5, h + 1), (2.6, h + 4), (1.2, h + 4), (2.6, h)], "T3", only="T")
        c.poly([(-2.0, h - 2.2), (.1, h - 1.6), (-.2, h + .2), (-1.9, h - .2)], "K"); c.poly([(1.2, h - 1.6), (3.3, h - 2.2), (3.1, h - .2), (1.4, h + .2)], "K"); c.poly([(.4, h + .4), (.9, h + .4), (1.1, h + 1.4), (.2, h + 1.4)], "K")
        for x in (-.8, .2, 1.2, 2.2):
            c.line(x, h + 2.0, x, h + 3.2, "K", .18)
    if back:
        banner(c, q, back)
    # a mane of fur and hair across the shoulders
    c.at(lambda x, y: (tx + x, sy + y))
    pts = [(-9.6, 3.0), (-9.8, -1.4), (-5.8, -4.8), (5.8, -4.8), (9.8, -1.4), (9.6, 3.0), (7.2, 1.2), (6.6, 4.6), (4.6, 1.6), (3.0, 4.0), (1.2, .8), (-1.0, 3.4), (-2.6, .8), (-4.6, 4.4), (-6.0, 1.4), (-8.0, 4.4)]
    if back:
        c.poly(pts, "W2", edge="K"); folds(c, [[(-9.8, 0), (-5.8, -4.8), (-1, -4.8), (-4, 0), (-8, 2)]], "W3", "W"); folds(c, [[(3, -5), (10, -1), (10, 5), (2, 5), (5, 0)]], "W1", "W")
    else:
        for s_ in (-1, 1):
            m = [(s_ * x, y) for x, y in ((4.8, -4.6), (9.4, -2.6), (10.4, 1.6), (8.4, .8), (8.0, 4.6), (6.2, 1.4), (5.0, 4.0), (4.2, -.4))]
            c.poly(m, "W2" if s_ < 0 else "W1", edge="K"); c.line(s_ * 6, -3, s_ * 8.4, -.6, "W4" if s_ < 0 else "W2", .3, only="W")
        c.line(-5.2, 1.6, 0, 4.4, "M1", .5); c.line(0, 4.4, 5.8, 1.6, "M0", .5)                                               # the chain that holds it all
        for x, y in ((-3.6, 2.5), (-1.4, 3.7), (3.4, 2.8)):
            c.poly([(x - .6, y - .6), (x + .6, y - .6), (x + .6, y + .6), (x - .6, y + .6)], "M3", edge="K")
    c.at(lambda x, y: (x, y))
    chief_arm(c, q, back, True)
    c.at(lambda x, y: (x, y))
    if back:
        pauldron(c, tx + far * 11.8, sy + .6, far, False)
    pauldron(c, tx - far * 11.8, sy + .8, -far, True)


# -- the face. Fine pixels again.
GLARE_N = ["KKKKK..........", ".KKKKKKKK......", "..KKKKKKKKKKK..", "..KLLLGKKGGKKKK", "...KLLGKKGGGKK.", "...KKLLKKGGgK..", ".....KKGGgKK...", ".......KKK....."]
GLARE_F = [".......KKK", "....KKKKK.", "..KKKKKKK.", "KKKKKGLLK.", ".KGGKKLLK.", ".KgGKKLK..", "..KgGKK...", "...KKK...."]
FURY_N = ["KKKKK..........", "KKKKKKKKK......", ".KKKKKKKKKKK...", "KKLLLGKKKKKKKK.", "KLLwLLKKlGGGKK.", ".KLwwLKKLlGGK..", ".KLLwLKKLlGK...", "..KKLLLLGGKK...", "....KKKKKK....."]
FURY_F = [".......KKK", "....KKKKKK", "..KKKKKKKK", "KKKKKGLLLK", "KGGlKLwLLK", ".KGLKLwwK.", ".KGLKLLLK.", "..KGLLKK..", "...KKKK..."]
C_WINCE_N = ["...............", "KKK............", ".KKKKKK........", "...KKKKKKK.....", "......KKKKKK...", "....KKKKKK.....", "..KKKKK........", "..KK..........."]
C_WINCE_F = ["..........", ".......KKK", ".....KKKK.", "..KKKKK...", ".KKKKK....", "...KKKKK..", "......KKK.", ".........."]
C_SHUT_N = ["...............", "KKKK...........", ".KKKKKKK.......", "...KKKKKKKKK...", ".....bbKKKKKK..", "........bbb....", "...............", "..............."]
C_SHUT_F = ["..........", ".......KKK", ".....KKKK.", "..KKKKK...", ".KKKKbb...", "...bb.....", "..........", ".........."]


def horn(c, s, near, f):
    t1, t2, t3 = ("T4", "T3", "T1") if near else ("T3", "T2", "T1")
    x = lambda v: s * v
    c.blob([(x(13), -17), (x(20), -22), (x(29), -22.6), (x(35), -30), (x(35.6), -40), (x(32), -52), (x(41.6), -42), (x(43.6), -29), (x(38), -16), (x(27), -9.4), (x(16), -7)], t1, edge="K")
    c.poly([(x(16), -6), (x(27), -13), (x(36), -20), (x(40), -31), (x(38.6), -43), (x(33), -52), (x(43), -42), (x(46), -29), (x(39), -14), (x(27), -7)], t2, only="T")
    if near:
        c.poly([(x(19), -20.4), (x(28), -21), (x(33.6), -26.6), (x(28.6), -18.6), (x(20), -17.4)], "T6", only="T")
    for a, b in (((19, -21.6), (21, -8.6)), ((24.6, -22), (28.6, -9.4)), ((30, -23), (36, -14)), ((34.4, -28), (42.6, -24)), ((35.8, -35), (43.4, -34)), ((35, -42), (41, -42.6))):
        c.line(x(a[0]), a[1], x(b[0]), b[1], t3, .7, only="T")
    if near:                                                               # an iron cuff over an old break
        c.poly([(x(29), -24), (x(33.4), -28.6), (x(42.6), -22), (x(37.6), -14.6)], "M2", edge="K"); c.poly([(x(29.6), -23.6), (x(33.2), -27.4), (x(35.6), -25.6), (x(32), -21.8)], "M4", only="M")


def chief_head(helm):
    def draw(c, p, back):
        settle(c, p)
        q = chief_pose(p, back)
        push = 2.0 if q["yell"] else 0.0
        cx = round((q["tx"] + p["hx"] + (3.0 if not back else 1.0) + push * .6) * 2) / 2
        cy = round((q["sy"] - 6.2 + p["hy"] + push * .5) * 2) / 2
        c.at(lambda a, b: (cx + a / 2.0, cy + b / 2.0))
        f = p["sway"] * 1.6
        class H:
            pass
        h = H(); h.c = c

        def stamp(x, y, rows):
            from anime_gob import KEYS
            for j, row in enumerate(rows):
                for i, ch in enumerate(row):
                    if ch != ".":
                        c.pix2(x + i, y + j, KEYS[ch])
        rage = p["mouth"] > 0 and not p["blink"]
        droop = 8 if q["hurt"] or q["dead"] else -4 if q["yell"] else 0
        if helm == "bare":                                                 # what the helmet kept in: a rope of black hair
            c.poly([(-6, -16), (-4, -28), (-12, -36), (-26 - f * 2, -35), (-40 - f * 5, -25), (-33 - f * 4, -26), (-37 - f * 6, -14), (-27 - f * 3, -24), (-18 - f, -27), (-9, -22), (-8, -14)], "K1", edge="K")
            c.line(-12, -33, -27 - f * 2, -31, "H0", .8, only="K")
        for s, near in ((-1, True), (1, False)):
            y = -8 + droop - f * s * .5
            if helm != "bare" or True:
                c.blob([(s * 14, -5), (s * 24, -9 + droop * .4), (s * 36, y - 3), (s * 32, y + 3), (s * 30, y + 1.6), (s * 27, y + 8), (s * 21, 6 + droop * .4), (s * 14, 7)], ("S2" if near else "S1") if not back else "S1", edge="K")
                if not back:
                    c.poly([(s * 17, -1), (s * 25, -4 + droop * .4), (s * 32, y), (s * 25, y + 6), (s * 17, 4)], "S0", only="S")
                c.blob([(s * 25, y + 6), (s * 28.4, y + 8), (s * 27, y + 12.4), (s * 23.4, y + 9.6)], "T4" if near else "T3", edge="K")
        if back:
            c.blob([(-18, 0), (-15, -14), (0, -20), (16, -14), (19, 0), (17, 12), (8, 18), (-8, 18), (-16, 12)], "S2", edge="K")
            c.poly([(-19, 0), (-14, -15), (0, -20), (-3, -8), (-9, 4), (-14, 14)], "S3", only="S"); c.poly([(5, -20), (20, -8), (20, 14), (2, 20), (11, 6)], "S1", only="S")
            c.line(0, 2, .6, 15, "S0", .8, only="S"); c.line(-7, 13, -2, 15, "S0", .6, only="S"); c.line(3, 15, 8, 13, "S0", .6, only="S")
            if helm != "bare":                                             # a mane, or from behind he seems to have a second face
                for x, l in ((-15, 15), (-9, 20), (-3, 23), (4, 21), (10, 23), (15, 15)):
                    tuft(c, (x - 4.4, -4), (x + 4.4, -4), (x - f * 1.4, l), bow=1.2)
                for x in (-11, -4, 6):
                    c.line(x, 1, x - .6 - f * .7, 11, "H0", .6, only="K")
        else:
            c.blob([(-18, -4), (-15, -15), (0, -21), (16, -15), (20.6, -4), (21, 5), (18, 13), (10, 18), (0, 18), (-11, 14), (-17.4, 6)], "S2", edge="K")
            c.poly([(-17, -1), (-4, 3), (4, 2), (5, 7), (-6, 8), (-15, 6)], "S3", only="S"); c.poly([(11, 2), (19, -1), (20, 5), (12, 7)], "S3", only="S")
            if helm != "bare":                                             # the iron throws a black shadow and the eyes burn in it
                c.poly([(-20, -22), (22, -22), (22, -4), (13, -.6), (7, 2.4), (0, 1), (-9, -2), (-20, -3)], "S0", only="S")
            else:
                c.poly([(-13, -14), (0, -20), (12, -15), (6, -11), (-6, -10)], "S3", only="S"); c.poly([(-9, -14), (-1, -18), (3, -17), (-3, -13)], "S6", only="S")
                c.poly([(-19, -8), (-6, -8), (5, -3), (17, -8), (22, -8), (22, -3), (8, 2), (0, 2), (-10, -2), (-19, -3)], "S0", only="S")
                for a, b in (((-3, -11), (3, -4)), ((8, -11), (5, -4))):       # a frown you could lose a coin in
                    c.line(*a, *b, "S0", .9, only="S")
                c.line(9.6, -19, 13.6, -9, "S0", .8, only="S"); c.line(10.6, -18.6, 14.4, -9.4, "S4", .5, only="S")
                c.line(-11, -12, -8, -15.4, "S1", .6, only="S"); c.line(-8, -15.4, -9, -18, "S1", .6, only="S")
            if q["hurt"]:
                e = C_WINCE_N, C_WINCE_F
            elif q["dead"] or p["blink"]:
                e = C_SHUT_N, C_SHUT_F
            else:
                e = (FURY_N, FURY_F) if rage or helm == "bare" else (GLARE_N, GLARE_F)
            low = 2 if helm != "bare" else 0
            stamp(-13, -7 + low, e[0]); stamp(9, -7 + low, e[1])
            # a wide broken nose with a ring through it
            c.blob([(1, 3), (4, -3), (8, -3), (12, 2.6), (12.6, 6), (9, 8), (3, 7.6), (.4, 6)], "S3", edge="K"); c.poly([(7, -3), (13, 3), (12, 9), (7.4, 8), (8, 3)], "S1", only="S")
            stamp(3, 4, [".KK", "KKK"]); stamp(9, 4, ["KK.", "KKK"]); c.line(4.4, -1, 6, 2.4, "S6", .7, only="S")
            stamp(4, 7, ["M.....M", "MM...MM", ".MmmmM.", "..mmm.."])
            jaw = 7.0 if q["yell"] else 5.0 if q["hurt"] else 3.0 if p["mouth"] else 0.0
            c.blob([(-12, 6), (4, 9), (20, 5.6), (18, 13 + jaw), (4, 17 + jaw), (-10, 13 + jaw)], "K")
            if jaw:
                c.poly([(-5, 13), (5, 11), (15, 12), (13, 14 + jaw), (-3, 15 + jaw)], "X0", only="K")
                c.blob([(-1, 13 + jaw * .7), (6, 11 + jaw * .7), (12, 13 + jaw * .7), (11, 17 + jaw), (0, 17 + jaw)], "X1", only="K")
            for x, l in ((-8, 4.6), (-4, 3.6), (0, 3.0), (11, 3.0), (15, 4.0)):           # top teeth
                c.poly([(x - 1.9, 8.6), (x + 1.9, 8.8), (x + .3, 9.4 + l)], "X3")
            # the jaw comes forward like a drawer
            c.blob([(-14, 7 + jaw), (-7, 11 + jaw), (5, 12.6 + jaw), (15, 11 + jaw), (21.4, 6.4 + jaw), (20.4, 14 + jaw), (14, 20.6 + jaw), (3, 22.6 + jaw), (-9, 19 + jaw)], "S3", edge="K")
            c.poly([(-15, 11 + jaw), (-6, 16 + jaw), (4, 18 + jaw), (14, 16 + jaw), (23, 8 + jaw), (20, 24 + jaw), (-12, 24 + jaw)], "S2", only="S"); c.poly([(8, 24 + jaw), (12, 18 + jaw), (23, 9 + jaw), (22, 24 + jaw)], "S1", only="S")
            for x in (-3, 1.4, 5.8, 10.2):
                c.poly([(x - 2, 12.4 + jaw), (x - .4, 8.8 + jaw), (x + .6, 8.8 + jaw), (x + 2, 12.4 + jaw)], "X3", edge="K")
            for x, u, iron in ((-10.6, 12, False), (16.4, 9, True)):                          # two tusks, one capped after a disagreement
                c.poly([(x - 3.4, 13 + jaw), (x - 3.4, 6 + jaw), (x - 1.8, 11 + jaw - u), (x + 2.4, 5 + jaw), (x + 3.2, 13 + jaw)], "T4", edge="K")
                c.poly([(x + .8, 14 + jaw), (x, 8 + jaw), (x - 1.6, 11.6 + jaw - u), (x + 2.6, 5 + jaw), (x + 3.4, 14 + jaw)], "T3", only="T")
                c.poly([(x - 4, 13.6 + jaw), (x + 4, 13.6 + jaw), (x + 4, 11.6 + jaw), (x - 4, 11.2 + jaw)], "S1", only="T")
                if iron:
                    c.poly([(x - 3, 5.6 + jaw), (x - 1.8, 10.4 + jaw - u), (x + 2.2, 5 + jaw), (x + 1.6, 6.6 + jaw)], "M3", edge="K")
            for x, l in ((1, 7), (6, 9), (10.6, 6)):                                       # a beard in three knots
                tuft(c, (x - 2, 20 + jaw), (x + 2.2, 20 + jaw), (x - f * .8, 22 + jaw + l), bow=.6)
                stamp(round(x) - 1, round(22 + jaw), ["TTT", "vvv"])
            c.poly([(-17, 3), (-9, 6), (-9, 8.4), (-16, 6)], "X1", only="S"); c.poly([(-16, 8), (-10, 10), (-11, 12.4), (-14.6, 10.6)], "X1", only="S")
        if helm == "bare":
            c.poly([(-9, -17), (0, -20), (3, -19), (1, -23.4), (-7, -25)], "T4", edge="K"); c.line(-6, -21, 1, -21, "T1", .7, only="T")
            return
        horn(c, 1 if not back else -1, False, f); horn(c, -1 if not back else 1, True, f)
        # iron bowl with an angry brow beaten into it
        rim = [(-20, 2), (-20.6, -8), (-16, -20), (-6, -27), (6, -27.4), (17, -21), (22.6, -9), (22, 1)]
        brow = [(18.8, -8), (13, -7.6), (7.4, -3.4), (5, -1.4), (2, -3.4), (-6, -8.4), (-15, -10), (-16.6, 0)] if not back else [(18, -2), (6, 1), (-6, 1), (-16, -2)]
        c.poly([*rim, *brow], "M1", edge="K")
        c.poly([(-20.6, 0), (-20.6, -8), (-16, -20), (-6, -27), (2, -27.4), (-2, -17), (-9, -9), (-16, -8)], "M2", only="M")
        c.poly([(-15, -12), (-11, -19.6), (-4, -24), (-1.6, -23.4), (-7, -17), (-10.6, -11)], "M4", only="M"); c.poly([(-13, -13), (-9.6, -19), (-5, -21.6), (-8.4, -16.6), (-11, -12)], "M6", only="M")
        c.poly([(10, -27), (24, -16), (24, 0), (18.6, -6), (17, -14)], "M5", only="M")
        if not back:
            for s, x in ((-1, -20), (1, 22)):                                # cheek plates
                near = s < 0
                c.poly([(x, -7), (x - s * (5 if near else 3), -7), (x - s * (6 if near else 2.6), 2), (x - s * 3.6, 11), (x - s * .6, 7)], "M2" if near else "M0", edge="K")
                if near:
                    c.poly([(x + 1, -6), (x + 3.4, -6), (x + 3.4, 6), (x + 1.4, 6)], "M3", only="M")
            c.poly([(2, -30), (8, -30), (8.6, -14), (7.8, -5), (6.6, .6), (5, 2.4), (3.6, .6), (2.4, -5), (1.6, -14)], "M2", edge="K")        # ridge and nose guard
            c.poly([(2.4, -29), (4.4, -29), (4.6, -6), (4.4, .6), (3, -6)], "M4", only="M"); c.poly([(6.6, -30), (9, -30), (8.6, -6), (6, 1)], "M1", only="M")
            for a, b in (((-15.6, -11.4), (-6.4, -10.4)), ((-6.4, -10.4), (1.6, -5.2)), ((8.6, -5.2), (13, -9.2)), ((13, -9.2), (20, -9.6))):   # brass over the brow
                c.line(*a, *b, "T3", 1.5, only="M"); c.line(a[0], a[1] - .8, b[0], b[1] - .8, "T4", .6, only="T")
            for x, y in ((-12, -12), (-4, -9), (15.6, -10.6)):
                stamp(x, y, ["Mm", "mK"])
            c.line(12, -24, 15, -18, "K", .8, only="M"); c.line(15, -18, 12.4, -15.6, "K", .7, only="M"); c.line(15, -18, 17.4, -15, "K", .6, only="M")   # a dent from a better day
        else:
            c.poly([(-2, -29), (3, -29), (3.6, 0), (-2.6, 0)], "M2", edge="K"); c.line(-1, -28, -1.2, -1, "M4", .7, only="M")
            c.line(-17, -3.4, -5, -.8, "T3", 1.4, only="M"); c.line(5, -.8, 19, -3.4, "T2", 1.4, only="M")
    return draw


def door(c, p, back):
    """The town gate he carries. Someone used to live behind it."""
    settle(c, p, 8 if back else 0)
    q = chief_pose(p, back)
    ox, oy = q["O"][0] + (1.6 if not back else -1.0), q["O"][1]
    c.at(lambda x, y: (ox + x, oy + y))
    top = [(-10.6, -14.4), (-8.4, -16.0), (-6.6, -13.8), (-4.2, -16.8), (-2.2, -14.6), (.4, -17.0), (2.2, -13.6), (5, -16.4), (7.4, -14.2), (9.0, -12.0), (11.2, -13.2)]
    c.poly(top + [(11.6, 15), (9.4, 16.4), (7.0, 14.8), (3.6, 17), (.6, 15.4), (-2.6, 17.4), (-6, 15.2), (-10.2, 16.4)], "W2", edge="K")
    folds(c, [[(-12, -18), (-6.4, -18), (-6.4, 18), (-12, 18)], [(-1.2, -18), (1.4, -18), (1.4, 18), (-1.2, 18)]], "W3", "W")
    folds(c, [[(6.4, -18), (13, -18), (13, 18), (6.4, 18)]], "W1", "W")
    for x in (-6.4, -1.2, 4.0, 8.4):
        c.line(x, -17, x, 17, "K", .36, only="W"); c.line(x + .8, -17, x + .8, 17, "W4" if x < 4 else "W2", .2, only="W")
    if back:
        c.poly([(-10.6, -8), (11.4, -8), (11.4, -5), (-10.6, -5)], "W1", edge="K"); c.poly([(-10.4, 7), (11.4, 7), (11.4, 10), (-10.4, 10)], "W1", edge="K")
        c.poly([(-10, 6), (-7, 6), (9, -5), (6, -5)], "W2", edge="K"); c.line(-2, -4, 3, 6, "T3", .9)
        return
    for x, y, h in ((-8.6, -11, 4), (-8, 4, 3), (-3.6, 3, 4), (-4.2, -4, 3), (2.4, 4, 3), (6, -5, 5), (9.8, 0, 6), (-8.8, -2, 2)):
        c.line(x, y, x + .3, y + h, "W0", .25, only="W")
    c.poly([(-11, 6), (0, 1), (12, -9), (12, 18), (-11, 18)], "W1", only="W")                      # one hard shadow, corner to corner
    c.poly([(3, 6), (12, 0), (12, 18), (2, 18)], "W0", only="W")
    for x in (-6.4, -1.2, 4.0, 8.4):
        c.line(x, 0, x, 17, "K", .36, only="W")
    # a barred window: he can see out, you can see teeth
    c.poly([(-2.6, -9.6), (5.6, -9.6), (5.6, -4.0), (-2.6, -4.0)], "K", edge="M0"); c.poly([(-3.4, -10.4), (6.4, -10.4), (6.4, -9.4), (-3.4, -9.4)], "M2", edge="K"); c.poly([(-3.4, -4.2), (6.4, -4.2), (6.4, -3.2), (-3.4, -3.2)], "M1", edge="K")
    for x in (-1, 1.5, 4):
        c.line(x, -9.2, x, -4.4, "M2", .45); c.line(x - .3, -9, x - .3, -4.6, "M4", .15)
    for y, t in ((-13.0, 2.4), (7.4, 3.2)):                                                       # iron straps, with the hinges torn out
        c.poly([(-11.2, y), (12.0, y), (13.6, y + t * .5), (12.0, y + t), (-11.2, y + t)], "M1", edge="K"); c.line(-10.8, y + .6, 11.4, y + .6, "M3", .35, only="M"); c.poly([(-11, y), (-6, y), (-7, y + t), (-11, y + t)], "M2", only="M")
        for x in (-8.8, -3.8, 1.4, 6.2, 10.4):
            c.poly([(x - .8, y + t * .3), (x + .8, y + t * .3), (x + .8, y + t * .8), (x - .8, y + t * .8)], "M4" if x < 4 else "M2", edge="K")
    c.blob([(-1.0, 1.4), (1.5, -.8), (4.0, 1.4), (1.5, 3.6)], "M1", edge="K"); c.blob([(-.2, 4.4), (1.5, 2.2), (3.2, 4.4), (1.5, 6.4)], "M3", edge="K"); c.blob([(.7, 4.4), (1.5, 3.2), (2.3, 4.4), (1.5, 5.4)], "W0")     # the knocker still works
    for a, b, d, t in ((-7.4, -2.4, 1, "T4"), (8.4, 3.4, -1, "T3"), (-5.4, 13.0, 1, "T3")):          # arrows that did not help
        c.poly([(a - .9, b - .5), (a + .9, b - .5), (a + .5, b + .9), (a - .5, b + .9)], "K")
        x, y = a - d * 5, b - 5.4
        c.line(a, b, x, y, "K", .62); c.line(a, b, x, y, t, .32)
        c.poly([(x + d * .9, y - .4), (x - d * .4, y - 2.8), (x - d * 2.8, y - 3.4), (x - d * 2.6, y - .8), (x - d * .4, y + .9)], "X1", edge="K"); c.line(x, y, x - d * 2, y - 2.2, "X0", .25)
    for x in (-10, -8.6, -7.2):                                                                   # four fingers, going down
        c.line(x, 2.6, x + 1.4, 6.4, "K", .3, only="W")
    c.poly([(9.4, -14), (13, -14), (13, -8.6), (11, -9.4), (10.6, -11.4)], "K"); c.erase(12.4, -12.6, 1.6)


def chief_cleaver(c, p, back):
    """A ship's door sharpened on one side."""
    from held import frame, slash
    settle(c, p)
    q = chief_pose(p, back)
    hx, hy = q["H"]
    frame(c, hx, hy, q["wa"])
    c.poly([(-5.4, -1.6), (6, -1.6), (6, 1.6), (-5.4, 1.6)], "W2", edge="K")
    for d in range(-5, 6, 2):
        c.line(d, -1.6, d + 1.2, 1.6, "T2", .38, only="W"); c.line(d + 1, -1.6, d + 2.2, 1.6, "W0", .25, only="W")
    c.blob([(-9, 0), (-7.4, -2.2), (-5.4, 0), (-7.4, 2.2)], "M2", edge="K"); c.blob([(-8, 0), (-7.4, -.9), (-6.6, 0), (-7.4, .9)], "K")
    s = p["sway"]
    c.poly([(4.8, -2.6), (7, -3.0), (7.4, 3.4), (4.8, 3.0)], "M1", edge="K")
    edge_ = [(6.4, 6.4), (10.6, 8.0), (11.6, 6.2), (13.0, 8.8), (17.8, 10.0), (18.8, 7.8), (20.4, 10.0), (24.0, 8.6), (26.4, 4.8)]
    body = [(6.4, -4.0), (12, -4.6), (13, -3.4), (14.4, -4.8), (20, -5.8), (24.6, -6.6), (27.2, -9.0), (26.6, -4.0), (25.2, -.6), *edge_[::-1]]
    c.poly(body, "M1", edge="K")
    c.poly([(6.4, -4.0), (12, -4.6), (14.4, -4.8), (24.6, -6.6), (27.2, -9), (26.2, -4), (25, -1), (6.4, 1.2)], "M2", only="M")
    c.poly([(6.4, 3.6), (25.8, 2.4), (28, 5), (24, 11), (6, 11)], "M3", only="M")
    c.poly([(6.4, 5.4), (10.6, 6.8), (12.6, 7.0), (17.8, 8.4), (21.0, 8.4), (24.2, 6.4), (26, 3.0), (27, 5), (24, 10), (17, 11), (6, 8.6)], "M6", only="M")
    c.line(6.6, 3.4, 25.6, 2.2, "K", .28, only="M"); c.poly([(8, -3), (11.6, -3.6), (22, -5), (22, -4.2), (11.6, -2.6), (8, -2)], "M4", only="M")
    c.poly([(14, 2), (19, -5), (21, -5.4), (16, 2.4)], "M3", only="M"); c.poly([(17.6, 2), (21.8, -4), (22.6, -4.2), (18.6, 2)], "M3", only="M")     # light sliding across it
    for x, y in ((8.6, .4), (11.6, .2)):                                                       # rivets, and the hole that hung it on a hook
        c.poly([(x - .6, y - .6), (x + .6, y - .6), (x + .6, y + .6), (x - .6, y + .6)], "M4", edge="K")
    c.blob([(21.6, -2.4), (23, -4), (24.4, -2.4), (23, -.8)], "K")
    c.line(12.6, -3.4, 13.8, .6, "K", .3, only="M"); c.line(13.8, .6, 13.0, 2.6, "K", .26, only="M")
    c.poly([(12.6, 9.4), (13.4, 7.6), (15.4, 7.2), (16, 4.6), (16.8, 7.2), (18.4, 6.4), (19.4, 3.8), (20.2, 6.4), (22, 5.6), (23.4, 7), (25.6, 5), (24, 11), (18, 11)], "X0", only="M")      # not his
    c.poly([(16.4, 9.8), (17.4, 8.4), (19, 8.8), (21.6, 7.4), (22.4, 8.4), (20.4, 10.4)], "X1", only="K")
    for x, y, r in ((9.4, 5.2, .8), (12.4, 4.6, .55), (22.4, 1.0, .7)):
        c.poly([(x - r, y), (x, y - r), (x + r, y), (x, y + r)], "X0", only="M")
    c.erase(0, 0, 2.7)
    c.tidy(); c.outline()
    if p["smear"]:
        r = dict(p); r["wa"] = q["wa"]; r["mh"] = (hx, hy - p["bob"] * .5)
        slash(c, r, 25.5, "chief", 1.2)


chief_cleaver.bare = True
