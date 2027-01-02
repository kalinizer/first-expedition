extends RefCounted


func run(tree: SceneTree) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var names: Array = a[1].split(",")
	if a[1].begins_with("seeds"):
		names = range(int(a[1].trim_prefix("seeds"))).map(func(i: int) -> String: return str(i))
	elif a[1].ends_with("*"):
		names = Pieces.names().filter(func(n: String) -> bool: return n.begins_with(a[1].trim_suffix("*")))
	var wide: float = float(a[3]) if a.size() > 3 else 5.0
	var k: CitadelKit = CitadelKit.new()
	var across: int = mini(5 if names.size() <= 15 else 8, names.size())
	var rows: int = ceili(names.size() / float(across))
	for i: int in names.size():
		@warning_ignore("integer_division")
		k.at(Vector3((i % across - (across - 1) / 2.0) * wide, 0, (i / across) * wide * 1.9), float(a[2]) if a.size() > 2 else 0.0)
		if a[1].begins_with("seeds"):        # seeds20*: the pillars of twenty worlds
			_of_world(k, i)
			continue
		if str(names[i]).begins_with("grave:"):          # grave:riders: how that people marks the place
			OutlandBuilder._grave(k, Vector3.ZERO, str(names[i]).get_slice(":", 1), 0)
			continue
		k.piece(names[i])
		var count: int = 0
		for p: Dictionary in Pieces.parts(names[i]):
			@warning_ignore("integer_division")
			count += (p["points"] as PackedVector3Array).size() / 3
		print("%s %d" % [names[i], count])
	k.at(Vector3.ZERO)
	k.floor_rect(Rect2(-60, -60, 120, 120), 0.0, "cobble")
	tree.root.add_child(k.node())
	for m: ShaderMaterial in [Surfaces.material(), Surfaces.solid()]:
		m.set_shader_parameter("wet", float(a[4]) if a.size() > 4 else 0.0)
		m.set_shader_parameter("snowed", float(a[5]) if a.size() > 5 else 0.0)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_energy = 1.5
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	tree.root.add_child(sun)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("7d8894")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("a9b9d0")
	air.environment.ambient_light_energy = 0.7
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	tree.root.add_child(air)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(across * wide * 0.62, rows * 9.0)
	cam.rotation_degrees = Vector3(-28, 0, 0)
	cam.position = Vector3(0, 2.6, (rows - 1) * wide * 0.95) + cam.basis.z * 60.0
	cam.far = 200.0
	tree.root.add_child(cam)
	cam.current = true
	for i: int in 12:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(a[0])


func _of_world(k: CitadelKit, root: int) -> void:
	for f: int in range(1, 40):
		var b: FloorBlueprint = FloorBlueprint.new()
		b.floor_number = f
		b.place = {"kind": "tombs", "age": "old"}
		Peoples.built(b, root)
		if not b.place.has("pillar") or b.place["people"] != Peoples.of(root)["main"]:
			continue
		k.swap = ArenaKit.MADE_OF.merged(b.place["made_of"], true)
		Landmark.pillar(k, b.place["pillar"])
		k.swap = {}
		print(root, " ", b.place["people"], " ", b.place["pillar"])
		return
