extends SceneTree
## How long the client stands still between places: title to base, base to Tower, Tower to base. Needs a window.
##   godot --path . --script res://tests/SwitchCost.gd [-- <rounds> <dimension>]
## first: until the new place is on screen. still: the longest single frame. over: when the last frame longer than 50 ms ended.
## Milliseconds are from this computer and only compare with each other.

var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var gs: Node = root.get_node("GameState")
	gs.slot = "user://switch_%d.sav" % OS.get_process_id()
	gs.new_account(4812, "Standard")
	var s: Object = gs.session
	if a.size() > 1:
		s.citadel.dimension = a[1]
	s.citadel.gold = 50000
	for i: int in 9:
		s.summon("normal")
		s.heroes[i].loyalty = 85.0
	s.floors_cleared = 1
	gs.commit()
	gs.session = null
	_main = load("res://Main.tscn").instantiate()
	root.add_child(_main)
	await create_timer(2.5).timeout
	print("%-26s %7s %7s %7s %7s" % ["", "first", "still", "over", "frames"])
	await _time("title to base", func() -> void:
		gs.load_account()
		_main.screen.started.emit(), func() -> bool: return _main.hud != null)
	s = gs.session
	for r: int in int(a[0]) if a.size() > 0 else 2:
		var squad: Array[String] = []
		for h: Object in s.heroes.slice(0, 5):
			squad.append(h.hero_id)
			h.persistent_injuries.clear()
			h.fatigue = 0.0
			h.stress = 0.0
			h.loyalty = 85.0
		s.decision = {}
		s.report = {}
		s.trial = {}
		if _main.screen != null:
			_main.screen.queue_free()
			await create_timer(0.3).timeout
		_main.open_screen("expedition")
		await create_timer(1.2).timeout
		var went: Dictionary = gs.start_expedition(1 + r % 2, squad, squad[0])
		if not went["ok"]:
			print(went["reason"])
			break
		var doors: Node = _main.screen
		await _time("base to Tower", func() -> void:
			doors.departed.emit()
			doors.queue_free(), func() -> bool: return _main.arena != null)
		s.raid.outcome = "evacuated"
		_main._ending = -99.0
		await create_timer(0.2).timeout
		await _time("Tower to base", func() -> void: _main._leave_tower(), func() -> bool: return _main.hud != null)
	load("res://core/save/IronmanSerializer.gd").erase(gs.slot)
	quit()


func _time(what: String, go: Callable, there: Callable) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var t0: int = Time.get_ticks_usec()
	go.call()
	var last: int = t0
	var first: float = -1.0
	var still: float = 0.0
	var over: float = 0.0
	var frames: int = 0
	while Time.get_ticks_usec() - t0 < 3000000:
		await process_frame
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		var ms: float = (now - last) / 1000.0
		frames += 1
		still = maxf(still, ms)
		if ms > 50.0:
			over = (now - t0) / 1000.0
		if first < 0.0 and there.call() and _main.root_control.get_children().filter(func(c: Node) -> bool: return c.has_meta("loading")).is_empty():
			first = (now - t0) / 1000.0
		last = now
	print("%-26s %7.0f %7.0f %7.0f %7d" % [what, first, still, over, frames])
