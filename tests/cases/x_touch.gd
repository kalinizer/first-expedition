extends TestCase
## One finger that moves looks around, one that stays gives orders, two pinch; and what a weaker machine does to keep up.


func title() -> String:
	return "Touch and pace: dragging, holding, throwing, and a picture that keeps up"


func run() -> void:
	_pace()
	await _reader()
	await _camera()
	await _hands()
	finished = true


func _finger(r: GestureReader, at: Vector2, down: bool, index: int = 0) -> void:
	var t: InputEventScreenTouch = InputEventScreenTouch.new()
	t.position = at
	t.pressed = down
	t.index = index
	r._unhandled_input(t)


func _move(r: GestureReader, at: Vector2, index: int = 0) -> void:
	var d: InputEventScreenDrag = InputEventScreenDrag.new()
	d.position = at
	d.index = index
	r._unhandled_input(d)


func _reader() -> void:
	var r: GestureReader = GestureReader.new()
	suite.root.add_child(r)
	var told: Array[String] = []
	var way: Array[Vector2] = [Vector2.ZERO]
	r.tapped.connect(func(_at: Vector2) -> void: told.append("tap"))
	r.held.connect(func(_at: Vector2) -> void: told.append("hold"))
	r.dropped.connect(func(_at: Vector2) -> void: told.append("drop"))
	r.cancelled.connect(func() -> void: told.append("cancel"))
	r.flung.connect(func(_s: Vector2) -> void: told.append("fling"))
	r.panned.connect(func(d: Vector2) -> void: way[0] += d)
	_finger(r, Vector2(100, 100), true)
	_finger(r, Vector2(104, 100), false)
	same(told, ["tap"] as Array[String], "a short touch is a tap")
	told.clear()
	var look: Callable = func(from: Vector2, at: Vector2) -> void:
		r.look_around()
		r.panned.emit(at - from)
	r.swiped.connect(look)
	_finger(r, Vector2(100, 100), true)
	for x: int in [120, 150, 190]:
		_move(r, Vector2(x, 130))
	_finger(r, Vector2(190, 130), false)
	same(way[0], Vector2(90, 30), "the view goes exactly as far as the finger")
	same(told, ["fling"] as Array[String], "a finger that lets go while moving throws the view, and is neither a tap nor an order")
	same(r.phase, GestureReader.Phase.NONE, "and then nothing is held")
	told.clear()
	_finger(r, Vector2(100, 100), true)
	_move(r, Vector2(140, 100))
	OS.delay_msec(120)                     # the reader goes by the real clock, the suite does not
	_finger(r, Vector2(140, 100), false)
	same(told, [] as Array[String], "one that rests first throws nothing")
	r.swiped.disconnect(look)
	_finger(r, Vector2(100, 100), true)
	OS.delay_msec(300)
	await suite.process_frame
	await suite.process_frame
	_move(r, Vector2(160, 100))
	_finger(r, Vector2(160, 100), false)
	same(told, ["hold", "drop"] as Array[String], "a finger that stays first carries something")
	told.clear()
	way[0] = Vector2.ZERO
	_finger(r, Vector2(100, 100), true)
	_finger(r, Vector2(300, 100), true, 1)
	_finger(r, Vector2(100, 100), false)
	_move(r, Vector2(320, 110), 1)
	_finger(r, Vector2(320, 110), false, 1)
	same(way[0], Vector2(20, 10), "after a pinch the finger that stays down still moves the view")
	check(not told.has("tap") and not told.has("drop"), "and does nothing else", str(told))
	r.queue_free()


func _camera() -> void:
	var c: MasterCamera = MasterCamera.new()
	suite.root.add_child(c)
	c.limits = Rect2(-50, -50, 100, 100)
	c.goal_distance = 30.0
	c.snap()
	var at: Vector2 = c.get_viewport().get_visible_rect().size * 0.5
	var before: Vector3 = c.ground_point(at)
	c.pan_pixels(Vector2(3, 0), true)
	c._place()
	near(c.ground_point(at + Vector2(3, 0)).x, before.x, "the ground stays under the finger", 0.02)
	check(c.focus.is_equal_approx(c.goal_focus), "without coming after it")
	var went: Vector3 = c.pan_pixels(Vector2(-100000, 0), true)
	check(absf(c.goal_focus.x) <= 50.0 and absf(went.x) < 101.0, "it stops at the edge of the land and says how far it went")
	c.queue_free()
	await suite.process_frame


func _pace() -> void:
	near(Quality.LINES["medium"], 1080.0, "medium draws at most 1080 lines on a handheld")
	Quality.level = "medium"
	near(Quality.scale_for(Vector2i(3200, 2136), true), 1080.0 / 2136.0, "a very sharp tablet draws its 3D coarser")
	check(Quality.scale_for(Vector2i(3200, 2136), false) > 0.6, "a computer does not")
	near(Pace.step(1.0, 16.7, 12.0, 0.0), 1.0, "nothing changes while it keeps up")
	check(Pace.step(1.0, 24.0, 20.0, 0.0) < 1.0, "it gets coarser when the card cannot follow")
	near(Pace.step(1.0, 33.0, 5.0, 0.0), 1.0, "but not when something else is slow")
	near(Pace.step(Pace.LEAST, 40.0, 38.0, 0.0), Pace.LEAST, "and never below the floor")
	near(Pace.step(0.8, 16.7, 8.0, 1.0), 0.8, "it waits before it dares to be finer again")
	check(Pace.step(0.8, 16.7, 8.0, 10.0) > 0.8, "and then does")
	near(Pace.step(1.0, 33.4, 20.0, 0.0, 1000.0 / Pace.SAVED), 1.0, "with the battery saver thirty pictures a second are as they should be")
	same([Pace.cap(true, false, true), Pace.cap(false, false, true), Pace.cap(true, true, true), Pace.cap(true, true, false)], [60, 0, 30, 10], "sixty on a handheld, thirty to save the battery, ten behind another window")
	check(Quality.tears("Adreno (TM) 825") and not Quality.tears("Adreno (TM) 740") and not Quality.tears("Mali-G715"), "only the chips that tear a picture are given smoothed edges")


## The same fingers in the real client, at home and in a fight.
func _hands() -> void:
	var g: Node = suite.root.get_node("GameState")
	var old: String = g.slot
	g.slot = "user://suite_touch_%d.sav" % OS.get_process_id()
	IronmanSerializer.erase(g.slot)
	Sound.muted = true
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	var window: Vector2i = main.get_window().size
	main.get_window().size = Vector2i(1280, 720)
	await _wait()
	g.new_account(4812, "Standard")
	for i: int in 5:
		g.summon("normal")
	calm(g.session)
	main.screen.started.emit()
	await _wait()
	g.set_speed(0)
	var r: GestureReader = main.gestures
	var middle: Vector2 = main.camera.get_viewport().get_visible_rect().size * 0.5
	var was: Vector3 = main.camera.goal_focus
	_finger(r, middle, true)
	_move(r, middle + Vector2(-20, 0))
	_move(r, middle + Vector2(-30, 0))
	check(main.camera.goal_focus.x > was.x, "at home one finger moves the view", "%s to %s" % [was, main.camera.goal_focus])
	OS.delay_msec(80)
	_finger(r, middle + Vector2(-30, 0), false)
	var id: String = g.session.heroes[0].hero_id
	main.camera.goal_focus = main.crowd.actors[id]["pos"]
	main.camera.goal_distance = 20.0
	main.camera.snap()
	var on: Vector2 = main.camera.unproject_position(main.crowd.actors[id]["pos"] + Vector3(0, 1.1, 0))
	var whom: String = main.crowd.pick(main.camera, on, 34.0)
	_finger(r, on, true)
	OS.delay_msec(270)
	r._process(0.0)
	same(main._lifted, whom, "a finger that stays on somebody lifts them")
	_finger(r, on, false)
	check(main._lifted == "" and main.dossier.hero_id == whom, "and if it lets go again without moving, it was a slow touch: their page opens", main.dossier.hero_id)
	main.dossier.dismiss()
	g.start_expedition(1, ids(g.session), g.session.heroes[0].hero_id)
	main._leave_base()
	main._enter_tower()
	await _wait()
	var arena: ArenaView = main.arena
	var sim: CombatSimulator = arena.sim
	sim.ctl.ce = 100.0
	g.paused = false
	arena._aim_camera(0.0)
	main.camera.snap()
	var one: Vector2 = main.camera.unproject_position(ArenaView.to3(sim.living(0)[0].pos, 1.0))
	check(arena.on_squad(one, 58.0) and not arena.on_squad(one + Vector2(0, -400), 58.0), "the fight knows a finger on the squad from one beside it")
	var free: Vector2 = one + Vector2(300, -300)
	was = main.camera.goal_focus
	_finger(r, free, true)
	_move(r, free + Vector2(-30, 0))
	_move(r, free + Vector2(-60, 0))
	check(not main.swipe.aiming and sim.ctl.ce >= 99.0 and arena.pan_offset.length() + (main.camera.goal_focus - was).length() > 0.0, "in a fight a drag beside the squad looks around and costs nothing", str(sim.ctl.ce))
	_finger(r, free + Vector2(-60, 0), false)
	_finger(r, one, true)
	_move(r, one + Vector2(40, 0))
	check(main.swipe.aiming, "a drag from the squad is an order")
	_finger(r, one + Vector2(40, 0), true, 1)
	check(not main.swipe.aiming, "which a second finger calls off")
	_finger(r, one, false)
	_finger(r, one, false, 1)
	_finger(r, free, true)
	OS.delay_msec(270)
	r._process(0.0)
	check(main.swipe.aiming, "and from anywhere else an order begins with holding still")
	_finger(r, free, false)
	main.get_window().size = window
	main.queue_free()
	await _wait()
	g.paused = false
	g.session = null
	IronmanSerializer.erase(g.slot)
	g.slot = old
	Sound.muted = false


func _wait(frames: int = 5) -> void:
	for i: int in frames:
		await suite.process_frame
