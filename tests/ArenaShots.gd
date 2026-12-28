extends SceneTree
## Pictures of a fight in the real client. Needs a window (or xvfb-run).
##   godot --path . --script res://tests/ArenaShots.gd -- <out_dir> <floor> <moments> [look] [seed]
## moments, separated by commas: a number is a time in the fight in seconds; a word is an event, taken a
## moment after it happens ("slam", "burst", "hit", "flare", "portal", "telegraph" ...). "word+0.4" waits longer.
## look: draws the floor with another set from data/arena_looks.json.

var _seen: Dictionary = {}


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
	gs.new_account(int(a[4]) if a.size() > 4 else 4812, "Standard")
	main.screen.started.emit()
	var s: Object = gs.session
	s.citadel.gold = 50000
	var squad: Array[String] = []
	for i: int in 5:
		s.summon("normal")
		s.heroes[i].loyalty = 85.0
		s.heroes[i].gain_xp(900 if int(a[1]) > 2 else 300)
		squad.append(s.heroes[i].hero_id)
	s.floors_cleared = int(a[1]) - 1
	if a.size() > 3 and a[3] != "" and a[3] != "-":
		load("res://render/arena/ArenaLooks.gd").override = a[3]
	gs.paused = true
	print(s.start_expedition(int(a[1]), squad, squad[0]))
	main._leave_base()
	main._enter_tower()
	await process_frame
	gs.raid_ticked.connect(func(sim: Object) -> void:
		for e: Dictionary in sim.events:
			if not _seen.has(e["t"]):
				_seen[e["t"]] = sim.time)
	var bot: Object = load("res://tests/Bot.gd").new(s, true)
	bot.evacuates = false
	var name: String = "f%s%s" % [a[1], "_" + a[3] if a.size() > 3 and a[3] not in ["", "-"] else ""]
	var asks: float = 0.0
	for m: String in a[2].split(",", false):
		var word: String = m.get_slice("+", 0)
		var late: float = float(m.get_slice("+", 1)) if m.contains("+") else 0.08
		if word in ["flare", "portal", "arrow"]:
			var mid: Vector2 = s.raid.living(0)[0].pos
			s.raid.ctl.ce = 100.0
			s.raid.ctl.flare_cd = 0.0
			match word:
				"flare": gs.rally_flare(mid)
				"portal": gs.emergency_evacuate()
				"arrow": gs.issue_tactical_arrow(mid, mid + Vector2(5, 0))
		_seen.erase(word)
		# Nothing is drawn until just before the moment, so a picture costs seconds even on a slow machine
		var until: float = float(word) - 0.5 if word.is_valid_float() else INF
		while s.raid.outcome == "" and s.raid.time < until and not _seen.has(word):
			main.arena.fx._live.clear()          # or everything since the start would still be in the air
			main.arena.sparks._live.clear()
			main.swipe._numbers.clear()
			gs.advance_raid(0.05)
			if s.raid.time > asks:
				asks = s.raid.time + 0.4
				bot._command(s.raid)
		gs.paused = false
		var stop: float = float(word) if word.is_valid_float() else s.raid.time + late
		var frames: int = 0
		main.arena._aim_camera(0.0)
		main.camera.snap()
		while s.raid != null and s.raid.time < stop and frames < 90:
			frames += 1
			await process_frame
		gs.paused = true
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0].path_join("%s_%s.png" % [name, word]))
		print(name, " ", m, " at ", snappedf(s.raid.time, 0.1) if s.raid != null else -1.0,
			"  calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
