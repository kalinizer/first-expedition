class_name Sparks extends Node3D
## Little cubes for hits, embers, arrows and firebolts. One pool, one draw call.

const CAPACITY: int = 520

var _mesh: MultiMesh
var _live: Array[Dictionary] = []


func _ready() -> void:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.08
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	cube.material = m
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.mesh = cube
	_mesh.instance_count = CAPACITY
	_mesh.visible_instance_count = 0
	_mesh.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func burst(at: Vector3, color: Color, count: int, speed: float = 3.0, life: float = 0.5, gravity: float = 9.0, size: float = 1.0) -> void:
	for i: int in count:
		if _live.size() >= CAPACITY - 40:
			return
		var v: Vector3 = Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)).normalized() * speed * randf_range(0.5, 1.0)
		_live.append({"p": at, "v": v, "t": life * randf_range(0.6, 1.0), "g": gravity, "c": color, "s": size * randf_range(0.7, 1.3)})


## Splinters and chunks: longer than they are thick, tumbling, and they stay on the ground a moment.
func debris(at: Vector3, colors: Array[Color], count: int, speed: float = 5.0, size: float = 2.2, spread: float = 0.4) -> void:
	for i: int in count:
		if _live.size() >= CAPACITY - 40:
			return
		var v: Vector3 = Vector3(randf_range(-1, 1), randf_range(0.5, 1.7), randf_range(-1, 1)).normalized() * speed * randf_range(0.45, 1.0)
		_live.append({"p": at + Vector3(randf_range(-spread, spread), randf_range(0, spread), randf_range(-spread, spread)), "v": v, "t": randf_range(0.9, 1.9), "g": 13.0,
			"c": colors[i % colors.size()], "s": size * randf_range(0.6, 1.2), "spin": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(),
			"turn": randf() * TAU, "rate": randf_range(6, 16), "long": randf_range(1.0, 3.0)})


## Drops: they fly one way, fall quickly and stay where they land for a second.
func drops(at: Vector3, dir: Vector3, color: Color, count: int) -> void:
	for i: int in count:
		if _live.size() >= CAPACITY - 40:
			return
		_live.append({"p": at, "v": dir * randf_range(1.2, 3.4) + Vector3(randf_range(-0.7, 0.7), randf_range(0.8, 2.2), randf_range(-0.5, 0.5)),
			"t": randf_range(0.9, 1.5), "g": 12.0, "c": color.lightened(randf() * 0.12), "s": randf_range(0.7, 1.2)})


## One glowing speck that drifts upward.
func ember(at: Vector3, color: Color = Color("ff9a45")) -> void:
	if _live.size() < CAPACITY - 120:
		_live.append({"p": at + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), "v": Vector3(randf_range(-0.3, 0.5), randf_range(0.8, 1.7), randf_range(-0.3, 0.1)),
			"t": randf_range(0.8, 2.2), "g": -0.25, "c": color, "s": randf_range(0.35, 0.65)})


## shots: [{at: Vector3, dir: Vector3, bolt: bool}], drawn for this frame only.
func draw(delta: float, shots: Array[Dictionary]) -> void:
	var n: int = 0
	var keep: Array[Dictionary] = []
	for s: Dictionary in _live:
		s["t"] = float(s["t"]) - delta
		if float(s["t"]) <= 0.0:
			continue
		s["v"] = (s["v"] as Vector3) + Vector3(0, -float(s["g"]) * delta, 0)
		s["p"] = (s["p"] as Vector3) + (s["v"] as Vector3) * delta
		if (s["p"] as Vector3).y < 0.04 and float(s["g"]) > 0.0:
			s["p"].y = 0.04
			s["v"] = (s["v"] as Vector3) * 0.3
		keep.append(s)
		if n < CAPACITY:
			var size: Vector3 = Vector3.ONE * float(s["s"]) * minf(1.0, float(s["t"]) * 5.0)
			var b: Basis = Basis.IDENTITY
			if s.has("spin"):
				if (s["v"] as Vector3).length_squared() > 0.3:
					s["turn"] = float(s["turn"]) + float(s["rate"]) * delta
				b = Basis(s["spin"], float(s["turn"]))
				size.x *= float(s["long"])
			_mesh.set_instance_transform(n, Transform3D(b * Basis.from_scale(size), s["p"]))
			_mesh.set_instance_color(n, s["c"])
			n += 1
	_live = keep
	for s: Dictionary in shots:
		if n >= CAPACITY:
			break
		var d: Vector3 = s["dir"]
		var b: Basis = Basis.looking_at(d if d.length() > 0.01 else Vector3.RIGHT)
		_mesh.set_instance_transform(n, Transform3D(b.scaled_local(Vector3(2.4, 2.4, 3.6) if s["bolt"] else Vector3(0.7, 0.7, 9.0)), s["at"]))
		_mesh.set_instance_color(n, Color("ffe2a0") if s["bolt"] else Color("e6d7b4"))
		n += 1
		if s["bolt"] and randf() < 0.8:
			burst(s["at"], Color("ff8a3d"), 1, 0.7, 0.45, -2.0)
	_mesh.visible_instance_count = n
