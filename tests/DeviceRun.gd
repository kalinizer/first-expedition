extends SceneTree
## Frame times on the device itself, in the real client, at real speed. Writes lines that begin with DEVICE to the log.
##   godot --path . --script res://tests/DeviceRun.gd -- <levels> <places> <seconds>       medium,high base,f3,f19 20
## Places: base (everything built, 20 people), base8 (as it is early on), f<floor> (that fight, played by the bot, from its start).
## tools/dev/tablet.sh runs it on an Android device over USB. Saves nothing and changes no setting.

var _main: Node
var _gs: Node
var _bot: Object
var _asks: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var levels: PackedStringArray = (a[0] if a.size() > 0 else "medium").split(",")
	var places: PackedStringArray = (a[1] if a.size() > 1 else "base,f3,f19").split(",")
	var secs: float = float(a[2]) if a.size() > 2 else 20.0
	_gs = root.get_node("GameState")
	_gs.autosave = false
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("DEVICE card %s, screen %s, %.0f Hz, window %s" % [RenderingServer.get_video_adapter_name(), DisplayServer.screen_get_size(), DisplayServer.screen_get_refresh_rate(), root.size])
	var quality: Object = load("res://render/Quality.gd")
	for level: String in levels:
		quality.level = level
		quality.apply()
		for place: String in places:
			await _open(place)
			await _measure("%s %s" % [level, place], secs)
			_main.queue_free()
			_main = null
			for i: int in 5:
				await process_frame
	print("DEVICE done")
	quit()


func _open(place: String) -> void:
	_main = load("res://Main.tscn").instantiate()
	root.add_child(_main)
	for i: int in 3:
		await process_frame
	_gs.new_account(4812, "Standard")
	_main.screen.started.emit()
	var s: Object = _gs.session
	_gs.paused = true
	_bot = null
	if place.begins_with("base"):
		if place == "base":
			var rows: Dictionary = load("res://core/data/Tables.gd").table("facilities")["facilities"]
			for id: String in rows:
				s.citadel.levels[id] = int(rows[id]["max_level"])
			_main._dress_citadel()
		var summoner: Object = load("res://core/gacha/MoebiusSummoner.gd")
		for i: int in (20 if place == "base" else 8):
			s.heroes.append(summoner.summon(4812, "Standard", "normal", 100 + i, s.atlas))
	else:
		var floor_num: int = int(place.trim_prefix("f"))
		var level: int = int(load("res://core/data/Tables.gd").table("floors_1_20")["floors"][str(floor_num)].get("level", floor_num * 3))
		var squad: Array[String] = []
		for i: int in 5:
			s.summon("normal")
			var h: Object = s.heroes[i]
			h.loyalty = 85.0
			h.star_rank = 4
			while h.level < level and not h.at_level_cap():
				h.gain_xp(h.xp_to_next())
			squad.append(h.hero_id)
		s.floors_cleared = floor_num - 1
		s.start_expedition(floor_num, squad, squad[0])
		_main._leave_base()
		_main._enter_tower()
		_bot = load("res://tests/Bot.gd").new(s, true)
		_bot.evacuates = false
		_asks = 0.0
	for i: int in 40:                                  # shaders and pictures of the first moment are counted apart
		await process_frame
	_gs.paused = false


func _measure(what: String, secs: float) -> void:
	var s: Object = _gs.session
	var took: Array[float] = []
	var card: float = 0.0
	var cpu: float = 0.0
	var from: int = Time.get_ticks_usec()
	var last: int = from
	while Time.get_ticks_usec() - from < secs * 1e6:
		await process_frame
		var now: int = Time.get_ticks_usec()
		took.append((now - last) / 1000.0)
		last = now
		card += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		if _bot != null:
			if s.raid == null or s.raid.outcome != "":
				break
			if s.raid.time > _asks:
				_asks = s.raid.time + 0.4
				_bot._command(s.raid)
	if took.is_empty():
		return
	var n: int = took.size()
	var total: float = (last - from) / 1000.0
	var worst: float = took.max()
	var slow: int = took.filter(func(t: float) -> bool: return t > 33.4).size()
	took.sort()
	print("DEVICE %-14s fps %5.1f  middle %5.1f ms  95%% %5.1f  99%% %5.1f  worst %6.1f  over 33 ms %d of %d  card %5.2f ms  cpu %5.2f ms  calls %d  video memory %.0f MB (textures %.0f)" % [what, n * 1000.0 / total,
		took[n / 2], took[int(n * 0.95)], took[int(n * 0.99)], worst, slow, n, card / n, cpu / n,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
