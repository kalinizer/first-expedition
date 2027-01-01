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
