extends TestCase
## Enemies who heard a word: who hears it, who takes it home, how it goes round and is forgotten, and what a plain word and a bluff do to them.
## The word itself is written into the fight by hand, as docs/SALIN.md says, so that this needs nobody else's part of Salin.


func title() -> String:
	return "Salin: theft"


func _in(known: bool, stages: Array[String] = ["theft"]) -> GameSession:
	return TheftTrialRun.begun(6, 41, known, stages)


## Two of ours and one of theirs on open ground, and the word just shouted at it. sure: whether they go by it.
func _shouted(s: GameSession, bluff: bool, sure: bool, since: float = 1.0) -> CombatUnit:
	var sim: CombatSimulator = s.raid
	var ours: Array[CombatUnit] = sim.in_it(0)
	var t: CombatUnit = null
	for u: CombatUnit in sim.units:
		if u.team == 1 and u.active() and u.label == "Mark":
			t = u
	if t == null:
		t = sim._spawn("slinger", ours[0].pos + Vector2(2, 0))
		t.label = "Mark"
	t.stagger = 0.0
	var ats: Array[Vector2] = [t.pos + Vector2(-1.5, 0), t.pos + Vector2(1.5, 0)]
	var sides: Array[String] = ["front", "behind"]
	if bluff:
		ats.reverse()
		sides.reverse()
	ours[0].pos = ats[0]
	ours[1].pos = ats[1] + Vector2(0, 4)
	sim.mind["salin"]["fight"] = {"words": [], "tired": {}, "heard": {}, "last": "", "now": {"id": "well", "bluff": bluff, "target": t.uid, "since": since, "wait": 0.0, "cast": {}, "why": "", "does": {
		ours[0].uid: [{"does": "bait", "to": "target", "side": sides[0], "when": 0, "at": ats[0], "done": false}],
		ours[1].uid: [{"does": "round", "to": "target", "side": sides[1], "when": 0, "at": ats[1], "done": false}, {"does": "strike", "to": "target", "side": "", "when": 1, "at": ats[1], "done": false}]}}}
	sim.mind["salin"]["theft"]["trust"]["well"] = 1.0 if sure else 0.0
	sim.events.clear()
	Theft.tick(sim, 0.05)
	return t


func _comes(sim: CombatSimulator) -> void:
	var u: CombatUnit = sim.in_it(0)[1]
	u.pos = sim.mind["salin"]["fight"]["now"]["does"][u.uid][0]["at"]
	Theft.tick(sim, 0.05)


func _count(sim: CombatSimulator, what: String) -> int:
	return sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == what).size()


func run() -> void:
	_heard()
	_plain()
	_bluff()
	_doubt()
	_home()
	_round()
	_saved()
	_off()
	finished = true


func _heard() -> void:
	var s: GameSession = _in(false)
	var sim: CombatSimulator = s.raid
	var at: Vector2 = sim.in_it(0)[0].pos
	for u: CombatUnit in sim.in_it(0):
		u.pos = at
	var close: CombatUnit = sim._spawn("goblin", at + Vector2(1, 0))
	var far: CombatUnit = sim._spawn("goblin", at)
	far.pos = at + Vector2(60, 0)
	Theft.heard(sim, "well", false)
	Theft.heard(sim, "well", true)
	var ears: Dictionary = sim.mind["salin"]["theft"]["ears"]
	same(ears.get(str(close.uid), {}), {"well": 2}, "whoever stands near has heard it twice")
	check(not ears.has(str(far.uid)), "whoever is far off has not")
	check(not Theft.knows(sim, "well") and Theft.says(sim, "well") == "", "hearing it now does not mean knowing it now")


func _plain() -> void:
	var s: GameSession = _in(true)
	var sim: CombatSimulator = s.raid
	check(Theft.knows(sim, "well") and Theft.says(sim, "well") != "" and Theft.known(s, 6).contains("Well!"), "the button and the floor page say that it is known")
	check(str(sim.mind["salin"]["theft"]["line"]).contains("Well!"), "and so does the first line up there")
	var t: CombatUnit = _shouted(s, false, true)
	check(_count(sim, "salin_known") >= 1, "it is seen that they know it")
	check(Theft.turn(sim, t, 0.05) and t.facing.x > 0.9 and t.target == sim.in_it(0)[1].uid, "they turn to where the one going round is to come, not to the bait")
	_comes(sim)
	check(t.stagger == 0.0 and _count(sim, "salin_fooled") == 0, "and are not taken in")


func _bluff() -> void:
	var s: GameSession = _in(true)
	var sim: CombatSimulator = s.raid
	var t: CombatUnit = _shouted(s, true, true)
	Theft.turn(sim, t, 0.05)
	var real: Vector2 = (sim.mind["salin"]["fight"]["now"]["does"][sim.in_it(0)[1].uid][0]["at"] - t.pos).normalized()
	check(t.facing.dot(real) < -0.9 and t.target == sim.in_it(0)[0].uid, "a bluff: they turn their back to the real blow")
	check(t.stagger == 0.0, "nothing happens to them before anybody is there")
	_comes(sim)
	check(t.stagger > 0.0 and _count(sim, "salin_fooled") >= 1, "then they stand open")
	check(float(sim.mind["salin"]["theft"]["trust"]["well"]) < 1.0, "and go by the word less from now on")
	t = _shouted(s, true, true, 9.0)
	_comes(sim)
	Theft.turn(sim, t, 0.05)
	check(t.stagger == 0.0 and _count(sim, "salin_fooled") == 0 and t.facing.dot(real) > 0.9, "nobody falls for it twice")


func _doubt() -> void:
	var s: GameSession = _in(true)
	var t: CombatUnit = _shouted(s, false, false)
	check(not Theft.turn(s.raid, t, 0.05), "whoever does not trust the word is open to the plain one")
	t = _shouted(s, true, false, 9.0)
	check(Theft.turn(s.raid, t, 0.05) and t.target == s.raid.in_it(0)[1].uid and _count(s.raid, "salin_known") == 0, "and sees a bluff coming")


func _home() -> void:
	for how: String in ["dead", "gone", "stood"]:
		var s: GameSession = _in(false)
		var sim: CombatSimulator = s.raid
		for u: CombatUnit in sim.in_it(1):
			u.dead = true
		var m: CombatUnit = sim._spawn("goblin", sim.in_it(0)[0].pos + Vector2(1, 0))
		Theft.heard(sim, "well", false)
		m.dead = how == "dead"
		m.gone = how != "stood"
		Theft.after(s, {})
		same(Theft.floor_knows(s, "6"), [] if how == "dead" else ["well"], "%s: what the floor knows afterwards" % how)


func _round() -> void:
	var s: GameSession = _in(true)
	var k: Dictionary = s.salin["theft"]
	k["taught"] = s.clock.day() - 3
	Theft.dawn(s)
	same(k["floors"].size(), 1, "nobody tells the next floor before it is time")
	k["taught"] = s.clock.day() - 4
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	Theft.dawn(s)
	Theft.dawn(twin)
	same(k["floors"].size(), 2, "then one floor hears of it")
	check(k["floors"].has("5") != k["floors"].has("7"), "a floor next to theirs")
	same(twin.salin["theft"], k, "and the same one after loading")
	for id: String in ["b", "c"]:
		Theft._learns(s, "6", id, s.clock.day() + 1)
	same(k["floors"]["6"], ["b", "c"], "two words at most, the oldest goes")
	k["day"]["6"] = {"b": s.clock.day() - 21, "c": s.clock.day() - 20}
	k["taught"] = s.clock.day()
	Theft.dawn(s)
	same(k["floors"]["6"], ["c"], "forgotten after three weeks, not before")


func _saved() -> void:
	var s: GameSession = _in(true)
	_shouted(s, true, true)
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	for one: GameSession in [s, twin]:
		one.raid.events.clear()
		_comes(one.raid)
	check(_count(twin.raid, "salin_fooled") > 0 and _count(twin.raid, "salin_fooled") == _count(s.raid, "salin_fooled"), "saved in the middle of a word, it goes on the same")
	same(var_to_bytes(twin.raid.mind["salin"]["theft"]), var_to_bytes(s.raid.mind["salin"]["theft"]), "down to the last number")


func _off() -> void:
	var ends: Array = []
	for stages: Array[String] in [[] as Array[String], ["theft"] as Array[String]]:
		var s: GameSession = _in(false, stages)
		check(not stages.is_empty() or not s.raid.mind.has("salin"), "switched off, a fight has no trace of it")
		for i: int in 600:
			s.raid.tick()
		var units: Array = s.raid.units.map(func(u: CombatUnit) -> Dictionary: return u.to_dict())
		ends.append(var_to_bytes([units, s.raid.rng.state, s.raid.minds.state]))
	check(ends[0] == ends[1], "and switched on, a floor that knows nothing fights as before")
