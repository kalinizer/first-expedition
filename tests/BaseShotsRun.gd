class_name BaseShotsRun extends RefCounted
## The body of tests/BaseShots.gd, apart because it names project classes.

const JOBS: Array[String] = ["Train", "Train", "Craft", "Cook", "Talk", "Talk", "Rest", "Eat", "Eat", "Dig", "Spar", "Spar", "Build", "Study", "Compose",
	"Heal", "Mourn", "Petition", "Brood", "Duel", "Duel", "Own", "Help", "Stroll", "Own", "Help", "Own", "Stroll", "Own", "Train", "Eat", "Craft", "Rest", "Cook", "Rest", "Talk", "Talk", "Heal", "Mourn", "Study", "Build", "Rest",
	"Dig", "Eat", "Eat", "Rest", "Brood", "Petition"]
var VIEW: Dictionary = {"island": [ThreeTerraceCitadel.ISLAND_FOCUS, ThreeTerraceCitadel.ISLAND_DISTANCE], "carry": [ThreeTerraceCitadel.CARRY_FOCUS, ThreeTerraceCitadel.CARRY_DISTANCE], "rim": [Vector3(0, 0, 24.0), 28.0],
	"1": [Vector3(0, 0, 11.5), 46.0], "2": [Vector3(21, 5, -19.5), 46.0], "3": [Vector3(-19, 10, -23.0), 46.0],
	"1l": [Vector3(-9, 0, 10.0), 20.0], "1r": [Vector3(9.5, 0, 10.0), 20.0], "2l": [Vector3(12, 5, -20.8), 20.0], "2r": [Vector3(30, 5, -20.8), 20.0],
	"3l": [Vector3(-27, 10, -23.0), 20.0], "3r": [Vector3(-11, 10, -23.0), 20.0]}


func run(tree: SceneTree, a: PackedStringArray) -> void:
	var root: Window = tree.root
	DirAccess.make_dir_recursive_absolute(a[0])
	var gs: Node = root.get_node("GameState")
	gs.autosave = false
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await tree.process_frame
	gs.new_account(4812, "Standard")
	main.screen.started.emit()
	gs.paused = true
	var s: Object = gs.session
	var summoner: Object = load("res://core/gacha/MoebiusSummoner.gd")
	for i: int in 40:
		var h: Object = summoner.summon(4812, "Standard", "normal", 100 + i, s.atlas)
		h.star_rank = 1 + (i * 7) % 6 if i % 3 == 0 else h.star_rank
		s.heroes.append(h)
	var all: Array = s.heroes.duplicate()
	for i: int in int(OS.get_environment("LOST")):
		s.memorial.record_death(all[39 - i], "somewhere", 3, "a goblin", 2)
	var start: Dictionary = s.citadel.levels.duplicate()
	for shot: String in a.slice(1):
		var p: PackedStringArray = shot.split(":")
		var hour: float = float(p[1])
		var rows: Dictionary = load("res://core/data/Tables.gd").table("facilities")["facilities"]
		for id: String in start:
			s.citadel.levels[id] = int(rows[id]["max_level"]) if p[3] == "max" else start[id]
		s.heroes.assign(all.slice(0, int(p[2])))
		for i: int in s.heroes.size():
			s.heroes[i].activity = "Rest" if hour >= 22.0 or hour < 6.0 else JOBS[i]
			if s.heroes[i].activity == "Help":
				s.heroes[i].doing = {"with": s.heroes[2 + i % 2].hero_id}         # the smith or the cook
			s.heroes[i].terrace = 3 if i % 6 == 5 and p[3] == "max" else 1
			if p[3] != "max" and s.heroes[i].activity in ["Spar", "Build", "Study", "Compose"]:
				s.heroes[i].activity = "Talk"
		s.clock.hours = int(hour)
		main._dress_citadel()
		main._sky_hour = hour
		main._sky_goal = hour
		main.citadel.set_hour(hour)
		main.hud.visible = p.size() > 5
		main.crowd.settle()
		await tree.process_frame
		main.crowd.settle()                 # helpers stand by somebody who has to be there first
		await tree.process_frame
		if VIEW.has(p[4]):
			main.camera.goal_focus = VIEW[p[4]][0]
			main.camera.goal_distance = VIEW[p[4]][1]
		else:                                   # whoever is at it: Own, or Own1 for the second one
			var at_it: Array = s.heroes.filter(func(h: Object) -> bool: return h.activity == p[4].rstrip("0123456789"))
			main.camera.goal_focus = main.crowd.position_of(at_it[int(p[4].right(1)) if p[4].right(1).is_valid_int() else 0].hero_id)
			main.camera.goal_distance = 11.0
		main.camera.snap()
		for i: int in 14:
			await tree.process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0].path_join(p[0] + ".png"))
		print(shot, "  calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
