extends RefCounted
## Takes a picture from behind the leader and one from the leader's eyes, every second of a real fight.
func run(tree: SceneTree) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	seed(5)
	DirAccess.make_dir_recursive_absolute(args[2])
	var s: GameSession = TheftTrialRun.begun(int(args[0]), 11, false, [] as Array[String])
	var sim: CombatSimulator = s.raid
	var bot: TestBot = TestBot.new(s)
	tree.root.get_node("GameState").session = s
	var view: ArenaView = ArenaView.new()
	var high: MasterCamera = MasterCamera.new()
	tree.root.add_child(high)
	tree.root.add_child(view)
	view.set_process(false)
	high.set_process(false)
	view.open(sim, high, TacticalSwipeOverlay.new())
	view.follow = false
	view.people.stand_straight()
	var eye: Camera3D = Camera3D.new()
	eye.near = 0.05
	eye.far = 400.0
	eye.fov = 50.0
	tree.root.add_child(eye)
	eye.current = true
	var lead: CombatUnit = sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0)[0]
	var way: Vector3 = Vector3(0, 0, -1)
	var bank: float = 0.0
	for i: int in int(float(args[1]) * 30.0):
		bank += 1.0 / 30.0
		while bank >= CombatSimulator.DT and sim.outcome == "":
			bank -= CombatSimulator.DT
			sim.events.clear()
			sim.tick()
			if sim.ticks % 6 == 0:
				bot._command(sim)
			view._on_tick(sim)
		view._process(1.0 / 30.0)
		var foe: CombatUnit = sim.unit(lead.target)
		var at: Vector3 = view.shown_position(lead.uid)
		if foe != null:
			var to: Vector3 = view.shown_position(foe.uid) - at
			to.y = 0.0
			if to.length() > 0.3:
				way = way.slerp(to.normalized(), 0.15).normalized()
		for how: String in ["behind", "eyes"]:
			if i % 45 != 44:
				break
			if how == "behind":
				eye.global_position = at - way * 2.6 + Vector3.UP * 1.9 + way.cross(Vector3.UP) * 0.7
				eye.look_at(at + way * 3.0 + Vector3.UP * 1.1)
			else:
				var e: Vector3 = view.people.eyes_of(lead.uid)
				eye.global_position = e + way * 0.14
				eye.look_at(eye.global_position + way * 3.0 - Vector3.UP * 0.25)
			await tree.process_frame
			await RenderingServer.frame_post_draw
			tree.root.get_texture().get_image().save_jpg(args[2].path_join("%s_%02d.jpg" % [how, i / 45]))
		await tree.process_frame
