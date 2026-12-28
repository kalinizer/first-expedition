"""What people hold. Drawn along a line from the main hand, so the grip always sits in the fist."""
import math
from rig import CX


def frame(c, hx, hy, deg):
    r = math.radians(deg)
    ca, sa = math.cos(r), math.sin(r)
    c.at(lambda d, n: (hx + ca * d - sa * n, hy + sa * d + ca * n))


def smear(c, p, r0, r1, tone="M3"):
    """One frame of blur where the edge passed. It is what makes a hit feel fast."""
    if not p["smear"]:
        return
    a0, a1 = p["smear"]
    hx, hy = p["mh"][0] - 4, p["mh"][1] + 1
    c.at(lambda x, y: (hx + x, hy + y))
    n = 9
    outer, inner = [], []
    for i in range(n + 1):
        t = i / n
        a = math.radians(a0 + (a1 - a0) * t)
        outer.append((math.cos(a) * r1, math.sin(a) * r1))
        k = r1 - (r1 - r0) * t ** 1.3
        inner.append((math.cos(a) * k, math.sin(a) * k))
    c.poly(outer + inner[::-1], tone)
    c.poly(outer[n // 2:] + [((o[0] * 2 + i[0]) / 3, (o[1] * 2 + i[1]) / 3) for o, i in zip(outer[n // 2:], inner[n // 2:])][::-1], "X3", only="M")


def weapon(kind):
    def draw(c, p, back):
        hx, hy = p["mh"][0], p["mh"][1] + p["bob"] * 0.5
        a = p["wa"]
        pole = kind in ("spear", "fork", "staff", "crook")
        if pole and -170 < a < -60 and not p["rot"] and not p["glow"]:
            a = -92 if a < -90 else -88
        if p["two"] and pole and not back:                         # both hands on the shaft
            ox, oy = p["oh"][0], p["oh"][1] + p["bob"] * 0.5
            a = math.degrees(math.atan2(oy - hy, ox - hx)) if abs(ox - hx) > 2 else a
        if kind in ("sword", "greatsword", "knife", "axe", "pick", "hammer", "club", "cleaver"):
            smear(c, p, 9, {"greatsword": 25, "knife": 13, "axe": 20, "pick": 20, "hammer": 19, "club": 17, "cleaver": 21}.get(kind, 20), "M2")
        frame(c, hx, hy, a)
        if kind == "sword":
            c.poly([(3, -1.5), (15.5, -1.3), (18.4, 0), (15.5, 1.3), (3, 1.5)], "M3")
            c.poly([(3, 0.1), (17.6, 0.1), (15.5, 1.4), (3, 1.6)], "M1", only="M")
            c.poly([(4, -1.2), (15, -1.1), (15, -0.4), (4, -0.4)], "M4", only="M")
            c.poly([(1.6, -3.4), (3.2, -3.4), (3.2, 3.4), (1.6, 3.4)], "T3"); c.poly([(-2.6, -0.9), (1.8, -0.9), (1.8, 0.9), (-2.6, 0.9)], "W1")
            c.poly([(-4, -1.1), (-2.4, -1.1), (-2.4, 1.1), (-4, 1.1)], "T3")
        elif kind == "greatsword":
            c.poly([(3.4, -2.3), (18, -2.1), (23.4, 0), (18, 2.1), (3.4, 2.3)], "M3")
            c.poly([(3.4, 0.4), (22, 0.4), (18, 2.2), (3.4, 2.4)], "M1", only="M")
            c.poly([(4, -2), (17.4, -1.9), (17.4, -1), (4, -1)], "M4", only="M")
            c.poly([(4, -0.4), (14, -0.4), (14, 0.6), (4, 0.6)], "G2", only="M")
            c.poly([(1.6, -4.8), (3.6, -4.2), (3.6, 4.2), (1.6, 4.8)], "T4"); c.poly([(-4.4, -1), (1.8, -1), (1.8, 1), (-4.4, 1)], "W1")
            c.poly([(-6, -1.4), (-4.2, -1.4), (-4.2, 1.4), (-6, 1.4)], "G2")
        elif kind == "knife":
            c.poly([(2, -1.6), (8, -1.8), (10.6, 0.8), (2, 1.6)], "M3"); c.poly([(2, 0.4), (10, 0.6), (8, 1.4), (2, 1.6)], "M1", only="M")
            c.poly([(-2.6, -0.9), (2.2, -0.9), (2.2, 0.9), (-2.6, 0.9)], "W2")
        elif kind == "stub":
            c.poly([(3, -1.5), (7.4, -1.5), (6, -0.2), (8.4, 0.4), (6.6, 1.5), (3, 1.5)], "M3"); c.poly([(3, 0.4), (7, 0.4), (6.6, 1.6), (3, 1.6)], "M1", only="M")
            c.poly([(1.6, -3.2), (3.2, -3.2), (3.2, 3.2), (1.6, 3.2)], "T2"); c.poly([(-2.8, -0.9), (1.8, -0.9), (1.8, 0.9), (-2.8, 0.9)], "W1")
        elif kind == "spear":
            c.poly([(-15, -0.9), (17, -0.9), (17, 0.9), (-15, 0.9)], "W2"); c.poly([(-15, 0.1), (17, 0.1), (17, 1), (-15, 1)], "W1", only="W")
            c.poly([(16, -1.4), (19, -2.6), (25, 0), (19, 2.6), (16, 1.4)], "M3"); c.poly([(16, 0.2), (24, 0.2), (19, 2.6), (16, 1.4)], "M1", only="M")
            c.poly([(14, -1.5), (16.4, -1.5), (16.4, 1.5), (14, 1.5)], "C2")
        elif kind == "fork":
            c.poly([(-13, -0.9), (14, -0.9), (14, 0.9), (-13, 0.9)], "W3"); c.poly([(-13, 0.1), (14, 0.1), (14, 1), (-13, 1)], "W1", only="W")
            c.poly([(13.4, -4), (15, -4), (15, 4), (13.4, 4)], "M1")
            for n in (-3.5, 0, 3.5):
                c.poly([(14.4, n - 0.7), (21.4, n - 0.6), (22.4, n), (21.4, n + 0.6), (14.4, n + 0.7)], "M3" if n < 2 else "M2")
        elif kind == "axe":
            c.poly([(-6, -1), (15, -1), (15, 1), (-6, 1)], "W2"); c.poly([(-6, 0.1), (15, 0.1), (15, 1), (-6, 1)], "W1", only="W")
            c.poly([(9.6, 0.6), (8.4, 6.6), (11.4, 8.4), (15.4, 8), (17.4, 5.4), (15.2, 0.6)], "M2")
            c.poly([(8.4, 6.6), (11.4, 8.4), (15.4, 8), (17.4, 5.4), (15.6, 5.8), (11.6, 6.2)], "M4", only="M")
            c.poly([(10.6, -2.6), (14.2, -2.6), (14.6, 1.4), (10.2, 1.4)], "M1")
        elif kind == "pick":
            c.poly([(-6, -1), (14, -1), (14, 1), (-6, 1)], "W2"); c.poly([(-6, 0.1), (14, 0.1), (14, 1), (-6, 1)], "W1", only="W")
            c.poly([(9.0, -8.6), (12.2, -5), (14.6, 0), (12.2, 5), (9.0, 8.6), (10.2, 4), (10.6, 0), (10.2, -4)], "M3")
            c.poly([(9.0, 8.6), (10.2, 4), (10.6, 0), (12.6, 0), (12, 4)], "M1", only="M")
        elif kind == "hammer":
            c.poly([(-5, -1), (12, -1), (12, 1), (-5, 1)], "W2")
            c.poly([(9.4, -5), (15, -5), (15, 5), (9.4, 5)], "M2"); c.poly([(9.4, 2), (15, 2), (15, 5), (9.4, 5)], "M1", only="M"); c.poly([(10, -4.6), (11.2, -4.6), (11.2, 3), (10, 3)], "M4", only="M")
        elif kind == "club":
            c.poly([(-3, -1), (4, -1.1), (12, -3), (15.4, -1.8), (15.6, 1.8), (12, 3), (4, 1.1), (-3, 1)], "W2")
            c.poly([(4, 0.2), (15, 0.8), (12, 3.2), (4, 1.3)], "W1", only="W"); c.poly([(6, -1.4), (12, -2.6), (13, -1.8), (7, -0.6)], "W3", only="W")
            for d, n in ((10, -2.6), (13.4, 2.4), (15.2, -0.6), (9, 1.8)):
                c.poly([(d - 1, n - 0.8), (d + 1, n - 0.8), (d + 1, n + 0.8), (d - 1, n + 0.8)], "M3")
        elif kind == "cleaver":
            c.poly([(3.6, -2.2), (17, -3.4), (19.6, 1), (16, 6), (3.6, 3.8)], "M2")
            c.poly([(3.6, 2), (19, 1.6), (16, 6), (3.6, 3.8)], "M4", only="M"); c.poly([(3.6, 1.2), (19, 0.8), (18.6, 1.8), (3.6, 2.2)], "M1", only="M")
            c.poly([(14.6, -1.8), (16.4, -1.8), (16.4, -0.2), (14.6, -0.2)], "K")
            c.poly([(-3.6, -1.1), (4, -1.1), (4, 1.1), (-3.6, 1.1)], "W1")
        elif kind in ("staff", "crook"):
            c.poly([(-15, -0.9), (15, -0.9), (15, 0.9), (-15, 0.9)], "W2"); c.poly([(-15, 0.1), (15, 0.1), (15, 1), (-15, 1)], "W1", only="W")
            if kind == "crook":
                c.blob([(14, -1.2), (18, -1.6), (21, 1.4), (20, 5.6), (17, 6.6), (17.4, 5), (18.6, 2.8), (17.4, 0.8), (14, 1.2)], "W3")
            else:
                c.blob([(13, -1.4), (15, -4), (20.6, -3.8), (18.4, -2.4), (15.6, 0), (18.4, 2.4), (20.6, 3.8), (15, 4), (13, 1.4)], "W3")
                r = 2.3 + p["glow"] * 1.6
                c.blob([(18.4 - r, 0), (18.4, -r), (18.4 + r, 0), (18.4, r)], "G2")
                c.poly([(17.6, -1), (19.4, -1), (19.4, 0.8), (17.6, 0.8)], "G4", same=True)
                if p["glow"] > 0.8:
                    for k in range(6):
                        t = math.radians(k * 60 + 20)
                        x, y = 18.4 + math.cos(t) * 6.4, math.sin(t) * 6.4
                        c.poly([(x - 0.7, y - 0.7), (x + 0.7, y - 0.7), (x + 0.7, y + 0.7), (x - 0.7, y + 0.7)], "G3")
        elif kind == "bow":
            ox, oy = p["oh"][0], p["oh"][1] + p["bob"] * 0.5
            drawn = p["pull"] > 0 or p["nock"]
            tilt = 0 if drawn else (4 if p["wa"] == 0 else 24)
            if back:
                tilt = -tilt - (12 if p["wa"] == 0 else 0)
            if p["wa"] == 0 and p["nock"]:
                tilt = math.degrees(math.atan2(oy - hy, ox - hx)) * 0.5
            frame(c, ox, oy, tilt)
            bend_ = p["pull"] * 0.22
            top, mid = (-3.0 - bend_, -13 + bend_), (1.0, -6.6)
            pts = [top, (-1.0 - bend_ * 0.4, -10.6 + bend_ * 0.6), mid, (0.2, -2.2), (0.2, 2.2), (1.0, 6.6), (-1.0 - bend_ * 0.4, 10.6 - bend_ * 0.6), (-3.0 - bend_, 13 - bend_)]
            sx = -3.0 - bend_ - p["pull"]
            for end in (pts[0], pts[-1]):
                c.line(end[0], end[1], sx, 0, "M2", 0.45)
            for i, (u, v) in enumerate(zip(pts, pts[1:])):
                c.line(*u, *v, "W3" if i < 3 else "W2" if i == 3 else "W1", 1.15)
            c.poly([(-0.8, -2), (1.4, -2), (1.4, 2), (-0.8, 2)], "C2")
            if p["nock"]:
                c.line(sx, 0, 8, 0, "T4", 0.5); c.poly([(7, -1.6), (10.8, 0), (7, 1.6)], "M3")
                c.poly([(sx, -1.4), (sx + 2.6, 0), (sx, 1.4), (sx - 1.2, 0)], "C3")
            c.erase(*(0, 0), 1.7)
            return
        if not p["two"] or not pole:
            c.erase(0, 0, 1.6)
        else:
            c.erase(0, 0, 1.6)
            ox, oy = p["oh"][0], p["oh"][1] + p["bob"] * 0.5
            c.at(lambda x, y: (x, y))
            c.erase(ox, oy, 1.6)
    return draw


def offhand(kind):
    def draw(c, p, back):
        ox, oy = p["oh"][0], p["oh"][1] + p["bob"] * 0.5
        c.at(lambda x, y: (ox + x, oy + y))
        if kind in ("round", "buckler"):
            r = 7.0 if kind == "round" else 5.0
            q = r * 0.86
            c.blob([(-q, 0), (-q * 0.7, -r * 0.72), (0, -r), (q * 0.7, -r * 0.72), (q, 0), (q * 0.7, r * 0.72), (0, r), (-q * 0.7, r * 0.72)], "W1" if kind == "round" else "M1")
            r2, q2 = r - 1.3, q - 1.3
            face = "C" if not back else "W"
            c.blob([(-q2, 0), (-q2 * 0.7, -r2 * 0.72), (0, -r2), (q2 * 0.7, -r2 * 0.72), (q2, 0), (q2 * 0.7, r2 * 0.72), (0, r2), (-q2 * 0.7, r2 * 0.72)], face + "2", same=True)
            if back:
                c.line(-q, -2, q, -1, "W0", 0.5); c.line(-q, 2, q, 3, "W0", 0.5)
                return
            c.poly([(-q, -r), (1, -r), (-1, 0), (-q, 2)], "C3", only="C"); c.poly([(1, 1), (q, -2), (q, r), (-2, r)], "C1", only="C")
            if kind == "round":
                c.poly([(-0.9, -r2), (0.9, -r2), (0.9, r2), (-0.9, r2)], "T3", only="C"); c.poly([(-q2, -0.9), (q2, -0.9), (q2, 0.9), (-q2, 0.9)], "T3", only="C")
            c.blob([(-2.2, 0), (0, -2.3), (2.2, 0), (0, 2.3)], "M2", edge="M0"); c.poly([(-1.2, -1.2), (0.2, -1.4), (0, 0), (-1.2, 0)], "M4", only="M")
        elif kind == "kite":
            s = [(-6, -8.4), (0.4, -9.6), (6.6, -8.4), (6.4, 0), (3.6, 6.6), (0.4, 11), (-3, 6.6), (-6, 0)]
            c.poly(s, "M2")
            k = [(x * 0.76 + 0.1, y * 0.80) for x, y in s]
            c.poly(k, "C2" if not back else "W1", same=True)
            if back:
                c.line(-5, -4, 5, -4, "W0", 0.6); c.line(-4.6, 2, 4.8, 2, "W0", 0.6)
                return
            c.poly([(-6, -10), (0.2, -10), (0.2, 10), (-6, 3)], "C3", only="C"); c.poly([(3, -10), (7, -10), (7, 4), (1, 11)], "C1", only="C")
            c.poly([(-0.9, -7), (1.3, -7), (1.3, 7), (0.2, 8.6), (-0.9, 7)], "T4", only="C"); c.poly([(-5, -3.6), (5.4, -3.6), (5.4, -1.4), (-5, -1.4)], "T4", only="C")
            c.poly([(-5.8, -8.2), (0, -9.4), (0, -8.4), (-5, -7.2)], "M4", only="M")
        elif kind == "tower":
            c.poly([(-6.4, -11), (6.8, -11), (7, 11), (-6.2, 11)], "M1"); c.poly([(-5, -9.6), (5.4, -9.6), (5.6, 9.6), (-4.8, 9.6)], "C2" if not back else "W1", same=True)
            if not back:
                c.poly([(-5, -10), (-1, -10), (-1, 10), (-5, 10)], "C3", only="C"); c.poly([(-0.8, -10), (1.4, -10), (1.4, 10), (-0.8, 10)], "T4", only="C")
                c.blob([(-2.4, 0), (0.2, -2.6), (2.8, 0), (0.2, 2.6)], "M3")
    return draw
