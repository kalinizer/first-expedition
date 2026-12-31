extends RefCounted
const MEN: Array = [["body_leather", "head_short", "main_sword"], ["body_goblin_leather", "head_goblin", "main_spear"], ["body_warg"]]
func run(tree: SceneTree) -> void:
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 5.6
	eye.rotation.x = -deg_to_rad(MasterCamera.PITCH)
	tree.root.add_child(eye)
	eye.current = true
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6d7480")
	tree.root.add_child(env)
	var both: Array = [LiveFigures.new(), LiveFigures.new()]
	for f: LiveFigures in both:
		tree.root.add_child(f)
	for i: int in 9:                      # posts, to see whether a foot stands
		var post: MeshInstance3D = MeshInstance3D.new()
		post.mesh = BoxMesh.new()
		(post.mesh as BoxMesh).size = Vector3(0.03, 0.01, 6.0)
		post.position = Vector3(i - 4, 0, 0)
		tree.root.add_child(post)
	var dt: float = 1.0 / 60.0
	var fast: float = float(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 1.4
	for i: int in 180:
		var t: float = i * dt
		var x: float = minf(t, 2.0) * fast
		for n: int in 2:
			Motion.on = n == 1
			(both[n] as LiveFigures).begin()
			for m: int in MEN.size():
				var layers: Array[String] = []
				layers.assign(MEN[m])
				both[n].add(m, layers, 0, Vector3(x - 4.2 + m * 2.3, 0, -1.2 + n * 2.9), "walk" if t < 2.0 else "ready", t, Vector2.RIGHT, dt)
			both[n].finish(dt)
		eye.position = Vector3(x - 1.9 if fast > 1.5 else 0.0, 0, 0) + eye.basis.z * 20.0
		await tree.process_frame
	Motion.on = true
	tree.quit()
