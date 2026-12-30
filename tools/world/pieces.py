"""Every modelled piece of the world. Makes assets/world/pieces.glb, and pieces.blend beside this file to look at.

    blender -b --factory-startup -P tools/world/pieces.py [-- name name ...]      names: only print these, for a quick look. "plain": the set with fewer corners

A material is the name of a preset in assets/world/surfaces. Pieces stand on y = 0 with their middle at x = 0, z = 0, front to +z.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import forge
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
def sign_inn(f):                             # hangs out from a wall behind it: a bed under a moon
    f.beam((0, 1.0, -.45), (0, 1.0, .42), .08, .08, "iron"); f.beam((0, .62, -.42), (0, .98, .05), .05, .05, "iron"); f.box((.08, .66, .78), (0, .24, .05), "planks", bevel=.03)
    for s in (-1, 1): f.box((.03, .09, .5), (s * .05, .38, .05), "gold", bevel=.008); f.box((.03, .2, .06), (s * .05, .34, -.2), "gold", bevel=.008); f.lathe([(.08, 0), (.08, .03)], (s * .04, .72, .16), "gold", 12, (0, 0, -90 * s))
    for z in (-.2, .3): f.beam((0, .88, z), (0, 1.0, z), .025, .025, "iron")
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


# ------------------------------------------------------------------ what each building is known by

def panel(f, w, h, at, mat, rot=(0, 0, 0), glow=0.0):
    """One whole picture (a rune, a row of books) facing +z, its middle at `at`."""
    import bmesh
    bm = bmesh.new(); bm.faces.new([bm.verts.new((x * w / 2, y * h / 2, 0)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    return f.add(bm, mat, at, rot, 0, uvs=lambda p, _: (min(.99, max(.01, p.x / w + .5)), min(.99, max(.01, .5 - p.y / h))), glow=glow)
def round_of(n, r, turn=.5):
    for i in range(n): a = math.tau * (i + turn) / n; yield math.sin(a) * r, math.cos(a) * r, math.degrees(a)
def wedges(f, n, r0, r1, h, y, mat, gap=.02, bevel=.03, turn=0.0):
    """A ring of cut stones, each following the curve."""
    import bmesh
    from mathutils import Vector
    for i in range(n):
        a, b = math.tau * (i + turn) / n + gap / r1, math.tau * (i + 1 + turn) / n - gap / r1; m = (a + b) / 2; k = f.r.uniform(-.012, .012)
        line = [(math.sin(q) * r, math.cos(q) * r) for q, r in ((a, r0), (a, r1), (m, r1), (b, r1), (b, r0), (m, r0))]
        bm = bmesh.new(); lo = [bm.verts.new((x, 0, z)) for x, z in line]; hi = [bm.verts.new((x, h + k, z)) for x, z in line]
        bm.faces.new(lo[::-1]); bm.faces.new(hi)
        for j in range(6): bm.faces.new([lo[j], lo[(j + 1) % 6], hi[(j + 1) % 6], hi[j]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); f.add(bm, mat, (0, y, 0), bevel=bevel)
@piece
def dais(f):                                 # 1 m across the radius: two steps of laid stone, 0.26 high
    f.lathe([(.985, 0), (.985, .10)], mat="mortar", sides=32); wedges(f, 18, .60, 1.0, .125, 0, "blocks", .008, .012)
    f.lathe([(.785, .1), (.785, .22)], mat="mortar", sides=32); wedges(f, 14, .60, .80, .13, .12, "trim", .008, .012, .5); f.lathe([(.605, .1), (.605, .235)], mat="stone_fine", sides=32)
@piece
def rune_stone(f):
    f.box((.62, .2, .56), mat="ancient", bevel=.05, jitter=.03); f.box((.50, 1.9, .40), (0, .12, 0), "ancient", (0, 0, 2), .07, .035, .72); f.box((.40, .22, .32), (.05, 1.9, 0), "ancient", (4, 12, 9), .06, .04, .6)
    panel(f, .30, .30, (0, .62, .225), "rune", (-3, 0, 2), 1.0); panel(f, .27, .27, (.01, 1.02, .206), "rune", (-3, 0, 2), 1.0); panel(f, .24, .24, (.02, 1.40, .188), "rune", (-3, 0, 2), 1.0)
@piece
def bed(f):
    for x in (-.5, .5):
        f.beam((x, 0, -.95), (x, .80, -.95), .10, .10, "beam_dark"); f.beam((x, 0, .95), (x, .50, .95), .10, .10, "beam_dark"); f.beam((x, .24, -.95), (x, .24, .95), .07, .14, "beam")
    f.box((1.0, .36, .06), (0, .34, -.95), "planks", bevel=.02); f.box((1.0, .16, .06), (0, .24, .95), "planks", bevel=.02)
    f.box((.94, .20, 1.84), (0, .22, 0), "linen", bevel=.07, seg=2, jitter=.012); f.box((1.03, .16, 1.24), (0, .33, .30), "canvas_red", bevel=.075, seg=2, jitter=.02); f.box((1.04, .05, .22), (0, .475, -.24), "linen", bevel=.022, jitter=.012); f.box((.64, .16, .36), (0, .40, -.68), "linen", (-8, 3, 0), .07, .015, seg=2)
@piece
def bunk(f):                                 # stands over a bed
    for x in (-.5, .5):
        for z in (-.95, .95): f.beam((x, 0, z), (x, 1.72, z), .10, .10, "beam_dark")
        f.beam((x, 1.18, -.95), (x, 1.18, .95), .07, .14, "beam")
    f.box((1.0, .05, 1.9), (0, 1.13, 0), "planks", bevel=.01); f.box((.94, .18, 1.84), (0, 1.18, 0), "linen", bevel=.07, seg=2); f.box((1.03, .16, 1.24), (0, 1.27, .30), "canvas_red", bevel=.075, seg=2, jitter=.02); f.box((.64, .15, .36), (0, 1.33, -.68), "linen", (-8, -4, 0), .07, seg=2)
    for i in range(4): f.beam((-.56, .30 + i * .28, .45), (-.56, .30 + i * .28, .90), .045, .045, "log")
@piece
def bedroll(f):
    f.box((.72, .07, 1.7), mat="hessian", bevel=.03, jitter=.02); f.box((.76, .10, 1.05), (0, .04, .26), "canvas", bevel=.045, jitter=.025, seg=2); f.lathe([(.12, -.3), (.15, -.2), (.15, .2), (.12, .3)], (0, .17, -.68), "linen", 10, (0, 0, 90))
@piece
def laundry(f):                              # 3 m of line between two posts
    for s in (-1, 1): f.beam((s * 1.5, 0, 0), (s * 1.5, 1.95, 0), .09, .09, "log"); f.beam((s * 1.5 - .25, 1.8, 0), (s * 1.5 + .25, 1.8, 0), .06, .06, "log")
    f.beam((-1.5, 1.8, 0), (0, 1.70, 0), .018, .018, "rope", 0, 0); f.beam((0, 1.70, 0), (1.5, 1.8, 0), .018, .018, "rope", 0, 0)
    for x, w, h, m in ((-1.05, .55, .75, "linen"), (-.42, .42, .55, "canvas_red"), (.12, .5, .85, "linen"), (.62, .3, .5, "tatter"), (1.08, .5, .65, "canvas")): f.cloth(w, h, (x, 1.76 - .06 * (1 - abs(x) / 1.5), 0), m, 1.5, .04, (5, 5), False)
@piece
def dummy(f):
    f.box((.62, .10, .14), mat="beam_dark", bevel=.02); f.box((.14, .10, .62), mat="beam_dark", bevel=.02); f.beam((0, 0, 0), (0, 1.62, 0), .10, .10, "beam"); f.beam((-.55, 1.12, 0), (.55, 1.12, 0), .085, .085, "log")
    f.lathe([(.16, 0), (.25, .10), (.27, .38), (.24, .62), (.12, .74)], (0, .56, 0), "hessian", 12, wobble=.05); f.lathe([(.265, 0), (.265, .05)], (0, .74, 0), "rope", 12); f.lathe([(.27, 0), (.265, .05)], (0, 1.0, 0), "rope", 12); f.lathe([(.05, 0), (.15, .08), (.165, .2), (.10, .31), (0, .34)], (0, 1.32, 0), "hessian", 11, wobble=.04)
    f.lathe([(.15, 0), (.15, .02)], (0, .92, .245), "painted_red", 14, (90, 0, 0)); f.lathe([(.09, 0), (.09, .03)], (0, .92, .245), "linen", 12, (90, 0, 0)); f.lathe([(.04, 0), (.04, .04)], (0, .92, .245), "painted_red", 10, (90, 0, 0))
    for s in (-1, 1): f.lathe([(.05, 0), (.10, .04), (.09, .12), (.03, .16)], (s * .45, 1.05, 0), "hay", 8, wobble=.1)
@piece
def dummy_armour(f): f.put("dummy"); f.lathe([(.29, 0), (.31, .12), (.30, .34), (.22, .5)], (0, .72, 0), "steel", 12); f.lathe([(.175, 0), (.19, .10), (.13, .24), (0, .30)], (0, 1.44, 0), "steel", 12); f.lathe([(.20, 0), (.20, .03)], (0, 1.44, 0), "iron", 12)
@piece
def target(f):
    for s in (-1, 1): f.beam((s * .42, 0, .25), (0, 1.6, -.1), .07, .07, "log")
    f.beam((0, 0, -.5), (0, 1.5, -.1), .07, .07, "log")
    for r, d, m in ((.50, .0, "hay"), (.46, .11, "linen"), (.34, .12, "painted_red"), (.22, .13, "linen"), (.10, .14, "painted_red")): f.lathe([(r, 0), (r, .10 if d == 0 else .012)], (0, .95, .06 + d), m, 20, (80, 0, 0))
@piece
def hay_bale(f):
    f.box((.95, .46, .55), mat="hay", bevel=.06, jitter=.03, seg=2)
    for x in (-.24, .24): f.box((.035, .475, .565), (x, -.004, 0), "rope", bevel=.01)
@piece
def fence(f):                                # 2 m, a post at the left end
    f.beam((-1, 0, 0), (-1, 1.02, 0), .15, .15, "log", .04); f.beam((-1.05, .78, .05), (1.05, .74, .05), .11, .07, "log"); f.beam((-1.05, .42, .05), (1.05, .46, .05), .11, .07, "log")
@piece
def palisade(f):                             # 2 m
    for i in range(6): x = -.83 + i * .333; h = f.r.uniform(1.75, 2.1); f.lathe([(.165, 0), (.16, h - .3), (.02, h)], (x, 0, f.r.uniform(-.02, .02)), "bark", 7, (0, i * 40, 0), 50, wobble=.05)
    for y in (.5, 1.35): f.beam((-1, y, -.17), (1, y, -.17), .10, .08, "log")
@piece
def hedge(f):                                # 2 m of clipped green
    import bmesh
    from mathutils import Vector
    f.box((1.98, 1.12, .62), mat="leaf_deep", bevel=.08, jitter=.03); bm = bmesh.new()
    for i in range(330):
        side = f.r.choice(((0, 0, 1), (0, 0, 1), (0, 1, 0), (0, 1, 0), (0, 0, -1), (1, 0, 0), (-1, 0, 0))); d = Vector(side); c = Vector((f.r.uniform(-1, 1), f.r.uniform(.04, 1.16), f.r.uniform(-.33, .33)))
        for a, big in enumerate((1.0, 0, .33)):
            if side[a]: c[a] = side[a] * big if a != 1 else 1.16
        d = (d + Vector([f.r.gauss(0, .3) for _ in range(3)])).normalized(); q = d.cross(Vector([f.r.gauss(0, 1) for _ in range(3)])).normalized(); b = d.cross(q); s = f.r.uniform(.07, .13)
        g = bm.faces.new([bm.verts.new(c + q * s), bm.verts.new(c + b * s * .6 + d * .03), bm.verts.new(c - q * s), bm.verts.new(c - b * s * .6 + d * .03)]); g.normal_update()
        if g.normal.dot(d) < 0: g.normal_flip()
    f.add(bm, "leaf", sway=lambda p: .25, uvs=lambda p, _: (p.x, p.y))
@piece
def stele(f):                                # a niche for one name: 1 m of the wall of the dead
    f.box((.98, .30, .62), mat="blocks", bevel=.035); f.box((.96, 1.75, .34), (0, .28, -.10), "castle", bevel=.03); f.box((.60, 1.02, .05), (0, .56, .075), "dark", bevel=0)
    for s in (-1, 1): f.box((.13, 1.12, .16), (s * .37, .50, .12), "trim", bevel=.025)
    f.box((.90, .16, .20), (0, 1.60, .12), "trim", bevel=.03); f.box((1.06, .15, .58), (0, 2.02, -.08), "trim", bevel=.035); f.box((.70, .09, .26), (0, .46, .16), "marble", bevel=.02); f.box((.30, .16, .06), (0, 1.75, .10), "gold", bevel=.02)
@piece
def candles(f):
    for x, z, h in ((0, 0, .22), (.09, .05, .14), (-.08, .06, .17), (.03, .12, .10)): f.lathe([(.034, 0), (.03, h), (.012, h + .005)], (x, 0, z), "linen", 7); f.lathe([(.006, 0), (.018, .025), (0, .08)], (x, h + .005, z), "flame", 6, glow=1)
    f.lathe([(.15, 0), (.17, .02), (.14, .02)], (0, -.005, .05), "bronze", 10)
@piece
def cauldron(f):
    f.lathe([(.20, 0), (.38, .12), (.44, .32), (.38, .52), (.43, .58), (.37, .58), (.35, .5)], (0, .28, 0), "iron", 16); f.lathe([(.36, 0), (.36, .01)], (0, .78, 0), "honey", 16)
    for x, z, _ in round_of(3, .33): f.beam((x, 0, z), (x * .85, .42, z * .85), .06, .06, "iron")
    for i in range(5): a = i * 1.26; f.beam((math.sin(a) * .34, .05, math.cos(a) * .34), (0, .12, 0), .09, .09, "log")
    f.lathe([(.16, 0), (.10, .12), (0, .2)], (0, .08, 0), "flame", 7, glow=1, wobble=.2)
@piece
def cook_hearth(f):
    courses(f, 1.9, .82, .85, "ashlar", .27, cap="trim"); f.box((.82, .46, .06), (0, .12, .44), "dark", bevel=0)
    for i in range(4): f.lathe([(.10, 0), (.07, .12), (0, .3)], (-.24 + i * .16, .16, .475), "flame", 6, (0, i * 50, 0), glow=1, wobble=.25)
    for x in (-.24, .10, .3): f.beam((x - .15, .15, .5), (x + .12, .2, .5), .08, .08, "log")
    f.lathe([(.18, 0), (.30, .08), (.32, .28), (.27, .36), (.30, .39), (.25, .39)], (-.45, .93, 0), "iron", 14); f.lathe([(.25, 0), (.25, .01)], (-.45, 1.27, 0), "honey", 12); f.lathe([(.2, 0), (.23, .05), (.21, .05), (.18, .02)], (.35, .94, .05), "bronze", 14); f.beam((.35, .97, .2), (.6, 1.0, .5), .03, .03, "shaft")
@piece
def meal(f):                                 # what stands on a laid table: 1 m
    for x, z, m in ((-.36, .14, "honey"), (.02, -.16, "leaf"), (.38, .12, "hay")): f.lathe([(.05, 0), (.13, .06), (.12, .06)], (x, 0, z), "clay", 10); f.lathe([(.11, 0), (.05, .04), (0, .05)], (x, .045, z), m, 9)
    f.box((.30, .10, .14), (-.05, 0, .16), "bread", (0, 24, 0), .045, seg=2); f.lathe([(.05, 0), (.06, .12), (.055, .12)], (.20, 0, -.18), "log", 8); f.lathe([(.05, 0), (.06, .12), (.055, .12)], (-.22, 0, -.14), "log", 8); f.lathe([(.08, 0), (.10, .10), (.05, .2), (.06, .26)], (-.44, 0, -.12), "clay", 10); f.put("candles", (.48, .01, -.14), 0, .8)
@piece
def shelf(f):                                # 1.6 wide, bottles and jars
    for x in (-.78, .78): f.box((.07, 1.75, .34), (x, 0, 0), "planks_dark", bevel=.015)
    f.box((1.6, 1.7, .04), (0, .02, -.16), "planks_dark", bevel=0)
    for y in (.12, .62, 1.12, 1.70):
        f.box((1.6, .055, .36), (0, y, 0), "planks", bevel=.012)
        if y < 1.6:
            x = -.66
            while x < .68:
                k = f.r.random(); m = f.r.choice(("crystal", "crystal_violet", "clay", "leaf", "honey", "painted_red")); r = f.r.uniform(.045, .085); h = f.r.uniform(.14, .32)
                f.lathe([(r * .9, 0), (r, h * .5), (r * .45, h * .72), (r * .4, h), (r * .55, h)] if k < .7 else [(r, 0), (r * 1.15, h * .4), (r * .9, h * .7), (r * .95, h * .75), (0, h * .8)], (x, y + .05, f.r.uniform(-.04, .06)), m, 8); x += r * 2 + f.r.uniform(.03, .1)
@piece
def bookcase(f):
    for x in (-.78, .78): f.box((.08, 1.85, .36), (x, 0, 0), "polished", bevel=.015)
    f.box((1.6, 1.8, .04), (0, .02, -.16), "planks_dark", bevel=0); f.box((1.76, .10, .44), (0, 1.84, 0), "polished", bevel=.025)
    for y in (.10, .54, .98, 1.42):
        f.box((1.5, .05, .32), (0, y, 0), "polished", bevel=.01); x = -.72
        while x < .68:
            w = f.r.uniform(.035, .075); h = f.r.uniform(.22, .34); f.box((w, h, .22), (x + w / 2, y + .045, .02), f.r.choice(("painted_red", "painted", "leather", "polished", "leaf_deep", "banner_blue_plain")), (0, 0, 0 if f.r.random() < .85 else 9), .008); x += w + .004 + (.12 if f.r.random() < .08 else 0)
@piece
def herbs(f):                                # 1.2 m of drying bundles, hung from y = 0
    f.beam((-.6, 0, 0), (.6, 0, 0), .05, .05, "log")
    for i in range(6): x = -.5 + i * .2; h = f.r.uniform(.25, .42); f.beam((x, -.1, 0), (x, 0, 0), .015, .015, "rope", 0); f.lathe([(.02, 0), (.05, -.06), (.10, -h), (0, -h - .04)][::-1], (x, -.08, 0), ("leaf", "honey", "leaf_gold", "painted_red", "leaf", "petal")[i], 7, wobble=.2)
@piece
def lumber(f):
    for r in range(3):
        for i in range(4 - r): f.box((1.7, .11, .26), (f.r.uniform(-.06, .06), r * .125, -.42 + i * .28 + r * .14), "planks", (0, f.r.uniform(-2, 2), 0), .012)
    for x in (-.6, .6): f.box((.09, .02, 1.15), (x, -.0, 0), "beam_dark", bevel=0)
@piece
def saw_bench(f):
    for x in (-.55, .55):
        for s in (-1, 1): f.beam((x, 0, s * .3), (x, .72, 0), .08, .08, "beam_dark")
    f.beam((-.95, .74, 0), (.95, .74, 0), .22, .22, "bark"); f.box((.03, .16, .62), (.30, .84, .12), "steel", (0, 0, 4), .008); f.box((.05, .14, .10), (.30, .90, .48), "polished", bevel=.02)
    for i in range(14): f.box((.07, .012, .04), (f.r.uniform(-.2, .8), 0, f.r.uniform(-.4, .5)), "hay", (0, f.r.uniform(0, 90), 0), 0)
@piece
def alembic(f):
    f.box((1.5, .08, .66), (0, .72, 0), "polished", bevel=.02)
    for x in (-.65, .65):
        for z in (-.25, .25): f.beam((x, 0, z), (x, .72, z), .08, .08, "beam_dark")
    f.lathe([(.06, 0), (.15, .08), (.15, .18), (.05, .30), (.045, .46), (.07, .48)], (-.42, .84, 0), "crystal", 12); f.beam((-.42, 1.26, 0), (.02, 1.12, .03), .035, .035, "copper"); f.lathe([(.05, 0), (.11, .06), (.10, .14), (.03, .22), (.03, .3)], (.06, .80, .03), "crystal_violet", 11)
    f.lathe([(.09, 0), (.10, .03), (.04, .05), (.03, .06)], (-.42, .8, 0), "bronze", 10); f.lathe([(.12, 0), (.15, .10), (.13, .10)], (.42, .8, -.1), "stone_fine", 12); f.beam((.42, .84, -.1), (.53, 1.05, -.05), .035, .035, "trim"); f.box((.24, .05, .3), (.44, .8, .18), "leather", (0, 20, 0), .01); f.lathe([(.04, 0), (.05, .12), (.02, .17), (.025, .21)], (.24, .8, .2), "honey", 8)
@piece
def altar(f):
    wedges(f, 10, .30, .78, .20, 0, "trim", .008, .02); f.lathe([(.32, .0), (.32, .19)], mat="stone_fine", sides=20); f.lathe([(.52, 0), (.44, .08), (.30, .18), (.28, .52), (.42, .68), (.58, .74), (.58, .84), (.50, .84)], (0, .18, 0), "marble", 16)
    f.lathe([(.505, 0), (.515, .045), (.47, .045)], (0, 1.0, 0), "gold", 20); f.lathe([(.46, 0), (.46, .02)], (0, 1.005, 0), "crystal", 20, glow=.4)
    for x, z, a in round_of(8, .40): f.box((.10, .30, .05), (x * .82, .36, z * .82), "gold", (0, a, 0), .015)
@piece
def obelisk(f):
    f.box((.50, .16, .50), mat="trim", bevel=.035); f.box((.40, .10, .40), (0, .15, 0), "gold", bevel=.025); f.box((.34, 1.25, .34), (0, .24, 0), "marble", bevel=.03, taper=.74); f.box((.30, .08, .30), (0, 1.48, 0), "gold", bevel=.02); panel(f, .20, .20, (0, .75, .158), "rune", (-2, 0, 0), 1.0); panel(f, .18, .18, (0, 1.12, .148), "rune", (-2, 0, 0), 1.0)
@piece
def shard(f):                                # a floating stone, its middle at y = 0
    f.lathe([(0, -.26), (.13, -.02), (.10, .10), (0, .30)], mat="crystal", sides=6, smooth=None, glow=.8, wobble=.12)
@piece
def shard_cluster(f):
    for x, z, h, a, b in ((0, 0, 1.5, 0, 4), (.3, .1, 1.0, 14, -18), (-.28, .14, .9, 10, 22), (.05, .32, .7, 26, 0), (-.1, -.28, 1.1, -14, 6)): f.lathe([(.12 + h * .06, 0), (.13 + h * .07, h * .6), (0, h)], (x, -.05, z), "crystal", 6, (a, 0, b), None, .25, .1)
    f.rock(.42, mat="rock", flat=.5)
@piece
def seal_pillar(f):
    f.box((.62, .22, .62), mat="castle", bevel=.045); f.box((.46, 1.9, .46), (0, .2, 0), "iron", bevel=.05, taper=.82)
    for y in (.45, 1.15, 1.8): f.box((.50, .11, .50), (0, y, 0), "bronze", bevel=.025)
    f.box((.13, .52, .05), (0, .60, .20), "rune_violet_plain", bevel=0, glow=1); f.box((.12, .46, .05), (0, 1.29, .185), "rune_violet_plain", bevel=0, glow=1); f.lathe([(.20, 0), (.24, .06), (.1, .1)], (0, 2.08, 0), "iron", 8); f.lathe([(.07, 0), (.14, .16), (0, .46)], (0, 2.14, 0), "crystal_violet", 6, smooth=None, glow=.8)
@piece
def vault_door(f):                           # 2.6 wide, 2.7 high, sealed
    f.box((2.9, 2.75, .50), (0, 0, -.12), "castle", bevel=.05); f.lathe([(1.22, 0), (1.22, .14), (1.08, .18), (1.08, .10)], (0, 1.36, .10), "iron", 32, (90, 0, 0)); f.lathe([(1.06, 0), (1.06, .10), (.98, .13), (0, .13)], (0, 1.36, .10), "iron", 32, (90, 0, 0)); f.lathe([(.42, 0), (.42, .08), (.36, .10), (0, .10)], (0, 1.36, .22), "bronze", 24, (90, 0, 0)); panel(f, .62, .62, (0, 1.36, .335), "rune_violet", glow=1.0)
    for x, y, a in round_of(8, .74, 0): f.box((.18, .46, .10), (x, 1.36 + y - .23, .24), "bronze", (0, 0, 0), .025); f.lathe([(.05, 0), (.04, .05)], (x, 1.36 + y, .33), "iron", 8, (90, 0, 0))
    for x, y, a in round_of(16, 1.15, 0): f.lathe([(.05, 0), (.045, .04), (0, .055)], (x, 1.36 + y, .27), "bronze", 8, (90, 0, 0))
@piece
def blast_door(f):                           # 3.4 wide, 3.2 high
    for s in (-1, 1):
        f.box((.55, 3.0, .72), (s * 1.42, 0, 0), "castle", bevel=.06, taper=.94); f.box((.66, .3, .84), (s * 1.42, 0, 0), "trim", bevel=.05); f.box((1.10, 2.36, .20), (s * .565, .08, .05), "iron", bevel=.03)
        for y in (.34, 1.02, 1.70): f.box((1.02, .16, .10), (s * .565, y, .17), "bronze", bevel=.03); [f.lathe([(.045, 0), (.04, .04), (0, .055)], (s * (.18 + .39 * i), y + .08, .22), "gold", 8, (90, 0, 0)) for i in range(3)]
        f.box((.10, .55, .12), (s * .16, 1.22, .22), "gold", bevel=.03); f.lathe([(.17, 0), (.19, .05), (.14, .08)], (s * 1.42, 2.98, .1), "iron", 10); f.lathe([(.12, 0), (.145, .14), (.09, .28), (0, .33)], (s * 1.42, 3.05, .1), "signal", 10, glow=1.0); [f.beam((s * 1.42 + x * .16, 3.03, .1 + z * .16), (s * 1.42 + x * .10, 3.42, .1 + z * .10), .025, .025, "iron") for x, z in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    f.box((3.4, .55, .80), (0, 2.46, 0), "castle", bevel=.06); f.box((3.55, .16, .94), (0, 3.0, 0), "trim", bevel=.04); f.lathe([(.32, 0), (.32, .06), (.26, .09), (0, .09)], (0, 2.74, .38), "gold", 20, (90, 0, 0)); panel(f, .40, .40, (0, 2.74, .48), "rune_red", glow=1.0); f.box((2.4, .09, .8), (0, 0, .25), "trim", bevel=.03)
@piece
def seat_tier(f):                            # 2 m of stone bench with a wooden seat
    f.box((1.98, .36, .56), mat="blocks", bevel=.035); f.box((1.94, .06, .44), (0, .36, .02), "polished", bevel=.02)
@piece
def ring_post(f): f.box((.34, .20, .34), mat="trim", bevel=.035); f.box((.22, .72, .22), (0, .18, 0), "polished", bevel=.035); f.lathe([(.15, 0), (.17, .05), (.12, .12), (0, .2)], (0, .88, 0), "gold", 10)
@piece
def map_table(f):
    f.box((2.1, .10, 1.3), (0, .66, 0), "polished", bevel=.03); f.box((1.96, .10, 1.16), (0, .57, 0), "planks_dark", bevel=.02)
    for x in (-.85, .85):
        for z in (-.45, .45): f.lathe([(.10, 0), (.06, .12), (.09, .3), (.06, .45), (.09, .58)], (x, 0, z), "polished", 10)
    f.box((1.75, .012, 1.02), (0, .76, 0), "parchment", (0, 2, 0), 0)
    for x, z, h in ((-.5, -.2, .10), (-.35, -.12, .15), (-.42, -.32, .07), (.42, .18, .08), (.55, .10, .12)): f.lathe([(.12, 0), (.05, h * .7), (0, h)], (x, .77, z), "moss_wall", 7, wobble=.2)
    f.box((.9, .006, .06), (0, .772, .15), "water", (0, 30, 0), 0)
    for x, z, m in ((-.7, .2, "banner_blue_plain"), (-.5, .32, "banner_blue_plain"), (-.3, .2, "banner_blue_plain"), (.3, -.2, "painted_red"), (.55, -.3, "painted_red"), (.68, -.1, "painted_red")): f.lathe([(.05, 0), (.025, .06), (.035, .14), (0, .2)], (x, .77, z), m, 8)
    f.put("candles", (.86, .765, .44)); f.lathe([(.035, -.25), (.035, .25)], (-.7, .80, -.42), "parchment", 8, (0, 0, 90))
@piece
def telescope(f):
    for x, z, _ in round_of(3, .36): f.beam((x, 0, z), (0, 1.0, 0), .055, .055, "polished")
    f.lathe([(.05, -.35), (.055, .0), (.075, .02), (.075, .4), (.09, .42), (.09, .5)], (0, 1.08, 0), "bronze", 12, (58, 0, 0))
@piece
def stool(f): f.lathe([(.19, 0), (.20, .05), (.0, .055)], (0, .40, 0), "polished", 12); [f.beam((x * 1.1, 0, z * 1.1), (x * .6, .42, z * .6), .05, .05, "beam_dark") for x, z, _ in round_of(3, .17)]
@piece
def armchair(f):
    f.box((.80, .22, .74), (0, .16, 0), "beam_dark", bevel=.03); f.box((.62, .16, .60), (0, .36, .05), "canvas_red", bevel=.06, seg=2); f.box((.78, .74, .16), (0, .34, -.32), "canvas_red", (-8, 0, 0), .07, seg=2)
    for s in (-1, 1): f.box((.13, .40, .70), (s * .37, .22, 0), "polished", bevel=.045, seg=2)
@piece
def rug(f):                                  # 1 m square, for scaling
    f.box((1.0, .018, 1.0), mat="rug", bevel=0); f.box((.9, .02, .9), (0, .001, 0), "banner_blue_plain", bevel=0); f.box((.84, .022, .84), (0, .002, 0), "rug", bevel=0)
@piece
def gift(f):
    f.box((.34, .30, .34), mat="painted_red", bevel=.015); f.box((.37, .07, .37), (0, .27, 0), "painted_red", bevel=.015); f.box((.07, .345, .375), (0, 0, 0), "gold", bevel=0); f.box((.375, .345, .07), (0, 0, 0), "gold", bevel=0)
    for s in (-1, 1): f.lathe([(.02, 0), (.055, .05), (.045, .11), (0, .14)], (0, .34, 0), "gold", 8, (0, 0, s * 58))
@piece
def horse_statue(f):
    f.box((1.0, .16, .62), mat="trim", bevel=.035); f.box((.84, .34, .46), (0, .15, 0), "marble", bevel=.03); f.box((.92, .08, .54), (0, .48, 0), "trim", bevel=.025); m = "gold"
    f.lathe([(.03, -.36), (.13, -.30), (.16, -.08), (.145, .14), (.16, .30), (.05, .37)], (0, .98, 0), m, 12, (0, 0, -90)); f.beam((.27, 1.02, 0), (.46, 1.40, 0), .17, .13, m, .05); f.beam((.42, 1.40, 0), (.66, 1.28, 0), .13, .11, m, .04); f.beam((.28, 1.16, 0), (.40, 1.47, 0), .06, .05, "bronze", .015)
    for x, z, k in ((.26, .08, .0), (-.28, .08, -.04), (-.28, -.08, .06)): f.beam((x, .92, z), (x + k, .56, z), .075, .075, m, .025)
    f.beam((.28, .92, -.08), (.46, .80, -.08), .075, .075, m, .025); f.beam((.46, .80, -.08), (.40, .64, -.08), .06, .06, m, .02); f.beam((-.36, 1.04, 0), (-.54, .72, 0), .07, .06, "bronze", .025)
@piece
def flower_pot(f):
    f.lathe([(.15, 0), (.22, .12), (.24, .30), (.27, .33), (.27, .38), (.22, .38), (.21, .32)], mat="clay", sides=14); f.lathe([(.22, 0), (.22, .01)], (0, .33, 0), "mud", 12); f.put("flowers", (0, .30, 0), 0, 1.0)
@piece
def gazebo_roof(f):                          # over a ring of six posts of 1.55 m, eaves at y = 0
    for i in range(6):
        a = math.tau * i / 6; b = math.tau * (i + 1) / 6; m = (a + b) / 2
        for r in range(6):
            r0, r1 = 1.95 * (1 - r / 6), 1.95 * (1 - (r + 1.25) / 6); y0, y1 = r * .2, (r + 1.25) * .2 - .02; r1 = max(r1, .05); import bmesh
            bm = bmesh.new(); k = .035; q = [(math.sin(a) * r0, y0, math.cos(a) * r0), (math.sin(b) * r0, y0, math.cos(b) * r0), (math.sin(b) * r1, y1, math.cos(b) * r1), (math.sin(a) * r1, y1, math.cos(a) * r1)]
            v = [bm.verts.new((x, y + k + .02 * (5 - r) / 5, z)) for x, y, z in q] + [bm.verts.new((x, y - .01, z)) for x, y, z in q]
            for s in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): bm.faces.new([v[j] for j in s])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces); f.add(bm, "slate", bevel=.012)
        f.beam((math.sin(a) * 1.98, .02, math.cos(a) * 1.98), (0, 1.27, 0), .09, .09, "gold"); f.beam((math.sin(a) * 1.72, -.02, math.cos(a) * 1.72), (math.sin(b) * 1.72, -.02, math.cos(b) * 1.72), .13, .15, "marble")
    f.lathe([(.12, 0), (.15, .08), (.06, .16), (.11, .26), (0, .55)], (0, 1.2, 0), "gold", 12)
@piece
def cone_roof(f):                            # 1 m eaves radius, 1.3 high
    for r in range(8):
        a, b = 1 - r / 8, max(.0, 1 - (r + 1.2) / 8); f.lathe([(a, r * .16), (a, r * .16 + .035), (b, (r + 1.2) * .16)], mat="slate", sides=18, rot=(0, r * 11, 0), wobble=.012)
    f.lathe([(.06, 0), (.08, .05), (.03, .12), (0, .32)], (0, 1.24, 0), "gold", 8)
@piece
def round_wall(f):                           # 1 m radius, 2 m high
    f.lathe([(.95, 0), (.95, 2.0)], mat="mortar", sides=20)
    for y in range(5): wedges(f, 11, .9, 1.0 + f.r.uniform(-.01, .01), .38, y * .40, "ashlar", .010, 0, .5 * (y % 2))
@piece
def tent(f):                                 # 2.6 wide, 2.8 deep, 1.9 high, open to +z
    import bmesh
    for s in (-1, 1):
        bm = bmesh.new(); n, m = 6, 6; g = [[bm.verts.new((s * 1.3 * (i / n) + 0, 1.9 * (1 - i / n) - .17 * math.sin(math.pi * i / n) * (.6 + .4 * math.sin(math.pi * j / m)) , -1.4 + 2.8 * j / m)) for i in range(n + 1)] for j in range(m + 1)]
        for j in range(m):
            for i in range(n): q = [g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]]; bm.faces.new(q if s > 0 else q[::-1])
        f.add(bm, "canvas", smooth=80, uvs=lambda p, _: (p.z, p.y * 1.2), sway=lambda p: .12 * (1 - abs(p.y - .95)))
        f.beam((s * 1.3, .02, -1.4), (s * 1.3, .02, 1.4), .05, .05, "log"); f.beam((s * 1.3, 0, 1.4), (s * 1.75, 0, 1.9), .02, .02, "rope"); f.box((.06, .22, .06), (s * 1.75, 0, 1.9), "log", (0, 0, s * 20), .01); f.beam((s * 1.34, -.02, 1.38), (0, 2.02, 1.38), .06, .06, "log"); f.cloth(.55, 1.5, (s * .62, 1.05, 1.36), "canvas", 1.5, .05, (4, 6), False, .3, (0, 0, 0))
    f.beam((0, 1.92, -1.5), (0, 1.92, 1.5), .07, .07, "log"); f.beam((0, 0, -1.38), (0, 1.9, -1.38), .07, .07, "log"); bm = bmesh.new(); bm.faces.new([bm.verts.new(p) for p in ((1.3, 0, -1.38), (-1.3, 0, -1.38), (0, 1.88, -1.38))]); f.add(bm, "canvas", uvs=lambda p, _: (p.x, p.y))
@piece
def stakes(f):                               # one corner of a plot that waits: a peg, a rope to the next one 2 m on
    f.beam((-1, 0, 0), (-1.02, .62, 0), .07, .07, "log"); f.lathe([(.055, 0), (.055, .06)], (-1.01, .46, 0), "painted_red", 6); f.beam((-1.02, .52, 0), (0, .44, 0), .018, .018, "rope", 0, 0); f.beam((0, .44, 0), (.98, .52, 0), .018, .018, "rope", 0, 0); f.box((.10, .13, .01), (0, .30, 0), "canvas_red", bevel=0)
@piece
def block_pile(f):
    for y in range(3):
        for i in range(3 - y): f.box((.52, .26, .36), (-.56 + i * .56 + y * .28, y * .265, f.r.uniform(-.04, .04)), "ashlar", (0, f.r.uniform(-5, 5), 0), .03, .012)
    f.box((.5, .25, .34), (.15, 0, .52), "ashlar", (0, 38, 0), .03, .012)
@piece
def notice(f):
    for x in (-.42, .42): f.beam((x, 0, 0), (x, 1.35, 0), .08, .08, "log")
    f.box((1.0, .62, .06), (0, .62, .03), "planks", bevel=.015); f.box((.42, .46, .012), (-.12, .70, .066), "parchment", (0, 0, 3), 0); f.box((.24, .30, .012), (.28, .78, .066), "parchment", (0, 0, -5), 0); f.box((1.2, .06, .34), (0, 1.34, .02), "shingle", (14, 0, 0), .015)
@piece
def brazier(f):
    f.lathe([(.28, 0), (.30, .06), (.14, .12), (.10, .34), (.13, .46)], mat="trim", sides=12); f.lathe([(.12, 0), (.32, .12), (.40, .26), (.42, .30), (.36, .30), (.30, .2)], (0, .44, 0), "iron", 14)
    for x, z, a in round_of(8, .39): f.lathe([(.035, 0), (.0, .15)], (x, .72, z), "iron", 5)
    f.blob((.30, .10, .30), (0, .68, 0), "ember", 2, .25)
    for x, z, h in ((0, 0, .62), (.12, .06, .42), (-.12, .05, .46), (.02, -.13, .4)): f.lathe([(.05, 0), (.12, h * .22), (.07, h * .6), (0, h)], (x, .68, z), "flame", 7, (0, 0, x * -50), 80, 1, .15)
@piece
def torch(f): f.beam((0, 0, 0), (0, 1.32, 0), .08, .08, "beam_dark"); f.lathe([(.05, 0), (.12, .10), (.13, .2), (.10, .2)], (0, 1.24, 0), "iron", 8); f.lathe([(.05, 0), (.09, .08), (.05, .22), (0, .36)], (0, 1.4, 0), "flame", 7, (0, 0, 4), 80, 1, .12)
@piece
def campfire(f):
    for x, z, a in round_of(9, .60): f.rock(.17, (x, 0, z), "rock", .8, 1)
    for i in range(4): a = i * .8; f.beam((math.sin(a) * .5, .06, math.cos(a) * .5), (-math.sin(a) * .1, .3, -math.cos(a) * .1), .12, .12, "bark")
    f.blob((.32, .06, .32), (0, .03, 0), "ember", 1, .3)
    for x, z, h in ((0, 0, .85), (.14, .08, .55), (-.15, .04, .6), (.03, -.15, .5)): f.lathe([(.06, 0), (.15, h * .22), (.08, h * .6), (0, h)], (x, .08, z), "flame", 7, (0, 0, x * -40), 80, 1, .15)
@piece
def fountain(f):
    wedges(f, 16, 1.55, 2.0, .52, 0, "blocks", .010, .035); f.lathe([(1.6, 0), (1.6, .02)], (0, .36, 0), "water", 28); wedges(f, 16, 1.50, 2.06, .10, .52, "trim", .010, .03, .5); f.lathe([(.42, 0), (.36, .1), (.20, .22), (.18, .9), (.30, 1.02), (.75, 1.14), (.80, 1.22), (.70, 1.20)], mat="marble", sides=20); f.lathe([(.70, 0), (.70, .01)], (0, 1.17, 0), "water", 20); f.lathe([(.14, 0), (.10, .3), (.18, .42), (.26, .48), (.2, .47)], (0, 1.15, 0), "marble", 14); f.lathe([(.06, 0), (.03, .3), (0, .42)], (0, 1.55, 0), "water", 8)
@piece
def figure(f):                               # somebody in a long coat with their head bowed, 1 m from heel to crown
    m = "marble"; f.box((.46, .08, .46), mat="trim", bevel=.02); f.box((.38, .10, .38), (0, .07, 0), "blocks", bevel=.015); f.lathe([(.165, 0), (.15, .08), (.115, .24), (.09, .40), (.12, .50), (.125, .56), (.07, .62)], (0, .16, 0), m, 14, wobble=.03); f.lathe([(.05, 0), (.075, .05), (.08, .11), (.055, .16), (0, .18)], (0, .78, .03), m, 12); f.lathe([(.105, 0), (.10, .06), (.06, .16), (0, .2)], (0, .775, .005), m, 12)
    for s in (-1, 1): f.beam((s * .125, .70, 0), (s * .14, .50, .06), .055, .055, m); f.beam((s * .14, .50, .06), (s * .02, .47, .14), .05, .05, m)
    f.box((.028, .42, .012), (0, .18, .16), "steel", bevel=.004); f.box((.12, .02, .02), (0, .52, .16), "gold", bevel=.004)
@piece
def bell(f): f.lathe([(.50, 0), (.47, .05), (.36, .22), (.30, .52), (.22, .68), (.08, .74), (0, .75)], mat="bronze", sides=20); f.lathe([(.07, 0), (.09, .05), (0, .12)], (0, -.08, 0), "iron", 8); f.beam((0, .7, 0), (0, .95, 0), .07, .07, "iron")
@piece
def balcony(f):                              # 2 m, hung at the height of its floor
    f.box((2.0, .12, .72), mat="trim", bevel=.03)
    for x in (-.75, .75): f.box((.16, .34, .52), (x, -.32, -.08), "blocks", (18, 0, 0), .035)
    for i in range(7): f.lathe([(.05, 0), (.035, .08), (.06, .22), (.035, .36), (.05, .42)], (-.9 + i * .3, .12, .28), "marble", 8)
    f.box((2.04, .09, .16), (0, .54, .28), "trim", bevel=.025)
@piece
def sconce(f): f.box((.10, .22, .05), (0, -.1, .02), "iron", bevel=.015); f.beam((0, 0, .02), (0, .02, .2), .035, .035, "iron"); f.put("lantern", (0, -.34, .22), 0, .85)
@piece
def bridge(f):                               # 1 m of deck, 1 m wide for scaling across, planks across
    for i in range(3): f.box((1.0, .09, .30), (f.r.uniform(-.01, .01), -.09, -.333 + i * .333), "planks", (0, f.r.uniform(-.8, .8), f.r.uniform(-.4, .4)), .015, .006)
@piece
def rope_rail(f): f.beam((0, -.35, -.5), (0, .92, -.5), .13, .13, "log", .035); f.beam((0, .80, -.5), (0, .70, 0), .05, .05, "rope", .015); f.beam((0, .70, 0), (0, .80, .5), .05, .05, "rope", .015); f.beam((0, .42, -.5), (0, .34, 0), .035, .035, "rope", .01); f.beam((0, .34, 0), (0, .42, .5), .035, .035, "rope", .01)


# ------------------------------------------------------------------ what grows, and what the land is made of

def soften(f, at=None, keep=.35):
    """Leaves take the light as the crown they belong to does, and not each on its own: normals away from `at`, or straight up."""
    from mathutils import Vector
    f.solids[-1] = [(co, [((n * keep + ((p - Vector(at)).normalized() if at else Vector((0, 1, 0))) * (1 - keep)).normalized()) for p, n in zip(co, ns)], *rest) for co, ns, *rest in f.solids[-1]]
def blades(f, n, r, h, mat, w=.035, lean=.35, sway=1.0):
    import bmesh
    bm = bmesh.new()
    for i in range(n):
        a, k = f.r.uniform(0, 6.283), r * math.sqrt(f.r.random()); x, z = math.sin(a) * k, math.cos(a) * k; t = f.r.uniform(.6, 1) * h; b = f.r.uniform(0, 6.283); dx, dz = math.sin(b) * w, math.cos(b) * w; lx, lz = f.r.gauss(0, lean) * t, f.r.gauss(0, lean) * t
        p = [bm.verts.new((x - dx, 0, z - dz)), bm.verts.new((x + dx, 0, z + dz)), bm.verts.new((x + dx * .7 + lx * .4, t * .6, z + dz * .7 + lz * .4)), bm.verts.new((x + lx, t, z + lz)), bm.verts.new((x - dx * .7 + lx * .4, t * .6, z - dz * .7 + lz * .4))]; bm.faces.new(p)
    f.add(bm, mat, uvs=lambda p, _: (p.x, p.y), sway=lambda p: sway * p.y / h); soften(f, None, .1); return f
@piece
def grass_tuft(f): blades(f, 14, .30, .36, "grass_blade", .04, .4)
@piece
def fern(f): blades(f, 9, .10, .55, "leaf", .06, .75, .8)
@piece
def reeds(f):
    blades(f, 26, .42, 1.25, "leaf", .03, .16)
    for i in range(6): a = i * 1.1; x, z = math.sin(a) * .3, math.cos(a) * .3; h = f.r.uniform(1.0, 1.4); f.beam((x, 0, z), (x + .04, h, z), .018, .018, "hay", 0); f.lathe([(.02, 0), (.045, .04), (.04, .2), (0, .26)], (x + .04, h - .05, z), "leather", 7)
@piece
def sheaf(f): f.lathe([(.24, 0), (.13, .42), (.10, .52), (.28, .95), (.0, 1.0)], mat="hay", sides=12, wobble=.10); f.lathe([(.135, 0), (.135, .06)], (0, .46, 0), "rope", 10); blades(f, 26, .22, 1.18, "hay", .02, .12)
@piece
def tree_bare(f):
    f.lathe([(.36, -.05), (.24, .2), (.17, 1.0), (.13, 1.9)], mat="bark", sides=8, wobble=.12)
    def limb(p, d, l, w, n):
        q = [p[i] + d[i] * l for i in range(3)]; f.beam(p, q, w, w, "bark", 0, .02)
        if n: 
            for k in range(2 if n < 3 else 3): e = [d[0] + f.r.gauss(0, .55), d[1] + f.r.uniform(-.25, .35), d[2] + f.r.gauss(0, .55)]; m = math.sqrt(sum(c * c for c in e)); limb(q, [c / m for c in e], l * .72, w * .62, n - 1)
    for i in range(4): a = i * 1.57 + .4; limb((0, 1.3 + i * .18, 0), (math.sin(a) * .7, .72, math.cos(a) * .7), .75, .11, 3)
@piece
def cypress(f):
    trunk(f, .5, .11); import bmesh
    from mathutils import Vector
    f.lathe([(.18, 0), (.42, .5), (.44, 1.3), (.30, 2.4), (0, 3.5)], (0, .3, 0), "leaf_deep", 10, wobble=.08, smooth=70); bm = bmesh.new()
    for i in range(240):
        y = 3.55 * (i + .5) / 240; k = .5 * math.sin(min(1, y / 1.0) * 1.57) * (1 - max(0, y - .9) / 2.75) + .03; a = i * 2.39996; d = Vector((math.sin(a), .25, math.cos(a))); c = Vector((d.x * k, y + .3, d.z * k)); t = Vector((0, 1, 0)) + d * .15; b = d.cross(t).normalized(); s = f.r.uniform(.09, .15); g = bm.faces.new([bm.verts.new(c - b * s * .5), bm.verts.new(c + d * .05 + t * s * 1.5), bm.verts.new(c + b * s * .5), bm.verts.new(c - t * s)]); g.normal_update()
        if g.normal.dot(d) < 0: g.normal_flip()
    f.add(bm, "leaf", uvs=lambda p, _: (p.x, p.y), sway=lambda p: .2 + p.y * .12)
@piece
def palm(f):
    import bmesh
    for i in range(7): f.lathe([(.17 - i * .010, 0), (.13 - i * .010, .42)], (.018 * i * i, i * .40, 0), "bark", 9, (0, 0, -i * 1.6), wobble=.04)
    for i in range(10):
        a = math.tau * i / 10 + f.r.uniform(-.15, .15); bm = bmesh.new(); L = f.r.uniform(1.35, 1.7); up = .55 if i % 2 else .25; row = []
        for j in range(8): t = j / 7; row.append((t * L, up * math.sin(t * 2.2) - .75 * t * t, .26 * math.sin(min(1, t * 1.4 + .12) * math.pi) ** .7 + .01))
        for (x0, y0, w0), (x1, y1, w1) in zip(row, row[1:]):
            for s in (-1, 1): bm.faces.new([bm.verts.new(p) for p in ((x0, y0, 0), (x1, y1, 0), (x1 + .10, y1 - .10, s * w1), (x0 + .10, y0 - .10, s * w0))][::s])
        f.add(bm, "leaf", (.65, 2.86, 0), (0, math.degrees(a), 0), uvs=lambda p, _: (p.x, p.z), sway=lambda p: .5 * p.x)
    for i in range(3): f.blob((.10, .11, .10), (.65 + math.sin(i * 2.1) * .16, 2.76, math.cos(i * 2.1) * .16), "leather", 1, .05)
@piece
def cactus(f):
    def arm(rows, at, rot=(0, 0, 0)): f.lathe(rows, at, "cactus", 12, rot, 25)
    arm([(.17, 0), (.21, .3), (.20, 1.5), (.14, 1.72), (0, 1.8)], (0, 0, 0)); arm([(.10, 0), (.10, .34)], (.12, .70, 0), (0, 0, -80)); arm([(.10, 0), (.125, .1), (.12, .62), (0, .76)], (.50, .72, 0)); arm([(.09, 0), (.09, .3)], (-.12, 1.0, 0), (0, 0, 80)); arm([(.09, 0), (.115, .1), (.10, .42), (0, .55)], (-.45, 1.02, 0)); f.lathe([(.02, 0), (.09, .06), (.05, .05)], (0, 1.78, 0), "petal", 8)
@piece
def mushroom(f): f.lathe([(.20, 0), (.14, .2), (.12, .9), (.16, 1.2)], mat="bone", sides=12, wobble=.05); f.lathe([(.12, .02), (.72, -.06), (.76, .02), (.62, .26), (.34, .44), (0, .50)], (0, 1.1, 0), "painted_red", 18, wobble=.03); [f.lathe([(.07, 0), (.05, .03), (0, .035)], (math.sin(a) * r, 1.1 + y, math.cos(a) * r), "bone", 8, (math.degrees(math.cos(a)) * .5, 0, -math.degrees(math.sin(a)) * .5)) for a, r, y in ((0, .5, .34), (1.3, .58, .27), (2.4, .4, .4), (3.7, .56, .29), (5.0, .48, .35), (.6, .2, .47))]
def crag(f, h, w, mat="cliff", steps=4, detail=2):
    """A stack of broken rock, wide below."""
    y = 0.0
    for i in range(steps):
        k = 1 - .62 * i / steps; s = w * k; t = h / steps * 1.35; f.rock(s, (f.r.uniform(-.16, .16) * w, y + t * .42, f.r.uniform(-.16, .16) * w), mat, t / s * .72, detail); y += h / steps
    return f
@piece
def crag_a(f): crag(f, 4.0, 1.5, steps=3)
@piece
def crag_b(f): crag(f, 6.0, 1.4, steps=4); crag(f, 3.2, 1.0, steps=2)
@piece
def crag_c(f): f.rock(1.5, (0, .3, 0), "cliff", .75); f.rock(1.0, (1.3, .1, .5), "cliff", .8); f.rock(.8, (-1.2, .1, .4), "cliff", .9)
@piece
def cliff_face(f):                           # 4 m wide, 4 m high, rock that a terrace stands on; front +z
    for i in range(9): x = -1.8 + (i % 3) * 1.8 + f.r.uniform(-.3, .3); y = .5 + (i // 3) * 1.35; f.rock(1.35 + f.r.uniform(-.15, .2), (x, y, -.35 + f.r.uniform(-.1, .35)), "cliff", .85, 2)
@piece
def pine_far(f): f.lathe([(.10, 0), (.07, .9)], mat="bark", sides=5); [f.lathe([(r, 0), (r * .25, h), (0, h * 1.12)], (0, y, 0), "needles", 7, (0, i * 25, 0), 60, wobble=.12) for i, (y, r, h) in enumerate(((.6, 1.0, 1.3), (1.5, .78, 1.2), (2.4, .52, 1.3)))]
@piece
def tree_bare_far(f):
    f.lathe([(.22, 0), (.12, .8), (.08, 1.5)], mat="bark", sides=5)
    for i in range(6): a = i * 2.4; h = .8 + i * .16; d = (math.sin(a), math.cos(a)); q = (d[0] * .55, h + .55, d[1] * .55); f.beam((0, h, 0), q, .08, .08, "bark", 0, 0); f.beam(q, (d[0] * .95 + d[1] * .2, h + 1.0, d[1] * .95), .045, .045, "bark", 0, 0); f.beam(q, (d[0] * .5 - d[1] * .3, h + 1.15, d[1] * .5 + d[0] * .3), .04, .04, "bark", 0, 0)
@piece
def house_far(f):
    f.box((3.0, 2.0, 2.5), mat="castle", bevel=0); f.box((.5, 4.0, .5), (.9, 0, -.5), "ashlar", bevel=0); f.lathe([(2.35, 0), (0, 1.7)], (0, 1.95, 0), "slate", 4, (0, 45, 0), 10)
    for x in (-.8, .8): panel(f, .5, .6, (x, 1.1, 1.26), "window")
@piece
def tree_far(f): f.lathe([(.16, 0), (.10, 1.4)], mat="bark", sides=5); [f.blob((r, r * .85, r), (x, y, z), "leaf", 1, .22, sway=.3) for x, y, z, r in ((0, 2.3, 0, .95), (.6, 1.9, .25, .62), (-.6, 1.95, -.1, .66), (.05, 1.85, .6, .55))]


# ------------------------------------------------------------------ whole small houses nobody enters: few corners, full outline

def slope_rows(f, w, rise, run, mat, y0, rows=6):
    """Both sides of a roof along x as overlapping strips."""
    a = math.degrees(math.atan2(rise, run)); l = math.hypot(rise, run) / rows
    for s in (-1, 1):
        for i in range(rows): t = (i + .5) / rows; f.box((w + f.r.uniform(-.02, .02), .05, l * 1.28), (0, y0 + rise * t + .012, s * run * (1 - t)), mat, (s * (a + 3.5), 0, 0), .010, .006, along=2)
def cottage(f, w, d, h, wall, frame, mat, rise, stone=True, style=0):
    f.box((w + .16, .34, d + .16), (0, -.05, 0), "ashlar", bevel=.04); f.box((w, h, d), (0, .2, 0), wall, bevel=.03); run = d / 2 + .38; top = h + .2
    import bmesh
    for s in (-1, 1):
        bm = bmesh.new(); q = [(s * w / 2, top - .02, -d / 2), (s * w / 2, top - .02, d / 2), (s * w / 2, top + rise * .82, 0)]; bm.faces.new([bm.verts.new(p) for p in (q if s < 0 else q[::-1])]); f.add(bm, wall if style != 0 else "planks", uvs=lambda p, _: (p.z, -p.y))
        for z in (-1, 1): f.beam((s * (w / 2 + .30), top - .16, z * (run + .02)), (s * (w / 2 + .30), top + rise + .02, 0), .09, .13, frame); f.box((.20 if style else .15, h, .20 if style else .15), (s * (w / 2), .2, z * d / 2), frame, bevel=.025)
    if style == 0:
        for z in (-1, 1): f.box((w, .12, .06), (0, top - .16, z * d / 2), frame, bevel=.015); f.box((w, .10, .05), (0, .2 + h * .5, z * d / 2), frame, bevel=.015); f.beam((-w * .46, .25, z * d / 2), (-w * .20, .2 + h * .5, z * d / 2), .09, .06, frame); f.beam((w * .46, .25, z * d / 2), (w * .20, .2 + h * .5, z * d / 2), .09, .06, frame)
    slope_rows(f, w + .62, rise, run, mat, top - .13); f.box((w + .66, .11, .26), (0, top + rise - .10, 0), mat, bevel=.04, seg=2, along=0)
    f.box((.74, 1.32, .06), (-w * .20, .18, d / 2 + .02), "planks_dark", bevel=.02); [f.box((.12, 1.42, .12), (-w * .20 + s * .43, .18, d / 2 + .02), frame, bevel=.02) for s in (-1, 1)]; f.box((1.04, .13, .15), (-w * .20, 1.55, d / 2 + .02), frame, bevel=.025); f.box((.96, .14, .40), (-w * .20, 0, d / 2 + .24), "trim", bevel=.03)
    x = w * .24; panel(f, .52, .56, (x, .2 + h * .58, d / 2 + .035), "window"); [f.box((.06, .66, .07), (x + s * .29, .2 + h * .58 - .33, d / 2 + .04), frame, bevel=.012) for s in (-1, 1)]; f.box((.74, .07, .16), (x, .2 + h * .58 - .37, d / 2 + .07), "trim", bevel=.015); f.box((.68, .08, .09), (x, .2 + h * .58 + .29, d / 2 + .04), frame, bevel=.012)
    f.box((.42, rise + .75, .42), (w * .28, top - .1, -d * .20), "brick_wall" if style == 0 else "ashlar", bevel=.03); f.box((.54, .12, .54), (w * .28, top + rise + .62, -d * .20), "trim", bevel=.03); f.box((.28, .04, .28), (w * .28, top + rise + .73, -d * .20), "dark", bevel=0)
@piece
def cottage_frontier(f): cottage(f, 3.0, 2.5, 1.65, "plaster", "beam_dark", "shingle", 1.25)
@piece
def cottage_highland(f): cottage(f, 3.0, 2.5, 1.8, "castle", "trim", "slate", 1.55, style=1)
@piece
def cottage_sunlit(f): cottage(f, 3.0, 2.5, 1.9, "stucco", "trim", "roof", .85, style=2)
@piece
def cottage_tower(f):
    f.box((2.3, .5, 2.3), mat="ashlar", bevel=.06, taper=.94); f.box((1.96, 3.6, 1.96), (0, .4, 0), "castle", bevel=.05, taper=.94); f.box((2.3, .18, 2.3), (0, 3.85, 0), "trim", bevel=.04); f.box((2.12, .95, 2.12), (0, 4.0, 0), "plaster", bevel=.03)
    for s in (-1, 1):
        for z in (-1, 1): f.box((.18, .95, .18), (s * 1.0, 4.0, z * 1.0), "beam_dark", bevel=.025); f.box((.18, .32, .18), (s * .9, 3.56, z * 1.04), "beam_dark", bevel=.02)
    for r in range(6):
        a = 1.42 * (1 - r / 6); b = 1.42 * max(.0, 1 - (r + 1.2) / 6); f.lathe([(a * 1.414, r * .27), (a * 1.414, r * .27 + .04), (b * 1.414, (r + 1.2) * .27)], (0, 4.9, 0), "slate", 4, (0, 45, 0), 10)
    f.lathe([(.07, 0), (.09, .06), (0, .4)], (0, 6.52, 0), "gold", 8); f.box((.7, 1.35, .08), (0, .3, 1.02), "planks_dark", bevel=.02); [f.box((.14, 1.45, .16), (s * .42, .3, 1.02), "trim", bevel=.02) for s in (-1, 1)]; f.box((1.04, .16, .2), (0, 1.7, 1.02), "trim", bevel=.03); panel(f, .5, .6, (0, 2.75, .985), "window"); f.box((.7, .08, .16), (0, 2.38, .98), "trim", bevel=.02)
    for s in (-1, 1): panel(f, .46, .5, (s * .45, 4.5, 1.075), "window"); f.box((.06, .62, .06), (s * .45, 4.19, 1.08), "beam_dark", bevel=.01)
@piece
def cottage_round(f):
    f.lathe([(1.5, 0), (1.47, .3), (1.40, .32), (1.38, 1.75)], mat="stucco", sides=20); wedges(f, 12, 1.34, 1.52, .34, 0, "ashlar", .01, .03)
    for r in range(5): a = 1.95 * (1 - r / 5); b = 1.95 * max(.0, 1 - (r + 1.25) / 5); f.lathe([(a, r * .34), (a + .01, r * .34 + .10), (b, (r + 1.25) * .34 + .05)], (0, 1.62, 0), "thatch", 18, (0, r * 9, 0), wobble=.015)
    f.lathe([(.12, 0), (.16, .1), (0, .3)], (0, 3.36, 0), "thatch", 9); f.box((.72, 1.3, .16), (-.35, .05, 1.36), "planks_dark", (0, -14, 0), .03); [f.box((.13, 1.4, .24), (-.35 + s * .42, .05, 1.36 - (s < 0) * .13), "beam_dark", (0, -14, 0), .03) for s in (-1, 1)]; f.box((1.06, .14, .28), (-.35, 1.42, 1.31), "beam_dark", (0, -14, 0), .03); panel(f, .44, .46, (.62, 1.05, 1.26), "window", (0, 27, 0)); f.box((.6, .07, .16), (.63, .76, 1.27), "beam_dark", (0, 27, 0), .015)
@piece
def fallen_wall(f):                          # 2 m of what a ruin leaves standing
    for i in range(5): h = (1.9, 2.3, 1.5, .95, .5)[i]; f.box((.44, h, .42), (-.84 + i * .42, 0, 0), "ancient", (0, f.r.uniform(-2, 2), 0), .05, .035)
    f.rock(.28, (.7, 0, .5), "ancient"); f.rock(.2, (.2, 0, .55), "ancient"); f.box((.4, .22, .3), (-.3, 0, .6), "ancient", (0, 30, 6), .04, .02)
@piece
def fallen_column(f): f.box((.7, .22, .7), mat="ancient", bevel=.05, jitter=.02); f.lathe([(.27, 0), (.25, 1.3), (.20, 1.42), (.1, 1.5)], (0, .2, 0), "ancient", 14, wobble=.03); f.lathe([(.25, 0), (.24, .9)], (.6, .22, .35), "ancient", 14, (88, 40, 0))
@piece
def grave(f): f.box((.62, .10, .34), mat="ancient", bevel=.03, jitter=.015); f.box((.50, .74, .13), (0, .08, 0), "ancient", (0, 0, 3), .05, .012); f.lathe([(.25, -.065), (.25, .065)], (-.035, .82, 0), "ancient", 14, (90, 0, 0))

def trunk(f, h, r):
    f.lathe([(r * 1.9, -.05), (r * 1.25, .16), (r, .5), (r * .85, h * .6), (r * .65, h)], mat="bark", sides=9, wobble=.09)
    for s, a in ((1, 25), (-1, 40), (1, -70)): f.beam((0, h * .72, 0), (s * .55 * math.cos(math.radians(a)), h * 1.12, .55 * math.sin(math.radians(a))), r * .7, r * .7, "bark")
def crown(f, balls):
    """Leaves as many small tilted blades on a few balls: ragged at the edge, whole in the middle."""
    import bmesh
    from mathutils import Vector
    for x, y, z, r in balls:
        f.blob((r * .8, r * .72, r * .8), (x, y, z), "leaf_deep", 2, .10, sway=.25)
        bm = bmesh.new(); n = int(120 * r * r) + 24; big = 1.0
        if forge.PLAIN: n = n // 3; big = 1.6
        for i in range(n):
            u = 1 - 1.75 * (i + .5) / n; a = i * 2.39996; k = math.sqrt(max(0, 1 - u * u)); d = Vector((k * math.cos(a), u, k * math.sin(a))); d = (d + Vector([f.r.gauss(0, .12) for _ in range(3)])).normalized()
            c = Vector((d.x * r, d.y * r * .9, d.z * r)) * f.r.uniform(.80, 1.0); t = d.cross(Vector((f.r.gauss(0, 1), f.r.gauss(0, 1), f.r.gauss(0, 1)))).normalized(); b = d.cross(t); s = f.r.uniform(.12, .2) * big
            q = [bm.verts.new(c + t * s), bm.verts.new(c + b * s * .62 + d * .05), bm.verts.new(c - t * s * .9 - d * .03), bm.verts.new(c - b * s * .62 + d * .05)]; bm.faces.new(q)
        bm.normal_update()
        for face in bm.faces:
            if face.normal.dot(face.calc_center_median()) < 0: face.normal_flip()
        f.add(bm, "leaf", (x, y, z), smooth=None, uvs=lambda p, _: (p.x, p.y), sway=lambda p: .6); soften(f, (x, y - r * .3, z))


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    forge.PLAIN = "plain" in only; only = [n for n in only if n != "plain"]
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    total = 0; report = []
    for i, name in enumerate(PIECES):
        if only and name not in only: continue
        f = Forge(name); PIECES[name](f); n = f.bake(rays=12 if name.startswith(("tree", "bush", "pine")) else 20); total += n; report.append(f"{name} {n}")
    print("PIECES", len(report), "triangles", total, "|", ", ".join(report))
    if not only:
        if not forge.PLAIN: bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "pieces.blend"), compress=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "../../assets/world/pieces%s.glb" % ("_plain" if forge.PLAIN else "")), export_format="GLB", export_yup=True, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=False, export_animations=False)
