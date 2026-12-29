extends "res://tests/cases/node8_9_client.gd"
## The page for the whole run: what it says from the save, what it leaves out, and the way in and out of it.


func title() -> String:
	return "Chronicle: the living, the dead, the forgotten, old saves, and Android's back"


func run() -> void:
	Sound.muted = true
	UiKit.motion = false
	var g: Node = _game()
	var old: String = g.slot
	g.slot = "user://suite_chronicle_%d.sav" % OS.get_process_id()
	IronmanSerializer.erase(g.slot)
	g.autosave = false
	g.paused = true
	await _nobody_died(g)
	await _the_dead(g)
	await _old_save(g)
	await _way_in(g)
	g.autosave = true
	g.paused = false
	g.session = null
	IronmanSerializer.erase(g.slot)
	g.slot = old
	Sound.muted = false
	finished = true


func _wait(frames: int = 5) -> void:
	for i: int in frames:
		await suite.process_frame


## Every word on the page, top to bottom.
func _read(g: Node, s: GameSession) -> String:
	g.session = s
	var page: ChroniclePage = ChroniclePage.open_on(suite.root)
	await _wait()
	var out: Array[String] = []
	for l: Node in page.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	page.close()
	await _wait()
	check(not is_instance_valid(page), "closing the page frees it")
	return "\n".join(out)


func _kill(s: GameSession, h: HeroData, saw: Array, words: String) -> void:
	s.memorial.record_death(h, "Ashfall", s.clock.day(), "Killed by a goblin, Floor 1", 1,
		{"how": "A goblin, 40 seconds in.", "last_words": words, "unfinished": "The song still has no last verse."})
	Witness.death(s, h.hero_id, h.given_name(), "Goblin Raider", 1, words, saw)
	s.heroes.erase(h)


func _nobody_died(g: Node) -> void:
	var s: GameSession = account(9001, 5)
	var text: String = await _read(g, s)
	check(text.contains("Nobody has died."), "a run without a death says so")
	check(text.contains("5 people came through the door.") and s.heroes.all(func(h: HeroData) -> bool: return text.contains(h.hero_name)), "and names everyone who is here")
	check(not text.contains("Gone"), "with nobody missing there is no list of the missing")


func _the_dead(g: Node) -> void:
	var s: GameSession = account(9001, 6)
	var dead: HeroData = s.heroes[0]
	_kill(s, dead, ids(s).slice(1, 4), "Is everyone out?")
	var sent: HeroData = s.heroes[0]
	s.send_away(sent, "Vell", "Synthesis Grinder")
	var dismissed: HeroData = s.heroes[0]
	s.dismiss(dismissed.hero_id)
	var text: String = await _read(g, s)
	check(text.contains(dead.hero_name) and text.contains("Is everyone out?") and text.contains("A goblin, 40 seconds in."), "the dead have their name, how, and last words")
	check(text.contains("The song still has no last verse."), "and what they left unfinished")
	check(text.contains("%s went to the lobby of Vell" % sent.hero_name), "somebody sent to another lobby is not counted dead")
	check(text.contains("One more is not here.") and not text.contains(dismissed.hero_name), "somebody put out of the gate left no record, and the page says only that")
	for h: HeroData in s.heroes.duplicate():
		s.heroes.erase(h)
	text = await _read(g, s)
	check(text.contains(dead.hero_name) and not text.contains("Is everyone out?") and not text.contains("A goblin") and not text.contains("verse"),
		"the dead whom nobody alive remembers keep only their name", text)


func _old_save(g: Node) -> void:
	var s: GameSession = account(9001, 3)
	s.memorial.fallen.append({"id": "old", "name": "Old Row", "cause": "synthesised into Ada Wren"})
	s.memorial.fallen.append({})
	s.sent_away.append({})
	s.cursors.clear()
	for h: HeroData in s.heroes:
		h.arrived_day = 0
	var text: String = await _read(g, s)
	check(text.contains("Old Row") and text.contains("Synthesised into Ada Wren.") and text.contains("Someone"), "rows with missing fields still make a page")
	check(not text.containsn("day 0"), "and nothing is made up for them")


func _way_in(g: Node) -> void:
	g.session = null
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	await _wait()
	g.new_account(9001, "Standard")
	for i: int in 4:
		g.summon("normal")
	main.screen.started.emit()
	await _wait()
	g.session.floors_cleared = 2
	main.open_screen("archive")
	await _wait()
	check(_entry(main) == null, "before Floor 3 the Archive has no chronicle")
	main.screen.close()
	await _wait()
	g.session.floors_cleared = 3
	main.open_screen("archive")
	await _wait()
	check(_entry(main) != null, "after Floor 3 it does")
	_entry(main).pressed.emit()
	await _wait()
	check(main.screen.find_children("*", "ChroniclePage", true, false).size() == 1, "and it opens")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen is ArchiveOverlay and main.screen.find_children("*", "ChroniclePage", true, false).is_empty(), "Back closes the chronicle and leaves the Archive")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen == null, "and Back again closes the Archive")
	_kill(g.session, g.session.heroes[0], ids(g.session).slice(1, 3), "Shut the door.")
	main.open_screen("archive")
	await _wait()
	main.screen._open_lost(0)
	await _wait()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.screen is ArchiveOverlay and main.screen.find_children("*", "LostPage", true, false).is_empty(), "Back on a dead person's page leaves the Archive open")
	main.screen.close()
	await _wait()
	ChroniclePage.open_on(main.root_control)
	await _wait()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	check(main.find_children("*", "ChroniclePage", true, false).is_empty(), "Back closes it when something else opened it")
	await _after_the_last_floor(main, g)
	main.queue_free()
	await _wait()


## Going home from the first Floor 3 clear opens it, over whatever the debrief leads to. A later clear does not.
func _after_the_last_floor(main: Node, g: Node) -> void:
	for first: bool in [true, false]:
		g.session.report = {"floor": 3, "floor_name": "The Chieftain's Pit", "outcome": "clear", "first_clear": first, "seconds": 60.0,
			"timeline": [], "dead": [], "survivors": [], "injured": {}, "relics": [], "gains": {}, "rows": []}
		main._show_debrief()
		await _wait()
		for b: Node in main.screen.find_children("*", "Button", true, false):
			if (b as Button).text == "Go home":
				(b as Button).pressed.emit()
				break
		await _wait(20)
		var open: Array[Node] = main.find_children("*", "ChroniclePage", true, false)
		check(open.size() == int(first), "the first Floor 3 clear opens the chronicle" if first else "a later clear does not", str(open.size()))
		for c: Node in open:
			(c as ChroniclePage).close()
		await _wait()


func _entry(main: Node) -> Button:
	for b: Node in main.screen.find_children("*", "Button", true, false):
		if (b as Button).text == "The chronicle":
			return b
	return null
