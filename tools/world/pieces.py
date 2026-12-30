"""Every modelled piece of the world. Makes assets/world/pieces.glb, and pieces.blend beside this file to look at.

    blender -b --factory-startup -P tools/world/pieces.py [-- name name ...]      names: only print these, for a quick look

A material is the name of a preset in assets/world/surfaces. Pieces stand on y = 0 with their middle at x = 0, z = 0, front to +z.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from forge import Forge, PIECES, piece

HERE = os.path.dirname(os.path.abspath(__file__))


# ------------------------------------------------------------------ walls. 2 m wide, 0.36 deep; "low" is what stands beside people

def courses(f, w, h, d, mat, row=.36, face=.03, cap=None, rough=.02):
    """Laid stone: a dark core and blocks that stand out of it, each a little differently."""
    f.box((w - .04, h - .03, d - .10), mat="mortar", bevel=0); y = 0.0; n = max(1, round(h / row)); r = h / n
    for i in range(n):
        x = -w / 2; first = True
        while x < w / 2 - .02:
            l = f.r.uniform(.42, .86) if not (first and i % 2) else f.r.uniform(.22, .4); first = False
            if w / 2 - x - l < .24: l = w / 2 - x
            for s in (1, -1):
                out = f.r.uniform(-face, face)
                f.box((l - .022, r - .022, .16), (x + l / 2, y + .011, s * (d / 2 - .08 + out)), mat, bevel=.032, jitter=rough * .5)
            x += l
        y += r
    if cap: 
        x = -w / 2
        while x < w / 2 - .02:
            l = min(f.r.uniform(.5, .8), w / 2 - x); l = w / 2 - x if w / 2 - x - l < .3 else l
            f.box((l - .015, .12, d + .12), (x + l / 2, h - .01, 0), cap, bevel=.03, jitter=.008); x += l
    return f


def framed(f, h, fill, brace=1, sill=True):
    """Timber frame with a filling, 2 m."""
    f.box((1.98, h - .02, .16), mat=fill, bevel=0)
    f.box((2.0, .16, .30), (0, 0, 0), "beam_dark", bevel=.02); f.box((2.0, .16, .30), (0, h - .16, 0), "beam_dark", bevel=.02)
    f.beam((0, .14, 0), (0, h - .14, 0), .15, .26, "beam_dark")
    if h > 1.6: f.box((2.0, .12, .25), (0, h * .52, 0), "beam_dark", bevel=.02)
    if brace and h > 1.2:
        f.beam((-.93, .16, 0), (-.1, h * .52, 0), .12, .23, "beam_dark"); f.beam((.93, .16, 0), (.1, h * .52, 0), .12, .23, "beam_dark")
    return f


@piece
def wall_stone(f): courses(f, 2, 2.3, .38, "ashlar")
@piece
def wall_stone_low(f): courses(f, 2, .82, .36, "ashlar", .3, cap="trim")
@piece
def wall_stone_half(f): courses(f, 1, 1.75, .36, "ashlar", .35, cap="trim")
@piece
def wall_timber(f): framed(f, 2.3, "plaster"); courses(f, 2, .46, .40, "ashlar", .23)
@piece
def wall_timber_low(f): framed(f, .86, "plaster", 0); f.box((2.02, .09, .36), (0, .84, 0), "beam", bevel=.02)
@piece
def wall_plank(f):
    f.box((1.96, 2.2, .06), mat="planks_dark", bevel=0)
    for i in range(9): f.box((.205, 2.26 + f.r.uniform(-.05, .04), .07), (-.89 + i * .222, 0, .06 + f.r.uniform(-.008, .012)), "planks", (0, 0, f.r.uniform(-.7, .7)), .012)
    for y in (.3, 1.75): f.box((2, .14, .10), (0, y, .13), "beam_dark", bevel=.02)
@piece
def wall_plank_low(f):
    for i in range(9): f.box((.205, .74 + f.r.uniform(-.05, .05), .08), (-.89 + i * .222, 0, 0), "planks", (0, 0, f.r.uniform(-1, 1)), .012)
    f.box((2, .1, .2), (0, .72, 0), "beam_dark", bevel=.02)
@piece
def wall_arch(f):
    """A fine wall of smooth stone with a blind arch."""
    f.box((2, 2.3, .3), mat="blocks", bevel=0); f.box((2, .3, .44), mat="trim", bevel=.03); f.box((2, .18, .46), (0, 2.14, 0), "trim", bevel=.03)
    for s in (-1, 1): f.lathe([(.12, .3), (.13, .36), (.09, .42), (.085, 1.35), (.13, 1.42), (.13, 1.5)], (s * .72, 0, .16), "marble", 10)
    for i in range(9):
        a = math.pi * (i + .5) / 9; f.box((.27, .17, .14), (math.cos(a) * .72, 1.5 + math.sin(a) * .5 - .08, .18), "trim", (0, 0, math.degrees(a) - 90), .02)


# ------------------------------------------------------------------ frame, foundation

@piece
def post(f):
    f.box((.44, .3, .44), mat="ashlar", bevel=.04); f.beam((0, .28, 0), (0, 2.42, 0), .25, .25, "beam_dark", .035, .012); f.box((.36, .14, .36), (0, 2.38, 0), "beam", bevel=.03)
    for s in (-1, 1): f.beam((s * .1, 1.95, 0), (s * .52, 2.42, 0), .12, .14, "beam_dark")
@piece
def post_low(f): f.box((.42, .24, .42), mat="ashlar", bevel=.04); f.beam((0, .22, 0), (0, 1.16, 0), .23, .23, "beam_dark", .035); f.box((.33, .09, .33), (0, 1.13, 0), "beam", bevel=.03, taper=.7)
@piece
def pillar(f):
    f.box((.56, .22, .56), mat="trim", bevel=.04)
    for i in range(5): f.box((.44, .40, .44), (0, .21 + i * .41, 0), "ashlar", (0, f.r.uniform(-2, 2), 0), .035, .006)
    f.box((.58, .16, .58), (0, 2.26, 0), "trim", bevel=.04)
@piece
def pillar_low(f): f.box((.52, .18, .52), mat="trim", bevel=.04); f.box((.42, .42, .42), (0, .17, 0), "ashlar", bevel=.035); f.box((.42, .36, .42), (0, .6, 0), "ashlar", (0, 2, 0), .035); f.box((.54, .13, .54), (0, .95, 0), "trim", bevel=.04, taper=.9)
@piece
def column(f):
    f.box((.62, .14, .62), mat="trim", bevel=.03); f.lathe([(.29, .14), (.31, .2), (.26, .27), (.21, .32), (.20, 1.4), (.175, 2.12), (.22, 2.18), (.22, 2.22), (.30, 2.34)], mat="marble", sides=14); f.box((.62, .12, .62), (0, 2.34, 0), "trim", bevel=.03)
@piece
def plinth(f):
    """One metre of foundation edge, front to +z: top flush at y = 0.16."""
    x = -.5
    while x < .49:
        l = min(f.r.uniform(.28, .5), .5 - x); l = .5 - x if .5 - x - l < .2 else l
        f.box((l - .012, .20, .34), (x + l / 2, -.04, f.r.uniform(-.015, .015)), "trim", bevel=.03, jitter=.008); x += l
@piece
def step(f):
    """Two metres of a stair, 0.36 deep: worn blocks."""
    x = -1.0
    while x < .99:
        l = min(f.r.uniform(.5, .85), 1 - x); l = 1 - x if 1 - x - l < .35 else l
        f.box((l - .012, .30, .44), (x + l / 2, -.12 + f.r.uniform(-.008, .008), 0), "trim", bevel=.04, jitter=.006, seg=2); x += l
@piece
def buttress(f):
    f.box((.8, .5, 1.1), (0, 0, .2), "ashlar", bevel=.05); f.box((.64, 1.3, .8), (0, .48, .08), "ashlar", bevel=.05, taper=.94); f.box((.72, .16, .9), (0, 1.76, .06), "trim", (14, 0, 0), .03); f.box((.54, 1.2, .5), (0, 1.8, -.04), "ashlar", bevel=.05, taper=.92); f.box((.62, .14, .6), (0, 2.98, -.02), "trim", (16, 0, 0), .03)
@piece
def drain(f): f.box((.5, .5, .3), mat="trim", bevel=.04); f.lathe([(.15, 0), (.16, .02), (.16, .3), (.12, .3), (.12, .1)], (0, .25, .12), "iron", 10, (90, 0, 0))
@piece
def railing(f):
    for x in (-.86, 0, .86): f.box((.18, .72, .18), (x, 0, 0), "trim", bevel=.03); 
    for x in (-.64, -.43, -.22, .22, .43, .64): f.lathe([(.07, 0), (.075, .1), (.04, .2), (.075, .4), (.04, .58), (.07, .68)], (x, 0, 0), "trim", 8)
    f.box((2, .13, .3), (0, .70, 0), "trim", bevel=.035); f.box((2, .1, .28), mat="trim", bevel=.03)
@piece
def merlon(f):
    """One metre of rampart: a parapet, and one tooth."""
    courses(f, 1, .7, .55, "ashlar", .35); f.box((.56, .62, .56), (-.22, .69, 0), "ashlar", bevel=.045, jitter=.01); f.box((.64, .11, .64), (-.22, 1.30, 0), "trim", bevel=.03); f.box((.42, .1, .62), (.28, .69, 0), "trim", bevel=.03)


# ------------------------------------------------------------------ roofs. One metre wide; from the ridge (0, 1.5, -1.0) down to the eave (0, 0, 0.75)

RUN, RISE = 1.75, 1.5
def roof(f, cover, mat, rows, n, thick, over=.05, curl=0.0, lift=.05):
    slope = math.degrees(math.atan2(RISE, RUN)); l = math.hypot(RUN, RISE)
    f.beam((-.32, 1.42, -1.0), (-.32, -.04, .70), .11, .15, "beam_dark"); f.beam((.32, 1.42, -1.0), (.32, -.04, .70), .11, .15, "beam_dark")
    f.box((1, .04, l), (0, RISE / 2 + .0, -1 + RUN / 2), "planks_dark", (slope, 0, 0), 0)
    for i in range(rows):
        k = (rows - i - .5) / rows; y = RISE * (1 - k) + .04; z = -1 + RUN * k
        for j in range(n):
            w = 1 / n; x = -.5 + (j + .5 + (.5 if i % 2 else 0)) * w
            if x > .5: x -= 1
            d = l / rows * 1.32
            f.box((w - .012, thick * f.r.uniform(.85, 1.2), d), (x, y + lift * 0, z), mat, (slope - math.degrees(thick / d) * .8 + f.r.uniform(-1.4, 1.4), 0, f.r.uniform(-1.2, 1.2) + curl), min(.014, thick * .3), 0)
    return f
@piece
def roof_slate(f): roof(f, 0, "slate", 9, 4, .045)
@piece
def roof_shingle(f): roof(f, 0, "shingle", 8, 6, .05)
@piece
def roof_tile(f):
    roof(f, 0, "tile", 7, 5, .04); slope = math.degrees(math.atan2(RISE, RUN))
    for j in range(5):              # round caps over the joints
        for i in range(7):
            k = (7 - i - .5) / 7; f.lathe([(.05, 0), (.06, .02), (.048, .43)], (-.5 + (j + .02) * .2 + .1, RISE * (1 - k) - .10, -1 + RUN * k + .19), "tile", 6, (slope - 90 - 3, 0, 0))
@piece
def roof_thatch(f):
    slope = math.degrees(math.atan2(RISE, RUN)); l = math.hypot(RUN, RISE)
    f.beam((0, 1.40, -1.0), (0, -.08, .70), .13, .15, "log")
    for i in range(3):
        k = (3 - i - .5) / 3
        for j in range(3): f.box((.36, .24, l / 3 * 1.4), (-.333 + j * .333, RISE * (1 - k) + .02, -1 + RUN * k), "thatch", (slope - 7 + f.r.uniform(-1, 1), 0, f.r.uniform(-1.5, 1.5)), .07, .012, seg=2, along=2)
def ridge(f, mat, r):
    for i in range(3): f.lathe([(r, 0), (r * 1.12, .03), (r, .37)], (-.5 + i * .333, 1.55, -1.0), mat, 8, (0, 0, -90))
@piece
def ridge_slate(f): ridge(f, "slate", .10)
@piece
def ridge_tile(f): ridge(f, "tile", .12)
@piece
def ridge_thatch(f): f.box((1, .2, .55), (0, 1.52, -1.0), "thatch", bevel=.08, seg=2, along=0); f.beam((-.5, 1.74, -1.18), (.5, 1.74, -.82), .05, .05, "log"); f.beam((-.5, 1.74, -.82), (.5, 1.74, -1.18), .05, .05, "log")
@piece
def barge(f):
    """The end of a roof: carved boards and a finial. Left end; turn it round for the right."""
    f.beam((0, 1.62, -1.02), (0, -.06, .92), .10, .26, "beam_dark", .025); f.beam((0, 1.62, -.98), (0, .2, -2.5), .10, .26, "beam_dark", .025)
    f.beam((0, 1.3, -1.0), (0, 2.15, -1.0), .10, .12, "beam_dark"); f.lathe([(.03, 0), (.085, .07), (.03, .14), (.05, .17), (0, .32)], (0, 2.12, -1.0), "gold", 8)
@piece
def chimney(f):
    """Stands on y = 0 behind a wall and goes up 4.4 m."""
    y = 0.0
    for i in range(11):
        w = 1.25 if i < 4 else .94; d = .85 if i < 4 else .72; z = 0 if i < 4 else -.05; x = -w / 2; n = 2 if i % 2 else 3
        for j in range(n):
            for s in (-1, 1): f.box((w / n - .012, .33, d / 2 - .006), (x + (j + .5) * w / n, y, z + s * d / 4), "brick", bevel=.03, jitter=.009)
        y += .335
        if i == 3: f.box((1.4, .12, .98), (0, y - .02, 0), "trim", bevel=.04); y += .09
    f.box((1.16, .14, .94), (0, y, -.05), "trim", bevel=.04); f.box((1.0, .16, .78), (0, y + .13, -.05), "brick", bevel=.03)
    for s in (-1, 1): f.lathe([(.15, 0), (.17, .05), (.13, .1), (.12, .34), (.15, .38), (.10, .38), (.09, .2)], (s * .24, y + .28, -.05), "clay", 10)


# ------------------------------------------------------------------ openings

@piece
def window(f):
    f.box((.94, .98, .05), (0, 0, .0), "window", bevel=0); f.solids[-1] = [(c, n, m, w, [((p.x + .47) / .94, 1 - p.y / .98) for p in c], s, g) for c, n, m, w, u, s, g in f.solids[-1]]
    for s in (-1, 1): f.box((.12, 1.14, .16), (s * .5, -.06, .03), "beam_dark", bevel=.02)
    f.box((1.3, .11, .28), (0, -.12, .07), "trim", bevel=.025); f.box((1.18, .15, .20), (0, 1.0, .04), "beam_dark", bevel=.025)
    for s in (-1, 1):
        f.box((.42, 1.0, .05), (s * .80, 0, .10), "painted", (0, -s * 16, 0), .015)
        for y in (.16, .74): f.box((.4, .07, .04), (s * .80, y, .14), "painted", (0, -s * 16, 0), .012)
@piece
def door(f):
    for i in range(5): f.box((.2, 1.9, .08), (-.4 + i * .2, .02, 0), "planks", bevel=.014)
    for y in (.35, 1.45): f.box((1.02, .13, .03), (0, y, .05), "iron", bevel=.01)
    f.lathe([(.08, 0), (.085, .02), (.05, .03), (.05, 0)], (.34, .95, .05), "iron", 10, (90, 0, 0))
    for s in (-1, 1): f.box((.2, 2.0, .28), (s * .62, 0, 0), "trim", bevel=.035)
    for i in range(5):
        a = math.pi * (i + .5) / 5; f.box((.38, .22, .28), (math.cos(a) * .62, 1.98 + math.sin(a) * .26 - .1, 0), "trim", (0, 0, (math.degrees(a) - 90) * .75), .035)


# ------------------------------------------------------------------ the smithy

@piece
def forge_hearth(f):
    """Brick hearth 2.3 wide with a hood; the chimney goes behind it."""
    y = 0
    for i in range(3):
        n = 4 if i % 2 else 5
        for j in range(n):
            for z in (-.42, .42): f.box((2.3 / n - .012, .29, .82), (-1.15 + (j + .5) * 2.3 / n, y, z), "brick", bevel=.03, jitter=.008)
        y += .295
    f.box((2.44, .13, 1.76), (0, y, 0), "trim", bevel=.035); f.box((1.5, .08, 1.02), (0, y + .11, -.04), "coal", bevel=.02)
    for i in range(34): f.rock(f.r.uniform(.07, .14), (f.r.uniform(-.64, .64), y + .18, f.r.uniform(-.44, .36)), "ember" if i % 3 else "coal", .8, 1)
    for s in (-1, 1): f.box((.24, .24, 1.3), (s * .92, y + .13, -.15), "brick", bevel=.03)
    f.box((.8, .42, .1), (0, .18, .82), "coal", bevel=0); f.box((1.0, .12, .16), (0, .58, .82), "iron", bevel=.02)
    f.lathe([(1.0, 0), (1.03, .05), (.98, .09), (.46, .92), (.44, 1.35)], (0, y + 1.02, -.32), "copper", 4, (0, 45, 0), 20)
    for s in (-1, 1): f.beam((s * .92, y + .3, -.55), (s * .92, y + 1.1, -.55), .1, .1, "iron")
@piece
def anvil(f):
    f.lathe([(.36, 0), (.38, .05), (.34, .42), (.35, .46)], mat="log", sides=11, wobble=.04)
    for y in (.09, .34): f.lathe([(.385, 0), (.385, .055)], (0, y, 0), "iron", 11)
    f.box((.46, .10, .32), (0, .45, 0), "iron", bevel=.03, taper=.86); f.box((.22, .16, .18), (0, .54, 0), "iron", bevel=.03); f.box((.66, .17, .26), (.02, .69, 0), "steel", bevel=.025); f.lathe([(.115, 0), (.10, .12), (.05, .3), (.0, .40)], (-.30, .78, 0), "steel", 9, (0, 0, 90)); f.box((.2, .1, .2), (.42, .76, 0), "steel", bevel=.02)
    f.box((.44, .035, .055), (.05, .865, .02), "hot", (0, 14, 0), .01); f.beam((.18, .9, .1), (.55, .92, .28), .035, .035, "shaft"); f.box((.2, .09, .09), (.13, .87, .08), "iron", (0, 24, 0), .015)
@piece
def bellows(f):
    f.box((.62, .06, .95), (0, .5, 0), "planks", (6, 0, 0), .02); f.box((.62, .06, .95), (0, .82, .02), "planks", (-8, 0, 0), .02)
    for i in range(4): f.box((.56 - .03 * (i % 2) * 2, .075, .86), (0, .55 + i * .072, 0), "leather", bevel=.03)
    f.lathe([(.1, 0), (.05, .4), (.035, .5)], (0, .66, -.42), "iron", 8, (-90, 0, 0)); f.beam((0, .9, .4), (0, 1.0, .95), .05, .05, "shaft")
    for s in (-1, 1):
        for z in (-.35, .35): f.beam((s * .34, 0, z), (s * .28, .52, z), .08, .08, "beam_dark")
@piece
def grindstone(f):
    f.lathe([(.05, 0), (.40, .0), (.42, .02), (.42, .14), (.40, .16), (.05, .16)], (.08, .66, 0), "stone_fine", 20, (0, 0, 90)); f.beam((-.36, .66, 0), (.36, .66, 0), .05, .05, "iron"); f.beam((.36, .66, 0), (.36, .46, 0), .04, .04, "iron"); f.beam((.34, .47, 0), (.5, .47, 0), .05, .05, "shaft")
    for s in (-1, 1): f.beam((s * .24, 0, .34), (s * .24, .72, 0), .08, .08, "beam"); f.beam((s * .24, 0, -.34), (s * .24, .72, 0), .08, .08, "beam")
    f.box((.34, .18, .8), (0, .08, 0), "planks", bevel=.02)
@piece
def weapon_rack(f):
    for s in (-1, 1): f.beam((s * 1.08, 0, 0), (s * 1.08, 1.5, 0), .13, .13, "beam_dark")
    for y in (.42, 1.22): f.box((2.3, .12, .10), (0, y, 0), "beam", bevel=.02)
    for i in range(6): f.put(["sword", "axe", "sword", "spear", "sword", "hammer"][i], (-.9 + i * .36, .12, .12))
@piece
def sword(f): f.box((.085, .92, .022), (0, .02, 0), "steel", bevel=.009, taper=.6); f.box((.30, .05, .06), (0, .92, 0), "gold", bevel=.015); f.box((.05, .22, .05), (0, .96, 0), "leather", bevel=.012); f.lathe([(.0, 0), (.045, .03), (.045, .06), (0, .09)], (0, 1.17, 0), "gold", 8)
@piece
def axe(f): f.beam((0, 0, 0), (0, 1.3, 0), .045, .045, "shaft"); f.box((.30, .30, .035), (.12, .98, 0), "steel", (0, 0, 6), .015); f.box((.12, .14, .08), (0, 1.05, 0), "iron", bevel=.02)
@piece
def spear(f): f.beam((0, 0, 0), (0, 1.62, 0), .04, .04, "shaft"); f.lathe([(.03, 0), (.055, .08), (0, .34)], (0, 1.6, 0), "steel", 4); f.lathe([(.035, 0), (.035, .1)], (0, 1.5, 0), "gold", 8)
@piece
def hammer(f): f.beam((0, 0, 0), (0, 1.1, 0), .05, .05, "shaft"); f.box((.40, .2, .2), (0, 1.0, 0), "iron", bevel=.03)
@piece
def shield(f): f.lathe([(.36, 0), (.37, .03), (.34, .06), (.18, .09), (.0, .10)], mat="painted_red", sides=16, rot=(90, 0, 0)); f.lathe([(.385, 0), (.385, .045), (.34, .06), (.34, 0)], mat="iron", sides=16, rot=(90, 0, 0)); f.lathe([(.11, 0), (.09, .06), (0, .09)], (0, 0, .08), "gold", 10, (90, 0, 0))
@piece
def ingots(f):
    f.box((.95, .1, .62), mat="planks", bevel=.02)
    for i in range(7): f.box((.34, .1, .15), (-.26 + (i % 3) * .26 if i < 6 else 0, .1 + .105 * (i // 3), (-.12 if i % 2 else .12) if i < 6 else 0), "steel" if i % 4 else "copper", (0, 90 if i < 6 else 0, 0), .02, taper=.84)


# ------------------------------------------------------------------ things that stand about

@piece
def barrel(f):
    f.lathe([(.27, 0), (.31, .16), (.335, .4), (.31, .66), (.27, .82), (.25, .82), (.25, .77)], mat="log", sides=14)
    for y, r in ((.08, .30), (.27, .335), (.52, .335), (.70, .305)): f.lathe([(r, 0), (r + .006, .025), (r, .05)], (0, y, 0), "iron", 14)
@piece
def barrel_water(f): f.put("barrel"); f.lathe([(.25, 0), (.25, .01)], (0, .72, 0), "water", 12)
@piece
def crate(f):
    f.box((.64, .60, .64), (0, .02, 0), "planks_dark", bevel=0)
    for s in (-1, 1):
        for x in (-.22, 0, .22): f.box((.20, .62, .035), (x, .02, s * .325), "planks", bevel=.01); f.box((.035, .62, .20), (s * .325, .02, x), "planks", bevel=.01)
        for y in (.0, .56): f.box((.72, .09, .05), (0, y, s * .35), "beam", bevel=.015); f.box((.05, .09, .72), (s * .35, y, 0), "beam", bevel=.015)
        for z in (-1, 1): f.box((.09, .66, .09), (s * .335, 0, z * .335), "beam", bevel=.02)
    for x in (-.22, 0, .22): f.box((.21, .035, .66), (x, .62, 0), "planks", bevel=.01)
@piece
def sack(f): f.blob((.27, .30, .24), (0, .24, 0), "hessian", 2, .10); f.lathe([(.12, 0), (.06, .06), (.13, .18)], (0, .48, 0), "hessian", 9, wobble=.12); f.lathe([(.075, 0), (.075, .035)], (0, .53, 0), "rope", 8)
@piece
def bucket(f): f.lathe([(.14, 0), (.19, .30), (.17, .30), (.165, .26)], mat="log", sides=11); f.lathe([(.155, 0), (.16, .035)], (0, .05, 0), "iron", 11); f.lathe([(.19, 0), (.195, .035)], (0, .23, 0), "iron", 11); f.lathe([(.165, 0), (.165, .01)], (0, .24, 0), "water", 10)
@piece
def firewood(f):
    for y in range(4):
        for i in range(7 - y): f.lathe([(.09, 0), (.095, .02), (.09, .62)], (-.57 + (i + y * .5) * .19, .09 + y * .165, -.31 + f.r.uniform(-.04, .04)), "log", 7, (90, 0, f.r.uniform(0, 50)), wobble=.06)
    for s in (-1, 1): f.beam((s * .72, 0, 0), (s * .72, .85, 0), .08, .08, "beam_dark")
@piece
def coal_heap(f):
    f.box((1.0, .34, .9), mat="planks_dark", bevel=.02)
    for i in range(26): a = f.r.uniform(0, 6.3); r = f.r.uniform(0, .4); f.rock(f.r.uniform(.09, .15), (math.cos(a) * r, .34 + .26 * (1 - r / .42), math.sin(a) * r), "coal", .8, 1)
@piece
def table(f):
    for i in range(3): f.box((1.6, .07, .245), (0, .66, -.25 + i * .25), "planks", bevel=.015, jitter=.004)
    for s in (-1, 1): f.beam((s * .62, 0, -.26), (s * .62, .66, -.2), .1, .1, "beam"); f.beam((s * .62, 0, .26), (s * .62, .66, .2), .1, .1, "beam"); f.box((.09, .09, .6), (s * .62, .3, 0), "beam", bevel=.02)
    f.box((1.2, .08, .08), (0, .3, 0), "beam", bevel=.02)
@piece
def bench(f):
    f.box((1.6, .07, .32), (0, .38, 0), "planks", bevel=.02)
    for s in (-1, 1): f.box((.09, .38, .28), (s * .6, 0, 0), "beam", bevel=.02)
@piece
def cart(f):
    f.box((1.5, .07, .95), (0, .52, 0), "planks", bevel=.015)
    for s in (-1, 1):
        f.box((1.5, .3, .05), (0, .58, s * .47), "planks", (s * 7, 0, 0), .015); f.beam((-.7, .52, s * .36), (-1.75, .3, s * .3), .07, .07, "beam")
        w = (.15, .42, s * .6); f.lathe([(.42, -.04), (.43, .04), (.35, .04), (.35, -.04), (.42, -.04)], w, "beam", 18, (90, 0, 0)); f.lathe([(.435, -.035), (.435, .035)], w, "iron", 18, (90, 0, 0)); f.lathe([(.09, -.07), (.09, .07)], w, "beam_dark", 8, (90, 0, 0))
        for i in range(4): a = i * math.pi / 4; f.beam((w[0] - math.cos(a) * .37, w[1] - math.sin(a) * .37, w[2]), (w[0] + math.cos(a) * .37, w[1] + math.sin(a) * .37, w[2]), .05, .04, "beam")
    f.box((.05, .3, .95), (.74, .58, 0), "planks", bevel=.015)
@piece
def lamp_post(f):
    f.box((.42, .22, .42), mat="trim", bevel=.04); f.beam((0, .2, 0), (0, 2.5, 0), .13, .13, "beam_dark"); f.beam((0, 2.32, 0), (.58, 2.42, 0), .09, .09, "beam_dark"); f.beam((0, 1.9, 0), (.36, 2.36, 0), .07, .07, "beam_dark"); f.put("lantern", (.5, 1.76, 0))
@piece
def lantern(f):
    f.lathe([(.13, 0), (.14, .03), (.11, .06)], mat="iron", sides=6); f.lathe([(.10, .06), (.115, .32)], mat="lampglass", sides=6, glow=1.0); f.lathe([(.16, .32), (.05, .45), (.03, .5), (.0, .52)], mat="iron", sides=6)
    for i in range(6): a = math.tau * (i + .0) / 6; f.beam((math.sin(a) * .115, .05, math.cos(a) * .115), (math.sin(a) * .13, .33, math.cos(a) * .13), .022, .022, "iron")
    f.beam((0, .5, 0), (0, .6, 0), .02, .02, "iron")
@piece
def sign_hammer(f):
    f.beam((0, 1.0, -.45), (0, 1.0, .42), .08, .08, "iron"); f.beam((0, .62, -.42), (0, .98, .05), .05, .05, "iron"); f.box((.08, .62, .7), (0, .28, .05), "planks", bevel=.03); f.box((.10, .1, .3), (0, .66, .05), "gold", bevel=.02); f.box((.10, .32, .07), (0, .36, .05), "gold", bevel=.015)
    for z in (-.18, .28): f.beam((0, .88, z), (0, 1.0, z), .025, .025, "iron")
@piece
def banner_pole(f): f.beam((0, 0, 0), (0, 3.1, 0), .09, .09, "beam_dark"); f.box((.3, .2, .3), mat="trim", bevel=.04); f.beam((-.05, 2.92, 0), (1.0, 2.92, 0), .06, .06, "beam_dark"); f.lathe([(.03, 0), (.08, .07), (.03, .13), (0, .3)], (0, 3.08, 0), "gold", 8); f.cloth(.86, 1.5, (.52, 2.88, .02), "banner", 2, .05)
@piece
def banner_wall(f): f.beam((-.42, .0, .1), (.42, .0, .1), .05, .05, "gold"); f.cloth(.74, 1.35, (0, -.02, .1), "banner", 2, .035)
@piece
def well(f):
    for y in range(3):
        for i in range(10): a = math.tau * (i + .5 * (y % 2)) / 10; f.box((.42, .24, .24), (math.sin(a) * .66, y * .245, math.cos(a) * .66), "ashlar", (0, math.degrees(a), 0), .035, .008)
    for i in range(10): a = math.tau * i / 10; f.box((.47, .1, .34), (math.sin(a) * .68, .735, math.cos(a) * .68), "trim", (0, math.degrees(a), 0), .03)
    f.lathe([(.55, 0), (.55, .01)], (0, .5, 0), "water", 14)
    for s in (-1, 1): f.beam((s * .72, .7, 0), (s * .72, 2.0, 0), .12, .12, "beam_dark")
    f.beam((-.8, 1.65, 0), (.8, 1.65, 0), .13, .13, "log"); f.put("bucket", (.1, .95, 0)); f.beam((.1, 1.2, 0), (.1, 1.65, 0), .025, .025, "rope")
    for s in (-1, 1):
        for i in range(4): f.box((2.0, .05, .30), (0, 2.42 - i * .15 - .03, s * (.10 + i * .19)), "shingle", (s * 37, 0, 0), .015)
@piece
def planter(f):
    f.box((1.0, .34, .42), mat="trim", bevel=.04); f.box((.86, .04, .3), (0, .33, 0), "mud", bevel=0)
@piece
def rock_a(f): f.rock(.6)
@piece
def rock_b(f): f.rock(.6, flat=.8); f.rock(.34, (.55, 0, .25)); f.rock(.22, (-.5, 0, .4))
@piece
def rock_c(f): f.rock(.6, flat=1.5); f.rock(.42, (.38, 0, .2), flat=1.0)
@piece
def tree_a(f): trunk(f, 2.0, .20); crown(f, [(0, 2.9, 0, 1.15), (.7, 2.45, .3, .8), (-.7, 2.5, -.1, .85), (.1, 2.4, .75, .8), (-.1, 3.6, -.1, .8)])
@piece
def tree_b(f): trunk(f, 2.6, .17); crown(f, [(0, 3.1, 0, .95), (.35, 3.8, .1, .8), (-.3, 4.4, 0, .62), (-.55, 2.8, .3, .7), (.6, 2.75, -.2, .65)])
@piece
def pine(f):
    trunk(f, 1.6, .17)
    for i in range(6): y = .8 + i * .62; r = 1.15 * (1 - i / 6.6); f.lathe([(r, 0), (r * .86, .10), (r * .30, .74), (0, .98)], (0, y, 0), "needles", 11, (f.r.uniform(-4, 4), i * 31, 0), 50, wobble=.13)
@piece
def bush(f): crown(f, [(0, .34, 0, .48), (.38, .26, .14, .36), (-.36, .24, .1, .38), (.04, .22, .38, .34)])
@piece
def flowers(f):
    for i in range(9):
        a, r = f.r.uniform(0, 6.3), f.r.uniform(.05, .34); p = (math.cos(a) * r, 0, math.sin(a) * r); h = f.r.uniform(.2, .36); f.beam(p, (p[0], h, p[2]), .014, .014, "leaf", 0); f.lathe([(.015, 0), (.065, .03), (.075, .05), (.0, .035)], (p[0], h, p[2]), "petal", 6)
    f.blob((.3, .08, .3), (0, .04, 0), "leaf", 1, .3)


def trunk(f, h, r):
    f.lathe([(r * 1.9, -.05), (r * 1.25, .16), (r, .5), (r * .85, h * .6), (r * .65, h)], mat="bark", sides=9, wobble=.09)
    for s, a in ((1, 25), (-1, 40), (1, -70)): f.beam((0, h * .72, 0), (s * .55 * math.cos(math.radians(a)), h * 1.12, .55 * math.sin(math.radians(a))), r * .7, r * .7, "bark")
def crown(f, balls):
    """Leaves as many small tilted blades on a few balls: ragged at the edge, whole in the middle."""
    import bmesh
    from mathutils import Vector
    for x, y, z, r in balls:
        f.blob((r * .8, r * .72, r * .8), (x, y, z), "leaf_deep", 2, .10, sway=.25)
        bm = bmesh.new(); n = int(120 * r * r) + 24
        for i in range(n):
            u = 1 - 1.75 * (i + .5) / n; a = i * 2.39996; k = math.sqrt(max(0, 1 - u * u)); d = Vector((k * math.cos(a), u, k * math.sin(a))); d = (d + Vector([f.r.gauss(0, .12) for _ in range(3)])).normalized()
            c = Vector((d.x * r, d.y * r * .9, d.z * r)) * f.r.uniform(.80, 1.0); t = d.cross(Vector((f.r.gauss(0, 1), f.r.gauss(0, 1), f.r.gauss(0, 1)))).normalized(); b = d.cross(t); s = f.r.uniform(.12, .2)
            q = [bm.verts.new(c + t * s), bm.verts.new(c + b * s * .62 + d * .05), bm.verts.new(c - t * s * .9 - d * .03), bm.verts.new(c - b * s * .62 + d * .05)]; bm.faces.new(q)
        bm.normal_update()
        for face in bm.faces:
            if face.normal.dot(face.calc_center_median()) < 0: face.normal_flip()
        f.add(bm, "leaf", (x, y, z), smooth=None, uvs=lambda p, _: (p.x, p.y), sway=lambda p: .6)


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    total = 0; report = []
    for i, name in enumerate(PIECES):
        if only and name not in only: continue
        f = Forge(name); PIECES[name](f); n = f.bake(rays=12 if name.startswith(("tree", "bush", "pine")) else 20); total += n; report.append(f"{name} {n}")
    print("PIECES", len(report), "triangles", total, "|", ", ".join(report))
    if not only:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "pieces.blend"), compress=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "../../assets/world/pieces.glb"), export_format="GLB", export_yup=True, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=False, export_animations=False)
