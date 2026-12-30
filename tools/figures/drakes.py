"""The drakes of the Sunken Ruin: one animal in five builds. Hatchling, venom drake, ruin drake, brood mother, half-black dragon.
blender -b --python drakes.py -- hatchling|spitter|drake|brood_mother|black_dragon      Colours as in cast.py: skin is the hide, hair the
crest (and the pale half of the dragon), under the belly plates, accent the wings and the mouth, glow the eyes and what is in the throat.
Everybody is built at the same size; the "size" of a row in data/floors_1_20.json makes them larger or smaller.
Made like beasts.py: bodies wound round the bones, poses given as the places of their joints."""
import sys, os, json, math, random
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, H + "/../art"]; sys.dont_write_bytecode = True
KIND = sys.argv[sys.argv.index("--") + 1]
import bpy, bmesh
from mathutils import Vector as V, Quaternion as Q
from mats import RAMPS

# neck: how long, head and girth: how large, tail: how long, wings: how large (0: none), sac: size of the bag at the throat
BUILD = dict(
    hatchling=dict(neck=.50, head=1.55, girth=.96, tail=.66, wings=0, sac=0, horns=.35, spikes=.35, legs=.92),
    spitter=dict(neck=1.12, head=.98, girth=.84, tail=1.05, wings=0, sac=.13, horns=.5, spikes=.5, legs=1.0, frill=1),
    drake=dict(neck=.86, head=1.12, girth=1.10, tail=1.0, wings=0, sac=0, horns=1.0, spikes=1.0, legs=1.18),
    brood_mother=dict(neck=1.10, head=1.0, girth=1.30, tail=1.10, wings=.78, sac=.17, horns=.9, spikes=1.1, legs=1.22),
    black_dragon=dict(neck=1.34, head=1.0, girth=1.06, tail=1.20, wings=1.22, sac=0, horns=1.5, spikes=.9, legs=1.12, pale=1))[KIND]
G = BUILD["girth"]; HD = BUILD["head"]; WINGS = BUILD["wings"]; PALE = BUILD.get("pale", 0); LG = BUILD["legs"]
bpy.ops.wm.read_factory_settings(use_empty=True)
OUT = os.path.join(H, "../../assets/live"); RN = list(RAMPS); S = bpy.context.scene; C = S.collection; R = math.radians; FPS = 30; up = bpy.context.view_layer.update
PLAIN, STEEL, SOFT, LINED, DIM = range(5); X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1)); SD = (("l", 1), ("r", -1))


def paint(ramp, how=PLAIN, flat=None): return ((0 if ramp == "ink" else RN.index(ramp) + 1) / 16, (0 if flat is None else flat + 1) / 16, how / 16)


INK = paint("ink", 0, 0); BONE = paint("under", PLAIN, 4); HIDE = paint("skin"); CREST = paint("hair"); BELLY = paint("under"); RED = paint("accent"); GLOW = paint("glow", 5, 3)
P = ([], [], [], [])                       # points, faces, weights, colours


def put(v, f, w, c):
    n = len(P[0]); P[0].extend(tuple(q) for q in v); P[1].extend([n + i for i in q] for q in f)
    P[2].extend(w if isinstance(w, list) else [w] * len(v)); P[3].extend(c if isinstance(c, list) else [c] * len(f))


def loft(rings, c, n=10):
    """rings: (centre, half width, half height, direction, weights). c: a colour, or what gives one for (ring, side); side 0 is left, a quarter on is up."""
    v = []; w = []
    for at, rx, rz, d, b in rings:
        d = V(d).normalized(); x = X.copy() if abs(d.x) < .9 else Y.copy(); x = (x - d * x.dot(d)).normalized(); z = x.cross(d) * -1
        if z.z < 0 and abs(d.z) < .8: z = -z
        for i in range(n): a = 2 * math.pi * i / n; v.append(V(at) + x * rx * math.cos(a) + z * rz * math.sin(a)); w.append(b)
    m = len(rings); f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m - 1) for i in range(n)]
    col = [c(j, i / n) if callable(c) else c for j in range(m - 1) for i in range(n)] + [c(0, .25) if callable(c) else c, c(m - 2, .25) if callable(c) else c]
    put(v, f + [tuple(range(n))[::-1], tuple((m - 1) * n + i for i in range(n))], w, col)


def cone(a, b, r, w, c, n=5): d = V(b) - V(a); loft([(V(a), r, r, d, w), (V(a) + d * .55, r * .62, r * .62, d, w), (V(b), r * .03, r * .03, d, w)], c, n)


def ball(at, r, w, c, n=8, sq=(1, 1, 1)):
    at = V(at); v = [at + V((r * sq[0] * math.sin(t) * math.cos(a), r * sq[1] * math.sin(t) * math.sin(a), r * sq[2] * math.cos(t))) for t in [math.pi * (j + .02) / 6.04 for j in range(7)] for a in [2 * math.pi * i / n for i in range(n)]]
    put(v, [((j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n, j * n + i) for j in range(6) for i in range(n)], w, c)


def tube(js, bones, rs, c, n=8):
    out = []; k = 0
    for i in range(len(js) - 1):
        a, b = V(js[i]), V(js[i + 1]); d = b - a
        for t in (0, .35, .75): out.append((a.lerp(b, t), rs[k], rs[k] * 1.12, d, {bones[i]: 1.0} if t or i == 0 else {bones[i - 1]: .5, bones[i]: .5})); k += 1
    out.append((V(js[-1]), rs[k], rs[k], d, {bones[-1]: 1.0})); loft(out, c, n)


def skin_between(v, tris, w, c, thick=.007):
    """A sheet with two sides, or the outline would show through it."""
    v = [V(q) for q in v]; nor = sum(((v[b] - v[a]).cross(v[d] - v[a]).normalized() for a, b, d in tris), V((0, 0, 0))).normalized() * thick; n = len(v)
    put([q + nor for q in v] + [q - nor for q in v], list(tris) + [(a + n, d + n, b + n) for a, b, d in tris], w + w, c)


# ---------- joints at rest. A bone is (from joint, to joint, parent)
nk = BUILD["neck"]; tl = BUILD["tail"]
J = dict(hips=(0, .42, .70), waist=(0, .10, .72), chest=(0, -.26, .75))
J["n1"] = tuple(V(J["chest"]) + V((0, -.23, .15)) * nk); J["n2"] = tuple(V(J["n1"]) + V((0, -.13, .25)) * nk); J["skull"] = tuple(V(J["n2"]) + V((0, -.12, .19)) * nk)
K = V(J["skull"]); at = lambda x, y, z: tuple(K + V((x, y, z)) * HD)          # places on the head
J.update(snout=at(0, -.36, -.07), jawh=at(0, .0, -.07), jawt=at(0, -.31, -.155))
t = V((0, .52, .70)); J["t0"] = tuple(t)
for i, d in enumerate(((0, .27, -.10), (0, .30, -.16), (0, .30, -.15), (0, .27, -.07)), 1): t = t + V(d) * tl; J["t%d" % i] = (t.x, t.y, max(t.z, .07))
for s, x in SD:
    J.update({"sh" + s: (x * .19 * G, -.26, .62), "el" + s: (x * .27 * G, -.10, .40), "wr" + s: (x * .25 * G, -.22, .13), "pa" + s: (x * .25 * G, -.33, .035),
              "hi" + s: (x * .18 * G, .42, .64), "kn" + s: (x * .30 * G, .22, .43), "ho" + s: (x * .27 * G, .53, .22), "ft" + s: (x * .28 * G, .40, .035)})
    if WINGS:
        w0 = V((x * .13 * G, -.12, .75 + .13 * G)); f = lambda a, b, c: tuple(w0 + V((x * a, b, c)) * WINGS)
        J.update({"wa" + s: tuple(w0), "wb" + s: f(.27, .20, .36), "wc" + s: f(.46, -.02, .86), "wd" + s: f(1.02, .42, 1.02), "we" + s: f(1.00, .86, .58), "wf" + s: f(.72, 1.02, .08)})
BN = dict(hips=("hips", "waist", None), waist=("waist", "chest", "hips"), chest=("chest", "n1", "waist"), neck_0=("n1", "n2", "chest"), neck_1=("n2", "skull", "neck_0"), head=("skull", "snout", "neck_1"), jaw=("jawh", "jawt", "head"),
          tail_0=("t0", "t1", "hips"), tail_1=("t1", "t2", "tail_0"), tail_2=("t2", "t3", "tail_1"), tail_3=("t3", "t4", "tail_2"))
for s, _ in SD:
    BN.update({"arm_" + s: ("sh" + s, "el" + s, "waist"), "fore_" + s: ("el" + s, "wr" + s, "arm_" + s), "paw_" + s: ("wr" + s, "pa" + s, "fore_" + s),
               "thigh_" + s: ("hi" + s, "kn" + s, "hips"), "shank_" + s: ("kn" + s, "ho" + s, "thigh_" + s), "foot_" + s: ("ho" + s, "ft" + s, "shank_" + s)})
    if WINGS: BN.update({"wing_a" + s: ("wa" + s, "wb" + s, "waist"), "wing_b" + s: ("wb" + s, "wc" + s, "wing_a" + s), "wing_c" + s: ("wc" + s, "wd" + s, "wing_b" + s), "wing_d" + s: ("wc" + s, "we" + s, "wing_b" + s), "wing_e" + s: ("wc" + s, "wf" + s, "wing_b" + s)})
rr = random.Random(7)


def hide(back):
    """Plates along the belly, and on the dragon a pale half that begins somewhere behind the shoulders, not in a straight line."""
    return lambda j, i: BELLY if .58 < i < .90 else CREST if PALE and j + rr.uniform(-.8, .8) < back else HIDE


# ---------- trunk, neck, tail
ch, n1, n2 = V(J["chest"]), V(J["n1"]), V(J["n2"]); neck = lambda k: G * .5 + .5 if k else G
loft([((0, .62, .70), .07 * G, .08 * G, -Y, {"hips": 1}), ((0, .52, .695), .15 * G, .15 * G, -Y, {"hips": 1}), ((0, .36, .69), .20 * G, .19 * G, -Y, {"hips": 1}), ((0, .16, .69), .215 * G, .20 * G, -Y, {"hips": .5, "waist": .5}),
      ((0, -.04, .70), .225 * G, .22 * G, -Y, {"waist": 1}), ((0, -.22, .73), .21 * G, .215 * G, (0, -1, .1), {"waist": .6, "chest": .4}), (tuple(ch.lerp(n1, .45)), .16 * neck(1), .18 * neck(1), n1 - ch, {"chest": 1}),
      (tuple(n1), .120 * neck(1), .135 * neck(1), n2 - ch, {"chest": .5, "neck_0": .5}), (tuple(n1.lerp(n2, .5)), .102, .115, n2 - n1, {"neck_0": 1}), (tuple(n2), .092, .105, K - n1, {"neck_0": .5, "neck_1": .5}),
      (tuple(n2.lerp(K, .55)), .085, .095, K - n2, {"neck_1": 1}), (tuple(K + V((0, .02, .0))), .088, .092, (0, -1, .5), {"neck_1": .4, "head": .6})], hide(4.2), 14)
T = [V(J["t%d" % i]) for i in range(5)]; rad = (.150, .135, .118, .100, .086, .074, .060, .048, .036, .026, .016, .008); rings = [((0, .44, .70), .16 * G, .15 * G, Y, {"hips": 1})]
for i in range(4):
    for k, u in enumerate((0, .33, .66)): rings.append((tuple(T[i].lerp(T[i + 1], u)), rad[i * 3 + k] * G, rad[i * 3 + k] * G, T[i + 1] - T[i], {"tail_%d" % i: 1} if u or not i else {"tail_%d" % (i - 1): .5, "tail_%d" % i: .5}))
rings.append((tuple(T[4]), .006, .006, T[4] - T[3], {"tail_3": 1})); loft(rings, (lambda j, i: BELLY if .60 < i < .90 else CREST) if PALE else hide(-9), 10)
# ---------- head
h = {"head": 1}; j_ = {"jaw": 1}
loft([(at(0, .06, .0), .075 * HD, .080 * HD, -Y, h), (at(0, -.04, .02), .098 * HD, .085 * HD, -Y, h), (at(0, -.13, .005), .088 * HD, .070 * HD, (0, -1, -.2), h), (at(0, -.22, -.030), .062 * HD, .048 * HD, (0, -1, -.2), h),
      (at(0, -.32, -.050), .056 * HD, .040 * HD, (0, -1, -.1), h), (at(0, -.385, -.062), .032 * HD, .024 * HD, -Y, h)], HIDE, 10)
loft([(at(0, .02, -.075), .070 * HD, .034 * HD, (0, -1, -.2), j_), (at(0, -.12, -.105), .068 * HD, .030 * HD, (0, -1, -.3), j_), (at(0, -.24, -.135), .048 * HD, .024 * HD, (0, -1, -.3), j_), (at(0, -.335, -.155), .024 * HD, .014 * HD, (0, -1, -.2), j_)], BELLY if not PALE else HIDE, 8)
put([at(a, b, c) for a, b, c in ((-.058, -.04, -.062), (.058, -.04, -.062), (.050, -.16, -.086), (.022, -.31, -.130), (-.022, -.31, -.130), (-.050, -.16, -.086))], [(0, 1, 2, 3, 4, 5)], j_, GLOW if BUILD["sac"] or PALE else RED)
hl = BUILD["horns"]
for s, x in SD:
    for y, z, l in ((-.350, -.070, .055), (-.285, -.062, .032), (-.215, -.058, .034)): b = x * (.026 + (.35 + y) * .22); cone(at(b, y, z), at(b, y - .004, z - l), .011 * HD, h, BONE, 4)
    for y, z, l in ((-.315, -.140, .046), (-.245, -.120, .028)): b = x * (.020 + (.315 + y) * .22); cone(at(b, y, z), at(b, y, z + l), .010 * HD, j_, BONE, 4)
    ball(at(x * .070, -.115, .052), .026 * HD, h, GLOW, 7, (.7, 1.2, .85)); ball(at(x * .084, -.128, .052), .010 * HD, h, INK, 5, (.7, .6, 1.5))
    put([at(a, b, c) for a, b, c in ((x * .040, -.185, .052), (x * .092, -.140, .078), (x * .100, -.060, .100), (x * .045, -.080, .100))], [(0, 1, 2, 3)], h, HIDE)     # a brow, or they look surprised
    ball(at(x * .024, -.372, -.040), .010 * HD, h, INK, 5)
    d = V((x * .10, .20, .15)) * hl; a = V(at(x * .058, .02, .070)); horn = CREST if PALE else BONE
    loft([(a, .034 * HD, .034 * HD, d, h), (a + d * .45 + V((0, 0, .03)) * hl, .026 * HD, .026 * HD, d, h), (a + d * .85 + V((0, .02, .02)) * hl, .014 * HD, .014 * HD, d, h), (a + d * 1.1 + V((0, .03, -.01)) * hl, .002, .002, d, h)], horn, 6)
    cone(at(x * .085, .02, .01), at(x * .150, .10 + .05 * hl, .0 + .02 * hl), .020 * HD, h, horn, 4)
    if BUILD.get("frill"):                 # a collar that stands when it is about to spit
        fan = [at(x * .080, -.01, .055), at(x * .20, .10, .19), at(x * .125, .075, .085), at(x * .25, .12, .06), at(x * .125, .085, -.015), at(x * .19, .11, -.10), at(x * .070, .02, -.060)]
        skin_between(fan, [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5), (0, 5, 6)], [h] * 7, RED); [cone(at(x * .07, .0, .0), fan[k], .010, h, CREST, 4) for k in (1, 3, 5)]
if BUILD["sac"]:
    q = BUILD["sac"]; ball(n2.lerp(K, .30) + V((0, -.085 - q * .45, -.075)), q, {"neck_1": 1}, paint("glow"), 12, (.92, .95, 1.05)); ball(n2.lerp(K, .30) + V((q * .30, -.085 - q * 1.25, -.075 + q * .42)), q * .24, {"neck_1": 1}, paint("glow", 5, 4), 6)
# ---------- spikes from the crown to the tail
sp = BUILD["spikes"]; line = [(n2.lerp(K, .7), .10, {"neck_1": 1}), (n2.lerp(K, .2), .10, {"neck_1": 1}), (n1.lerp(n2, .65), .11, {"neck_0": 1}), (n1.lerp(n2, .15), .125, {"neck_0": 1}), (ch.lerp(n1, .55), .165 * neck(1), {"chest": 1})]
line += [(V((0, y, .70 + .02 * (y < 0))), .195 * G, {b: 1}) for y, b in ((-.18, "waist"), (-.03, "waist"), (.12, "waist"), (.27, "hips"), (.42, "hips"))] + [(T[i].lerp(T[i + 1], u), rad[int(i * 3 + u * 3)] * G * .85, {"tail_%d" % i: 1}) for i in range(4) for u in (.15, .62)]
for k, (p, r, b) in enumerate(line):
    big = sp * (.085 + .045 * math.sin(math.pi * min(1, k / 12))) * (1 if k < 12 else .72); back = V((0, .55, .85)) if k > 3 else V((0, .9, .45)); a = p + V((0, back.y, back.z)).normalized() * r * .82
    cone(a, a + V((rr.uniform(-.01, .01), back.y * big * .9, back.z * big)), .030 + .012 * sp, b, CREST, 4)
# ---------- legs
for s, x in SD:
    fore = [J[q + s] for q in ("sh", "el", "wr", "pa")]; hind = [J[q + s] for q in ("hi", "kn", "ho", "ft")]; hindc = CREST if PALE else HIDE
    tube(fore, ["arm_" + s, "fore_" + s, "paw_" + s], [q * LG for q in (.125, .108, .085, .072, .062, .050, .050, .056, .060, .045)], HIDE); tube(hind, ["thigh_" + s, "shank_" + s, "foot_" + s], [q * LG for q in (.150, .150, .115, .082, .066, .050, .048, .050, .058, .046)], hindc)
    for bone, q, c in (("paw_", "pa", HIDE), ("foot_", "ft", hindc)):
        p = V(J[q + s]); ball(p + V((0, .0, .012)), .068 * LG, {bone + s: 1}, c, 8, (1.0, 1.25, .62)); [cone(p + V((dx, -.055, .012)) * 1.0, p + V((dx * 1.5, -.150, -.022)), .021 * LG, {bone + s: 1}, BONE, 4) for dx in (-.045, 0, .045)]
    ball(V(J["sh" + s]) + V((x * .01, 0, .03)), .135 * LG, {"arm_" + s: .5, "waist": .5}, HIDE, 9, (.75, 1.1, 1.05)); ball(V(J["hi" + s]) + V((x * .01, 0, .02)), .165 * LG, {"thigh_" + s: .5, "hips": .5}, hindc, 9, (.75, 1.1, 1.05))
# ---------- wings: an arm, three fingers, and a skin between them with bites taken out of its edge
if WINGS:
    for s, x in SD:
        a, b, c, d, e, f = (V(J["w" + q + s]) for q in "abcdef"); arm_c = CREST if PALE and s == "l" else HIDE; web = paint("hair", SOFT) if PALE and s == "l" else paint("accent", SOFT); g = .5 + .5 * WINGS
        tube([a, b, c], ["wing_a" + s, "wing_b" + s], [q * g for q in (.066, .058, .046, .040, .034, .028, .026)], arm_c, 7); cone(c, c + V((x * .03, -.13, .13)) * g, .026 * g, {"wing_b" + s: 1}, BONE, 5)
        for tip, n in ((d, "c"), (e, "d"), (f, "e")): loft([(c, .022 * g, .022 * g, tip - c, {"wing_" + n + s: 1}), (c.lerp(tip, .5), .015 * g, .015 * g, tip - c, {"wing_" + n + s: 1}), (tip, .003, .003, tip - c, {"wing_" + n + s: 1})], arm_c, 5)
        root = V((x * .12 * G, .40, .72 + .10 * G)); W = lambda n: {"wing_" + n + s: 1}; two = lambda n, m: {"wing_" + n + s: .5, "wing_" + m + s: .5}
        m1 = d.lerp(e, .5).lerp(c, .26); m2 = e.lerp(f, .5).lerp(c, .26); m3 = f.lerp(root, .5).lerp(b, .22)
        skin_between([c, d, m1, e], [(0, 1, 2), (0, 2, 3)], [W("c"), W("c"), two("c", "d"), W("d")], web); skin_between([c, e, m2, f], [(0, 1, 2), (0, 2, 3)], [W("d"), W("d"), two("d", "e"), W("e")], web)
        skin_between([b, c, f, m3, root, a], [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5)], [W("b"), W("b"), W("e"), {"wing_e" + s: .5, "hips": .5}, {"hips": 1}, W("a")], web)
# ---------- skeleton
ad = bpy.data.armatures.new(KIND); arm = bpy.data.objects.new(KIND, ad); C.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT")
for n, (a, b, q) in BN.items(): e = ad.edit_bones.new(n); e.head = J[a]; e.tail = J[b]; e.parent = ad.edit_bones[q] if q else None
bpy.ops.object.mode_set(mode="OBJECT"); PB = arm.pose.bones; REST = {b.name: b.matrix_local.copy() for b in ad.bones}
for b in PB: b.rotation_mode = "QUATERNION"
RP = {k: V(v) for k, v in J.items()}; LEN = lambda a, b: (RP[a] - RP[b]).length; KNEE = {"arm": V((0, 1, .1)), "thigh": V((0, -1, .1))}


def reach(a, la, lb, t, pole):
    d = t - a; L = min(max(d.length, .02), (la + lb) * .999); u = d.normalized(); x = (la * la - lb * lb + L * L) / (2 * L); h = math.sqrt(max(la * la - x * x, 0)); q = pole - u * pole.dot(u); return a + u * x + q.normalized() * h, a + u * L


def legs(j, feet, toes):
    for s, sx in SD:
        for a, b, c, e, kn in (("sh", "el", "wr", "pa", "arm"), ("hi", "kn", "ho", "ft", "thigh")):
            last = e + s; to = V(feet.get(last, RP[last])); off = RP[c + s] - RP[last]; off.rotate(Q(X, R(toes.get(last, 0)))); po = KNEE[kn].copy(); po.x = sx * .55
            j[b + s], j[c + s] = reach(j[a + s], LEN(a + s, b + s), LEN(b + s, c + s), to + off, po); j[last] = j[c + s] - off


def show(j):
    for n, (a, b, _) in BN.items():
        q = (RP[b] - RP[a]).rotation_difference(j[b] - j[a]); m = (q.to_matrix() @ REST[n].to_3x3()).to_4x4(); m.translation = j[a]; PB[n].matrix = m; up()


def turned(names, j, at, axis, deg):
    q = Q(axis, R(deg)); at = at.copy()
    for n in names: v = j[n] - at; v.rotate(q); j[n] = at + v


HEAD = ["skull", "snout", "jawh", "jawt"]; WJ = [[w + s for w in ("wa", "wb", "wc", "wd", "we", "wf")] if WINGS else [] for s, _ in SD]; ALL = list(RP)
FRONT = ["chest", "n1", "n2"] + HEAD + ["shl", "shr"] + WJ[0] + WJ[1]; REAR = ["hips", "t0", "t1", "t2", "t3", "t4", "hil", "hir"]; HEAVY = {"brood_mother": .6, "black_dragon": .55, "drake": .85}.get(KIND, 1.0)


def pose(st, i, n):
    j = {k: v.copy() for k, v in RP.items()}; t = 2 * math.pi * i / n; c, s = math.cos(t), math.sin(t); feet = {}; toes = {}
    move = lambda ns, d: [j.__setitem__(q, j[q] + V(d)) for q in ns]; jaw = lambda a: turned(["jawt"], j, j["jawh"], X, a); head = lambda a: turned(["snout", "jawh", "jawt"], j, j["skull"], X, a)

    def neck(a, b, c_):
        turned(["n1", "n2"] + HEAD, j, j["chest"], X, a); turned(["n2"] + HEAD, j, j["n1"], X, b); turned(HEAD, j, j["n2"], X, c_)

    def tail(a, up_=0, lag=.8):
        for k in range(4): turned(["t%d" % q for q in range(k + 1, 5)], j, j["t%d" % k], Z, a * math.sin(t - lag * k)); turned(["t%d" % q for q in range(k + 1, 5)], j, j["t%d" % k], X, up_)

    def wings(out, fold=0.0, back=0.0):
        """out: degrees away from the body. fold: fingers together. back: swept."""
        for (sd, sx), w in zip(SD, WJ):
            if not w: continue
            turned(w[1:], j, j[w[0]], Y, out * sx); turned(w[1:], j, j[w[0]], X, -back)
            for k, f in zip(w[3:], (1.0, .5, 0)): turned([k], j, j[w[2]], (j[w[3]] - j[w[2]]).cross(j[w[5]] - j[w[2]]).normalized(), fold * f)
    if st in ("idle", "ready"):
        low = 1 if st == "ready" else 0; b = .010 * s; move(FRONT + ["waist"], (0, 0, b - .05 * low)); move(REAR, (0, 0, b * .6 - .03 * low)); neck(3 * s + 22 * low, 2 * s - 6 * low, -2 * s - 14 * low); head(-3 * s + 2 * low); jaw(4 + 3 * s + 10 * low); tail(7 + 4 * low); wings(-14 + 3 * s + 14 * low, 34 - 14 * low)
    elif st in ("walk", "limp_walk", "panicked"):
        g = dict(walk=.20, limp_walk=.10, panicked=.27)[st]; run = st == "panicked"
        for q, ph in (("pal", 0), ("ftr", .35), ("par", math.pi), ("ftl", math.pi + .35)):
            a = t + ph; lift = max(0, math.sin(a)); feet[q] = RP[q] + V((0, -g * math.cos(a), lift * (.12 if st != "limp_walk" else .05))); toes[q] = lift * 45
        sway = (5 if st == "limp_walk" else 9) * c; turned(FRONT, j, j["waist"], Z, sway); turned(REAR, j, j["waist"], Z, sway * .6); turned(["n1", "n2"] + HEAD, j, j["chest"], Z, -sway * 1.3)
        move(ALL, (0, 0, .022 * math.sin(2 * t) - (.05 if st == "limp_walk" else .02))); neck((26 if st == "limp_walk" else 14) + 3 * math.sin(2 * t), 0, -10); head(4); jaw(6 + 14 * run); tail(12 if not run else 8, -2); wings(-12 + 4 * math.sin(2 * t) + 22 * run, 34 - 20 * run)
    elif st == "attack":
        q = (.2, -.7, -1, .6, 1, .95, .5, .12)[i]; f = max(q, 0); w = max(-q, 0); move(ALL, (0, -.17 * f + .08 * w, 0)); move(FRONT, (0, 0, .05 * w - .05 * f)); move(REAR, (0, 0, -.03 * w)); neck(-20 * w + 46 * f, -16 * w + 22 * f, 22 * w - 34 * f); head(8 * w - 30 * f); jaw((6, 22, 36, 46, 8, 6, 8, 6)[i])
        for x in ("pal", "par"): feet[x] = RP[x] + V((0, -.10 * f, .05 * (i == 3 and x == "pal")))
        tail(4, 6 * f - 5 * w); wings(-10 + 26 * w + 10 * f, 30 - 26 * w)
    elif st == "block":                    # rears up and shows what is coming: a roar, a breath, a charge
        u = min(1, (i + 1) / max(1, n - 1)); u = u * u * (3 - 2 * u); e = u * HEAVY; move(FRONT + ["waist"], (0, .06 * e, .10 * e)); move(["waist"], (0, 0, -.05 * e)); neck(-30 * u, -18 * u, 30 * u); head(24 * u); jaw(38 * u); tail(3, 7 * u); wings(-14 + 44 * u, 34 * (1 - u), 6 * u)
        feet["pal"] = RP["pal"] + V((0, -.06 * e, .10 * e)); toes["pal"] = 25 * e
    elif st == "hit": q = (1, .8, .3)[i]; move(ALL, (0, .07 * q, 0)); neck(-16 * q, -14 * q, 10 * q); head(-16 * q); jaw(30 * q); tail(3, 5 * q); wings(-14 + 20 * q, 34 - 20 * q); feet["pal"] = RP["pal"] + V((0, .03 * q, .05 * q))
    elif st == "death":
        u = min(1, i / 8); e = u * u * (3 - 2 * u); r = min(1, max(0, i - 1) / 5); move(FRONT + REAR + ["waist"], (0, 0, -.46 * e)); neck(-24 * math.sin(math.pi * r) + 52 * e, 26 * e, 18 * e); head(-44 * e); jaw(34 * math.sin(math.pi * r) + 8 * e); tail(5 * (1 - e), 0)
        for k in range(1, 5): j["t%d" % k].z = max(.05, j["t%d" % k].z)
        wings(-14 + 78 * e, 34 - 20 * e, -30 * e)
        for w in WJ:
            for k in w: j[k].z = max(.06, j[k].z)
        for s_, sx in SD: feet["pa" + s_] = RP["pa" + s_] + V((sx * .16 * e, -.12 * e, 0)); feet["ft" + s_] = RP["ft" + s_] + V((sx * .16 * e, .08 * e, 0))
        for q in ["n1", "n2"] + HEAD: j[q].z = max(j[q].z, .10 if q in ("jawt", "jawh") else .14)
    legs(j, feet, toes); return j


# ---------- mesh
d = bpy.data.meshes.new("body_" + KIND); d.from_pydata(P[0], [], P[1]); o = bpy.data.objects.new("body_" + KIND, d); C.objects.link(o); d.polygons.foreach_set("use_smooth", [True] * len(P[1]))
at_ = d.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); d.color_attributes.active_color = at_; col = []
for f, c in zip(d.polygons, P[3]): col += [*c, 1.0] * len(f.vertices)
at_.data.foreach_set("color", col); bm = bmesh.new(); bm.from_mesh(d)
solid = [f for f in bm.faces if all(len(e.link_faces) == 2 for e in f.edges)]; bmesh.ops.recalc_face_normals(bm, faces=solid); bm.to_mesh(d); d.update()       # the sheets of the wings are told which way they face
for i, w in enumerate(P[2]):
    for b, x in w.items(): (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i], float(x), "REPLACE")
o.data.materials.append(bpy.data.materials.new("figure")); o.parent = arm; a = o.modifiers.new("arm", "ARMATURE"); a.object = arm
# ---------- movements, timed as everybody's
TB = json.load(open(H + "/../../data/sprite_frames.json"))["states"]; f0 = 1; spans = {}; prev = {}; arm.animation_data_create(); arm.animation_data.action = bpy.data.actions.new("all")
for st in ("idle", "ready", "walk", "limp_walk", "panicked", "attack", "block", "hit", "death"):
    r = TB[st]; n = len(r["drawings"]); ks = list(range(n)) + ([0] if r.get("loop") else [])
    for q, i in enumerate(ks):
        show(pose(st, i, n)); f = f0 + q * FPS / r["fps"]
        for b in PB:
            if b.name in prev and b.rotation_quaternion.dot(prev[b.name]) < 0: b.rotation_quaternion.negate()
            prev[b.name] = b.rotation_quaternion.copy(); b.keyframe_insert("rotation_quaternion", frame=f); b.keyframe_insert("location", frame=f)
    spans[st] = [(f0 - 1) / FPS, (len(ks) - 1) / r["fps"], bool(r.get("loop"))]; f0 = math.ceil(f) + 4
for a in ("weapon_swing", "chop", "shoot", "cast"): spans[a] = spans["attack"]
S.frame_start = 1; S.frame_end = f0; S.render.fps = FPS
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{KIND}.glb", export_format="GLB", export_yup=True, export_apply=False, export_animations=True, export_animation_mode="ACTIVE_ACTIONS", export_force_sampling=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT", export_skins=True, export_def_bones=False, export_optimize_animation_size=True)
json.dump({"spans": spans, "tall": round(max(v[2] for v in P[0]), 3), "parts": ["body_" + KIND]}, open(f"{OUT}/{KIND}.json", "w")); print("DONE", KIND, len(P[0]), f0)
