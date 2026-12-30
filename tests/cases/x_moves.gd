extends TestCase
## What the sides of a world do by themselves. See Moves.gd.


func title() -> String:
	return "The sides go on without the Master"


func run() -> void:
	_months()
	_stopped()
	_whose()
	_older()
	finished = true


func _account(root: int, floors: int, level: int = 12) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gold = 90000
	s.citadel.gems = 90000
	s.citadel.levels["barracks"] = 3
	for i: int in 7:
		s.summon("normal")
	calm(s)
	for h: HeroData in s.heroes:
		raise_to(h, level)
		h.loyalty = 70.0
	s.floors_cleared = floors
	s.decision = {}
	return s


func _months() -> void:
	var seen: Dictionary = {}
	var ends: Dictionary = {}
	var bad: Array[String] = []
	var count: int = 0
	for i: int in 24:
		var s: GameSession = _account(8100 + i, 4 + i)
		var a: Dictionary = Lore.annals(s)
		for e: Dictionary in a["events"]:
			if i % 3 != 0 or not e["hidden"]:
				Lore.tell(s, e["n"], e["by"])
		var sides: Array = a["sides"].keys()
		Lore.please(s, sides[i % sides.size()], 5)
		Lore.please(s, sides[(i + 2) % sides.size()], -6)
		Lore.list(s, "dead").append(a["sides"][sides[(i + 2) % sides.size()]]["lead"])
		var twin: GameSession = null
		for day: int in 120:
			s.clock.hours += 24
			s.citadel.rations = 40.0
			var was: int = Lore.list(s, "log").size()
			Moves.dawn(s)
			if day == 40:
				twin = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
			elif twin != null:
				twin.clock.hours += 24
				twin.citadel.rations = 40.0
				Moves.dawn(twin)
			var p: Dictionary = Moves.plan(s)
			if not p.is_empty():
				var text: String = Moves.line(s, p["floor"])
				if text == "" or text.contains("{") or not (int(p["floor"]) in range(1, s.highest_open_floor() + 1)):
					bad.append("plan %s: %s" % [p, text])
			for l: Dictionary in Lore.list(s, "log").slice(was):
				if str(l["text"]).contains("{") or str(l["text"]).contains("  "):
					bad.append(l["text"])
				if i == 7 and day < 60:
					print("      day %d. %s" % [l["day"], l["text"]])
			for side: String in sides:
				if Moves.power(s, side) < 1 or Moves.power(s, side) > 8 or Moves.about(s, side).contains("{") or Moves.friends(s, side).has(side):
					bad.append("%s: %s" % [side, Moves.about(s, side)])
		if var_to_str(twin.lore) != var_to_str(s.lore):
			bad.append("world %d went another way after loading" % s.root)
		var hidden: Array = Annals.hidden(a)
		var left: int = hidden.filter(func(e: Dictionary) -> bool: return not Lore.lost(s, e["n"])).size()
		if left < 0.6 * hidden.size():
			bad.append("world %d burned the truth away: %d of %d" % [s.root, left, hidden.size()])
		for id: String in Moves.book(s).get("used", []):
			seen[id] = int(seen.get(id, 0)) + 1
			count += 1
		ends[str((Moves.book(s).get("held", {}) as Dictionary).keys()) + str(Moves.book(s).get("used", []))] = true
	check(bad.is_empty(), "24 worlds live 120 days each, and every line can be read", "\n       ".join(bad.slice(0, 6)))
	same(seen.size(), Moves.table()["moves"].size(), "all %d things happen by themselves: %s" % [Moves.table()["moves"].size(), seen])
	same(ends.size(), 24, "and no two worlds went the same way")
	check(count / 24.0 > 10.0 and count / 24.0 < 32.0, "about %.0f things in 120 days" % (count / 24.0))


func _fight(s: GameSession, f: int) -> Dictionary:
	var five: Array[String] = []
	five.assign(s.heroes.slice(0, 5).map(func(h: HeroData) -> String: return h.hero_id))
	if not s.start_expedition(f, five, five[0])["ok"]:
		return {}
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
	return s.finish_expedition()["report"]


## Winning the floor stops it, and nothing else does.
func _stopped() -> void:
	for id: String in ["take", "burn", "silence", "cut"]:
		var done: bool = false
		for i: int in 40:
			var s: GameSession = _account(8300 + i, 5, 28)
			for e: Dictionary in Lore.annals(s)["events"]:
				Lore.tell(s, e["n"], e["by"])
			if id == "cut":
				for side: String in Lore.annals(s)["sides"]:
					Lore.please(s, side, -6)
			var could: Array = Moves.able(s).filter(func(m: Dictionary) -> bool: return m["id"] == id and int(m["floor"]) in [1, 2, 3, 4])
			if could.is_empty():
				continue
			var m: Dictionary = could[0]
			m["name"] = "Orvu"
			m["until"] = s.clock.day() + 3
			s.lore["moves"] = {"n": 1, "last": 0, "plan": m}
			var side: String = str(m["b"])
			var before: int = Lore.standing(s, side) if side != "" else 0
			var r: Dictionary = _fight(s, m["floor"])
			if r.is_empty() or r["outcome"] != "clear":
				continue
			done = Moves.plan(s).is_empty() and Moves.holder(s, m["floor"]) != (m["a"] if id == "take" else "") and (r["lore"] as Array).any(func(l: Dictionary) -> bool: return l["how"] == "errand") \
				and (side == "" or Lore.standing(s, side) > before) and (id not in ["burn", "silence"] or Lore.proven(s, m["event"]))
			break
		check(done, "a floor won in time stops it: " + id)
	var s: GameSession = _account(8350, 5)
	var could: Array = Moves.able(s).filter(func(m: Dictionary) -> bool: return m["id"] == "take")
	s.lore["moves"] = {"n": 1, "last": 0, "plan": (could[0] as Dictionary).merged({"until": s.clock.day() + 1, "name": ""})}
	s.clock.hours += 24
	Moves.dawn(s)
	check(not Moves.plan(s).is_empty(), "the last day still counts")
	s.clock.hours += 24
	Moves.dawn(s)
	check(Moves.plan(s).is_empty(), "and the day after it is over one way or the other")


## A floor that changed hands looks like whoever has it now, and stays the same for a fight that has begun.
func _whose() -> void:
	var s: GameSession = _account(8400, 9, 24)
	var a: Dictionary = Lore.annals(s)
	var changed: int = 0
	for f: int in range(1, 10):
		var at: Dictionary = Remnants.place(s.root, f)
		if at["role"] == "boss":
			continue
		var was: String = var_to_str(s.floor_preview(f).enemy_squad_definitions)
		for side: String in a["sides"]:
			if side == at["holder"]:
				continue
			s.lore["moves"] = {"held": {str(f): {"side": side, "day": 3}}, "plan": {}}
			changed += int(var_to_str(s.floor_preview(f).enemy_squad_definitions) != was)
			if not Lore.lines(s, f)[1].containsn(Lore.side_name(s, side)):
				check(false, "the page names who holds Floor %d now" % f, Lore.lines(s, f)[1])
	check(changed >= 5, "%d of the floors taken looked different for it" % changed)
	s.lore["moves"] = {"held": {"3": {"side": a["sides"].keys()[1], "day": 3}}, "plan": {}, "pacts": [[a["sides"].keys()[1], a["sides"].keys()[2]]]}
	Lore.please(s, a["sides"].keys()[2], -6)
	check(Lore.mood(s, 3)["hostile"], "whoever signed with your enemy is one")
	Lore.please(s, a["sides"].keys()[1], 6)
	check(not Lore.mood(s, 3)["hostile"], "unless they are your friend")
	var r: Dictionary = _fight(s, 3)
	s.lore["moves"]["held"] = {}
	var sim: CombatSimulator = Rewatch.open(s)
	while sim.outcome == "" and sim.ticks < 9000:
		sim.tick()
	check(not r.is_empty() and Rewatch.same(s, sim), "a fight is watched again with those who held the floor then")


func _older() -> void:
	var s: GameSession = _account(8500, 6)
	s.lived = false
	s.lore = {}
	for i: int in 30:
		s.clock.hours += 24
		Moves.dawn(s)
	check(s.lore.is_empty() and Moves.plan(s).is_empty() and Moves.line(s, 4) == "", "nothing moves in an account without a history")
	var t: GameSession = _account(8501, 6)
	t.lore = {"told": {}, "stand": {"s0": -4}}
	for i: int in 30:
		t.clock.hours += 24
		Moves.dawn(t)
	check(int(Moves.book(t).get("n", 0)) > 3, "an account that began before this picks it up")
