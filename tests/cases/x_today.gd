extends TestCase
## Less at once: what of a dawn is said, how many questions a day brings at first, one question for one death, few notes at the door.


func title() -> String:
	return "Less at once: mornings, questions, the door"


func run() -> void:
	_dawn()
	_questions()
	_one_death()
	await _door()
	_same_five()
	finished = true


func _house(seed_value: int = 8300) -> GameSession:
	var s: GameSession = account(seed_value, 7)
	calm(s)
	s.decision = {}
	s.notes.clear()
	return s


func _dawn() -> void:
	var s: GameSession = _house()
	var who: String = s.heroes[0].given_name()
	s.dawning = true
	s.say("%s hums." % who)
	s.say("%s has not slept." % who, "bad")
	s.say("%s hums again." % who)
	s.say("Snow.")
	s.say("You are past somebody on the board.", "good", true)
	s.dawning = false
	same(Today.words(s), "%s has not slept. Snow." % who, "of a dawn two things are said: the weightiest about a person, and one about the world")
	s.say("Somebody dropped a pan.")
	var feed: Array = EventFeed.recent(s, 9).map(func(n: Dictionary) -> String: return n["text"])
	check(feed == ["Somebody dropped a pan.", "Snow.", "%s has not slept." % who], "the feed shows those two, and everything that happens later", str(feed))
	same(s.notes.size(), 6, "nothing is lost from the log")
	var back: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	same(Today.words(back), Today.words(s), "and it is the same after loading")
	same(Today.changed(s), "%s has not slept." % who, "opening the game says the one thing that matters most since yesterday")


func _questions() -> void:
	var s: GameSession = _house(8301)
	s.clock.hours = 24 * 4 + DilationClock.DAWN_HOUR
	check(Today.may_ask(s) and not Today.may_follow(s, "clean") and Today.may_follow(s, "injury"), "on an early day something may be asked, but never what to do about a good day")
	s.decision = {"id": "relic", "values": {}}
	Today.asked(s, "after a fight")
	s.clock.hours += 24
	check(not Today.may_ask(s), "after a question at the end of a fight the next morning brings none")
	s.clock.hours += 24
	s.decision = {"id": "errand", "values": {}}
	Today.asked(s, "at dawn")
	check(Today.may_ask(s) and not Today.may_follow(s, "injury") and Today.may_follow(s, "relic"), "after a question at dawn only what is about the dead follows a fight that day")
	s.clock.hours = 24 * (Today.FIRST_DAYS + 1) + DilationClock.DAWN_HOUR
	Today.asked(s, "after a fight")
	check(Today.may_ask(s) and Today.may_follow(s, "clean"), "later the days are as full as they like")
	# and in a real run of days
	var t: GameSession = _house(8302)
	t.told.clear()
	t.clock.hours = 24 + DilationClock.DAWN_HOUR
	var most: int = 0
	for day: int in 7:
		t.decision = {"id": "wipe", "values": {}, "subject": "", "friend": ""}
		Today.asked(t, "after a fight")
		t.decision = {}
		for h: HeroData in t.heroes:
			h.loyalty = 80.0
			h.stress = 10.0
		t.citadel.rations = 90.0
		t.wait_until_dawn()
		most += int(not t.decision.is_empty() and not t.decision["id"] in ["left_behind", "truth"])
		t.decision = {}
	same(most, 0, "seven mornings after seven questions: none asks again")


func _one_death() -> void:
	var s: GameSession = _house(8303)
	var a: HeroData = s.heroes[0]
	s.decision = {"id": "account", "values": {"dead_id": "x1"}}
	Today.asked(s, "at dawn")
	check(Today.settled(s, "x1") and not Today.settled(s, "x2") and not Today.settled(s, ""), "a death that was put to you is settled, another one is not")
	s.accounts = {"open": {"kind": "ran", "day": s.clock.day(), "floor": 2, "teller": a.hero_id, "teller_name": a.given_name(), "dead": "x1", "dead_name": "Ode", "other": "", "friend": s.heroes[1].hero_id, "at": 3.0, "then": 5.0, "saw": [], "state": "open", "due": 0}, "list": [], "last": -99}
	check(Accounts.asks(s).is_empty(), "so nobody else comes with the same one")
	s.accounts["open"] = {"kind": "ran", "day": s.clock.day(), "floor": 2, "teller": a.hero_id, "teller_name": a.given_name(), "dead": "x2", "dead_name": "Ode", "other": "", "friend": s.heroes[1].hero_id, "at": 3.0, "then": 5.0, "saw": [], "state": "open", "due": 0}
	check(not Accounts.asks(s).is_empty(), "but with another they do")


func _door() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: GameSession = g.session
	g.session = _house(8304)
	g.session.floors_cleared = 4
	ExpeditionOverlay._last = {}
	var e: ExpeditionOverlay = ExpeditionOverlay.new()
	suite.root.add_child(e)
	await suite.process_frame
	var c: VBoxContainer = UiKit.col([], 4)
	for n: Array in [["a", UiKit.SOFT], ["b", UiKit.GOLD], ["c", UiKit.RED], ["d", UiKit.SOFT], ["e", UiKit.EMBER], ["f", UiKit.SOFT]]:
		c.add_child(ExpeditionOverlay._note("eye", n[0], n[1]))
	e._few_notes(c)
	var shown: Array = range(6).filter(func(i: int) -> bool: return (c.get_child(i) as Control).visible)
	same(shown, [1, 2, 4], "three of six notes stand there: the heaviest, in the order they came")
	(c.get_child(6) as Button).pressed.emit()
	check(e._all_notes, "one press shows the rest")
	c.free()
	e.free()
	g.session = kept


func _same_five() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: GameSession = g.session
	var s: GameSession = _house(8305)
	g.session = s
	for h: HeroData in s.heroes:
		h.stress = 0.0
		h.loyalty = 90.0
		h.persistent_injuries.clear()
	var five: Array = s.heroes.slice(2, 7).map(func(h: HeroData) -> String: return h.hero_id)
	Deeds.note(s, "won", five, {"floor": 1, "saw": five})
	ExpeditionOverlay._last = {}
	var e: ExpeditionOverlay = ExpeditionOverlay.new()
	suite.root.add_child(e)
	check(e._squad == five and five.has(e._leader), "the five who went last stand ready, even after the game was closed", str([e._squad, five]))
	e.free()
	ExpeditionOverlay._last = {}
	g.session = kept
