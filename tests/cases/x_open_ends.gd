extends TestCase
## What is not settled yet: goals your own people set, the question somebody leaves with, and coming back. Also the pictures to keep.


func title() -> String:
	return "Something is always still open, and whoever comes back is told in three lines"


func run() -> void:
	var s: GameSession = account(23)
	calm(s)
	s.maps = true
	s.floors_cleared = 6
	check(OpenEnds.goals(s).size() <= 3, "never more than three")
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	s.taken = {"hero": {}, "name": "Ilse", "floor": 5, "by": "goblins", "until": s.clock.day() + 3}
	s.wishes.append({"who": a.hero_id, "dead": "x", "name": "Bram", "kind": "floor", "floor": 7, "other": "", "other_name": "", "left": 0, "until": s.clock.day() + 5, "raid": 0})
	var g: Array[Dictionary] = OpenEnds.goals(s)
	same(g[0]["kind"], "taken", "whoever can still be saved comes first")
	check("Ilse" in g[0]["text"] and "3 days" in g[0]["text"] and not "{" in g[0]["text"], "with the days that are left", g[0]["text"])
	same([g[1]["kind"], g[1]["who"], g[1]["floor"]], ["wish", a.hero_id, 7], "then a word that was given")
	var seen: Array = g.filter(func(x: Dictionary) -> bool: return x["who"] != "").map(func(x: Dictionary) -> String: return x["who"])
	check(seen.size() == g.size() - 1 and (seen.size() < 2 or seen[0] != seen[1]), "each from somebody else")
	var q: String = OpenEnds.question(s)
	check("Ilse" in q and q.ends_with("?"), "a question to leave with", q)
	same(OpenEnds.left_with(s), q, "which is still there the next time")
	var q2: String = OpenEnds.question(s)
	check(q2 != q and "Bram" in q2, "and another one then", q2)
	s.taken = {}
	s.wishes.clear()
	s.told.erase("question")
	s.mourning[a.hero_id] = 20
	s.grief_for[a.hero_id] = {"id": "x", "name": "Bram"}
	check("Bram" in OpenEnds.question(s), "whoever mourns")
	s.mourning.clear()
	for i: int in 12:
		var one: String = OpenEnds.question(s)
		check(one != "" and not "{" in one, "always something: " + one)
	same(bytes(GameSession.from_dict(s.to_dict())), bytes(s), "it is in the save")
	# Coming back
	s.away_minutes = 100
	check(not OpenEnds.worth_it(s, 3), "not after an hour and a half")
	s.away_minutes = 500
	check(OpenEnds.worth_it(s, 16), "after eight hours")
	s.notes.clear()
	s.say("An old story", "bad")
	s.clock.hours += 48
	s.say("Somebody swept the yard")
	s.say("%s has not slept" % b.hero_name, "bad")
	s.say("It rained")
	s.say("The smithy is done", "good")
	s.say("Two of them talk again", "bond")
	s.say("Nothing of note", "bad", true)
	var lines: Array[String] = OpenEnds.meanwhile(s, 24)
	same(lines, ["%s has not slept" % b.hero_name, "The smithy is done", "Two of them talk again"] as Array[String], "three lines, as it happened, and nothing old or small")
	s.decision = {"id": "x"}
	check(not OpenEnds.worth_it(s, 16), "never on top of a question that waits")
	s.decision = {}
	var game: Node = suite.root.get_node("GameState")
	var was: GameSession = game.session
	game.autosave = false
	game.session = s
	s.wishes.append({"who": a.hero_id, "dead": "x", "name": "Bram", "kind": "floor", "floor": 7, "other": "", "other_name": "", "left": 0, "until": s.clock.day() + 5, "raid": 0})
	var card: ReturnCard = ReturnCard.make(16)
	suite.root.add_child(card)
	await suite.process_frame
	var said: Array = [false]
	card.wanted.connect(func(_g: Dictionary) -> void: said[0] = true)
	var buttons: Array = card.find_children("*", "Button", true, false).filter(func(n: Button) -> bool: return n.accessibility_name != "" and n.accessibility_name in OpenEnds.goals(s).map(func(x: Dictionary) -> String: return x["text"]))
	check(not buttons.is_empty() and buttons.size() <= 2, "one decision, two ways", str(buttons.size()))
	if not buttons.is_empty():
		(buttons[0] as Button).pressed.emit()
	check(said[0], "a tap says which")
	await suite.process_frame
	# Pictures
	var r: Dictionary = {"outcome": "clear", "floor": 5, "floor_name": "The Night Camp", "survivors": [a.hero_id, b.hero_id], "dead": [{"id": "x", "name": "Bram Holt", "visual": a.visual, "star": 2, "killer": ""}],
		"timeline": [{"kind": "boss_kill", "target": "Grukh the Hollow"}]}
	same(KeepCard.boss_of(r), "Grukh the Hollow", "who lay there at the end")
	same(KeepCard.boss_of({"timeline": [{"kind": "death"}]}), "", "and nobody otherwise")
	for page: Control in [KeepCard.of_the_won(s, r), KeepCard.of_the_dead(s, r["dead"][0])]:
		suite.root.add_child(page)
		await suite.process_frame
		check(page.get_combined_minimum_size().x <= KeepCard.SIZE.x and page.get_combined_minimum_size().y <= KeepCard.SIZE.y, "everything fits on the picture", str(page.get_combined_minimum_size()))
		page.queue_free()
	game.session = was
	finished = true
