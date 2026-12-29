class_name FaceSketch extends RefCounted
## Draws one person as a list of triangles, twice: once in flat colour for the painter to paint over, once as pencil lines.
## Drawing units: the eyes are at y = 0, the chin near 150, the top of the hair near -200. Every point goes through at(), which
## bends the plain head into this one, so a wide jaw takes its beard with it and a turned head takes its scars.

const STEPS: int = 7                 # pieces to one stretch of a curve
const INK: Color = Color("241628")
const SHORTER: float = 17.0          # how much nearer nose, mouth and chin sit to the eyes than they are written below
const IRISES: Array[String] = ["a06a20", "4e6c7c", "5a3a22", "47623a", "74461f", "56507a", "38261f", "2f6070"]

## What each mood does. brow_in lowers the inner ends, brow_out the outer; curve lifts the corners of the mouth; gap opens it.
const MOODS: Dictionary = {
	"neutral": {},
	"happy": {"brow_in": -9.0, "brow_out": -2.0, "open": 0.70, "low": 0.50, "curve": 1.9, "gap": 0.42, "flush": 0.7, "nod": -0.2, "lean": 2.0},
	"angry": {"brow_in": 16.0, "brow_out": -8.0, "open": 0.80, "low": 0.24, "curve": -0.8, "gap": 0.50, "teeth": 1.0, "nod": 0.35, "crease": 1.0},
	"sad": {"brow_in": -16.0, "brow_out": 7.0, "open": 0.70, "curve": -1.1, "look_y": 0.42, "tears": 1.0, "nod": 0.55, "lean": 4.0, "sag": 1.0},
	"afraid": {"brow_in": -18.0, "brow_out": -5.0, "open": 1.26, "curve": -0.5, "gap": 0.55, "small": 0.68, "sweat": 1.0, "pale": 0.28, "nod": -0.3, "look_x": 0.5},
	"exhausted": {"brow_in": -7.0, "brow_out": 7.0, "open": 0.44, "curve": -0.45, "gap": 0.14, "bags": 1.0, "nod": 0.5, "lean": -5.0, "pale": 0.16, "look_y": 0.3, "sag": 1.0},
	"hurt": {"brow_in": 6.0, "brow_out": 3.0, "open": 0.60, "low": 0.40, "curve": -0.9, "gap": 0.40, "teeth": 1.0, "blood": 1.0, "sweat": 0.6, "nod": 0.35, "lean": 6.0, "wink": 0.4},
	"determined": {"brow_in": 9.0, "brow_out": -3.0, "open": 0.82, "low": 0.12, "curve": 0.12, "nod": -0.12},
}

var paint_points: PackedVector2Array = []
var paint_colors: PackedColorArray = []
var paint_index: PackedInt32Array = []
var ink_points: PackedVector2Array = []
var ink_colors: PackedColorArray = []
var ink_index: PackedInt32Array = []

var g: Dictionary
var mood: Dictionary
var star: int = 1
var _bent: bool = true               # false while drawing what does not turn with the face
var _turn: float
var _nod: float
var _lean: float
var _hidden: bool = false            # the next shapes leave no pencil line

var skin: Color
var skin_dark: Color
var skin_deep: Color
var skin_lit: Color
var hair: Color
var hair_dark: Color
var hair_deep: Color
var hair_lit: Color
var coat: Array[Color] = []          # dark, plain, light
var scarf: Array[Color] = []
var steel: Array[Color] = [Color("3a4452"), Color("8791a0"), Color("d8dee4")]


static func make(visual: Dictionary, star_rank: int, face: String, worn: Dictionary = {}) -> FaceSketch:
	var s: FaceSketch = FaceSketch.new()
	s.g = FaceGenes.of(visual)
	s.star = star_rank
	s.mood = MOODS.get(face, {})
	var years: int = int(worn.get("years", 0))
	if years > 0:
		s.g["age"] = 0.0 if years < 34 else 0.35 if years < 44 else 0.6 if years < 54 else 1.0
	s._colours(visual)
	s._turn = float(s.g["turn"])
	s._nod = float(s.g["nod"]) + s._m("nod")
	s._lean = float(s.g["lean"]) * 0.7 + s._m("lean")
	s._draw(str(visual.get("body", "body_tunic")), str(visual.get("mark", ModularSpriteAssembler.mark_of(visual))), worn)
	return s


func _m(key: String, other: float = 0.0) -> float:
	return float(mood.get(key, other))


func _colours(v: Dictionary) -> void:
	var t: Dictionary = Tables.table("worlds")
	var ramp: Array = t["skins"][clampi(int(v.get("skin", 0)), 0, t["skins"].size() - 1)]
	var pale: float = _m("pale")
	var ash: Color = Color("a8a4a0")
	skin = Color(str(ramp[3])).lerp(Color(str(ramp[2])), 0.15).lerp(ash, pale)
	skin_dark = Color(str(ramp[2])).lerp(Color(str(ramp[1])), 0.42).lerp(ash.darkened(0.3), pale * 0.8)
	skin_deep = Color(str(ramp[1])).lerp(Color(str(ramp[0])), 0.35)
	skin_lit = Color(str(ramp[4])).lerp(ash.lightened(0.3), pale * 0.6)
	skin = _calm(skin, 0.70)                           # the lamp adds the rest, and must not burn the palest to white
	skin_lit = _calm(skin_lit, 0.80)
	var h: Array = t["hairs"][clampi(int(v.get("hair", 0)), 0, t["hairs"].size() - 1)]
	var tint: float = float(g["tint"])
	var shift: Callable = func(c: Color) -> Color:
		var o: Color = c.lightened(tint) if tint > 0.0 else c.darkened(-tint)
		return o.lerp(Color("8e8c90") * o.get_luminance() * 2.2, 0.55 if g["age"] >= 1.0 else 0.0)
	hair = shift.call(Color(str(h[2])))
	hair_dark = shift.call(Color(str(h[1])))
	hair_deep = shift.call(Color(str(h[0])).lerp(Color(str(h[1])), 0.35))
	hair_lit = shift.call(Color(str(h[4])).lerp(Color(str(h[3])), 0.35))
	var c: Array = t["cloths"][clampi(int(v.get("cloth", 0)), 0, t["cloths"].size() - 1)]
	coat = [Color(str(c[1])), Color(str(c[2])).lerp(Color(str(c[3])), 0.35), Color(str(c[4]))]
	var a: Array = t["trims"][clampi(int(v.get("trim", 0)), 0, t["trims"].size() - 1)]["accent"]
	scarf = [Color(str(a[1])), Color(str(a[2])).lerp(Color(str(a[3])), 0.3), Color(str(a[4]))]


static func _calm(c: Color, most: float) -> Color:
	var light: float = c.get_luminance()
	return c if light <= most else Color(c.r * most / light, c.g * most / light, c.b * most / light * 0.97)


# ------------------------------------------------------------------ the bend

static func _ease(x: float, a: float, b: float) -> float:
	return smoothstep(a, b, x)


func at(x: float, y: float) -> Vector2:
	var body: float = _ease(y, 172, 212)
	var head: float = 1.0 - body
	var px: float = x
	var py: float = y
	if _bent and head > 0.0:                          # features slide round the skull while its outline stays
		var u: float = clampf(x / 118.0, -1.0, 1.0)
		var round_x: float = 118.0 * sin(asin(u) + _turn)
		var free: float = sqrt(maxf(0.0, 1.0 - u * u)) * head * (1.0 - 0.75 * _ease(y, 120, 165))
		px = lerpf(x, round_x, free) if absf(x) < 118.0 else x
		var tip: float = exp(-pow((x - 28.0) / 20.0, 2)) * exp(-pow((y - 60.0) / 26.0, 2))
		px += tip * _turn * 24.0
		py += free * _nod * 13.0 * (1.0 - _ease(y, 95, 150) * 0.5)
	var low: float = _ease(y, 20, 95) * head
	var mid: float = exp(-pow((y - 38.0) / 34.0, 2))
	var chin: float = exp(-pow((y - 148.0) / 26.0, 2)) * exp(-pow((x - 6.0) / 60.0, 2))
	var nose: float = exp(-pow((x - 28.0) / 22.0, 2)) * exp(-pow((y - 58.0) / 22.0, 2))
	var dx: float = (x - 6.0) * (low * 0.17 * g["jaw"] + mid * 0.07 * g["cheek"] + chin * 0.22 * g["chin"])
	dx += (x - 26.0) * nose * 0.42 * g["nose_wide"]
	dx += x * 0.075 * g["wide"] * (1.0 - _ease(y, 120, 190)) + x * 0.13 * g["build"] * _ease(y, 95, 150)
	var dy: float = _ease(y, 10, 150) * head * 18.0 * g["long"] + nose * 9.0 * g["nose"] - _ease(-y, 20, 110) * 9.0 * g["fore"] - 20.0 * _ease(y, 150, 205)
	dx += (_turn + 0.16) * 52.0 * _ease(y, 60, 150) * head          # the chin points where the nose does
	px += dx
	py += dy - SHORTER * _ease(y, 8, 118)
	var a: float = deg_to_rad(_lean) * head             # the whole head leans on the neck
	var from: Vector2 = Vector2(px, py - 200.0).rotated(a) + Vector2(0, 200.0)
	return from + Vector2(0, _m("sag") * 7.0 * head)


# ------------------------------------------------------------------ curves

## pts: [x, y] for a smooth point, [x, y, 1] for a corner.
func curve(pts: Array, closed: bool = true) -> PackedVector2Array:
	var n: int = pts.size()
	var p: PackedVector2Array = []
	for q: Array in pts:
		p.append(at(q[0], q[1]))
	var out: PackedVector2Array = []
	for i: int in (n if closed else n - 1):
		var j: int = (i + 1) % n
		var a: Vector2 = p[i]
		var b: Vector2 = p[j]
		var d: float = a.distance_to(b) + 0.000001
		var line: Vector2 = (b - a) / d
		var ta: Vector2 = line
		var tb: Vector2 = line
		if pts[i].size() < 3 and (closed or i > 0):
			ta = _tangent(p[i - 1] if i > 0 else p[n - 1], a, b)
		if pts[j].size() < 3 and (closed or i + 2 < n):
			tb = _tangent(a, b, p[(i + 2) % n])
		var k: float = d * 0.35
		for s: int in STEPS:
			out.append(a.bezier_interpolate(a + ta * k, b - tb * k, b, float(s) / STEPS))
	if not closed:
		out.append(p[n - 1])
	return out


static func _tangent(u: Vector2, v: Vector2, w: Vector2) -> Vector2:
	var l1: float = u.distance_to(v) + 0.000001
	var l2: float = v.distance_to(w) + 0.000001
	return ((v - u) / l1 * l2 + (w - v) / l2 * l1) / (l1 + l2)


# ------------------------------------------------------------------ laying down shapes

func _polygon(p: PackedVector2Array, colour: Callable, ink: int) -> void:
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(p)
	if tri.is_empty():                                  # it crosses itself somewhere: let the clipper straighten it
		for q: PackedVector2Array in Geometry2D.offset_polygon(p, 0.05):
			var again: PackedInt32Array = Geometry2D.triangulate_polygon(q)
			if not again.is_empty():
				_mesh(q, again, colour, ink)
		return
	_mesh(p, tri, colour, ink)


## ink: 0 colour only, 1 also rubs out the pencil lines under it.
func _mesh(p: PackedVector2Array, tri: PackedInt32Array, colour: Callable, ink: int) -> void:
	var from: int = paint_points.size()
	paint_points.append_array(p)
	for v: Vector2 in p:
		paint_colors.append(colour.call(v))
	for i: int in tri:
		paint_index.append(from + i)
	if ink == 1:
		_rub(p, tri)


func _rub(p: PackedVector2Array, tri: PackedInt32Array) -> void:
	var from: int = ink_points.size()
	ink_points.append_array(p)
	for i: int in p.size():
		ink_colors.append(Color.BLACK)
	for i: int in tri:
		ink_index.append(from + i)


static func flat(c: Color) -> Callable:
	return func(_v: Vector2) -> Color: return c


## Plain until half way, then towards the second colour.
func fall(a: Color, b: Color, x0: float, y0: float, x1: float, y1: float) -> Callable:
	var from: Vector2 = at(x0, y0)
	var along: Vector2 = at(x1, y1) - from
	return func(v: Vector2) -> Color: return a.lerp(b, smoothstep(0.35, 1.0, (v - from).dot(along) / along.length_squared()))


## A closed shape with what lies inside it: [[points, colour], ...], cut at its edge.
func shape(pts: Array, colour: Callable, inside: Array = [], line: float = 2.6) -> PackedVector2Array:
	var p: PackedVector2Array = curve(pts)
	_polygon(p, colour, 1)
	for one: Array in inside:
		lay(p, one[0], one[1])
	if line > 0.0 and not _hidden:
		var ring: PackedVector2Array = p.duplicate()
		ring.append(p[0])
		_line(ring, line, 0.55, 0.55, 0.5, Color.WHITE, true)
	return p


func lay(edge: PackedVector2Array, pts: Array, c: Color) -> void:
	for q: PackedVector2Array in Geometry2D.intersect_polygons(edge, curve(pts)):
		_polygon(q, flat(c), 0)


## A soft round patch.
func glow(x: float, y: float, rx: float, ry: float, c: Color, strong: float) -> void:
	var mid: Vector2 = at(x, y)
	var p: PackedVector2Array = [mid]
	var tri: PackedInt32Array = []
	for ring: int in 2:
		for i: int in 16:
			var a: float = TAU * i / 16.0
			p.append(mid + Vector2(cos(a) * rx, sin(a) * ry) * (0.5 if ring == 0 else 1.0))
	for i: int in 16:
		var j: int = (i + 1) % 16
		tri.append_array([0, 1 + i, 1 + j, 1 + i, 17 + i, 17 + j, 1 + i, 17 + j, 1 + j])
	var from: int = paint_points.size()
	paint_points.append_array(p)
	for i: int in p.size():
		paint_colors.append(Color(c, strong if i == 0 else strong * 0.5 if i < 17 else 0.0))
	for i: int in tri:
		paint_index.append(from + i)


func disc(mid: Vector2, rx: float, ry: float, c: Color, edge: PackedVector2Array = [], low: Color = Color(0, 0, 0, 0)) -> void:
	var p: PackedVector2Array = []
	for i: int in 22:
		p.append(mid + Vector2(cos(TAU * i / 22.0) * rx, sin(TAU * i / 22.0) * ry))
	var how: Callable = flat(c) if low.a == 0.0 else func(v: Vector2) -> Color: return c.lerp(low, clampf((v.y - mid.y) / ry * 0.5 + 0.5, 0.0, 1.0))
	if edge.is_empty():
		_polygon(p, how, 0)
		return
	for q: PackedVector2Array in Geometry2D.intersect_polygons(edge, p):
		_polygon(q, how, 0)


## A brush line: t0 of its width at the start, all of it at peak, t1 at the end.
func stroke(pts: Array, wide: float, c: Color, t0: float = 0.0, t1: float = 0.0, peak: float = 0.5, inked: bool = false) -> void:
	_line(curve(pts, false), wide, t0, t1, peak, c, false)
	if inked:
		_line(curve(pts, false), wide, t0, t1, peak, Color.WHITE, true)


## Only a pencil line, nothing painted.
func pencil(pts: Array, wide: float, t0: float = 0.1, t1: float = 0.2, peak: float = 0.5) -> void:
	_line(curve(pts, false), wide, t0, t1, peak, Color.WHITE, true)


func _line(p: PackedVector2Array, wide: float, t0: float, t1: float, peak: float, c: Color, in_ink: bool) -> void:
	var n: int = p.size()
	if n < 2:
		return
	var to: PackedVector2Array = ink_points if in_ink else paint_points
	var from: int = to.size()
	var index: PackedInt32Array = []
	var pts: PackedVector2Array = []
	for i: int in n:
		var along: Vector2 = (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized()
		var r: float = _swell(float(i) / (n - 1), t0, t1, peak) * wide * 0.5
		pts.append(p[i] + along.orthogonal() * r)
		pts.append(p[i] - along.orthogonal() * r)
		if i > 0:
			index.append_array([from + i * 2 - 2, from + i * 2 - 1, from + i * 2, from + i * 2 - 1, from + i * 2 + 1, from + i * 2])
	var tint: PackedColorArray = []
	tint.resize(pts.size())
	tint.fill(c)
	if in_ink:
		ink_points.append_array(pts)
		ink_colors.append_array(tint)
		ink_index.append_array(index)
	else:
		paint_points.append_array(pts)
		paint_colors.append_array(tint)
		paint_index.append_array(index)


static func _swell(t: float, t0: float, t1: float, peak: float) -> float:
	if t < peak:
		return t0 + (1.0 - t0) * sin(t / peak * PI * 0.5)
	return t1 + (1.0 - t1) * cos((t - peak) / maxf(0.001, 1.0 - peak) * PI * 0.5)


## One lock of hair: a tapering ribbon with its own dark side and a ragged band of light.
func lock(pts: Array, wide: float, side: float = 1.0, shine: float = 0.5, base: Color = hair, dark: Color = hair_dark, root: float = 0.12, line: float = 1.0) -> void:
	var p: PackedVector2Array = curve(pts, false)
	var n: int = p.size()
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	var way: PackedVector2Array = []
	var far: PackedFloat32Array = []
	for i: int in n:
		var t: float = float(i) / (n - 1)
		var r: float = (root + (1.0 - root) * sin(t / 0.4 * PI * 0.5) if t < 0.4 else pow(maxf(0.0, cos((t - 0.4) / 0.6 * PI * 0.5)), 0.8)) * wide * 0.5 * float(g["thick"])
		var o: Vector2 = (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized().orthogonal() * side
		way.append(o)
		far.append(r)
		left.append(p[i] + o * r)
		right.append(p[i] - o * r)
	var tone: Callable = func(t: float) -> Color: return base.lerp(dark, 0.65 * (1.0 - smoothstep(0.0, 0.28, t)) + 0.70 * smoothstep(0.62, 1.0, t))
	_ribbon(left, right, tone, true)
	var inner: PackedVector2Array = []
	for i: int in n:
		inner.append(p[i] + way[i] * far[i] * 0.2)
	_ribbon(left, inner, func(_t: float) -> Color: return Color(dark, 0.75), false)
	if shine > 0.0:
		var i0: int = int(n * shine)
		var tall: float = n * 0.075
		var a: PackedVector2Array = []
		var b: PackedVector2Array = []
		for j: int in 7:
			var u: float = lerpf(-0.95, 0.25, j / 6.0)
			var up: int = clampi(i0 - roundi(tall * (1.5 if j % 2 == 1 else 0.6)), 0, n - 1)
			var down: int = clampi(i0 + roundi(tall * (1.7 if j % 2 == 1 else 0.6)), 0, n - 1)
			a.append(p[up] + way[up] * far[up] * u)
			b.append(p[down] + way[down] * far[down] * u)
		_ribbon(a, b, func(_t: float) -> Color: return Color(hair_lit, 0.85), false)
	if line > 0.0:
		_line(left, 2.3 * line, 0.1, 0.25, 0.5, Color.WHITE, true)
		_line(right, 1.6 * line, 0.1, 0.25, 0.5, Color.WHITE, true)


func _ribbon(a: PackedVector2Array, b: PackedVector2Array, tone: Callable, rub: bool) -> void:
	var n: int = a.size()
	var pts: PackedVector2Array = []
	var tint: PackedColorArray = []
	var index: PackedInt32Array = []
	for i: int in n:
		pts.append(a[i])
		pts.append(b[i])
		var c: Color = tone.call(float(i) / (n - 1))
		tint.append(c)
		tint.append(c)
		if i > 0:
			index.append_array([i * 2 - 2, i * 2 - 1, i * 2, i * 2 - 1, i * 2 + 1, i * 2])
	var from: int = paint_points.size()
	paint_points.append_array(pts)
	paint_colors.append_array(tint)
	for i: int in index:
		paint_index.append(from + i)
	if rub:
		_rub(pts, index)


# ------------------------------------------------------------------ the person

func _draw(body: String, mark: String, worn: Dictionary) -> void:
	_bent = false
	FaceHair.back(self)
	_bent = true
	_neck()
	FaceClothes.draw(self, body)
	_face()
	_brows()
	_marks(mark, worn)
	_beard()
	FaceHair.front(self)
	_after(worn)


func _neck() -> void:
	shape([[-54, 84, 1], [-50, 150], [-62, 260, 1], [60, 260, 1], [48, 150], [50, 90, 1]], flat(skin.lerp(skin_dark, 0.3)),
		[[[[-60, 100], [-10, 160], [56, 110], [70, 220], [20, 214], [-16, 190], [-44, 168]], skin_dark]], 2.2)
	stroke([[-44, 160], [-24, 206], [-4, 236]], 3.0, Color(skin_deep, 0.5), 0.0, 0.1)
	stroke([[44, 160], [30, 206], [14, 236]], 3.0, Color(skin_deep, 0.5), 0.0, 0.1)


func _face() -> void:
	shape([[-94, -14, 1], [-114, -22], [-121, 0], [-112, 32], [-99, 50], [-88, 36]], flat(skin), [[[[-106, -14], [-112, 4], [-104, 28], [-92, 36], [-88, 0]], skin_dark]], 1.8)
	if g["earring"]:
		disc(at(-106, 52), 4.0, 4.6, Color("d8b060"))
	_hidden = true
	var edge: PackedVector2Array = shape([[-100, -60], [-102, -8], [-96, 38], [-80, 82], [-46, 124], [-6, 150], [14, 152], [38, 134], [70, 92], [92, 50], [96, 30], [90, 4], [94, -24], [99, -80], [84, -134], [46, -172], [-36, -172], [-82, -134], [-101, -84]],
		fall(skin, skin.lerp(skin_dark, 0.35), -90, -40, 90, 110))
	_hidden = false
	if g["head"] != "bald" and g["fringe"] != "open":
		lay(edge, [[-120, -210], [120, -210], [120, -46], [84, -40], [40, -52], [4, -42], [-40, -52], [-80, -34], [-120, 10]], Color(skin_dark, 0.60))
	elif g["head"] != "bald":
		lay(edge, [[-120, -210], [120, -210], [120, -80], [70, -100], [0, -108], [-70, -96], [-120, -50]], Color(skin_dark, 0.50))
	lay(edge, [[112, -60], [88, -6], [80, 26], [82, 58], [56, 100], [26, 130], [6, 150], [20, 174], [120, 170]], Color(skin_dark, 0.88))
	lay(edge, [[96, 40], [74, 92], [40, 132], [60, 150], [110, 100]], Color(skin_deep, 0.22))
	var warm: float = 0.24 + _m("flush") * 0.3 - _m("pale") * 0.6
	if warm > 0.0:
		glow(-60, 42, 34, 17, Color("d8604e"), warm)
		glow(72, 42, 18, 15, Color("d8604e"), warm)
	glow(-72, 30, 26, 22, skin_lit, 0.75)
	lay(edge, [[25, -14], [31, 16], [38, 48], [45, 64], [35, 73], [20, 71], [29, 56], [23, 28]], Color(skin_dark, 0.42))
	stroke([[21, 4], [24, 34], [29, 58]], 6.0, Color(skin_lit, 0.5), 0.0, 0.6)
	lay(edge, [[10, 72], [24, 77], [38, 75], [32, 87], [18, 85]], Color(skin_dark, 0.9))
	stroke([[43, 52], [46, 61], [39, 71]], 1.8, skin_deep, 0.0, 0.4, 0.8, true)
	stroke([[11, 67], [15, 74], [23, 74]], 2.8, skin_deep.darkened(0.35), 0.2, 0.2, 0.5, true)
	stroke([[29, 74.5], [37, 73]], 2.4, skin_deep.darkened(0.35), 0.3, 0.3, 0.5, true)
	pencil([[-102, -10], [-97, 38], [-81, 82], [-47, 124], [-7, 150], [13, 152], [38, 134], [70, 92], [92, 50], [96, 30], [90, 4], [94, -24]], 3.2, 0.3, 0.35)
	_mouth()
	_eye(false)
	_eye(true)
	if _m("bags") > 0.0 or float(g["age"]) > 0.3:
		var deep: float = maxf(_m("bags"), float(g["age"]) * 0.7)
		stroke([[-74, 26], [-48, 35], [-22, 27]], 3.4 + deep, Color(skin_deep, 0.55 * deep), 0.1, 0.1)
		stroke([[48, 26], [66, 33], [82, 27]], 3.0 + deep, Color(skin_deep, 0.55 * deep), 0.1, 0.1)
	if float(g["age"]) > 0.3:
		var old: float = g["age"]
		stroke([[4, 78], [-10, 94], [-15, 110]], 2.0 * old + 0.6, Color(skin_deep, 0.25 + 0.3 * old), 0.1, 0.1)
		stroke([[50, 78], [59, 92], [59, 107]], 2.0 * old + 0.6, Color(skin_deep, 0.25 + 0.3 * old), 0.1, 0.1)
		if old > 0.55:
			for y: float in [-64.0, -78.0]:
				stroke([[-46, y], [0, y - 5.0], [50, y + 1.0]], 2.2, Color(skin_deep, 0.55))
	if _m("crease") > 0.0:
		stroke([[14, -20], [17, -38]], 2.6, Color(skin_deep, 0.8), 0.1, 0.1, 0.5, true)
		stroke([[27, -20], [26, -36]], 2.6, Color(skin_deep, 0.8), 0.1, 0.1, 0.5, true)


func _mouth() -> void:
	var y: float = 111.0 + float(g["lips"]) * 1.5
	var w: float = 31.0 * (1.0 + 0.20 * float(g["mouth"])) * (1.12 if _m("curve", 0.0) > 1.0 else 1.0)
	var up: float = -_m("curve", float(g["rest_curve"]) * 0.7 + 0.25) * 5.5                 # corners: up when curve is above 0
	var gap: float = _m("gap") * 26.0
	var full: float = 1.0 + 0.45 * float(g["lips"])
	var x: float = 23.0
	var rose: Color = Color("bb5f60").lerp(skin_dark, 0.40)
	var low: Color = Color("d98078").lerp(skin, 0.35)
	var top: Array = [[x - w, y + up], [x - w * 0.34, y - 4.0 * full + up * 0.2], [x, y - 1.5 * full + up * 0.1], [x + w * 0.34, y - 4.0 * full + up * 0.2], [x + w * 0.88, y + up * 0.9]]
	if gap > 2.0:
		var hole: PackedVector2Array = curve([[x - w * 0.92, y + up, 1], [x - w * 0.3, y - 1.0], [x, y + 0.5], [x + w * 0.35, y - 1.0], [x + w * 0.80, y + up * 0.9, 1], [x + w * 0.46, y + gap * 0.92], [x, y + gap * 1.08], [x - w * 0.52, y + gap * 0.92]])
		_polygon(hole, flat(Color("3a1018")), 1)
		if _m("teeth") > 0.0:
			lay(hole, [[x - w * 0.8, y - 4], [x + w * 0.8, y - 4], [x + w * 0.66, y + gap * 0.92], [x - w * 0.70, y + gap * 0.92]], Color("e8dcd0"))
			for i: int in 5:
				stroke([[x - w * 0.5 + i * w * 0.24, y], [x - w * 0.48 + i * w * 0.23, y + gap * 0.9]], 1.3, Color("8a6a68"), 0.6, 0.6)
			stroke([[x - w * 0.8, y + gap * 0.48], [x + w * 0.7, y + gap * 0.45]], 1.6, Color("6a3a40"), 0.4, 0.4)
		else:
			lay(hole, [[x - w * 0.7, y - 3], [x + w * 0.62, y - 3], [x + w * 0.54, y + gap * 0.32], [x - w * 0.60, y + gap * 0.32]], Color("eee4da"))
			lay(hole, [[x - w * 0.4, y + gap], [x, y + gap * 0.72], [x + w * 0.4, y + gap], [x, y + gap * 1.3]], Color("a8484c"))
		stroke([[x - w * 0.5, y + gap * 0.96], [x, y + gap * 1.12 + 2.0], [x + w * 0.46, y + gap * 0.96]], 6.0 * full, low, 0.1, 0.1)
		_line(hole + PackedVector2Array([hole[0]]), 2.4, 0.5, 0.5, 0.5, Color.WHITE, true)
	else:
		_polygon(curve([[x - w * 0.70, y + 1 + up * 0.5], [x, y + 1.5], [x + w * 0.74, y + up * 0.5], [x + w * 0.42, y + 11 * full], [x, y + 12.5 * full], [x - w * 0.42, y + 10 * full]]), flat(low), 0)
		glow(x - 4, y + 6, 10, 3.4, Color("fff2ec"), 0.7)
	stroke(top, 5.0 * full, Color(rose, 0.9), 0.15, 0.15)
	stroke([[x - w * 1.04, y + up * 1.05], [x - w * 0.5, y + 0.4 + up * 0.3], [x, y + 1.6 - gap * 0.02], [x + w * 0.46, y + 0.2 + up * 0.3], [x + w * 0.96, y + up]], 3.0, Color("541c2c"), 0.3, 0.25, 0.5, true)
	stroke([[x - 12, y + 21 + gap * 0.7], [x, y + 23.5 + gap * 0.7], [x + 10, y + 21 + gap * 0.7]], 2.2, Color(skin_deep, 0.55))


func _eye(far: bool) -> void:
	var big: float = 1.0 + 0.13 * float(g["eyes"])
	var open: float = _m("open", 0.86 + float(g["rest_open"]) * 0.7) + 0.08 * float(g["eyes"])
	if not far and _m("wink") > 0.0:
		open *= _m("wink")
	var turned: float = clampf(-_turn / 0.36, -0.3, 1.0)
	var w: float = 69.0 * big * (lerpf(0.72, 0.84, turned) if far else 1.0)
	var h: float = 35.0 * (1.0 + 0.22 * float(g["eyes"])) * (0.96 if far else 1.0)
	var cx: float = (64.0 + 5.0 * float(g["gap"]) if far else -45.0 - 5.0 * float(g["gap"]))
	var cy: float = -1.0 if far else 1.0
	var m: float = -1.0 if far else 1.0                # the outer corner: left for the near eye, right for the far one
	var tilt: float = -4.0 - 6.0 * float(g["tilt"]) + _m("sag") * 6.0
	var low: float = 1.0 - _m("low")
	var o: Callable = func(u: float, v: float) -> Array: return [cx - u * m * w * 0.5, cy + v * h * 0.5 + tilt * u * 0.5]
	var upper: Array = [o.call(1.0, 0.10), o.call(0.62, -0.72 * open), o.call(0.05, -1.0 * open), o.call(-0.55, -0.62 * open), o.call(-1.0, 0.42)]
	var ring: Array = [upper[0] + [1], upper[1], upper[2], upper[3], upper[4] + [1], o.call(-0.62, 0.66 * low), o.call(-0.05, 0.92 * low), o.call(0.55, 0.72 * low)]
	var edge: PackedVector2Array = curve(ring)
	_polygon(edge, flat(Color("dccdc2").lerp(skin, 0.30)), 1)
	var iris: Color = Color(IRISES[int(g["iris"])])
	var r: float = h * 0.70 * _m("small", 1.0)
	var mid: Vector2 = at(cx + (0.04 + 0.13 * _m("look_x") - _turn * 0.10) * w, cy - h * 0.10 + _m("look_y") * h * 0.3)
	var rx: float = r * (0.84 if far else 0.93)
	disc(mid, rx, r * 1.06, iris.lerp(Color("1a0e18"), 0.72), edge)
	disc(mid, rx * 0.88, r * 0.95, iris.lerp(Color("1c0c18"), 0.62), edge, iris.lerp(Color("ffe2a0"), 0.28))
	disc(mid + Vector2(0, -r * 0.02), rx * 0.46, r * 0.52, Color("150b16"), edge)
	lay(edge, [o.call(1.3, -1.5) + [1], o.call(-1.3, -1.5) + [1], o.call(-1.0, 0.10), o.call(-0.5, -0.22 * open), o.call(0.05, -0.44 * open), o.call(0.62, -0.24 * open), o.call(1.1, 0.4)], Color(0.22, 0.12, 0.18, 0.55))
	disc(mid + Vector2(-rx * 0.36, -r * 0.42), rx * 0.24, r * 0.24, Color.WHITE, edge)
	disc(mid + Vector2(rx * 0.42, r * 0.42), rx * 0.11, r * 0.11, Color(1, 1, 1, 0.9), edge)
	var slight: bool = g["slight"]
	var lid: float = 5.4 if slight else 4.4
	var line: Array = [o.call(1.22, -0.16) if slight else o.call(1.06, 0.02)]
	line.append_array(upper)
	stroke(line, lid, INK, 0.15, 0.25, 0.33, true)
	if slight:
		stroke([o.call(1.0, -0.02), o.call(1.30, -0.42)], lid * 0.6, INK, 1.0, 0.0, 0.05, true)
		stroke([o.call(0.80, -0.45 * open), o.call(1.08, -0.86 * open)], lid * 0.45, INK, 1.0, 0.0, 0.05, true)
	stroke([o.call(1.0, 0.18), o.call(0.62, 0.72 * low), o.call(0.1, 0.93 * low), o.call(-0.5, 0.75 * low)], lid * 0.36, skin_deep.lerp(INK, 0.45), 0.9, 0.0, 0.1)
	stroke([o.call(0.86, -1.02 * open - 0.05), o.call(0.1, -1.42 * open - 0.05), o.call(-0.62, -1.02 * open)], lid * 0.36, skin_deep, 0.1, 0.1, 0.5, true)
	if _m("tears") > 0.0:
		stroke([o.call(-0.5, 0.74 * low), o.call(0.0, 1.0 * low), o.call(0.5, 0.80 * low)], 4.0, Color(0.88, 0.95, 1.0, 0.85), 0.2, 0.2)
		if not far:
			var x: float = cx - 6.0
			stroke([[x, cy + h * 0.5], [x - 3, cy + h * 0.5 + 22], [x + 2, cy + h * 0.5 + 46]], 6.0, Color(0.85, 0.94, 1.0, 0.75), 0.3, 0.8, 0.9)


func _brows() -> void:
	var c: Color = hair_dark.lerp(hair_deep, 0.55).lerp(skin_deep, 0.18)
	var thick: float = 1.0 + 0.42 * float(g["brow_thick"])
	var y: float = -4.0 + 4.0 * float(g["brow"]) * (0.4 if not mood.is_empty() else 1.0)
	var inner: float = y + _m("brow_in", float(g["rest_brow"]) * 0.5 - 2.0)
	var outer: float = y * 0.4 + _m("brow_out")
	var midway: float = (inner + outer) * 0.5 - 1.5
	stroke([[-90, -26 + outer], [-68, -39 + outer * 0.7 + midway * 0.3], [-38, -38 + midway * 0.6 + inner * 0.3], [-10, -30 + inner]], 9.0 * thick, c, 0.08, 0.55, 0.62, true)
	stroke([[100, -28 + outer], [86, -38 + outer * 0.7 + midway * 0.3], [65, -37 + midway * 0.6 + inner * 0.3], [44, -30 + inner]], 7.8 * thick, c, 0.08, 0.55, 0.62, true)


## What was always there, and what the Tower has done since.
func _marks(mark: String, worn: Dictionary) -> void:
	var rng: DeterministicStream = DeterministicStream.derive(int(g["seed"]), "FACE", 1)
	var pale: Color = skin_lit.lerp(Color("fff0e4"), 0.12)
	if mark == "mark_freckles":
		for i: int in 24:
			var x: float = rng.range_f(-76, 84)
			disc(at(x, 38 + rng.range_f(-13, 13)), rng.range_f(1.2, 2.3), rng.range_f(1.1, 1.9), Color(skin_deep, 0.6))
	if mark == "mark_scar":
		_scar([[-34, -64], [-44, -20], [-40, 24], [-50, 62]], pale)
	if mark == "mark_burn":
		_polygon(curve([[-98, 6], [-80, 18], [-68, 50], [-76, 82], [-56, 104], [-58, 120], [-84, 80], [-95, 40]]), flat(Color(skin_dark.lerp(Color("a03c34"), 0.5), 0.8)), 0)
		stroke([[-88, 26], [-78, 54], [-80, 82]], 3.0, Color(skin_deep, 0.6), 0.1, 0.1, 0.5, true)
		stroke([[-76, 60], [-68, 88], [-62, 108]], 2.6, Color(skin_deep, 0.6), 0.1, 0.1, 0.5, true)
	if mark == "mark_paint":
		stroke([[-92, 28], [-62, 42], [-24, 44]], 7.0, scarf[1], 0.3, 0.1)
		stroke([[-88, 45], [-60, 58], [-30, 60]], 7.0, scarf[1], 0.3, 0.1)
	if mark == "mark_ink":
		stroke([[-86, 20], [-70, 60], [-54, 92]], 5.0, Color(INK, 0.75), 0.3, 0.0)
		stroke([[-94, 44], [-72, 62], [-46, 60]], 4.0, Color(INK, 0.75), 0.2, 0.0)
		disc(at(20, -64), 5.0, 5.0, Color(INK, 0.75))
	if int(g["mole"]) >= 0:
		var spot: Array = [[-34, 92], [58, 94], [-72, 56], [2, 126], [70, 46]][int(g["mole"])]
		disc(at(spot[0], spot[1]), 2.8, 2.8, skin_deep.darkened(0.2))
	var lines: Array = [[[44, 82], [40, 106], [47, 134]], [[-88, 36], [-60, 52], [-30, 48]], [[-66, -76], [-34, -58], [-14, -66]], [[60, 18], [74, 46], [66, 78]], [[-70, 72], [-46, 98], [-28, 122]]]
	for i: int in mini(int(worn.get("scars", 0)), lines.size()):
		_scar(lines[(i + int(g["seed"])) % lines.size()], pale)
	if mark == "mark_patch":
		stroke([[-104, -40], [-20, -64], [60, -98]], 7.0, Color("1c1418"), 1.0, 1.0)
		stroke([[-104, 30], [-76, 18]], 6.0, Color("1c1418"), 1.0, 1.0)
		shape([[-82, -20], [-46, -29], [-12, -14], [-17, 13], [-44, 30], [-74, 15]], flat(Color("32262a")), [[[[-40, -29], [-12, -14], [-17, 13], [-44, 30], [-30, 0]], Color("181014")]])


func _scar(pts: Array, pale: Color) -> void:
	stroke(pts, 6.0, pale, 0.1, 0.1)
	var beside: Array = []
	for p: Array in pts:
		beside.append([p[0] + 3.0, p[1] + 1.5])
	stroke(beside, 2.2, Color(skin_deep, 0.75), 0.0, 0.0, 0.5, true)


func _beard() -> void:
	var kind: String = g["beard"]
	if kind == "":
		return
	var base: Color = hair.lerp(hair_deep, 0.30)
	if kind in ["stubble", "short"]:
		var thick: float = 0.17 if kind == "stubble" else 0.62
		var q: PackedVector2Array = curve([[-97, 26, 1], [-84, 58], [-54, 90], [-14, 99], [22, 97], [60, 95], [84, 60], [93, 26, 1], [90, 54], [70, 92], [38, 134], [14, 152], [-6, 150], [-46, 124], [-80, 82], [-95, 42]])
		_polygon(q, flat(Color(hair_deep, thick)), 0)
		lay(q, [[-86, 66], [-54, 98], [-14, 107], [22, 105], [60, 103], [82, 68], [70, 170], [-60, 170]], Color(hair_deep, thick))
		if kind == "short":
			for i: int in 14:
				var x: float = -78.0 + i * 12.0
				var y: float = 142.0 - pow(absf(x - 6.0) / 88.0, 2) * 74.0
				pencil([[x, y - 18], [x + 1, y]], 2.0)
	if kind == "full":
		var p: PackedVector2Array = shape([[-100, 30, 1], [-84, 72], [-52, 92], [-20, 100], [8, 96, 1], [22, 99], [38, 96, 1], [62, 94], [84, 66], [95, 26, 1], [92, 86], [74, 142], [44, 186], [14, 200], [-24, 190], [-64, 150], [-92, 96]],
			fall(base, hair_deep, -80, 40, 90, 180), [], 0.0)
		lay(p, [[40, 90], [100, 30], [110, 190], [10, 210], [30, 150]], Color(hair_deep, 0.5))
		for q: Array in [[-92, 60, -70, 150, 24], [-74, 92, -46, 182, 28], [-46, 112, -20, 202, 28], [-14, 130, 4, 214, 28], [74, 80, 62, 158, 22], [50, 112, 42, 190, 26], [24, 130, 24, 210, 24]]:
			lock([[q[0], q[1]], [q[0] * 0.8 + q[2] * 0.2 - 3.0, q[1] * 0.6 + q[3] * 0.4], [q[2], q[3]]], q[4], 1.0, 0.0, base, hair_deep.lerp(base, 0.25), 0.2, 0.8)
	if kind in ["full", "short"]:
		_mouth()                                    # the lips show through the beard
	if kind == "goatee":
		for i: int in 5:
			var x: float = 2.0 + i * 10.0
			lock([[x, 126], [x - 2.0, 150], [20.0 + (x - 22.0) * 0.3, 190]], 17.0, 1.0, 0.0, base, hair_deep, 0.4, 0.8)
	if kind in ["full", "goatee", "tache"] and _m("gap") < 0.45:
		var lift: float = -_m("curve") * 3.0
		shape([[-16, 104 + lift, 1], [4, 94], [22, 97], [42, 93], [60, 103 + lift, 1], [66, 122 + lift], [46, 111], [22, 106], [0, 111], [-24, 124 + lift]], flat(base.lerp(hair, 0.4)), [], 1.8)
	elif kind in ["full", "goatee", "tache"]:
		shape([[-14, 101, 1], [4, 91], [22, 94], [42, 90], [58, 100, 1], [44, 105], [22, 102], [2, 105]], flat(base.lerp(hair, 0.4)), [], 1.8)


## On top of everything: sweat, blood, a bandage.
func _after(worn: Dictionary) -> void:
	if _m("sweat") > 0.0:
		for q: Array in [[-86, -36], [84, 34], [-74, 70]]:
			stroke([[q[0], q[1]], [q[0] - 1, q[1] + 8], [q[0], q[1] + 15]], 7.0, Color(0.88, 0.95, 1.0, 0.8), 0.0, 0.7, 0.8)
	if _m("blood") > 0.0 and not worn.get("bandage", false):
		var red: Color = Color("8a1a1e")
		stroke([[-60, -92], [-66, -52], [-78, -10], [-74, 46], [-62, 96]], 8.0, Color(red, 0.88), 0.5, 0.1, 0.25)
		stroke([[-66, -60], [-84, -20], [-88, 30]], 5.0, Color(red, 0.8), 0.4, 0.0, 0.2)
		stroke([[44, 116], [50, 132], [46, 150]], 5.0, Color(red, 0.85), 0.4, 0.1, 0.3)
		glow(-62, -76, 24, 18, red, 0.7)
	if worn.get("bandage", false):
		var cloth: Color = Color("d8ccb6")
		shape([[-114, -72, 1], [-60, -98], [10, -104], [70, -96], [113, -70, 1], [114, -40, 1], [66, -66], [8, -74], [-60, -66], [-114, -40, 1]], flat(cloth), [[[[40, -110], [120, -80], [120, -30], [60, -60]], cloth.darkened(0.28)]], 2.0)
		pencil([[-110, -56], [-40, -84], [40, -88], [112, -56]], 1.8)
		glow(-52, -80, 20, 13, Color("8a1a1e"), 0.8)
