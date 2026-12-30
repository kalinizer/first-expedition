class_name TowerScenery extends RefCounted
## What an account's own world puts round a fight: the trees of the land, what its ending left standing, and what is in
## the air. ArenaSet calls this; the row comes from TowerWorld. Nothing here stands on the field or hides anybody on it.


## The tree of the land. Far ones are plainer.
static func tree(s: ArenaSet, k: ArenaKit, b: Vector3, h: float, kind: String) -> void:
	var r: DeterministicStream = s._rng
	var turn: float = r.range_f(0, 360)
	var far: bool = s._to_field(b) > 7.5 or s.scape != null and s.scape.deep_in(Vector2(b.x, b.z)) > 7.0      # nobody ever sees that far into a wood
	match kind:
		"round":
			k.piece("tree_far" if far else r.pick(["tree_a", "tree_b"]), b, turn, Vector3.ONE * h / (3.1 if far else 4.6))
		"palm":
			k.piece("palm", b, turn, Vector3.ONE * h / 4.4)
		"cone":
			k.piece("cypress", b, turn, Vector3.ONE * h / 4.4)
		"reed":
			if r.chance(0.35):                         # an old tree among them
				k.piece("tree_a", b, turn, Vector3.ONE * h / 4.6)
			else:
				k.piece("reeds", b, turn, Vector3.ONE * h * 0.4)
		"bare":
			s._dead_tree(Vector2(b.x, b.z), h * 0.85)
		_:
			k.piece("pine_far" if far else "pine", b, turn, Vector3.ONE * h / (3.6 if far else 4.9))


## What the ending left, behind the field and at its sides. Few and large, so that a floor is known at a glance.
static func things(s: ArenaSet, k: ArenaKit) -> void:
	var r: DeterministicStream = s._rng
	var kinds: Array = s.world["things"]
	var many: int = roundi(lerpf(5.0, 13.0, float(s.world["depth"])))
	var x: float = -9.0 + r.range_f(0.0, 3.0)
	var step: float = (s._w + 18.0) / many
	for i: int in many:
		var near: bool = i % 3 == 1
		var p: Vector2 = Vector2(x + r.range_f(-1.0, 1.0), -r.range_f(3.2, 4.6) if near else -r.range_f(6.0, 11.5))
		x += step
		_thing(s, k, str(kinds[0] if i % 4 != 3 else kinds[1]), p, r.range_f(1.5, 2.4) if near else r.range_f(3.0, 5.6), i)
	k.at(Vector3.ZERO)


static func _thing(s: ArenaSet, k: ArenaKit, kind: String, p: Vector2, h: float, i: int) -> void:
	var r: DeterministicStream = s._rng
	var b: Vector3 = s._on(p, -0.15)
	var turn: float = r.range_f(-35.0, 35.0)
	match kind:
		"crystals":
			k.piece("shard_cluster", b, turn, Vector3.ONE * h / 1.7)
		"graves":
			for j: int in 5:
				k.at(s._on(p + Vector2((j - 2) * 0.95, r.range_f(-0.5, 0.5)), -0.1), r.range_f(-14, 14))
				k.piece("grave", Vector3.ZERO, 0.0, Vector3.ONE * r.range_f(1.0, 1.5))
		"ribs":
			for j: int in 5:
				var tall: float = h * (0.55 + 0.4 * sin((j + 0.5) / 5.0 * PI))
				k.at(b, turn + 90.0)
				for side: float in [-1.0, 1.0]:
					k.drum(Vector3(side * h * 0.28, 0, (j - 2) * h * 0.22), h * 0.045, h * 0.035, tall * 0.62, "bone", "", 5)
					k.box(Vector3(side * h * 0.20, tall * 0.60, (j - 2) * h * 0.22), Vector3(h * 0.20, h * 0.05, h * 0.05), "bone")
		"spires":
			k.piece("crag_b", b, turn, Vector3.ONE * h / 6.0)
		"shards":                                     # they hang there, and nobody has asked why
			var up: float = h * r.range_f(0.30, 0.6)
			k.piece("rock_c", b + Vector3(0, up, 0), turn, Vector3(h * 0.5, h * 0.55, h * 0.5), {"rock": "cliff"})
			k.piece("bush", b + Vector3(0, up + h * 0.42, 0), turn, Vector3.ONE * h * 0.22)
			k.piece("rock_a", b + Vector3(h * 0.5, up - h * 0.1, 0), turn, Vector3.ONE * h * 0.2, {"rock": "cliff"})
		"wheels":
			k.at(b + Vector3(0, h * 0.34, 0), turn)
			var hub: Transform3D = k._turn
			for j: int in 10:
				k._turn = hub * Transform3D(Basis(Vector3(0, 0, 1), TAU * j / 10.0), Vector3.ZERO)
				k.box(Vector3(0, h * 0.30, 0), Vector3(h * 0.22, h * 0.09, h * 0.10), "iron")
				k.box(Vector3(0, h * 0.39, 0), Vector3(h * 0.08, h * 0.08, h * 0.10), "iron")
				if j % 2 == 0:
					k.box(Vector3.ZERO, Vector3(h * 0.05, h * 0.32, h * 0.06), "iron")
		"stacks":
			k.at(b, turn).box(Vector3(h * 0.30, 0, 0), Vector3(h * 0.5, h * 0.28, h * 0.4), "roof", "coal")
			k.drum(Vector3.ZERO, h * 0.17, h * 0.11, h, "roof", "coal", 8)
			k.drum(Vector3(0, h * 0.94, 0), h * 0.14, h * 0.14, h * 0.07, "iron", "coal", 8)
			if i % 2 == 0:
				s.smoke_from.append(b + Vector3(0, h * 1.02, 0))
		"roofs":
			k.at(b, turn)
			k._turn.basis = k._turn.basis * Basis(Vector3(0, 0, 1), r.range_f(-0.16, 0.16))
			k.piece("cottage_frontier" if i % 2 == 0 else "cottage_highland", Vector3(0, -h * 0.25, 0), 0.0, Vector3.ONE * h * 0.33, {"window": "dark"})
		"towers":
			k.at(b, turn).box(Vector3.ZERO, Vector3(h * 0.36, h * 0.82, h * 0.36), "wall", "wall_top")
			k.box(Vector3(-h * 0.11, h * 0.82, 0), Vector3(h * 0.13, h * 0.20, h * 0.36), "wall", "wall_top")
			k.box(Vector3(0, h * 0.50, h * 0.185), Vector3(h * 0.09, h * 0.17, 0.05), "coal")
			k.box(Vector3(h * 0.36, 0, h * 0.05), Vector3(h * 0.36, h * 0.24, h * 0.16), "wall", "wall_top")
		"reeds":
			for j: int in 5:
				k.piece("reeds", s._on(p + Vector2(r.range_f(-1.4, 1.4), r.range_f(-0.6, 0.6)), -0.1), j * 70.0, Vector3.ONE * h * r.range_f(0.3, 0.5))
		"trees":                                     # one that has pulled its feet out of the ground
			for j: int in 5:
				var a: float = TAU * j / 5.0
				k.at(b, turn).drum(Vector3(cos(a) * h * 0.13, 0, sin(a) * h * 0.11), h * 0.02, h * 0.045, h * 0.24, "bark", "", 6)
			k.piece("tree_a", Vector3(0, h * 0.18, 0), 0.0, Vector3.ONE * h / 5.4)
		"caps":
			k.piece("mushroom", b, turn, Vector3.ONE * h / 1.6)
	k.at(Vector3.ZERO)


## Snow, ash, petals and the rest. One draw call, thin over the field so that faces stay clear.
static func air(s: ArenaSet) -> MultiMeshInstance3D:
	var kind: String = s.world["air"]
	var r: DeterministicStream = DeterministicStream.new(int(s.world["scatter"]) + 3)
	var n: int = {"snow": 120, "ash": 70, "embers": 34, "petals": 40, "leaves": 30, "steam": 12, "dust": 46, "motes": 34}[kind]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/citadel_air.gdshader")
	m.set_shader_parameter("night", 1.0 if kind == "motes" else 0.0)         # its lights are only drawn in the dark
	m.set_shader_parameter("sky_light", (s.light["ambient"] as Color).lerp(Color.WHITE, 0.55))
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	q.material = m
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.custom_aabb = AABB(Vector3(-20, -2, -16), Vector3(s._w + 40, 16, s._d + 28))
	mm.instance_count = n
	for i: int in n:
		var at: Vector3 = Vector3(r.range_f(-9.0, s._w + 7.0), 0.1, r.range_f(-9.0, s._d + 2.0))
		if kind in ["embers", "steam"]:                         # these rise, and would stand in front of people
			at.z = r.range_f(-9.0, -1.0)
		var look: Array = {"snow": [8, "f4f8ff", 8.0, 0.11], "ash": [8, "9a928e", 13.0, 0.10], "embers": [1, "ff8a3a", 6.0, 0.10], "petals": [2, "f0b8c8", 14.0, 0.12],
			"leaves": [2, "c98f35", 13.0, 0.15], "steam": [6, "cfdfe4", 8.0, 0.8], "dust": [5, "ffe2a8", 7.0, 0.08], "motes": [4, "cfe0ff", 7.0, 0.09]}[kind]
		if kind in ["dust", "motes"]:
			at.y = r.range_f(0.4, 3.2)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		mm.set_instance_color(i, Color(str(look[1])).darkened(r.range_f(0.0, 0.22)))
		mm.set_instance_custom_data(i, Color(float(look[0]), r.randf01(), float(look[2]) * r.range_f(0.8, 1.3), float(look[3]) * r.range_f(0.8, 1.25)))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Quality.follow(node, "mist")
	return node
