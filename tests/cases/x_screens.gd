extends "res://tests/cases/node8_9_client.gd"
## Getting from one page to the next in the real client: by button, by a drag over a list, and by Android's back.


func title() -> String:
	return "Between screens: pages that open pages, lists under a finger, the flare button and Android's back"


func run() -> void:
	Sound.muted = true
	UiKit.motion = false
	var g: Node = _game()
	var old: String = g.slot
	g.slot = "user://suite_screens_%d.sav" % OS.get_process_id()
	IronmanSerializer.erase(g.slot)
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	await _wait()
	await _title_back(main)
	_press(main, "Begin")
	await _wait()
	for i: int in 4:
		g.summon("normal")
	calm(g.session)
	await _wait()
	await _living(main, g)
	await _pages(main, g)
	await _pins(main, g)
	await _back(main)
	await _back_on_top(main)
	await _sent_twice(main, g)
	await _waiting_on_you(main, g)
	await _wargame_over(main, g)
	await _fight(main, g)
	main.queue_free()
	await _wait()
	await _resumed(g)
	await _larger_text(g)
	await _cards(g)
	await _door(g)
	g.paused = false
	g.session = null
	IronmanSerializer.erase(g.slot)
	g.slot = old
	Sound.muted = false
	finished = true


func _wait(frames: int = 5) -> void:
	for i: int in frames:
		await suite.process_frame


func _lists(n: Node, out: Array[Button] = []) -> Array[Button]:
	for k: Node in n.get_children():
		if k is Button:
			var up: Node = k.get_parent()
			while up is Control and not up is ScrollContainer:
				up = up.get_parent()
			if up is ScrollContainer:
				out.append(k)
		_lists(k, out)
	return out


## The living, at the side of the base: touched with a finger, because something lying over a row would not stop a signal.
func _living(main: Node, g: Node) -> void:
	var window: Vector2i = main.get_window().size
	main.get_window().size = Vector2i(1280, 720)      # the bare test window is 64 across, and the list would lie outside it
	await _wait()
	var side: Roster = main.hud._roster
	var h: HeroData = g.session.heroes[2]
	h.stress = 99.0
	g.commit()
	await _wait()
	same(Roster.order(g.session.heroes)[0].hero_id, h.hero_id, "whoever is worst off stands first among the living")
	var first: Button = _lists(side)[0]
	for down: bool in [true, false]:
		var t: InputEventMouseButton = InputEventMouseButton.new()
		t.button_index = MOUSE_BUTTON_LEFT
		t.pressed = down
		t.position = first.get_global_rect().get_center() * main.get_window().content_scale_factor
		t.global_position = t.position
		main.get_viewport().push_input(t, false)
		await _wait(2)
	same(main.dossier.hero_id, h.hero_id, "and a finger on them opens their page")
	check(not side.visible, "the list steps aside for it")
	main.dossier.dismiss()
	h.stress = 20.0
	await _wait(30)
	g.session.memorial.record_death(g.session.heroes[3], "Ashfall", 1, "a goblin", 1)
	g.commit()
	await _wait()
	check(_press(side, "1 in the ground"), "the dead are counted under the living")
	await _wait()
	check(main.screen is ArchiveOverlay and not main.screen.find_children("*", "LostPage", true, false).is_empty(), "and lead to the page for the dead")
	main.screen.close()
	g.session.memorial.fallen.clear()
	main.get_window().size = window
	g.commit()
	await _wait()


func _pages(main: Node, g: Node) -> void:
	main.open_screen("people")
	await _wait()
	var cards: Array[Button] = _lists(main.screen)
	check(cards.size() >= g.session.heroes.size() and cards.all(func(b: Button) -> bool: return b.mouse_filter == Control.MOUSE_FILTER_PASS),
		"a drag that starts on a person still scrolls the list")
	cards[0].pressed.emit()
	await _wait()
	check(main.screen is RosterOverlay and main.dossier.hero_id != "", "touching a person in the list opens their page beside it")
	var before: String = main.dossier.hero_id
	_lists(main.screen)[1].pressed.emit()
	await _wait()
	check(main.dossier.hero_id != before and main.dossier.hero_id != "", "and the next one takes one press")
	main._on_dossier_action("gift", main.dossier.hero_id)
	await _wait(30)
	check(main.screen is GiftOverlay and main.dossier.hero_id == "", "what needs the room takes the list away first")
	main.screen.close()
	await _wait()
	main.open_place("barracks")
	await _wait()
	check(main.screen is RosterOverlay, "the Barracks lead to the people")
	main.screen.close()
	await _wait()
	main.open_screen("people")
	await _wait()
	main.screen.summon_requested.emit()
	main.screen.close()
	await _wait()
	check(main.screen is SummonOverlay, "Summon someone leads from the list to the plaza")
	main.screen.close()
	await _wait()
	g.session.citadel.levels["quarters"] = 1
	main.open_screen("build")
	await _wait()
	main.screen.room_requested.emit("quarters")
	main.screen.close()
	await _wait()
	check(main.screen != null and not main.screen is BuildOverlay, "a building's own room opens from the building list")
	main.screen.close()
	await _wait()


## Every pin of a ward can be read and touched: none lies on another one, on the frame, or off the screen.
func _pins(main: Node, g: Node) -> void:
	var window: Vector2i = main.get_window().size
	var cleared: int = g.session.floors_cleared
	g.session.floors_cleared = 3
	g.commit()
	for at: Vector2i in [Vector2i(1280, 720), Vector2i(740, 360)]:
		main.get_window().size = at
		for ward: int in [1, 2]:
			main.show_ward(ward)
			main.camera.snap()
			for i: int in 240:
				await suite.process_frame
				if i > 12 and main.hud.pins._solved:
					break
			var id: String = "ward%d" % (ward + 1)
			check(main.hud.pins._pins.has(id) and main.hud.pins._pins[id]["button"].visible, "ruined ward %d at %dx%d: a pin says it can be won back" % [ward, at.x, at.y])
	var ruined: Dictionary = g.session.citadel.wards.duplicate(true)
	g.session.citadel.wards.clear()              # everything open, as in an older account
	g.commit()
	main.show_ward(0)
	main.camera.snap()
	for i: int in 40:
		await suite.process_frame
	main.hud.pins._pins["yard"]["placed"] = false      # as if it had come into view just after the spots were given out
	main.hud.pins._solved = true
	main.hud.pins._seen_shift += 0.001
	for i: int in 6:
		await suite.process_frame
	check(main.hud.pins._pins["yard"]["button"].visible, "a place that comes into view late gets its pin all the same")
	# a card is drawn on whole pixels. If the solver tried a spot between two, it can end up touching what it had just cleared
	main.hud.pins.unsettle()
	for i: int in 4:
		await suite.process_frame
	var elsewhere: Array[String] = []
	for id: String in main.hud.pins._pins:
		var p: Dictionary = main.hud.pins._pins[id]
		if p["placed"] and not (p["to"] + p["off"] as Vector2).is_equal_approx((p["button"] as Button).position):
			elsewhere.append("%s tried %s, drawn %s" % [id, p["to"] + p["off"], (p["button"] as Button).position])
	check(elsewhere.is_empty(), "every pin is drawn exactly where it was found to have room", str(elsewhere.slice(0, 3)))
	for at: Vector2i in [Vector2i(1280, 720), Vector2i(740, 360)]:
		main.get_window().size = at
		for ward: int in 3:
			main.show_ward(ward)
			main.camera.snap()
			main.hud._fairy_left = 0.01
			g.commit()
			for i: int in 240:                     # the camera glides to rest, and the pins wait for it
				await suite.process_frame
				if i > 12 and main.hud.pins._solved:
					break
			var hud: Node = main.hud
			var shown: Array[String] = []
			var bad: Array[String] = []
			var around: Array[Rect2] = [hud._roster.get_global_rect(), hud._map.get_global_rect(), hud._tower.get_global_rect(), hud._dawn.get_global_rect(), hud._orb.get_global_rect()]
			for id: String in hud.pins._pins:
				var b: Button = hud.pins._pins[id]["button"]
				if not b.visible:
					continue
				var r: Rect2 = b.get_global_rect()
				if not hud.get_global_rect().encloses(r) or around.any(func(o: Rect2) -> bool: return o.intersects(r)) or r.size.y < 48.0:
					bad.append("%s %s with %s" % [id, r, around.filter(func(o: Rect2) -> bool: return o.intersects(r))])
				around.append(r)
				shown.append(id)
			var want: Array = ["plaza", "memorial", "yard", "barracks", "mess", "synthesis", "smithy", "promotion"].filter(func(id: String) -> bool:
				return is_equal_approx(ThreeTerraceCitadel.PADS[id]["at"].y, ThreeTerraceCitadel.FLOOR[ward]))
			check(bad.is_empty() and want.all(func(id: String) -> bool: return shown.has(id)), "ward %d at %dx%d: every pin has a spot of its own" % [ward, at.x, at.y], "shown %s, in the way %s; yard %s, solved %s still %d, camera %s goal %s far %s goal %s shift %s goal %s, room %s" % [shown, bad, hud.pins._pins.get("yard"), hud.pins._solved, hud.pins._still, main.camera.focus, main.camera.goal_focus, main.camera.distance, main.camera.goal_distance, main.camera.h_offset, main.camera.side_shift, hud.pins.room])
	g.session.floors_cleared = cleared
	g.session.citadel.wards = ruined
	main.show_ward(0)
	main.camera.snap()
	main.get_window().size = window
	g.commit()
	await _wait()


func _back(main: Node) -> void:
	main.open_screen("archive")
	await _wait()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen == null and not ProjectSettings.get_setting("application/config/quit_on_go_back"), "Back closes the page in front and not the game")
	main._open_forge()
	await _wait()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen == null or not is_instance_valid(main.screen), "Back closes the Forge too")


## Closed during a fight and opened again: Continue goes back into the fight, and only the fight.
func _resumed(g: Node) -> void:
	g.new_account(4, "Standard")
	for i: int in 5:
		g.summon("normal")
	calm(g.session)
	g.start_expedition(1, ids(g.session), g.session.heroes[0].hero_id)
	g.session = null
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	await _wait()
	_press(main, "Continue")
	await _wait()
	check(main.arena != null and main.citadel == null and main.crowd == null, "a fight taken up again does not have the settlement standing in it")
	# A blow that lands holds its striker still for a moment, and somebody who has not been hit yet can strike first
	var uid: int = main.arena.sim.units[0].uid
	main.arena._shove.erase(uid)
	main.arena._hang[uid] = 0.5
	await _wait(3)
	main.queue_free()
	await _wait()


## With a choice unmade, the way back to it is not under the list of the living, and the door's note fits.
func _waiting_on_you(main: Node, g: Node) -> void:
	var window: Vector2i = main.get_window().size
	main.get_window().size = Vector2i(1280, 720)
	g.session.decision = {"id": "x", "subject": "", "friend": "", "values": {}, "title": "t", "text": "t"}
	EventBus.state_changed.emit()
	await _wait(30)
	var hud: Node = main.hud
	check(hud._decide.is_visible_in_tree() and not hud._roster.get_global_rect().intersects(hud._decide.get_global_rect()), "'They are waiting' is not under the list of the living",
		"%s and %s" % [hud._decide.get_global_rect(), hud._roster.get_global_rect()])
	check(hud._tower_note.get_global_rect().end.x <= hud._tower.get_global_rect().end.x, "why the door is shut fits on the button", "%s in %s" % [hud._tower_note.get_global_rect(), hud._tower.get_global_rect()])
	g.session.decision = {}
	EventBus.state_changed.emit()
	main.get_window().size = window
	await _wait()


## A practice fight ends on a page with one way out, and that way leads back to a base with its buttons.
func _wargame_over(main: Node, g: Node) -> void:
	g.session.citadel.levels["tactics"] = 1
	calm(g.session)
	var r: Dictionary = g.start_mock(1, ids(g.session), g.session.heroes[0].hero_id)
	check(r["ok"], "a practice fight starts", r["reason"])
	if not r["ok"]:
		return
	main._leave_base()
	main._enter_tower()
	await _wait()
	while g.session.raid.outcome == "":
		g.session.raid.tick()
	main._leave_tower()
	await _wait(10)
	_press(main, "Back to the base")
	await _wait(10)
	check(main.screen == null and main.hud.visible, "leaving the practice result brings the base's buttons back")


## Back closes what is on top: a setting over the title, the war table over the doors.
func _title_back(main: Node) -> void:
	main.screen.add_child(SettingsOverlay.new())
	await _wait()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen.get_children().filter(func(c: Node) -> bool: return c is SettingsOverlay).is_empty(), "Back closes Settings over the title and not the game")


func _back_on_top(main: Node) -> void:
	main.open_screen("expedition")
	await _wait()
	main.screen._open_tactics()
	await _wait()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen is ExpeditionOverlay and main.screen.get_children().filter(func(c: Node) -> bool: return c is TacticsOverlay).is_empty(), "Back closes the war table and keeps the squad")
	if main.screen != null:
		main.screen.close()
	await _wait()


## The button that sends somebody away stays under the finger while the panel slides out.
func _sent_twice(main: Node, g: Node) -> void:
	g.summon("normal")
	var id: String = g.session.heroes[-1].hero_id
	var before: int = g.session.heroes.size()
	main._on_dossier_action("dismiss", id)
	main._on_dossier_action("dismiss", id)
	await _wait()
	check(g.session.heroes.size() == before - 1, "sending somebody away twice sends one person, once")


func _fight(main: Node, g: Node) -> void:
	main.open_screen("expedition")
	await _wait()
	_press(main, "Open the door")
	await _wait()
	var sim: CombatSimulator = main.arena.sim
	sim.ctl.ce = 100.0
	var spent: float = sim.ctl.ce
	check(_press(main, "Flare 40") and sim.ctl.ce <= spent - 39.0, "one press on Flare drops it", "%.0f left" % sim.ctl.ce)
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(g.paused, "Back pauses a fight")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not g.paused, "and Back again resumes it")
	var home: Vector2 = main.root_control.position
	main.root_control.position = Vector2(40, 0)
	await _wait(2)
	check(main.swipe.global_position.is_equal_approx(Vector2.ZERO) and main.swipe.size.is_equal_approx(main.swipe.get_viewport_rect().size),
		"what is drawn over the fight covers the whole screen beside a camera notch", str(main.swipe.global_position))
	main.root_control.position = home
	var hud: CombatHUD = main.combat_hud
	sim.ctl.ce = 0.0
	await _wait(2)
	check(hud._evac.text == "Evacuate" and not hud._evac.disabled, "with nothing left for orders the way home is still open", hud._evac.text)
	hud._evac.pressed.emit()
	hud._evac.pressed.emit()
	await _wait(2)
	check(sim.ctl.evac_called and hud._evac.disabled and hud._evac.text == "Door open", "and two presses open the door, once", hud._evac.text)


## Larger text: it grows what is on screen, it is remembered, and no page gets a new cut-off or overlapping word from it.
func _larger_text(g: Node) -> void:
	var path: String = Sound.settings_path
	Sound.settings_path = "user://suite_text_%d.cfg" % OS.get_process_id()
	UiKit.watch(suite)
	var theme: Theme = UiKit.theme()
	var l: Label = UiKit.label("Word", 13)
	suite.root.add_child(l)
	var raw: Label = Label.new()
	raw.add_theme_font_size_override("font_size", 20)
	suite.root.add_child(raw)
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await _wait()
	check(_press(settings, "On") or _press(settings, "Off"), "Settings has switches")
	UiKit.motion = false
	Sound.set_mute(false)
	var row: Array[Node] = settings.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return (n as Label).text == "Larger text")
	same(row.size(), 1, "Settings offers larger text")
	(row[0].get_parent().get_child(1) as Button).pressed.emit()
	same([l.get_theme_font_size("font_size"), raw.get_theme_font_size("font_size"), theme.default_font_size], [16, 23, 19], "turning it on grows words already on screen")
	UiKit.large = false
	SettingsOverlay.load_client()
	check(UiKit.large, "and the choice is kept with the other settings")
	UiKit.set_large(false)
	same([l.get_theme_font_size("font_size"), raw.get_theme_font_size("font_size"), theme.default_font_size], [13, 20, 16], "turning it off gives the old sizes back")
	for n: Node in [l, raw, settings]:
		n.queue_free()
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = path
	UiKit.motion = false

	var pages: Array[Array] = [
		["settings", func() -> Control: return SettingsOverlay.new()],
		["title", func() -> Control: return TitleScreen.new()],
		["base HUD", func() -> Control: return (load("res://ui/hud/MasterCommandHUD.tscn") as PackedScene).instantiate()],
		["dossier", func() -> Control: return (load("res://ui/dossier/HeroDossierPanel.tscn") as PackedScene).instantiate()],
		["people", func() -> Control: return RosterOverlay.new()],
		["summon", func() -> Control: return SummonOverlay.new()],
		["build", func() -> Control: return BuildOverlay.new()],
		["forge", func() -> Control: return ForgeOverlay.new()],
		["synthesis", func() -> Control: return _synthesis_picked()],
		["promotion", func() -> Control: return PromotionOverlay.new()],
		["archive", func() -> Control: return ArchiveOverlay.new()],
		["expedition", func() -> Control: return ExpeditionOverlay.new()],
		["quarters", func() -> Control: return QuartersOverlay.new()],
		["house", func() -> Control: return HouseOverlay.new()],
		["house rules", func() -> Control: return _house_rules()],
		["altar", func() -> Control: return AltarOverlay.new()],
		["workshop", func() -> Control: return WorkshopOverlay.new()],
		["gifts", func() -> Control: return GiftOverlay.new()],
		["spar", func() -> Control: return SparOverlay.new()],
		["debrief", func() -> Control: return DebriefOverlay.make(_report(g.session, 4, 1))],
		["page for the dead", func() -> Control: return FarewellPage.make(_report(g.session, 4, 1)["dead"])],
		["map of the Tower", func() -> Control: return FloorMap.make(1)],
		["door", func() -> Control: return DoorScreen.make(g.session.heroes[0], 3, "The Chieftain's Pit")],
		["face", func() -> Control: return FaceDesigner.make(g.session.heroes[0].hero_id)],
		["wardrobe", func() -> Control: return Wardrobe.make(g.session.heroes[0].hero_id)],
		["bloodline", func() -> Control: return BloodlineOverlay.new()],
	]
	g.autosave = false
	g.paused = true
	for at: Vector2i in [Vector2i(747, 420), Vector2i(740, 360)]:      # what 1280x720 and the smallest layout come to
		for page: Array in pages:
			g.session = _busy()
			UiKit.set_large(false)
			var before: Array[String] = await _words(page[1], at)
			UiKit.set_large(true)
			var after: Array[String] = await _words(page[1], at)
			var had: Array = before.map(func(t: String) -> String: return t.get_slice(" (", 0))
			var new: Array = after.filter(func(t: String) -> bool: return not had.has(t.get_slice(" (", 0)))
			check(new.is_empty(), "larger text, %s at %dx%d: nothing newly cut off or overlapping" % [page[0], at.x, at.y], "; ".join(new.slice(0, 8)))
	UiKit.set_large(false)
	g.session = null
	g.paused = false
	g.autosave = true


## The cards, with the longest words that can stand on them: nothing may be trimmed or covered at either size of text,
## which the comparison above would let through where it was already so with small text. A card left on its own stays a card.
func _cards(g: Node) -> void:
	var s: GameSession = _busy()
	for i: int in [0, 1, 2]:
		s.heroes[i].hero_name = ["Gwenanmhe Mac Arcarrow", "Gudlaustein Brynlauvald", "Brynlauvald Mac Arcarrow"][i]
		s.heroes[i].weapon["kind"] = "sword"
	calm(s)
	g.session = s
	g.autosave = false
	g.paused = true
	var five: Dictionary = _report(s, 4, 1)
	var alone: Dictionary = _report(s, 0, 1)
	var solo: Dictionary = _report(s, 1, 0)
	var pages: Array[Array] = [
		["expedition", func() -> Control:
			ExpeditionOverlay._last = {"root": s.root, "floor": 1, "squad": ids(s), "leader": s.heroes[0].hero_id, "plan": {}}
			return ExpeditionOverlay.new()],
		["synthesis", func() -> Control: return _synthesis_picked()],
		["debrief of five", func() -> Control: return DebriefOverlay.make(five)],
		["debrief with a way on", func() -> Control:
			var on: Dictionary = five.duplicate(true)
			on.merge({"onward": true, "outcome": "clear", "floor": 2}, true)
			s.report = on
			s.trip = {"floor": 2, "count": 1, "leader": s.heroes[0].hero_id, "squad": ids(s).slice(0, 5), "body": {},
				"asks": {"id": s.heroes[0].hero_id, "line": str(Trip.table()["says"]["hurt"][0]).format({"name": "Gwenanmhe"})}}
			return DebriefOverlay.make(on)],
		["debrief of one dead", func() -> Control: return DebriefOverlay.make(alone)],
		["debrief of one survivor", func() -> Control: return DebriefOverlay.make(solo)],
		["dossier", func() -> Control: return (load("res://ui/dossier/HeroDossierPanel.tscn") as PackedScene).instantiate()],
		["forge", func() -> Control: return ForgeOverlay.new()],
		["title", func() -> Control: return TitleScreen.new()],
	]
	for at: Vector2i in [Vector2i(747, 420), Vector2i(740, 360)]:
		for large: bool in [false, true]:
			UiKit.set_large(large)
			for page: Array in pages:
				var wide: Array[String] = []
				var bad: Array = (await _words(page[1], at, func(p: Control) -> void:
					for n: Node in p.find_children("*", "Control", true, false):
						if n is HeroPlate and (n as HeroPlate)._wide() and str(page[0]).begins_with("debrief"):
							wide.append(str((n as Control).size)))).filter(func(t: String) -> bool:
					# The lines on a card are set tighter than their boxes on purpose (_larger_text still looks for new overlaps),
					# and the explanation under the doors ends in dots on purpose
					return not t.begins_with("overlap: ") and not t.begins_with("trimmed: Gwenanmhe. "))
				var where: String = "%s at %dx%d%s" % [page[0], at.x, at.y, ", larger text" if large else ""]
				check(bad.is_empty(), "%s: every name and line on it can be read" % where, "; ".join(bad.slice(0, 8)))
				if str(page[0]).begins_with("debrief"):
					check(wide.is_empty(), "%s: no card is stretched into a banner" % where, ", ".join(wide))
	ExpeditionOverlay._last = {}
	UiKit.set_large(false)
	g.session = null
	g.paused = false
	g.autosave = true


## The doors, with a squad that has plenty to say: what they carry can all be read, and the words on a card
## stay below the mouth. 747x420 is what 1280x720 and 640x360 come to.
func _door(g: Node) -> void:
	var s: GameSession = _busy()
	calm(s)
	var squad: Array[String] = []
	squad.assign(ids(s).slice(0, 5))
	for id: String in squad:
		s.hero(id).persistent_injuries.clear()           # or the doors pick another squad
		s.hero(id).fatigue = 80.0
		s.hero(id).stress = 75.0
		s.mourning[id] = 200
		s.grief_for[id] = {"name": "Gudlaustein", "id": "x", "kind": "dead", "weight": 1.0}
	s.hero(squad[0]).equipped_weapon_durability = 10.0
	s.citadel.levels["tactics"] = 1
	g.session = s
	g.autosave = false
	g.paused = true
	for large: bool in [false, true]:
		UiKit.set_large(large)
		var where: String = "the doors%s" % [", larger text" if large else ""]
		ExpeditionOverlay._last = {"root": s.root, "floor": 1, "squad": squad, "leader": squad[0], "plan": {}}
		var port: SubViewport = SubViewport.new()
		port.size = Vector2i(747, 420)
		suite.root.add_child(port)
		var host: Control = Control.new()
		host.theme = UiKit.theme()
		port.add_child(host)
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var page: ExpeditionOverlay = ExpeditionOverlay.new()
		host.add_child(page)
		await _wait(8)
		same(page._squad, squad, "%s: the squad asked for is at them" % where)
		var carried: Array[String] = []
		for id: String in squad:
			carried.append_array(s.reasons(id, squad, 1, squad[0]))
		carried.append_array(s.squad_advice(1, squad))
		check(carried.size() >= 7, "%s: the squad has plenty to say" % where, str(carried.size()))
		check(_cut(page).is_empty(), "%s: no line is cut short" % where, "; ".join(_cut(page)))
		var covered: Array[String] = []
		var cards: int = 0
		for n: Node in page.find_children("*", "Control", true, false):
			var plate: HeroPlate = n as HeroPlate
			if plate == null or plate.plain or plate._words == null:
				continue
			cards += 1
			var mouth: float = plate.mouth()             # 110 picture pixels from between the eyes to under the lower lip, see FaceSketch._mouth()
			var words_at: float = plate._words.get_global_rect().position.y - plate.global_position.y
			if words_at < mouth:
				covered.append("%s: words at %d, mouth at %d" % [plate.hero.given_name(), words_at, mouth])
		check(cards == 5 and covered.is_empty(), "%s: eyes and mouth are above the words on every card" % where, "; ".join(covered))
		var more: Button = page.find_child("ReadAll", true, false) as Button
		if more != null:
			more.pressed.emit()
			await _wait(30)
		var shown: String = ""
		for n: Node in page.find_children("*", "Label", true, false):
			if (n as Label).is_visible_in_tree():
				shown += (n as Label).text + "\n"
		var missing: Array = carried.filter(func(t: String) -> bool: return not shown.contains(t))
		check(missing.is_empty() and _cut(page).is_empty(), "%s: everything the squad carries and every warning can be read" % where, "; ".join(missing.slice(0, 4)))
		port.queue_free()
		await suite.process_frame
	ExpeditionOverlay._last = {}
	UiKit.set_large(false)
	g.session = null
	g.paused = false
	g.autosave = true


## Wrapped lines that do not all show.
func _cut(page: Control) -> Array[String]:
	var out: Array[String] = []
	for n: Node in page.find_children("*", "Label", true, false):
		var l: Label = n as Label
		if l.is_visible_in_tree() and l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.get_line_count() > l.get_visible_line_count():
			out.append(l.text)
	return out


func _report(s: GameSession, rows: int, dead: int) -> Dictionary:
	var r: Dictionary = {"floor": 1, "floor_name": "The Mud Road", "outcome": "wipe" if rows == 0 else "clear", "seconds": 61.0,
		"timeline": [], "dead": [], "relics": [], "gains": {"gold": 1200}, "rows": []}
	for i: int in rows:
		var h: HeroData = s.heroes[i]
		r["rows"].append({"id": h.hero_id, "name": h.given_name(), "levels": 1, "kills": 12, "injury": "maimed_arm", "stress_from": 100, "stress_to": 90, "damage": 1234})
	for i: int in dead:
		var h: HeroData = s.heroes[rows + i]
		r["dead"].append({"id": h.hero_id, "name": h.given_name(), "visual": h.visual, "star": h.star_rank, "killer": "Killed by Goblin Shaman, Floor 1"})
	return r


## Every word on a page that is off the screen, trimmed, outside its button or lying over another word.
func _words(make: Callable, at: Vector2i, look: Callable = Callable()) -> Array[String]:
	var port: SubViewport = SubViewport.new()
	port.size = at
	suite.root.add_child(port)
	var host: Control = Control.new()
	host.theme = UiKit.theme()
	port.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page: Control = make.call()
	host.add_child(page)
	if page is HeroDossierPanel:
		(page as HeroDossierPanel).show_hero(_game().session.heroes[0].hero_id)
		(page as HeroDossierPanel)._slide = 0.0
	await _wait(8)
	if look.is_valid():
		look.call(page)
	var out: Array[String] = []
	var shown: Array[Array] = []          # text, the part of it that can be seen
	for n: Node in page.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if not (c is Label or c is Button) or not c.is_visible_in_tree() or str(c.get("text")) == "":
			continue
		var text: String = str(c.get("text"))
		var r: Rect2 = c.get_global_rect()
		var seen: Rect2 = r
		var scrolls: bool = false
		var up: Node = c.get_parent()
		while up != host:
			if up is ScrollContainer:
				scrolls = true
				seen = seen.intersection((up as Control).get_global_rect())
			if up is Button and c is Label and not (up as Control).get_global_rect().grow(1.0).encloses(r):
				out.append("spills out of its button: " + text)
			up = up.get_parent()
		if r.position.x < -0.5 or r.end.x > at.x + 0.5 or (not scrolls and (r.position.y < -0.5 or r.end.y > at.y + 0.5)):
			out.append("off the screen: " + text)
		if c is Label and (c as Label).text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING and (c as Label).autowrap_mode == TextServer.AUTOWRAP_OFF:
			if c.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x > r.size.x + 0.5:
				out.append("trimmed: %s (%d in %d)" % [text, c.get_theme_font_size("font_size"), roundi(r.size.x)])
		if c is Label and seen.has_area():
			shown.append([text, seen])
	for i: int in shown.size():
		for j: int in range(i + 1, shown.size()):
			var both: Rect2 = (shown[i][1] as Rect2).intersection(shown[j][1])
			if both.size.x > 2.0 and both.size.y > 4.0:
				out.append("overlap: %s / %s" % [shown[i][0], shown[j][0]])
	port.queue_free()
	await suite.process_frame
	return out


func _house_rules() -> Control:
	var o: HouseOverlay = HouseOverlay.new()
	o.rules = true
	return o
