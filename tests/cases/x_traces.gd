extends TestCase
## The thing on every floor that no goal mentions, and floors that are won by still standing when the time is up.


func title() -> String:
	return "Hidden goals and holding out"


func run() -> void:
	_every_floor()
	_nothing_moved()
	_cart_in_sight()
	_sent_there()
	_moments()
	_together()
	_several()
	_the_wait()
	_brought_home()
	_all_ten()
	_saved()
	_hold_out()
	_hold_lost()
	_hold_saved()
	finished = true


func _every_floor() -> void:
	for f: int in range(1, TowerGenerator.top_floor() + 1):
		var r: Dictionary = Trace.row(f)
		check(not r.is_empty(), "Floor %d has something on it" % f)
		for seed_value: int in 25:
			var b: FloorBlueprint = TowerGenerator.blueprint(seed_value, f, "Standard")
			var ok: bool = b.trace.size() == (r["at"] as Array).size()
			for p: Vector2 in b.trace:
				ok = ok and p.x > 1.5 and p.x < b.size.x - 1.5 and p.y > 1.0 and p.y < b.size.y - 1.0
				for w: Dictionary in b.walls:
					ok = ok and absf(p.x - float(w["x"])) >= 1.9
				ok = ok and not b.route(b.spawn_point(), p).is_empty()
			if not ok:
				check(false, "it can be reached", "floor %d, world %d" % [f, seed_value])
				return
	check(true, "it can be reached in every one of 25 worlds, clear of the walls")


func _nothing_moved() -> void:
	var a: FloorBlueprint = TowerGenerator.blueprint(5, 4, "Standard")
	var rng: DeterministicStream = DeterministicStream.derive(5, "TOWER", 4)
	near(float(a.walls[0]["x"]), 14.5 + [rng.range_f(-1.8, 1.8), rng.range_f(-0.8, 0.8)][1], "the floor itself is drawn from the same numbers as before", 0.001)
	check(TowerGenerator.blueprint(5, 1, "Standard", true, "escort").trace.is_empty(), "a mission's ground has nothing on it")


## Floor 1: the cart stays where the seed put it, and nobody is sent there by the mere fact of it being seen from the path.
func _cart_in_sight() -> void:
	var first: FloorBlueprint = TowerGenerator.blueprint(0, 1, "Standard")
	near(first.trace[0].x, 9.19, "the handcart of seed 0 is where it was", 0.02)
	near(first.trace[0].y, 1.60, "on the far side, as before", 0.02)
	var again: FloorBlueprint = TowerGenerator.blueprint(0, 1, "Standard")
	same(again.trace[0], first.trace[0], "the same seed lays it in the same place")
	var other: FloorBlueprint = TowerGenerator.blueprint(5, 4, "Standard")
	var walls: float = float(other.walls[0]["x"])
	same(walls, float(TowerGenerator.blueprint(5, 4, "Standard").walls[0]["x"]), "other things on a floor stay put")
	var sim: CombatSimulator = raid(0, 1).raid
	check(sim.living(0).all(func(u: CombatUnit) -> bool: return not Trace.goes(sim, u)), "nobody is sent to the cart at the start")
	check(sim.trace["sent"].is_empty(), "and no arrow has gone out")


## A raid with the field to themselves, the monsters kept far away and harmless.
func _alone(seed_value: int, f: int, foes: bool = true) -> CombatSimulator:
	var sim: CombatSimulator = raid(seed_value, f).raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.stagger = 9999.0
		m.pos = Vector2(sim.bp.size.x - 1.0, sim.bp.size.y / 2.0)
		m.dead = not foes
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.stagger = 0.0
	sim.ctl.ce = 100.0
	return sim


func _run(sim: CombatSimulator, seconds: float) -> void:
	for i: int in roundi(seconds / CombatSimulator.DT):
		sim.tick()


func _sent_there() -> void:
	var sim: CombatSimulator = _alone(61, 1)
	var at: Vector2 = sim.bp.trace[0]
	for u: CombatUnit in sim.living(0):
		u.pos = at + Vector2(3.0, 0.5 * u.uid)
	sim.tick()
	check(sim.trace["seen"], "whoever comes near it says so")
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout" and e["kind"] == "trace"), "and it can be heard")
	check(not sim.trace["done"] and not Trace.waiting(sim), "seeing is not reading, and it is not quiet while they fight")
	var out: Dictionary = sim.issue_tactical_arrow(sim.living(0)[0].pos, at)
	same((sim.trace["sent"] as Array).size(), int(not (out["obeyed"] as Array).is_empty()), "an arrow sends one of them to it, not all")
	_run(sim, 9.0)
	check(sim.trace["done"], "and they read it")
	check(sim.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "trace"), "the report will name them")
	sim = _alone(61, 1)
	sim.living(0)[0].pos = sim.bp.trace[0]
	sim.living(0)[0].stagger = 9999.0
	_run(sim, 6.0)
	check(not sim.trace["done"], "being thrown down next to it is not looking")


func _moments() -> void:
	var sim: CombatSimulator = _alone(62, 3)
	check(Trace.right_moment(sim), "the contract can be read while he fights")
	for m: CombatUnit in sim.living(1):
		m.dead = true
	check(not Trace.right_moment(sim) and not Trace.waiting(sim), "not when he has fallen, and nobody waits for it")
	sim = _alone(63, 6)
	check(not Trace.right_moment(sim), "nobody stops at a grave with wolves about")
	sim = _alone(63, 1)
	sim.trace["sent"] = [0]
	var foe: CombatUnit = sim.living(1)[0]
	sim.unit(0).pos = sim.bp.trace[0]
	foe.pos = sim.unit(0).pos + Vector2(1.2, 0)
	check(not Trace.attend(sim, sim.unit(0), CombatSimulator.DT), "with a blade beside them they fight first")


func _together() -> void:
	var sim: CombatSimulator = _alone(64, 6, false)
	var at: Vector2 = sim.bp.trace[0]
	for u: CombatUnit in sim.living(0):
		u.pos = at + Vector2(-4.0 - u.uid, 0)
	sim.living(0)[0].pos = at
	sim.trace["seen"] = true
	sim.trace["sent"] = [sim.living(0)[0].uid]
	Trace.tick(sim, 100.0)
	check(not sim.trace["done"], "one person at the grave is not enough")
	_run(sim, 12.0)
	check(sim.trace["done"], "the others come when one has gone, and then it is")
	same(sim.outcome, "clear", "and then the fight is over")


func _several() -> void:
	var sim: CombatSimulator = _alone(65, 5, false)
	sim.trace["seen"] = true
	sim.trace["sent"] = [sim.living(0)[0].uid]
	sim.unit(0).pos = sim.bp.trace[0]
	_run(sim, 2.5)
	same((sim.trace["places"] as Array).count(true), 1, "one bedroll of three")
	_run(sim, 19.0)
	check(sim.trace["done"], "in peace they go on to the others by themselves", str(sim.trace))


func _the_wait() -> void:
	var sim: CombatSimulator = _alone(66, 1, false)
	for u: CombatUnit in sim.living(0):
		u.pos = Vector2(sim.bp.size.x - 4.0, 6.0)
	_run(sim, 2.0)
	same(sim.outcome, "clear", "nobody saw anything: a won fight ends as it always did")
	sim = _alone(66, 1, false)
	sim.trace["seen"] = true
	_run(sim, 2.5)
	same(sim.outcome, "", "seen and not read: there is a moment to send somebody")
	_run(sim, 3.0)
	same(sim.outcome, "clear", "and it passes")
	sim = _alone(66, 1, false)
	sim.trace["seen"] = true
	sim.living(0)[0].hero.personality_traits.assign(["Cautious"])
	_run(sim, 20.0)
	check(sim.trace["done"], "a Cautious person goes and looks without being told")


func _brought_home() -> void:
	var s: GameSession = raid(67, 1)
	same(s.raid.trace["done"], false, "Floor 1 has something to find")
	s.raid.trace["done"] = true
	s.raid.trace["by"] = s.heroes[0].hero_id
	s.raid.outcome = "wipe"
	same(Trace.bring_home(s), {}, "if nobody comes back, nobody tells")
	s.raid.outcome = "clear"
	var gems: int = s.citadel.gems
	var r: Dictionary = s.finish_expedition()["report"]
	same(r["trace"]["name"], Trace.row(1)["name"], "the report has it")
	check(s.traces.has("1"), "it is kept")
	same(s.citadel.gems - gems, int(r["gains"]["gems"]), "it pays, and the report counts it")
	same(int(r["renown"]), 100 + int(Trace.rule("renown")), "the board hears of it")
	check(s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:1"), "there is a page in the Archive")
	same(Codex.entry(s, "trace:1")["text"], Trace.row(1)["text"], "with what was written there")
	check(s.heroes[0].memories.any(func(m: Dictionary) -> bool: return m["kind"] == "trace"), "and whoever read it remembers")
	s.decision = {}
	calm(s)
	for h: HeroData in s.heroes:
		h.fatigue = 0.0
		h.persistent_injuries.clear()
	var go: Dictionary = s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	check(go["ok"], "they can go again", str(go))
	check(s.raid != null and s.raid.trace.is_empty(), "it is not there a second time")


func _all_ten() -> void:
	var s: GameSession = account(68)
	for f: int in range(1, 10):
		s.traces[str(f)] = {"day": 1, "who": "x"}
	Codex.catch_up(s)
	check(not s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:last"), "nine do not explain it")
	s.traces["10"] = {"day": 1, "who": "x"}
	Codex.catch_up(s)
	check(s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:last"), "ten do")
	check(not s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:last2"), "and say nothing of the ten above")
	for f: int in range(11, 21):
		s.traces[str(f)] = {"day": 1, "who": "x"}
	Codex.catch_up(s)
	check(s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:last2"), "those have a page of their own")
	check(not s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:last3"), "and say nothing of the snow")
	for f: int in range(21, 31):
		s.traces[str(f)] = {"day": 1, "who": "x"}
	Codex.catch_up(s)
	check(s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:last3"), "which has one too")
	check(s.codex.size() <= Codex.total(), "and the Archive counts them")


func _saved() -> void:
	var s: GameSession = raid(69, 5)
	s.raid.trace["sent"] = [s.raid.living(0)[0].uid]
	s.raid.trace["seen"] = true
	s.traces["1"] = {"day": 2, "who": "x"}
	var again: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	same(var_to_bytes(again.raid.trace), var_to_bytes(s.raid.trace), "it is where it was after a save")
	same(again.traces, s.traces, "and so is what was found")
	for i: int in 200:
		s.raid.tick()
		again.raid.tick()
	same(var_to_bytes(again.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "and the fight goes on the same")
	var old: Dictionary = s.to_dict()
	old.erase("traces")
	(old["raid"] as Dictionary).erase("trace")
	var older: GameSession = GameSession.from_dict(old)
	check(older.traces.is_empty() and older.raid.trace.is_empty(), "an older save has neither")
	older.raid.tick()


func _held(seed_value: int, f: int, id: String) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.floors_cleared = f
	s.start_expedition(f, ids(s), s.heroes[0].hero_id, {}, [] as Array[String], id)
	return s


func _hold_out() -> void:
	same([TowerGenerator.mission_of(4), TowerGenerator.mission_of(7)], ["hold_gate", "hold_trench"], "two cleared floors ask you to hold out")
	for f: int in [4, 7]:
		var s: GameSession = _held(70, f, TowerGenerator.mission_of(f))
		var sim: CombatSimulator = s.raid
		same(sim.bp.mission_mode, "Survival", "Floor %d is held, not cleared" % f)
		var came: Array[float] = []
		var n: int = sim.next_wave
		while sim.outcome == "" and sim.ticks < 14000:
			for u: CombatUnit in sim.living(0):
				u.hp = u.max_hp
			sim.tick()
			if sim.next_wave > n:
				n = sim.next_wave
				came.append(sim.time)
		same(sim.outcome, "clear", "whoever still stands has won")
		near(sim.time, sim.bp.time_limit_sec, "when the time is up and not before", 0.2)
		same(n, sim.bp.enemy_squad_definitions.size(), "every wave came")
		var on_time: bool = true
		for i: int in came.size():
			on_time = on_time and absf(came[i] - float(sim.bp.enemy_squad_definitions[i + 1]["at_t"])) < 0.2
		check(on_time, "each at its second", str(came))
		check(not sim.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "overrun"), "and no portal opened on top of it")
		var r: Dictionary = s.finish_expedition()["report"]
		same([r["held"], r["mission_line"]], [true, TowerGenerator.mission_row(sim.bp.mission)["done"]], "and they are thanked for it")


func _hold_lost() -> void:
	var s: GameSession = _held(71, 4, "hold_gate")
	s.raid.outcome = "wipe"
	for u: CombatUnit in s.raid.living(0):
		u.dead = true
	same(s.finish_expedition()["report"]["mission_line"], TowerGenerator.mission_row("hold_gate")["lost"], "nobody left is told as it was")
	s = _held(72, 4, "hold_gate")
	s.raid.outcome = "evacuated"
	same(s.finish_expedition()["report"]["mission_line"], "They left it behind.", "and so is leaving")


func _hold_saved() -> void:
	var s: GameSession = _held(73, 7, "hold_trench")
	for i: int in 300:
		s.raid.tick()
	var again: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 300:
		s.raid.tick()
		again.raid.tick()
	same(var_to_bytes(again.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "holding out goes on the same after a save")
