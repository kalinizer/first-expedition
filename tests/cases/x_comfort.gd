extends TestCase
## Clear and comfortable, section K of docs/BUILD_LIST.md: the thumbs' side, less movement, and the rest of it.

const SMALL: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(740, 360)]


func title() -> String:
	return "Comfort: left hand, less movement, larger text, words, search, side by side, undo, tips"


func run() -> void:
	var path: String = Sound.settings_path
	Sound.settings_path = "user://suite_comfort_%d.cfg" % OS.get_process_id()
	var g: Node = suite.root.get_node("GameState")
	var was: GameSession = g.session
	await _left_hand(g)
	await _less_movement()
	await _larger_text_everywhere(g)
	await _words_one_can_tap()
	_undo()
	await _undo_on_screen(g)
	await _search(g)
	await _side_by_side(g)
	await _questions(g)
	await _first_choice(g)
	await _tips(g)
	_without_sound()
	await _paper_and_wood()
	g.session = was
	UiKit.set_left_handed(false)
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = path
	finished = true


func _wait(frames: int = 3) -> void:
	for i: int in frames:
		await suite.process_frame


func _port(at: Vector2i) -> SubViewport:
	var port: SubViewport = SubViewport.new()
	port.size = at
	suite.root.add_child(port)
	return port


## The row of Settings that says this, and its button.
func _row(page: Node, called: String) -> Button:
	for n: Node in page.find_children("*", "Label", true, false):
		if (n as Label).text == called:
			return n.get_parent().get_child(1) as Button
	return null


func _left_hand(g: Node) -> void:
	var s: GameSession = account(91)
	s.floors_cleared = 2
	g.session = s
	for at: Vector2i in SMALL:
		var port: SubViewport = _port(at)
		var hud: MasterCommandHUD = MasterCommandHUD.new()
		port.add_child(hud)
		await _wait()
		var right: Rect2 = hud._roster.get_global_rect()
		var map_right: Rect2 = hud._map.get_global_rect()
		var tower_right: float = hud._tower.get_global_rect().get_center().x - hud._orders.get_global_rect().get_center().x
		check(right.position.x > at.x / 2.0 and map_right.position.x < at.x / 2.0, "%dx%d: for the right hand the living stand right and the map left" % [at.x, at.y], "%s %s" % [right, map_right])
		UiKit.set_left_handed(true)
		await _wait()
		var left: Rect2 = hud._roster.get_global_rect()
		var map_left: Rect2 = hud._map.get_global_rect()
		near(left.position.x, at.x - right.end.x, "%dx%d: the living change sides, mirrored" % [at.x, at.y], 1.0)
		near(map_left.end.x, at.x - map_right.position.x, "%dx%d: so does the map" % [at.x, at.y], 1.0)
		check(hud._orb.position.x > at.x / 2.0, "%dx%d: and the fairy gives them the room" % [at.x, at.y], str(hud._orb.position))
		check(hud._tower.get_global_rect().get_center().x - hud._orders.get_global_rect().get_center().x < 0.0 and tower_right > 0.0, "%dx%d: the tray reads the other way round" % [at.x, at.y])
		hud.say("Floor 1 is goblins. Mostly. Drag from your people to where you want them.")
		await _wait()
		var said: Rect2 = hud._fairy_card.get_global_rect()
		check(said.end.x <= hud._orb.get_global_rect().position.x + 8.0 and said.position.x > left.end.x, "%dx%d: what she says stands beside her, clear of the living" % [at.x, at.y], str(said))
		for c: Control in hud._roster._rows.values().map(func(r: Array) -> Control: return r[1]):
			var face: Control = c.get_child(0)
			check(face.position.x < 10.0, "%dx%d: faces stand by the edge" % [at.x, at.y], str(face.position))
			break
		UiKit.set_left_handed(false)
		await _wait()
		same(hud._roster.get_global_rect(), right, "%dx%d: and back again exactly" % [at.x, at.y])
		port.queue_free()
		await _wait()
	var fight: GameSession = raid(91)
	g.session = fight
	var port: SubViewport = _port(Vector2i(1280, 720))
	UiKit.set_left_handed(true)
	var hud: CombatHUD = CombatHUD.new()
	port.add_child(hud)
	var view: ArenaView = ArenaView.new()
	view.place = ArenaSet.new()
	hud.open(fight.raid, view)
	await _wait()
	check(hud._right.get_global_rect().end.x < 640.0 and hud._cards.get_global_rect().position.x > 400.0, "in a fight the buttons stand under the left thumb and the cards to the right",
		"%s %s" % [hud._right.get_global_rect(), hud._cards.get_global_rect()])
	view.free()
	port.queue_free()
	UiKit.set_left_handed(false)
	await _wait()
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await _wait()
	check(_row(settings, "Left-handed") != null, "Settings offers the left hand")
	_row(settings, "Left-handed").pressed.emit()
	same(UiKit.left_handed, true, "one press changes sides")
	UiKit.left_handed = false
	SettingsOverlay.load_client()
	same(UiKit.left_handed, true, "and the choice is kept with the other settings")
	settings.queue_free()
	UiKit.set_left_handed(false)
	await _wait()


func _less_movement() -> void:
	var moving: bool = UiKit.motion
	var shaking: bool = MasterCamera.shaking
	UiKit.motion = true
	MasterCamera.shaking = true
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await _wait()
	var less: Button = _row(settings, "Less movement")
	check(less != null and less.text == "Off", "Settings offers less movement, off until asked")
	less.pressed.emit()
	same([UiKit.motion, MasterCamera.shaking], [false, false], "one press stills the panels and the camera")
	same([less.text, _row(settings, "Camera shake").text], ["On", "Off"], "and both rows say so")
	var panel: Control = Control.new()
	suite.root.add_child(panel)
	UiKit.slide_in(panel, Vector2(-40, 0))
	same([panel.offset_transform_enabled, panel.modulate.a], [false, 1.0], "a panel does not slide in, it is there")
	panel.queue_free()
	UiKit.motion = true
	MasterCamera.shaking = true
	SettingsOverlay.load_client()
	same([UiKit.motion, MasterCamera.shaking], [false, false], "and it is kept")
	settings.queue_free()
	UiKit.motion = moving
	MasterCamera.shaking = shaking
	await _wait()


## Larger text, the pages x_screens does not open. The same measure as there: every word on the screen, none trimmed, none on
## another, none outside its button, at the two sizes a phone comes to.
func _larger_text_everywhere(g: Node) -> void:
	var screens: Object = load("res://tests/cases/x_screens.gd").new()
	screens.suite = suite
	var motion: bool = UiKit.motion
	UiKit.motion = false
	UiKit.watch(suite)
	g.autosave = false
	g.paused = true
	var pages: Array[Array] = [
		["market", func() -> Control: return MarketOverlay.new()],
		["ward", func() -> Control: return WardOverlay.new()],
		["inside a building", func() -> Control: return InsideOverlay.make("mess")],
		["the chronicle", func() -> Control: return ChroniclePage.new()],
		["lost page", func() -> Control: return LostPage.new()],
		["archive, the base", func() -> Control: return _archive("base")],
		["archive, world", func() -> Control: return _archive("atlas")],
		["archive, codex", func() -> Control: return _archive("codex")],
		["archive, ranking", func() -> Control: return _archive("ranking")],
		["archive, log", func() -> Control: return _archive("log")],
		["tactics", func() -> Control: return TacticsOverlay.make(3, ids(g.session), g.session.heroes[0].hero_id, {})],
		["play on a server", func() -> Control: return ServerOverlay.make()],
		["side room", func() -> Control: return TestRoomOverlay.new()],
		["terms", func() -> Control: return TermsPage.new()],
		["credits", func() -> Control: return CreditsPage.new()],
		["line lost", func() -> Control: return LineLost.new()],
		["a question", func() -> Control: return DecisionOverlay.new()],
		["orders", func() -> Control: return OrdersPanel.new()],
	]
	for at: Vector2i in SMALL:
		for page: Array in pages:
			g.session = _lived_in()
			UiKit.set_large(false)
			var before: Array = await screens._words(page[1], at)
			UiKit.set_large(true)
			var after: Array = await screens._words(page[1], at)
			var had: Array = before.map(func(t: String) -> String: return t.get_slice(" (", 0))
			var broken: Array = after.filter(func(t: String) -> bool: return not had.has(t.get_slice(" (", 0)))
			check(broken.is_empty(), "larger text, %s at %dx%d: nothing newly cut off or overlapping" % [page[0], at.x, at.y], "; ".join(broken.slice(0, 6)))
			check(not after.any(func(t: String) -> bool: return t.begins_with("off the screen") or t.begins_with("spills")),
				"larger text, %s at %dx%d: every word is on the screen and in its button" % [page[0], at.x, at.y], "; ".join(after.slice(0, 6)))
	UiKit.set_large(false)
	UiKit.motion = motion
	g.paused = false
	g.autosave = true


func _archive(tab: String) -> ArchiveOverlay:
	var a: ArchiveOverlay = ArchiveOverlay.new()
	a.tab = tab
	return a


## Somebody has died, something has happened and there is a question: pages that are empty on the first day are not.
func _lived_in() -> GameSession:
	var s: GameSession = account(91, 7)
	calm(s)
	s.floors_cleared = 12
	s.memorial.record_death(s.heroes[6], "Ashfall", 3, "a goblin", 2, {"last_words": "Is everyone out?", "how": "A goblin, 40 seconds in."})
	s.heroes.remove_at(6)
	var longest: Dictionary = {}                          # the wordiest question there is
	for ev: Dictionary in Tables.table("events")["events"]:
		if longest.is_empty() or str(ev["text"]).length() > str(longest["text"]).length():
			longest = ev
	s.decision = {"id": longest["id"], "subject": s.heroes[0].hero_id, "friend": s.heroes[1].hero_id, "values": {}, "title": longest["title"], "text": longest["text"]}
	return s


## 224: a word one may not know is marked, and a touch on it says what it means.
func _words_one_can_tap() -> void:
	UiKit.watch(suite)
	var found: Array = Words.find("Too much stress, and their loyalty goes. Command costs nothing to a distressed cook.")
	same(found.map(func(f: Array) -> String: return f[2]["title"]), ["Command Energy", "Stress", "Loyalty"], "whole words only, each once")
	same(Words.find("Second in command"), [], "a common word in small letters is not the fight's")
	for row: Dictionary in Words.rows():
		check(str(row["title"]) != "" and str(row["text"]).length() < 130 and not (row["match"] as Array).is_empty(), "%s: a short line to read" % row["title"])
	var port: SubViewport = _port(Vector2i(740, 360))
	var host: Control = Control.new()
	host.theme = UiKit.theme()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	port.add_child(host)
	var line: Label = UiKit.para("Their sanity is low and they will not sleep.", 15)
	line.position = Vector2(200, 300)
	line.size = Vector2(320, 40)
	host.add_child(line)
	var on_button: Button = UiKit.button("Stress", "")
	var inside: Label = UiKit.label("Stress")
	on_button.add_child(inside)
	host.add_child(on_button)
	await _wait(4)
	var places: Array = Words.places(line)
	check(places.size() == 1 and (places[0][0] as Rect2).size.x > 20.0, "the word is found where it stands", str(places))
	same([line.mouse_filter, inside.mouse_filter], [Control.MOUSE_FILTER_PASS, Control.MOUSE_FILTER_IGNORE], "plain text takes a touch, a button keeps its own")
	var middle: Vector2 = line.global_position + (places[0][0] as Rect2).get_center()
	await _touch(port, middle, middle + Vector2(0, 60))
	check(port.get_node_or_null("Word") == null, "a drag that starts on a word scrolls and explains nothing")
	await _touch(port, middle, middle)
	var card: Node = port.get_node_or_null("Word")
	check(card != null, "a tap on it opens a card")
	if card != null:
		var panel: Control = card.get_child(0).get_child(0)
		var said: Array = panel.find_children("*", "Label", true, false).map(func(n: Node) -> String: return (n as Label).text)
		check(said[0] == "Sanity" and str(said[1]).begins_with("How much of themselves"), "with the word and what it means", str(said))
		check(Rect2(Vector2.ZERO, Vector2(port.size)).encloses(panel.get_global_rect()) and not panel.get_global_rect().has_point(middle),
			"inside the screen and beside the word", str(panel.get_global_rect()))
		await _touch(port, Vector2(20, 20), Vector2(20, 20))
		await _wait()
		check(port.get_node_or_null("Word") == null, "and any touch puts it away")
	port.queue_free()
	await _wait()


func _touch(port: SubViewport, down: Vector2, up: Vector2) -> void:
	for step: Array in [[down, true], [up, false]]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = step[1]
		e.position = step[0]
		e.global_position = step[0]
		port.push_input(e, true)
		await _wait(2)


## 223: what was arranged today can be taken back. What was rolled cannot, and neither can a death or yesterday.
func _undo() -> void:
	var s: GameSession = account(91, 6)
	calm(s)
	s.citadel.gold = 20000
	same(Undo.next(s), "", "a new account has nothing to take back: a summons is not kept")
	same(s.undo()["ok"], false, "and says so")
	var a: HeroData = s.heroes[0]
	check(s.assign_hero_to_station(a.hero_id, "yard")["ok"], "somebody is sent to the yard")
	same(Undo.next(s), "%s to the Training Yard" % a.given_name(), "and it says what would be taken back")
	var r: Dictionary = s.undo()
	same([r["ok"], a.station, a.activity, Undo.next(s)], [true, "barracks", "Rest", ""], "they are back where they were, doing what they did")
	var stations: Array = s.heroes.map(func(h: HeroData) -> String: return h.station)
	check(s.fill_posts()["ok"], "every empty post is filled at once")
	same(s.undo_log.size(), 1, "which is one thing to take back, not six")
	s.undo()
	same(s.heroes.map(func(h: HeroData) -> String: return h.station), stations, "and all of them go back")
	s.order_everyone("train")
	s.undo()
	same(s.everyone, "", "an order to everybody is withdrawn")
	s.heroes[0].loyalty = 60.0
	var gold: int = s.citadel.gold
	s.citadel.levels["smithy"] = 1
	check(s.upgrade_facility("smithy")["ok"] and s.citadel.gold < gold, "a building is raised and paid for")
	check(s.undo()["ok"], "and taken back")
	same([s.citadel.level("smithy"), s.citadel.gold], [1, gold], "with every coin")
	s.upgrade_facility("smithy")
	s.citadel.gold -= 100                                   # spent on something else since
	check(s.undo()["ok"] and s.citadel.gold == gold - 100, "what was spent since stays spent, and the price comes back")
	s.citadel.gold = gold
	s.citadel.levels["workshop"] = 0
	s.floors_cleared = 5
	if s.upgrade_facility("workshop")["ok"]:
		check(s.assign_hero_to_station(a.hero_id, "workshop")["ok"], "somebody goes to work in what was just built")
		s.undo_log.remove_at(s.undo_log.size() - 1)
		same(s.undo()["ok"], false, "a building somebody works in is not pulled down")
		a.station = "barracks"
	s.undo_log.clear()
	var w: Dictionary = {"kind": "spear", "name": "Spare Spear", "look": "spear", "durability": 80.0}
	s.citadel.armory.append(w.duplicate())
	var held: String = str(a.weapon["name"])
	check(s.equip(a.hero_id, s.citadel.armory.size() - 1)["ok"] and a.weapon["name"] == "Spare Spear", "somebody takes a weapon off the rack")
	s.undo()
	same([str(a.weapon["name"]), s.citadel.armory.any(func(o: Dictionary) -> bool: return o["name"] == "Spare Spear")], [held, true], "and it goes back, theirs with it")
	s.assign_hero_to_station(a.hero_id, "yard")
	a.station = "mess"                                      # they have been moved since, by an officer say
	same([s.undo()["ok"], a.station], [false, "mess"], "what has changed since is not overwritten")
	a.station = "barracks"
	s.undo_log.clear()
	s.assign_hero_to_station(a.hero_id, "yard")
	s.memorial.record_death(a, "Ashfall", 1, "a goblin", s.clock.day())
	s.heroes.erase(a)
	var people: int = s.heroes.size()
	s.undo()
	same([s.heroes.size(), s.memorial.fallen.size()], [people, 1], "a death is not taken back")
	var b: HeroData = s.heroes[0]
	s.assign_hero_to_station(b.hero_id, "yard")
	var kept: GameSession = GameSession.from_dict(s.to_dict())
	same(Undo.next(kept), Undo.next(s), "it is still there after the app was closed")
	s.clock.hours += 24
	same([Undo.next(s), s.undo()["ok"]], ["", false], "and gone when the day is over")


func _undo_on_screen(g: Node) -> void:
	var s: GameSession = account(91, 6)
	calm(s)
	s.floors_cleared = 2
	g.session = s
	g.autosave = false
	var port: SubViewport = _port(Vector2i(740, 360))
	var hud: MasterCommandHUD = MasterCommandHUD.new()
	port.add_child(hud)
	await _wait()
	check(not hud._undo.visible, "no button while there is nothing to take back")
	g.assign_hero_to_station(s.heroes[0].hero_id, "yard")
	await _wait()
	check(hud._undo.is_visible_in_tree() and Rect2(0, 0, 740, 360).encloses(hud._undo.get_global_rect()), "a button comes up after something was arranged", str(hud._undo.get_global_rect()))
	hud._undo_left = 0.01
	await _wait(6)
	check(not hud._undo.visible and Undo.next(s) != "", "it goes after a while, and Orders still has it")
	var panel: OrdersPanel = OrdersPanel.new()
	port.add_child(panel)
	await _wait()
	var offered: Array = panel.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text.begins_with("Undo: "))
	same(offered.size(), 1, "Orders offers it")
	(offered[0] as Button).pressed.emit()
	await _wait()
	same(s.heroes[0].station, "barracks", "and a press does it")
	port.queue_free()
	g.autosave = true
	await _wait()


func _search(g: Node) -> void:
	var s: GameSession = account(93, 4)
	s.floors_cleared = 2
	g.session = s
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	var c: HeroData = s.heroes[2]
	a.hero_name = "Tamsin Vale"
	b.hero_name = "Isot Marrow"
	c.hero_name = "Corvin Ashe"
	var saved: int = Deeds.note(s, "rescue", [a.hero_id], {"to": [b.hero_id], "floor": 3})
	var other: int = Deeds.note(s, "rescue", [b.hero_id], {"to": [c.hero_id], "floor": 4})
	var felled: int = Deeds.note(s, "boss", [c.hero_id], {"floor": 5, "by": "the Warden"})
	var found: Callable = func(q: String) -> Array: return Search.find(s, q).map(func(d: Dictionary) -> int: return int(d["id"]))
	check(found.call("who pulled out Isot?") == [saved], "who pulled out Isot: the one who did, not what Isot did")
	check(found.call("who did Isot save") == [other], "a name before the verb is the one who did it")
	check(found.call("Isot") == [other, saved], "a name alone is everything about them, newest first")
	check(found.call("who killed the warden") == [felled], "what it was done to can be asked for")
	check(found.call("who saved") == [other, saved], "a verb alone")
	check(found.call("who baked a cake").is_empty(), "nothing is made up")
	for at: Vector2i in SMALL:
		var port: SubViewport = _port(at)
		var list: RosterOverlay = RosterOverlay.new()
		port.add_child(list)
		await _wait()
		list.tab = "deeds"
		list._ask.text = "who pulled out Isot?"
		list._refresh()
		await _wait(6)
		var opened: Array[String] = []
		list.chosen.connect(func(id: String) -> void: opened.append(id))
		var rows: Array = list.body.find_children("*", "Button", true, false)
		check(list._ask.visible and rows.size() == 1, "one answer on %s" % at)
		if not rows.is_empty():
			(rows[0] as Button).pressed.emit()
		check(opened == [a.hero_id], "pressing the answer opens the one who did it")
		port.queue_free()
		await _wait()


func _side_by_side(g: Node) -> void:
	var s: GameSession = account(94, 4)
	g.session = s
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	a.level = 7
	b.level = 3
	a.stress = 20.0
	b.stress = 20.0
	a.trait_known = false
	a.taste_known = false
	var rows: Array = Compare.rows(s, a, b)
	var of: Dictionary = {}
	for r: Array in rows:
		of[r[0]] = [r[1], r[2]]
	check(of["Level"] == ["7", "3"] and of["Stress"] == ["20", "20"], "each is given for both")
	check(of["Traits"][0] == "Not known yet" and of["Likes"][0] == "Has not said", "what is not known of them stays so")
	for hidden: String in [str(a.growth_ceiling), a.secret]:
		check(hidden == "" or not rows.any(func(r: Array) -> bool: return str(r[0]) in ["Ceiling", "Secret"]), "nothing their page hides is shown")
	for at: Vector2i in SMALL:
		var port: SubViewport = _port(at)
		var list: RosterOverlay = RosterOverlay.new()
		port.add_child(list)
		await _wait()
		list.comparing = true
		list._choose(a.hero_id)
		list._choose(b.hero_id)
		await _wait(6)
		var pages: Array = port.get_children().filter(func(c: Node) -> bool: return c is Compare)
		check(pages.size() == 1 and not list.comparing, "the second choice opens the page on %s" % at)
		if not pages.is_empty():
			var page: Compare = pages[0]
			var said: Array = page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
			check(said.has("How do %s and %s differ?" % [a.given_name(), b.given_name()]) and said.has("Level") and not said.has("Stress"), "it lists what differs, not what is the same")
			check(page.panel.get_global_rect().end.x <= at.x + 1.0, "it fits %s" % at)
		port.queue_free()
		await _wait()


## Every page is headed by the question it answers. Reports of what has already happened, a contract and places called by name are not.
func _questions(g: Node) -> void:
	var titles: Array[String] = []
	var said: RegEx = RegEx.create_from_string("\\.setup\\(\"([^\"]+)\"|\\tsetup\\(\"([^\"]+)\"")
	var folders: Array[String] = ["res://ui"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder + "/" + sub)
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for m: RegExMatch in said.search_all(FileAccess.get_file_as_string(folder + "/" + file)):
					titles.append(m.get_string(1) + m.get_string(2))
	check(titles.size() > 25, "the pages' titles were found (%d)" % titles.size())
	var not_asked: Array = titles.filter(func(t: String) -> bool: return not t.ends_with("?"))
	check(not_asked.is_empty(), "each is a question: %s" % str(not_asked))
	var s: GameSession = account(95, 2)
	s.floors_cleared = 12
	g.session = s
	for at: Vector2i in SMALL:
		var port: SubViewport = _port(at)
		var drawer: ArchiveOverlay = ArchiveOverlay.new()
		port.add_child(drawer)
		await _wait()
		for tab: String in ArchiveOverlay.ASKS:
			drawer.tab = tab
			drawer._show()
			await _wait()
			check(drawer.heading.text == ArchiveOverlay.ASKS[tab] and not _trimmed(drawer.heading), "%s is headed %s on %s" % [tab, drawer.heading.text, at])
		port.queue_free()
		await _wait()
		port = _port(at)
		var people: RosterOverlay = RosterOverlay.new()
		port.add_child(people)
		await _wait(5)
		check(not _trimmed(people.heading), "the question fits the narrow panel on %s" % at)
		people.tab = "deeds"
		people._refresh()
		await _wait()
		check(people.heading.text == "Who did what?", "and changes with what the panel shows")
		port.queue_free()
		await _wait()


static func _trimmed(l: Label) -> bool:
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > l.size.x - 2.0


## The first choice comes with the first person, and every answer to it costs something.
func _first_choice(g: Node) -> void:
	var s: GameSession = GameSession.begin(96, "Standard")
	check(not s.would_greet(), "nothing is asked before anybody has arrived")
	check(s.summon("normal")["ok"] and s.would_greet(), "the first arrival has a question")
	var before: Dictionary = s.to_dict()
	g.session = s
	var port: SubViewport = _port(SMALL[1])
	var hud: MasterCommandHUD = MasterCommandHUD.new()
	var opened: Array[String] = []
	hud.open_requested.connect(func(w: String) -> void: opened.append(w))
	port.add_child(hud)
	await _wait(6)
	check(opened == ["decision"] and s.decision.get("id", "") == "first_night", "the base asks it at once, and once")
	check(not s.greet()["ok"], "never again")
	check(GameSession.from_dict(s.to_dict()).greeted, "which the save remembers")
	var page: DecisionOverlay = DecisionOverlay.new()
	port.add_child(page)
	await _wait(6)
	var said: Array = page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(said.has("What do you tell them?") and said.has("Day 1, in the plaza"), "it is headed by its question")
	port.queue_free()
	await _wait()
	var outcomes: Array[String] = []
	for choice: String in ["truth", "comfort", "work"]:
		var one: GameSession = GameSession.from_dict(before)
		one.greet()
		check(one.resolve_decision(choice)["ok"] and one.decision.is_empty(), "%s can be said" % choice)
		var h: HeroData = one.heroes[0]
		outcomes.append("%.1f %.1f %.1f" % [h.stress, h.composure, h.loyalty])
	check(outcomes[0] != outcomes[1] and outcomes[1] != outcomes[2] and outcomes[0] != outcomes[2], "and each leaves them different: %s" % str(outcomes))
	var late: GameSession = account(97, 3)
	check(not late.would_greet(), "an account with people in it already is not asked")


## A tip is said once for good, waits while Orders is open, and is not used up where it cannot be seen.
func _tips(g: Node) -> void:
	var s: GameSession = account(98, 4)
	var first: String = Onboarding.next_news(s)
	check(first == "", "an account lived in, and new to this device, gets no tour")
	s.floors_cleared = 1
	var smithy: String = Onboarding.next_news(s)
	check(smithy != "", "what has just opened is said")
	Onboarding._told.clear()                   # the app is closed and opened again
	var again: Array[String] = []
	while true:
		var next: String = Onboarding.next_news(s)
		if next == "":
			break
		again.append(next)
	check(not again.has(smithy), "what was said stays said")
	Onboarding._told.clear()
	check(Onboarding.next_news(s) == "", "and so does the rest")
	g.session = s
	var port: SubViewport = _port(SMALL[1])
	var hud: MasterCommandHUD = MasterCommandHUD.new()
	port.add_child(hud)
	await _wait()
	hud.say("Something worth hearing.")
	var left: float = hud._fairy_left
	hud.visible = false
	await _wait(8)
	check(is_equal_approx(hud._fairy_left, left), "a line nobody can see keeps its time")
	hud.visible = true
	await _wait(8)
	check(hud._fairy_left < left, "and runs once it is in view")
	check(hud._fairy_card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "it never takes a touch")
	port.queue_free()
	await _wait()


## Playing with no sound: the captions come by themselves, and every sound of a fight has words, or something seen, for it.
func _without_sound() -> void:
	var was: Array = [Sound.mute, Captions.on, float(Sound.levels["effects"])]
	Captions.on = false
	Sound.mute = false
	Sound.levels["effects"] = 0.8
	check(not Captions.wanted(), "with sound, and captions not asked for, there are none")
	Sound.mute = true
	check(Captions.wanted(), "muted, they come by themselves")
	Sound.mute = false
	Sound.levels["effects"] = 0.0
	check(Captions.wanted(), "and so with the effects turned right down")
	Sound.mute = was[0]
	Captions.on = was[1]
	Sound.levels["effects"] = was[2]
	var arm: RegEx = RegEx.create_from_string("^\t+(\"[a-z_0-9]+\"(?:, \"[a-z_0-9]+\")*):\\s*$")
	var sounding: Dictionary = {}              # event -> what its arm does
	var at: Array[String] = []
	var inside: bool = false
	var depth: int = 99
	for line: String in FileAccess.get_file_as_string("res://render/arena/ArenaView.gd").split("\n"):
		if line.begins_with("func "):
			inside = line.begins_with("func _react") or line.begins_with("func _on_step")
			at.clear()
			continue
		var m: RegExMatch = arm.search(line)
		var tabs: int = line.length() - line.lstrip("\t").length()
		if inside and m != null and tabs <= depth:
			depth = tabs
			at.assign(Array(m.get_string(1).replace("\"", "").split(", ")))
			for t: String in at:
				sounding[t] = ""
			continue
		for t: String in at:
			sounding[t] += line + "\n"
	var silent: Array[String] = []
	var heard: int = 0
	for t: String in sounding:
		var body: String = sounding[t]
		if not body.contains("Sound.play"):
			continue
		heard += 1
		if not Captions.WORDS.has(t) and not Captions.SEEN.has(t) and not body.contains("overlay.banner") and not body.contains("overlay.say"):
			silent.append(t)
	for t: String in Soundscape.FIGHT_SOUNDS:
		if not Captions.WORDS.has(t) and not sounding.get(t, "").contains("overlay.banner"):
			silent.append(t)
	check(heard > 30, "the fight's sounds were found (%d)" % heard)
	check(silent.is_empty(), "every one of them has words or something to see: %s" % str(silent))


## The interface is paper and wood: a button is a knock on wood, a page is a pencil on paper, and nothing is made by a machine.
func _paper_and_wood() -> void:
	var was: Array = [Sound.muted, Sound.mute]
	var port: SubViewport = _port(SMALL[1])
	var host: Node = Node.new()
	port.add_child(host)
	Sound.setup(host)
	Sound.muted = false
	Sound.mute = false
	Sound._last.clear()
	var b: Button = UiKit.button("Press")
	port.add_child(b)
	b.pressed.emit()
	check(Sound._last.has("tap") and not Sound._last.has("draw"), "a button knocks")
	for page: Control in [Sheet.new(), SidePanel.new()]:
		Sound._last.clear()
		port.add_child(page)
		page.call("setup", "Which page?")
		check(Sound._last.has("draw"), "and a page that opens is drawn")
	Sound.muted = was[0]
	Sound.mute = was[1]
	port.queue_free()
	await _wait()
	var made: Array[String] = []
	var folders: Array[String] = ["res://ui", "res://render", "res://core"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder + "/" + sub)
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd") and FileAccess.get_file_as_string(folder + "/" + file).contains("AudioStreamGenerator"):
				made.append(file)
	check(made.is_empty(), "no sound is synthesised: %s" % str(made))
