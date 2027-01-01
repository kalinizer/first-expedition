extends TestCase
## The Book of Reverse Heaven and the door on Floor 30: nothing in either that did not happen, both asked once, and the account goes on.


func title() -> String:
	return "A book made of what happened, and an ending that ends nothing"


func run() -> void:
	_leaves()
	_read()
	_no_door_yet()
	for how: String in ["home", "shut", "hold"]:
		_ends(how)
	_saved()
	_going_home()
	finished = true


func _account(seed_value: int = 71) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.lived = true
	s.floors_cleared = 30
	for h: HeroData in s.heroes:
		h.loyalty = 70.0
	return s


func _grave(s: GameSession, called: String) -> void:
	var h: HeroData = HeroData.from_dict(s.heroes[0].to_dict().merged({"hero_id": "dead1", "hero_name": called}, true))
	s.memorial.record_death(h, "Ugus", 4, "Fell on Floor 3", 3)


func _leaves() -> void:
	var s: GameSession = _account()
	ReverseHeavenQuest.dawn(s)
	check(ReverseHeavenQuest.leaves(s).is_empty(), "nothing has happened, so there is nothing to read", str(ReverseHeavenQuest.leaves(s)))
	_grave(s, "Somebody Else")
	s.heroes[0].star_rank = 5
	ReverseHeavenQuest.dawn(s)
	check(ReverseHeavenQuest.leaves(s).keys() == ["wall", "star"], "a death and a fifth star are worth a leaf each, also in an account from before", str(ReverseHeavenQuest.leaves(s)))
	ReverseHeavenQuest.dawn(s)
	check(ReverseHeavenQuest.leaves(s).size() == 2 and not ReverseHeavenQuest.advance(s, "wall")["ok"] and not ReverseHeavenQuest.advance(s, "nonsense")["ok"], "once each, and no others")
	check(ReverseHeavenQuest.asks(s).is_empty(), "two are not enough")
	check(ReverseHeavenQuest.pages(s).filter(func(p: Array) -> bool: return p[1] != "").size() == 2, "the Archive shows the two")


func _full(s: GameSession) -> HeroData:
	for leaf: String in ["wall", "star", "boss", "rift", "truth"]:
		ReverseHeavenQuest.advance(s, leaf)
	var h: HeroData = s.heroes[1]
	h.star_rank = 6
	h.origin_memory = 0.9
	return h


func _read() -> void:
	var s: GameSession = _account(72)
	for leaf: String in ["wall", "star", "boss", "rift", "truth"]:
		ReverseHeavenQuest.advance(s, leaf)
	check(ReverseHeavenQuest.asks(s).is_empty() and ReverseHeavenQuest.stage(s)["reason"] != "", "five leaves and nobody to read them")
	var h: HeroData = _full(s)
	s.bonds.spend_time(h, s.heroes[2], 80.0)
	var ask: Dictionary = ReverseHeavenQuest.asks(s)
	check(ask.get("subject", "") == h.hero_id, "one with six stars offers to")
	s._ask(ask)
	s.resolve_decision("leave")
	check(h.star_rank == 6 and ReverseHeavenQuest.asks(s).is_empty(), "left alone it asks nothing for a while")
	s.clock.hours += 24 * 11
	s._ask(ReverseHeavenQuest.asks(s))
	s.resolve_decision("read")
	check(h.star_rank == 7 and h.origin_memory == 0.0 and s.bonds.bonded_partners(h.hero_id).is_empty(), "seven stars, no home and nobody close")
	s.clock.hours += 24 * 30
	s.heroes[2].star_rank = 6
	check(ReverseHeavenQuest.asks(s).is_empty(), "it is read once")
	raise_to(h, 40)
	check(h.level == 40 and h.level_cap() >= 90 and PromotionEngine.problem(h, 9999) != "", "they go on learning, and there is no eighth")


func _no_door_yet() -> void:
	var s: GameSession = _account(73)
	s.floors_cleared = 29
	check(LastDoor.asks(s).is_empty(), "no door before Floor 30 is down")


func _ends(how: String) -> void:
	var s: GameSession = _account(74)
	_grave(s, "Orla Tamm")
	for i: int in 5:
		var more: HeroData = HeroData.from_dict(s.heroes[i].to_dict().merged({"hero_id": "more%d" % i, "hero_name": "More%d Than" % i}, true))
		s.heroes.append(more)
	for i: int in 3:
		s.heroes[i].loyalty = 10.0
	var seven: HeroData = s.heroes[4]
	if how == "hold":
		seven.star_rank = 7
	var ask: Dictionary = LastDoor.asks(s)
	s._ask(ask)
	var offered: Array = s.decision_choices().map(func(c: Dictionary) -> String: return c["id"])
	check(offered.has("hold") == (how == "hold") and offered.has("home") and offered.has("later"), "only what is possible is offered: " + how, str(offered))
	var people: int = s.heroes.size()
	var go: Array = ask["go"]
	check(go.size() >= 3 and people - go.size() >= 6, "some want to go, and never so many that nobody is left", str(go.size()))
	s.resolve_decision(how)
	check(s.ending["chose"] == how and s.decision.is_empty(), "answered: " + how)
	match how:
		"home":
			check(s.heroes.size() == people - go.size() and go.all(func(id: String) -> bool: return s.hero(id) == null), "they are home")
			check((s.ending["went"] as Array).size() == go.size(), "and named")
		"shut":
			check(s.heroes.size() == people, "everybody is still here")
		"hold":
			check(s.hero(seven.hero_id) == null and s.heroes.size() == people - 1, "one person is the door now")
	var gone: int = s.collapsed.size()
	var page: String = "\n".join(s.ending["page"])
	check(page.contains("Orla Tamm") and not page.contains("{") and not page.contains("Book"), "the page is about this account and nothing else", page)
	s.clock.hours += 24 * 60
	check(LastDoor.asks(s).is_empty(), "it is asked once")
	for d: int in 3:
		s.citadel.rations = 500.0
		s.citadel.gold = 5000
		s.clock.hours += 24
		s._dawn(DeterministicStream.derive(s.root, "RIFT", 5000 + d))
		s.decision = {}
	check(not s.heroes.is_empty(), "and the account goes on")
	if how == "hold":
		check(s.collapsed.size() == gone, "nothing falls any more")
	elif how == "shut":
		check(s.collapsed.size() > gone, "elsewhere towns go on falling", "%d, %d" % [gone, s.collapsed.size()])


func _saved() -> void:
	var s: GameSession = _account(75)
	_full(s)
	s._ask(LastDoor.asks(s))
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	s.resolve_decision("shut")
	t.resolve_decision("shut")
	check(bytes(t) == bytes(s) and t.ending["page"] == s.ending["page"], "a question out of a save ends the same way")
	var d: Dictionary = s.to_dict()
	d.erase("book")
	d.erase("ending")
	var old: GameSession = GameSession.from_dict(d)
	ReverseHeavenQuest.dawn(old)
	check(LastDoor.chosen(old) == "", "an account from before has not been asked yet")


## Where people go, what they write, and the house that is closed.
func _going_home() -> void:
	var s: GameSession = _account(76)
	for i: int in 5:
		s.heroes.append(HeroData.from_dict(s.heroes[i].to_dict().merged({"hero_id": "more%d" % i, "hero_name": "More%d Than" % i, "summon_index": 50 + i}, true)))
	check(GoingHome.problem(s) != "", "no house is closed before there was a door")
	_grave(s, "Orla Tamm")
	for i: int in 3:
		s.heroes[i].loyalty = 10.0
	s.heroes[3].last_lost = "Orla"
	s._ask(LastDoor.asks(s))
	s.resolve_decision("home")
	var where: Array = s.ending["where"]
	check(where.size() == (s.ending["went"] as Array).size() and where.size() >= 3, "everybody who went has somewhere they went")
	var lines: Array = where.map(func(w: Dictionary) -> String: return w["line"])
	check(lines.all(func(l: String) -> bool: return (s.ending["page"] as Array).has(l) and not l.contains("{")), "and it is on the page", str(lines))
	check(Array(lines.reduce(func(a: Array, l: String) -> Array: return a if a.has(l) else a + [l], [])).size() == lines.size(), "no two go to the same place")
	for d: int in 20:
		s.clock.hours += 24
		GoingHome.dawn(s)
	check(where.all(func(w: Dictionary) -> bool: return GoingHome.words_of(w) != "" and not str(w["word"]).contains("{")), "each has written by then, one a morning at most")
	s.citadel.rations = 500.0
	var people: int = s.heroes.size()
	check(s.close_house()["ok"] and s.heroes.is_empty(), "then all of them go")
	check((s.ending["last_page"] as Array).size() == people + 3 and "\n".join(s.ending["last_page"]).contains("Orla Tamm"), "each with a line, and the dead are carried along", str(s.ending["last_page"]))
	check(not s.summon("normal")["ok"] and not s.close_house()["ok"] and s.stands_still(), "nobody is called there any more, and no day passes")
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(GoingHome.closed(t) and t.ending["last_page"] == s.ending["last_page"] and Earlier.facts(t.to_dict())["well"], "it stays closed in the save, and is told of as one that ended well")
