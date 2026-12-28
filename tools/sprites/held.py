"""What people hold. Drawn along a line from the main hand, so the grip always sits in the fist.

A kind may carry a grade: "sword_rough", "sword" and "sword_fine" are the same weapon found in a ditch, bought, and made by somebody
who signs their work. Rough is nicked and rusty, plain is clean steel, fine has gold furniture and a line of light in the metal.
Everything here draws its own outline (bare = True), so that the trail of a swing can stay without one.
"""
import math
from rig import CX                                                                    # noqa: F401
from anime_gob import leaf

EDGED = ("sword", "greatsword", "knife", "axe", "pick", "cleaver")
BLUNT = ("hammer", "club")
POLES = ("spear", "fork", "staff", "crook")
REACH = {"sword": 20, "greatsword": 23.6, "knife": 11.6, "axe": 17.6, "pick": 14.5, "cleaver": 19, "hammer": 15, "club": 16}
GRADES = ("rough", "", "fine")
GRADED = ("sword", "greatsword", "knife", "spear", "axe", "hammer", "bow", "staff")     # what a smith or a bowyer makes


def split(kind):
    name, _, g = kind.partition("_")
    return name, GRADES.index(g) if g else 1


def frame(c, hx, hy, deg):
    r = math.radians(deg)
    ca, sa = math.cos(r), math.sin(r)
    c.at(lambda d, n: (hx + ca * d - sa * n, hy + sa * d + ca * n))


# ------------------------------------------------------------------ the trail of a swing
def under(c, pts, tone):
    """Paint only where nothing is yet, with no line round it."""
    r = c._mask([c.go(*q) for q in pts])
    if r is None:
        return
    box, m = r
    m = m & (c.slot[box] < 0)
    if m.any():
        c._set(box, m, tone, c._new(), lock=True)


def arc(c, cx, cy, r, a0, a1, t0, t1, w, tone, peak=0.72, spiral=0.12, out=0.35):
    """A crescent that starts as nothing, swells at `peak` and closes to a point again. a1 is where the edge is now."""
    n = 22
    outer, inner = [], []
    for i in range(n + 1):
        u = i / n
        t = t0 + (t1 - t0) * u
        a = math.radians(a0 + (a1 - a0) * t)
        rr = r * (1 - spiral * (1 - t) ** 2)
        k = (u / peak) ** 1.5 if u < peak else ((1 - u) / (1 - peak)) ** 0.7
        ww = w * k
        ca, sa = math.cos(a), math.sin(a)
        outer.append((cx + ca * (rr + ww * out), cy + sa * (rr + ww * out)))
        inner.append((cx + ca * (rr - ww * (1 - out)), cy + sa * (rr - ww * (1 - out))))
    under(c, outer + inner[::-1], tone)


def slash(c, p, reach, kind="steel", big=1.0):
    """Where the weapon has just been. Steel leaves one bright cut of light; wood and iron only push the air about."""
    if not p["smear"]:
        return
    a0, a1 = p["smear"]
    hx, hy = p["mh"][0], p["mh"][1] + p["bob"] * 0.5
    r1 = math.radians(p["wa"])
    tx, ty = hx + math.cos(r1) * reach, hy + math.sin(r1) * reach
    cx, cy = hx - 4.5, hy + 1.5
    r = math.hypot(tx - cx, ty - cy)
    e = math.degrees(math.atan2(ty - cy, tx - cx))
    span = a1 - a0
    s = e - span * 1.08
    late = span < 60                                                    # the swing is over: only threads are left
    c.at(lambda x, y: (x, y))
    if kind == "air":
        for k, (rr, t0, t1, w) in enumerate(((1.0, .30, .97, 1.5), (.84, .05, .74, 1.25), (.68, .42, .92, 1.1), (1.13, .10, .55, 1.0))):
            if late and k % 2:
                continue
            arc(c, cx, cy, r * rr, s, e, t0, t1 if not late else t1 * .8, w * big * (.8 if late else 1), "T3" if k in (0, 2) else "T4", peak=.6, spiral=.05)
        return
    core, rim, echo = {"steel": ("X3", "M6", "M4"), "fine": ("X3", "G4", "G3"), "chief": ("X3", "M4", "M3")}[kind]
    if late:
        arc(c, cx, cy, r, s, e, .1, .92, 1.5 * big, core, peak=.62)
        arc(c, cx, cy, r * .86, s, e, .3, .8, 1.0 * big, echo, peak=.5)
        return
    w = 3.3 * big * min(1.0, r / 22 + .15)
    arc(c, cx, cy, r, s, e, .06, .985, w * .62, core, peak=.76, out=.5)
    arc(c, cx, cy, r - w * .12, s, e, .0, .97, w, rim, peak=.72, out=.42)
    arc(c, cx, cy, r * .80, s, e, .34, .90, w * .36, echo, peak=.6)
    arc(c, cx, cy, r * 1.09, s, e, .22, .60, w * .30, core, peak=.5)


def thrust(c, hx, hy, a, tip):
    """Two lines of speed along a shaft."""
    frame(c, hx, hy, a)
    for n, d0, d1, w in ((-3.4, 1, tip - 3, .55), (3.2, 5, tip - 1, .5), (-5.6, 8, tip - 8, .4)):
        under(c, [(d0, n), ((d0 + d1) * .5, n - w), (d1, n - .1), ((d0 + d1) * .5, n + w)], "X3" if n > -5 else "M4")


# ------------------------------------------------------------------ parts of a weapon
def haft(c, d0, d1, g, r=0.95, wrap=None):
    """Wood, lit from one side. Rough wood is crooked and pale, fine wood is dark and shod."""
    base = ("W3", "W2", "W1")[g]
    k = .35 if g == 0 else 0
    mid = (d0 + d1) / 2
    c.poly([(d0, -r), (mid, -r - k), (d1, -r), (d1, r), (mid, r - k), (d0, r)], base)
    c.poly([(d0, r * .15), (mid, r * .15 - k), (d1, r * .15), (d1, r + .2), (d0, r + .2)], ("W1", "W1", "W5")[g], only="W")
    c.poly([(d0 + 1, -r), (mid, -r - k), (d1 - 2, -r), (d1 - 2, -r * .5), (mid, -r * .5 - k), (d0 + 1, -r * .5)], ("W4", "W3", "W2")[g], only="W")
    if g == 0:
        for d in (d0 + 3, mid + 2, d1 - 3):
            c.poly([(d - .5, -.4), (d + .6, -.6), (d + .8, .4), (d - .3, .5)], "W0", only="W")
    if g == 2:
        c.poly([(d0 - .6, -r - .3), (d0 + 1.2, -r - .3), (d0 + 1.2, r + .3), (d0 - .6, r + .3)], "T4", edge="K")
    if wrap:
        a, b = wrap
        c.poly([(a, -r - .3), (b, -r - .3), (b, r + .3), (a, r + .3)], ("T2", "W1", "C2")[g], edge="K")
        for i in range(int(b - a)):
            c.line(a + i + .4, -r, a + i + .9, r, ("T1", "W0", "C1")[g], 0.22, only=("T", "W", "C")[g])


def grip(c, d0, d1, g, pommel=True, r=.95):
    c.poly([(d0, -r), (d1, -r), (d1, r), (d0, r)], ("T2", "W2", "C1")[g], edge="K")
    for i in range(int((d1 - d0) / 1.1)):
        c.line(d0 + .4 + i * 1.1, -r, d0 + .9 + i * 1.1, r, ("T1", "W0", "C3")[g], 0.24, only=("T", "W", "C")[g])
    if pommel:
        q = 1.35 if g else 1.0
        c.blob([(d0 - 2.4 * q + .4, 0), (d0 - .8, -1.4 * q), (d0 + .6, 0), (d0 - .8, 1.4 * q)], ("M1", "T3", "G2")[g], edge="K")
        c.poly([(d0 - 1.6, -.9), (d0 - .6, -1.0), (d0 - .8, -.2), (d0 - 1.5, 0)], ("M3", "T6", "G4")[g], only=("M", "T", "G")[g])


def steel(c, pts, ridge, g, edge="K"):
    """A blade: pts is its outline, ridge the line where the light turns, from hilt to point."""
    c.poly(pts, "M3" if g else "M2", edge=edge)
    low = [q for q in pts if q[1] > ridge[0][1]]
    c.poly(ridge + sorted(low, key=lambda q: -q[0]), "M1", only="M")
    c.poly([ridge[0], (ridge[0][0], ridge[0][1] - .5), (ridge[-1][0] - 1.5, ridge[-1][1] - .35), ridge[-1]], "M2" if g else "M1", only="M")


def rust(c, spots):
    for d, n, r in spots:
        c.poly([(d - r, n - r * .5), (d + r * .4, n - r * .8), (d + r, n + .1), (d + r * .1, n + r * .7), (d - r * .8, n + r * .4)], "W2", only="M")
        c.poly([(d - r * .3, n - .2), (d + r * .4, n - .2), (d + r * .3, n + .3), (d - r * .3, n + .3)], "W3", only="W")


def gleam(c, d0, d1, n, w=.45, tone="M6"):
    c.poly([(d0, n - w * .4), (d0 + 1.2, n - w), (d1, n - w * .6), (d1 - 1.4, n + w * .5), (d0 + .6, n + w)], tone, only="M")


# ------------------------------------------------------------------ the weapons
def w_sword(c, p, g):
    pts = [(2.6, -1.7), (14.8, -1.5), (17.6, -.9), (20, .5), (16.6, 1.3), (2.6, 1.8)]
    if g == 0:
        pts = [(2.6, -1.6), (8, -1.6), (8.8, -.9), (9.6, -1.6), (14.4, -1.4), (17.2, -.6), (18.6, .5), (15.4, 1.3), (13.6, .8), (12.8, 1.6), (2.6, 1.7)]
    if g == 2:
        pts = [(2.6, -1.4), (6, -1.9), (12, -1.6), (17.4, -1.1), (20.6, .2), (17, 1.4), (12, 1.7), (6, 2.0), (2.6, 1.5)]
    steel(c, pts, [(2.6, .3), (12, .3), (19.6 if g else 18.2, .4)], g)
    if g == 0:
        rust(c, [(5, .8, 1.1), (11.4, -.4, .9), (15.4, .4, .8)])
    else:
        gleam(c, 4, 11, -1.0); gleam(c, 13, 16.4, -.7, .35)
    if g == 2:
        c.poly([(4, -.25), (13.4, -.2), (14.6, .2), (13.4, .5), (4, .55)], "G3", only="M"); c.line(4.6, .1, 11, .1, "G5", .2, only="G")
        c.poly([(1.0, -5.0), (2.4, -4.4), (3.6, -1.6), (4.6, 0), (3.6, 1.6), (2.4, 4.4), (1.0, 5.0), (1.8, 2.4), (1.6, 0), (1.8, -2.4)], "T4", edge="K")
        c.poly([(1.0, 5.0), (2.4, 4.4), (3.6, 1.6), (4.4, .2), (2.2, .2), (1.8, 2.6)], "T3", only="T"); c.blob([(1.8, 0), (2.8, -1), (3.8, 0), (2.8, 1)], "G2", edge="K")
    else:
        t = "T3" if g else "M1"
        c.poly([(1.3, -4.0), (2.9, -4.2), (3.5, -1.4), (3.5, 1.4), (2.9, 4.2), (1.3, 4.0), (1.7, 0)], t, edge="K")
        c.poly([(1.4, 4.0), (2.9, 4.2), (3.4, 1.2), (3.4, .2), (1.9, .2)], t[0] + str(int(t[1]) - 1), only=t[0]); c.line(2.2, -3.6, 2.6, -1.6, t[0] + ("6" if g else "2"), .3, only=t[0])
    grip(c, -2.8, 1.6, g)


def w_greatsword(c, p, g):
    pts = [(3, -2.4), (5, -3.1), (6.4, -2.4), (18.4, -2.3), (20.8, -1.5), (23.7, .3), (20.2, 2.0), (17.8, 2.5), (6.4, 2.6), (5, 3.3), (3, 2.5)]
    if g == 0:
        pts = [(3, -2.2), (9, -2.4), (10, -1.3), (11.2, -2.5), (18, -2.3), (19.4, -1.2), (22.8, -.4), (21, 1.8), (16.6, 2.4), (15.4, 1.4), (14.4, 2.5), (3, 2.4)]
    steel(c, pts, [(3, .5), (17, .5), (23.2 if g else 22.4, .3)], g)
    c.poly([(5, -.5), (15.4, -.4), (16.6, .1), (15.4, .7), (5, .8)], ("M0", "M1", "G2")[g], only="M")
    if g == 2:
        c.line(6, .1, 14.6, .1, "G4", .25, only="G")
        for d in (7, 9.6, 12.2):
            c.line(d, -.9, d + .8, .9, "G4", .22)
    if g:
        gleam(c, 7.4, 15.4, -1.6, .5); gleam(c, 17.6, 20.4, -1.0, .4)
    else:
        rust(c, [(7, 1.2, 1.4), (13, -1.2, 1.2), (19, .8, 1.1)])
    t = ("M1", "T3", "T4")[g]
    if g == 2:
        c.poly([(.6, -6.4), (2.6, -5.4), (4.2, -1.8), (4.2, 1.8), (2.6, 5.4), (.6, 6.4), (1.6, 3), (1.8, 0), (1.6, -3)], t, edge="K")
        c.blob([(1.2, 0), (2.8, -1.6), (4.6, 0), (2.8, 1.6)], "G2", edge="K"); c.poly([(2.2, -.8), (3, -.9), (2.8, 0), (2.2, .1)], "G5", only="G")
    else:
        c.poly([(1.4, -5.2), (3.2, -5.4), (4, -1.8), (4, 1.8), (3.2, 5.4), (1.4, 5.2), (1.8, 0)], t, edge="K")
    c.poly([(1.2, 5.6), (3.2, 5.4), (4, 1.8), (4, .5), (2.0, .5)], t[0] + str(int(t[1]) - 1), only=t[0]); c.line(2.4, -4.8, 3.2, -2, t[0] + ("6" if g else "2"), .32, only=t[0])
    grip(c, -4.8, 1.7, g, r=1.05)


def w_knife(c, p, g):
    pts = [(2, -1.7), (7.6, -1.9), (10, -1.2), (11.6, .9), (8, 1.7), (2, 1.6)] if g else [(2, -1.5), (5, -1.6), (5.6, -.9), (6.2, -1.6), (9, -1.4), (10.4, .5), (7, 1.5), (2, 1.5)]
    steel(c, pts, [(2, .5), (7, .6), (11, .9)], g)
    if g:
        gleam(c, 3, 7.6, -1.1)
    else:
        rust(c, [(4, .4, .9), (8, 0, .8)])
    if g == 2:
        c.line(3, 0, 8, .1, "G3", .3, only="M")
    c.poly([(1.2, -2.2), (2.3, -2.4), (2.6, 0), (2.3, 2.2), (1.2, 2.0)], ("M1", "M1", "T4")[g], edge="K")
    grip(c, -2.8, 1.4, g, pommel=g == 2)


def w_stub(c, p, g):
    """What is left when a blade gives up: a jagged end and one long crack."""
    c.poly([(2.8, -1.7), (7.8, -1.6), (7.0, -.7), (9.8, -.5), (7.6, .4), (8.8, 1.2), (6.0, 1.6), (2.8, 1.8)], "M3", edge="K")
    c.poly([(2.8, .3), (7.6, .4), (8.8, 1.2), (6, 1.7), (2.8, 1.9)], "M1", only="M"); gleam(c, 3.4, 6.6, -1.0)
    c.line(5.4, 1.4, 4.4, .2, "K", .25, only="M"); c.line(4.4, .2, 5, -.8, "K", .22, only="M")
    c.poly([(1.4, -3.6), (2.8, -3.4), (3.3, 0), (2.8, 3.8), (1.4, 3.6)], "T2", edge="K"); c.line(2.0, -3, 2.4, -1, "T4", .28, only="T")
    grip(c, -2.8, 1.6, 1)


def w_spear(c, p, g):
    haft(c, -15, 16.6, g, wrap=(-2.6, 2.6) if g == 2 else None)
    if g == 0:
        steel(c, [(15.4, -1.6), (18, -2.4), (19.2, -1.7), (24, .2), (19.4, 2.2), (17.6, 1.6), (15.4, 1.7)], [(15.4, .2), (20, .3), (23.8, .2)], 0)
        rust(c, [(18, .6, 1.0)])
    else:
        w = 2.7 if g == 1 else 3.0
        steel(c, [(16, -1.2), (18.4, -w), (21, -1.9), (25.2, 0), (21, 1.9), (18.4, w), (16, 1.2)], [(16, .1), (20, .1), (25, .1)], g)
        gleam(c, 18.2, 22, -1.2, .45)
    if g == 2:
        c.poly([(15.4, -1.4), (17.2, -4.2), (18.0, -3.2), (17, -1), (17, 1), (18, 3.2), (17.2, 4.2), (15.4, 1.4)], "T4", edge="K"); c.line(18, .1, 23, .1, "G3", .3, only="M")
    c.poly([(13.2, -1.5), (16.2, -1.5), (16.2, 1.5), (13.2, 1.5)], ("T2", "M1", "T4")[g], edge="K")
    if g:                                                                # a tassel, so the point looks alive
        s = p["sway"] * .6
        c.poly([(13.2, .8), (14.8, .8), (14.4 - s, 3.4), (13.4 - s, 5.4), (13.0 - s, 3.8), (12.0 - s, 4.8), (12.6, 2.4)], "C2", edge="K"); c.line(13.4, 1.4, 13 - s, 4, "C3", .3, only="C")


def w_fork(c, p, g):
    haft(c, -14, 13.6, 0 if g < 2 else g)
    for n in (-3.6, 3.6, 0):
        o = 0 if n == 0 else math.copysign(.5, n)
        c.poly([(13.6, n * .82 - .75), (18, n + o - .7), (23.4 if n == 0 else 22.4, n * .92), (18, n + o + .7), (13.6, n * .82 + .75)], "M3" if n <= 0 else "M2", edge="K")
        c.line(14.4, n * .84 - .3, 19, n + o * .6 - .25, "M4", .22, only="M")
    c.poly([(12.4, -4.4), (14.2, -4.6), (14.8, 0), (14.2, 4.6), (12.4, 4.4), (13.0, 0)], "M1", edge="K"); c.line(13.2, -4, 13.8, -.6, "M3", .3, only="M")
    c.poly([(10.4, -1.4), (13, -1.4), (13, 1.4), (10.4, 1.4)], "M1", edge="K")


def w_axe(c, p, g):
    haft(c, -6.4, 15.6, g, r=1.05, wrap=(-5, -1.8) if g else None)
    if g == 0:
        head = [(9.4, .4), (8.6, 4.6), (7.4, 7.0), (10.2, 7.4), (10.8, 6.4), (12, 8.2), (15.2, 7.4), (16.2, 5), (14.8, .4)]
        lip = [(8.0, 6), (7.2, 7.2), (10.2, 7.6), (10.8, 6.6), (12, 8.4), (15.4, 7.6), (16.4, 5), (14.6, 5.8), (11.4, 6)]
    elif g == 1:
        head = [(9.8, .4), (9.4, 3.4), (6.6, 7.4), (9.4, 9.2), (13.6, 9.4), (17.6, 7.4), (18.2, 4.6), (15.2, 3.0), (14.6, .4)]
        lip = [(6.6, 7.4), (9.4, 9.2), (13.6, 9.4), (17.6, 7.4), (18.2, 4.6), (16.4, 6.2), (12.6, 7.4), (8.8, 7.0)]
    else:
        head = [(9.6, .4), (9.0, 3.2), (5.4, 7.6), (8.6, 10), (13.4, 10.4), (17.8, 8.4), (19.4, 4.4), (15.4, 3.0), (14.8, .4)]
        lip = [(5.4, 7.6), (8.6, 10), (13.4, 10.4), (17.8, 8.4), (19.4, 4.4), (17.2, 6.4), (12.8, 8.2), (8.2, 7.6)]
    c.poly(head, "M2", edge="K")
    c.poly([(9.0, .4), (15, .4), (15.6, 3.2), (12.4, 3.8), (9, 3.4)], "M1", only="M")
    c.poly(lip, "M4" if g else "M3", only="M")
    if g:
        c.poly([lip[2], lip[3], lip[4], (lip[4][0] - 1, lip[4][1] - .2), (lip[3][0] - .4, lip[3][1] - .8), (lip[2][0], lip[2][1] - .8)], "M6", only="M")
    else:
        rust(c, [(12, 3.4, 1.4), (14.4, 5.4, .9), (9.6, 5.6, .9)])
    if g == 2:
        c.blob([(10.8, 5.2), (12.4, 4.2), (14, 5.2), (12.4, 6.4)], "G3", only="M"); c.line(12.4, 1.8, 12.4, 4.4, "G2", .3, only="M")
        c.poly([(10.4, -1), (11.4, -4.2), (13, -4.6), (14.2, -1)], "M2", edge="K")
    c.poly([(9.4, -2.1), (15.0, -2.1), (15.2, 1.5), (9.2, 1.5)], ("M1", "M1", "T4")[g], edge="K"); c.line(10, -1.4, 14.4, -1.4, ("M3", "M3", "T6")[g], .32, only="MT")


def w_pick(c, p, g):
    haft(c, -6.4, 14, g if g else 1, r=1.05)
    for s, t in ((-1, "M3"), (1, "M2")):
        c.poly([(9.8, s * .6), (10.6, s * 4), (9.4, s * 7), (7.4, s * 9.8), (11.4, s * 7.6), (13.8, s * 4), (14.6, s * .6)], t, edge="K")
    c.poly([(9.8, .4), (10.6, 4), (9.4, 7), (7.4, 9.8), (10.4, 7), (11.8, 4), (12, .4)], "M1", only="M")
    c.poly([(12.6, -1), (12.8, -4), (10.4, -7.4), (8.6, -9), (11.4, -7.4), (13.6, -4), (14.2, -1)], "M4", only="M"); c.poly([(12.8, 1), (12.8, 4), (10.6, 7.4), (13.4, 4), (14.2, 1)], "M4", only="M")
    c.poly([(9.2, -1.9), (14.9, -1.9), (14.9, 1.9), (9.2, 1.9)], "M1", edge="K"); c.line(9.8, -1.2, 14.2, -1.2, "M3", .32, only="M")


def w_hammer(c, p, g):
    haft(c, -6, 11, g, r=1.05, wrap=(-5, -1.8))
    b = 5.6 if g < 2 else 6.0
    c.poly([(8.8, -b), (15.4, -b), (16.4, -b + 1), (16.4, b - 1), (15.4, b), (8.8, b), (7.8, b - 1), (7.8, -b + 1)], "M2", edge="K")
    c.poly([(7.6, 1.2), (16.6, 1.2), (16.6, b + .2), (7.6, b + .2)], "M1", only="M")
    c.poly([(13.6, -b + .6), (15.8, -b + .8), (15.8, -.4), (13.6, -.4)], "M3", only="M"); c.poly([(14.2, -b + .9), (15.4, -b + .9), (15.4, -1.8), (14.2, -1.8)], "M6" if g else "M4", only="M")
    for n in (-b + 1.7, b - 1.7):                                         # bands where the face was forged on
        c.line(7.8, n, 16.4, n, ("W1", "M0", "G2")[g], .42, only="M")
    c.poly([(8.4, -1.7), (15.8, -1.7), (15.8, 1.7), (8.4, 1.7)], ("W1", "M1", "T3")[g], edge="K")
    if g == 2:
        c.poly([(11, -1), (13.2, -1), (13.2, 1), (11, 1)], "G3", edge="K")
    elif g == 0:
        rust(c, [(10, -3, 1.2), (13, 4, 1)]); c.line(8.6, -1.6, 15.6, 1.6, "T3", .4, only="W")


def w_club(c, p, g):
    """A root somebody pulled up and drove nails into."""
    body = [(-4, -1.1), (3, -1.2), (6, -2.0), (7.6, -1.8), (9.6, -3.2), (12.6, -3.7), (15.2, -2.6), (16.4, -.4), (15.8, 2.0), (13, 3.5), (10, 3.1), (8, 2.0), (6, 2.2), (3, 1.2), (-4, 1.2)]
    c.blob(body, "W2", edge="K")
    c.poly([(-4, .3), (5, .6), (8, .8), (13, 1.4), (16.6, 0), (16, 3), (12, 4), (8, 2.6), (3, 1.6), (-4, 1.5)], "W1", only="W")
    c.poly([(5, -1.6), (9.4, -2.9), (12.6, -3.3), (14, -2.4), (11, -2.0), (7.4, -1.0)], "W3", only="W"); c.line(8.8, -2.3, 12, -2.8, "W4", .28, only="W")
    c.blob([(9.8, -.6), (11, -1.3), (12.2, -.4), (11, .5)], "W0", only="W"); c.line(4, -.2, 8.4, -.2, "W0", .22, only="W")
    for d, n, td, tn in ((8.4, -2.4, 7.6, -5.4), (12.6, -3.4, 13, -6.6), (15.6, -1.4, 18.4, -2.6), (15.2, 2.0, 17.4, 4.2), (10.6, 3.0, 10.2, 6.0)):   # nails
        c.poly(leaf((d - .6, n), (d + .6, n + .2), (td, tn))[0], "M3", edge="K")
    c.poly([(-3.4, -1.5), (1.8, -1.5), (1.8, 1.5), (-3.4, 1.5)], "T2", edge="K")
    for i in range(5):
        c.line(-3 + i, -1.4, -2.4 + i, 1.4, "T1", .22, only="T")


def w_cleaver(c, p, g):
    pts = [(3.2, -2.6), (15.4, -4.0), (19, -3.2), (18.4, 1.6), (19, 5.2), (15.6, 7.0), (14.2, 5.8), (13, 7.0), (3.4, 4.6)]
    c.poly(pts, "M2", edge="K")
    c.poly([(3.2, 1.8), (18.6, 1.6), (19.2, 5.4), (15.6, 7.2), (14.2, 6), (13, 7.2), (3.2, 4.8)], "M3", only="M")
    c.poly([(3.6, 3.4), (12.8, 5.4), (15.6, 5.8), (18.6, 4.2), (19.2, 5.4), (15.6, 7.2), (14.2, 6), (13, 7.2), (3.4, 4.8)], "M6", only="M")
    c.poly([(3.2, -2.6), (15.4, -4), (19, -3.2), (18.8, -2.2), (15.4, -3), (3.2, -1.6)], "M3", only="M"); c.line(3.6, 1.5, 18.4, 1.3, "M0", .24, only="M")
    rust(c, [(7, .2, 1.3), (12, -1.2, 1.0)]); c.blob([(14.8, -1.6), (16, -2.7), (17.2, -1.6), (16, -.5)], "K")
    c.poly([(9.4, 4.4), (12.4, 3.4), (13.8, 5), (11.6, 6)], "X0", only="M")
    grip(c, -4, 3.4, 1, pommel=False, r=1.15)
    c.blob([(-5.4, 0), (-4.2, -1.4), (-3, 0), (-4.2, 1.4)], "M1", edge="K")


def w_staff(c, p, g):
    glow = p["glow"]
    haft(c, -15, 13.6, g, wrap=(8.4, 12) if g else (9, 12))
    if g == 2:                                                            # a gold crescent round a floating stone
        c.poly([(12.4, -1.5), (14.4, -2.6), (15.2, -5.4), (18.6, -7), (22.6, -5.6), (24, -2.6), (21.4, -4.4), (18.4, -4.6), (17, -2.6), (16.8, 0), (17, 2.6), (18.4, 4.6), (21.4, 4.4), (24, 2.6), (22.6, 5.6), (18.6, 7), (15.2, 5.4), (14.4, 2.6), (12.4, 1.5)], "T4", edge="K")
        c.poly([(12.4, .3), (16.8, .3), (17, 2.6), (18.4, 4.6), (21.4, 4.4), (24, 2.6), (22.6, 5.6), (18.6, 7), (15.2, 5.4), (14.4, 2.6), (12.4, 1.5)], "T3", only="T")
    else:                                                                 # roots that closed on something
        c.poly([(12, -1.4), (14, -3), (15, -5.4), (18, -6.2), (21.4, -5.6), (23.4, -3.4), (20, -4), (17.6, -3.4), (16.4, -1.2), (16.4, 1.2), (17.6, 3.4), (20, 4), (23, 3.6), (21, 5.8), (18, 6.2), (15, 5.4), (14, 3), (12, 1.4)], "W3" if g else "W2", edge="K")
        c.poly([(12, .3), (16.4, .3), (17.6, 3.4), (20, 4), (23, 3.6), (21, 5.8), (18, 6.2), (15, 5.4), (14, 3), (12, 1.4)], "W1", only="W"); c.line(14.8, -4.6, 18, -5.6, "W4", .3, only="W")
    r = 2.5 + glow * 1.5
    x = 19.4
    if g == 0 and glow < .3:
        r = 2.0
    c.poly([(x - r, 0), (x - r * .4, -r * .95), (x + r * .6, -r * .8), (x + r * 1.15, 0), (x + r * .6, r * .8), (x - r * .4, r * .95)], "G2", edge="K")
    c.poly([(x - r, 0), (x - r * .4, -r * .95), (x + r * .2, -r * .3), (x, r * .3)], "G3", only="G"); c.poly([(x + r * .2, r * .2), (x + r * 1.1, 0), (x + r * .6, r * .8), (x - r * .4, r * .95)], "G1", only="G")
    c.poly([(x - r * .5, -r * .5), (x + r * .1, -r * .6), (x, -r * .1), (x - r * .5, 0)], "G5", only="G")


def w_crook(c, p, g):
    haft(c, -15, 15, 0 if g < 2 else 2)
    c.blob([(14, -1.1), (18, -1.7), (21.8, .2), (22.8, 4), (20.6, 7.2), (17.4, 7.6), (15.8, 5.8), (17.4, 5.6), (19.6, 5), (20.4, 3), (19.2, 1.2), (17, .8), (14, 1.1)], "W3", edge="K")
    c.poly([(14, .2), (18, .1), (20.4, 1.6), (20.6, 4), (19, 5.8), (16, 6), (17.4, 7.8), (20.8, 7.4), (21.4, 4), (20.2, 1.2), (17, -.2)], "W1", only="W"); c.line(16, -1.1, 19.6, -.4, "W4", .3, only="W")
    s = p["sway"] * .4
    c.line(16.4, 6.6, 14.6 - s, 7.4, "K", .2); c.blob([(14.8 - s, 6.4), (13.4 - s, 6.2), (12.6 - s, 7.6), (13.4 - s, 9), (14.8 - s, 8.8)], "T4", edge="K")          # a sheep bell
    c.poly([(11.6, -1.4), (14, -1.4), (14, 1.4), (11.6, 1.4)], "C2", edge="K")


def w_bow(c, p, g, back):
    hx, hy = p["mh"][0], p["mh"][1] + p["bob"] * 0.5
    ox, oy = p["oh"][0], p["oh"][1] + p["bob"] * 0.5
    drawn = p["pull"] > 0 or p["nock"]
    tilt = 0 if drawn else (4 if p["wa"] == 0 else 24)
    if back:
        tilt = -tilt - (12 if p["wa"] == 0 else 0)
    if p["wa"] == 0 and p["nock"]:
        tilt = math.degrees(math.atan2(oy - hy, ox - hx)) * 0.5
    frame(c, ox, oy, tilt)
    b = p["pull"] * 0.24
    e = 13.4 if g else 12.2                                              # half the length
    sx = -2.6 - b - p["pull"]
    wood, dark, lit = (("W3", "W1", "W4"), ("W2", "W1", "W3"), ("W1", "W5", "W2"))[g]
    ty = e - b * 1.1
    for s in (-1, 1):
        c.line(-2.6 - b, s * (ty - .6), sx, 0, "T4" if g == 2 else "T3", 0.32)
    for s in (-1, 1):
        L = [(1.0, 0), (1.5, s * 3), (1.7 - b * .1, s * 5.6), (.7 - b * .5, s * 8.6), (-1.4 - b * .95, s * 11.2), (-2.6 - b, s * (ty - .4)), (-1.9 - b * .9, s * (ty + 1.0)), (-3.5 - b, s * (ty + .4)), (-3.3 - b, s * (ty - 1.6)),
             (-2.6 - b * .9, s * 10.6), (-1.0 - b * .5, s * 8), (-.2, s * 5.2), (-.6, s * 2.6), (-.7, 0)]
        c.poly(L, wood, edge="K")
        c.poly([(1.0, 0), (1.5, s * 3), (1.7 - b * .1, s * 5.6), (.7 - b * .5, s * 8.6), (-1.4 - b * .95, s * 11.2), (-2.4 - b * .8, s * 10.8), (-.2 - b * .5, s * 8), (.7, s * 5.2), (.5, s * 2.6), (.3, 0)], dark if s > 0 else lit, only="W")
        for y in (4.4, 9.2) if g else (6.2,):                            # sinew bindings
            x = .6 - (b * .5 if y > 6 else 0) - (.9 if y > 6 else 0)
            c.poly([(x - 1.3, s * (y - .3)), (x + 1.4, s * (y - .3)), (x + 1.3, s * (y + .3)), (x - 1.4, s * (y + .3))], ("T2", "T3", "T4")[g], only="W")
        if g == 2:
            c.line(.5, s * 5.8, -.6 - b * .5, s * 8.2, "G3", .28, only="W")
    c.poly([(-1.1, -2.3), (1.6, -2.3), (1.6, 2.3), (-1.1, 2.3)], "C2", edge="K")
    for y in (-1.4, 0, 1.4):
        c.line(-1, y - .3, 1.5, y + .3, "C1", .2, only="C")
    if p["nock"]:
        c.line(sx, 0, 9, 0, "T3", 0.42); c.line(sx + 1, -.3, 8, -.3, "T6", 0.18, only="T")
        c.poly([(8.2, -1.8), (12.6, 0), (8.2, 1.8), (9.2, 0)], "M4", edge="K")
        for s in (-1, 1):
            c.poly([(sx - .8, 0), (sx - .4, s * 1.9), (sx + 2.2, s * 1.5), (sx + 3.2, 0)], "X1" if s < 0 else "X0", edge="K")
    c.erase(0, 0, 1.6)


DRAW = {"sword": w_sword, "greatsword": w_greatsword, "knife": w_knife, "stub": w_stub, "spear": w_spear, "fork": w_fork, "axe": w_axe, "pick": w_pick, "hammer": w_hammer,
        "club": w_club, "cleaver": w_cleaver, "staff": w_staff, "crook": w_crook}


def weapon(kind):
    kind, g = split(kind)
    if kind == "club":
        g = 1

    def draw(c, p, back):
        hx, hy = p["mh"][0], p["mh"][1] + p["bob"] * 0.5
        a = p["wa"]
        pole = kind in POLES
        if kind == "bow":
            w_bow(c, p, g, back)
            c.tidy(); c.outline()
            return
        if pole and -170 < a < -60 and not p["rot"] and not p["glow"]:
            a = -92 if a < -90 else -88
        if abs(p["rot"]) > 1:                                       # it lies along the ground beside them
            a = -80 if kind in ("hammer", "club", "pick") else -84
        ox, oy = p["oh"][0], p["oh"][1] + p["bob"] * 0.5
        if p["two"] and pole and not back:                         # both hands on the shaft
            a = math.degrees(math.atan2(oy - hy, ox - hx)) if abs(ox - hx) > 2 else a
        frame(c, hx, hy, a)
        DRAW[kind](c, p, g)
        c.erase(0, 0, 1.6)
        if p["two"] and pole:
            c.at(lambda x, y: (x, y))
            c.erase(ox, oy, 1.6)
        c.tidy()
        c.outline()
        if kind in EDGED:
            slash(c, p, REACH[kind] * (.92 if g == 0 else 1), "fine" if g == 2 else "steel", {"greatsword": 1.3, "knife": .7}.get(kind, 1.0))
        elif kind in BLUNT:
            slash(c, p, REACH[kind], "air", 1.15 if kind == "hammer" else 1.0)
        elif kind in ("spear", "fork") and p["two"] and p["mouth"] == 2 and not p["glow"]:
            thrust(c, hx, hy, a, 24)
        if kind == "staff" and p["glow"] > .8:                      # sparks that do not belong to the wood
            frame(c, hx, hy, a)
            for d, n, r in ((25.6, -3.4, .8), (26.4, 2.8, .6), (15.6, -8, .6), (22, 8, .8), (18, -9.6, .45), (28, -.4, .45)):
                under(c, [(d - r * 1.6, n), (d - r * .3, n - r * .3), (d, n - r * 1.6), (d + r * .3, n - r * .3), (d + r * 1.6, n), (d + r * .3, n + r * .3), (d, n + r * 1.6), (d - r * .3, n + r * .3)], "G4")
    draw.bare = True
    return draw


# ------------------------------------------------------------------ shields
def oval(q, r, k=0.72):
    return [(-q, 0), (-q * k, -r * k), (0, -r), (q * k, -r * k), (q, 0), (q * k, r * k), (0, r), (-q * k, r * k)]


def inside(c, q, r, ramp="W"):
    """The back of any shield: boards, a strap and the shadow of the rim."""
    c.poly([(-q, -r), (q, -r), (q, -r * .55), (-q, -r * .2)], ramp + "1", only=ramp)
    c.line(-q, -1.8, q, -.8, "W0", 0.7); c.line(-q, -2.1, q, -1.1, "W4", 0.2)
    c.line(-q, 2.4, q, 3.4, "W0", 0.7); c.line(-q, 2.1, q, 3.1, "W4", 0.2)


def offhand(kind):
    def draw(c, p, back):
        ox, oy = p["oh"][0], p["oh"][1] + p["bob"] * 0.5
        c.at(lambda x, y: (ox + x, oy + y))
        if kind == "round":                                        # limewood, painted, and hit a good deal
            q, r = 6.4, 7.4
            c.blob(oval(q, r), "M2", edge="K"); c.poly([(-q, -r), (1, -r), (-3, -3), (-q, 2)], "M4", only="M"); c.poly([(1, r + 1), (q + 1, -3), (q + 1, r + 1)], "M1", only="M")
            c.blob(oval(q - 1.1, r - 1.1), "C2" if not back else "W2", edge="K")
            if back:
                for x in (-2.6, .4, 3.2):
                    c.line(x, -r, x, r, "W1", .25, only="W")
                inside(c, q, r)
                return
            c.poly([(0, -r), (q, -r), (q, 0), (0, 0)], "T4", only="C"); c.poly([(-q, 0), (0, 0), (0, r), (-q, r)], "T4", only="C")        # quartered
            c.poly([(-q, -r), (0, -r), (-2, -3), (-q, 0)], "C3", only="C"); c.poly([(1, 0), (q, 0), (q, r), (1, r)], "C1", only="C"); c.poly([(2.6, -r), (q, -r), (q, 0), (4, 0)], "T3", only="T"); c.poly([(-4, 3.2), (0, 2.4), (0, r), (-4, r)], "T3", only="T")
            for x in (-3, 3.2):
                c.line(x, -r, x, r, "W1", .18, only="CT")
            for a in range(0, 360, 45):
                x, y = math.cos(math.radians(a + 22)) * (q - .55), math.sin(math.radians(a + 22)) * (r - .55)
                c.poly([(x - .4, y - .4), (x + .4, y - .4), (x + .4, y + .4), (x - .4, y + .4)], "M0")
            c.line(-4.2, 1.2, -1.4, 4.8, "K", .22, only="CT"); c.line(-3.2, .8, -1.0, 3.6, "K", .18, only="CT")
            c.blob(oval(2.2, 2.4), "M2", edge="K"); c.poly([(-1.8, .2), (-1.4, -1.6), (.4, -2.2), (.2, -.4), (-.8, .6)], "M6", only="M"); c.poly([(.6, 2.6), (2.4, .6), (2.4, -1), (1, 1)], "M1", only="M")
        elif kind == "buckler":                                    # all steel, no bigger than a plate
            q, r = 4.8, 5.4
            c.blob(oval(q, r), "M3" if not back else "M1", edge="K")
            if back:
                c.line(-3, -.2, 3, .4, "W1", .9); c.line(-3, -.6, 3, 0, "W3", .25)
                return
            c.poly([(-1, r + 1), (q + 1, -2), (q + 1, r + 1)], "M1", only="M"); c.poly([(-q, 1), (-q, -r), (1, -r), (-2.6, -2.6)], "M6", only="M")
            c.blob(oval(q - 1.2, r - 1.2), "M2", edge="M0"); c.poly([(0, -r), (q, -r), (q, r), (1.4, r), (2.2, 0)], "M1", only="M"); c.poly([(-q + 1.4, .6), (-2, -2.6), (0, -3.6), (-1, -1)], "M3", only="M")
            for a in range(0, 360, 60):                             # flutes
                x, y = math.cos(math.radians(a + 10)), math.sin(math.radians(a + 10))
                c.line(x * 2, y * 2.2, x * 3.4, y * 3.9, "M0", .2, only="M")
            c.blob(oval(1.8, 1.9), "T3", edge="K"); c.poly([(-1.2, 0), (-1, -1.2), (.2, -1.4), (0, -.2)], "T6", only="T")
        elif kind == "kite":
            s = [(-5.6, -8.2), (-2.6, -9.6), (.4, -10), (3.8, -9.6), (6.8, -8.2), (6.9, -2), (5.2, 4.2), (.6, 12), (-3.8, 4.4), (-5.8, -2)]
            c.poly(s, "M2", edge="K"); c.poly([(-6, -9), (.4, -10.4), (.4, -9), (-4.6, -7), (-4.8, -1), (-3, 4), (.4, 11), (-5, 4)], "M4", only="M"); c.poly([(5.4, -9), (8, -9), (7, 2), (.8, 12.6), (.8, 10), (4.6, 3)], "M1", only="M")
            k = [((x - .5) * .78 + .5, (y - .4) * .82 + .4) for x, y in s]
            c.poly(k, "C2" if not back else "W2", edge="K")
            if back:
                inside(c, 5.6, 8)
                return
            c.poly([(-6, -10), (.5, -10), (.5, 11), (-6, 3)], "C3", only="C"); c.poly([(3.6, -10), (8, -10), (8, 4), (1, 12)], "C1", only="C")
            c.poly([(.5, -7.2), (1.9, -3.2), (5.2, -3.0), (2.4, -.8), (3.4, 2.8), (.5, .6), (-2.4, 2.8), (-1.4, -.8), (-4.2, -3.0), (-.9, -3.2)], "T4", edge="K")       # a star
            c.poly([(.5, -7.2), (1.9, -3.2), (5.2, -3.0), (2.4, -.8), (3.4, 2.8), (.5, .6), (.5, -1.4)], "T3", only="T"); c.line(.5, 3.8, .5, 8.6, "T3", .45, only="C")
            c.line(3.0, -6.8, 5.0, -4.6, "K", .2, only="C"); c.line(-3.6, 1.6, -2.0, 4.2, "C1", .25, only="C")
        elif kind == "tower":
            s = [(-6.6, -11.4), (-3, -12.2), (.4, -12.5), (4, -12.2), (7.4, -11.4), (7.6, 11), (4, 12), (.4, 12.3), (-3, 12), (-6.6, 11)]
            c.poly(s, "M1", edge="K"); c.poly([(-6.8, -12), (.4, -13), (.4, -11.4), (-5.4, -10.2), (-5.4, 10.4), (-6.8, 11)], "M4", only="M"); c.poly([(.4, -13), (4, -12.6), (4, -11), (.4, -11.4)], "M2", only="M")
            k = [((x - .5) * .8 + .5, y * .87) for x, y in s]
            c.poly(k, "C2" if not back else "W2", edge="K")
            if back:
                for x in (-2.4, 1, 4):
                    c.line(x, -11, x, 11, "W1", .25, only="W")
                inside(c, 5.4, 10)
                return
            c.poly([(-6, -12), (-2.2, -12), (-2.2, 12), (-6, 12)], "C3", only="C"); c.poly([(4, -12), (8, -12), (8, 12), (4, 12)], "C1", only="C")
            for y in (-7.4, 6.4):                                   # iron straps
                c.poly([(-5.2, y), (6.2, y), (6.2, y + 1.9), (-5.2, y + 1.9)], "M2", edge="K"); c.line(-5, y + .5, 5.8, y + .5, "M4", .25, only="M")
                for x in (-4, .5, 5):
                    c.poly([(x - .45, y + .6), (x + .45, y + .6), (x + .45, y + 1.5), (x - .45, y + 1.5)], "M0")
            c.blob(oval(3.0, 3.6), "T4", edge="K"); c.poly([(.2, -4), (4, -3), (4, 4), (.4, 4), (1.6, 0)], "T3", only="T")
            c.at(lambda x, y: (ox + x + .4, oy + y)); c.blob(oval(1.5, 1.7), "M2", edge="K"); c.poly([(-1, 0), (-.8, -1.2), (.3, -1.3), (0, -.2)], "M6", only="M")
            c.at(lambda x, y: (ox + x, oy + y)); c.line(4.2, -4.4, 6.4, -1.8, "K", .22, only="C"); c.line(3.6, 3.4, 5.8, 1.2, "K", .22, only="C")
    return draw
