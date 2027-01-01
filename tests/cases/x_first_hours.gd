extends "res://tests/cases/TestCase.gd"
## In the first hours nothing late is shown, and an account from before sees what it saw.


func title() -> String:
	return "The first hours show nothing late"


func run() -> void:
	var g: Node = suite.root.get_node("GameState")
	var was: GameSession = g.session
	_gates()
	_old_accounts()
	_dawn_lines()
	await _screens(g)
	g.session = was
	finished = true


## Somebody who has been up once and cleared the first floor.
func _new(floors: int = 1) -> GameSession:
	var s: GameSession = account(9100)
	calm(s)
	s.floors_cleared = floors
	s.decision = {}
	return s


func _gates() -> void:
	var s: GameSession = _new(0)
	s.renown = 5                                        # been up, and came home with nothing
	for id: String in ["atlas", "codex", "market", "house", "towers", "ward2", "ward3", "ranking"]:
		check(not Onboarding.revealed(s, id), "nothing cleared: no %s" % id)
	s.floors_cleared = 1
	check(Onboarding.revealed(s, "codex") and not Onboarding.revealed(s, "atlas") and not Onboarding.revealed(s, "ward2"), "after Floor 1: the codex, and no world yet")
	s.floors_cleared = 2
	check(Onboarding.revealed(s, "ward2") and not Onboarding.revealed(s, "market"), "after Floor 2: the broken stairs, with the digging")
	s.floors_cleared = 3
	check(Onboarding.revealed(s, "market") and Onboarding.revealed(s, "house") and Onboarding.revealed(s, "towers") and not Onboarding.revealed(s, "ranking"), "after Floor 3: market, officers, other Towers")
	s.floors_cleared = RivalMasters.BOARD_FROM
	check(Onboarding.revealed(s, "ranking"), "and the board after Floor 10, as before")
	s.floors_cleared = Onboarding.WORLD_FROM
	check(Onboarding.revealed(s, "atlas"), "and the world")
	var had: GameSession = _new(0)                      # whoever has something there already keeps the way to it
	had.codex.append({"id": Tables.table("codex")["tablets"].values()[0], "day": 1})
	had.citadel.officers["second"] = {"id": had.heroes[0].hero_id, "last": 0}
	had.market = {"shops": {"x": {}}}
	check(Onboarding.revealed(had, "codex") and Onboarding.revealed(had, "house") and Onboarding.revealed(had, "market"), "a page, an officer or a shop opens its own door")


## A save from before the gates has no word of them in it.
func _old_accounts() -> void:
	var saved: Dictionary = _new(1).to_dict()
	same(saved["gentle_start"], true, "a new account is saved as one")
	saved.erase("gentle_start")
	var s: GameSession = GameSession.from_dict(saved)
	for id: String in ["atlas", "codex", "market", "house", "towers", "ward2", "ward3"]:
		check(Onboarding.revealed(s, id), "an old account on Floor 1 still has %s" % id)
	check(not s.gentle_start, "and it is not a gentle start")
	check(not Onboarding.revealed(s, "ranking"), "and waits for the board as it always did")
	s.notes.clear()
	s.last_rank = 25
	s.renown = 100000
	s._board_moved()
	check(_lines(s).contains("on the board"), "it is still told about the board")
	check(not KnownMasters.find("master_first", s, s.heroes).is_empty(), "and Masters still write")


func _lines(s: GameSession) -> String:
	return " | ".join(s.notes.map(func(n: Dictionary) -> String: return n["text"]))


func _dawn_lines() -> void:
	for floors: int in [3, RivalMasters.BOARD_FROM]:
		var s: GameSession = _new(floors)
		var late: bool = floors >= RivalMasters.BOARD_FROM
		s.notes.clear()
		s.last_rank = 25
		s.renown = 100000
		s._board_moved()
		check(_lines(s).contains("on the board") == late and s.last_rank == 1, "Floor %d: passing somebody is %s" % [floors, "told" if late else "not told, and still counted"])
		s.notes.clear()
		s.clock.hours += 24 * 7
		while s.clock.day() % 7 != 1:
			s.clock.hours += 24
		var gems: int = s.citadel.gems
		s._weekly_board()
		check(s.citadel.gems > gems and _lines(s).contains("board") == late, "Floor %d: the week's Gems come, %s" % [floors, _lines(s)])
		check(not KnownMasters.find("master_first", s, s.heroes).is_empty() == late, "Floor %d: %s" % [floors, "a Master writes" if late else "no Master writes yet"])
	var m: GameSession = _new(1)
	Market.dawn(m)
	m.notes.clear()
	m.market["price"]["rations"] = 2.0
	Market._crisis(m)
	check(m.notes.is_empty() and int(m.market["crisis"]) > 0, "the market can run short before anybody is told of it")


func _words(n: Node, out: Array[String] = []) -> Array[String]:
	for c: Node in n.get_children():
		if c is Label or c is Button:
			out.append(str(c.get("text")))
		_words(c, out)
	return out


func _screens(g: Node) -> void:
	for floors: int in [0, 3, 9, 10]:
		var s: GameSession = _new(floors)
		g.session = s
		var archive: ArchiveOverlay = ArchiveOverlay.new()
		suite.root.add_child(archive)
		await suite.process_frame
		var tabs: Array[String] = _words(archive._tabs)
		check(tabs.has("Memorial") and tabs.has("The base") and tabs.has("Codex") == (floors > 0) and (tabs.has("World") or tabs.has("Worlds")) == (floors >= 10) and tabs.has("Ranking") == (floors >= RivalMasters.BOARD_FROM),
			"Floor %d: the Archive's tabs" % floors, str(tabs))
		if floors > 0:
			archive.tab = "atlas"
			archive._show()
			await suite.process_frame
			var said: String = " | ".join(_words(archive._content))
			if floors < 10:
				same(said, "", "Floor %d: the World page has nothing on it" % floors)
				s.lore["errands"] = [{"id": Errands.table()["errands"][0]["id"], "event": 0, "floor": floors + 1, "goal": (Errands.table()["goals"] as Dictionary).keys()[0], "side": (Lore.annals(s)["sides"] as Dictionary).keys()[0], "person": "", "name": "Ona", "who": "", "day": 1, "until": 9, "seconds": 60, "mission": "Elimination", "state": "open", "ok": false}]
				archive._show()
				await suite.process_frame
				tabs = _words(archive._tabs)
				said = " | ".join(_words(archive._content))
				check(tabs.has("World") and said != "" and not said.contains("They blame") and not said.contains(str(s.world["end"])),
					"Floor %d: what somebody asked for can be read, and nothing about the end" % floors, said)
			else:
				check(said.contains("They blame") and not said.contains("Nothing of this world is written here yet."),
					"Floor 10: the World page is the one it always was", said)
		archive.queue_free()
		await suite.process_frame
	var old: GameSession = _new(1)
	var saved: Dictionary = old.to_dict()
	saved.erase("gentle_start")
	g.session = GameSession.from_dict(saved)
	var archive_old: ArchiveOverlay = ArchiveOverlay.new()
	archive_old.tab = "atlas"
	suite.root.add_child(archive_old)
	await suite.process_frame
	var old_said: String = " | ".join(_words(archive_old._content))
	check(old_said.contains("They blame") and not old_said.contains("Nothing of this world is written here yet."),
		"an old save on Floor 1 still sees the World page", old_said)
	archive_old.queue_free()
	await suite.process_frame
	for floors: int in [0, 3]:
		var s: GameSession = _new(floors)
		g.session = s
		var orders: OrdersPanel = OrdersPanel.new()
		suite.root.add_child(orders)
		await suite.process_frame
		check(_words(orders).has("Officers and rules") == (floors >= 3), "Floor %d: officers under Orders" % floors, str(_words(orders)))
		orders.queue_free()
		var people: RosterOverlay = RosterOverlay.new()
		suite.root.add_child(people)
		await suite.process_frame
		check(_words(people).has("To the market") == (floors >= 3), "Floor %d: the way to the market" % floors)
		people.queue_free()
		await suite.process_frame
