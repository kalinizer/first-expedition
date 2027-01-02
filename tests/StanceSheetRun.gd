extends RefCounted
## One row for each name: a blow in seven moments, from the front and a little above and then from their right side; a stance four times round.
const CELL: Vector2i = Vector2i(190, 210)
const PPM: float = 82.0
const AT: Array[float] = [0.0, 2.0, 3.1, 4.0, 5.0, 7.0]
const WEARS: Dictionary = {"man": ["body_leather", "head_beard"], "woman": ["body_leather_slim", "head_long_slim"], "goblin": ["body_goblin_leather", "head_goblin"], "hob": ["body_hob", "head_hob"], "warg": ["body_warg"], "toad": ["body_toad"], "worm": ["body_worm"], "moth": ["body_moth"], "tusker": ["body_tusker"]}


func run(tree: SceneTree, args: PackedStringArray) -> void:
	Motion.on = not args.has("raw")
	var names: Array = Array(args).slice(2).filter(func(a: String) -> bool: return a != "raw")
	var port: SubViewport = SubViewport.new()
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	port.size = Vector2i(CELL.x * AT.size() * 2, CELL.y * names.size())
	tree.root.add_child(port)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.rotation.x = -deg_to_rad(20.0)
	eye.size = port.size.y / PPM
	eye.far = 300.0
	port.add_child(eye)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("aeb6c2")
	port.add_child(env)
	var show: LiveFigures = LiveFigures.new()
	port.add_child(show)
	var up: Vector3 = Vector3.UP / cos(eye.rotation.x)
	eye.position = eye.basis.y * 0.85 + eye.basis.z * 60.0
	var t0: int = Time.get_ticks_msec()
	LiveFigures._kind(args[1])
	print("taught in ", Time.get_ticks_msec() - t0, " ms")
	for i: int in 34:
		show.begin()
		for row: int in names.size():
			var said: PackedStringArray = (names[row] as String).split(":")
			var layers: Array[String] = []
			layers.assign(WEARS[args[1]] + Array((said[1] if said.size() > 1 else "main_sword" if (WEARS[args[1]] as Array).size() > 1 else "").split("+", false)))
			var spans: Dictionary = LiveFigures._kind(args[1]).spans
			for n: int in AT.size() * 2:
				var at: Vector3 = Vector3((n - AT.size() + 0.5) * CELL.x / PPM, 0, 0) - up * ((row - (names.size() - 1) * 0.5) * CELL.y / PPM)
				var loop: bool = bool(spans[said[0]][2])
				var long: float = float(spans[said[0]][1])
				var t: float = 0.3 if loop else AT[n % AT.size()] / 7.0 * long * 0.999
				var face: Vector2 = Vector2.from_angle(n * PI / 6.0) if loop else Vector2(0.35, 1).normalized() if n < AT.size() else Vector2(-1, 0.1).normalized()
				if not loop and not args.has("raw"):
					t = maxf(0.001, t - (33 - i) / 60.0)
				show.add([row, n], layers, 3, at, said[0], t, face, 1.0 / 60.0)
		show.finish(1.0 / 60.0)
		await tree.process_frame
	await RenderingServer.frame_post_draw
	port.get_texture().get_image().save_png(args[0])
