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
	mm.custom_aabb = AABB(Vector3(-80, -12, -70), Vector3(160, 50, 150))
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
				_bit("smoke", at + Vector3(0, 0.5, 0), Color("d3cdc8"), 5.0, 0.30, 9, k)
			"chimney":
				_bit("smoke", at, Color("e2ddd8"), 6.0, 0.42, 15, k)
			"forge":
				_bit("smoke", at, Color("9d9593"), 5.0, 0.52, 18, k)
				_bit("ember", at, Color("ff8a35"), 2.2, 0.08, 8, k)
			"hearth":
				_bit("smoke", at, Color("e2ddd8"), 6.5, 0.36, 9, k)
			"steam":
				_bit("steam", at, Color("dfe6ea"), 2.6, 0.22, 7, k)
			"spray":
				_bit("spray", at, Color("bfe2ee"), 0.7, 0.07, 8, k)
	for l: Array in [[-28, 0.4, 14, "c98f35", 9], [-26, 3.6, 2, "b5722c", 6], [-22, 7.2, -14, "7f9a4e", 5], [8, 3.6, 4, "c98f35", 6], [10, 0.4, 40, "b5722c", 6]]:
		_bit("leaf", Vector3(l[0], l[1], l[2]), Color(str(l[3])), 14.0, 0.2, l[4], float(l[2]) * 0.07)
	for b: Array in [[5, 14.0, -16, "2b2a35", 19.0, 0.8, 5], [-16, 11.0, 8, "e8e6df", 23.0, 0.65, 4], [22, 8.0, 38, "f2efe6", 21.0, 0.7, 4], [-22, 9.0, 34, "2b2a35", 17.0, 0.7, 4]]:
		_bit("bird", Vector3(b[0], b[1], b[2]), Color(str(b[3])), b[4], b[5], b[6], float(b[0]) * 0.11)
	for p: Vector3 in [Vector3(-26, 1, 12), Vector3(-20, 1, 13), Vector3(-26, 4.2, 6), Vector3(16, 7.8, -11), Vector3(23, 0.8, 37), Vector3(18, 0.8, 41),
			Vector3(-24, 0.9, 38), Vector3(-10, 0.8, 42), Vector3(-37, 0, 20), Vector3(37, -1, 20)]:
		_bit("firefly", p, Color("d9f27a"), 6.0, 0.12, 5, p.x * 0.13)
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
		_halos.set_instance_custom_data(i, Color(i * 0.173, 1.0 if l["always"] else 0.0, minf(float(l["reach"]) * 0.6, 5.2) * clampf(float(l["strength"]), 0.6, 1.3), 0))


func set_light(night: float, sky: Color) -> void:
	_bit_material.set_shader_parameter("night", night)
	_bit_material.set_shader_parameter("sky_light", sky)
	_halo_material.set_shader_parameter("night", night)
