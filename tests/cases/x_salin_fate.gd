extends TestCase
## Would they have died without the order? Luck of their own for everybody, what is written down about an order, and the counting:
## fair, the same twice, and unnoticed by the account.


func title() -> String:
	return "Was it my order?"


func _in(f: int, seed_value: int, on: Dictionary = {"fate": true}) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.floors_cleared = f - 1
	if not on.is_empty():
		s.salin = {"on": on.duplicate(), "book": SalinCore.empty(), "names": {}}
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func _fight(s: GameSession, orders: bool = true, until: int = FightRecord.LONGEST) -> void:
	var bot: TestBot = TestBot.new(s)
	while s.raid.outcome == "" and s.raid.ticks < until:
		s.raid.tick()
		if orders and s.raid.ticks % 6 == 0:
			bot._command(s.raid)


func _end(sim: CombatSimulator) -> Array:
	return [sim.outcome, sim.ticks, Rewatch.mark(sim)]


func _states(s: GameSession) -> Dictionary:
	return (s.raid.mind["salin"]["fate"]["luck"] as Dictionary).duplicate()


func run() -> void:
	_own_luck()
	_whom_it_came_to()
	_saved()
	_counted()
	_nothing_to_ask()
	_sentences()
	_off()
	finished = true


## One of them draws something else. In the same step nobody else's draws move, and with one luck for all they do.
func _own_luck() -> void:
	var s: GameSession = _in(3, 9132)
	var drew: int = 0
	var moved: int = 0
	var late: Array[int] = []
	while s.raid.outcome == "" and s.raid.ticks < 700:
		s.raid.tick()
		if s.raid.ticks % 25 != 0:
			continue
		var before: Dictionary = _states(s)
		var twin: GameSession = _again(s)
		var plain: GameSession = _again(s)
		var one: CombatUnit = s.raid.in_it(0)[0]
		twin.raid.mind["salin"]["fate"]["luck"][one.uid] = 12345 + s.raid.ticks
		for i: int in 3:
			twin.raid.tick()
			plain.raid.tick()
		for u: CombatUnit in s.raid.units:
			if u.uid == one.uid or not before.has(u.uid) or u.pos.distance_to(one.pos) < 6.0:
				continue
			drew += int(_states(plain)[u.uid] != before[u.uid])
			moved += int(_states(plain)[u.uid] != _states(twin)[u.uid])
		for uid: int in before:
			if s.raid.unit(uid).team == 1 and not late.has(uid):
				late.append(uid)
	check(drew >= 5, "people far away did draw in the steps looked at (%d times)" % drew)
	same(moved, 0, "and drew the same, whatever somebody else drew")
	var states: Array = _states(s).values()
	check(late.size() >= 3 and states.size() > 5, "whoever comes later has luck of their own too (%d)" % late.size())
	var twins: int = 0
	for i: int in states.size():
		twins += int(states.find(states[i]) != i)
	same(twins, 0, "no two the same")


func _whom_it_came_to() -> void:
	var s: GameSession = _in(1, 9111)
	_fight(s, false, 60)
	var sim: CombatSimulator = s.raid
	var all: Array = sim.in_it(0).map(func(u: CombatUnit) -> String: return u.hero.hero_id)
	for i: int in 5:                       # spread out, so that a circle can miss somebody
		sim.in_it(0)[i].pos = Vector2(2.0 + 0.4 * i, 2.0) if i < 3 else Vector2(sim.bp.size.x * 0.5, sim.bp.size.y - 1.5 - 0.4 * (i - 3))
	sim.ctl.ce = 100.0
	var out: Dictionary = s.issue_tactical_arrow(Vector2(2.4, 2.0), Vector2(6.0, 2.0))
	check(out["ok"], "an arrow is drawn", str(out))
	var sent: Array = (out["obeyed"] as Array).map(func(uid: int) -> String: return sim.unit(uid).hero.hero_id)
	sim.tick()
	var e: Dictionary = sim.log.filter(func(x: Dictionary) -> bool: return x["what"] == "arrow")[-1]
	same(e["who"], sent, "an arrow came to those who went, not to the rest")
	check(sent.size() in [1, 2, 3], "that was some of them (%d)" % sent.size())
	sim.ctl.ce = 100.0
	s.issue_tactical_arrow(Vector2(2.4, 2.0), sim.unit(4).pos)
	sim.tick()
	e = sim.log.filter(func(x: Dictionary) -> bool: return x["what"] == "arrow")[-1]
	check(e["who"].has(all[4]), "and to whoever stands where it points")
	for u: CombatUnit in sim.in_it(0):       # out of their mind: nobody can be sent
		u.panic = 9.0
	sim.ctl.ce = 100.0
	out = s.issue_tactical_arrow(Vector2(2.4, 2.0), Vector2(8.0, 5.0))
	sim.tick()
	e = sim.log.filter(func(x: Dictionary) -> bool: return x["what"] == "arrow")[-1]
	check(not (out["refused"] as Dictionary).is_empty() and (e["who"] as Array).is_empty(), "who refused was not sent anywhere", str([out, e]))
	sim.ctl.ce = 100.0
	s.hold_back(true)
	sim.tick()
	sim.ctl.ce = 100.0
	s.emergency_evacuate()
	sim.tick()
	for what: String in ["hold", "evac"]:
		var row: Array = sim.log.filter(func(x: Dictionary) -> bool: return x["what"] == what)
		check(row.size() == 1 and row[0]["who"] == all, "%s came to everybody" % what, str(row))


func _saved() -> void:
	var s: GameSession = _in(3, 9132)
	_fight(s, true, 900)
	var twin: GameSession = _again(s)
	same(_states(twin), _states(s), "everybody's luck is in the save")
	_fight(s)
	_fight(twin)
	same(_end(twin.raid), _end(s.raid), "saved in the middle it ends the same")


func _counted() -> void:
	var s: GameSession = _in(3, 9132)
	_fight(s)
	s.finish_expedition()
	var sim: CombatSimulator = Rewatch.open(s)
	while sim.outcome == "" and sim.ticks < FightRecord.LONGEST:
		sim.tick()
	check(Rewatch.same(s, sim), "looked at again it is the same fight, with luck of their own")
	var asked: Dictionary = s.last_fight["fate"]
	check(not asked.is_empty() and asked.size() < (s.report["dead"] as Array).size(), "some of the dead can be asked about, not all (%d of %d)" % [asked.size(), s.report["dead"].size()])
	var id: String = asked.keys()[0]
	var i: int = asked[id]["order"]
	check(s.last_fight["log"][i]["who"].has(id) and float(asked[id]["ago"]) <= 12.0, "the order had come to them shortly before")
	for j: int in range(i + 1, s.last_fight["log"].size()):
		var e: Dictionary = s.last_fight["log"][j]
		check(not (e.get("who", []) as Array).has(id), "and it was the last one") if e.has("who") else null
	var before: PackedByteArray = bytes(s)

	# from the moment of the order, with nothing changed, it is still the fight that was
	var w: Fate.Work = Fate.ask(s, id)
	check(w.result().is_empty() and not w.done, "nothing is known at first")
	while w._arm == "start" and not w.done:
		w.step(50.0)
	check(not w.failed, "the fight gets as far as the order")
	same(w._desks["with"].last_fight["raid"]["ticks"], int(s.last_fight["log"][i]["at"]), "it parts at that very step")
	sim = Rewatch.open(w._desks["with"])
	while sim.outcome == "" and sim.ticks < FightRecord.LONGEST:
		sim.tick()
	check(Rewatch.same(s, sim), "with the same luck and the order it is the real fight to the last mark")
	var gone: Array = (w._desks["with"].last_fight["log"] as Array).filter(func(e: Dictionary) -> bool: return not w._desks["without"].last_fight["log"].has(e))
	same(gone, [s.last_fight["log"][i]], "the other one lacks that order and nothing else")

	var longest: int = 0
	var slices: int = 0
	while not w.done:
		var t0: int = Time.get_ticks_usec()
		w.step(4.0)
		longest = maxi(longest, Time.get_ticks_usec() - t0)
		slices += 1
	var r: Dictionary = w.result()
	print("      %s in %d slices, the longest %.1f ms: %s" % [r, slices, longest / 1000.0, w.sentence()])
	check(r["of"] == 40 and w.marks["with"].size() == 40 and w.marks["without"].size() == 40, "as many runs with it as without")
	check(slices > 80, "done in many small pieces")
	check(bytes(s) == before, "the account does not notice, to the byte")
	var twin: GameSession = _again(s)
	var other: Fate.Work = Fate.ask(twin, id)
	while not other.done:
		other.step(300.0)
	same(other.marks, w.marks, "counted again out of the save, in other pieces, every single run is the same")
	same(other.result(), r, "and so is the number")

	s.salin["on"]["fate"] = false
	check(Fate.ask(s, id) == null, "switched off, nobody asks")
	s.salin["on"]["fate"] = true
	s.last_fight = _in(1, 9111).last_fight
	check(Fate.ask(s, id) == null, "and only the last fight can be asked about")


func _nothing_to_ask() -> void:
	var s: GameSession = _in(3, 9132)
	_fight(s, false)
	s.finish_expedition()
	var dead: Array = s.report["dead"]
	check(not dead.is_empty(), "without a single order somebody died")
	check(dead.all(func(d: Dictionary) -> bool: return Fate.ask(s, d["id"]) == null), "and nobody can ask whether it was the order")
	check(Fate.problem(s, dead[0]["id"]).begins_with("None of your orders"), "the reason is plain", Fate.problem(s, dead[0]["id"]))
	if not s.heroes.is_empty():
		check(Fate.ask(s, s.heroes[0].hero_id) == null, "nor about the living")
	var log: Array = [{"at": 1, "what": "hold", "who": ["a"], "t": 10.0}, {"at": 5, "what": "hand"}, {"at": 9, "what": "flare", "who": ["b"], "t": 20.0}]
	same(Fate._last_order(log, "a", 22.0).get("order", -1), 0, "twelve seconds are near enough")
	same(Fate._last_order(log, "a", 22.1), {}, "more are not")
	same(Fate._last_order(log, "b", 19.0), {}, "nor is an order that came after")


func _sentences() -> void:
	for row: Array in [[31, 31, "same_often"], [40, 40, "same_often"], [40, 39, "same_often"], [40, 31, "mattered"], [40, 0, "mattered"], [31, 26, "same_often"], [3, 2, "same_seldom"],
			[31, 22, "close"], [36, 40, "close"], [10, 30, "helped"], [0, 0, "never"]]:
		same(Fate.verdict(row[0], row[1], 40), row[2], "%d with it and %d without: %s" % row)


func _off() -> void:
	var ends: Array = []
	for on: Dictionary in [{}, {"fate": false}, {"fate": true}]:
		var s: GameSession = _in(2, 9124, on)
		var t0: int = Time.get_ticks_usec()
		_fight(s)
		print("      %s: %d steps, %d us each, ends %s" % [on, s.raid.ticks, (Time.get_ticks_usec() - t0) / s.raid.ticks, _end(s.raid)])
		ends.append(_end(s.raid))
		check(s.raid.mind.has("salin") == on.get("fate", false), "nothing of it lies in the fight unless it is on")
		check(s.raid.log.any(func(e: Dictionary) -> bool: return e.has("who")) == on.get("fate", false), "and nothing more is written about an order")
	same(ends[1], ends[0], "switched off it is the fight of an account that never had it")
	check(ends[2] != ends[0], "switched on the luck is another one")
