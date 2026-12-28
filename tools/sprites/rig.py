"""Poses. One skeleton for everybody, so any weapon fits any hand.

Units are pixels on a 64 px canvas. Someone stands with their feet on y = 60, faces right and toward the camera (front),
or right and away from it (back). Their right hand, the main hand, is the near one in both views.
"""
import math

STATES = [("idle", 6), ("walk", 8), ("attack", 7), ("weapon_swing", 7), ("block", 3), ("hit", 3), ("death", 7),
          ("shoot", 7), ("cast", 7), ("chop", 7), ("panic", 4), ("rest", 2), ("mood", 5)]
MOODS = ("glad", "worried", "angry", "tired", "shocked")           # the five frames of "mood": one look each, standing still
FPV = sum(n for _, n in STATES)
FOOT = 60
BLOW = [0, 1.0, 1.8, -1.0, -3.0, -1.4, 0.6]           # hair and cloth in any blow: they arrive late and swing back once
CX = 32


def rest():
    return dict(bob=0, lean=0.0, hx=0, hy=0, mh=(23.0, 43.5), oh=(39.0, 45.4), wa=-112.0, nf=(28.0, 0.0), ff=(35.6, 0.0),
                blink=False, mouth=0, look="", sway=0.0, rot=0.0, shift=(0, 0), smear=None, glow=0.0, pull=0.0, nock=False, hip=0, two=False)


def table(f, **rows):
    return {k: v[f] for k, v in rows.items()}


def pose(state, f):
    f = HOLD.get((state, f), f)
    p = rest()
    if state == "idle":
        p.update(table(f, bob=[0, 0, 0, 1, 1, 1], sway=[0, 0, 0.6, 0.6, 0.6, 0],
                       mh=[(23, 43.5), (23, 43.5), (22.7, 43.8), (22.7, 43.3), (22.7, 43.3), (23, 43.0)],
                       oh=[(39, 45.4), (39, 45.4), (39.3, 45.6), (39.3, 45.1), (39.3, 45.1), (39, 44.9)]))
        p["blink"] = f == 4
    elif state == "walk":
        a = 2 * math.pi * f / 8
        c, s = math.cos(a), math.sin(a)
        p.update(bob=[1, 0, -1, 0, 1, 0, -1, 0][f], lean=1.4,
                 nf=(31 + 6.5 * c, max(0.0, -s) * 3.4), ff=(32.6 - 6.5 * c, max(0.0, s) * 3.4),
                 mh=(24.5 - 3.6 * c, 43 - abs(c) * 0.8), oh=(40 + 3.0 * c, 42.5 - abs(c) * 0.6), wa=-112 - 7 * c, sway=[-1.8, -2.2, -2.6, -2.2, -1.8, -1.0, -0.6, -1.0][f])
    elif state == "attack":                      # a thrust: both hands on the shaft
        p.update(table(f, lean=[-0.5, -2, -2.6, 2.5, 4.5, 4, 1.5], bob=[0, 1, 1, 0, 1, 1, 0], hx=[0, 0, 0, 0, 1, 1, 0],
                       mh=[(24, 42), (20.5, 40), (19.5, 39.5), (31, 40), (37, 40.5), (36, 40.5), (28, 42)],
                       oh=[(37, 41), (34, 40), (33.5, 39.5), (44, 39.5), (48.5, 40), (47.5, 40), (40, 41)], wa=[-22, -8, -5, -2, 0, 0, -20],
                       nf=[(27.5, 0), (26.5, 0), (26.5, 0), (25, 0), (23, 0), (23.5, 0), (27, 0)],
                       ff=[(36, 0), (36, 0), (36.5, 1.5), (41, 1), (43, 0), (42.5, 0), (38, 0)],
                       sway=BLOW, mouth=[0, 1, 1, 2, 2, 1, 0]))
        p["two"] = True
    elif state == "weapon_swing":                # a one-handed cut from behind the shoulder
        p.update(table(f, lean=[-1, -2.4, -2.8, 1.5, 4, 4, 1.5], bob=[0, 0, 1, 0, 1, 2, 1], hx=[0, 0, 0, 0, 1, 1, 0],
                       mh=[(22, 37), (20.5, 29), (20, 26.5), (37, 25.5), (46, 36), (43, 46), (33, 46)],
                       oh=[(41, 42), (43, 39), (43.5, 38), (38, 41), (34, 43), (34, 43), (39, 43)], wa=[-128, -150, -160, -62, 4, 46, 10],
                       nf=[(27.5, 0), (26.5, 0), (26, 0), (25, 0), (23.5, 0), (23.5, 0), (26, 0)],
                       ff=[(36, 0), (36.5, 0), (37, 1.5), (40, 1), (42, 0), (42, 0), (38, 0)],
                       sway=BLOW, mouth=[0, 1, 1, 2, 2, 1, 0], smear=[None, None, None, (-150, -62), (-75, 4), (0, 46), None]))
    elif state == "chop":                        # two hands, over the head, straight down
        p.update(table(f, lean=[-1, -1.5, -2.8, 1.5, 4.5, 4.5, 2], bob=[0, 0, -1, 0, 2, 3, 1], hx=[0, 0, 0, 0, 1, 1, 0],
                       mh=[(26, 38), (27, 27), (27, 22), (39, 24), (45, 41), (45, 44), (35, 45)],
                       oh=[(34, 39), (32, 25), (31, 20), (42, 26), (41, 42), (41, 45), (39, 44)], wa=[-100, -122, -142, -45, 30, 42, 5],
                       nf=[(27.5, 0), (27, 0), (27, 0), (25, 0), (23, 0), (23, 0), (26, 0)],
                       ff=[(36, 0), (36, 0), (37, 2.5), (41, 1.5), (42.5, 0), (42.5, 0), (38, 0)],
                       sway=BLOW, mouth=[0, 1, 1, 2, 2, 1, 0], smear=[None, None, None, (-130, -45), (-60, 30), None, None]))
        p["two"] = True
    elif state == "shoot":
        p.update(table(f, lean=[0.6, 0, -0.6, -1.2, -1.4, -2.2, 0], bob=[0, 0, 0, 0, 0, 0, 0],
                       oh=[(42, 41), (45, 37), (46, 35.5), (46.5, 35), (46.5, 35), (46, 34.5), (44, 40)],
                       mh=[(39, 40), (40, 37), (35, 35.5), (30, 35), (29, 35), (24, 34), (27, 41)],
                       pull=[0, 0, 5, 10, 11, 0, 0], nock=[True, True, True, True, True, False, False], wa=[0] * 7,
                       nf=[(28, 0), (26, 0), (25.5, 0), (25.5, 0), (25.5, 0), (25.5, 0), (27, 0)],
                       ff=[(36, 0), (39, 0), (39.5, 0), (39.5, 0), (39.5, 0), (39.5, 0), (37, 0)], sway=[0, 0, 0.6, 1.0, 1.0, 1.8, 0]))
    elif state == "cast":
        p.update(table(f, lean=[0, -1, -2, 0, 3, 3, 1], bob=[0, 0, -1, -1, 1, 1, 0], hx=[0, 0, 0, 0, 1, 1, 0],
                       mh=[(24, 41), (25, 35), (26, 29.5), (33, 30), (42, 37), (41.5, 37), (30, 42)],
                       oh=[(40, 40), (39, 34), (39, 28), (43, 29), (47, 34), (46.5, 35), (41, 42)], wa=[-92, -92, -96, -72, -28, -30, -85],
                       glow=[0.2, 0.5, 0.9, 1, 1, 0.6, 0.2], nf=[(28, 0), (27.5, 0), (27.5, 0), (26, 0), (24.5, 0), (24.5, 0), (27, 0)],
                       ff=[(36, 0), (36, 0), (36, 0), (38, 1), (41, 0), (41, 0), (37, 0)],
                       sway=BLOW, mouth=[0, 1, 1, 2, 2, 1, 0]))
    elif state == "block":
        p.update(table(f, lean=[0.5, -1.2, -0.4], bob=[1, 2, 2], mh=[(23, 41), (22, 41), (22, 41)], oh=[(43, 38), (42, 36), (43, 37)],
                       wa=[-108, -118, -114], sway=[0.4, 2.0, 0.6], mouth=[0, 1, 1]))
        p.update(nf=(25.5, 0), ff=(38, 0))
    elif state == "hit":
        p.update(table(f, lean=[-3.4, -4.2, -1.8], bob=[0, 1, 1], hx=[-1, -2, 0], hy=[0, 1, 0], mh=[(20, 40), (18.5, 38), (21, 42)],
                       oh=[(39, 38), (38, 36), (40, 40)], wa=[-128, -140, -120], sway=[2.0, 3.0, -0.6], mouth=[2, 2, 1]))
        p.update(blink=True, nf=(25.5, 0), ff=(36.5, 1.0 if f == 1 else 0))
    elif state == "panic":                       # running with the arms thrown up and the head turned back
        a = 2 * math.pi * f / 4
        c, s = math.cos(a + 0.4), math.sin(a + 0.4)
        p.update(bob=[1, 0, 1, 0][f], lean=2.6, nf=(31 + 7.5 * c, max(0.0, -s) * 4.6), ff=(32.6 - 7.5 * c, max(0.0, s) * 4.6),
                 mh=[(20, 30), (22, 27), (20.5, 30), (23, 28)][f], oh=[(45, 28), (43, 31), (45, 28.5), (42.5, 30)][f], wa=-118 - 10 * (f % 2),
                 sway=[-2.2, -3.0][f % 2], mouth=2, look="shocked")
    elif state == "rest":                        # sitting on the ground, knees up
        p.update(bob=9 + (f % 2) * 0.5, lean=-1.0, nf=(39.5, 0.0), ff=(43.5, 0.0), mh=(33.5, 49.0), oh=(41.0, 48.5), sway=0.3 * f, look="calm", wa=-70)
    elif state == "mood":
        p["look"] = MOODS[f]
    elif state == "death":
        d = math.radians
        p.update(table(f, lean=[-3.2, -1, 1.5, 0, 0, 0, 0], bob=[1, 4, 8, 4, 1, 1, 1], hx=[-1, 1, 2, 0, 0, 0, 0], hy=[0, 1, 2, 0, 0, 0, 0],
                       rot=[0, 0, d(-10), d(-48), d(-88), d(-88), d(-88)], shift=[(0, 0), (0, 0), (1, 0), (9, -1), (21, -6), (21, -7), (21, -6)],
                       mh=[(20, 40), (22, 45), (22, 49), (22, 40), (24, 38), (24, 38), (24, 38)],
                       oh=[(39, 37), (39, 43), (38, 48), (42, 40), (41, 41), (41, 41), (41, 41)], wa=[-130, -100, -30, -70, -100, -100, -100],
                       sway=[2.0, 0.6, 0, 1, 0, 0, 0], mouth=[2, 1, 1, 1, 0, 0, 0]))
        p.update(blink=True, nf=(27, 0), ff=(37, 0))
        if f in (1, 2):
            p.update(nf=(25, 0), ff=(36, 0))
    return p


# Frames that hold the one before them: a blow lands harder when it stands still for a moment, and a held frame costs no room.
HOLD = {("attack", 5): 4, ("cast", 5): 4, ("shoot", 4): 3}


ACTIONS = ("attack", "weapon_swing", "chop", "shoot", "cast")


def turned(p, state):
    """The same moment seen from behind. The near hand is now on the far side of the picture, and forward is also up."""
    q = dict(p)
    (mx, my), (ox, oy) = p["mh"], p["oh"]
    if state in ACTIONS:
        q["mh"] = (32 + 6.5 + (mx - 23) * 0.42, my - max(0, mx - 30) * 0.12)
        q["oh"] = (24 + (ox - 38) * (1.9 if state in ("attack", "shoot", "cast", "chop") else 0.2), oy - max(0, ox - 36) * 0.18)
        q["wa"] = p["wa"] - 14 if p["wa"] > -90 else p["wa"]
        if p["two"]:                             # the near hand leads now, the other grips behind it
            a = math.radians(q["wa"])
            q["oh"] = (q["mh"][0] - math.cos(a) * 9, q["mh"][1] - math.sin(a) * 9)
        if p["smear"]:
            q["smear"] = (p["smear"][0] - 14, p["smear"][1] - 14)
    else:
        q["mh"] = (64 - mx - 0.5, my)
        q["oh"] = (64 - ox + 0.5, oy - 1)
        q["wa"] = -180 - p["wa"]
    q["nf"] = (p["nf"][0] + 6.6, p["nf"][1])        # near foot under the near shoulder
    q["ff"] = (p["ff"][0] - 7.4, p["ff"][1])
    return q


def bend(ax, ay, bx, by, l1, l2, side):
    """Where the elbow or knee goes. side +1 bends it toward screen right of the line going down."""
    dx, dy = bx - ax, by - ay
    d = max(math.hypot(dx, dy), 0.01)
    d2 = min(d, (l1 + l2) * 0.999)
    along = (l1 * l1 - l2 * l2 + d2 * d2) / (2 * d2)
    h = math.sqrt(max(l1 * l1 - along * along, 0.0))
    k = along / d2 * d
    return ax + dx / d * k + dy / d * h * side, ay + dy / d * k - dx / d * h * side
