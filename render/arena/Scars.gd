class_name Scars extends Node3D
## What a fight leaves on the things people carry and wear: notches in a shield and the piece that goes from it, cuts and dents
## in armour, and the weapon somebody plucked out of the air. Only the picture; the fight never reads any of it.

const PIECE_AT: int = 6                # stopped blows before a piece of a shield comes away
const NOTCHES: int = 5                 # marks kept on one shield
const ON_ARMOUR: int = 4               # and on one body
const ROOM: int = 40
const FLIGHT: float = 0.45             # seconds from a dead hand to a live one

var stops: Dictionary = {}             # who -> how many blows their shield has stopped
var shields: Dictionary = {}           # who -> [[Transform3D in the shield's space, is it the broken piece]]
var worn: Dictionary = {}              # who -> [[Transform3D in the chest's space, "cut" or "dent"]]
var flying: Array[Dictionary] = []     # {from, who, t}
var _pools: Dictionary = {}


func _ready() -> void:
	for kind: String in ["notch", "cut", "dent"]:
		var square: QuadMesh = QuadMesh.new()
		var skin: StandardMaterial3D = StandardMaterial3D.new()
		skin.albedo_texture = _drawn(kind)
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		square.material = skin
		_pools[kind] = _pool(square)
	var blade: ArrayMesh = _weapon()
	var steel: StandardMaterial3D = StandardMaterial3D.new()
	steel.albedo_color = Color("cfd6e4")
	steel.emission_enabled = true
	steel.emission = Color("5a6478")
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.surface_set_material(0, steel)
	_pools["thrown"] = _pool(blade)


func _pool(mesh: Mesh) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = ROOM
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


## A short blade with its crossbar and grip, flat, turning about its middle.
static func _weapon() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[Vector2(-0.035, -0.08), Vector2(0.035, -0.08), Vector2(0.02, 0.34), Vector2(-0.02, 0.34)], [Vector2(-0.13, -0.11), Vector2(0.13, -0.11), Vector2(0.13, -0.075), Vector2(-0.13, -0.075)],
			[Vector2(-0.022, -0.30), Vector2(0.022, -0.30), Vector2(0.022, -0.11), Vector2(-0.022, -0.11)]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(Vector3(part[i].x, part[i].y, 0.0))
	st.generate_normals()
	return st.commit()


## A notch is a dark bite with a pale splintered edge, a cut a thin bright line with a dark one under it, a dent a hollow lit from above.
static func _drawn(kind: String) -> ImageTexture:
	var n: int = 32
	var img: Image = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var p: Vector2 = Vector2(x, y) / float(n - 1) - Vector2(0.5, 0.5)
			var c: Color = Color(0, 0, 0, 0)
			if kind == "notch":
				var deep: float = absf(p.x) * 1.6 + (p.y + 0.5) * 0.75
				if deep < 0.6:
					c = Color("120c0a")
				elif deep < 0.76:
					c = Color("e9d9b0")
			elif kind == "cut":
				var along: float = (p.x + p.y) * 0.707
				var off: float = (p.y - p.x) * 0.707
				var wide: float = 0.07 * (1.0 - absf(along) * 1.7)
				if absf(off) < wide:
					c = Color("15101c")
				elif off > -wide - 0.06 and off < 0.0 and wide > 0.0:
					c = Color("f4f7ff")
			else:
				var r: float = p.length()
				if r < 0.34:
					c = Color("1a1522") if p.y < 0.04 else Color("454055")
				elif r < 0.44 and p.y > 0.0:
					c = Color("eef1fa")
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## 102. from: the way back to whoever struck. True when this was the blow that took a piece out.
func notch(people: LiveFigures, who: int, from: Vector2) -> bool:
	var shield: Variant = people.face_of_shield(who)
	if shield == null:
		return false
	var s: Transform3D = shield
	var n: int = int(stops.get(who, 0)) + 1
	stops[who] = n
	if n % 2 == 1 and n != PIECE_AT:
		return false
	var breaks: bool = n == PIECE_AT
	# On the rim of the plate itself. Its thinnest measure is through it; the other two are across its face.
	var plate: AABB = people.plate_of(who)
	var thin: int = plate.size.min_axis_index()
	var across: Array[int] = [0, 1, 2]
	across.erase(thin)
	var normal: Vector3 = Vector3.ZERO
	normal[thin] = 1.0
	if (s.basis * normal).dot(Vector3(from.x, 0.0, from.y)) < 0.0:
		normal = -normal                              # the face that was struck
	var round_rim: float = n * 2.4                    # never twice in the same place
	var out: Vector3 = Vector3.ZERO
	out[across[0]] = cos(round_rim) * plate.size[across[0]] * 0.5
	out[across[1]] = sin(round_rim) * plate.size[across[1]] * 0.5
	var big: float = minf(plate.size[across[0]], plate.size[across[1]]) * (0.42 if breaks else 0.2)
	var up: Vector3 = out.normalized()                # the bite opens at the edge
	var at: Vector3 = plate.get_center() + out - up * big * 0.4 + normal * (plate.size[thin] * 0.5 + 0.01)
	var held: Array = shields.get_or_add(who, [])
	held.append([Transform3D(Basis(up.cross(normal) * big, up * big, normal * big), at), breaks])
	if held.size() > NOTCHES:
		held.pop_front()
	return breaks


## 103. A blade leaves a cut and something blunt a dent, on the side the blow came from.
func mark(people: LiveFigures, who: int, kind: String, from: Vector2) -> void:
	var chest: Variant = people.chest_of(who)
	if chest == null:
		return
	var c: Transform3D = chest
	var out: Vector3 = Vector3(from.x, 0.15, from.y).normalized()
	var side: Vector3 = out.cross(Vector3.UP).normalized()
	var held: Array = worn.get_or_add(who, [])
	var n: int = held.size() + int(who % 3)
	var at: Vector3 = c.origin + out * 0.24 + side * (float(n % 3) - 1.0) * 0.08 + Vector3.UP * (float(n % 2) * 0.14 - 0.08)
	var face: Basis = Basis.looking_at(-out) * Basis(Vector3.BACK, n * 1.9)
	held.append([c.affine_inverse() * Transform3D(face.scaled_local(Vector3.ONE * (0.36 if kind == "cut" else 0.26)), at), kind])
	if held.size() > ON_ARMOUR:
		held.pop_front()


## 110. Out of the air and into a hand.
func toss(from: Vector3, who: int) -> void:
	flying.append({"from": from, "who": who, "t": 0.0})


func draw(people: LiveFigures, delta: float) -> void:
	var many: Dictionary = {"notch": 0, "cut": 0, "dent": 0, "thrown": 0}
	for who: int in shields:
		var s: Variant = people.face_of_shield(who)
		if s != null:
			for row: Array in shields[who]:
				_put(many, "notch", (s as Transform3D) * (row[0] as Transform3D))
	for who: int in worn:
		var c: Variant = people.chest_of(who)
		if c != null:
			for row: Array in worn[who]:
				_put(many, str(row[1]), (c as Transform3D) * (row[0] as Transform3D))
	for f: Dictionary in flying.duplicate():
		f["t"] = float(f["t"]) + delta
		var far: float = float(f["t"]) / FLIGHT
		var hand: Variant = people.chest_of(int(f["who"]))
		if far >= 1.0 or hand == null:
			flying.erase(f)
			continue
		var at: Vector3 = (f["from"] as Vector3).lerp((hand as Transform3D).origin, far) + Vector3.UP * sin(PI * far) * 1.6
		_put(many, "thrown", Transform3D(Basis(Vector3.BACK, far * TAU * 2.0), at))
	for kind: String in many:
		(_pools[kind] as MultiMesh).visible_instance_count = many[kind]


func _put(many: Dictionary, kind: String, t: Transform3D) -> void:
	if int(many[kind]) < ROOM:
		(_pools[kind] as MultiMesh).set_instance_transform(many[kind], t)
		many[kind] += 1
