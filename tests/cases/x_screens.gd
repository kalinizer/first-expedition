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
	_press(main, "Register")
	await _wait()
	for i: int in 4:
		g.summon("normal")
	calm(g.session)
	await _wait()
	await _living(main, g)
	await _pages(main, g)
	await _back(main)
	await _back_on_top(main)
	await _sent_twice(main, g)
	await _waiting_on_you(main, g)
	await _wargame_over(main, g)
	await _fight(main, g)
	main.queue_free()
	await _wait()
	await _resumed(g)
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
	check(main.screen == null and main.dossier.hero_id != "", "touching a person in the list opens their page")
	main.dossier.dismiss()
	await _wait(30)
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


func _back(main: Node) -> void:
	main.open_screen("archive")
	await _wait()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen == null and not ProjectSettings.get_setting("application/config/quit_on_go_back"), "Back closes the page in front and not the game")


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
