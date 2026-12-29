extends SceneTree
## Pictures of the base. Needs a window (or xvfb-run).
##   godot --path . --script res://tests/BaseShots.gd -- <out_dir> <shots...>
## A shot is name:hour:people:built:terrace[:hud], for example  noon:12:20:max:all  or  keep:18:8:max:3
## built: 0 = as an account starts, max = everything at its highest level. terrace: 1, 2, 3 or all.

const JOBS: Array[String] = ["Train", "Train", "Craft", "Cook", "Talk", "Talk", "Rest", "Eat", "Eat", "Dig", "Spar", "Spar", "Build", "Study", "Compose",
	"Heal", "Mourn", "Petition", "Brood", "Duel", "Duel", "Train", "Eat", "Craft", "Rest", "Cook", "Rest", "Talk", "Talk", "Heal", "Mourn", "Study", "Build", "Rest",
	"Dig", "Eat", "Eat", "Rest", "Brood", "Petition"]
const VIEW: Dictionary = {"all": [Vector3(0, 0, 6.5), 64.0], "far": [Vector3(0, 0, 8.0), 96.0], "1": [Vector3(0, 0, 19.0), 40.0], "2": [Vector3(0, 3.2, 0.5), 40.0], "3": [Vector3(0, 6.8, -16.0), 40.0],
	"0": [Vector3(0, 0, 37.0), 40.0], "1l": [Vector3(-19, 0, 19.0), 24.0], "1r": [Vector3(18, 0, 19.0), 24.0], "2l": [Vector3(-17, 3.2, 0.2), 24.0], "2r": [Vector3(16, 3.2, 0.2), 24.0],
	"3l": [Vector3(-13, 6.8, -16.0), 24.0], "3r": [Vector3(13, 6.8, -15.5), 24.0], "0l": [Vector3(-18, 0, 37.0), 24.0], "0r": [Vector3(19, 0, 37.0), 24.0], "c": [Vector3(0, 0, 21.0), 20.0],
	"f": [Vector3(-23.5, 0, 22.5), 14.0], "m": [Vector3(-18.6, 3.2, -3.0), 15.0], "b": [Vector3(23.6, 0, 20.5), 16.0], "p": [Vector3(23.0, 0, 39.0), 15.0]}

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
		print(shot, "  prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "  calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
