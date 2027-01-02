class_name LiveMarks extends RefCounted
## What a life leaves on a body, as pieces like any other: linen round what never healed, and a strip of cloth in the colour of whoever
## had this before. Made from the skeleton, so that it fits everybody. Blue of the vertex colour: 9 is the keepsake's colour, 10 is linen.

const KEEP: float = 15.0 / 16.0
const LINEN: float = 1.0
const AROUND: int = 14
## [from, to, how far along, least radius, half width in radians, height]
const PATCHES: Array = [["thigh_r", "calf_r", 0.42, 0.085, 0.75, 0.11], ["spine_02", "spine_03", 0.6, 0.15, 0.42, 0.10], ["upperarm_r", "lowerarm_r", 0.45, 0.06, 0.9, 0.09]]


## worn: what they have on, as mesh arrays: linen goes over it. head: a face and its eyes as mesh arrays, when they are not the usual ones.
static func piece(k: LiveFigures.Kind, called: String, weapon: String, tip: Vector3, worn: Array, head: Array = []) -> Array:
	var out: Array = []
	var fine: bool = k.pieces.has("skin_neck")          # of StarLook: read by another shader, which needs other colours
	if weapon.contains(":"):
		weapon = weapon.get_slice(":", 1).trim_prefix("main_")
	weapon = weapon.trim_prefix("star_").trim_suffix("_great")
	match called:
		"patch1", "patch2", "patch3":         # cloth of another colour, sewn where it tore: thigh, then chest, then arm
			for i: int in int(called.right(1)):
				out = _patch(out, k, worn, PATCHES[i])
		"hand":                              # the grip that never came back: bound from the knuckles to the middle of the forearm
			out = _wound(out, k, worn, "lowerarm_r", "hand_r", [0.56, 0.70, 0.84, 0.98], 0.040)
		"arm":                               # burned: the whole other arm
			out = _wound(out, k, worn, "upperarm_l", "lowerarm_l", [0.48, 0.62, 0.76, 0.90], 0.056)
			out = _wound(out, k, worn, "lowerarm_l", "hand_l", [0.16, 0.34, 0.52, 0.70, 0.88], 0.046)
		"leg":
			out = _wound(out, k, worn, "thigh_l", "calf_l", [0.66, 0.78, 0.90], 0.078)
			out = _wound(out, k, worn, "calf_l", "foot_l", [0.06, 0.18], 0.068)
		"chest":
			out = _round_chest(out, k, worn)
		"scar":
			out = _scar(out, k, head[0] if not head.is_empty() else k.pieces["face"], head[1] if not head.is_empty() else k.pieces["eyes"])
		"keep":
			out = _ribbon(out, k, weapon, tip)
		"band":
			out = _armband(out, k, worn)
		"odd_scarf", "odd_roll", "odd_plume", "odd_sash", "odd_sleeve":
			out = _odd(out, k, worn, called)
	if fine and not out.is_empty():          # B 2 in star_fight: R says linen, the colour of whoever had it, or a scar
		var ink: Color = Color(({"keep": 1.5, "band": 1.5, "scar": 2.5}.get(called, 1.5 if called.begins_with("odd_") else 0.5)) / 16.0, 0.0, 2.5 / 16.0)
		var colors: PackedColorArray = out[Mesh.ARRAY_COLOR]
		colors.fill(ink)
		out[Mesh.ARRAY_COLOR] = colors
	return out


static func _bone(k: LiveFigures.Kind, called: String) -> int:
	for i: int in k.skin.get_bind_count():
		if k.skin.get_bind_name(i) == StringName(called):
			return i
	return -1


static func _at(k: LiveFigures.Kind, called: String) -> Vector3:
	return k.skin.get_bind_pose(_bone(k, called)).affine_inverse().origin


## How far out from a limb their clothes go at some place along it, across and deep. least: when nothing is there.
static func _fit(k: LiveFigures.Kind, worn: Array, bone: int, mid: Vector3, way: Vector3, least: float) -> Vector2:
	var side: Vector3 = _across(way)
	var other: Vector3 = way.cross(side).normalized()
	var far: Vector2 = Vector2(least, least)
	var trunk: Array = [] if way != Vector3.UP else [_bone(k, "spine_01"), _bone(k, "spine_02"), _bone(k, "spine_03")]
	for a: Array in worn:
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var each: int = bones.size() / at.size()
		for i: int in at.size():
			var off: Vector3 = at[i] - mid
			if absf(off.dot(way)) > 0.045:
				continue
			for j: int in each:
				if (bones[i * each + j] == bone or trunk.has(bones[i * each + j])) and weights[i * each + j] > 0.4:
					far.x = maxf(far.x, absf(off.dot(side)))
					far.y = maxf(far.y, absf(off.dot(other)))
	return far + Vector2(0.014, 0.014)


## Bands round a limb, each a little askew, as somebody winds them who has done it often.
static func _wound(all: Array, k: LiveFigures.Kind, worn: Array, from: String, to: String, where: Array, least: float) -> Array:
	var a: Vector3 = _at(k, from)
	var b: Vector3 = _at(k, to)
	var way: Vector3 = (b - a).normalized()
	for i: int in where.size():
		var mid: Vector3 = a.lerp(b, where[i])
		var slant: Vector3 = (way + _across(way) * (0.20 if i % 2 == 0 else -0.16)).normalized()
		all = _hoop(all, mid, slant, _fit(k, worn, _bone(k, from), mid, way, least), 0.046, LINEN, _bone(k, from))
	return all


## A square of other cloth on the front of a limb or of the body.
static func _patch(all: Array, k: LiveFigures.Kind, worn: Array, at: Array) -> Array:
	var bone: int = _bone(k, at[0])
	var a: Vector3 = _at(k, at[0])
	var b: Vector3 = _at(k, at[1])
	var trunk: bool = str(at[0]).begins_with("spine")
	var way: Vector3 = Vector3.UP if trunk else (b - a).normalized()
	var mid: Vector3 = a.lerp(b, at[2])
	var r: Vector2 = _fit(k, worn, bone, mid, way, at[3]).min(Vector2(at[3], at[3]) * 1.15)      # lies on the sleeve, not out where the armpit is
	var side: Vector3 = _across(way)
	var other: Vector3 = way.cross(side).normalized()
	var front: float = atan2(Vector3.BACK.dot(other) / r.y, Vector3.BACK.dot(side) / r.x)      # the figure looks along +z
	var pts: PackedVector3Array = []
	var out: PackedVector3Array = []
	var index: PackedInt32Array = []
	for row: float in [-0.5, 0.5]:
		for i: int in 5:
			var turn: float = front + (i / 4.0 - 0.5) * 2.0 * float(at[4])
			var o: Vector3 = side * cos(turn) * minf(r.x, 0.24) + other * sin(turn) * minf(r.y, 0.22)
			pts.append(mid + way * float(at[5]) * row + o * 1.04)
			out.append(o.normalized())
	for i: int in 4:
		var right: bool = (pts[i + 5] - pts[i]).cross(pts[i + 1] - pts[i]).dot(out[i]) < 0.0
		index.append_array([i, i + 5, i + 1, i + 1, i + 5, i + 6] if right else [i, i + 1, i + 5, i + 1, i + 6, i + 5])
	return _add(all, pts, out, index, Color(1.0 / 16.0, 0.0, LINEN), bone)


static func _round_chest(all: Array, k: LiveFigures.Kind, worn: Array) -> Array:
	var c: Vector3 = _at(k, "spine_03")
	for i: int in 3:
		var bone: int = _bone(k, "spine_02" if i == 0 else "spine_03")
		var mid: Vector3 = c + Vector3(0, -0.085 + 0.055 * i, 0.012)
		var r: Vector2 = _fit(k, worn, bone, mid, Vector3.UP, 0.13)
		all = _hoop(all, mid, Vector3(0.12 if i % 2 == 0 else -0.08, 1, 0).normalized(), Vector2(minf(r.x, 0.26), minf(r.y, 0.23)), 0.052, LINEN, bone)
	return all


## From the brow over the cheek. Broad for a scar: it has to be seen from where the Master stands.
static func _scar(all: Array, k: LiveFigures.Kind, face: Array, both: Array) -> Array:
	var at: PackedVector3Array = face[Mesh.ARRAY_VERTEX]
	var eye: Vector3 = Vector3.ZERO
	var eyes: PackedVector3Array = both[Mesh.ARRAY_VERTEX]
	var n: int = 0
	for v: Vector3 in eyes:
		if v.x > 0.0:
			eye += v
			n += 1
	eye /= maxf(1.0, n)
	var line: PackedVector3Array = []
	for i: int in 6:
		var x: float = eye.x + lerpf(-0.012, 0.020, i / 5.0)
		var y: float = eye.y + lerpf(0.040, -0.052, i / 5.0)
		var front: float = -INF
		for v: Vector3 in at:                # the skin under it
			if Vector2(v.x - x, v.y - y).length() < 0.011:
				front = maxf(front, v.z)
		if front > eye.z - 0.05:
			line.append(Vector3(x, y, front + 0.0022))
	if line.size() < 2:
		return all
	var pts: PackedVector3Array = []
	var index: PackedInt32Array = []
	for i: int in line.size():
		var half: float = 0.0080 * (0.35 if i == 0 or i == line.size() - 1 else 1.0)
		pts.append_array([line[i] - Vector3(half, 0, 0), line[i] + Vector3(half, 0, 0)])
		if i > 0:
			index.append_array([2 * i - 2, 2 * i - 1, 2 * i, 2 * i, 2 * i - 1, 2 * i + 1])
	return _add(all, pts, [], index, Color(1.0 / 16.0, 1.0 / 16.0, 0.0), _bone(k, "head"))


## The one thing somebody has that nobody beside them has, large enough to be told from where the Master looks down. See Carriage.odd.
static func _odd(all: Array, k: LiveFigures.Kind, worn: Array, what: String) -> Array:
	match what:
		"odd_scarf":                         # wound twice, its ends down the back
			var neck: Vector3 = _at(k, "neck_01")
			var chest: int = _bone(k, "spine_03")
			all = _hoop(all, neck + Vector3(0, 0.030, 0.004), Vector3(0.10, 1, -0.12).normalized(), Vector2(0.088, 0.090), 0.062, KEEP, chest)
			all = _hoop(all, neck + Vector3(0, -0.012, 0.006), Vector3(-0.10, 1, -0.18).normalized(), Vector2(0.118, 0.112), 0.066, KEEP, chest)
			return _ends(all, neck + Vector3(0.05, 0.0, -0.115), Vector3(0.12, -1, -0.30).normalized(), Vector3(0, 0, -1), 0.46, chest)
		"odd_roll":                          # a blanket, rolled and carried across the back
			var back: Vector3 = _at(k, "spine_03")
			var deep: float = _fit(k, worn, _bone(k, "spine_03"), back, Vector3.UP, 0.12).y
			for i: int in 5:
				all = _hoop(all, back + Vector3((i - 2) * 0.094, 0.075, -minf(deep, 0.17) - 0.055), Vector3.RIGHT, Vector2.ONE * (0.082 if i % 2 == 0 else 0.074), 0.098, KEEP, _bone(k, "spine_03"))
			return all
		"odd_plume":                         # two long feathers behind the ear
			var head: Vector3 = _at(k, "head")
			for f: Array in [[Vector3(-0.35, 1, -0.55), 0.30], [Vector3(-0.60, 0.8, -0.60), 0.24]]:
				var way: Vector3 = (f[0] as Vector3).normalized()
				var wide: Vector3 = way.cross(Vector3(0.9, 0.2, 0.3)).normalized()
				var from: Vector3 = head + Vector3(-0.088, 0.095, -0.015)
				var pts: PackedVector3Array = []
				var index: PackedInt32Array = []
				for i: int in 5:
					var half: float = [0.006, 0.026, 0.032, 0.024, 0.003][i]
					var at: Vector3 = from + way * float(f[1]) * i / 4.0 + Vector3(0, -0.05, -0.03) * pow(i / 4.0, 2.0)
					pts.append_array([at - wide * half, at + wide * half])
					if i > 0:
						index.append_array([2 * i - 2, 2 * i - 1, 2 * i, 2 * i, 2 * i - 1, 2 * i + 1])
				all = _add(all, pts, [], index, Color(1.0 / 16.0, 0.0, KEEP), _bone(k, "head"))
			return all
		"odd_sash":                          # broad round the waist, and long at the side
			var low: int = _bone(k, "spine_01")
			var waist: Vector3 = _at(k, "spine_01") + Vector3(0, 0.02, 0)
			var r: Vector2 = _fit(k, worn, low, waist, Vector3.UP, 0.12).min(Vector2(0.20, 0.17))
			all = _hoop(all, waist, Vector3(0.10, 1, 0).normalized(), r, 0.115, KEEP, low)
			return _ends(all, waist + Vector3(r.x * 0.72, -0.03, r.y * 0.72), Vector3(0.10, -1, 0.10).normalized(), Vector3(0, 0, 1), 0.52, _bone(k, "pelvis"))
		"odd_sleeve":                        # cloth wound round the whole of one upper arm
			return _dyed(_wound(all, k, worn, "upperarm_r", "lowerarm_r", [0.34, 0.46, 0.58, 0.70], 0.058))
	return all


static func _dyed(a: Array) -> Array:
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i: int in c.size():
		c[i].b = KEEP
	a[Mesh.ARRAY_COLOR] = c
	return a


## Armour that was somebody's: round the arm.
static func _armband(all: Array, k: LiveFigures.Kind, worn: Array) -> Array:
	var up: Vector3 = _at(k, "upperarm_l")
	var arm: Vector3 = (_at(k, "lowerarm_l") - up).normalized()
	var round: Vector3 = up.lerp(_at(k, "lowerarm_l"), 0.56)
	all = _hoop(all, round, arm, _fit(k, worn, _bone(k, "upperarm_l"), round, arm, 0.055), 0.060, KEEP, _bone(k, "upperarm_l"))
	return _ends(all, round + Vector3(0.06, 0, 0), Vector3(0.25, -1, -0.15).normalized(), Vector3(0, 0, 1), 0.24, _bone(k, "upperarm_l"))


## A weapon that was somebody's: tied at the guard, or under the head of a pole, with two long ends.
static func _ribbon(all: Array, k: LiveFigures.Kind, weapon: String, tip: Vector3) -> Array:
	if weapon == "" or not tip.is_finite():
		return _armband(all, k, [])
	var left: bool = weapon == "bow"
	var hand: Vector3 = _at(k, "hand_l" if left else "hand_r")
	var way: Vector3 = (tip - hand).normalized()
	var knot: Vector3 = hand.lerp(tip, 0.70) if LiveFigures.POLES.has(weapon) else hand + way * 0.16
	var side: Vector3 = _across(way)
	all = _hoop(all, knot, way, Vector2(0.046, 0.046), 0.040, KEEP, _bone(k, "hand_l" if left else "hand_r"))
	return _ends(all, knot + side * 0.03, (-way * 0.35 + side).normalized(), way.cross(side).normalized(), 0.42, _bone(k, "hand_l" if left else "hand_r"))


## Any way across, the same one every time.
static func _across(way: Vector3) -> Vector3:
	var out: Vector3 = way.cross(Vector3.FORWARD)
	return out.normalized() if out.length_squared() > 0.01 else way.cross(Vector3.UP).normalized()


## Two loose ends. Their normal says which way they were cut and UV2.y how far along a corner is: the shader lets them hang from there.
static func _ends(all: Array, from: Vector3, way: Vector3, flat: Vector3, long: float, bone: int) -> Array:
	var across: Vector3 = way.cross(flat).normalized()
	for e: int in 2:
		var pts: PackedVector3Array = []
		var index: PackedInt32Array = []
		var along: PackedFloat32Array = []
		var out: PackedVector3Array = []
		var wide: Vector3 = across if e == 0 else (across + flat * 1.4).normalized()
		for i: int in 5:
			var u: float = i / 4.0 * long * (1.0 if e == 0 else 0.72)
			var half: float = lerpf(0.022, 0.042, i / 4.0)
			for side: float in [-1.0, 1.0]:
				pts.append(from + way * u + wide * half * side + flat * 0.02 * e)
				along.append(u - (0.05 if i == 4 and side < 0.0 else 0.0))
				out.append(way)
			if i > 0:
				index.append_array([2 * i - 2, 2 * i - 1, 2 * i, 2 * i, 2 * i - 1, 2 * i + 1])
		all = _add(all, pts, out, index, Color(1.0 / 16.0, 0.0, KEEP), bone, along)
	return all


static func _hoop(all: Array, mid: Vector3, way: Vector3, r: Vector2, high: float, cloth: float, bone: int) -> Array:
	var side: Vector3 = _across(way)
	var other: Vector3 = way.cross(side).normalized()
	var pts: PackedVector3Array = []
	var out: PackedVector3Array = []
	var index: PackedInt32Array = []
	for row: Array in [[-0.5, 0.93], [-0.35, 1.0], [0.35, 1.0], [0.5, 0.93]]:
		for i: int in AROUND:
			var o: Vector3 = side * cos(TAU * i / AROUND) * r.x + other * sin(TAU * i / AROUND) * r.y
			pts.append(mid + way * high * float(row[0]) + o * float(row[1]))
			out.append(o.normalized())
	for j: int in 3:
		for i: int in AROUND:
			var p: int = j * AROUND + i
			var q: int = j * AROUND + (i + 1) % AROUND
			var right: bool = (pts[p + AROUND] - pts[p]).cross(pts[q] - pts[p]).dot(out[p]) < 0.0
			index.append_array([p, p + AROUND, q, q, p + AROUND, q + AROUND] if right else [p, q, p + AROUND, q, q + AROUND, p + AROUND])
	return _add(all, pts, out, index, Color(1.0 / 16.0, 0.0, cloth), bone)


static func _add(all: Array, pts: PackedVector3Array, out: PackedVector3Array, index: PackedInt32Array, ink: Color, bone: int, along: PackedFloat32Array = []) -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	var inks: PackedColorArray = []
	var ids: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	if out.is_empty():
		var n: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
		for i: int in pts.size():
			out.append(n)
	for i: int in pts.size():
		var v: Vector3 = pts[i]
		inks.append(ink)
		ids.append_array([bone, 0, 0, 0])
		weights.append_array([1.0, 0.0, 0.0, 0.0])
		uv.append(Vector2(v.x, v.y))
		uv2.append(Vector2(v.z, along[i] if not along.is_empty() else 0.0))
	a[Mesh.ARRAY_VERTEX] = pts
	a[Mesh.ARRAY_NORMAL] = out
	a[Mesh.ARRAY_COLOR] = inks
	a[Mesh.ARRAY_BONES] = ids
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = index
	return a if all.is_empty() else LiveFace.joined(all, a)
