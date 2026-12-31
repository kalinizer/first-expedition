extends TestCase
## What people want and how that changes, who minds a new star, and what looks on from inside the Tower.


func title() -> String:
	return "Ambitions change with a life, a new star has a price at home, and something offers gifts"


func run() -> void:
	_ambitions()
	_star()
	_watchers()
	_saved()
	finished = true


func _account(seed_value: int = 51) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.citadel.gold = 5000
	return s


func _plain(h: HeroData, traits: Array) -> void:
	h.personality_traits.assign(traits)
	h.memories.clear()


func _ambitions() -> void:
	var s: GameSession = _account()
	Ambition.dawn(s)
	check(s.heroes.all(func(h: HeroData) -> bool: return Ambition.of(s, h) != "" and Ambition.line(s, h) != ""), "everybody wants something")
	var all: Dictionary = {}
	for seed_value: int in 12:
		var t: GameSession = _account(100 + seed_value)
		Ambition.dawn(t)
		for h: HeroData in t.heroes:
			all[Ambition.of(t, h)] = true
	check(all.size() >= 5, "and not all the same", str(all.keys()))
	var h: HeroData = s.heroes[0]
	_plain(h, ["Competitive", "Hot-Blooded"])
	s.ambitions[h.hero_id] = {"id": "strong", "day": s.clock.day(), "n": 0, "had": [], "rest": 0}
	for who: String in ["Ann", "Bo", "Cy"]:
		h.remember({"kind": "left", "day": s.clock.day(), "floor": 2, "who": who, "who_id": who})
	Ambition.dawn(s)
	check(Ambition.of(s, h) == "strong", "nobody changes their mind within days")
	s.clock.hours += 24 * 12
	Ambition.dawn(s)
	check(Ambition.of(s, h) == "home", "three people left up there make somebody want something else", Ambition.of(s, h))
	check(str(s.notes).contains("used to want"), "and they say so")
	check(Ambition.parts(s, h, ids(s), 1, "")[0]["obey"] > 0 and Ambition.parts(s, h, [h.hero_id], 1, "").is_empty(), "it counts up there only when it has to do with them")
	s.ambitions[h.hero_id]["n"] = 5
	var trust: float = h.loyalty
	s.floors_cleared = 2
	s.start_expedition(1, ids(s, 4), h.hero_id)
	s.raid.outcome = "clear"
	var r: Dictionary = {"survivors": ids(s, 4), "first_clear": false}
	Ambition.after(s, r)
	check(Ambition.of(s, h) == "" and h.loyalty >= trust and (s.ambitions[h.hero_id]["had"] as Array).has("home"), "whoever gets there is glad")
	s.clock.hours += 24 * 5
	Ambition.dawn(s)
	check(not Ambition.of(s, h) in ["", "home"], "and wants something new a few days later", Ambition.of(s, h))


func _star() -> void:
	var s: GameSession = _account(52)
	for h: HeroData in s.heroes:
		_plain(h, ["Patient"])
		h.level = 10
		h.star_rank = 1
	Ambition.dawn(s)
	for h: HeroData in s.heroes:
		s.ambitions[h.hero_id]["id"] = "home"
	var up: HeroData = s.heroes[0]
	up.star_rank = 2
	for o: HeroData in s.heroes:
		for id: String in s.bonds.bonded_partners(up.hero_id):
			if o.hero_id == id:
				o.star_rank = 2
	AfterStar.promoted(s, up)
	check(AfterStar.asks(s).is_empty(), "nobody minds without a reason")
	var other: HeroData = null
	for o: HeroData in s.heroes:
		if o != up and not s.bonds.bonded_partners(up.hero_id).has(o.hero_id):
			other = o
	if other == null:
		return
	other.star_rank = 1
	_plain(other, ["Ambitious", "Proud"])
	AfterStar.promoted(s, up)
	var ask: Dictionary = AfterStar.asks(s)
	check(ask.get("id", "") == "star_envy" and ask["subject"] == other.hero_id and ask["friend"] == up.hero_id, "somebody who wanted it says so", str(ask))
	check(AfterStar.asks(s).is_empty(), "once")
	s._ask(ask)
	check(s.decision_choices().size() == 3 and not str(s.decision_choices()[0]["label"]).contains("{"), "with names in it", str(s.decision.get("text", "")))
	var trust: float = other.loyalty
	check(s.resolve_decision("next")["ok"] and other.loyalty > trust, "and hears an answer")
	up.star_rank = 3
	AfterStar.promoted(s, up)
	s.clock.hours += 24 * 5
	check(AfterStar.asks(s).is_empty() and s.star_news.is_empty(), "a week later it is no news any more")


func _watchers() -> void:
	var s: GameSession = _account(53)
	var h: HeroData = s.heroes[0]
	for by: String in Watchers.data()["watchers"]:
		var row: Dictionary = Watchers.row(by)
		check(row["price"] != "" and row["gift"] != "" and (row["takes"] as Array).all(func(t: String) -> bool: return (Tables.table("traits")["traits"] as Dictionary).has(t)), "%s names its price" % row["name"])
	_plain(h, ["Patient"])
	h.remember({"kind": "saw_die", "day": s.clock.day(), "floor": 2, "who": "Ann", "who_id": "ann"})
	s.watched = {"seen": {"who": h.hero_id, "by": "row", "friend": "Ann", "friend_id": "ann", "day": s.clock.day()}}
	var ask: Dictionary = Watchers.asks(s)
	s._ask(ask)
	check(s.decision.get("id", "") == "watcher" and not str(s.decision["text"]).contains("{") and str(s.decision["text"]).contains(Watchers.row("row")["price"]), "the price is said before anybody answers", str(s.decision.get("text", "")))
	check(s.resolve_decision("take")["ok"] and Watchers.gifts(s).has(h.hero_id), "and taken")
	check(not h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "saw_die"), "the price is paid: they do not remember")
	check(float(Watchers.parts(s, h)[0]["fear"]) < 0.0 and Watchers.line(s, h) != "", "and so is the gift given")
	check(Watchers.asks(s).is_empty(), "then it is quiet")
	s.clock.hours += 24 * 15
	s._ask(Watchers.asks(s))
	check(s.decision.get("id", "") == "watcher_end" and s.resolve_decision("rid")["ok"] and Watchers.gifts(s).is_empty() and h.fatigue >= 40.0, "somebody can be rid of it, and is worn out")
	Watchers._take(s, h, "ledger", {"lost": "", "lost_id": ""}, "took")
	s.citadel.gold = 20
	Watchers.dawn(s)
	check(s.citadel.gold == 8 and not Watchers.parts(s, h).is_empty(), "the count is paid every morning")
	Watchers.dawn(s)
	check(s.citadel.gold == 8 and Watchers.parts(s, h).is_empty(), "without gold there is no gift that day")
	Watchers._take(s, h, "voice", {"lost": "", "lost_id": ""}, "took")
	h.loyalty = 36.5
	for i: int in 9:
		Watchers.dawn(s)
	near(h.loyalty, 35.0, "the voice takes trust only down to a point")
	h.loyalty = 20.0
	Watchers.dawn(s)
	near(h.loyalty, 20.0, "and gives none")
	var likes: HeroData = s.heroes[1]
	_plain(likes, ["Reckless"])
	for id: String in [h.hero_id, likes.hero_id]:
		Watchers.gifts(s).erase(id)
		Watchers.answered(s, {"watcher": "own"}, {"values": {"by": "window", "lost": "", "lost_id": ""}}, s.hero(id))
	check(Watchers.gifts(s).has(likes.hero_id) and not Watchers.gifts(s).has(h.hero_id), "left to them, everybody answers by who they are")


func _saved() -> void:
	var s: GameSession = _account(54)
	Ambition.dawn(s)
	Watchers._take(s, s.heroes[0], "lamp", {"lost": "", "lost_id": ""}, "took")
	AfterStar.promoted(s, s.heroes[1])
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(bytes(t) == bytes(s), "all of it goes into a save")
	var d: Dictionary = s.to_dict()
	for k: String in ["ambitions", "watched", "star_news"]:
		d.erase(k)
	var old: GameSession = GameSession.from_dict(d)
	check(Ambition.line(old, old.heroes[0]) == "" and Watchers.asks(old).is_empty() and AfterStar.asks(old).is_empty(), "an account from before is asked nothing")
	Ambition.dawn(old)
	check(Ambition.line(old, old.heroes[0]) != "", "and finds out in the morning what they want")
