class_name PersonParts extends RefCounted
## The library behind every face: one bust, the shapes that make it anybody, and hair, brows and clothes fastened to its points.
## Built by tools/people/build_parts.py. Everything here is plain arithmetic, so it can run off the main thread.

const FOLDER: String = "res://assets/people/"
const DRAWN: Array[String] = ["lash", "shut", "lid", "crease", "brow", "mouth"]          # flat strips, two points wide
const EYES: float = 7.36                   # where the eyes of the middle head are

static var _one: PersonParts
static var _tried: bool = false

var meta: Dictionary = {}
var base: PackedVector3Array = []
var skin: PackedInt32Array = []
var tint: PackedFloat32Array = []
var _shapes: Dictionary = {}               # name -> [points moved, how far each (x, y, z in a row), scale]
var _parts: Dictionary = {}                # kind -> name -> Array of pieces
var _calm: PackedFloat32Array = []
var _rest: PackedVector3Array = []         # the middle head, which marks and lines are placed on


## Null when the library is missing, so the caller can draw people the old way.
static func get_one() -> PersonParts:
	if not _tried:
		_tried = true
		var p: PersonParts = PersonParts.new()
		if p._read():
			_one = p
	return _one


func _read() -> bool:
	if not FileAccess.file_exists(FOLDER + "parts.json") or not FileAccess.file_exists(FOLDER + "parts.bin"):
		push_warning("assets/people is missing; faces are painted the old way")
		return false
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "parts.json"))
	if not got is Dictionary:
		push_warning("assets/people/parts.json cannot be read")
		return false
	meta = got
	var blob: PackedByteArray = FileAccess.get_file_as_bytes(FOLDER + "parts.bin")
	base = _points(_floats(blob, meta["base"]))
	skin = _bytes(blob, meta["skin"], 4).to_int32_array()
	tint = _floats(blob, meta["tint"])
	for k: String in meta["shapes"]:
		var s: Dictionary = meta["shapes"][k]
		_shapes[k] = [_shorts(blob, s["at"], false), _shorts(blob, s["by"], true), float(s["scale"])]
	for kind: String in meta["parts"]:
		_parts[kind] = {}
		for n: String in meta["parts"][kind]:
			var pieces: Array[Dictionary] = []
			for p: Dictionary in meta["parts"][kind][n]:
				var uv: PackedFloat32Array = _floats(blob, p["uv"])
				var uvs: PackedVector2Array = []
				var across: PackedVector2Array = []
				uvs.resize(uv.size() / 3)
				across.resize(uvs.size())
				for i: int in uvs.size():
					uvs[i] = Vector2(uv[i * 3], uv[i * 3 + 1])
					across[i] = Vector2(uv[i * 3 + 2], 0.0)
				pieces.append({"slot": p["slot"], "line": float(p["line"]), "to": _shorts(blob, p["to"], false), "hold": _floats(blob, p["hold"]),
					"off": _points(_floats(blob, p["off"])), "uv": uvs, "across": across, "tris": _bytes(blob, p["tris"], 4).to_int32_array()})
			_parts[kind][n] = pieces
	_rest = shaped({"african/female/young": 1.0 / 6, "african/male/young": 1.0 / 6, "asian/female/young": 1.0 / 6, "asian/male/young": 1.0 / 6, "caucasian/female/young": 1.0 / 6,
		"caucasian/male/young": 1.0 / 6, "female/young/average/average": 0.5, "male/young/average/average": 0.5})
	return base.size() == int(meta["points"])


static func _bytes(blob: PackedByteArray, at: Array, size: int) -> PackedByteArray:
	return blob.slice(int(at[0]), int(at[0]) + int(at[1]) * size)


static func _floats(blob: PackedByteArray, at: Array) -> PackedFloat32Array:
	return _bytes(blob, at, 4).to_float32_array()


static func _points(f: PackedFloat32Array) -> PackedVector3Array:
	var out: PackedVector3Array = []
	out.resize(f.size() / 3)
	for i: int in out.size():
		out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out


static func _shorts(blob: PackedByteArray, at: Array, signed: bool) -> PackedInt32Array:
	var out: PackedInt32Array = []
	out.resize(int(at[1]))
	var from: int = int(at[0])
	for i: int in out.size():
		out[i] = blob.decode_s16(from + i * 2) if signed else blob.decode_u16(from + i * 2)
	return out


func has(kind: String, name: String) -> bool:
	return _parts.has(kind) and _parts[kind].has(name)


func names(kind: String) -> Array:
	return _parts[kind].keys() if _parts.has(kind) else []


## The bust with these shapes mixed in. Unknown names are skipped.
func shaped(weights: Dictionary) -> PackedVector3Array:
	var out: PackedVector3Array = base.duplicate()
	for k: String in weights:
		var w: float = weights[k]
		if absf(w) < 0.004 or not _shapes.has(k):
			continue
		var at: PackedInt32Array = _shapes[k][0]
		var by: PackedInt32Array = _shapes[k][1]
		w *= float(_shapes[k][2])
		for i: int in at.size():
			out[at[i]] += Vector3(by[i * 3], by[i * 3 + 1], by[i * 3 + 2]) * w
	# Peoples and builds differ in height as well. A bust has its eyes at one height, or the neck would bend in the wrong place.
	var up: Vector3 = Vector3(0, EYES - eyeball(out, 0)[0].y, 0)
	for i: int in out.size():
		out[i] += up
	return out


## Middle and size of an eyeball: 0 their left, 1 their right.
func eyeball(points: PackedVector3Array, side: int) -> Array:
	var lo: Vector3 = Vector3.INF
	var hi: Vector3 = -Vector3.INF
	for i: Variant in meta["eyes"][side]:
		lo = lo.min(points[int(i)])
		hi = hi.max(points[int(i)])
	return [(lo + hi) * 0.5, (hi.y - lo.y) * 0.5]


## Mesh arrays for the skin. UV is where on the middle head a point is, UV2 how red it is and how far forward.
func skin_arrays(points: PackedVector3Array) -> Array:
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	uv.resize(points.size())
	uv2.resize(points.size())
	for i: int in points.size():
		uv[i] = Vector2(_rest[i].x, _rest[i].y)
		uv2[i] = Vector2(tint[i], _rest[i].z)
	var out: Array = _arrays(points, skin, uv, uv2)
	out[Mesh.ARRAY_NORMAL] = _calmed(out[Mesh.ARRAY_NORMAL])
	return out


## Light on a drawn face falls in a few big shapes. The normals of cheeks, mouth and jaw are averaged with their neighbours so small
## bumps cast no shadow of their own; the nose, the eyes and the ears keep theirs.
func _calmed(normals: PackedVector3Array) -> PackedVector3Array:
	if _calm.is_empty():
		_calm.resize(_rest.size())
		for i: int in _rest.size():
			var r: Vector3 = _rest[i]
			var nose: float = exp(-pow(r.x / 0.17, 2.0) - pow((r.y - 7.05) / 0.26, 2.0)) * smoothstep(1.1, 1.4, r.z)
			var eye: float = exp(-pow((absf(r.x) - 0.29) / 0.22, 2.0) - pow((r.y - 7.36) / 0.13, 2.0)) * smoothstep(0.8, 1.0, r.z)
			var ear: float = smoothstep(0.66, 0.74, absf(r.x)) * smoothstep(6.8, 6.95, r.y) * (1.0 - smoothstep(0.5, 0.7, r.z))
			_calm[i] = (1.0 - maxf(maxf(minf(1.0, nose * 0.9), eye * 0.35), ear)) * smoothstep(5.7, 6.2, r.y)
	var now: PackedVector3Array = normals
	for pass_: int in 14:
		var sum: PackedVector3Array = []
		sum.resize(now.size())
		for i: int in range(0, skin.size(), 3):
			var a: int = skin[i]
			var b: int = skin[i + 1]
			var c: int = skin[i + 2]
			var n: Vector3 = now[a] + now[b] + now[c]
			sum[a] += n
			sum[b] += n
			sum[c] += n
		for i: int in now.size():
			now[i] = now[i].lerp(sum[i].normalized(), _calm[i] * 0.85).normalized()
	return now


## Every piece of one part, fitted to this bust: [{slot, line, arrays}].
func fitted(kind: String, name: String, points: PackedVector3Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not has(kind, name):
		return out
	for p: Dictionary in _parts[kind][name]:
		var to: PackedInt32Array = p["to"]
		var hold: PackedFloat32Array = p["hold"]
		var at: PackedVector3Array = (p["off"] as PackedVector3Array).duplicate()
		for i: int in at.size():
			var k: int = i * 3
			at[i] += points[to[k]] * hold[k] + points[to[k + 1]] * hold[k + 1] + points[to[k + 2]] * hold[k + 2]
		if kind in DRAWN:
			at = _even(at, p["uv"])
		out.append({"slot": p["slot"], "line": p["line"], "arrays": _arrays(at, p["tris"], p["uv"], p["across"])})
	return out


## Strips drawn along the face are held by points of it that move unevenly. This takes the steps out of them; their ends stay.
static func _even(at: PackedVector3Array, uv: PackedVector2Array) -> PackedVector3Array:
	for pass_: int in 3:
		var from: PackedVector3Array = at.duplicate()
		for i: int in range(2, at.size() - 2):
			if uv[i].x > 0.001 and uv[i].x < 0.999:
				at[i] = from[i] * 0.5 + (from[i - 2] + from[i + 2]) * 0.25
	return at


static func _arrays(at: PackedVector3Array, tris: PackedInt32Array, uv: PackedVector2Array, uv2: PackedVector2Array) -> Array:
	var normals: PackedVector3Array = []
	normals.resize(at.size())
	for i: int in range(0, tris.size(), 3):
		var a: int = tris[i]
		var b: int = tris[i + 1]
		var c: int = tris[i + 2]
		var n: Vector3 = (at[b] - at[a]).cross(at[c] - at[a])
		normals[a] += n
		normals[b] += n
		normals[c] += n
	for i: int in normals.size():
		normals[i] = normals[i].normalized()
	var flipped: PackedInt32Array = tris.duplicate()          # Godot's front faces go round the other way
	for i: int in range(0, tris.size(), 3):
		flipped[i + 1] = tris[i + 2]
		flipped[i + 2] = tris[i + 1]
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = at
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_INDEX] = flipped
	return out
