extends TestCase
## What people expect of the Master, and what they do about it before the Master decides. See Reading.gd.


func title() -> String:
	return "They read the Master"


func run() -> void:
	_counting()
	_acting()
	_fights()
	_fair()
	_hiding()
	_offer()
	_arriving()
	_kept()
	finished = true


func _account(root: int, people: int = 7, level: int = 12) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gold = 90000
	s.citadel.gems = 90000
	s.citadel.levels["barracks"] = 3
	for i: int in people:
		s.summon("normal")
	calm(s)
	for h: HeroData in s.heroes:
		raise_to(h, level)
		h.loyalty = 60.0
		h.reads.clear()
	s.floors_cleared = 5
	s.decision = {}
	return s


func _all(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	out.assign(s.heroes.map(func(h: HeroData) -> String: return h.hero_id))
	return out


func _light() -> String:
	return "fractured_rib"


func _counting() -> void:
	var s: GameSession = _account(9100)
	var h: HeroData = s.heroes[0]
	var home: HeroData = s.heroes[1]
	Reading.seen(s, "back", false, [h.hero_id])
	same(Reading.expects(h, "back"), "", "once is not a habit")
	Reading.seen(s, "back", false, [h.hero_id])
	same(Reading.expects(h, "back"), "bad", "twice is, for whoever was there")
	same(Reading.expects(home, "back"), "", "and not yet for whoever only heard of it")
	for i: int in 4:
		Reading.seen(s, "back", false, [h.hero_id])
	same(Reading.expects(home, "back"), "bad", "who believes it later")
	var trust: float = h.loyalty
	var acts: int = 0
	while Reading.expects(h, "back") == "bad" and acts < 10:
		Reading.seen(s, "back", true, [h.hero_id])
		acts += 1
	check(acts <= 2, "six times wrong is doubted after %d times right" % acts)
	check(h.loyalty > trust, "and being wrong about you is worth something", "%s to %s" % [trust, h.loyalty])
	while Reading.expects(h, "back") != "good" and acts < 12:
		Reading.seen(s, "back", true, [h.hero_id])
		acts += 1
	check(acts <= 5, "the opposite is believed after %d" % acts)
	trust = h.loyalty
	Reading.seen(s, "back", false, [h.hero_id])
	check(h.loyalty < trust, "a disappointment costs more than it would have")
	for i: int in 200:
		Reading.dawn(s)
	same(Reading.expects(h, "back"), "", "and in the end everything is forgotten")
	check(Reading.at_the_door(s, _all(s)).is_empty(), "a door with nobody sure of anything says nothing")


func _acting() -> void:
	var s: GameSession = _account(9110)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	s.bonds.bind(a, b, "bonded", "Blood", "")
	var bad: Array[String] = []
	for habit: String in Reading.table()["habits"]:
		for good: bool in [true, false]:
			a.reads = {habit: [3.0 if good else 0.0, 0.0 if good else 3.0, 1, 3]}
			var how: String = Reading.expects(a, habit)
			if how == "":
				continue
			var why: Array[String] = s.reasons(a.hero_id, _all(s).slice(0, 5), 3, a.hero_id)
			var on_page: Array[Dictionary] = Reading.about(a)
			if not why.any(func(t: String) -> bool: return t.begins_with("Thinks")) or on_page.is_empty() or "".join(why).contains("{") or str(on_page[0]).contains("{who") or Reading.line(a, Reading.sure(a)[0]).contains("{"):
				bad.append("%s %s: %s %s" % [habit, good, why, on_page])
			print("      %s %s | %s" % [Reading.line(a, Reading.sure(a)[0]), on_page[0]["why"], why.filter(func(t: String) -> bool: return t.begins_with("Thinks"))])
	check(bad.is_empty(), "everything they do about it can be read, and why", "\n       ".join(bad))
	a.reads = {}
	var none: Dictionary = Bearing.sway(s, a, _all(s).slice(0, 5), 3)
	a.reads = {"back": [0.0, 4.0, 1, 4], "wait": [0.0, 4.0, 1, 4], "word": [0.0, 5.0, 1, 5]}
	var some: Dictionary = Bearing.sway(s, a, _all(s).slice(0, 5), 3)
	check(some["obey"] < none.get("obey", 0.0), "it reaches the fight", "%s against %s" % [some, none])
	same(some["why"].filter(func(t: String) -> bool: return t.begins_with("Thinks")).size(), 2, "never more than two of them at once")
	if s.bonds.bonded_partners(a.hero_id).has(b.hero_id):
		a.reads = {"back": [0.0, 4.0, 1, 4]}
		check((Bearing.sway(s, a, [a.hero_id, b.hero_id], 3)["guard"] as Array).has(b.hero_id), "whoever expects no portal stays with their friend")
	else:
		check(false, "two people are friends for this test")


func _go(s: GameSession, f: int, evac_at: int = -1, ids: Array = []) -> Dictionary:
	var five: Array[String] = []
	five.assign(ids if not ids.is_empty() else _all(s).slice(0, 5))
	var out: Dictionary = s.start_expedition(f, five, five[0])
	if not out["ok"]:
		return out
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
		if evac_at >= 0 and s.raid.ticks >= evac_at and not s.raid.ctl.evac_called:
			s.raid.ctl.ce = 100.0
			s.emergency_evacuate()
	return s.finish_expedition()


## Not calling them back only counts against the Master where calling them back would have made sense.
func _fair() -> void:
	for t: Array in [["clear", 1, false, "one death in a fight that was won"], ["clear", 2, true, "two deaths and still going on"], ["wipe", 1, true, "a death in a fight that was lost"], ["clear", 0, false, "nobody died"]]:
		var s: GameSession = _account(9125, 7, 24)
		var five: Array[String] = []
		five.assign(_all(s).slice(0, 5))
		s.start_expedition(3, five, five[0])
		var line: Array = range(int(t[1])).map(func(i: int) -> Dictionary: return {"at": 9.0, "kind": "death", "hero": five[4 - i], "name": "X", "killer": "Raider"})
		Reading.after(s, {"survivors": five.slice(0, 3), "timeline": line, "outcome": t[0], "floor": 3, "injured": {}})
		same(s.hero(five[0]).reads.has("back"), t[2], t[3])


func _fights() -> void:
	var s: GameSession = _account(9120, 7, 24)
	var r: Dictionary = _go(s, 3, 60)
	check(r["ok"] and r["report"]["outcome"] == "evacuated", "a squad is called back", str(r.get("reason", "")))
	var h: HeroData = s.hero(r["report"]["survivors"][0])
	check(float(h.reads["back"][0]) == 1.0 and h.reads.has("wait"), "and counts that", str(h.reads))
	# somebody hurt goes while others are well
	var t: GameSession = _account(9121, 8, 24)
	t.heroes[0].add_injury(_light(), Wounds.LIGHT)
	r = _go(t, 1)
	if r["ok"] and not (r["report"]["survivors"] as Array).is_empty():
		var w: HeroData = t.hero(r["report"]["survivors"][0])
		check(float(w.reads.get("hurt", [0, 0])[1]) >= 1.0, "taking somebody hurt is seen", str(w.reads))
	else:
		check(false, "the hurt one went", str(r.get("reason", r)))
	# expecting it changes the fight, and a saved one goes on the same
	var u: GameSession = _account(9122, 7, 14)
	for o: HeroData in u.heroes:
		o.reads = {"back": [0.0, 5.0, 1, 5], "wait": [0.0, 5.0, 1, 5]}
	var five: Array[String] = []
	five.assign(_all(u).slice(0, 5))
	u.start_expedition(5, five, five[0])
	for i: int in 200:
		u.raid.tick()
	var twin: CombatSimulator = GameSession.from_dict(str_to_var(var_to_str(u.to_dict()))).raid
	for i: int in 200:
		twin.tick()
		u.raid.tick()
	same(Rewatch.mark(twin), Rewatch.mark(u.raid), "a fight they went into with that goes on the same after a save")
	# the wall
	var v: GameSession = _account(9123, 6, 2)
	for o: HeroData in v.heroes:
		o.reads = {"back": [5.0, 0.0, 1, 5]}
	r = _go(v, 6)
	check(r["ok"] and not v.memorial.fallen.is_empty() and str(v.memorial.fallen[0]["how"]).contains(Reading.words("wall_good")), "whoever waited for the portal has that on the wall",
		str(v.memorial.fallen[0].get("how", "")) if not v.memorial.fallen.is_empty() else str(r.get("reason", "")))


func _hiding() -> void:
	var s: GameSession = _account(9130)
	var h: HeroData = s.heroes[0]
	var light: String = _light()
	h.persistent_injuries.append(light)
	h.injury_hours[light] = 60.0
	h.injury_grade[light] = Wounds.LIGHT
	h.reads = {"hurt": [0.0, 3.0, 1, 3]}
	h.station = "infirmary"
	Reading.wounds(s, {"injured": {h.hero_id: light}})
	check(Reading.hides(h) and h.station != "infirmary", "whoever expects to be sent up hurt says that it is nothing")
	var before: float = float(h.reads["hurt"][0])
	check(s.assign_hero_to_station(h.hero_id, "infirmary")["ok"] and not Reading.hides(h) and float(h.reads["hurt"][0]) > before, "sending them to a cot shows that you saw it")
	h.station = "barracks"
	h.reads = {"hurt": [0.0, 3.0, 1, 3]}
	Reading.wounds(s, {"injured": {h.hero_id: light}})
	s.clock.hours += 24
	Reading.dawn(s)
	check(not Reading.hides(h) and h.station == "infirmary", "otherwise somebody finds out by the next morning")
	h.injury_grade[light] = Wounds.GRAVE
	h.reads = {"hurt": [0.0, 3.0, 1, 3]}
	Reading.wounds(s, {"injured": {h.hero_id: light}})
	check(not Reading.hides(h), "nobody hides a grave one")


func _offer() -> void:
	for pick: int in 3:
		var s: GameSession = _account(9140 + pick)
		var h: HeroData = s.heroes[0]
		var o: HeroData = s.heroes[1]
		var wound: String = _light()
		o.persistent_injuries.append(wound)
		o.injury_hours[wound] = 400.0
		o.injury_grade[wound] = Wounds.LIGHT
		h.reads = {"hurt": [0.0, 3.0, 1, 3]}
		h.fatigue = 0.0
		var q: Dictionary = Reading.asks(s)
		if pick == 0:
			check(not q.is_empty(), "somebody offers to go instead before they are asked")
		s._ask(q)
		check(not str(s.decision["text"]).contains("{"), "in words that can be read", s.decision["text"])
		check(s.resolve_decision("c%d" % pick)["ok"], "and can be answered: %d" % pick)
		if pick == 0:
			check(not s.offer.is_empty(), "nobody hurt goes up: they will hold you to it")
			var back: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
			same(var_to_str(back.offer), var_to_str(s.offer), "also after loading")
			s.clock.hours += 24 * 5
			Reading.dawn(s)
			check(s.offer.is_empty() and float(h.reads["word"][0]) >= 1.0, "four days later it counts as kept", str(h.reads))
			check(float(h.reads["hurt"][0]) > 0.0, "and as something they had not thought of you")
		check(Reading.asks(s).is_empty(), "nobody asks again the next morning")


func _arriving() -> void:
	var s: GameSession = _account(9150)
	for h: HeroData in s.heroes:
		h.reads = {"wait": [0.0, 6.0, 1, 6]}
	s.summon("normal")
	var new: HeroData = s.heroes[-1]
	check(float(new.reads.get("wait", [0, 0])[1]) > 0.5 and Reading.expects(new, "wait") == "", "a newcomer has heard, and is not sure yet", str(new.reads))
	Reading.seen(s, "wait", false, [new.hero_id])
	same(Reading.expects(new, "wait"), "bad", "one look is enough for them then")


func _kept() -> void:
	var s: GameSession = _account(9160)
	s.heroes[0].reads = {"back": [2.5, 1.0, 4, 2]}
	var back: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
	same(var_to_str(back.heroes[0].reads), var_to_str(s.heroes[0].reads), "it is all in the save")
	var d: Dictionary = s.to_dict()
	d.erase("offer")
	for h: Dictionary in d["heroes"]:
		h.erase("reads")
	var old: GameSession = GameSession.from_dict(d)
	check(old.heroes[0].reads.is_empty() and Reading.sure(old.heroes[0]).is_empty(), "somebody from an older save has not made up their mind")
