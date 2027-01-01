extends SceneTree
## Can people be told from the ground, and from each other? Photographs real fights and writes what tools/dev/see.py measures.
##   godot --path . --resolution 1280x720 --script res://tests/SeeThem.gd -- <out_dir> <floor:seed:seconds>
## One fight for each start: full.png as the player sees it, with.png and without.png without screen, rain or mist, the second one without people,
## and who.json with every fighter's place on the screen.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var gs: Node = root.get_node("GameState")
	gs.autosave = false
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i: int in 3:
		await process_frame
	var p: PackedStringArray = a[1].split(":")
	await _fight(gs, main, a[0], int(p[0]), int(p[1]), float(p[2]))
	quit()


func _fight(gs: Node, main: Node, out: String, floor_num: int, seed: int, until: float) -> void:
	gs.new_account(seed, "Standard")
	main.screen.started.emit()
	var s: Object = gs.session
	s.citadel.gold = 50000
	var squad: Array[String] = []
	for i: int in 5:
		s.summon("normal")
		s.heroes[i].loyalty = 85.0
		s.heroes[i].gain_xp(300 + 250 * floor_num)
		squad.append(s.heroes[i].hero_id)
	s.floors_cleared = floor_num - 1
	gs.paused = true
	s.start_expedition(floor_num, squad, squad[0])
	main._leave_base()
	main._enter_tower()
	await process_frame
	var bot: Object = load("res://tests/Bot.gd").new(s, true)
	bot.evacuates = false
	var asks: float = 0.0
	while s.raid != null and s.raid.outcome == "" and s.raid.time < until and s.raid.time < 90.0:
		main.arena.fx._live.clear()
		main.arena.sparks._live.clear()
		main.swipe._numbers.clear()
		gs.advance_raid(0.05)
		if s.raid != null and s.raid.time > asks:
			asks = s.raid.time + 0.4
			bot._command(s.raid)
		# A picture of people walking somewhere says little: wait until somebody is near somebody
		if s.raid != null and s.raid.time >= until - 0.05 and not _met(s.raid):
			until += 1.0
	if s.raid == null:
		print("floor ", floor_num, " was over too soon")
		return
	print("light ", floor_num, " %.3f" % main.arena.place.ground_light(), " far %.1f" % main.camera.goal_distance)
	gs.paused = false
	main.arena._aim_camera(0.0)
	main.camera.snap()
	for i: int in 24:
		await process_frame
	gs.paused = true
	Engine.time_scale = 0.0                  # grass, water and rain wait too, or they would count as people
	var name: String = out.path_join("f%d_%d" % [floor_num, seed])
	await _shot(name + "_full.png")
	main.combat_hud.visible = false
	main.swipe.visible = false
	var hidden: Array[Node3D] = []
	for n: Node in main.arena.find_children("*", "Node3D", true, false):
		if String(n.name) in ["Rain", "Sheet"] and (n as Node3D).visible:
			(n as Node3D).visible = false
			hidden.append(n)
	await _shot(name + "_with.png")
	main.arena.people.visible = false
	await _shot(name + "_without.png")
	main.arena.people.visible = true
	for n: Node3D in hidden:
		n.visible = true
	main.combat_hud.visible = true
	main.swipe.visible = true
	var who: Array = []
	var fine: float = float(Image.load_from_file(name + "_with.png").get_width()) / main.camera.get_viewport().get_visible_rect().size.x      # the interface counts in other steps than the picture
	for team: int in 2:
		for u: Object in s.raid.living(team):
			var at: Vector3 = main.arena.shown_position(u.uid)
			var foot: Vector2 = main.camera.unproject_position(at) * fine
			var head: Vector2 = main.camera.unproject_position(at + Vector3(0, 1.8, 0)) * fine
			who.append({"uid": u.uid, "team": team, "kind": u.kind if team == 1 else "hero", "foot": [foot.x, foot.y], "head": [head.x, head.y]})
	FileAccess.open(name + "_who.json", FileAccess.WRITE).store_string(JSON.stringify(who))
	print("floor ", floor_num, " at ", snappedf(s.raid.time, 0.1), " ", who.size(), " fighters")
	s.raid = null


func _met(sim: Object) -> bool:
	for u: Object in sim.living(0):
		for f: Object in sim.living(1):
			if u.pos.distance_to(f.pos) < 3.5:
				return true
	return false


func _shot(path: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
