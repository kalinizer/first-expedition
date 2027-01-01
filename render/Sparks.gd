class_name Sparks extends Node3D
## Sparks, embers, drops, splinters, arrows and firebolts: one draw call for what is round, one for splinters and one for arrows.

const CAPACITY: int = 520

var _mesh: MultiMesh             # round things, pulled long by their own speed
var _chips: MultiMesh            # splinters and chunks
var _arrows: MultiMesh
var _live: Array[Dictionary] = []


func _ready() -> void:
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.045
	drop.height = 0.09
	drop.radial_segments = 8
	drop.rings = 4
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = preload("res://render/shaders/spark.gdshader")
	drop.material = glow
	_mesh = _pool(drop, CAPACITY)
	_chips = _pool(_splinter(), CAPACITY)
	_arrows = _pool(_arrow(), 48)


func _pool(mesh: Mesh, room: int) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = room
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


static func _lit() -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(0.05, 0.045, 0.05)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A broken piece: no two edges alike, one end pointed.
static func _splinter() -> ArrayMesh:
	var at: PackedVector3Array = [Vector3(-0.045, -0.028, -0.030), Vector3(-0.036, 0.034, -0.024), Vector3(-0.050, 0.012, 0.036), Vector3(0.022, -0.036, -0.016), Vector3(0.030, 0.030, -0.030),
		Vector3(0.014, 0.010, 0.040), Vector3(0.066, 0.004, 0.004)]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i: int in [0, 1, 2, 0, 3, 1, 1, 3, 4, 1, 4, 2, 2, 4, 5, 2, 5, 0, 0, 5, 3, 3, 6, 4, 4, 6, 5, 5, 6, 3]:
		st.set_color(Color.WHITE)
		st.add_vertex(at[i])
	st.generate_normals()
	st.set_material(_lit())
	return st.commit()


## An arrow as it is, pointing to -z, its middle at the origin: a head with two edges, a shaft, three feathers.
static func _arrow() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rod: Callable = func(z0: float, z1: float, r0: float, r1: float, c: Color) -> void:
		for i: int in 5:
			var a: float = TAU * i / 5.0
			var b: float = TAU * (i + 1) / 5.0
			var q: Array[Vector3] = [Vector3(cos(a) * r0, sin(a) * r0, z0), Vector3(cos(a) * r1, sin(a) * r1, z1), Vector3(cos(b) * r1, sin(b) * r1, z1), Vector3(cos(b) * r0, sin(b) * r0, z0)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(c)
				st.add_vertex(q[j])
	rod.call(-0.34, 0.42, 0.013, 0.013, Color("a07a48"))
	rod.call(-0.36, -0.30, 0.018, 0.018, Color("4a3a30"))
	for turn: int in 2:
		var side: Vector3 = Vector3.RIGHT if turn == 0 else Vector3.UP
		var h: Array[Vector3] = [Vector3(0, 0, -0.52), side * 0.040 + Vector3(0, 0, -0.38), Vector3(0, 0, -0.34), side * -0.040 + Vector3(0, 0, -0.38)]
		for j: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color("d8dee8") if turn == 0 else Color("9aa4b4"))
			st.add_vertex(h[j])
	for i: int in 3:
		var out: Vector3 = Vector3(sin(TAU * i / 3.0), cos(TAU * i / 3.0), 0)
		var f: Array[Vector3] = [out * 0.012 + Vector3(0, 0, 0.20), out * 0.052 + Vector3(0, 0, 0.27), out * 0.056 + Vector3(0, 0, 0.41), out * 0.012 + Vector3(0, 0, 0.38)]
		for j: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color("c8483c") if i == 0 else Color("e8dcc4"))
			st.add_vertex(f[j])
	st.generate_normals()
	st.set_material(_lit())
	return st.commit()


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


## What has come to rest on the ground near there jumps.
func stir(at: Vector3, reach: float, hard: float) -> int:
	var moved: int = 0
	for s: Dictionary in _live:
		var p: Vector3 = s["p"]
		if p.y > 0.1 + at.y or float(s["g"]) <= 0.0:
			continue
		var from: Vector3 = p - at
		var near: float = 1.0 - Vector2(from.x, from.z).length() / reach
		if near <= 0.0:
			continue
		s["v"] = (Vector3(from.x, 0.0, from.z).normalized() * 1.5 + Vector3(0, 2.6, 0)) * near * hard
		s["p"] = p + Vector3(0, 0.02, 0)
		s["t"] = maxf(float(s["t"]), 0.5)
		moved += 1
	return moved


## One glowing speck that drifts upward.
func ember(at: Vector3, color: Color = Color("ff9a45")) -> void:
	if _live.size() < CAPACITY - 120:
		_live.append({"p": at + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), "v": Vector3(randf_range(-0.3, 0.5), randf_range(0.8, 1.7), randf_range(-0.3, 0.1)),
			"t": randf_range(0.8, 2.2), "g": -0.25, "c": color, "s": randf_range(0.35, 0.65)})


## shots: [{at: Vector3, dir: Vector3, bolt: bool}], drawn for this frame only.
func draw(delta: float, shots: Array[Dictionary]) -> void:
	var n: int = 0
	var chips: int = 0
	var arrows: int = 0
	var keep: Array[Dictionary] = []
	for s: Dictionary in _live:
		s["t"] = float(s["t"]) - delta
		if float(s["t"]) <= 0.0:
			continue
		s["v"] = (s["v"] as Vector3) + Vector3(0, -float(s["g"]) * delta, 0)
		s["p"] = (s["p"] as Vector3) + (s["v"] as Vector3) * delta
		var down: bool = (s["p"] as Vector3).y < 0.04 and float(s["g"]) > 0.0
		if down:
			s["p"].y = 0.04
			s["v"] = (s["v"] as Vector3) * 0.3
		keep.append(s)
		var size: Vector3 = Vector3.ONE * float(s["s"]) * minf(1.0, float(s["t"]) * 5.0)
		if s.has("spin"):
			if chips >= CAPACITY:
				continue
			if (s["v"] as Vector3).length_squared() > 0.3:
				s["turn"] = float(s["turn"]) + float(s["rate"]) * delta
			size.x *= float(s["long"])
			_chips.set_instance_transform(chips, Transform3D(Basis(s["spin"], float(s["turn"])) * Basis.from_scale(size), s["p"]))
			_chips.set_instance_color(chips, s["c"])
			chips += 1
		elif n < CAPACITY:
			var fast: float = (s["v"] as Vector3).length()
			var b: Basis = Basis.IDENTITY
			if down:                         # it has landed: a flat round spot
				b = Basis.from_scale(size * Vector3(1.9, 0.12, 1.5))
			elif fast > 0.6:                 # in the air it is as long as it is quick
				var way: Vector3 = (s["v"] as Vector3) / fast
				b = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(size * Vector3(0.62, 0.62, 1.0 + minf(fast * 0.34, 3.4)))
			else:
				b = Basis.from_scale(size)
			_mesh.set_instance_transform(n, Transform3D(b, s["p"]))
			_mesh.set_instance_color(n, s["c"])
			n += 1
	_live = keep
	for s: Dictionary in shots:
		var d: Vector3 = s["dir"]
		var b: Basis = Basis.looking_at(d if d.length() > 0.01 else Vector3.RIGHT)
		if not s["bolt"]:
			if arrows < _arrows.instance_count:
				_arrows.set_instance_transform(arrows, Transform3D(b.scaled_local(_arrow_size()), s["at"]))
				_arrows.set_instance_color(arrows, Color.WHITE)
				arrows += 1
			continue
		if n >= CAPACITY:
			break
		_mesh.set_instance_transform(n, Transform3D(b.scaled_local(Vector3(2.6, 2.6, 5.2) * _bolt_size()), s["at"]))
		_mesh.set_instance_color(n, Color("ffe2a0"))
		n += 1
		if randf() < 0.8:
			burst(s["at"], Color("ff8a3d"), 1, 0.7, 0.45, -2.0)
	_mesh.visible_instance_count = n
	_chips.visible_instance_count = chips
	_arrows.visible_instance_count = arrows


## Thick enough to be seen from above.
func _arrow_size() -> Vector3:
	return Vector3(1.8, 1.8, 1.15)


func _bolt_size() -> float:
	return 1.0
