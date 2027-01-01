class_name HomeShotsRun extends RefCounted
## The body of tests/HomeShots.gd, apart because it names project classes.

var tree: SceneTree
var main: Node
var s: GameSession
var out: String


func run(of: SceneTree, a: PackedStringArray) -> void:
	tree = of
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Sound.muted = true
	var gs: Node = tree.root.get_node("GameState")
	gs.autosave = false
	main = load("res://Main.tscn").instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	gs.new_account(4401, "Standard")
	main.screen.started.emit()
	gs.paused = true
	s = HomeTrialRun.people(4401, 18)
	gs.session = s
	main._dress_citadel()
	for pair: Array in [[0, 1], [4, 5], [8, 9], [12, 13]]:
		friends(pair[0], pair[1])
	for i: int in 30:
		s.advance_hour()
		s.decision = {}
	die(7, 2)
	main._dress_citadel()
	await at_hour(19)
	var table: Vector3 = main.crowd._board._sites[0]
	await shot("supper", table, 17.0)
	await shot("supper_wide", table + Vector3(0, 0, 7), 34.0)
	var gap: int = 0
	var seats: Array[Dictionary] = Supper.seats(s)
	for i: int in seats.size():
		if seats[i]["dead"]:
			gap = i
	print("SHOTS table ", seats.map(func(e: Dictionary) -> String: return ("DEAD" if e["dead"] else s.hero(e["id"]).given_name() if e["id"] != "" else "-") + (" plate" if e["plate"] else "")), " set out ", main.crowd._board.plates(), " gap ", gap)
	await shot("plate", main.crowd._board.seat(gap)["at"], 13.0)
	await at_hour(10)
	while Visits.now(s).is_empty() or not Visits.now(s)[0]["bed"]:
		await at_hour((s.clock.hour_of_day() + 1) % 24)
		if s.clock.day() > 4:
			break
	print("SHOTS visits ", Visits.now(s).map(func(v: Dictionary) -> String: return "%s bed=%s sitter=%s" % [s.hero(v["who"]).given_name(), v["bed"], v["sitter"]]))
	if not Visits.now(s).is_empty():
		await shot("grief", main.crowd.position_of(Visits.now(s)[0]["who"]), 13.0)
	for i: int in 2:
		await at_hour(9 + i * 5)
		var seen: int = 0
		var tally: Dictionary = {}
		for frame: int in 900:
			main.crowd._process(0.05)
			if frame % 4 == 0:
				await tree.process_frame
			for h: HeroData in s.heroes:
				var ac: Dictionary = main.crowd.actors.get(h.hero_id, {})
				if ac.is_empty() or seen >= 3 or SupperBoard._roofed(ac["pos"]):
					continue
				var r: Dictionary = ac.get("habit", {})
				if frame == 0:
					tally[main.crowd._doing(ac)] = int(tally.get(main.crowd._doing(ac), 0)) + 1
				if not r.is_empty() and r.has("clip") and float(ac["t"]) > 0.5 and not ac.get("pictured", false):
					ac["pictured"] = true
					seen += 1
					print("SHOTS habit%d%d %s %s" % [i, seen, h.given_name(), r["page"]])
					main.crowd.set_process(false)
					await shot("habit%d%d" % [i, seen], ac["pos"] + Vector3(0, 1.4, 0), 13.0, false)
					main.crowd.set_process(true)
		print("SHOTS doing ", tally, " habits ", s.heroes.map(func(h: HeroData) -> Array: return Mannerisms.of(s, h)))
	for pair: Array in [[0, 1], [4, 5], [8, 9], [12, 13]]:
		var a0: Dictionary = main.crowd.actors.get(s.heroes[pair[0]].hero_id, {})
		var a1: Dictionary = main.crowd.actors.get(s.heroes[pair[1]].hero_id, {})
		if not a0.is_empty() and not a1.is_empty():
			print("SHOTS friends %.2f apart, %s %s" % [(a0["pos"] + a0.get("lean", Vector3.ZERO)).distance_to(a1["pos"] + a1.get("lean", Vector3.ZERO)), a0["do"], a1["do"]])


func friends(i: int, j: int) -> void:
	s.bonds.bind(s.heroes[i], s.heroes[j], "bonded", "Shared Work", "")
	s.bonds.closeness[SocialBondManager._key(s.heroes[i].hero_id, s.heroes[j].hero_id)] = 60.0


## One of them dies, with their friend named among the mourners.
func die(who: int, friend: int) -> void:
	var dead: HeroData = s.heroes[who]
	var o: HeroData = s.heroes[friend]
	friends(who, friend)
	Grief.mourn(s, o, dead, "friend")
	s.memorial.record_death(dead, "Ashfall", s.clock.day(), "a goblin", 2, {"bed": 1, "mourners": [{"id": o.hero_id, "name": o.given_name(), "kind": "friend"}]})
	s.heroes.erase(dead)
	s.bonds.forget(dead.hero_id)
	s.mourning[o.hero_id] = 400


func at_hour(hour: int) -> void:
	while s.clock.hour_of_day() != hour:
		s.advance_hour()
		s.decision = {}
		for h: HeroData in s.heroes:
			if s.mourning.has(h.hero_id):
				s.mourning[h.hero_id] = 400
	main._sky_hour = float(hour)
	main._sky_goal = float(hour)
	main.citadel.set_hour(float(hour))
	main.hud.visible = false
	main.crowd.settle()
	await tree.process_frame
	main.crowd.settle()
	await tree.process_frame


func shot(name: String, focus: Vector3, far: float, settle: bool = true) -> void:
	main.camera.goal_focus = focus
	main.camera.goal_distance = far
	main.camera.snap()
	for i: int in (14 if settle else 6):
		if not settle:
			main.crowd._process(0.02)       # the figures lean by where the camera is, so they go on a little
		await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("SHOTS saved ", name)
