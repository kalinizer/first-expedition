extends SceneTree
## Counts what the busiest views cost: draw calls, triangles, memory and script time. Needs a window (or xvfb-run).
##   godot --path . --script res://tests/DrawCalls.gd [-- parts]
## "parts" also hides one thing at a time and measures the picture without it, to show which shader costs most.
## Counts are the engine's own and hold on any device. Milliseconds are from this computer and only compare with each other.


var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	var quality: Object = load("res://render/Quality.gd")
	gs.autosave = false
	quality.level = "high"
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	_main = main
	await process_frame
	gs.new_account(4812, "Standard")
	main.screen.started.emit()
	gs.paused = true
	var s: Object = gs.session
	var rows: Dictionary = load("res://core/data/Tables.gd").table("facilities")["facilities"]
	for id: String in rows:
		s.citadel.levels[id] = int(rows[id]["max_level"])
	main._dress_citadel()
	var summoner: Object = load("res://core/gacha/MoebiusSummoner.gd")
	for i: int in 40:
		s.heroes.append(summoner.summon(4812, "Standard", "normal", 100 + i, s.atlas))
	print("%-34s %5s %6s %4s | %9s %9s | %9s" % ["", "world", "shadow", "ui", "world tri", "shadow tri", "script ms"])
	await _count("base, all built, 40 people")
	main.hud.visible = false
	await _count("  without the interface")
	print("  vertices in the scene: %d" % _corners(main))
	if "parts" in OS.get_cmdline_user_args():
		await _parts(main)
	for l: String in ["low", "medium", "high", "ultra"]:
		quality.level = l
		quality.apply()
		await _count("  quality " + l)
	s.heroes.resize(8)
	main.hud.visible = true
	s.floors_cleared = 2
	var squad: Array[String] = []
	for i: int in 5:
		squad.append(s.heroes[i].hero_id)
		s.heroes[i].loyalty = 80.0
	print(gs.start_expedition(3, squad, squad[0]))
	main._leave_base()
	main._enter_tower()
	for i: int in 90:
		gs.advance_raid(0.05)
		if i % 6 == 0:
			await process_frame
	await _count("boss fight, everything")
	main.combat_hud.visible = false
	main.swipe.visible = false
	await _count("  without the interface")
	if "parts" in OS.get_cmdline_user_args():
		await _parts(main)
	for l: String in ["low", "medium", "high"]:
		quality.level = l
		quality.apply()
		await _count("  quality " + l)
	print("texture memory %.1f MB, buffers %.1f MB, all video memory %.1f MB" % [
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	quit()


func _info(kind: int, what: int) -> int:
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(), kind, what)


func _count(what: String) -> void:
	for i: int in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var calls: int = RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	var tris: int = RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	print("%-34s %5d %6d %4d | %9d %9d | %9.2f" % [what, _info(0, calls), _info(1, calls), _info(2, calls), _info(0, tris), _info(1, tris), _script_ms()])


func _corners(main: Node) -> int:
	var n: int = 0
	for m: Node in main.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh is ArrayMesh:
			for i: int in (m as MeshInstance3D).mesh.get_surface_count():
				n += ((m as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(i)
	return n


## What our own drawing code takes a frame: the best of forty runs, so other programs do not count.
func _script_ms() -> float:
	var best: float = INF
	for n: Node in [_main.get("crowd"), _main.get("arena")]:
		if n == null:
			continue
		for i: int in 40:
			if n == _main.arena:
				n._hold = 0.0
			var from: int = Time.get_ticks_usec()
			n.call("_process", 0.0)
			best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
	return best


## Work per picture with each visible thing hidden in turn.
func _parts(main: Node) -> void:
	var all: Array[GeometryInstance3D] = []
	for n: Node in main.find_children("*", "GeometryInstance3D", true, false):
		if (n as GeometryInstance3D).is_visible_in_tree():
			all.append(n)
	var whole: float = await _work()
	print("    whole picture %.1f ms" % whole)
	for g: GeometryInstance3D in all:
		var m: Material = g.material_override
		if m == null and g is MultiMeshInstance3D:
			m = (g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
		var shader: String = (m as ShaderMaterial).shader.resource_path.get_file() if m is ShaderMaterial else "standard"
		g.visible = false
		print("    %5.1f ms  %s (%s)" % [whole - await _work(), shader, g.get_parent().get_class() if g.get_parent().get_script() == null else g.get_parent().get_script().get_global_name()])
		g.visible = true
	var quality: Object = load("res://render/Quality.gd")
	for l: String in ["low", "medium", "high"]:
		quality.level = l
		quality.apply()
		print("    %5.1f ms with quality %s" % [await _work(), l])


## A software renderer draws on the processor, so the processor time this program used is the work a picture takes. Unlike
## the clock on the wall it does not care what else is running. Linux only.
func _work() -> float:
	for i: int in 3:
		await process_frame
	var from: float = _cpu_ms()
	for i: int in 16:
		await process_frame
	return (_cpu_ms() - from) / 16.0


func _cpu_ms() -> float:
	var f: FileAccess = FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return 0.0
	var w: PackedStringArray = f.get_line().get_slice(") ", 1).split(" ")
	return (float(w[11]) + float(w[12])) * 10.0
