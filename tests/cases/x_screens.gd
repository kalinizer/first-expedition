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
	_press(main, "Register")
	await _wait()
	for i: int in 4:
		g.summon("normal")
	calm(g.session)
	await _wait()
	await _pages(main, g)
	await _back(main)
	await _fight(main, g)
	main.queue_free()
	await _wait()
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
