class_name LiveBuild extends RefCounted
## The build of a live figure: how thin or heavy, how strong, and hems where the cloth of the model ends in torn corners.
## Shoulders come in by moving the arms on the skeleton (LiveFigures._make), so that hands and weapons stay together.

const TRUNK: Array[StringName] = [&"pelvis", &"spine_01", &"spine_02", &"spine_03"]
const LIMBS: Array = [[&"upperarm_l", &"lowerarm_l"], [&"lowerarm_l", &"hand_l"], [&"upperarm_r", &"lowerarm_r"], [&"lowerarm_r", &"hand_r"]]
const PARTS: int = 14                 # how finely a limb is looked at
const AROUND: int = 12


## heavy: -1 thin to 1 heavy. strong: 0 to 1. Gives the arrays anew.
static func shaped(piece: Array, skin: Skin, heavy: float, strong: float, pads: bool) -> Array:
	var out: Array = piece.duplicate()
	var at: PackedVector3Array = (piece[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var bones: PackedInt32Array = piece[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = piece[Mesh.ARRAY_WEIGHTS]
	var each: int = bones.size() / at.size()
	var what: PackedInt32Array = []             # 1 trunk, 2 arm, 3 leg
	var from: PackedVector3Array = []
	for i: int in skin.get_bind_count():
		var called: StringName = skin.get_bind_name(i)
		var text: String = String(called)
		what.append(1 if called in TRUNK else 2 if text.begins_with("upperarm") else 3 if text.begins_with("thigh") else 0)
		from.append(skin.get_bind_pose(i).affine_inverse().origin)
	var middle: float = 0.0
	for i: int in from.size():
		if skin.get_bind_name(i) == &"spine_02":
			middle = from[i].z
	var wide: float = 0.055 * heavy + 0.030 * strong - 0.045
	var deep: float = 0.10 * heavy - 0.02
	for i: int in at.size():
		var trunk: float = 0.0
		var arm: float = 0.0
		var shoulder: Vector3 = Vector3.ZERO
		for j: int in each:
			var b: int = bones[i * each + j]
			var w: float = weights[i * each + j]
			if what[b] == 1 or what[b] == 3: trunk += w * (1.0 if what[b] == 1 else 0.5)
			elif what[b] == 2:
				arm += w
				shoulder = from[b]
		at[i].x *= 1.0 + wide * trunk
		at[i].z += (at[i].z - middle) * deep * trunk
		if pads and arm > 0.5:                  # shoulder plates like footballs are what made everybody a wardrobe
			at[i] = shoulder + (at[i] - shoulder) * 0.84
	out[Mesh.ARRAY_VERTEX] = at
	return out


## Bands over the places where one cloth of an arm ends and another, or the skin, begins. Empty when there are none.
static func hems(piece: Array, skin: Skin) -> Array:
	var at: PackedVector3Array = piece[Mesh.ARRAY_VERTEX]
	var ink: PackedColorArray = piece[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = piece[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = piece[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = piece[Mesh.ARRAY_INDEX]
	var each: int = bones.size() / at.size()
	var named: Dictionary = {}
	for i: int in skin.get_bind_count():
		named[skin.get_bind_name(i)] = i
	var all: Array = []
	for limb: Array in LIMBS:
		var bone: int = named.get(limb[0], -1)
		if bone < 0 or not named.has(limb[1]):
			continue
		var a: Vector3 = skin.get_bind_pose(bone).affine_inverse().origin
		var b: Vector3 = skin.get_bind_pose(named[limb[1]]).affine_inverse().origin
		var way: Vector3 = b - a
		var seen: Array[Dictionary] = []
		var wide: PackedFloat32Array = []
		wide.resize(PARTS)
		for n: int in PARTS:
			seen.append({})
		for i: int in range(0, index.size(), 3):
			var v: int = index[i]
			var much: float = 0.0
			for j: int in each:
				if bones[v * each + j] == bone:
					much = weights[v * each + j]
			if much < 0.5:
				continue
			var p: Vector3 = (at[v] + at[index[i + 1]] + at[index[i + 2]]) / 3.0
			var t: float = (p - a).dot(way) / way.length_squared()
			if t < 0.0 or t >= 1.0:
				continue
			var n: int = int(t * PARTS)
			var ramp: int = roundi(ink[v].r * 16.0)
			var r: float = (p - a - way * t).length()
			if r > 0.075:                       # a plate, not a sleeve
				continue
			var size: float = (at[index[i + 1]] - at[v]).cross(at[index[i + 2]] - at[v]).length()
			var got: Vector2 = seen[n].get(ramp, Vector2.ZERO)
			seen[n][ramp] = Vector2(got.x + size, maxf(got.y, r))
			wide[n] = maxf(wide[n], r)
		var last: int = -1
		for n: int in PARTS:
			var most: int = -1
			var outer: float = 0.0
			for ramp: int in seen[n]:           # what lies on the outside is what is seen
				var got: Vector2 = seen[n][ramp]
				if got.y > outer + 0.002 or (got.y > outer - 0.002 and most >= 0 and got.x > (seen[n][most] as Vector2).x):
					most = ramp
					outer = got.y
			if most < 0:
				continue
			if last >= 0 and most != last and n >= PARTS * 0.3 and n < PARTS - 1:
				var cloth: int = last if last != 1 else most
				all = _band(all, a + way * (n / float(PARTS)) - way.normalized() * 0.018, way.normalized(), maxf(wide[n], wide[n - 1]) + 0.007, cloth, bone)
				break                           # one hem to a limb: what comes after it is the same torn edge again
			last = most
	return all


static func _band(all: Array, mid: Vector3, way: Vector3, r: float, ramp: int, bone: int) -> Array:
	var side: Vector3 = way.cross(Vector3.FORWARD).normalized()
	var other: Vector3 = way.cross(side).normalized()
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	var at: PackedVector3Array = []
	var out: PackedVector3Array = []
	var ink: PackedColorArray = []
	var ids: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var index: PackedInt32Array = []
	var rows: Array = [[-0.034, 0.90], [-0.030, 1.0], [0.028, 1.03], [0.033, 0.90]]
	for row: Array in rows:
		for i: int in AROUND:
			var o: Vector3 = side * cos(TAU * i / AROUND) + other * sin(TAU * i / AROUND)
			at.append(mid + way * float(row[0]) + o * r * float(row[1]))
			out.append(o)
			ink.append(Color(ramp / 16.0, 0.0, 0.0))
			ids.append_array([bone, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
			uv.append(Vector2(at[-1].x, at[-1].y))
			uv2.append(Vector2(at[-1].z, 0.0))
	for j: int in rows.size() - 1:
		for i: int in AROUND:
			var p: int = j * AROUND + i
			var q: int = j * AROUND + (i + 1) % AROUND
			var right: bool = (at[p + AROUND] - at[p]).cross(at[q] - at[p]).dot(out[p]) < 0.0
			index.append_array([p, p + AROUND, q, q, p + AROUND, q + AROUND] if right else [p, q, p + AROUND, q, q + AROUND, p + AROUND])
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = out
	a[Mesh.ARRAY_COLOR] = ink
	a[Mesh.ARRAY_BONES] = ids
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = index
	return a if all.is_empty() else LiveFace.joined(all, a)
