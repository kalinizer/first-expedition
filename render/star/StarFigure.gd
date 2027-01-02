class_name StarFigure extends Node3D
## The detailed copy of somebody finely made, for screens that come close: every strand, seam and buckle, a face that can be shaped and that
## blinks. It does not move by itself. follow() gives it the bones of the same person in LiveFigures, so it stands, breathes and swings its
## coat exactly as the one in the fight does.

const DRAWN: Dictionary = {"lash": "lash", "line": "line", "brow": "brow"}
const EYES: Dictionary = {"white": 0, "iris": 1, "shine": 2, "mouth": 3}
const LINE: float = 1.0

static var _scenes: Dictionary = {}

var look: PackedByteArray
var bones: Skeleton3D
var awake: float = 0.0                     # how far their engraving shines
var armed: bool = true                     # with the sword in their hand
var _meshes: Dictionary = {}               # name -> MeshInstance3D
var _cloth: ShaderMaterial
var _shirt: ShaderMaterial
var _home: ShaderMaterial                  # what is worn where they come from, with pictures of its own. Loaded when somebody wears it
var _carved: ShaderMaterial                # hats and plates, see Worn
var _hung: Array[Node] = []
var _loose: Dictionary = {}                # hair -> its mesh without a hat
static var _flat: Dictionary = {}          # and under one
var _plain: ShaderMaterial                 # what is worn under the coat has no line round it: it would show through
var _hair: ShaderMaterial
var _cap: ShaderMaterial
var _skin: ShaderMaterial
var _face: ShaderMaterial
var _brow: ShaderMaterial
var _iris: ShaderMaterial
var _mapped: PackedInt32Array = []
var stance: String = ""                    # how they stand when nothing happens, see tools/hero/poses.py; "" stands as the fight does
var posed: float = 0.0                     # how far they are in that stance now
var _one: Node
var _her: bool = false
var _stood: Dictionary = {}                # bone -> the turn it had in the stance before, while they change
var _feels: Dictionary = {}                # shape of the face -> how much of it now
var _wanted: Dictionary = {}
var _blink: float = 2.0


static func here() -> bool:
	return ResourceLoader.exists(StarLook.AT + "man.glb")


func _pic(called: String) -> Texture2D:
	return load((StarLook.AT if called in ["hair", "cap"] else StarLook.home(look)) + called + ".png")


static func _make(shader: String, with: Dictionary, line: Color = Color.TRANSPARENT) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/star/%s.gdshader" % shader)
	for k: String in with:
		m.set_shader_parameter(k, with[k])
	if line.a > 0.0:
		m.next_pass = _make("star_line", {"color": line})
	return m


func _ready() -> void:
	if look.is_empty():
		look = StarLook.plain()
	_build()


## Everything that hangs on a body. Done again when somebody with another body is to be seen.
func _build() -> void:
	_her = StarLook.hers(look)
	var file: String = StarLook.home(look) + "man.glb"
	if not _scenes.has(file):
		_scenes[file] = load(file)
	if _one != null:
		remove_child(_one)
		_one.queue_free()
	_meshes.clear()
	_mapped.clear()
	_stood.clear()
	var one: Node = (_scenes[file] as PackedScene).instantiate()
	_one = one
	add_child(one)
	for p: Node in one.find_children("*", "AnimationPlayer", true, false):
		p.free()
	bones = one.find_children("*", "Skeleton3D", true, false)[0]
	_cloth = _make("star_cloth", {"paint": _pic("wear"), "bumps": _pic("wear_n")}, Color("12101a"))
	_shirt = _cloth.duplicate()
	_plain = _cloth.duplicate()
	_plain.next_pass = null
	_hair = _make("star_hair", {"paint": _pic("hair")}, Color("12121c"))
	_cap = _make("star_hair", {"paint": _pic("cap"), "tip_from": 2.0})
	_skin = _make("star_skin", {"paint": _pic("skin"), "bumps": _pic("skin_n")}, Color("3a2020"))
	_face = _make("star_skin", {"paint": _pic("face"), "bumps": _pic("face_n"), "is_face": 1.0, "bump": 0.25}, Color("3a2020"))
	_brow = _make("star_draw", {"paint": _pic("brow")})
	_iris = _make("star_eye", {"paint": _pic("iris"), "part": 1})
	for m: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		var n: String = m.name
		_meshes[n] = m
		if n.begins_with("wear_sword_"):
			_into_fist(m, n)
		m.lod_bias = 2.0
		m.extra_cull_margin = 1.0
		if DRAWN.has(n):
			m.material_override = _brow if n == "brow" else _make("star_draw", {"paint": _pic(DRAWN[n])})
		elif EYES.has(n):
			m.material_override = _iris if n == "iris" else _make("star_eye", {"paint": _pic(n), "part": EYES[n]})
		else:
			m.material_override = {"face": _face, "skin": _skin, "hair": _hair, "cap": _cap, "wear": _cloth}[n.get_slice("_", 0)]
		if DRAWN.has(n) or EYES.has(n):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.lod_bias = 1000.0                # a coarser eyeball would come through the iris
			m.material_override.render_priority = {"white": 0, "mouth": 0, "iris": 1, "shine": 2}.get(n, 3)          # all of it is see-through, so the order is not left to chance
	(_meshes["wear_under"] as MeshInstance3D).material_override = _plain
	_home = null
	_hung.clear()                            # they went with the old bones
	_loose.clear()
	wear(look)


## Hats, plates and ornaments, each on its bone, and the hair pressed under a hat.
func _hang(d: PackedByteArray) -> void:
	var k: LiveFigures.Kind = LiveFigures._kind("star_her" if _her else "star")
	var on: Array[String] = StarLook.pieces(d)
	for t: Node in _hung:
		t.queue_free()
	_hung.clear()
	for p: String in on:
		if not p.begins_with("worn:"):
			continue
		if _carved == null:                 # the same cloth without a picture: one even patch of it
			_carved = _make("star_cloth", {"paint": _patch(Color(0.52, 0.0, 0.5, 1.0)), "bumps": _patch(Color(0.5, 0.5, 1.0))}, Color("12101a"))
		var a: Array = Worn.sewn(k, p, Worn.under(k, on, p))
		var bone: String = Worn.bone_of(p)
		var back: Transform3D = Worn.rest_of(k, bone).affine_inverse()
		a[Mesh.ARRAY_VERTEX] = back * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var normal: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var along: PackedFloat32Array = []
		for i: int in normal.size():
			normal[i] = back.basis * normal[i]
			var t: Vector3 = normal[i].cross(Vector3.UP if absf(normal[i].y) < 0.9 else Vector3.RIGHT).normalized()
			along.append_array([t.x, t.y, t.z, 1.0])
		a[Mesh.ARRAY_NORMAL] = normal
		a[Mesh.ARRAY_TANGENT] = along
		a[Mesh.ARRAY_BONES] = null
		a[Mesh.ARRAY_WEIGHTS] = null
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var held: BoneAttachment3D = BoneAttachment3D.new()
		held.bone_name = bone
		bones.add_child(held)
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = _carved
		held.add_child(m)
		_hung.append(held)
	var head: String = StarLook.pick(d, "headgear")
	for n: String in ["hair_" + StarLook.pick(d, "hair"), "cap"]:
		if not _meshes.has(n):
			continue
		var m: MeshInstance3D = _meshes[n]
		if not _loose.has(n):
			_loose[n] = m.mesh
		var key: String = "%s|%s|%s" % [n, head, _her]
		if head != "none" and Worn.here() and not _flat.has(key):
			var flat: ArrayMesh = ArrayMesh.new()
			for i: int in (_loose[n] as ArrayMesh).get_surface_count():
				flat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Worn.pressed(k, (_loose[n] as ArrayMesh).surface_get_arrays(i), head))
			_flat[key] = flat
		m.mesh = _flat.get(key, _loose[n])


static func _patch(c: Color) -> ImageTexture:
	var i: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	i.fill(c)
	return ImageTexture.create_from_image(i)


## Hangs the clothes from home on the same bones.
func _bring_home() -> void:
	_home = _make("star_cloth", {"paint": _pic("folk_wear"), "bumps": _pic("folk_wear_n"), "wool": 1.0}, Color("12101a"))
	var file: String = StarLook.folk_file(_her, false)
	if not _scenes.has(file):
		_scenes[file] = load(file)
	var guest: Node = (_scenes[file] as PackedScene).instantiate()
	for m: MeshInstance3D in guest.find_children("*", "MeshInstance3D", true, false):
		m.get_parent().remove_child(m)
		m.owner = null
		bones.add_child(m)
		m.skeleton = NodePath("..")
		m.material_override = _skin if String(m.name).begins_with("skin_") else _home
		m.lod_bias = 2.0
		m.extra_cull_margin = 1.0
		_meshes[String(m.name)] = m
	guest.free()


## The sword lies in the hand as it does on the copy that fights, see Hands.
func _into_fist(m: MeshInstance3D, called: String) -> void:
	var k: LiveFigures.Kind = LiveFigures._kind("star_her" if _her else "star")
	if not k.moved.has(called) or m.skin == null:
		return
	m.skin = m.skin.duplicate()
	for i: int in m.skin.get_bind_count():
		if m.skin.get_bind_name(i) == &"hand_r" or m.skin.get_bind_name(i) == &"" and m.skin.get_bind_bone(i) == bones.find_bone("hand_r"):
			m.skin.set_bind_pose(i, (k.moved[called] as Transform3D) * m.skin.get_bind_pose(i))


## Puts a look on. Only what differs is touched, so it can be called for every move of a slider.
func wear(d: PackedByteArray) -> void:
	look = d.duplicate()
	if bones == null:
		return
	if StarLook.hers(d) != _her:
		_build()
		return
	var on: Array[String] = StarLook.pieces(d)
	if StarLook.pick(d, "folk") != "none" and _home == null:
		_bring_home()
	if armed:
		on.append("wear_sword_" + StarLook.pick(d, "sword"))
	_hang(d)
	for n: String in _meshes:
		(_meshes[n] as MeshInstance3D).visible = on.has(n)
	_mouth()
	for m: ShaderMaterial in [_cloth, _shirt, _plain, _home, _carved]:
		if m == null: continue
		StarLook.dye(m, d)
		m.set_shader_parameter("awake", awake)
	var lit: PackedColorArray = (_cloth.get_shader_parameter("dye") as PackedColorArray).duplicate()
	var dark: PackedColorArray = (_cloth.get_shader_parameter("dye_dark") as PackedColorArray).duplicate()
	for i: int in 3:                       # the sleeves of the coat are the sleeves of the shirt under a vest
		lit[i] = lit[5]
		dark[i] = dark[5]
	_shirt.set_shader_parameter("dye", lit)
	_shirt.set_shader_parameter("dye_dark", dark)
	for side: String in ["l", "r"]:
		(_meshes["wear_sleeve_" + side] as MeshInstance3D).material_override = _shirt if StarLook.pick(d, "top") == "vest" and StarLook.pick(d, "folk") == "none" else _cloth
	var hair: Color = StarLook.color(d, "hair_color")
	for m: ShaderMaterial in [_hair, _cap]:
		m.set_shader_parameter("color", hair)
		m.set_shader_parameter("tips", StarLook.color(d, "tips") if m == _hair else hair)          # the scalp is all roots
		if m.next_pass != null: (m.next_pass as ShaderMaterial).set_shader_parameter("color", hair.darkened(0.6))
		m.set_shader_parameter("gloss", hair.lerp(Color(0.85, 0.9, 1.0), 0.65))
	_brow.set_shader_parameter("color", hair.darkened(0.55))
	for m: ShaderMaterial in [_skin, _face]:
		m.set_shader_parameter("tone", StarLook.color(d, "skin"))
	StarLook.signs(_face, d)
	_iris.set_shader_parameter("color", StarLook.color(d, "eyes"))
	for f: Array in StarLook.FIELDS:
		if f[3] == "slide":
			_shape(f[0], StarLook.slide(d, f[0]))
	for k: String in StarLook.list_of("kind"):
		_shape("kind_" + k, float(k == StarLook.pick(d, "kind")))


## Lids down, and where the lids of this kind of face meet.
func _shut(much: float) -> void:
	_shape("blink", much)
	for k: String in StarLook.list_of("kind"):
		_shape("shut_" + k, much * float(k == StarLook.pick(look, "kind")))


func _shape(called: String, much: float) -> void:
	for n: String in ["face", "white", "iris", "shine", "lash", "line", "brow", "mouth"]:
		var m: MeshInstance3D = _meshes[n]
		var i: int = m.find_blend_shape_by_name(called)
		if i >= 0:
			m.set_blend_shape_value(i, much)


func _mouth() -> void:
	(_meshes["mouth"] as MeshInstance3D).visible = StarLook.OPENS.any(func(s: String) -> bool: return float(_feels.get(s, 0.0)) > 0.08)


## A face to make: {shape: how much}, see tools/hero/face.py for what there is. It gets there by itself.
func feel(shapes: Dictionary) -> void:
	_wanted = shapes


## The same at once, for a picture.
func feel_now(shapes: Dictionary) -> void:
	for s: String in _feels:
		_shape(s, 0.0)
	_wanted = shapes
	_feels = shapes.duplicate()
	for s: String in shapes:
		_shape(s, shapes[s])
	_mouth()
	_shut(float(shapes.get("blink", 0.0)))


func _process(delta: float) -> void:
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(2.2, 5.0)
	var shut: float = 1.0 - absf(_blink + 0.08) / 0.08 if _blink < 0.0 else 0.0
	var all: Dictionary = _feels.duplicate()
	all.merge(_wanted)
	for s: String in all:
		_feels[s] = move_toward(float(_feels.get(s, 0.0)), float(_wanted.get(s, 0.0)), delta * 5.0)
		_shape(s, _feels[s])
	_mouth()
	_shut(clampf(maxf(shut, float(_feels.get("blink", 0.0))), 0.0, 1.0))


## Stands exactly as this body does.
func follow(b: LiveFigures.Body) -> void:
	if bones == null or b == null:
		return
	if _mapped.is_empty():
		for i: int in bones.get_bone_count():
			_mapped.append(b.bones.find_bone(bones.get_bone_name(i)))
	for i: int in _mapped.size():
		if _mapped[i] >= 0:
			bones.set_bone_pose(i, b.bones.get_bone_pose(_mapped[i]))
	bones.global_transform = b.bones.global_transform
	if posed > 0.0 and stances(_her).has(stance):
		_stand(stances(_her)[stance], smoothstep(0.0, 1.0, posed))
	if armed:
		var k: LiveFigures.Kind = LiveFigures._kind("star_her" if _her else "star")
		for f: Array in (k.palms["r"] as Hands.Palm).hold if k.palms.has("r") else []:
			var i: int = bones.find_bone(b.bones.get_bone_name(f[0]))
			if i >= 0:
				bones.set_bone_pose_rotation(i, f[1])


static var _stances: Dictionary = {}


static func stances(her: bool = false) -> Dictionary:
	if not _stances.has(her):
		var all: Dictionary = {}
		var told: Variant = JSON.parse_string(FileAccess.get_file_as_string(StarLook.AT + ("her/" if her else "") + "poses.json"))
		if told is Dictionary:
			for n: String in told:
				var turns: Dictionary = {}
				for bone: String in told[n]["turns"]:
					var q: Array = told[n]["turns"][bone]
					turns[bone] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
				var p: Array = told[n]["pelvis"]
				all[n] = {"turns": turns, "pelvis": Vector3(p[0], p[1], p[2])}
		_stances[her] = all
	return _stances[her]


## Brings them into a stance. What breathes goes on breathing.
func _stand(how: Dictionary, much: float) -> void:
	var breath: float = sin(Time.get_ticks_msec() / 1000.0 * 1.7)
	for bone: String in how["turns"]:
		var i: int = bones.find_bone(bone)
		if i < 0:
			continue
		var to: Quaternion = how["turns"][bone]
		if _stood.has(bone):
			to = (_stood[bone] as Quaternion).slerp(to, 0.16)
		_stood[bone] = to
		if bone.begins_with("spine"):
			to = to * Quaternion(Vector3.RIGHT, breath * 0.006)
		elif bone.begins_with("clavicle"):
			to = to * Quaternion(Vector3.FORWARD, breath * 0.008)
		bones.set_bone_pose_rotation(i, bones.get_bone_pose_rotation(i).slerp(to, much))
	var hips: int = bones.find_bone("pelvis")
	bones.set_bone_pose_position(hips, bones.get_bone_pose_position(hips).lerp(how["pelvis"], much))
