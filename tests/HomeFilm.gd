extends SceneTree
## Films life in the citadel, close to somebody who walks: godot --path . --resolution 960x720 --fixed-fps 60 --write-movie out.avi --script res://tests/HomeFilm.gd -- seconds before|apex
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var motion: GDScript = load("res://render/motion/Motion.gd")
	motion.set("on", args[1] == "apex")
	seed(3)
	var gs: Node = root.get_node("GameState")
	gs.slot = "user://home_film_%s.sav" % args[1]
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	gs.new_account(root.get_node("SeedManager").seed_from_text("21"), "Standard")
	main.screen.started.emit()
	gs.session.citadel.gold = 90000
	for i: int in 8:
		gs.session.summon("normal")
	var who: String = ""
	var at: Vector3 = Vector3.INF
	for i: int in int(float(args[0]) * 60.0):
		await process_frame
		var crowd: Node = main.crowd
		if crowd == null or crowd.actors.is_empty():
			continue
		if main.screen is CanvasItem:
			main.screen.visible = false
		if who == "" or i % 240 == 0:
			for id: String in crowd.actors:
				if id != who and crowd.actors[id]["state"] == "walk":
					who = id
					break
		if who == "" or not crowd.actors.has(who):
			continue
		var there: Vector3 = crowd.actors[who]["pos"] + Vector3(0, 0.8, 0)
		at = there if not at.is_finite() or at.distance_to(there) > 6.0 else at.lerp(there, 0.1)
		var eye: Camera3D = main.camera
		eye.set("goal_focus", at)
		eye.set("focus", at)
		eye.set("goal_distance", 9.0)
		eye.set("distance", 9.0)
	quit()
