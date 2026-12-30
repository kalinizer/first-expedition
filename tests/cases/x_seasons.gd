extends TestCase
## Seasons: fourteen days with rules of their own, asked first, remembered afterwards, and nothing lost by whoever says no.


func title() -> String:
	return "Seasons: when they come, what they change, how they end"


func run() -> void:
	_when()
	_order()
	_a_no()
	_nobody_misses_one()
	_dark()
	_road()
	_roll()
	_names()
	_remembered()
	_for_people_only()
	_saved()
	_words()
	await _pages()
	finished = true


func _base(seed_value: int = 2901, people: int = 6) -> GameSession:
	var s: GameSession = account(seed_value, people)
	calm(s)
	s.bonds.ties.clear()
	s.decision = {}
	s.clock.hours = 24 * 11 + DilationClock.DAWN_HOUR
	s.citadel.rations = 90.0
	s.citadel.gold = 9000
	s.floors_cleared = 3
	for h: HeroData in s.heroes:
		h.arrived_day = 1
	s.note_level()                       # the floors above were not climbed, so what they add has to be said
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(bytes(s)))


func _in(id: String, seed_value: int = 2901, people: int = 6) -> GameSession:
	var s: GameSession = _base(seed_value, people)
	Seasons._begin(s, id)
	return s


## Dawns without the rest of a day, so that only the season moves anything.
func _dawns(s: GameSession, n: int) -> void:
	for i: int in n:
		s.clock.hours += 24
		Seasons.dawn(s)


func _bury(s: GameSession, h: HeroData, floor_num: int) -> void:
	s.memorial.record_death(h, "Ashfall", s.clock.day(), "Killed by a goblin, Floor %d" % floor_num, floor_num)
	s._remove(h)


func _heard(s: GameSession, part: String) -> bool:
	return s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains(part))


## A fight that is over as soon as it begins.
func _go(s: GameSession, floor_num: int, squad: Array[String], outcome: String = "clear", dies: String = "") -> Dictionary:
	calm(s)
	s.decision = {}
	s.report = {}
	for h: HeroData in s.heroes:
		h.persistent_injuries.clear()
		h.fatigue = 0.0
	var r: Dictionary = s.start_expedition(floor_num, squad, squad[0])
	check(r["ok"], "they go up to Floor %d" % floor_num, r["reason"])
	if not r["ok"]:
		return {}
	for u: CombatUnit in s.raid.units:
		if u.hero != null and u.hero.hero_id == dies:
			u.dead = true
	s.raid.outcome = outcome
	return s.finish_expedition()["report"]


# ------------------------------------------------------------------ when

func _when() -> void:
	for early: Callable in [func(s: GameSession) -> void: s.floors_cleared = 2, func(s: GameSession) -> void: s.clock.hours = 24 * 7 + 6, func(s: GameSession) -> void: s.heroes.resize(4)]:
		var s: GameSession = _base()
		early.call(s)
		check(Seasons.asks(s).is_empty(), "nobody asks somebody who is still finding their way")
	var s: GameSession = _base()
	var e: Dictionary = Seasons.asks(s)
	same(e.get("id", ""), "season_begins", "after Floor 3 the first one is asked")
	same(str(e), str(Seasons.asks(_again(s))), "and the same one after a reload")
	s._ask(e)
	check(s.decision["title"] != "" and not str(s.decision["text"]).contains("{") and Seasons.now(s).is_empty(), "it is a question, and nothing has begun", s.decision["text"])
	check(s.resolve_decision("take")["ok"], "somebody says yes")
	same(Seasons.day_of(s), 1, "that day is the first")
	check(Seasons.asks(s).is_empty(), "while one is on no other is asked")
	_dawns(s, 13)
	same(Seasons.day_of(s), 14, "the fourteenth day is still part of it")
	_dawns(s, 1)
	check(Seasons.now(s).is_empty() and Seasons.done(s).size() == 1, "the dawn after it is not")
	same(Seasons.asks(s).get("id", ""), "season_over", "how it ended is told")
	s._ask(Seasons.asks(s))
	check(s.resolve_decision("quiet")["ok"] and Seasons.asks(s).is_empty(), "once")
	_dawns(s, 6)
	check(Seasons.asks(s).is_empty(), "then there is a week without one")
	_dawns(s, 1)
	same(Seasons.asks(s).get("id", ""), "season_begins", "and then the next")
	# In a real day
	var real: GameSession = _base()
	real.clock.hours -= 1
	real.told["fairy dawn"] = {"day": real.clock.day(), "times": 1}
	for i: int in 24 * 8:
		if not real.decision.is_empty() and real.decision["id"] != "season_begins":
			real.decision = {}
		if real.decision.is_empty():
			real.advance_hour()
	same(real.decision.get("id", ""), "season_begins", "it comes up in the ordinary course of mornings")


func _order() -> void:
	var firsts: Dictionary = {}
	for root: int in range(1, 13):
		var s: GameSession = _base(root)
		_bury(s, s.heroes[5], 1)
		var had: Array[String] = []
		for i: int in 8:
			had.append(Seasons.next(s))
			Seasons._count(s, had[-1])
		firsts[had[0]] = true
		var once: Array = had.slice(0, 4)
		once.sort()
		same(once, ["dark", "names", "road", "roll"], "seed %d hears of all four before it hears of one again" % root)
	check(firsts.size() >= 3, "and different seeds begin with different ones", str(firsts.keys()))
	var none: GameSession = _base(5)
	for i: int in 9:
		Seasons._count(none, Seasons.next(none))
	check(not (none.season["seen"] as Dictionary).has("names"), "no bell rings where nobody has died, however long they wait")


func _a_no() -> void:
	var s: GameSession = _base()
	var id: String = Seasons.next(s)
	s._ask(Seasons.asks(s))
	var was: Dictionary = s.to_dict()
	check(s.resolve_decision("pass")["ok"], "somebody says no")
	var is_now: Dictionary = s.to_dict()
	for k: String in ["season", "decision", "notes"]:
		was.erase(k)
		is_now.erase(k)
	check(var_to_bytes(was) == var_to_bytes(is_now), "and nothing at all is different for it")
	_dawns(s, 20)
	check(Seasons.asks(s).is_empty(), "it is left alone for three weeks")
	_dawns(s, 1)
	check(Seasons.asks(s).get("id", "") == "season_begins" and Seasons.next(s) != id, "then another one is asked")
	for i: int in 2:
		Seasons._count(s, Seasons.next(s))
	same(Seasons.next(s), id, "and the one that was passed by comes round again")


func _nobody_misses_one() -> void:
	var s: GameSession = _base()
	s._ask(Seasons.asks(s))
	var asked: String = s.decision["values"]["season"]
	s.clock.last_seen_unix = 1000.0
	s.citadel.rations = 5000.0
	s.catch_up(1000.0 + 86400.0 * 60)
	check(Seasons.now(s).is_empty() and s.decision.get("id", "") == "season_begins" and s.decision["values"]["season"] == asked, "two months away: the question is still there, and nothing went by")
	s.resolve_decision("take")
	var day: int = Seasons.day_of(s)
	s.catch_up(1000.0 + 86400.0 * 120)
	check(Seasons.day_of(s) - day <= 3 and not Seasons.now(s).is_empty(), "two months away in the middle of one cost three days of it", str(Seasons.day_of(s)))


# ------------------------------------------------------------------ the four

func _dark() -> void:
	var s: GameSession = _in("dark")
	s.bonds.bind(s.heroes[0], s.heroes[1], "bonded", "Friends", "They are friends.")
	for h: HeroData in s.heroes:
		h.stress = 30.0
	_dawns(s, 1)
	check(s.heroes[0].stress < 30.0 and s.heroes[2].stress > 30.0, "the dark is hard on whoever has nobody, and kind to the rest", "%s %s" % [s.heroes[0].stress, s.heroes[2].stress])
	var twin: GameSession = _base()
	for t: GameSession in [s, twin]:
		t.bonds.closeness.clear()
		t.bonds.spend_time(t.heroes[2], t.heroes[3], 2.0)
	var key: String = SocialBondManager._key(s.heroes[2].hero_id, s.heroes[3].hero_id)
	same(float(s.bonds.closeness[key]), 2.0 * float(twin.bonds.closeness[key]), "hours together count double")
	var back: GameSession = _again(s)
	back.bonds.spend_time(back.heroes[2], back.heroes[3], 2.0)
	same(float(back.bonds.closeness[key]), 8.0, "also after a reload")
	same(Seasons.measure(s), {"have": 2, "of": 6, "how": "lost"}, "two of six have somebody")
	check(Seasons.missing(s).contains(s.heroes[2].given_name()) and not Seasons.missing(s).contains(s.heroes[0].given_name()), "and it says who does not", Seasons.missing(s))
	s.bonds.bind(s.heroes[2], s.heroes[3], "bonded", "Friends", "They are friends.")
	same(Seasons.measure(s)["how"], "part", "four of six is something")
	s.bonds.bind(s.heroes[4], s.heroes[5], "bonded", "Friends", "They are friends.")
	same(Seasons.measure(s)["how"], "kept", "nobody alone is what was asked for")
	var gone: GameSession = _again(s)
	gone._remove(gone.heroes[5])
	same(Seasons.measure(gone)["how"], "part", "a friend who is gone is not here: it is the last morning that counts")
	_dawns(s, 13)
	same(Seasons.done(s)[-1]["how"], "kept", "it ends as it stands on the last morning")
	same(s.bonds.pace, 1.0, "and hours are hours again")


func _road() -> void:
	var s: GameSession = _in("road")
	s.citadel.levels["barracks"] = 4
	var before: float = s.citadel.rations
	_dawns(s, 1)
	var n: Dictionary = Seasons.now(s)
	check(int(n["nights"]) >= 2 and int(n["nights"]) <= 5 and int(n["walked"]) == 0, "two to five knock, and with beds and bread all of them stay the night", str(n))
	same(before - s.citadel.rations, float(n["nights"]), "each eats a ration")
	var full: GameSession = _in("road")
	full.citadel.levels["barracks"] = 1
	full.citadel.extra_beds = 0
	while full.beds_left() > 1:
		full.citadel.extra_beds -= 1
	_dawns(full, 1)
	same(int(Seasons.now(full)["nights"]), 1, "one bed, one night given")
	check(int(Seasons.now(full)["walked"]) >= 1 and _heard(full, "no bed"), "the others walk on, and it says why")
	var poor: GameSession = _in("road")
	poor.citadel.levels["barracks"] = 4
	poor.citadel.rations = 6.4
	var loyal: float = poor.heroes[0].loyalty
	_dawns(poor, 1)
	check(int(Seasons.now(poor)["nights"]) == 0 and poor.citadel.rations == 6.4, "a ration for each of your own is never given away")
	check(poor.heroes[0].loyalty < loyal and _heard(poor, "no bread"), "but your people saw it")
	Seasons.now(s)["nights"] = 22
	_dawns(s, 13)
	var people: int = s.heroes.size()
	same(Seasons.done(s)[-1]["how"], "kept", "enough nights are given")
	var stayed: HeroData = s.heroes[-1]
	check(people == 7 and stayed.arrived_day == s.clock.day() and str(s.season["over"]["text"]).contains(stayed.hero_name), "and one of them stays", str(s.season["over"]))
	var tight: GameSession = _in("road")
	Seasons.now(tight)["nights"] = 40
	while tight.beds_left() > 0:
		tight.citadel.extra_beds -= 1
	_dawns(tight, 14)
	check(tight.heroes.size() == 6 and _heard(tight, "would have stayed"), "not without a bed, and that is said")
	var twice: GameSession = _again(s)
	twice.season["over"] = {}
	twice.season.erase("over")
	twice.citadel.levels["barracks"] = 4
	Seasons._begin(twice, "road")
	Seasons.now(twice)["nights"] = 30
	twice.citadel.rations = 200.0
	_dawns(twice, 14)
	check(twice.heroes.size() == 8 and twice.heroes[-1].hero_id != stayed.hero_id and twice.heroes[-1].hero_name != stayed.hero_name, "the next time it is somebody else")


func _roll() -> void:
	var s: GameSession = _in("roll", 2901, 7)
	var all: Array[String] = ids(s, 7)
	near(Seasons.pay(s, 1, all.slice(0, 5)), 1.6, "five who have not been up: 60% more")
	check(Seasons.squad_line(s, 1, all.slice(0, 5)).contains("160%"), "and the page says so", Seasons.squad_line(s, 1, all.slice(0, 5)))
	same(Seasons.squad_line(s, 4, all.slice(0, 5)), "", "a new floor pays what it always pays")
	var r: Dictionary = _go(s, 1, all.slice(0, 5))
	same(int(r.get("pay", 0)), 160, "a patrol pays that")
	same(Seasons.measure(s)["have"], 5, "five of them have been")
	_go(s, 2, all.slice(0, 5))
	near(Seasons.pay(s, 1, all.slice(0, 5)), 0.4, "the same five a third time: hardly anything")
	check(Seasons.pay(s, 1, [all[0], all[1], all[2], all[5], all[6]]) > Seasons.pay(s, 1, all.slice(0, 5)), "new faces are worth taking along")
	_go(s, 1, [all[5]], "evacuated")
	check(not Seasons.now(s)["been"].has(all[5]), "looking in through the door does not count")
	var clean: GameSession = _again(s)
	_go(clean, 1, [all[5], all[6]])
	same(Seasons.measure(clean)["how"], "kept", "everybody up and home is what was asked for")
	check(_heard(clean, Seasons.words("kept_now")), "and it is said at once")
	_go(s, 1, [all[5], all[6]], "clear", all[6])
	var m: Dictionary = Seasons.measure(s)
	check(m["have"] == m["of"] and m["how"] == "part", "somebody who died of it cannot be asked how it was", str(m))
	check(Seasons.missing(s).contains("did not come home"), "that stands on the page")
	var late: GameSession = _in("roll")
	late.clock.hours += 24 * 12
	late.heroes[0].arrived_day = late.clock.day()
	late.heroes[1].add_injury("deep_gash", Wounds.SERIOUS)
	same(Seasons.measure(late)["of"], 4, "whoever is hurt, or came yesterday, is not asked for")


func _names() -> void:
	var s: GameSession = _base(2901, 8)
	s.clock.hours -= 24 * 2
	var first: HeroData = s.heroes[7]
	_bury(s, first, 2)
	_bury(s, s.heroes[6], 3)
	s.clock.hours += 24 * 2
	s.heroes[5].arrived_day = s.clock.day()         # never met either of them
	Seasons._begin(s, "names")
	same((Seasons.now(s)["names"] as Array).size(), 2, "two are waiting")
	var stranger: Array[String] = [s.heroes[5].hero_id]
	var friend: Array[String] = [s.heroes[5].hero_id, s.heroes[0].hero_id]
	near(Seasons.pay(s, 1, friend), 0.5, "a floor with nobody on it pays half")
	near(Seasons.pay(s, 2, friend), 1.0, "one with somebody pays in full")
	check(Seasons.squad_line(s, 2, stranger).contains("nobody going knew them") and Seasons.squad_line(s, 2, friend).contains(s.heroes[0].given_name()), "the page says who could bring the name home")
	_go(s, 2, stranger)
	same(Seasons.measure(s)["have"], 0, "a stranger cannot")
	Grief.mourn(s, s.heroes[0], first, "squad")
	_go(s, 2, friend)
	check(Seasons.measure(s)["have"] == 1 and _heard(s, first.given_name()), "somebody who knew them can")
	check(not s.grief_for.has(s.heroes[0].hero_id), "and it takes the weight off")
	_go(s, 3, friend, "evacuated")
	same(Seasons.measure(s)["have"], 1, "running away brings nobody home")
	_go(s, 3, friend)
	same(Seasons.measure(s)["how"], "kept", "both names are home")
	near(Seasons.pay(s, 1, friend), 1.0, "and every floor pays again")
	var left: GameSession = _base(2901, 6)
	_bury(left, left.heroes[5], 1)
	Seasons._begin(left, "names")
	for h: HeroData in left.heroes:
		h.arrived_day = left.clock.day() + 1
	check(Seasons._brings(left, Seasons.now(left)["names"][0]["id"], [left.heroes[0].hero_id]) != null, "when nobody is left who knew them, anybody will do")
	var doors: GameSession = _base()
	doors.memorial.record_death(doors.heroes[5], "Ashfall", 3, "Synthesised", 0)
	check(Seasons._waiting(doors).is_empty(), "the bell does not ring for whoever died down here")


# ------------------------------------------------------------------ afterwards

func _remembered() -> void:
	for id: String in Seasons.table()["order"]:
		var s: GameSession = _base()
		_bury(s, s.heroes[5], 1)
		Seasons._begin(s, id)
		_dawns(s, 14)
		var d: Dictionary = Seasons.done(s)[0]
		check(d["id"] == id and Seasons.HOW.has(d["how"]) and d["day"] == s.clock.day(), "%s: the account keeps how it ended" % id, str(d))
		check(s.memory_lines(s.heroes[0].hero_id)[0].contains(Seasons.row(id)["memory"][d["how"]]), "and so does everybody who was there", s.memory_lines(s.heroes[0].hero_id)[0])
		check(not Seasons.line(d).contains("{") and Seasons.line(d).contains(Seasons.row(id)["name"]), "it can be read later", Seasons.line(d))
	# The end falls on a morning that has another question
	var s: GameSession = _in("dark")
	_dawns(s, 13)
	s.decision = {"id": "brawl", "subject": "", "friend": "", "values": {}}
	s.clock.hours += 23
	s.advance_hour()
	check(s.decision["id"] == "brawl" and s.season.has("over"), "the end waits its turn behind another question")
	s.decision = {}
	same(Seasons.asks(s).get("id", ""), "season_over", "and is told on the next free morning")
	s._ask(Seasons.asks(s))
	var gold: int = s.citadel.gold
	s.heroes[0].stress = 50.0
	check(s.resolve_decision("feast")["ok"] and s.citadel.gold == gold - 15 * s.heroes.size() and s.heroes[0].stress < 50.0, "an evening for it costs what it says", "%d" % (gold - s.citadel.gold))


## Whoever says no misses a story, and no advantage: what a kept season leaves is only ever for the people in it.
func _for_people_only() -> void:
	for id: String in ["dark", "roll", "names"]:
		var s: GameSession = _base()
		_bury(s, s.heroes[5], 1)
		Seasons._begin(s, id)
		s.bonds.bind(s.heroes[0], s.heroes[1], "bonded", "Friends", "a")
		s.bonds.bind(s.heroes[2], s.heroes[3], "bonded", "Friends", "a")
		s.bonds.bind(s.heroes[3], s.heroes[4], "bonded", "Friends", "a")
		if id == "roll":
			for h: HeroData in s.heroes:
				Seasons.now(s)["been"][h.hero_id] = 1
		if id == "names":
			Seasons.now(s)["names"][0]["home"] = true
		s.clock.hours += 24 * 13
		var had: Array = [s.citadel.gold, s.citadel.gems, s.citadel.stones, s.citadel.scrap, s.renown]
		_dawns(s, 1)
		same(Seasons.done(s)[0]["how"], "kept", "%s is kept" % id)
		same([s.citadel.gold, s.citadel.gems, s.citadel.stones, s.citadel.scrap, s.renown], had, "and pays nothing somebody else would lack")
	same(Seasons.kept(_base()), 0, "an account without any has kept none")


func _saved() -> void:
	for id: String in Seasons.table()["order"]:
		var s: GameSession = _base()
		_bury(s, s.heroes[5], 1)
		Seasons._begin(s, id)
		s.wait_until_dawn()
		var t: GameSession = _again(s)
		for i: int in 3:
			for one: GameSession in [s, t]:
				one.decision = {}
				one.wait_until_dawn()
		check(bytes(s) == bytes(t), "%s goes on the same after a reload" % id)
	var old: Dictionary = _base().to_dict()
	old.erase("season")
	var s: GameSession = GameSession.from_dict(old)
	check(s.season.is_empty() and Seasons.kept(s) == 0 and Seasons.asks(s).get("id", "") == "season_begins", "a save from before seasons loads, and is asked like any other")


func _words() -> void:
	for id: String in Seasons.table()["order"]:
		var r: Dictionary = Seasons.row(id)
		for how: String in Seasons.HOW:
			check(str(r["ends"][how]).format({"have": 1, "of": 2, "who": "a", "walked": 3}).find("{") < 0 and str(r["memory"][how]) != "", "%s, %s: nothing left open in its words" % [id, how])
		check(Seasons.rules(id).size() == 2 and not "".join(Seasons.rules(id)).contains("{"), "%s has two rules, with their numbers" % id, str(Seasons.rules(id)))


# ------------------------------------------------------------------ the client

func _text(n: Node) -> String:
	var out: String = ""
	for l: Node in n.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			out += (l as Label).text + "\n"
	return out


func _pages() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: bool = g.autosave
	g.autosave = false
	var s: GameSession = _in("dark")
	s.season["done"] = [{"id": "road", "day": 9, "how": "part", "have": 20, "of": 30}]
	g.session = s
	var a: ArchiveOverlay = ArchiveOverlay.new()
	a.tab = "base"
	suite.root.add_child(a)
	await suite.process_frame
	var seen: String = _text(a)
	check(seen.contains("The Long Dark") and seen.contains("Day 1 of 14") and seen.contains(Seasons.progress(s)), "the page of the base says which season it is, and how it stands")
	check(seen.contains("The Open Road"), "and what the last ones were")
	a.free()
	var c: ChroniclePage = ChroniclePage.new()
	suite.root.add_child(c)
	await suite.process_frame
	check(_text(c).contains("The Open Road"), "the chronicle keeps them")
	c.free()
	check(Onboarding.goal(s).contains("The Long Dark"), "under the fairy stands what is being tried", Onboarding.goal(s))
	g.session = null
	g.autosave = kept
