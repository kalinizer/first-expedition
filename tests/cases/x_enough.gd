extends TestCase
## People worn down by the job: who asks, who has to be told, the last time up, and whoever takes their place.


func title() -> String:
	return "Enough: worn out, one last time, and somebody in their place"


func run() -> void:
	_wear()
	_who_says_it()
	_stopping()
	_heard_among_the_dead()
	_the_heir()
	_sent_on()
	_last_time_home()
	_last_time_dead()
	_asked_back()
	_newcomers()
	_page_and_fight()
	_houses()
	_teaching()
	_saved()
	_the_dead_are_quoted()
	finished = true


func _base(level: int = 9) -> GameSession:
	var s: GameSession = account(6100, 7)
	calm(s)
	s.bonds.ties.clear()
	s.decision = {}
	s.clock.hours += 24 * 20
	for h: HeroData in s.heroes:
		h.personality_traits.assign(["Cautious"])
		h.arrived_day = 1
		h.memories.clear()
	raise_to(s.heroes[0], level)
	s.heroes[0].expeditions = int(Enough.table()["worn"])
	return s


func _ask(s: GameSession, id: String, choice: String) -> bool:
	var e: Dictionary = CourtyardEvents._find(id, s, DeterministicStream.new(1))
	if e.is_empty():
		return false
	e["id"] = id
	s.decision = e
	return s.resolve_decision(choice)["ok"]


func _houses() -> void:
	var s: GameSession = _base()
	var beds: int = s.beds_left()
	var people: int = s.heroes.size()
	s.heroes[0].feats["stopped"] = 3
	same(s.beds_left(), beds + 1, "whoever stops gives up their bed")
	same(s.heroes.size(), people, "and stays")
	for h: HeroData in s.heroes:
		h.feats["stopped"] = 3
	s.citadel.gold = 5000
	check(s.can_summon("normal") == "" and not s.overcrowded(), "a base full of them can still call somebody new")


func _teaching() -> void:
	var s: GameSession = _base(30)
	var h: HeroData = s.heroes[1]
	h.level = 5
	near(Enough.taught(s, h), 0.0, "nobody has the time to teach while they all go up")
	s.heroes[0].feats["stopped"] = 3
	near(Enough.taught(s, h), 0.25, "one who has stopped does")
	h.level = 18
	near(Enough.taught(s, h), 0.0, "but has nothing more to show somebody nearly as good")
	h.level = 5
	for o: HeroData in s.heroes:
		if o != h:
			o.feats["stopped"] = 3
	near(Enough.taught(s, h), 1.0, "and four are as good as six")
	h.expeditions = 10
	h.feats["patrols"] = 6
	same(Enough.wear(h), 7, "a patrol wears half as much as a new floor")


func _wear() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[1]
	h.expeditions = 4
	same(Enough.wear(h), 4, "every expedition wears")
	h.wound_count["deep_gash"] = 2
	same(Enough.wear(h), 6, "every wound too")
	h.lasting_marks.assign(["old_scar"])
	same(Enough.wear(h), 11, "and a lasting mark most of all")
	check(not Enough.worn(h) and Enough.worn(s.heroes[0]), "after enough of it they are worn out")
	var a: float = float(Enough.parts(s, s.heroes[0])[0]["power"])
	s.heroes[0].expeditions += 5
	var b: float = float(Enough.parts(s, s.heroes[0])[0]["power"])
	s.heroes[0].expeditions += 500
	check(a < 0.0 and b < a and is_equal_approx(float(Enough.parts(s, s.heroes[0])[0]["power"]), -float(Enough.table()["most"])), "it gets worse each time, up to a limit")


func _who_says_it() -> void:
	var s: GameSession = _base()
	same(CourtyardEvents._find("enough", s, DeterministicStream.new(1)).get("subject", ""), s.heroes[0].hero_id, "somebody worn out asks to stop")
	check(CourtyardEvents._find("cannot_stop", s, DeterministicStream.new(1)).is_empty(), "and nobody has to say it for them")
	s.heroes[0].personality_traits.assign(["Proud"])
	check(CourtyardEvents._find("enough", s, DeterministicStream.new(1)).is_empty(), "the proud do not ask")
	same(CourtyardEvents._find("cannot_stop", s, DeterministicStream.new(1)).get("subject", ""), s.heroes[0].hero_id, "somebody else tells you")


func _stopping() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	check(_ask(s, "enough", "stop") and Enough.stopped(h), "you can take the boots")
	same(Psyche.refuses_deployment(h), "They have stopped.", "then they do not go up")
	check(not s.start_expedition(1, [h.hero_id] as Array[String], h.hero_id)["ok"], "not even alone")
	check(s.heroes.has(h) and s.support_objection(h.hero_id) == "", "they stay, and can still hold the portal")
	check(CourtyardEvents._find("enough", s, DeterministicStream.new(1)).is_empty(), "nobody asks again")


## Where people die every day, the mornings are about them. The worn out have to be heard all the same.
func _heard_among_the_dead() -> void:
	var heard: int = 0
	for i: int in 10:
		var s: GameSession = account(6300 + i, 9)
		s.heroes[0].expeditions = int(Enough.table()["worn"])
		for day: int in 10:
			s.citadel.rations = 100.0
			if day % 2 == 0 and s.heroes.size() > 6:
				var h: HeroData = s.heroes[-1]
				s.memorial.record_death(h, "x", s.clock.day(), "Killed by a goblin, Floor 2", 2, {"killer": "goblin", "mourners": s._grieve(h, "")})
				s._remove(h)
				s.bonds.forget(h.hero_id)
			s.wait_until_dawn()
			if str(s.decision.get("id", "")) in ["enough", "cannot_stop"]:
				heard += 1
				break
			if not s.decision.is_empty():
				for c: Dictionary in s.decision_choices():
					if s.choice_problem(c) == "" and s.resolve_decision(c["id"])["ok"]:
						break
	check(heard >= 8, "somebody worn out is heard within ten days, also where people keep dying (%d of 10)" % heard)


func _the_heir() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	var pupil: HeroData = s.heroes[3]
	raise_to(s.heroes[2], 4)
	same(Enough.heir(s, h), s.heroes[2], "whoever is nearest to it takes their place")
	s.bonds.bind(h, s.heroes[4], "bonded", "t", "t")
	same(Enough.heir(s, h), s.heroes[4], "a friend sooner than that")
	pupil.lessons = {"id": h.hero_id, "name": h.given_name(), "what": h.main_skill(), "hours": 3, "day": 1, "art": "", "learned": 0, "given": "", "past": false}
	same(Enough.heir(s, h), pupil, "their own pupil before anybody")
	var from: int = pupil.level
	_ask(s, "enough", "stop")
	same(pupil.level, from + ceili((h.level - from) * 0.5), "and makes up half of what lies between them")
	check(s.memory_lines(pupil.hero_id)[0].contains(h.given_name()), "and does not forget who it was")
	for o: HeroData in s.heroes:
		o.level = h.level
	check(Enough.heir(s, h) == null, "nobody learns it from somebody they are level with")


func _sent_on() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	var loyal: float = h.loyalty
	check(_ask(s, "enough", "on") and h.loyalty < loyal and Psyche.refuses_deployment(h) == "", "you can send them on, and they will go")
	check(not Enough.due(h), "they do not ask again the next morning")
	h.expeditions += int(Enough.table()["again"])
	check(Enough.due(h), "but after some more of it they do")
	s.memorial.record_death(h, "x", s.clock.day() - 2, "Killed by a goblin, Floor 2", 2, Enough.for_the_wall(h))
	s._remove(h)
	check(not CourtyardEvents._find("sent_on_dead", s, DeterministicStream.new(1)).is_empty(), "and if it kills them, somebody says so")
	s.memorial.fallen[-1].erase("asked")
	check(CourtyardEvents._find("sent_on_dead", s, DeterministicStream.new(1)).is_empty(), "nobody is blamed for what was not known, nor in an older save")


## One last expedition with somebody worn out in it, fought or decided here.
func _last(dies: bool) -> GameSession:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	_ask(s, "enough", "last")
	s.start_expedition(1, ids(s), h.hero_id)
	if dies:
		for u: CombatUnit in s.raid.units:
			if u.hero == h:
				s.raid._kill_hero(u, "Goblin Raider")
	s.raid.outcome = "clear"
	s.finish_expedition()
	return s


func _last_time_home() -> void:
	var before: GameSession = _base()
	_ask(before, "enough", "last")
	var h: HeroData = before.heroes[0]
	var parts: Array = Enough.parts(before, h)
	check(Psyche.refuses_deployment(h) == "" and parts.size() == 2 and float(parts[1]["fear"]) < 0.0 and float(parts[1]["power"]) > 0.0, "one last time: steadier, and hits harder")
	check(not Enough.due(h), "it is settled")
	var s: GameSession = _last(false)
	h = s.heroes[0]
	check(Enough.stopped(h) and not Enough.last_time(h), "whoever comes home from it has stopped")
	check(h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "last_time"), "and remembers it")


func _last_time_dead() -> void:
	var s: GameSession = _last(true)
	var f: Dictionary = s.memorial.fallen[-1]
	check(bool(f["last_time"]) and str(f["how"]).ends_with(str(Enough.table()["text"]["died"])), "whoever does not come home from it: the wall says it was to be the last", str(f["how"]))


func _asked_back() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	check(not s.ask_back(h.hero_id)["ok"], "nobody who still goes up has to be asked back")
	_ask(s, "enough", "stop")
	h.loyalty = 20.0
	check(not s.ask_back(h.hero_id)["ok"], "somebody who does not trust you stays at home")
	h.loyalty = 80.0
	check(s.ask_back(h.hero_id)["ok"] and Psyche.refuses_deployment(h) == "" and h.loyalty < 80.0, "somebody who does goes up once more, and it costs you")
	check(Enough.last_time(h) and not s.ask_back(h.hero_id)["ok"], "once")


func _newcomers() -> void:
	var s: GameSession = _base()
	var young: HeroData = s.heroes[5]
	young.arrived_day = s.clock.day() - 2
	check(Enough.parts(s, young).is_empty(), "nobody has told them anything yet")
	_ask(s, "enough", "stop")
	check(float(Enough.parts(s, young)[0]["fear"]) < 0.0, "newcomers are steadier when somebody who has stopped is there to ask")
	check(Enough.parts(s, s.heroes[6]).is_empty(), "those who have been here for long know it themselves")


func _page_and_fight() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	h.expeditions -= 1
	var page: Dictionary = Bearing.sway(s, h, ids(s), 1, h.hero_id)
	s.start_expedition(1, ids(s), h.hero_id)
	for u: CombatUnit in s.raid.units:
		if u.hero == h:
			same(u.sway.get("why", []), page["why"], "the page before the doors says what the fight then uses, on the very edge too")


func _saved() -> void:
	var s: GameSession = _base()
	_ask(s, "enough", "stop")
	s.ask_back(s.heroes[0].hero_id)
	same(bytes(GameSession.from_dict(bytes_to_var(bytes(s)))), bytes(s), "stopping and being asked back survive saving")


func _the_dead_are_quoted() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[1]
	s.memorial.record_death(h, "x", s.clock.day() - 10, "Killed by a goblin, Floor 2", 2, {"last_words": ""})
	s._remove(h)
	check(CourtyardEvents._find("quoted", s, DeterministicStream.new(1)).is_empty(), "nobody quotes somebody who said nothing")
	s.memorial.fallen[-1]["last_words"] = "Is everyone out?"
	var e: Dictionary = CourtyardEvents._find("quoted", s, DeterministicStream.new(1))
	check(str(Chains.row("quoted")["text"]).format(e["values"]).contains("Is everyone out?"), "their last words are said again, word for word")
	_ask(s, "quoted", "let")
	s.clock.hours += 24 * 21
	check(str(Chains.row("quoted_two")["text"]).format(Chains.due(s, s.clock.day()).get("values", {})).contains("Is everyone out?"), "and weeks later by people who never met them")
