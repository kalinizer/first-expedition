extends SceneTree
## Pictures of the base. Needs a window (or xvfb-run).
##   godot --path . --script res://tests/BaseShots.gd -- <out_dir> <shots...>      LOST=7 before it adds seven dead
## A shot is name:hour:people:built:terrace[:hud], for example  noon:12:20:max:island  or  keep:18:8:max:3
## built: 0 = as an account starts, max = everything at its highest level. terrace: 1, 2, 3, island and more, see VIEW.

const JOBS: Array[String] = ["Train", "Train", "Craft", "Cook", "Talk", "Talk", "Rest", "Eat", "Eat", "Dig", "Spar", "Spar", "Build", "Study", "Compose",
	"Heal", "Mourn", "Petition", "Brood", "Duel", "Duel", "Train", "Eat", "Craft", "Rest", "Cook", "Rest", "Talk", "Talk", "Heal", "Mourn", "Study", "Build", "Rest",
	"Dig", "Eat", "Eat", "Rest", "Brood", "Petition"]
const VIEW: Dictionary = {"island": [ThreeTerraceCitadel.ISLAND_FOCUS, ThreeTerraceCitadel.ISLAND_DISTANCE], "carry": [ThreeTerraceCitadel.CARRY_FOCUS, ThreeTerraceCitadel.CARRY_DISTANCE], "rim": [Vector3(0, 0, 24.0), 28.0],
	"1": [Vector3(0, 0, 11.5), 46.0], "2": [Vector3(21, 5, -19.5), 46.0], "3": [Vector3(-19, 10, -23.0), 46.0],
	"1l": [Vector3(-9, 0, 10.0), 20.0], "1r": [Vector3(9.5, 0, 10.0), 20.0], "2l": [Vector3(12, 5, -20.8), 20.0], "2r": [Vector3(30, 5, -20.8), 20.0],
	"3l": [Vector3(-27, 10, -23.0), 20.0], "3r": [Vector3(-11, 10, -23.0), 20.0]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var gs: Node = root.get_node("GameState")
	gs.autosave = false
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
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
		main.camera.goal_focus = VIEW[p[4]][0]
		main.camera.goal_distance = VIEW[p[4]][1]
		main.camera.snap()
		for i: int in 14:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0].path_join(p[0] + ".png"))
		print(shot, "  calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
