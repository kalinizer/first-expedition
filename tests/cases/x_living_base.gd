extends "res://tests/cases/node8_9_client.gd"
## The living lobby on the screen: a place and a sign for everything people do, nobody on top of anybody, the speeds, the
## news and what the hero panel says.


func title() -> String:
	return "The living base: places, signs, speeds, news, the hero panel"


func run() -> void:
	Sound.muted = true
	var g: Node = suite.root.get_node("GameState")
	var kept: Array = [g.session, g.slot, g.autosave, g.speed, g.slow_for_news, g.covered, g.paused]
	g.autosave = false
	g.paused = true
	_signs()
	await _places(g)
	_speeds(g)
	await _screen(g)
	g.session = kept[0]
	g.slot = kept[1]
	g.autosave = kept[2]
	g.speed = kept[3]
	g.slow_for_news = kept[4]
	g.covered = kept[5]
	g.paused = kept[6]
	Sound.muted = false
	finished = true


func _signs() -> void:
	var bare: Array = LobbyUtilityAI.ACTIONS.filter(func(a: String) -> bool: return not CitadelCrowd.SIGNS.has(a) or not CitadelCrowd.PIPS.has(CitadelCrowd.SIGNS[a]))
	check(bare.is_empty(), "everything people do has a sign", str(bare))
	var sheet: Texture2D = load("res://assets/pips.png")
	same(sheet.get_width(), CitadelCrowd.PIPS.size() * 12, "and every sign is drawn")
	var rules: Dictionary = LobbyLife.rules()
	var off: Array[String] = []
	for act: String in rules["seats"]:
		if (CitadelCrowd.SPOTS[act] as Array).size() != int(rules["seats"][act]):
			off.append(act)
	check(off.is_empty(), "people know how many places there are", str(off))
	var unnamed: Array = LobbyUtilityAI.ACTIONS.filter(func(a: String) -> bool: return not rules["least"].has(a) or not rules["doing"].has(a))
	check(unnamed.is_empty(), "each has a name and a shortest time", str(unnamed))


## A full base, all wanting the same thing: nobody shares a place, nobody stands off the island, and nobody is moved but on foot.
func _places(g: Node) -> void:
	var s: GameSession = account(8301, 8)
	for i: int in 12:
		s.heroes.append(HeroData.from_dict(s.heroes[i % 8].to_dict()))
		s.heroes[-1].hero_id = "copy%d" % i
		s.heroes[-1].summon_index = 100 + i
	g.session = s
	var home: Node3D = Node3D.new()
	suite.root.add_child(home)
	var citadel: ThreeTerraceCitadel = ThreeTerraceCitadel.new()
	home.add_child(citadel)
	var crowd: CitadelCrowd = CitadelCrowd.new()
	home.add_child(crowd)
	crowd.set_process(false)
	await suite.process_frame
	var stacked: Array[String] = []
	var lost: Array[String] = []
	var far: float = 0.0
	g.speed = 5
	g.paused = false
	for act: String in LobbyUtilityAI.ACTIONS:
		for h: HeroData in s.heroes:
			h.activity = act
		for i: int in 900:                      # fifteen seconds at 5x
			var before: Dictionary = {}
			for id: String in crowd.actors:
				before[id] = crowd.actors[id]["pos"]
			crowd._process(1.0 / 60.0)
			for id: String in before:
				var way: Vector3 = (crowd.actors[id]["pos"] as Vector3) - (before[id] as Vector3)
				far = maxf(far, Vector2(way.x, way.z).length())
			if crowd.actors.values().all(func(a: Dictionary) -> bool: return (a["path"] as Array).is_empty() and a["goal"] != "" and float(a["hold"]) <= 0.0):
				break
		var at: Array = crowd.actors.values().map(func(a: Dictionary) -> Vector3: return a["pos"])
		for i: int in at.size():
			if not ThreeTerraceCitadel.on_ward(at[i], ThreeTerraceCitadel.terrace_of(at[i])):
				lost.append(act)
			for j: int in range(i + 1, at.size()):
				if Vector2(at[i].x - at[j].x, at[i].z - at[j].z).length() < 0.6 and absf(at[i].y - at[j].y) < 2.0:
					stacked.append("%s %s %s" % [act, at[i], at[j]])
	check(stacked.is_empty(), "twenty people doing the same thing each have a place of their own", "%d: %s" % [stacked.size(), stacked.slice(0, 3)])
	check(lost.is_empty(), "all of them on the island", str(lost.slice(0, 3)))
	check(far <= CitadelCrowd.WALK * CitadelCrowd.HURRY * 5.0 / 60.0 + 0.62, "and they got there on foot: nobody jumped", "%.2f m in one frame" % far)
	# The speed is in their feet, and pausing stops them
	var walk: Callable = func(speed: int) -> float:
		g.speed = speed
		var a: Dictionary = crowd.actors[s.heroes[0].hero_id]
		a["pos"] = Vector3(0, 0, 11)
		a["hold"] = 0.0
		a["pace"] = 1.0
		a["path"] = [Vector3(4, 0, 11)]
		a["goal"] = crowd._wish(s.heroes[0])
		for i: int in 12:
			crowd._process(1.0 / 60.0)
		return (a["pos"] as Vector3).x
	var once: float = walk.call(1)
	near(walk.call(5), once * 5.0, "at 5x they walk five times as far in the same time", 0.01)
	same(walk.call(0), 0.0, "and stand still when time does")
	near(Engine.time_scale, 1.0, "without touching the speed of anything else")
	home.queue_free()
	g.paused = true
	await suite.process_frame


## Alone with it, and no more room. Left to choose, they might have talked to somebody in time, and not broken down.
func _at_the_end(s: GameSession) -> void:
	s.heroes[0].stress = 100.0
	s.heroes[0].hunger = 0.0
	LobbyLife.begin(s, s.heroes[0], "Brood", "stress")


func _speeds(g: Node) -> void:
	g.session = account(8302)
	g.set_speed(9)
	same(g.speed, 5, "five is the fastest")
	g.set_speed(-1)
	same(g.speed, 0, "and nothing the slowest")
	var s: GameSession = g.session
	for i: int in 100:
		g.live(0.1)
	check(s.clock.hours == 6 and s.clock.carry_real_seconds == 0.0, "paused, no time goes by")
	g.set_speed(2)
	g.covered = true
	g.live(0.1)
	check(s.clock.carry_real_seconds == 0.0, "nor behind an open page")
	g.covered = false
	for i: int in 51:
		g.live(0.1)
	same(s.clock.hours, 7, "at 2x an hour is five seconds")
	g.live(60.0)
	same(s.clock.hours, 7, "a minute's hitch does not skip six hours")
	# News
	g.slow_for_news = true
	g.set_speed(5)
	_at_the_end(s)
	var heard: Array = []
	var ear: Callable = func(speed: int, why: String) -> void: heard.append([speed, why])
	EventBus.speed_changed.connect(ear)
	while s.clock.hours < 9:
		g.live(0.1)
	check(g.speed == 1 and heard.size() == 1 and heard[0][1] != "", "somebody breaking down slows time to 1x, and it says why", str(heard))
	g.slow_for_news = false
	g.set_speed(5)
	_at_the_end(s)
	while s.clock.hours < 11:
		g.live(0.1)
	check(g.speed == 5 and s.heroes[0].stress < 80.0, "unless the Master has turned that off", "%dx, stress %.0f" % [g.speed, s.heroes[0].stress])
	EventBus.speed_changed.disconnect(ear)
	# Out of sight
	g.leave()
	g.leave()
	s.clock.last_seen_unix = Time.get_unix_time_from_system() - 1200.0
	var hours: int = s.clock.hours
	var carry: float = s.clock.carry_real_seconds
	g.come_back()
	g.come_back()
	check(s.clock.hours == hours + 1 and absf(s.clock.carry_real_seconds - carry) < 2.0, "twenty minutes out of sight are one hour, once", "%d" % (s.clock.hours - hours))
	same(g.speed, 1, "and time is back at 1x")
	# A restart
	g.autosave = true
	g.slot = "user://living_test.sav"
	g.set_speed(4)
	g.commit()
	check(g.load_account() and g.speed == 1, "the game always opens at 1x")
	IronmanSerializer.erase(g.slot)
	g.autosave = false


func _screen(g: Node) -> void:
	var s: GameSession = account(8303)
	g.session = s
	g.speed = 1
	var host: Control = Control.new()
	host.size = Vector2(747, 420)
	suite.root.add_child(host)
	var hud: MasterCommandHUD = (load("res://ui/hud/MasterCommandHUD.tscn") as PackedScene).instantiate()
	host.add_child(hud)
	await suite.process_frame
	await suite.process_frame
	var cells: Array[Button] = hud._strip._cells
	same(cells.size(), 6, "Pause and five speeds")
	check(cells.all(func(b: Button) -> bool: return b.size.x >= 48.0 and b.size.y >= 48.0), "each at least 48 pixels wide and tall", str(cells.map(func(b: Button) -> Vector2: return b.size)))
	var lit: Callable = func() -> Array: return range(6).filter(func(i: int) -> bool: return (cells[i].get_theme_stylebox("normal") as StyleBoxFlat).border_width_bottom > 0)
	var one_tap: bool = lit.call() == [1]
	for i: int in 6:
		cells[i].pressed.emit()
		one_tap = one_tap and g.speed == i and lit.call() == [i]
	check(one_tap, "one touch sets each, and the one that counts is lit")
	check(hud._dawn.get_global_rect().size.x < hud._tower.get_global_rect().size.x and hud._dawn.visible, "skipping is there, and smaller")
	# News
	s.say("%s fell off the wall." % s.heroes[2].given_name(), "bad")
	s.say("The Smithy is on fire.", "bad")
	s.say("Nothing in particular.")
	hud.refresh()
	await suite.process_frame
	var rows: Array = hud._feed.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(rows.size() >= 2 and rows[0].disabled and not rows[1].disabled, "the news is on the screen, newest first, and what is about nobody cannot be touched", str(rows.size()))
	var asked: Array[String] = []
	hud.event_requested.connect(func(about: String) -> void: asked.append(about))
	for r: Button in rows:
		if not r.disabled:
			r.pressed.emit()
	check(asked.size() >= 1 and asked[0] == "smithy" and (asked.size() < 2 or asked[1] == s.heroes[2].hero_id), "touching a line asks for its place or its person", str(asked))
	check(rows.all(func(r: Button) -> bool: return r.size.y >= 48.0), "each line is a full touch")
	same(EventFeed.recent(s, 9).size() > 0, true, "news of today is news")
	s.clock.hours += EventFeed.STAY + 1
	same(EventFeed.recent(s, 9).size(), 0, "and tomorrow it is not")
	hud.step_aside(true)
	check(hud._strip.is_visible_in_tree() and not hud._tower.visible, "beside a hero's page the speeds stay")
	# The hero panel
	var h: HeroData = s.heroes[0]
	s.assign_hero_to_station(h.hero_id, "smithy")
	for i: int in 40:
		s.advance_hour()
		s.decision = {}
	var panel: HeroDossierPanel = (load("res://ui/dossier/HeroDossierPanel.tscn") as PackedScene).instantiate()
	host.add_child(panel)
	panel.show_hero(h.hero_id)
	await suite.process_frame
	var words: String = " ".join(panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	var now: Dictionary = LobbyLife.now(s, h)
	check(words.contains(now["do"]) and words.contains(now["why"]), "the panel says what they are doing and why", "%s. %s" % [now["do"], now["why"]])
	check(now["before"].size() == 5 and now["before"].all(func(r: Dictionary) -> bool: return words.contains(LobbyLife.span(r))), "and the last five things before it")
	h.no_until = s.clock.hours + 2
	h.no_why = "They would rather not."
	panel.refresh()
	words = " ".join(panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	check(words.contains("They would rather not."), "a refusal is there to read")
	host.queue_free()
	await suite.process_frame
