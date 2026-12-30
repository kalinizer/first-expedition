extends TestCase
## The stories of a world. See core/world/Saga.gd.


func title() -> String:
	return "Every world has a truth of its own"


func run() -> void:
	_plans()
	_through()
	_death()
	finished = true


## A sentence without its names, to see how much two worlds share.
func _bare(plan: Dictionary) -> String:
	return "%s|%s" % [plan["truth"]["truth"], plan["shape"]]


func _plans() -> void:
	var truths: Dictionary = {}
	var shapes: Dictionary = {}
	var bad: Array[String] = []
	for i: int in 300:
		var w: Dictionary = OneWorld.generate(9000 + i)
		var p: Dictionary = Saga.plan(9000 + i, w)
		if i < 5:
			check(var_to_bytes(p) == var_to_bytes(Saga.plan(9000 + i, OneWorld.generate(9000 + i))), "seed %d tells the same story again" % (9000 + i))
			print("      ", p["truth"]["truth"])
		truths[_bare(p)] = true
		shapes[p["shape"]] = int(shapes.get(p["shape"], 0)) + 1
		var ids: Dictionary = {}
		for id: String in p["stories"]:
			var story: Dictionary = p["stories"][id]
			ids[story["id"]] = true
			var v: Dictionary = (story["v"] as Dictionary).merged({"subject": "A", "friend": "B", "need": 1, "left": 1, "floor": 1, "left_plain": 5})
			var all: Array = [story["title"], str(story["end"]).format(v)]
			for st: Dictionary in story["steps"]:
				all.append_array([str(st["text"]).format(v), str(st["found"]).format(v), str(Saga.table()["goals"][st["goal"]]["task"]).format(v)])
			for e: Dictionary in story["ends"]:
				all.append_array([str(e["label"]).format(v), str(e["hint"]).format(v), str(e["after"]).format(v)])
			for line: String in all:
				if line.contains("{") or line.contains("}") or line.contains("  "):
					bad.append(line)
		if ids.size() != (p["stories"] as Dictionary).size():
			bad.append("twice the same story in one world")
	check(bad.is_empty(), "every sentence has its names", "" if bad.is_empty() else bad[0])
	same(truths.size(), 300, "300 worlds, 300 truths")
	same(shapes.size(), (Saga.table()["shapes"] as Array).size(), "and every shape of story comes up: %s" % shapes)


func _account(seed_value: int) -> GameSession:
	var s: GameSession = GameSession.create(seed_value, "Standard", true)
	s.citadel.gold = 50000
	s.citadel.gems = 5000
	for i: int in 6:
		s.summon("normal")
	calm(s)
	s.floors_cleared = 20
	return s


## Goes home with everybody, so many times.
func _won(s: GameSession) -> void:
	Saga.after(s, {"outcome": "clear", "floor": 20, "dead": [], "survivors": s.heroes.map(func(h: HeroData) -> String: return h.hero_id), "rows": [{"kills": 10}]})


func _day(s: GameSession) -> void:
	s.clock.hours += 24
	for h: HeroData in s.heroes:
		h.loyalty = minf(100.0, h.loyalty + 5.0)
		h.level = mini(h.level_cap(), h.level + 1)
	Saga.dawn(s)


func _through() -> void:
	for seed_value: int in [51, 52, 53, 54]:
		var s: GameSession = _account(seed_value)
		var gave: int = 0
		var days: int = 0
		while days < 160 and not Saga.finished(s, Saga.MAIN):
			days += 1
			_day(s)
			_won(s)
			var q: Dictionary = Saga.asks(s)
			if not q.is_empty():
				s._ask(q)
				check(not str(s.decision["text"]).contains("{") and s.decision_choices().size() == 3, "seed %d asks: %s" % [seed_value, s.decision["title"]], str(s.decision["text"]))
				check(s.resolve_decision("c%d" % (gave % 3))["ok"], "and takes an answer")
				gave += 1
			if days == 20:
				var again: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
				check(again.saga == s.saga and var_to_bytes(Saga.of(again)) == var_to_bytes(Saga.of(s)), "saved and loaded half way")
				s = again
		check(Saga.finished(s, Saga.MAIN), "seed %d: the truth is out after %d days, %d stories ended" % [seed_value, days, gave])
		check(gave >= 2, "the lands had something to say as well")


func _death() -> void:
	var s: GameSession = _account(77)
	_day(s)
	_day(s)
	var o: Dictionary = Saga.open(s, Saga.MAIN)
	var h: HeroData = s.hero(o["who"])
	s.memorial.fallen.append({"hero_id": h.hero_id, "name": h.hero_name, "day": s.clock.day()})
	s.heroes.erase(h)
	Saga.dawn(s)
	o = Saga.open(s, Saga.MAIN)
	check(o.is_empty() or s.hero(o["who"]) != null, "somebody living has taken it over")
	check(Saga.told(s, Saga.MAIN).any(func(t: Dictionary) -> bool: return str(t["text"]).begins_with(h.given_name())), "and the dead one is named")
	s.heroes.clear()
	Saga.dawn(s)
	check(true, "an empty house does not break it")
	var old: GameSession = account(5, 3)
	old.one_world = false
	Saga.dawn(old)
	check(old.saga.is_empty(), "an account from before one seed was one world has none")
