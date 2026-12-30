class_name WorldShotsRun extends RefCounted
## The body of tests/WorldShots.gd. A shot is name:seed:hour:people:built:where[:distance[:weather[:quality[:hud[:direction]]]]]
##   seed   the account, so the world. 0 = the first settlement, which has no dimension of its own
##   built  0 to 9 = every building at that level (as far as it goes), max, or start = as an account begins
##   where  island, ward1 to ward3, or the id of a building; distance in metres, 0 = the usual one for that view
##   weather  clear (when left out), dull, rain or snow. quality  low, medium, high or ultra
##   hud  1 shows the interface. direction  storybook (the game as it is), ink or weathered: quick mock-ups for docs/visual/02-directions.md
## Prints the time on the graphics card, the draw calls and triangles of each picture.

const JOBS: Array[String] = ["Train", "Train", "Craft", "Cook", "Talk", "Talk", "Rest", "Eat", "Eat", "Craft", "Heal", "Mourn", "Petition", "Brood", "Train", "Eat",
	"Rest", "Cook", "Talk", "Talk"]


func run(tree: SceneTree, a: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(a[0])
	GameState.autosave = false
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	var seed_now: int = -1
	var start: Dictionary = {}
	for shot: String in a.slice(1):
		var p: PackedStringArray = shot.split(":")
		if int(p[1]) != seed_now:
			seed_now = int(p[1])
			GameState.new_account(maxi(1, seed_now), "Standard")
			if main.screen != null and main.screen.has_signal("started"):
				main.screen.started.emit()
			GameState.paused = true
			var fresh: GameSession = GameState.session
			if seed_now == 0:
				fresh.citadel.dimension = ""
			for ward: int in [2, 3]:
				fresh.citadel.wards[str(ward)] = {"state": Wards.UNLOCKED, "hours": 0.0}
			for i: int in 20:
				fresh.heroes.append(MoebiusSummoner.summon(4812, "Standard", "normal", 100 + i, fresh.atlas))
			start = fresh.citadel.levels.duplicate()
			for id: String in HomePlan.buildings() if HomeDimension.planned(fresh.citadel.dimension) else []:      # ground for those that need some
				var free: String = fresh.ground_for(id)
				if free != "":
					fresh.citadel.plots[id] = free
		if p.size() > 8 and p[8] != "" and p[8] != Quality.level:
			Quality.level = p[8]
			Quality.apply()
		var s: GameSession = GameState.session
		var everybody: Array = s.heroes.duplicate()
		var rows: Dictionary = CitadelState.rows()
		for id: String in rows:
			var top: int = int(rows[id]["max_level"])
			s.citadel.levels[id] = start.get(id, 0) if p[4] == "start" else top if p[4] == "max" else mini(int(p[4]), top)
		s.heroes.assign(everybody.slice(0, int(p[3])))
		var hour: float = float(p[2])
		for i: int in s.heroes.size():
			s.heroes[i].activity = "Rest" if hour >= 22.0 or hour < 6.0 else JOBS[i]
		s.clock.hours = int(hour)
		main._dress_citadel()
		main._sky_hour = hour
		main._sky_goal = hour
		var kind: String = p[7] if p.size() > 7 else ""
		main.set_process(false)          # it would ask the clock for the hour and the weather
		main.citadel.wear_weather({"dull": 0.0 if kind in ["", "clear"] else 0.85, "rain": float(kind == "rain"), "snow": float(kind == "snow"), "wet": float(kind == "rain"),
			"snowed": 0.75 if kind == "snow" else 0.0, "wind": 1.0})
		main.citadel.set_hour(hour)
		main.hud.visible = p.size() > 9 and p[9] == "1"
		_direction(main, p[10] if p.size() > 10 else "")
		main.crowd.settle()
		var focus: Vector3 = ThreeTerraceCitadel.ISLAND_FOCUS
		var distance: float = ThreeTerraceCitadel.ISLAND_DISTANCE
		if p[5].begins_with("ward"):
			focus = ThreeTerraceCitadel.WARD_VIEW[int(p[5]) - 1]
			distance = ThreeTerraceCitadel.WARD_DISTANCE
		elif ThreeTerraceCitadel.PADS.has(p[5]):
			focus = ThreeTerraceCitadel.PADS[p[5]]["at"]
			distance = 20.0
		main.camera.goal_focus = focus
		main.camera.goal_distance = float(p[6]) if p.size() > 6 and float(p[6]) > 0.0 else distance
		main.camera.snap()
		for i: int in 14:
			await tree.process_frame
		var screen: RID = tree.root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(screen, true)
		var card: Array[float] = []
		for i: int in 24:
			await tree.process_frame
			card.append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
		card.sort()
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png(a[0].path_join(p[0] + ".png"))
		var vp: RID = tree.root.get_viewport_rid()
		var calls: int = RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
		var tris: int = RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
		print("%s  %s  card %.1f ms  calls %d+%d  triangles %d+%d" % [shot, Quality.level, card[12], RenderingServer.viewport_get_render_info(vp, 0, calls),
			RenderingServer.viewport_get_render_info(vp, 1, calls), RenderingServer.viewport_get_render_info(vp, 0, tris), RenderingServer.viewport_get_render_info(vp, 1, tris)])
		s.heroes.assign(everybody)
	print("texture memory %.1f MB, all video memory %.1f MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	main.queue_free()
	await tree.process_frame


## The same place as another game might draw it. Light, grade and lines only; the models stay.
func _direction(main: Node, which: String) -> void:
	if which not in ["ink", "weathered"]:
		return
	for n: Node in main.find_children("*", "WorldEnvironment", true, false):
		var e: Environment = (n as WorldEnvironment).environment
		e.adjustment_enabled = true
		if which == "ink":
			e.adjustment_saturation = 1.35
			e.adjustment_contrast = 1.22
			e.adjustment_brightness = 1.05
			e.fog_enabled = false
		else:
			Ink.dress(e)
			e.adjustment_saturation = 0.62
			e.adjustment_brightness = 0.95
	if which == "ink":
		Ink.lines(main.camera)
		for q: Node in main.camera.get_children():
			if q is MeshInstance3D:
				(q as MeshInstance3D).visible = true
	elif main.citadel.sun != null:
		main.citadel.sun.light_energy *= 0.6
		main.citadel.sun.light_color = Color("c9d2dc")
