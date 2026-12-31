class_name LiveFace extends RefCounted
## The face of a live figure, drawn for one person from the same genes as their portrait. It is laid over the head of the model:
## the head itself is reshaped a little, and eyes, lids, brows, nose and mouth are thin shapes that follow its surface.
## Everything here is measured in metres of a figure at rest, y up, z out of the face.

const FIRST: String = "~"                     # what a haircut and the word for a face are joined by
const SLIDES: Array[String] = ["eyes", "eyes_open", "tilt", "gap", "brow", "brow_tilt", "jaw", "chin", "wide", "nose", "mouth", "lips"]
const BEARDS: Dictionary = {"goatee": "beard_goatee", "short": "beard_short", "full": "beard_full"}

## Colours, as the shader reads them: which ramp, which step of it (0 dark to 4 light, -1: as the light falls)
const INK: Vector2i = Vector2i(0, 0)
const WHITE: Vector2i = Vector2i(7, 4)
const IRIS: Dictionary = {"brown": Vector2i(6, 3), "dark": Vector2i(6, 1), "amber": Vector2i(8, 1), "olive": Vector2i(8, 0), "blue": Vector2i(7, 2), "grey": Vector2i(7, 1), "black": Vector2i(6, 0), "gold": Vector2i(8, 2)}


## A person's face as a short word, so that it can be part of a name. "" when nobody knows what they look like.
static func word_of(d: PackedByteArray) -> String:
	var out: String = ""
	for g: String in SLIDES:
		out += str(clampi(roundi(Dna.slide(d, g) / Dna.BORN * 2.0) + 2, 0, 4))
	for g: String in ["iris", "brow_kind", "beard"]:
		out += str((Dna.PICKS[g] as Array).find(Dna.pick(d, g)))
	return out + str(clampi(roundi(Dna.slide(d, "heavy") / Dna.BORN * 2.0) + 2, 0, 4)) + str(clampi(roundi(Dna.much(d, "strong") * 4.0), 0, 4)) + str(clampi(roundi(Dna.much(d, "age") * 3.0), 0, 3))


## How heavy (-1 to 1) and how strong (0 to 1) the word says somebody is.
static func build_of(word: String) -> Vector2:
	var i: int = SLIDES.size() + 3
	return Vector2((int(word[i]) - 2) * 0.5, int(word[i + 1]) * 0.25) if word.length() > i + 1 else Vector2(0.0, 0.5)


static func _of(word: String, gene: String) -> float:
	var i: int = SLIDES.find(gene)
	return (int(word[i]) - 2) * 0.5 if word.length() > i else 0.0


static func _pick(word: String, i: int, gene: String, other: String) -> String:
	return Dna.PICKS[gene][int(word[SLIDES.size() + i])] if word.length() > SLIDES.size() + i else other


## The beard of the portrait. null: the word does not say.
static func beard_of(word: String) -> Variant:
	return null if word == "" else BEARDS.get(_pick(word, 2, "beard", "none"), "")


class Pen:
	var at: PackedVector3Array = []
	var out: PackedVector3Array = []
	var ink: PackedColorArray = []
	var index: PackedInt32Array = []
	var hollow: Array = []                   # the ground it lies on: [middle, six numbers of a gently curved plane]
	var high: float = 0.0

	func ground(p: Vector2) -> float:
		var x: float = p.x - (hollow[0] as Vector2).x
		var y: float = p.y - (hollow[0] as Vector2).y
		var c: PackedFloat64Array = hollow[1]
		return c[0] + c[1] * x + c[2] * y + c[3] * x * x + c[4] * x * y + c[5] * y * y

	## A closed shape. Its corners go once round.
	func shape(pts: PackedVector2Array, c: Vector2i, up: float) -> void:
		var tri: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
		var n: int = at.size()
		for p: Vector2 in pts:
			at.append(Vector3(p.x, p.y, ground(p) + high + up))
			out.append(Vector3(p.x * 4.0, 0.12, 1.0).normalized())
			ink.append(Color(c.x / 16.0, (c.y + 1) / 16.0, 0.0))
		for i: int in range(0, tri.size(), 3):
			var a: Vector2 = pts[tri[i]]
			var b: Vector2 = pts[tri[i + 1]]
			var d: Vector2 = pts[tri[i + 2]]
			var turned: bool = (b - a).cross(d - a) > 0.0
			index.append_array([n + tri[i], n + tri[i + 2], n + tri[i + 1]] if turned else [n + tri[i], n + tri[i + 1], n + tri[i + 2]])

	## A stroke along a line, thick and thin.
	func stroke(line: PackedVector2Array, wide: PackedFloat32Array, c: Vector2i, up: float) -> void:
		var one: PackedVector2Array = []
		var other: PackedVector2Array = []
		for i: int in line.size():
			var way: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
			one.append(line[i] + way * wide[i] * 0.5)
			other.append(line[i] - way * wide[i] * 0.5)
		for i: int in line.size() - 1:
			shape([one[i], one[i + 1], other[i + 1], other[i]], c, up)


static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, n: int) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in n + 1:
		out.append(a.bezier_interpolate(b, c, d, i / float(n)))
	return out


## Thick in the middle or wherever "peak" says, thin at the ends.
static func _swell(n: int, from: float, most: float, to: float, peak: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	for i: int in n + 1:
		var t: float = i / float(n)
		out.append(lerpf(from, most, smoothstep(0.0, peak, t)) if t < peak else lerpf(most, to, smoothstep(peak, 1.0, t)))
	return out


static var _drawn: Dictionary = {}           # word and body -> what draw() made: clothes change far more often than faces
static var _lock: Mutex = Mutex.new()


## pieces: the arrays of the model ("face", "eyes", ...). Gives the same names, drawn anew. Works on any thread.
static func draw(pieces: Dictionary, word: String, woman: bool) -> Dictionary:
	var key: String = word + ("w" if woman else "m")
	_lock.lock()
	var known: Dictionary = _drawn.get(key, {})
	_lock.unlock()
	if known.is_empty():
		known = _draw(pieces, word, woman)
		_lock.lock()
		if _drawn.size() > 80:
			_drawn.clear()
		_drawn[key] = known
		_lock.unlock()
	return known.duplicate()


static func _draw(pieces: Dictionary, word: String, woman: bool) -> Dictionary:
	var old: Array = pieces["face"]
	var eyes: PackedVector3Array = (pieces["eyes"] as Array)[Mesh.ARRAY_VERTEX]
	var box: AABB = AABB(eyes[0], Vector3.ZERO)
	for v: Vector3 in eyes:
		box = box.expand(v)
	var ey: float = box.get_center().y
	var ex: float = 0.030 if woman else 0.031
	var skin: Array = _skin(old, ey, word, woman)
	var made: Dictionary = {}
	var pen: Pen = Pen.new()                 # what is always there
	var open: Pen = Pen.new()
	var shut: Pen = Pen.new()
	var brows: Pen = Pen.new()
	var old_age: float = int(word[-1]) / 3.0 if word != "" else 0.3
	var wide: float = (0.0385 if woman else 0.0360) * (1.0 + 0.10 * _of(word, "eyes"))
	var tall: float = (0.0172 if woman else 0.0128) * (1.0 + 0.10 * _of(word, "eyes") + 0.16 * _of(word, "eyes_open")) * (1.0 - 0.15 * old_age)
	var slant: float = 0.0022 + 0.0020 * _of(word, "tilt") - 0.0012 * old_age
	var iris: Vector2i = IRIS[_pick(word, 0, "iris", "dark")]
	var kind: String = _pick(word, 1, "brow_kind", "plain")
	ex += 0.0018 * _of(word, "gap")
	for s: float in [-1.0, 1.0]:
		var on: Array = _ground(skin, Vector2(s * ex, ey), Vector2(0.024, 0.016))
		for p: Pen in [pen, open, shut]:
			p.hollow = on
			p.high = 0.0022
		var mid: Vector2 = Vector2(s * ex, ey)
		var inner: Vector2 = mid + Vector2(-s * wide * 0.5, -tall * 0.22 - slant * 0.5)
		var outer: Vector2 = mid + Vector2(s * wide * 0.5, tall * 0.02 + slant)
		var over: PackedVector2Array = _curve(inner, mid + Vector2(-s * wide * 0.24, tall * 0.74), mid + Vector2(s * wide * 0.22, tall * 0.86 + slant), outer, 10)
		var under: PackedVector2Array = _curve(outer, mid + Vector2(s * wide * 0.30, -tall * 0.72), mid + Vector2(-s * wide * 0.18, -tall * 0.74), inner, 8)
		var whole: PackedVector2Array = over.duplicate()
		whole.append_array(under.slice(1, under.size() - 1))
		# Skin where the socket of the model is, so that a shut eye has a lid
		var lid: PackedVector2Array = []
		for i: int in 16:
			lid.append(mid + Vector2(cos(TAU * i / 16.0) * wide * 0.56, sin(TAU * i / 16.0) * tall * 0.80))
		pen.shape(lid, Vector2i(1, 2), 0.0)
		open.shape(whole, Vector2i(7, 3), 0.0008)
		# The iris is cut off by the lids, the way it is on anybody who is not frightened
		var round_: PackedVector2Array = []
		var dot: PackedVector2Array = []
		var r: float = tall * (0.60 if woman else 0.66)
		var gaze: Vector2 = mid + Vector2(-s * wide * 0.02, tall * 0.09)          # both lids lie over it: white above or below is a stare
		for i: int in 14:
			var way: Vector2 = Vector2(cos(TAU * i / 14.0), sin(TAU * i / 14.0))
			round_.append(gaze + way * Vector2(r * 0.92, r * 1.08))
			dot.append(gaze + way * Vector2(r * 0.46, r * 0.60))
		for part: PackedVector2Array in Geometry2D.intersect_polygons(round_, whole):
			open.shape(part, INK, 0.0014)
		var inside: PackedVector2Array = []
		for p: Vector2 in round_:
			inside.append(gaze + (p - gaze) * 0.90)
		for part: PackedVector2Array in Geometry2D.intersect_polygons(inside, whole):
			open.shape(part, iris, 0.0019)
		for part: PackedVector2Array in Geometry2D.intersect_polygons(dot, whole):
			open.shape(part, INK, 0.0040)
		var shine: Vector2 = gaze + Vector2(-r * 0.32, r * 0.18)
		open.shape([shine + Vector2(-r, 0) * 0.13, shine + Vector2(0, r) * 0.15, shine + Vector2(r, 0) * 0.13, shine + Vector2(0, -r) * 0.15], WHITE, 0.0050)
		# Lashes: heaviest past the middle. A woman's run on past the corner
		var line: PackedVector2Array = over.duplicate()
		line.append(outer + Vector2(s * (0.0036 if woman else 0.0016), 0.0018 if woman else -0.0004))
		open.stroke(line, _swell(11, 0.0010, 0.0050 if woman else 0.0042, 0.0008, 0.72), INK, 0.0054)
		open.stroke(under.slice(0, 6), _swell(5, 0.0014, 0.0011, 0.0003, 0.2), Vector2i(1, 0), 0.0030)
		# The fold of the lid
		var fold: PackedVector2Array = []
		for i: int in range(2, 11):
			fold.append(over[i] + Vector2(0, 0.0040 if woman else 0.0032))
		pen.stroke(fold, _swell(8, 0.0003, 0.0012, 0.0004, 0.6), Vector2i(1, 1), 0.0020)
		if old_age > 0.6:
			pen.stroke(_curve(inner + Vector2(s * 0.003, -tall * 0.75), mid + Vector2(-s * 0.004, -tall * 1.25), mid + Vector2(s * 0.007, -tall * 1.25), outer + Vector2(-s * 0.004, -tall * 1.0), 6), _swell(6, 0.0002, 0.0011, 0.0002, 0.5), Vector2i(1, 1), 0.0010)
		var closed: PackedVector2Array = _curve(inner + Vector2(0, -tall * 0.10), mid + Vector2(-s * wide * 0.2, -tall * 0.55), mid + Vector2(s * wide * 0.2, -tall * 0.55), outer + Vector2(0, -tall * 0.15), 8)
		shut.stroke(closed, _swell(8, 0.0008, 0.0028, 0.0010, 0.6), INK, 0.0030)
		# Brows, from the nose outwards
		var by: float = ey + (0.0225 if woman else 0.0190) + 0.0022 * _of(word, "brow")
		brows.hollow = _ground(skin, Vector2(s * ex, by), Vector2(0.026, 0.010))
		brows.high = 0.0020
		var rise: float = (0.0040 if woman else 0.0046) + 0.0022 * _of(word, "brow_tilt") + (0.0020 if kind == "high" else 0.0)
		var thick: float = float({"thin": 0.0044, "high": 0.0050, "plain": 0.0062, "thick": 0.0078}[kind]) * (0.72 if woman else 1.0)
		var b0: Vector2 = Vector2(s * (ex - wide * 0.52), by - 0.0010)
		var b3: Vector2 = Vector2(s * (ex + wide * 0.66), by + rise * 0.45)
		brows.stroke(_curve(b0, b0.lerp(b3, 0.35) + Vector2(0, rise * 0.55), b0.lerp(b3, 0.68) + Vector2(0, rise), b3, 9), _swell(9, thick * 0.72, thick, 0.0006, 0.30), Vector2i(2, 1), 0.0)
	_nose_and_mouth(pen, skin, ey, word, woman, old_age)
	var bone: Array = [(pieces["eyes"] as Array)[Mesh.ARRAY_BONES], (pieces["eyes"] as Array)[Mesh.ARRAY_WEIGHTS]]
	made["face"] = joined(skin, _arrays(pen, 0.0, bone))
	made["eyes"] = _arrays(open, 5.0, bone)
	made["shut"] = _arrays(shut, 6.0, bone)
	made["brows"] = _arrays(brows, 8.0, bone)
	return made


static func _nose_and_mouth(pen: Pen, skin: Array, ey: float, word: String, woman: bool, old_age: float) -> void:
	# The tip of the nose is what stands out farthest below the eyes
	var tip: Vector3 = Vector3(0, 0, -1)
	for v: Vector3 in skin[Mesh.ARRAY_VERTEX]:
		if absf(v.x) < 0.006 and v.y < ey - 0.015 and v.y > ey - 0.060 and v.z > tip.z:
			tip = v
	var ny: float = tip.y - 0.0075
	pen.high = 0.0016
	pen.hollow = _ground(skin, Vector2(0, ny - 0.002), Vector2(0.012, 0.0045))
	# The side away from the light, down to the wing: without it a face has no middle
	pen.hollow = _ground(skin, Vector2(0.009, ny + 0.016), Vector2(0.006, 0.013))
	var top: float = ny + (0.022 if woman else 0.030)
	pen.shape([Vector2(0.0042, top), Vector2(0.0066, ny + 0.014), Vector2(0.0098, ny + 0.0045), Vector2(0.0086, ny), Vector2(0.0040, ny + 0.0008), Vector2(0.0050, ny + 0.0070), Vector2(0.0036, ny + 0.016)], Vector2i(1, 1), 0.0)
	pen.hollow = _ground(skin, Vector2(0, ny - 0.002), Vector2(0.012, 0.0045))
	# The shadow under it, and the nostrils
	pen.shape([Vector2(-0.0080, ny + 0.0010), Vector2(-0.0030, ny + 0.0016), Vector2(0.0030, ny + 0.0016), Vector2(0.0080, ny + 0.0010), Vector2(0.0040, ny - 0.0016), Vector2(-0.0040, ny - 0.0016)], Vector2i(1, 1), 0.0)
	for s: float in [-1.0, 1.0]:
		pen.stroke([Vector2(s * 0.0026, ny - 0.0004), Vector2(s * 0.0050, ny + 0.0006), Vector2(s * 0.0068, ny - 0.0002)] as PackedVector2Array, [0.0006, 0.0017, 0.0005] as PackedFloat32Array, Vector2i(1, 0), 0.0006)
	var my: float = ey - (0.0735 if woman else 0.0790)
	var half: float = (0.0165 if woman else 0.0195) * (1.0 + 0.12 * _of(word, "mouth"))
	pen.hollow = _ground(skin, Vector2(0, my), Vector2(0.024, 0.009))
	pen.high = 0.0026
	var full: float = (0.0050 if woman else 0.0026) * (1.0 + 0.3 * _of(word, "lips"))
	if woman:
		var upper: PackedVector2Array = [Vector2(-half * 0.92, my), Vector2(-half * 0.30, my + full * 0.72), Vector2(0, my + full * 0.50), Vector2(half * 0.30, my + full * 0.72), Vector2(half * 0.92, my)]
		pen.shape(upper, Vector2i(1, 1), 0.0)
		pen.shape([Vector2(-half * 0.80, my), Vector2(half * 0.80, my), Vector2(half * 0.38, my - full * 0.95), Vector2(-half * 0.38, my - full * 0.95)], Vector2i(1, 1), 0.0)
	else:
		pen.stroke(_curve(Vector2(-half * 0.42, my - 0.0070 - full), Vector2(-half * 0.15, my - 0.0082 - full), Vector2(half * 0.15, my - 0.0082 - full), Vector2(half * 0.42, my - 0.0070 - full), 5), _swell(5, 0.0004, 0.0018, 0.0004, 0.5), Vector2i(1, 1), 0.0)
	pen.stroke(_curve(Vector2(-half, my - 0.0004), Vector2(-half * 0.4, my - 0.0002), Vector2(half * 0.4, my - 0.0002), Vector2(half, my - 0.0004), 10), _swell(10, 0.0005, 0.0016, 0.0005, 0.5), Vector2i(1, 0), 0.0007)
	if old_age > 0.6:
		for s: float in [-1.0, 1.0]:
			var a: Vector2 = Vector2(s * 0.0170, ny - 0.001)
			pen.hollow = _ground(skin, a + Vector2(s * 0.004, -0.010), Vector2(0.010, 0.012))
			pen.stroke(_curve(a, a + Vector2(s * 0.005, -0.005), a + Vector2(s * 0.007, -0.011), a + Vector2(s * 0.0065, -0.018), 6), _swell(6, 0.0003, 0.0013, 0.0002, 0.4), Vector2i(1, 1), 0.0)


## The head of the model without the things that were stuck to it, and with this person's shape.
static func _skin(old: Array, ey: float, word: String, woman: bool) -> Array:
	var at: PackedVector3Array = (old[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var out: PackedVector3Array = (old[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var ink: PackedColorArray = (old[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	var index: PackedInt32Array = []
	var was: PackedInt32Array = old[Mesh.ARRAY_INDEX]
	for i: int in range(0, was.size(), 3):
		var c: Color = ink[was[i]]
		var ramp: int = roundi(c.r * 16.0)
		var step_: int = roundi(c.g * 16.0)
		if ramp == 1 and (step_ == 0 or step_ == 5):         # skin, and the balls of the eyes, which close the sockets
			index.append_array([was[i], was[i + 1], was[i + 2]])
	var jaw: float = 1.0 + (-0.10 if woman else -0.05) + 0.055 * _of(word, "jaw")
	var chin: float = (-0.0030 if woman else 0.0) + 0.0040 * _of(word, "chin")
	var broad: float = 1.0 + 0.025 * _of(word, "wide")
	var long: float = (-0.0010 if woman else 0.0) + 0.0016 * _of(word, "nose")
	for i: int in at.size():
		var v: Vector3 = at[i]
		ink[i] = Color(1.0 / 16.0, 0.0, 0.0)
		var low: float = smoothstep(ey - 0.020, ey - 0.095, v.y) * smoothstep(ey - 0.170, ey - 0.110, v.y) * smoothstep(-0.02, 0.05, v.z)
		var head: float = smoothstep(ey - 0.150, ey - 0.080, v.y)
		v.x *= lerpf(1.0, jaw, low) * lerpf(1.0, broad, head * smoothstep(ey + 0.03, ey - 0.02, v.y))
		v.y -= chin * low
		var nose: float = smoothstep(0.020, 0.006, absf(v.x)) * smoothstep(ey - 0.068, ey - 0.050, v.y) * smoothstep(ey - 0.010, ey - 0.035, v.y)
		v.z += nose * long
		at[i] = v
		# Light falls on it as on a simple shape: one clean edge of shadow in place of a dozen small ones
		var ball: Vector3 = Vector3(v.x * 1.15, (v.y - (ey - 0.015)) * 0.25, maxf(v.z, 0.0) + 0.030)
		out[i] = out[i].lerp(ball.normalized(), 0.82 * head).normalized()
	var made: Array = old.duplicate()
	made[Mesh.ARRAY_VERTEX] = at
	made[Mesh.ARRAY_NORMAL] = out
	made[Mesh.ARRAY_COLOR] = ink
	made[Mesh.ARRAY_INDEX] = index
	return made


## A gently curved plane through the skin round a place on the face, so that nothing drawn there follows every bump.
static func _ground(skin: Array, mid: Vector2, reach: Vector2) -> Array:
	var at: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = skin[Mesh.ARRAY_INDEX]
	var near: Array[PackedVector3Array] = []
	var x0: float = mid.x - reach.x - 0.016
	var x1: float = mid.x + reach.x + 0.016
	var y0: float = mid.y - reach.y - 0.016
	var y1: float = mid.y + reach.y + 0.016
	for i: int in range(0, index.size(), 3):
		var a: Vector3 = at[index[i]]
		if a.z < 0.05 or a.x < x0 or a.x > x1 or a.y < y0 or a.y > y1:
			continue
		near.append(PackedVector3Array([a, at[index[i + 1]], at[index[i + 2]]]))
	var rows: Array[PackedFloat64Array] = []
	var goal: PackedFloat64Array = []
	for i: int in 6:
		for j: int in 5:
			var p: Vector2 = mid + Vector2((i - 2.5) / 2.5 * reach.x, (j - 2) / 2.0 * reach.y)
			var z: float = -INF
			for t: PackedVector3Array in near:
				var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(p.x, p.y, 1.0), Vector3.FORWARD, t[0], t[1], t[2])
				if hit != null:
					z = maxf(z, (hit as Vector3).z)
			if z > -1.0:
				var x: float = p.x - mid.x
				var y: float = p.y - mid.y
				rows.append(PackedFloat64Array([1.0, x, y, x * x, x * y, y * y]))
				goal.append(z)
	var c: PackedFloat64Array = _fit(rows, goal)
	# In front of all of it, not half sunk in
	var most: float = 0.0
	for i: int in rows.size():
		var here: float = 0.0
		for q: int in 6:
			here += rows[i][q] * c[q]
		most = maxf(most, goal[i] - here)
	c[0] += minf(most, 0.007)
	return [mid, c]


## Least squares with six unknowns.
static func _fit(rows: Array[PackedFloat64Array], goal: PackedFloat64Array) -> PackedFloat64Array:
	var m: Array[PackedFloat64Array] = []
	var size: PackedFloat64Array = [1.0, 0.01, 0.01, 0.0001, 0.0001, 0.0001]
	for i: int in 6:
		var line: PackedFloat64Array = []
		line.resize(7)
		for r: int in rows.size():
			for j: int in 6:
				line[j] += rows[r][i] / size[i] * rows[r][j] / size[j]
			line[6] += rows[r][i] / size[i] * goal[r]
		line[i] += 0.001
		m.append(line)
	for i: int in 6:
		for r: int in 6:
			if r != i:
				var f: float = m[r][i] / m[i][i]
				var line: PackedFloat64Array = m[r]
				for j: int in 7:
					line[j] -= f * m[i][j]
				m[r] = line
	var out: PackedFloat64Array = []
	for i: int in 6:
		out.append(m[i][6] / m[i][i] / size[i])
	return out


static func _arrays(pen: Pen, moves: float, bone: Array) -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	var n: int = pen.at.size()
	var each: int = 4
	var ids: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	for i: int in n:
		pen.ink[i].b = moves / 16.0
		uv.append(Vector2(pen.at[i].x, pen.at[i].y))
		uv2.append(Vector2(pen.at[i].z, 0.0))
		for j: int in each:
			ids.append(int(bone[0][j]))
			weights.append(float(bone[1][j]))
	a[Mesh.ARRAY_VERTEX] = pen.at
	a[Mesh.ARRAY_NORMAL] = pen.out
	a[Mesh.ARRAY_COLOR] = pen.ink
	a[Mesh.ARRAY_BONES] = ids
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = pen.index
	return a


static func joined(a: Array, b: Array) -> Array:
	var out: Array = a.duplicate()
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var index: PackedInt32Array = (b[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	for i: int in index.size():
		index[i] += n
	for what: int in Mesh.ARRAY_MAX:
		if a[what] == null or b[what] == null:
			continue
		var both: Variant = a[what].duplicate()
		both.append_array(index if what == Mesh.ARRAY_INDEX else b[what])
		out[what] = both
	return out


## A collar round the foot of the neck, where the cloth of the model ends in torn corners. bones: neck, chest.
static func collar(pieces: Dictionary, ramp: int, bones: Vector2i, woman: bool) -> Array:
	var eyes: PackedVector3Array = (pieces["eyes"] as Array)[Mesh.ARRAY_VERTEX]
	var ey: float = eyes[0].y
	var foot: float = ey - (0.150 if woman else 0.160)
	var box: AABB = AABB()
	var first: bool = true
	for v: Vector3 in (pieces["face"] as Array)[Mesh.ARRAY_VERTEX]:
		if absf(v.y - foot - 0.02) < 0.018 and absf(v.x) < 0.075:
			box = AABB(v, Vector3.ZERO) if first else box.expand(v)
			first = false
	var mid: Vector3 = box.get_center()
	var pen: Pen = Pen.new()
	var around: int = 24
	var rings: Array = [[2.30, -0.046], [2.02, -0.012], [1.62, 0.010], [1.34, 0.036], [1.18, 0.040], [1.04, 0.004]]
	for r: Array in rings:
		for i: int in around:
			var way: Vector2 = Vector2(sin(TAU * i / around), cos(TAU * i / around))
			# Lower in front, where it opens, and high at the back
			pen.at.append(Vector3(mid.x + way.x * box.size.x * 0.5 * r[0], foot + float(r[1]) - 0.020 * way.y, mid.z + way.y * box.size.z * 0.5 * r[0]))
			pen.out.append(Vector3(way.x, 0.45, way.y).normalized())
			pen.ink.append(Color(ramp / 16.0, 0.0, 0.0))
	for j: int in rings.size() - 1:
		for i: int in around:
			var a: int = j * around + i
			var b: int = j * around + (i + 1) % around
			pen.index.append_array([a, a + around, b, b, a + around, b + around])
	return _arrays(pen, 0.0, [PackedInt32Array([bones.x, bones.y, 0, 0]), PackedFloat32Array([0.4, 0.6, 0.0, 0.0])])
