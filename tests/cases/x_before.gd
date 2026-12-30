extends TestCase
## People who knew each other before the light: found again at the gate, or asked for when they are already on the wall.

const TRIES: int = 160


func title() -> String:
	return "Known before: family at the gate, and those who came too late"


func run() -> void:
	_rows_are_whole()
	_the_living()
	_the_dead()
	_strangers()
	_family_grief()
	_told()
	_lied_to()
	_died_waiting()
	_saved()
	_how_often()
	finished = true


func _rows_are_whole() -> void:
	var seen: Dictionary = {}
	var whole: bool = true
	for r: Dictionary in Before.table()["rows"]:
		whole = whole and not seen.has(r["id"]) and r["side"] in ["with", "against"] and r["title"] != "" and r["what"] != "" and not (r["texts"] as Array).is_empty()
		for t: String in r["texts"]:
			whole = whole and t.contains("{a}") and t.contains("{b}")
		seen[r["id"]] = true
	check(whole and seen.size() >= 7, "every way of knowing somebody has a side, a title and words naming both")
	var always: bool = true
	for years: int in 40:
		always = always and not Before._fitting(years, "with").is_empty() and not Before._fitting(years, "against").is_empty()
	check(always, "whatever the years between two people, something can be true of them")


## Somebody new from the same town as the first one here, arriving as number i. The rest are from elsewhere.
func _pair(i: int, against: bool = false) -> GameSession:
	var s: GameSession = account(4100, 2)
	s.bonds.ties.clear()
	var h: HeroData = s.heroes[1]
	s.heroes[0].home_dimension_id = h.home_dimension_id
	s.heroes[0].faction_polarity = "Loyalist"
	h.faction_polarity = "Rebel" if against else "Loyalist"
	h.summon_index = 100 + i
	h.memories.clear()
	return s


func _the_living() -> void:
	var found: Dictionary = {}
	var right: bool = true
	var named: bool = true
	var ties: int = 0
	for i: int in TRIES:
		var s: GameSession = _pair(i, i % 2 == 0)
		var a: HeroData = s.heroes[0]
		var b: HeroData = s.heroes[1]
		Before.arrive(s, b)
		var t: Dictionary = s.bonds.between(a.hero_id, b.hero_id)
		if t.is_empty():
			continue
		ties += 1
		var r: Dictionary = Before.row(t["before"])
		found[r["id"]] = true
		var years: int = absi(a.age() - b.age())
		right = right and t["type"] == ("sworn_enemies" if i % 2 == 0 else "bonded") and years <= int(r.get("near", 999)) and years >= int(r.get("gap", 0)) \
			and not str(t["text"]).contains("{") and str(t["text"]).contains(a.given_name()) and str(t["text"]).contains(b.given_name())
		named = named and (Before.family_name(a.hero_name) == Before.family_name(b.hero_name)) == bool(r.get("house", false))
	check(right and found.size() >= 4, "two from one town can be family, promised, in debt or divided, as their ages and sides allow", str(found.keys()))
	check(named, "those from one house have one family name, and nobody else is given it")
	var long: GameSession = _pair(0)
	long.heroes[0].hero_name = "Fakaes mac Pudio"
	Before._one_name(long, long.heroes[1], long.heroes[0].hero_name, Before.row("house"))
	check(long.heroes[1].hero_name.ends_with(" mac Pudio") and long.heroes[1].hero_name.get_slice_count(" ") == 3, "also where a family name is two words", long.heroes[1].hero_name)
	near(float(ties) / TRIES, float(Before.table()["chance"]["living"]), "about as often as the table says", 0.12)


func _with_grave(i: int) -> GameSession:
	var s: GameSession = _pair(i)
	var dead: HeroData = s.heroes[0]
	s.memorial.record_death(dead, s.world_of(dead).world_name, s.clock.day(), "Killed by a goblin, Floor 2", 2)
	s._remove(dead)
	s.bonds.forget(dead.hero_id)
	return s


func _asking() -> GameSession:
	for i: int in TRIES:
		var s: GameSession = _with_grave(i)
		Before.arrive(s, s.heroes[0])
		if not s.heroes[0].memories.is_empty():
			return s
	return null


func _the_dead() -> void:
	var asked: int = 0
	var right: bool = true
	for i: int in TRIES:
		var s: GameSession = _with_grave(i)
		var h: HeroData = s.heroes[0]
		Before.arrive(s, h)
		for m: Dictionary in h.memories:
			asked += 1
			right = right and m["kind"] == "came_for" and m["who_id"] == s.memorial.fallen[0]["id"] and Before.row(m["before"])["side"] == "with" and not str(m["what"]).contains("{")
		right = right and s.bonds.ties.is_empty() and s.mourning.is_empty()
	check(right and asked > 0, "somebody can come for a person who is already on the wall, and does not know it yet")
	near(float(asked) / TRIES, float(Before.table()["chance"]["dead"]), "about as often as the table says", 0.12)
	var s: GameSession = _asking()
	check(s.memory_lines(s.heroes[0].hero_id)[0].contains(str(s.memorial.fallen[0]["name"]).get_slice(" ", 0)), "their page says who they asked for")


func _strangers() -> void:
	var none: bool = true
	for i: int in TRIES:
		var s: GameSession = _pair(i)
		s.heroes[0].home_dimension_id = s.heroes[1].home_dimension_id + 1
		Before.arrive(s, s.heroes[1])
		none = none and s.bonds.ties.is_empty() and s.heroes[1].memories.is_empty()
	check(none, "people from different towns have never met")
	var a: GameSession = _pair(3)
	var b: GameSession = _pair(3)
	Before.arrive(a, a.heroes[1])
	Before.arrive(b, b.heroes[1])
	same(a.bonds.ties, b.bonds.ties, "the same arrival on the same seed finds the same person")


func _family_grief() -> void:
	var s: GameSession = _pair(0, true)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	s.bonds.bind(a, b, "sworn_enemies", "A House Divided", "x")
	same(Grief.kind_of(s, a, b), "rival", "an enemy is mourned as an enemy")
	s.bonds.between(a.hero_id, b.hero_id)["before"] = "split"
	same(Grief.kind_of(s, a, b), "kin", "unless they grew up in the same house")
	s.bonds.between(a.hero_id, b.hero_id)["before"] = "gate"
	same(Grief.kind_of(s, a, b), "rival", "whoever shut the gate is no family")
	s.bonds.between(a.hero_id, b.hero_id)["before"] = "split"
	a.stress = 10.0
	var rows: Array[Dictionary] = Grief.spread(s, b)
	check(rows[0]["kind"] == "kin" and not str(rows[0]["line"]).contains("{") and a.stress > 10.0, "and it weighs on them", str(rows))
	same(s.grief_for[a.hero_id]["kind"], "kin", "they mourn family")


func _put(s: GameSession, id: String) -> void:
	var e: Dictionary = CourtyardEvents._find(id, s, DeterministicStream.derive(s.root, "EVENT", 5))
	e["id"] = id
	s.decision = e


func _told() -> void:
	var s: GameSession = _asking()
	var h: HeroData = s.heroes[0]
	_put(s, "asks_after")
	same(s.decision.get("subject", ""), h.hero_id, "one morning they ask you")
	var words: String = str(Chains.row("asks_after")["text"]).format(s.decision["values"])
	check(not words.contains("{") and words.contains(str(h.memories[0]["who"])), "by name", words)
	check(s.resolve_decision("tell")["ok"], "you can take them to the name")
	same(h.memories.map(func(m: Dictionary) -> String: return m["kind"]), ["too_late"], "then they know they came too late")
	check(int(s.mourning.get(h.hero_id, 0)) >= 96 and s.grief_for[h.hero_id]["id"] == s.memorial.fallen[0]["id"], "and mourn somebody who died before they arrived")
	check(s.threads.is_empty(), "nothing is left to come of it")
	check(CourtyardEvents._find("asks_after", s, DeterministicStream.derive(s.root, "EVENT", 5)).is_empty(), "and they do not ask twice")


func _lied_to() -> void:
	var s: GameSession = _asking()
	var h: HeroData = s.heroes[0]
	_put(s, "asks_after")
	s.resolve_decision("lie")
	same(h.memories[0]["kind"], "waits_for", "told a lie, they wait")
	check(s.mourning.is_empty() and s.threads.size() == 1, "without mourning, and it will come back")
	var brave: Array = Bearing.parts(s, h, ids(s), 1, h.hero_id).filter(func(p: Dictionary) -> bool: return str(p["text"]).contains("still up there"))
	check(brave.size() == 1 and float(brave[0]["fear"]) < 0.0, "they are braver for it, and the doors page says why", str(brave))
	s.clock.hours += 24 * 11
	var back: Dictionary = Chains.due(s, s.clock.day())
	same(back.get("id", ""), "asks_after_wall", "until they read the wall")
	check(not str(Chains.row("asks_after_wall")["text"]).format(back["values"]).contains("{"), "in whole sentences")
	s.decision = back
	s.resolve_decision("own")
	same(h.memories[0]["kind"], "lied_about", "that stays with them")
	check(int(s.mourning.get(h.hero_id, 0)) >= 96, "and the mourning begins then")
	var cold: Array = Bearing.parts(s, h, ids(s), 1, h.hero_id).filter(func(p: Dictionary) -> bool: return str(p["text"]).contains("let them wait"))
	check(cold.size() == 1 and float(cold[0]["obey"]) < 0.0, "they listen to you less from then on", str(cold))


func _died_waiting() -> void:
	var s: GameSession = _asking()
	var h: HeroData = s.heroes[0]
	_put(s, "asks_after")
	s.resolve_decision("lie")
	s.summon("normal")
	s.memorial.record_death(h, "x", s.clock.day(), "Killed by a goblin, Floor 2", 2)
	s._remove(h)
	s.clock.hours += 24 * 11
	var back: Dictionary = Chains.due(s, s.clock.day())
	same(back.get("id", ""), "asks_after_never", "whoever dies still waiting leaves somebody else to ask you about it")
	check(back.has("values") and not str(Chains.row("asks_after_never")["text"]).format(back["values"]).contains("{"), "in whole sentences", str(back))


func _saved() -> void:
	var s: GameSession = _asking()
	_put(s, "asks_after")
	s.resolve_decision("lie")
	var again: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	same(bytes(again), bytes(s), "a lie survives saving")
	var p: GameSession = _pair(0)
	p.bonds.bind(p.heroes[0], p.heroes[1], "bonded", "One House", "x")
	p.bonds.between(p.heroes[0].hero_id, p.heroes[1].hero_id)["before"] = "house"
	var q: GameSession = GameSession.from_dict(bytes_to_var(bytes(p)))
	check(Before.kin(q, q.heroes[0].hero_id, q.heroes[1].hero_id), "and so does a family")
	p.bonds.ties[0].erase("before")
	check(not Before.kin(p, p.heroes[0].hero_id, p.heroes[1].hero_id), "a tie from an older save is only what it was")


## In real accounts, with real arrivals. Rare enough to be told about, common enough to happen to you.
func _how_often() -> void:
	var with_one: int = 0
	var known: int = 0
	for n: int in 12:
		var s: GameSession = account(5200 + n, 14)
		var here: int = s.bonds.ties.filter(func(t: Dictionary) -> bool: return t.has("before")).size()
		known += here
		with_one += 1 if here > 0 else 0
	print("        known before: %d in 12 accounts of 14 people, %d accounts have one" % [known, with_one])
	check(with_one >= 5 and known <= 12 * 4, "most settlements of fourteen have somebody who knew somebody, and never everybody", "%d ties, %d accounts" % [known, with_one])
