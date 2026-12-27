class_name CitadelAir extends Node3D
## Everything that moves by itself: smoke, embers, leaves, birds, fireflies, and the glow around flames.
## Two draw calls. The movement is in the shaders.

const KIND: Dictionary = {"smoke": 0, "ember": 1, "leaf": 2, "bird": 3, "firefly": 4, "dust": 5, "steam": 6, "spray": 7}

var _bits: MultiMesh
var _halos: MultiMesh
var _bit_material: ShaderMaterial
var _halo_material: ShaderMaterial
var _rows: Array[Array] = []


func _ready() -> void:
	_bit_material = _material(preload("res://render/shaders/citadel_air.gdshader"))
	_halo_material = _material(preload("res://render/shaders/citadel_halo.gdshader"))
	_bits = _pool(_bit_material)
	_halos = _pool(_halo_material)


static func _material(s: Shader) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = s
	return m


func _pool(m: ShaderMaterial) -> MultiMesh:
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	q.material = m
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.custom_aabb = AABB(Vector3(-70, -12, -60), Vector3(140, 40, 110))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return mm


func _bit(kind: String, at: Vector3, color: Color, life: float, size: float, n: int, seed_value: float) -> void:
	for i: int in n:
		_rows.append([at, color, Color(float(KIND[kind]), fposmod((i + 0.37) / n + seed_value, 1.0), life, size)])


## fires: {at, kind} from the kits. lamps: {at, reach, color, strength, always}.
func fill(fires: Array[Dictionary], lamps: Array[Dictionary], levels: Dictionary) -> void:
	_rows.clear()
	var k: float = 0.0
	for f: Dictionary in fires:
		k += 0.137
		var at: Vector3 = f["at"]
		match f["kind"]:
			"torch":
				_bit("ember", at, Color("ffb050"), 1.6, 0.07, 2, k)
			"brazier":
				_bit("ember", at, Color("ffb050"), 2.0, 0.08, 5, k)
			"campfire":
				_bit("ember", at, Color("ffb050"), 2.2, 0.08, 9, k)
				_bit("smoke", at + Vector3(0, 0.5, 0), Color("8f8a88"), 5.0, 0.32, 9, k)
			"chimney":
				_bit("smoke", at, Color("a39d9a"), 6.0, 0.42, 15, k)
			"forge":
				_bit("smoke", at, Color("6f6868"), 5.0, 0.52, 18, k)
				_bit("ember", at, Color("ff8a35"), 2.2, 0.08, 8, k)
			"steam":
				_bit("steam", at, Color("dfe6ea"), 2.6, 0.22, 7, k)
			"spray":
				_bit("spray", at, Color("bfe2ee"), 0.7, 0.07, 8, k)
	_bit("leaf", Vector3(-15, 0.4, 7), Color("c98f35"), 13.0, 0.17, 9, 0.1)
	_bit("leaf", Vector3(-13, 2.5, -1), Color("b5722c"), 15.0, 0.15, 6, 0.3)
	_bit("leaf", Vector3(-12, 5.0, -11), Color("7f9a4e"), 14.0, 0.15, 4, 0.6)
	_bit("bird", Vector3(3, 9.5, -10), Color("2b2a35"), 17.0, 0.55, 4, 0.0)
	_bit("bird", Vector3(-9, 7.0, 3), Color("e8e6df"), 21.0, 0.42, 3, 0.4)
	for p: Vector3 in [Vector3(-15, 1, 13), Vector3(3, 1, 7), Vector3(-16, 3.2, 4), Vector3(13, 5.6, -6.5), Vector3(-20, 0, 9), Vector3(20, -1, 8)]:
		_bit("firefly", p, Color("d9f27a"), 6.0, 0.09, 4, p.x * 0.13)
	_bits.instance_count = _rows.size()
	for i: int in _rows.size():
		_bits.set_instance_transform(i, Transform3D(Basis.IDENTITY, _rows[i][0]))
		_bits.set_instance_color(i, _rows[i][1])
		_bits.set_instance_custom_data(i, _rows[i][2])
	_halos.instance_count = lamps.size()
	for i: int in lamps.size():
		var l: Dictionary = lamps[i]
		_halos.set_instance_transform(i, Transform3D(Basis.IDENTITY, l["at"]))
		_halos.set_instance_color(i, l["color"])
		_halos.set_instance_custom_data(i, Color(i * 0.173, 1.0 if l["always"] else 0.0, minf(float(l["reach"]) * 0.55, 3.4) * clampf(float(l["strength"]), 0.6, 1.3), 0))


func set_light(night: float, sky: Color) -> void:
	_bit_material.set_shader_parameter("night", night)
	_bit_material.set_shader_parameter("sky_light", sky)
	_halo_material.set_shader_parameter("night", night)
