extends RefCounted
## from: seconds of the fight that go by before the picture is worth looking at; they are cut off afterwards.
func run(tree: SceneTree) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Motion.on = args[3] == "apex"
	seed(5)
	var s: GameSession = TheftTrialRun.begun(int(args[0]), 11, false, [] as Array[String])
	var sim: CombatSimulator = s.raid
	var bot: TestBot = TestBot.new(s)
	tree.root.get_node("GameState").session = s
	var view: ArenaView = ArenaView.new()
	var eye: MasterCamera = MasterCamera.new()
	tree.root.add_child(eye)
	tree.root.add_child(view)
	view.set_process(false)
	eye.set_process(false)
	view.open(sim, eye, TacticalSwipeOverlay.new())
	view.follow = false
	eye.current = true
	var bank: float = 0.0
	var at: Vector3 = Vector3.INF
	for i: int in int((float(args[1]) + float(args[2])) * 60.0):
		bank += 1.0 / 60.0
		if bank >= CombatSimulator.DT and sim.outcome == "":
			bank -= CombatSimulator.DT
			sim.events.clear()
			sim.tick()
			if sim.ticks % 6 == 0:
				bot._command(sim)
			view._on_tick(sim)
		view._process(1.0 / 60.0)
		var mid: Vector2 = Vector2.ZERO
		var n: float = 0.0
		for u: CombatUnit in sim.units:
			if u.team == 0 and not u.dead:
				mid += u.pos
				n += 1.0
		if n > 0.0:
			var there: Vector3 = ArenaView.to3(mid / n, 0.8)
			at = there if not at.is_finite() else at.lerp(there, 0.04)
		eye.focus = at
		eye.distance = 9.5
		eye.global_position = at + eye.global_basis.z * 9.5
		await tree.process_frame
	Motion.on = true
