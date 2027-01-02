class_name CitadelAir extends Node3D
## Everything that moves by itself: smoke, embers, leaves, birds, fireflies, and the glow around flames.
## Two draw calls. The movement is in the shaders.

const KIND: Dictionary = {"smoke": 0, "ember": 1, "leaf": 2, "bird": 3, "firefly": 4, "dust": 5, "steam": 6, "spray": 7, "fall": 8, "turning": 9}

var _bits: MultiMesh
var _halos: MultiMesh
var _bit_material: ShaderMaterial
var _halo_material: ShaderMaterial
var _rows: Array[Array] = []


func _ready() -> void:
	_bit_material = _material(preload("res://render/shaders/citadel_air.gdshader"))
	_halo_material = _material(preload("res://render/shaders/citadel_halo.gdshader"))
	_bits = _pool(_bit_material, "air")
	_halos = _pool(_halo_material, "halos")


static func _material(s: Shader) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = s
	return m


func _pool(m: ShaderMaterial, effect: String) -> MultiMesh:
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	q.material = m
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.custom_aabb = AABB(Vector3(-90, -30, -90), Vector3(180, 70, 160))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	Quality.follow(n, effect)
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
			"work":                          # stone dust, and a spark where iron meets it
				_bit("smoke", at, Color("cfc4b2"), 3.4, 0.34, 7, k)
				_bit("ember", at + Vector3(0.3, 0.2, 0), Color("ffd27a"), 0.9, 0.06, 5, k)
			"steam":
				_bit("steam", at, Color("dfe6ea"), 2.6, 0.22, 7, k)
			"spray":
				_bit("spray", at, Color("bfe2ee"), 0.7, 0.07, 8, k)
	match ThreeTerraceCitadel.dimension if not ThreeTerraceCitadel.dimension.begins_with(HomeDimension.OWN) else "own":
		"own":
			_weather(HomeDimension.row(ThreeTerraceCitadel.dimension)["look"]["air"])
		"stillwater":                      # lights over the water, and pale birds
			for i: int in 3:
				var ring: Vector3 = ThreeTerraceCitadel.RING[i]
				for side: float in [-1.0, 1.0]:
					_bit("firefly", Vector3(ring.x + side * (ring.z + 3.0), -1.5, ring.y + 5.0 * side), Color("bff5e8"), 7.0, 0.11, 6, i * 0.21 + side * 0.1)
				_bit("steam", Vector3(ring.x - ring.z - 2.0, -2.6, ring.y + 9.0), Color("cfdfe4"), 9.0, 1.1, 5, i * 0.3)
			_bit("bird", Vector3(3, 17, -10), Color("eef2ee"), 24.0, 0.5, 3, 0.2)
		"cinder":                          # embers coming up out of the gaps, ash coming down
			for p: Vector3 in [Vector3(1, -4, 14), Vector3(-2, -4, -10), Vector3(24, -4, -18), Vector3(-30, -4, -20), Vector3(12, -4, 2)]:
				_bit("ember", p, Color("ff8a3a"), 9.0, 0.16, 10, p.x * 0.07)
			for i: int in 3:
				var ring: Vector3 = ThreeTerraceCitadel.RING[i]
				_bit("leaf", Vector3(ring.x - 6.0, [0.4, 5.4, 10.4][i], ring.y), Color("b9aca4"), 14.0, 0.11, 14, i * 0.33)
			_bit("bird", Vector3(3, 17, -10), Color("1c1216"), 15.0, 0.7, 5, 0.0)
		_:
			_bit("leaf", Vector3(-15, 0.4, 7), Color("c98f35"), 13.0, 0.17, 9, 0.1)
			_bit("leaf", Vector3(8, 5.4, -22), Color("b5722c"), 15.0, 0.15, 6, 0.3)
			_bit("leaf", Vector3(-31, 10.4, -25), Color("7f9a4e"), 14.0, 0.15, 4, 0.6)
			_bit("bird", Vector3(3, 17, -10), Color("2b2a35"), 17.0, 0.55, 4, 0.0)
			_bit("bird", Vector3(-9, 14, 3), Color("e8e6df"), 21.0, 0.42, 3, 0.4)
			for p: Vector3 in [Vector3(-15, 1, 13), Vector3(3, 1, 7), Vector3(9, 6, -10), Vector3(-10, 11, -13), Vector3(-34, 2.5, 6), Vector3(36, 2, 9)]:
				_bit("firefly", p, Color("d9f27a"), 6.0, 0.09, 4, p.x * 0.13)
	_show()
	_halos.instance_count = lamps.size()
	for i: int in lamps.size():
		var l: Dictionary = lamps[i]
		_halos.set_instance_transform(i, Transform3D(Basis.IDENTITY, l["at"]))
		_halos.set_instance_color(i, l["color"])
		_halos.set_instance_custom_data(i, Color(i * 0.173, 1.0 if l["always"] else 0.0, minf(float(l["reach"]) * 0.55, 3.4) * clampf(float(l["strength"]), 0.6, 1.3), 0))


## Steam over one thing and nothing else.
func steam(at: Vector3) -> void:
	_rows.clear()
	for i: int in 5:
		_bit("steam", at + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.45, Color("dfe6ea"), 3.2 + 0.3 * i, 0.3, 3, i * 0.21)
	_show()


## Dust that turns in a beam of light.
func motes(at: Array, color: Color) -> void:
	_rows.clear()
	for i: int in at.size():
		for n: int in 3:
			_bit("dust", at[i] + Vector3(0.4 * (n - 1), 0.75 * n - 0.4, -0.6), color.lerp(Color.WHITE, 0.4), 8.0 + n, 0.045, 7, i * 0.31 + n * 0.17)
	_show()


func _show() -> void:
	_bits.instance_count = _rows.size()
	for i: int in _rows.size():
		_bits.set_instance_transform(i, Transform3D(Basis.IDENTITY, _rows[i][0]))
		_bits.set_instance_color(i, _rows[i][1])
		_bits.set_instance_custom_data(i, _rows[i][2])


## What the air of a made settlement is full of. Spread over each ward by its own stream, so it never looks sown in rows.
func _weather(kind: String) -> void:
	var rng: DeterministicStream = DeterministicStream.new(int(ThreeTerraceCitadel.variant["scatter"]) + 7)
	for t: int in 3:
		var g: Vector3 = ThreeTerraceCitadel.RING[t]
		var y: float = ThreeTerraceCitadel.FLOOR[t]
		var many: int = {"snow": 60, "ash": 34, "petals": 26, "leaves": 14, "embers": 12, "steam": 8, "dust": 22, "motes": 20}[kind]
		for i: int in many:
			var p: Vector2 = Vector2(g.x, g.y) + Vector2.from_angle(rng.range_f(0, TAU)) * sqrt(rng.randf01()) * (g.z + 5.0)
			var at: Vector3 = Vector3(p.x, y + 0.2, p.y)
			var phase: float = rng.randf01()
			match kind:
				"snow": _bit("fall", at, Color("f4f8ff"), rng.range_f(6.0, 11.0), rng.range_f(0.09, 0.17), 1, phase)
				"ash": _bit("fall", at, Color("8d8682"), rng.range_f(11.0, 18.0), rng.range_f(0.08, 0.15), 1, phase)
				"petals": _bit("leaf", at, Color("f0b8c8") if i % 3 != 0 else Color("fbe6ea"), 15.0, 0.13, 1, phase)
				"leaves": _bit("leaf", at, [Color("c98f35"), Color("b5722c"), Color("7f9a4e")][i % 3], 14.0, 0.17, 1, phase)
				"embers": _bit("ember", at, Color("ff8a3a"), 8.0, 0.13, 2, phase)
				"steam": _bit("steam", Vector3(at.x, y - 0.5, at.z), Color("cfdfe4"), 9.0, 1.0, 1, phase)
				"dust": _bit("dust", at + Vector3(0, 1.0, 0), Color("ffe2a8"), 7.0, 0.08, 1, phase)
				"motes": _bit("firefly", at + Vector3(0, rng.range_f(0.6, 4.0), 0), Color(HomeDimension.row(ThreeTerraceCitadel.dimension)["lamps"][0]), 7.0, 0.10, 1, phase)
		for i: int in 12 if Land.turns() else 0:              # petals in spring and leaves in autumn; between them the shader hides them
			var p: Vector2 = Vector2(g.x, g.y) + Vector2.from_angle(rng.range_f(0, TAU)) * sqrt(rng.randf01()) * g.z
			_bit("turning", Vector3(p.x - 4.0, y + 0.2, p.y), [Color("c9742c"), Color("d09a34"), Color("a8502a")][i % 3], rng.range_f(12.0, 17.0), 0.16, 1, rng.randf01())
	_bit("bird", Vector3(3, 17, -10), Color("2b2a35") if rng.chance(0.5) else Color("eef2ee"), rng.range_f(15.0, 25.0), rng.range_f(0.4, 0.7), rng.range_i(2, 6), 0.2)


func set_season(of: Vector3) -> void:
	_bit_material.set_shader_parameter("season", of)


func set_light(night: float, sky: Color) -> void:
	_bit_material.set_shader_parameter("night", night)
	_bit_material.set_shader_parameter("sky_light", sky)
	_halo_material.set_shader_parameter("night", night)
