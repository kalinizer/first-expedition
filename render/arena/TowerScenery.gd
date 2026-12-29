class_name TowerScenery extends RefCounted
## What an account's own world puts round a fight: the trees of the land, what its ending left standing, and what is in
## the air. ArenaSet calls this; the row comes from TowerWorld. Nothing here stands on the field or hides anybody on it.


static func tree(s: ArenaSet, k: BlockKit, b: Vector3, h: float, kind: String) -> void:
	var r: DeterministicStream = s._rng
	var leaf: String = s._t("tree")
	var lean: float = r.range_f(-0.08, 0.08) * h
	match kind:
		"round":
			k.drum(b, 0.22, 0.13, h * 0.48, "logs_old", "", 6)
			k.sway = 0.06
			for i: int in 4:
				var a: float = TAU * i / 4.0 + r.range_f(0.0, 1.0)
				var c: Vector3 = b + Vector3(cos(a) * h * 0.13 + lean, h * (0.40 + 0.09 * i), sin(a) * h * 0.10)
				var w: float = h * r.range_f(0.17, 0.23)
				k.drum(c, w * 0.62, w, h * 0.10, leaf, "", 8)
				k.drum(c + Vector3(0, h * 0.10, 0), w, w * 0.45, h * 0.13, leaf, leaf, 8)
		"palm":
			for i: int in 4:
				k.drum(b + Vector3(lean * i * i * 0.22, h * 0.21 * i, 0), 0.17 - i * 0.02, 0.14 - i * 0.02, h * 0.22, "logs_old", "", 6)
			var top: Vector3 = b + Vector3(lean * 3.5, h * 0.84, 0)
			k.sway = 0.14
			for i: int in 7:
				var a: float = TAU * i / 7.0 + r.range_f(-0.2, 0.2)
				var out: Vector3 = Vector3(cos(a), 0, sin(a))
				var side: Vector3 = Vector3(-out.z, 0, out.x) * h * 0.05
				var mid: Vector3 = top + out * h * 0.20 + Vector3(0, h * 0.07, 0)
				var tip: Vector3 = top + out * h * 0.38 - Vector3(0, h * 0.10, 0)
				for turned: bool in [false, true]:      # both faces of a leaf
					var d: Vector3 = side * (-1.0 if turned else 1.0)
					k.quad(top - d * 0.4, mid - d, mid + d, top + d * 0.4, leaf, [Vector2(0, 0), Vector2(0, 1), Vector2(0.6, 1), Vector2(0.6, 0)])
					k.quad(mid - d, tip, tip, mid + d, leaf, [Vector2(0, 0), Vector2(0.3, 1), Vector2(0.3, 1), Vector2(0.6, 0)])
		"cone":
			k.drum(b, 0.13, 0.11, h * 0.16, "logs_old", "", 6)
			k.sway = 0.05
			k.drum(b + Vector3(0, h * 0.12, 0), h * 0.07, h * 0.12, h * 0.24, leaf, "", 8)
			k.drum(b + Vector3(0, h * 0.36, 0), h * 0.12, 0.0, h * 0.72, leaf, "", 8)
		"reed":
			if r.chance(0.35):                         # an old willow among them
				k.drum(b, 0.26, 0.16, h * 0.42, "logs_old", "", 6)
				k.sway = 0.12
				k.drum(b + Vector3(0, h * 0.30, 0), h * 0.30, h * 0.24, h * 0.22, leaf, "", 9)
				k.drum(b + Vector3(0, h * 0.52, 0), h * 0.24, h * 0.08, h * 0.13, leaf, leaf, 9)
			else:
				k.sway = 0.16
				for i: int in 6:
					k.drum(b + Vector3(r.range_f(-0.7, 0.7), 0, r.range_f(-0.5, 0.5)), 0.06, 0.02, h * r.range_f(0.28, 0.48), leaf, "", 4)
		"bare":
			k.sway = 0.0
			s._dead_tree(Vector2(b.x, b.z), h * 0.85)
	k.sway = 0.0
	k.at(Vector3.ZERO)


## What the ending left, behind the field and at its sides. Few and large, so that a floor is known at a glance.
static func things(s: ArenaSet, k: BlockKit) -> void:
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


static func _thing(s: ArenaSet, k: BlockKit, kind: String, p: Vector2, h: float, i: int) -> void:
	var r: DeterministicStream = s._rng
	var b: Vector3 = s._on(p, -0.15)
	var turn: float = r.range_f(-35.0, 35.0)
	match kind:
		"crystals":
			for j: int in 4:
				k.at(b + Vector3(r.range_f(-0.8, 0.8) * h * 0.25, 0, r.range_f(-0.4, 0.4)), turn + j * 40.0)
				k._turn.basis = k._turn.basis * Basis(Vector3(0, 0, 1), r.range_f(-0.35, 0.35))
				k.drum(Vector3.ZERO, h * 0.09, h * 0.12, h * (0.55 - j * 0.1), "canvas", "", 5, 0.10)
				k.drum(Vector3(0, h * (0.55 - j * 0.1), 0), h * 0.12, 0.0, h * 0.28, "canvas", "", 5, 0.16)
		"graves":
			for j: int in 5:
				k.at(s._on(p + Vector2((j - 2) * 0.95, r.range_f(-0.5, 0.5)), -0.1), r.range_f(-14, 14))
				if j % 3 == 1:
					k.box(Vector3.ZERO, Vector3(0.14, h * 0.32, 0.12), "planks_old").box(Vector3(0, h * 0.20, 0.02), Vector3(0.55, 0.13, 0.10), "planks_old")
				else:
					k.box(Vector3.ZERO, Vector3(0.62, h * r.range_f(0.18, 0.32), 0.20), "wall", "wall_top")
		"ribs":
			for j: int in 5:
				var tall: float = h * (0.55 + 0.4 * sin((j + 0.5) / 5.0 * PI))
				k.at(b, turn + 90.0)
				for side: float in [-1.0, 1.0]:
					k.drum(Vector3(side * h * 0.28, 0, (j - 2) * h * 0.22), h * 0.045, h * 0.035, tall * 0.62, "bone", "", 5)
					k.box(Vector3(side * h * 0.20, tall * 0.60, (j - 2) * h * 0.22), Vector3(h * 0.20, h * 0.05, h * 0.05), "bone")
		"spires":
			k.at(b, turn).drum(Vector3.ZERO, h * 0.24, h * 0.13, h * 0.62, s._t("rock"), "", 6)
			k.drum(Vector3(h * 0.03, h * 0.62, 0), h * 0.13, 0.02, h * 0.42, s._t("rock"), "", 5)
			k.drum(Vector3(h * 0.26, 0, h * 0.10), h * 0.13, 0.02, h * 0.46, s._t("rock"), "", 5)
		"shards":                                     # they hang there, and nobody has asked why
			var up: float = h * r.range_f(0.30, 0.6)
			k.at(b + Vector3(0, up, 0), turn).drum(Vector3.ZERO, 0.03, h * 0.30, h * 0.34, s._t("rock"), "", 6)
			k.drum(Vector3(0, h * 0.34, 0), h * 0.30, h * 0.26, h * 0.08, s._t("grass"), s._t("grass"), 6)
			k.drum(Vector3(h * 0.38, -h * 0.12, 0), 0.02, h * 0.10, h * 0.14, s._t("rock"), s._t("rock"), 5)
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
			var tilt: float = r.range_f(-0.16, 0.16)
			k.at(b, turn)
			k._turn.basis = k._turn.basis * Basis(Vector3(0, 0, 1), tilt)
			k.box(Vector3(0, -0.4, 0), Vector3(h * 0.72, h * 0.22 + 0.4, h * 0.55), "planks_old")
			k.tent(Vector3(0, h * 0.22, 0), h * 0.9, h * 0.75, h * 0.42, "hay" if i % 2 == 0 else "roof")
			k.box(Vector3(h * 0.18, h * 0.36, -h * 0.1), Vector3(h * 0.11, h * 0.34, h * 0.11), "wall", "coal")
		"towers":
			k.at(b, turn).box(Vector3.ZERO, Vector3(h * 0.36, h * 0.82, h * 0.36), "wall", "wall_top")
			k.box(Vector3(-h * 0.11, h * 0.82, 0), Vector3(h * 0.13, h * 0.20, h * 0.36), "wall", "wall_top")
			k.box(Vector3(0, h * 0.50, h * 0.185), Vector3(h * 0.09, h * 0.17, 0.05), "coal")
			k.box(Vector3(h * 0.36, 0, h * 0.05), Vector3(h * 0.36, h * 0.24, h * 0.16), "wall", "wall_top")
		"reeds":
			k.sway = 0.14
			for j: int in 9:
				k.drum(s._on(p + Vector2(r.range_f(-1.4, 1.4), r.range_f(-0.6, 0.6)), -0.1), 0.05, 0.02, h * r.range_f(0.24, 0.42), "hay" if j % 3 == 0 else s._t("tree"), "", 4)
			k.sway = 0.0
		"trees":                                     # one that has pulled its feet out of the ground
			k.at(b, turn)
			for j: int in 5:
				var a: float = TAU * j / 5.0
				k.box(Vector3(cos(a) * h * 0.15, 0, sin(a) * h * 0.12), Vector3(h * 0.07, h * 0.20, h * 0.07), "logs_old")
			k.drum(Vector3(0, h * 0.18, 0), h * 0.13, h * 0.09, h * 0.42, "logs_old", "", 7)
			k.sway = 0.05
			k.drum(Vector3(0, h * 0.52, 0), h * 0.22, h * 0.34, h * 0.14, s._t("tree"), "", 9)
			k.drum(Vector3(0, h * 0.66, 0), h * 0.34, h * 0.12, h * 0.26, s._t("tree"), s._t("tree"), 9)
			k.sway = 0.0
		"caps":
			k.at(b, turn).drum(Vector3.ZERO, h * 0.08, h * 0.05, h * 0.48, "bone", "", 7)
			k.drum(Vector3(0, h * 0.44, 0), h * 0.30, h * 0.20, h * 0.10, "canvas_red", "", 10)
			k.drum(Vector3(0, h * 0.54, 0), h * 0.20, 0.03, h * 0.09, "canvas_red", "", 10)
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
