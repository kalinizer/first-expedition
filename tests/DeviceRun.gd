extends Node
## Frame times on the device itself, in the real client, at real speed. Writes lines that begin with DEVICE to the log.
##   godot --path . res://tests/DeviceRun.tscn -- <levels> <places> <seconds>       medium,high base,f3,f19 20
## Seconds below zero: the picture stands still and one part after the other is left out for that long, to see what each costs.
## The fourth word "scripts" lets one script after the other stand still in a running place, for that long each.
## Any other fourth word tries things out, for example scale=0.5,msaa=0,shadow=2048,fps=60.
## Places: title, base (everything built, 20 people), base8 (as it is early on), f<floor> (that fight, played by the bot, from its start).
## The "Android test" build starts here (feature "devicetest"): it reads the same words from user://device_run.txt, once. Without that file it is
## simply the game. tools/dev/tablet.sh writes the file over USB. Saves nothing and changes no setting while it measures.

const ORDER: String = "user://device_run.txt"

var _main: Node
var _gs: Node
var _bot: Object
var _rows: Array = []
var _burn: float = 0.0                      # milliseconds of nothing in every frame
var _thinking: float = 0.0                  # the bot's own part of a frame, which no player has
var _asks: float = 0.0
var _began: int = 0                         # when this frame's scripts started
var _scripts: float = 0.0                   # how long they took, milliseconds
var _drawing: float = 0.0                   # and the main thread's share of drawing, waiting for the screen included


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.is_empty() and FileAccess.file_exists(ORDER):
		a = FileAccess.get_file_as_string(ORDER).strip_edges().split(" ")
		DirAccess.remove_absolute(ORDER)
	if a.is_empty():
		get_tree().change_scene_to_file("res://Main.tscn")
		return
	var root: Window = get_tree().root
	var levels: PackedStringArray = (a[0] if a.size() > 0 else "medium").split(",")
	var places: PackedStringArray = (a[1] if a.size() > 1 else "base,f3,f19").split(",")
	var secs: float = float(a[2]) if a.size() > 2 else 20.0
	_gs = root.get_node("GameState")
	_gs.autosave = false
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	get_tree().process_frame.connect(func() -> void: _began = Time.get_ticks_usec())
	var drawn: Array[int] = [0]
	RenderingServer.frame_pre_draw.connect(func() -> void:
		drawn[0] = Time.get_ticks_usec()
		_scripts = (drawn[0] - _began) / 1000.0)
	RenderingServer.frame_post_draw.connect(func() -> void: _drawing = (Time.get_ticks_usec() - drawn[0]) / 1000.0)
	print("DEVICE card %s, screen %s, %.0f Hz, window %s" % [RenderingServer.get_video_adapter_name(), DisplayServer.screen_get_size(), DisplayServer.screen_get_refresh_rate(), root.size])
	var quality: Object = load("res://render/Quality.gd")
	for level: String in levels:
		quality.level = level
		quality.apply()
		for place: String in places:
			await _open(place)
			for pair: String in (a[3] if a.size() > 3 and a[3] != "scripts" else "").split(",", false):
				await _try(pair.get_slice("=", 0), float(pair.get_slice("=", 1)))
				if a.size() > 4:                      # each try on top of the one before, measured by itself
					await _measure("%s %s +%s" % [level, place, pair], secs)
			if a.size() > 3 and a[3] == "scripts":
				await _scripts_of(level + " " + place, absf(secs))
			elif secs < 0.0:
				await _parts("%s %s" % [level, place], -secs)
			else:
				await _measure("%s %s" % [level, place], secs)
			_main.queue_free()
			_main = null
			for i: int in 5:
				await get_tree().process_frame
	print("DEVICE done")
	get_tree().quit()


func _try(what: String, much: float) -> void:
	var view: Window = get_tree().root
	match what:
		"scale": view.scaling_3d_scale = much
		"motion": load("res://render/motion/Motion.gd").on = much > 0.0      # Apex Motion, or the clips alone
		"msaa": view.msaa_3d = int(much) as Viewport.MSAA
		"flat": view.disable_3d = much > 0.0
		"shadow": RenderingServer.directional_shadow_atlas_set_size(int(much), true)
		"pace":
			for n: Node in _main.find_children("*", "Pace", true, false):
				n.set_process(much > 0.0)
			load("res://render/Quality.gd").ease_to(1.0)
		"vsync": DisplayServer.window_set_vsync_mode(int(much) as DisplayServer.VSyncMode)
		"list":
			var by: Array = []
			for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
				var g: GeometryInstance3D = n
				if not g.is_visible_in_tree():
					continue
				var m: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D else null
				if m == null:
					continue
				var c: int = 0
				for i: int in m.get_surface_count():
					c += m.surface_get_array_len(i) if m is ArrayMesh else 4
				var many: int = 1
				if g is MultiMeshInstance3D:
					many = (g as MultiMeshInstance3D).multimesh.visible_instance_count
					many = many if many >= 0 else (g as MultiMeshInstance3D).multimesh.instance_count
				by.append([c * many, "%8d corners (%d x %d) %s shadow %d  %s" % [c * many, c, many, g.get_class(), g.cast_shadow, str(g.get_path()).right(60)]])
			by.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
			for r: Array in by.slice(0, 14):
				print("DEVICE  ", r[1])
			for k: String in ["VISIBLE", "SHADOW"]:
				print("DEVICE   ", k, " triangles ", RenderingServer.viewport_get_render_info(get_tree().root.get_viewport_rid(), 0 if k == "VISIBLE" else 1, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		"deep2d":
			view.use_hdr_2d = much > 0.0
			print("DEVICE   look deep2d %d" % int(much))
		"smooth2d":
			view.msaa_2d = int(much) as Viewport.MSAA
			print("DEVICE   look smooth2d %d" % int(much))
		"lines":                               # the whole picture coarser, interface too
			view.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if much > 0.0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			print("DEVICE   look lines %d mode %d size %s" % [int(much), view.content_scale_mode, view.get_texture().get_size()])
		"menus":                               # the pages of the base one after the other, each long enough for a picture
			for id: String in ["people", "build", "summon", "archive", "ranking", "home", "expedition", "settings", "dossier"]:
				if id == "dossier":
					_main._open_dossier(_gs.session.heroes[0].hero_id)
				else:
					_main.open_screen(id)
				await get_tree().create_timer(1.6).timeout
				print("DEVICE   look %s" % id)
				await get_tree().create_timer(1.6).timeout
				_main._go_back()
				await get_tree().create_timer(0.5).timeout
		"pictures":                            # what the texture memory holds, the largest first
			var all: Array = []
			var sum: float = 0.0
			for path: String in _files("res://assets"):
				if ResourceLoader.has_cached(path):
					var image: Image = (load(path) as Texture2D).get_image() if load(path) is Texture2D else null
					if image != null:
						all.append([image.get_data_size() / 1048576.0, path, image.get_size(), image.get_format()])
						sum += all[-1][0]
			all.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
			print("DEVICE   %d pictures from files, %.0f MB" % [all.size(), sum])
			for d: Array in all.slice(0, 16):
				print("DEVICE   %6.1f MB %s %s format %d" % d)
		"without":                             # one part of the screen in front, by its place in the order they are drawn
			var part: CanvasItem = _main.screen.get_child(int(much))
			part.visible = false
			print("DEVICE   without %d %s" % [int(much), part.get_script().resource_path.get_file() if part.get_script() else part.get_class()])
		"idle":                                # no script works any more: what is left is drawing
			for n: Node in get_tree().root.find_children("*", "", true, false):
				if n != self:
					n.set_process(false)
			_bot = null
		"burn": _burn = much
		"no": _hide(["", "OmniLight3D", "MultiMeshInstance3D", "CanvasLayer", "LiveFigures", "MeshInstance3D"][int(much)])
		"stage":                               # the portrait studio
			for n: Node in get_tree().root.find_children("*", "SubViewport", true, false):
				print("DEVICE   viewport %s %s mode %d 3D %s" % [n.name, (n as SubViewport).size, (n as SubViewport).render_target_update_mode, not (n as SubViewport).disable_3d])
				(n as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
		"fog":
			for n: Node in _main.find_children("*", "WorldEnvironment", true, false):
				(n as WorldEnvironment).environment.fog_enabled = false
				(n as WorldEnvironment).environment.adjustment_enabled = false
		"sun":
			for n: Node in _main.find_children("*", "DirectionalLight3D", true, false):
				(n as DirectionalLight3D).shadow_enabled = false
		"fps": Engine.max_fps = int(much)


func _hide(kind: String) -> void:
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if n.is_class(kind) or (n.get_script() != null and (n.get_script() as Script).get_global_name() == kind):
			n.set("visible", false)


func _process(_delta: float) -> void:
	var until: int = Time.get_ticks_usec() + int(_burn * 1000.0)
	while Time.get_ticks_usec() < until:
		pass


func _open(place: String) -> void:
	_main = load("res://Main.tscn").instantiate()
	get_tree().root.add_child(_main)
	for i: int in 3:
		await get_tree().process_frame
	if place == "title":
		_bot = null
		return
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
		s.commit() if s.has_method("commit") else _gs.commit()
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
		await get_tree().process_frame
	_gs.paused = false


func _measure(what: String, secs: float) -> void:
	var s: Object = _gs.session
	var took: Array[float] = []
	var was: Array[int] = []
	var slowest: Array[String] = []
	var card: float = 0.0
	var cpu: float = 0.0
	var script_time: float = 0.0
	var from: int = Time.get_ticks_usec()
	var last: int = from
	while Time.get_ticks_usec() - from < secs * 1e6:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		took.append((now - last) / 1000.0)
		last = now
		var made: Array[int] = _made_so_far()
		if took[-1] > 24.0 and not was.is_empty():        # what a stutter was busy with
			slowest.append("%5.1f ms at %4.1f s: script %5.1f (bot %4.1f), drawing %5.1f, card %5.1f, nodes %+d, shaders readied %d, textures %+.1f MB" % [took[-1], (now - from) / 1e6, _scripts, _thinking, _drawing,
				RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid()), made[0] - was[0], made[1] - was[1], (made[2] - was[2]) / 1048576.0])
		if not was.is_empty() and made[0] > was[0] + 6:
			slowest.append("     new: " + ", ".join(_newest(made[0] - was[0])))
		_thinking = 0.0
		was = made
		card += RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_tree().root.get_viewport_rid())
		script_time += _scripts
		if _bot != null and not _gs.paused:
			if s.raid == null or s.raid.outcome != "":
				break
			if s.raid.time > _asks:
				_asks = s.raid.time + 0.4
				var before: int = Time.get_ticks_usec()
				_bot._command(s.raid)
				_thinking = (Time.get_ticks_usec() - before) / 1000.0
	if took.is_empty():
		return
	var n: int = took.size()
	var total: float = (last - from) / 1000.0
	var worst: float = took.max()
	var slow: int = took.filter(func(t: float) -> bool: return t > 33.4).size()
	took.sort()
	print("DEVICE %-14s fps %5.1f  middle %5.1f ms  95%% %5.1f  99%% %5.1f  worst %6.1f  over 33 ms %d of %d  card %5.2f ms  cpu %5.2f ms  script %5.2f ms  calls %d  video memory %.0f MB (textures %.0f)  sharp %.2f" % [what, n * 1000.0 / total,
		took[n / 2], took[int(n * 0.95)], took[int(n * 0.99)], worst, slow, n, card / n, cpu / n, script_time / n,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, get_tree().root.scaling_3d_scale])
	for l: String in slowest.slice(0, 14):
		print("DEVICE    slow ", l)


func _newest(many: int) -> Array[String]:
	var all: Array[Node] = get_tree().root.find_children("*", "", true, false)
	all.sort_custom(func(x: Node, y: Node) -> bool: return x.get_instance_id() > y.get_instance_id())
	var out: Array[String] = []
	for n: Node in all.slice(0, many):
		if n.get_parent() == null or not n.get_parent() in all.slice(0, many):
			out.append("%s in %s" % [n.get_script().resource_path.get_file() if n.get_script() != null else n.name, n.get_parent().name])
	return out


func _made_so_far() -> Array[int]:
	var ready_made: int = 0
	for k: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		ready_made += RenderingServer.get_rendering_info(k as RenderingServer.RenderingInfo)
	return [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), ready_made, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)]


func _parts(what: String, secs: float) -> void:
	_gs.paused = true
	var view: Window = get_tree().root
	var full: Array = await _cost(secs)
	print("DEVICE parts of %s: card %.2f ms, script %.2f ms, frame %.2f ms" % [what, full[0], full[1], full[2]])
	var scale: float = view.scaling_3d_scale
	var msaa: Viewport.MSAA = view.msaa_3d
	view.disable_3d = true
	await _less("everything in 3D", full, secs)
	view.disable_3d = false
	await _again(full, secs)
	view.scaling_3d_scale = scale * 0.5
	await _less("3/4 of the 3D pixels", full, secs)
	view.scaling_3d_scale = scale
	await _again(full, secs)
	view.msaa_3d = Viewport.MSAA_DISABLED
	await _less("smooth edges", full, secs)
	view.msaa_3d = msaa
	await _again(full, secs)
	var suns: Array[Node] = _main.find_children("*", "DirectionalLight3D", true, false).filter(func(n: Node) -> bool: return (n as DirectionalLight3D).shadow_enabled)
	for n: Node in suns:
		(n as DirectionalLight3D).shadow_enabled = false
	if not suns.is_empty():
		await _less("shadows of the sun", full, secs)
	for n: Node in suns:
		(n as DirectionalLight3D).shadow_enabled = true
	await _again(full, secs)
	for kind: String in ["OmniLight3D", "GPUParticles3D", "CPUParticles3D", "MultiMeshInstance3D", "WorldEnvironment"]:
		var list: Array[Node] = _main.find_children("*", kind, true, false)
		if kind == "WorldEnvironment":
			for w: Node in list:
				var e: Environment = (w as WorldEnvironment).environment
				(w as WorldEnvironment).environment = null
				await _less("the environment", full, secs)
				(w as WorldEnvironment).environment = e
				await _again(full, secs)
			continue
		list = list.filter(func(n: Node) -> bool: return (n as Node3D).visible)
		await _without("all %d %s" % [list.size(), kind], list, full, secs)
	var places: Array[Node] = [_main.root_control]
	for n: String in ["arena", "citadel", "crowd", "combat_hud", "hud"]:
		if n in _main and is_instance_valid(_main.get(n)):
			places.append(_main.get(n))
	for p: Node in places:
		for c: Node in p.get_children():
			if (c is Node3D or c is CanvasItem) and c.get("visible"):
				await _without("%s / %s %s" % [p.name, c.name, c.get_script().get_global_name() if c.get_script() != null else ""], [c], full, secs)


func _without(what: String, list: Array[Node], full: Array, secs: float) -> void:
	if list.is_empty():
		return
	for n: Node in list:
		n.set("visible", false)
	await _less(what, full, secs)
	for n: Node in list:
		if is_instance_valid(n):
			n.set("visible", true)
	await _again(full, secs)


func _less(what: String, full: Array, secs: float) -> void:
	_rows.append([what, full.duplicate(), await _cost(secs)])


## The chip changes its speed as it likes, so everything is measured again beside each part.
func _again(full: Array, secs: float) -> void:
	var now: Array = await _cost(secs)
	if not _rows.is_empty():
		var r: Array = _rows.pop_back()
		var line: String = "DEVICE   %-52s" % str(r[0]).left(52)
		for i: int in 3:
			line += "  %s %6.2f of %6.2f" % [["card", "script", "frame"][i], (r[1][i] + now[i]) * 0.5 - r[2][i], (r[1][i] + now[i]) * 0.5]
		print(line)
	for i: int in 3:
		full[i] = now[i]


## Milliseconds a frame: the card, the scripts, and all of it.
func _cost(secs: float) -> Array:
	for i: int in 6:
		await get_tree().process_frame
	var n: int = 0
	var card: float = 0.0
	var script_time: float = 0.0
	var from: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() - from < secs * 1e6:
		await get_tree().process_frame
		n += 1
		card += RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
		script_time += _scripts
	return [card / n, script_time / n, (Time.get_ticks_usec() - from) / 1000.0 / n]


func _scripts_of(what: String, secs: float) -> void:
	var full: Array = await _cost(secs)
	print("DEVICE scripts of %s" % what)
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if n != self and is_instance_valid(n) and n.get_script() != null and n.is_processing():
			n.set_process(false)
			await _less("%s" % (n.get_script() as Script).resource_path.get_file(), full, secs)
			if is_instance_valid(n):
				n.set_process(true)
			await _again(full, secs)


func _files(under: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in ResourceLoader.list_directory(under):
		if f.ends_with("/"):
			out.append_array(_files(under.path_join(f)))
		elif f.get_extension() in ["png", "webp", "jpg", "exr", "hdr"]:
			out.append(under.path_join(f))
	return out
