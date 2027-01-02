extends "res://tests/cases/node8_9_client.gd"
## The three screens around a fight: the one in front of the door, the pages for the dead, and the Tower cut open.


func title() -> String:
	return "Before the door, after the fight, and the map of the Tower"


func run() -> void:
	Sound.muted = true
	UiKit.motion = false            # layouts are measured at rest
	_what_is_known()
	for at: Vector2i in [Vector2i(740, 360), Vector2i(1280, 720)]:
		await _fits(at)
	await _pages()
	await _map()
	await _the_door()
	Sound.muted = false
	finished = true


func _what_is_known() -> void:
	var floors: int = TowerGenerator.top_floor()
	var bare: Array[int] = []
	for f: int in range(1, floors + 1):
		if FloorMap.seen(f).is_empty():
			bare.append(f)
	check(bare.is_empty(), "every floor can say who was met there", str(bare))
	var s: GameSession = account(91, 5)
	s.memorial.record_death(s.heroes[4], "Somewhere", 2, "Killed by Goblin, Floor 2", 2)
	same([FloorMap.lost_on(s, 1).size(), FloorMap.lost_on(s, 2).size()], [0, 1], "the dead are counted on the floor they died on")
	var h: HeroData = s.heroes[0]
	check(Nature.lines(s, h).any(func(l: String) -> bool: return l.contains(Nature.doing(h))), "the door says the same about somebody as their own page")


## A finished fight with two dead in it.
func _report() -> Dictionary:
	var s: GameSession = raid(92)
	for i: int in 2:
		s.raid.units[i].hp = 0.01
	for u: CombatUnit in s.raid.living(0).slice(2):      # and the rest come home, whoever they are
		u.max_hp = 1.0e5
		u.hp = u.max_hp
	while s.raid.outcome == "":
		for u: CombatUnit in s.raid.units.slice(0, 2):   # whoever they are, nobody patches these two up
			if u.active():
				u.hp = 0.01
				u.pos = s.raid.living(1)[0].pos if not s.raid.living(1).is_empty() else u.pos
		s.raid.tick()
	s.finish_expedition()
	var g: Node = _game()
	g.session = s
	return s.report


func _fits(at: Vector2i) -> void:
	var g: Node = _game()
	g.autosave = false
	var where: String = "%dx%d" % [at.x, at.y]
	var report: Dictionary = _report()
	var s: GameSession = g.session
	var dead: Array = report["dead"]
	if dead.is_empty():
		var h: HeroData = s.heroes[-1]
		dead = [{"id": h.hero_id, "name": h.hero_name, "killer": "Goblin", "visual": h.visual, "star": 1}]
	var list: Array[Array] = [
		["door", func() -> Control: return DoorScreen.make(s.heroes[0], 6, "The Gorge")],
		["door with nobody", func() -> Control: return DoorScreen.make(null, 6, "The Gorge")],
		["page for the dead", func() -> Control: return FarewellPage.make(dead)],
		["map", func() -> Control: return FloorMap.make(1)],
	]
	for row: Array in list:
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var host: Control = Control.new()
		port.add_child(host)
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		host.add_child((row[1] as Callable).call())
		for i: int in 5:
			await suite.process_frame
		_measure("%s at %s" % [row[0], where], host, at)
		port.queue_free()
		await suite.process_frame
	g.session = null
	g.autosave = true


func _pages() -> void:
	var g: Node = _game()
	g.autosave = false
	var report: Dictionary = _report()
	var n: int = (report["dead"] as Array).size()
	check(n >= 1, "somebody died in the fight this looks at", str(n))
	var brief: DebriefOverlay = DebriefOverlay.make(report)
	suite.root.add_child(brief)
	brief.say_goodbye()
	await suite.process_frame
	var turned: int = 0
	while turned < 9 and _press(brief, "Turn the page"):
		turned += 1
		await suite.process_frame
	same(turned, n, "one page for each of them, and then the numbers")
	check(not brief.get_children().any(func(c: Node) -> bool: return c is FarewellPage), "the paper is gone after the last page")
	brief.queue_free()
	var calm_one: Dictionary = report.duplicate(true)
	calm_one["dead"] = []
	var easy: DebriefOverlay = DebriefOverlay.make(calm_one)
	suite.root.add_child(easy)
	easy.say_goodbye()
	check(not easy.get_children().any(func(c: Node) -> bool: return c is FarewellPage), "nobody dead, no page")
	easy.queue_free()
	await suite.process_frame
	g.session = null
	g.autosave = true


func _map() -> void:
	var g: Node = _game()
	g.autosave = false
	g.session = _busy()
	g.session.floors_cleared = 2
	var trip: ExpeditionOverlay = ExpeditionOverlay.new()
	suite.root.add_child(trip)
	await suite.process_frame
	check(_press(trip, "Floor 3"), "the floor's name opens the Tower")
	await suite.process_frame
	var maps: Array = trip.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is TowerRound)
	var tower: TowerRound = maps[0]
	await suite.process_frame
	_tap(tower, 9)
	same(tower.at, 3, "a floor nobody has reached cannot be chosen")
	_tap(tower, 1)
	same(tower.at, 1, "one that was cleared can")
	var was: float = tower.yaw
	_tap(tower, 1, Vector2(60, 0))
	check(absf(tower.yaw - was) > 0.1 and tower.at == 1, "and a finger across it turns it")
	await suite.process_frame
	check(_press(trip, "Choose who goes"), "and it leads back")
	for i: int in 3:
		await suite.process_frame
	same(trip._floor, 1, "to the page for that floor")
	trip.queue_free()
	await suite.process_frame
	g.session = null
	g.autosave = true


## The fight must not run while somebody stands in front of it, and must run afterwards.
func _the_door() -> void:
	var g: Node = _game()
	var old: String = g.slot
	g.slot = "user://suite_door_%d.sav" % OS.get_process_id()
	IronmanSerializer.erase(g.slot)
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	for i: int in 3:
		await suite.process_frame
	_press(main, "Begin")
	for i: int in 3:
		await suite.process_frame
	for i: int in 5:
		g.summon("normal")
	calm(g.session)
	await suite.process_frame
	_press(main, "Tower Expedition")
	await suite.process_frame
	_press(main, "Open the door")
	check(main.door != null and g.paused and g.session.raid.time == 0.0, "somebody stands in front of the Tower and the fight waits")
	main._go_back()
	check(main.door != null and g.paused, "the back button does not start it or leave it")
	var limit: int = Time.get_ticks_msec() + 8000
	while main.door != null and Time.get_ticks_msec() < limit:
		await suite.process_frame
	check(main.door == null and not g.paused and main.arena != null, "then the door opens and the fight runs")
	main.queue_free()
	await suite.process_frame
	g.session = null
	g.paused = false
	IronmanSerializer.erase(g.slot)
	g.slot = old


## A finger on a floor of the drawn Tower, and where it goes before it is lifted.
func _tap(tower: TowerRound, f: int, drag: Vector2 = Vector2.ZERO) -> void:
	tower.show_floor(f, true) if f <= 3 and f == tower.at else null
	var at: Vector2 = Vector2(tower.size.x * 0.7, tower._top_of(f) - tower._up + TowerRound.TALL * 0.5)
	for down: bool in [true, false]:
		var b: InputEventMouseButton = InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at if down else at + drag
		tower._gui_input(b)
		if down and drag != Vector2.ZERO:
			var m: InputEventMouseMotion = InputEventMouseMotion.new()
			m.position = at + drag
			m.relative = drag
			tower._gui_input(m)
