extends TestCase
## Goals that change in the middle of a fight.


func title() -> String:
	return "Goals that change on the way"


func fight(seed_value: int, floor_num: int, kind: String, level: int = 12) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.floors_cleared = floor_num
	for h: HeroData in s.heroes:
		h.star_rank = 3
		raise_to(h, level)
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	if kind != "":
		Turn.lay(s.raid, kind)
	return s


func until(sim: CombatSimulator, done: Callable, most: int = 9000) -> void:
	while sim.outcome == "" and sim.ticks < most and not done.call():
		sim.tick()


func run() -> void:
	for f: int in range(1, 11):
		var bp: FloorBlueprint = TowerGenerator.blueprint(11, f, "Standard")
		same(Turn.fits(bp), f in [4, 6, 7, 8], "Floor %d %s" % [f, "may turn" if f in [4, 6, 7, 8] else "stays what it is"])
	check(not Turn.fits(TowerGenerator.blueprint(11, 4, "Standard", true, "escort")), "a mission keeps its own goal")
	for kind: String in ["bell", "gate", "head"]:
		var told: Array[String] = []
		var s: GameSession = fight(5200, 4, kind)
		var sim: CombatSimulator = s.raid
		check(not Turn.on(sim) and CombatHUD.objective(sim).contains("in sight"), "%s: nobody knows at the door" % kind)
		until(sim, func() -> bool:
			for e: Dictionary in sim.events:
				if e["t"] == "turn":
					told.append(e["line"])
			return Turn.on(sim))
		check(Turn.on(sim, kind) and told.size() == 1, "%s: it turns, and it is said once" % kind)
		check(CombatHUD.objective(sim).to_lower().contains(str(Turn.row(sim)["goal"])), "%s: the line at the top says what to do now" % kind)
		# saved here and opened again, it goes on the same way
		var copy: GameSession = GameSession.from_dict(s.to_dict())
		same(copy.raid.turn, sim.turn, "%s: a save keeps it" % kind)
		until(sim, func() -> bool: return false)
		until(copy.raid, func() -> bool: return false)
		same([copy.raid.outcome, copy.raid.ticks], [sim.outcome, sim.ticks], "%s: and it ends the same from there" % kind)
		same(sim.outcome, "clear", "%s: strong people get through it" % kind)
		if kind == "gate":
			check(sim.living(0).all(func(u: CombatUnit) -> bool: return Turn.there(sim, u)), "everybody was at the gate")
		var r: Dictionary = s.finish_expedition()["report"]
		check((r["timeline"] as Array).any(func(e: Dictionary) -> bool: return e["kind"] == "turn"), "%s: the debrief tells it" % kind)
	_late()
	_drawn()
	var old: GameSession = fight(5201, 4, "bell")
	var d: Dictionary = old.to_dict()
	(d["raid"] as Dictionary).erase("turn")
	(d["raid"] as Dictionary).erase("mercy")
	d.erase("last_fight")
	d.erase("spared")
	var opened: GameSession = GameSession.from_dict(d)
	same([opened.raid.turn, opened.raid.mercy, opened.last_fight], [{}, {}, {}], "a fight saved by an older build stays as it was")
	finished = true


## Whoever is not at the gate in time is hurt by it, and one who is there is not.
func _late() -> void:
	var s: GameSession = fight(5202, 4, "gate")
	var sim: CombatSimulator = s.raid
	until(sim, func() -> bool: return Turn.on(sim))
	for m: CombatUnit in sim.living(1):
		m.gone = true
	var squad: Array[CombatUnit] = sim.living(0)
	squad[0].pos = sim.turn["at"]
	squad[1].pos = Vector2(2, 2)
	sim.turn["left"] = 0.0
	var before: Array = [squad[0].hp, squad[1].hp]
	Turn.tick(sim, 0.05)
	same([squad[0].hp, squad[1].hp < before[1]], [before[0], true], "the roof falls on those who are not there")


func _drawn() -> void:
	var n: int = 0
	var again: bool = true
	for i: int in 60:
		var a: CombatSimulator = CombatSimulator.new()
		var b: CombatSimulator = CombatSimulator.new()
		for sim: CombatSimulator in [a, b]:
			sim.bp = TowerGenerator.blueprint(7, 4, "Standard")
			Turn.draw(sim, DeterministicStream.derive(i, "TURN", 1))
		n += int(not a.turn.is_empty())
		again = again and a.turn == b.turn
	check(again, "the same luck gives the same turn")
	check(n > 12 and n < 40, "some fights turn and some do not (%d of 60)" % n)
