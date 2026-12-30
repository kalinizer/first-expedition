extends TestCase
## Cooking at the camp what was killed on the way.


func title() -> String:
	return "What goes into the pot"


func _camp(s: GameSession, kinds: Array) -> CombatSimulator:
	calm(s)
	s.decision = {}
	s.maps = true
	s.floors_cleared = 5
	s.start_expedition(6, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.tour.erase("surprise")
	sim.next_wave = 0
	sim.bp.enemy_squad_definitions.assign(sim.bp.enemy_squad_definitions.filter(func(w: Dictionary) -> bool: return w["goal"]))
	sim.tour["order"] = sim.bp.enemy_squad_definitions.map(func(w: Dictionary) -> int: return int(w["no"]))
	for m: CombatUnit in sim.in_it(1):
		m.dead = true
	for k: String in kinds:
		sim._spawn(k, sim.bp.land.beside(Explore.middle(sim), Explore.middle(sim)), "").dead = true
	for u: CombatUnit in sim.in_it(0):
		u.hp = u.max_hp * 0.4
	sim.quiet = 9.0
	sim.tour["seen"] = range(sim.bp.rooms.size())
	return sim


func _eat(s: GameSession) -> void:
	var sim: CombatSimulator = s.raid
	for i: int in 400:
		Camp.tick(sim, 0.05)
	sim.outcome = "evacuated"
	for u: CombatUnit in sim.in_it(0):
		u.gone = true
	s.finish_expedition()


func run() -> void:
	var s: GameSession = account(9, 5)
	var sim: CombatSimulator = _camp(s, ["goblin"])
	for m: CombatUnit in sim.units:
		if m.team == 1 and Pot.table()["dishes"].has(m.kind):
			m.kind = "goblin"
	check(Camp.order(sim)["ok"] and not sim.tour.has("pot"), "nobody eats a goblin")

	var hero: HeroData = account(9, 1).heroes[0]
	hero.artisan_aptitudes["cooking"] = 0.0
	var bad: float = Pot.chance({}, hero)
	hero.artisan_aptitudes["cooking"] = 90.0
	check(Pot.chance({}, hero) > bad + 0.3 and Pot.chance({"tries": 1}, hero) >= Pot.chance({}, hero) and Pot.chance({"known": true}, hero) == 1.0, "a good cook helps, a second try helps, and what is known works")

	var seen: Dictionary = {}
	for n: int in 24:
		s = account(20 + n, 5)
		sim = _camp(s, ["warg"])
		Camp.order(sim)
		var good: bool = sim.tour["pot"]["good"]
		if seen.has(good):
			continue
		seen[good] = true
		var power: float = sim.in_it(0)[0].power
		var u: CombatUnit = sim.in_it(0)[0]
		_eat(s)
		check(bool(s.recipes["warg"]["known"]) == good and s.report.has("pot") and not str(s.report["pot"]).contains("{") and (u.power > power) == good, "%s: %s" % ["it turns out" if good else "it does not", s.report["pot"]])
		if good:
			s = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
			sim = _camp(s, ["toad", "warg"])
			Camp.order(sim)
			check(sim.tour["pot"]["kind"] == "warg" and sim.tour["pot"]["good"] and not sim.tour["pot"]["first"], "after a save it is still known, and preferred to what is not")
	same(seen.size(), 2, "both happen")

	s = account(31, 5)
	sim = _camp(s, ["frosttusk"])
	Camp.order(sim)
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	for i: int in 200:
		s.raid.tick()
		back.raid.tick()
	same(Rewatch.mark(back.raid), Rewatch.mark(s.raid), "a save with the pot on the fire goes on the same")
	finished = true
