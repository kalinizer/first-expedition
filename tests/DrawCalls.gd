extends SceneTree
## Counts draw calls in the three busiest views. Needs a window (or xvfb-run), like Drive.gd.
## This is the engine's own count on a desktop. It says nothing about frame rate on a phone.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	gs.autosave = false
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	gs.new_account(4812, "Standard")
	main.screen.started.emit()
	gs.session.citadel.gold = 100000
	for i: int in 8:
		gs.summon("normal")
	await _count("base, 8 people, all buttons showing")
	main.hud.visible = false
	await _count("base, 8 people, no interface")
	var atlas: Array = gs.session.atlas
	for i: int in 32:
		gs.session.heroes.append(load("res://core/gacha/MoebiusSummoner.gd").summon(4812, "Standard", "normal", 100 + i, atlas))
	await _count("base, 40 people, no interface")
	gs.session.heroes.resize(8)
	main.hud.visible = true
	gs.session.floors_cleared = 2
	var squad: Array[String] = []
	for i: int in 5:
		squad.append(gs.session.heroes[i].hero_id)
		gs.session.heroes[i].loyalty = 80.0
	print(gs.start_expedition(3, squad, squad[0]))
	main._leave_base()
	main._enter_tower()
	await create_timer(4.0).timeout
	await _count("boss fight, everything")
	main.combat_hud.visible = false
	main.swipe.visible = false
	await _count("boss fight, no interface")
	quit()


func _count(what: String) -> void:
	for i: int in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	print("%-40s %3d draw calls, %6d triangles" % [what, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
