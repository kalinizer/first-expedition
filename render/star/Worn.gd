class_name Worn extends RefCounted
## Hats, brow bands, shoulder plates and ornaments of the ten peoples on somebody finely made. Carved by tools/figures/worn.py into one file, each
## piece in its own space: from the middle of the head, from the shoulder joint, or from the plane it lies on. Each hangs on one bone and never bends.
## Only pictures read any of this.

const FILE: String = "res://assets/star/worn.glb"
## What can be chosen. Left out of the forty: masks that hide a face, and what was too heavy for its place.
const HEADS: Array = ["none", "courts_hat", "courts_mask", "gates_helmet", "pulo_hat", "longship_helm", "longship_brow", "riders_cap", "river_crown", "river_diadem",
	"rings_cheeks", "forum_helm", "forum_cheekguard", "terraces_cap", "terraces_brow", "gardens_veil", "gardens_turban", "pulo_mask", "rings_hood"]
const PLATES: Array = ["none", "courts_plate", "gates_plate", "pulo_plate", "longship_plate", "riders_plate", "river_plate", "rings_plate", "forum_plate", "gardens_plate"]
const TOKENS: Array = ["none", "courts_token", "gates_knot", "longship_brooch", "riders_straps", "river_pectoral", "rings_pin", "forum_buckle", "terraces_tupu", "gardens_drop"]
## ornament -> [bone, across in metres, height as a share of the way from the hips to the neck, size]
const LIES: Dictionary = {"courts_token": ["pelvis", 0.085, 0.00, 0.9], "gates_knot": ["pelvis", -0.07, 0.06, 0.8], "longship_brooch": ["spine_03", 0.085, 0.72, 0.62], "riders_straps": ["pelvis", 0.0, 0.07, 1.0],
	"river_pectoral": ["spine_03", 0.0, 0.66, 1.0], "rings_pin": ["spine_03", 0.08, 0.70, 0.75], "forum_buckle": ["pelvis", 0.0, 0.07, 1.0], "terraces_tupu": ["spine_03", 0.07, 0.68, 0.8], "gardens_drop": ["pelvis", 0.09, 0.02, 0.9]}

## These go round the hair, not round the head: wider, or the brow would be bare above and under them.
const BANDS: Array = ["courts_mask", "longship_brow", "river_diadem", "rings_cheeks", "forum_cheekguard", "terraces_brow", "gardens_veil", "pulo_mask"]

static var _carved: Dictionary = {}          # piece -> arrays as they were carved
static var _room: Dictionary = {}            # piece -> how far its inside is, every way
static var _round: int = 1
static var _high: int = 1


static func here() -> bool:
	return ResourceLoader.exists(FILE)


## Reads the file. On the main thread and before anybody sews: asking the engine for a mesh from a worker waits for the main thread, and if that one
## waits for the worker, the game stands still for ever.
static func ready() -> void:
	if not _carved.is_empty() or not here():
		return
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		push_error("The hats have to be read before anybody sews")
		return
	var all: Dictionary = {}
	var one: Node = (load(FILE) as PackedScene).instantiate()
	for m: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		all[String(m.name)] = m.mesh.surface_get_arrays(0)
	one.free()
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE.replace(".glb", ".json")))
	_round = int(told["round"])
	_high = int(told["high"])
	for n: String in told["room"]:
		_room[n] = Marshalls.base64_to_raw(told["room"][n])
	_carved = all


static func carved(piece: String) -> Array:
	ready()
	return _carved[piece]


## "worn:<piece>" or "worn:<piece>:l" for each thing this look has on.
static func pieces(d: PackedByteArray) -> Array[String]:
	var out: Array[String] = []
	if not here():
		return out
	var head: String = StarLook.pick(d, "headgear")
	if head != "none":
		out.append("worn:" + head)
	var plate: String = StarLook.pick(d, "plates")
	for side: String in ["left", "right"]:
		if plate != "none" and StarLook.pick(d, "shoulders") in [side, "both"]:
			out.append("worn:%s:%s" % [plate, side[0]])
	var token: String = StarLook.pick(d, "token")
	if token != "none":
		out.append("worn:" + token)
	return out


## The clothes an ornament lies on.
static func under(k: LiveFigures.Kind, names: Array[String], called: String) -> Array:
	if not LIES.has(called.get_slice(":", 1)):
		return []
	return names.filter(func(n: String) -> bool: return k.pieces.has(n) and ["wear_coat", "wear_vest", "wear_under", "wear_belt", "folk_"].any(func(w: String) -> bool: return n.begins_with(w))).map(func(n: String) -> Array: return k.pieces[n])


## "" for what is not a worn thing.
static func bone_of(called: String) -> String:
	if not called.begins_with("worn:"):
		return ""
	var piece: String = called.get_slice(":", 1)
	if piece in PLATES:
		return "upperarm_" + called.get_slice(":", 2)
	return str(LIES[piece][0]) if LIES.has(piece) else "head"


static func rest_of(k: LiveFigures.Kind, bone: String) -> Transform3D:
	for i: int in k.skin.get_bind_count():
		if k.skin.get_bind_name(i) == StringName(bone):
			return k.skin.get_bind_pose(i).affine_inverse()
	return Transform3D.IDENTITY


## The middle of the head and how large it is, beside the one everything was carved for.
static func head_of(k: LiveFigures.Kind, piece: String = "") -> Transform3D:
	var at: Vector3 = rest_of(k, "head").origin
	var size: float = (0.985 if k.woman else 1.04) * (1.15 if piece in BANDS else 1.0)
	return Transform3D(Basis.from_scale(Vector3(size, size, size)), at + (Vector3(0, 0.064, -0.020) if k.woman else Vector3(0, 0.060, -0.022)))


## Where a piece goes on a body at rest. over: what it lies on.
static func place(k: LiveFigures.Kind, called: String, over: Array = []) -> Transform3D:
	var piece: String = called.get_slice(":", 1)
	if piece in HEADS:
		return head_of(k, piece)
	if piece in PLATES:
		var side: String = called.get_slice(":", 2)
		var out: float = 1.0 if side == "l" else -1.0
		var size: float = 0.90 if k.woman else 1.02
		# carved for an arm that hangs: at rest the arms are held away from the body
		var turned: Basis = Basis(Vector3.BACK, deg_to_rad(36.0) * out) * Basis.from_scale(Vector3(size, size, size))
		if out < 0.0:
			turned = turned * Basis.from_scale(Vector3(-1, 1, 1))
		return Transform3D(turned, rest_of(k, "upperarm_" + side).origin + Vector3(0.022 * out, -0.014, 0.0))
	var how: Array = LIES[piece]
	var low: float = rest_of(k, "pelvis").origin.y
	var at: Vector3 = Vector3(float(how[1]), lerpf(low, rest_of(k, "neck_01").origin.y, float(how[2])), 0.0)
	at.z = -INF
	for a: Array in over:                  # the cloth that lies farthest out there
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
			if absf(v.x - at.x) < 0.035 and absf(v.y - at.y) < 0.04:
				at.z = maxf(at.z, v.z)
	if at.z == -INF:
		at.z = 0.12
	return Transform3D(Basis.from_scale(Vector3.ONE * float(how[3])), at + Vector3(0, 0, 0.003))


## The corners of a piece as LiveFigures sews them.
static func sewn(k: LiveFigures.Kind, called: String, over: Array = []) -> Array:
	var from: Array = carved(called.get_slice(":", 1))
	var to: Transform3D = place(k, called, over)
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var at: PackedVector3Array = to * (from[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normal: PackedVector3Array = (from[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	for i: int in normal.size():
		normal[i] = (to.basis * normal[i]).normalized()
	var flat: PackedVector2Array = []
	var deep: PackedVector2Array = []
	flat.resize(at.size())
	flat.fill(Vector2(-1, -1))             # no picture: the plain colour of its dye
	deep.resize(at.size())
	var bones: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	bones.resize(at.size() * 4)
	weights.resize(at.size() * 4)
	var bind: int = LiveMarks._bone(k, bone_of(called))
	for i: int in at.size():
		bones[i * 4] = bind
		weights[i * 4] = 1.0
	var tris: PackedInt32Array = (from[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	if to.basis.determinant() < 0.0:
		for i: int in range(0, tris.size(), 3):
			var t: int = tris[i]
			tris[i] = tris[i + 1]
			tris[i + 1] = t
	out[Mesh.ARRAY_VERTEX] = at
	out[Mesh.ARRAY_NORMAL] = normal
	out[Mesh.ARRAY_COLOR] = (from[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	out[Mesh.ARRAY_TEX_UV] = flat
	out[Mesh.ARRAY_TEX_UV2] = deep
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	out[Mesh.ARRAY_INDEX] = tris
	return out


## Hair pressed under what sits on it: no corner may be farther from the middle of the head than the inside of the hat in that direction.
static func pressed(k: LiveFigures.Kind, a: Array, head: String) -> Array:
	carved(head)
	var inside: PackedByteArray = _room[head]
	var to: Transform3D = head_of(k, head)
	var back: Transform3D = to.affine_inverse()
	var band: bool = head in BANDS
	var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	for i: int in at.size():
		var v: Vector3 = back * at[i]
		var far: float = v.length()
		if far < 0.05:
			continue
		var r: float = room(inside, v / far) - 0.004
		if band:                               # never into the head itself, which is smaller than such a ring
			r = maxf(r, 0.90 / (v / far / Vector3(0.097, 0.137, 0.121)).length())
		if far > r and far < r + 0.12:       # what hangs far outside is a tail, not a cap of hair
			at[i] = to * (v * (r / far))
	a = a.duplicate()
	a[Mesh.ARRAY_VERTEX] = at
	return a


## The nearest the inside comes about this direction, so that nothing slips through between two that were measured.
static func room(inside: PackedByteArray, way: Vector3) -> float:
	var x: float = fposmod(atan2(way.x, way.z) / TAU, 1.0) * _round
	var y: float = clampf((asin(clampf(way.y, -1.0, 1.0)) / PI + 0.5) * _high - 0.5, 0.0, _high - 1.0)
	var least: int = 255
	for j: int in [floori(y), mini(ceili(y), _high - 1)]:
		for i: int in [floori(x) % _round, ceili(x) % _round]:
			least = mini(least, inside[j * _round + i])
	return least / 1000.0 if least < 255 else 9.0

