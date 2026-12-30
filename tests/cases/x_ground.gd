extends TestCase
## The land as a weapon, and moves two people have found together.


func title() -> String:
	return "The land as a weapon, and moves for two"


func _in(f: int, seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 5, 2 + f / 11)
	return s


func _go(s: GameSession, f: int) -> CombatSimulator:
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s.raid


func run() -> void:
	_places()
	_use()
	_together()
	finished = true


func _places() -> void:
	var kinds: Dictionary = {}
	var bad: Array[String] = []
	var none: int = 0
	for n: int in 48:
		var f: int = [2, 4, 6, 7, 12, 13, 17, 18, 22, 23, 27, 28][n % 12]
		var sim: CombatSimulator = _go(_in(f, 300 + n), f)
		none += int(Ground.places(sim).is_empty())
		for p: Dictionary in Ground.places(sim):
			kinds[p["kind"]] = int(kinds.get(p["kind"], 0)) + 1
			if sim.bp.land.at(p["at"]) != Country.OPEN:
				bad.append("%s in something solid on %d" % [p["kind"], f])
			if p["kind"] == "grass" and not sim.winter.is_empty():
				bad.append("dry grass in the snow")
	check(bad.is_empty() and kinds.size() == 3, "all three kinds, on ground somebody can stand on: %s, none in %d of 48" % [kinds, none], str(bad.slice(0, 4)))
	same(var_to_str(Ground.places(_go(_in(6, 77), 6))), var_to_str(Ground.places(_go(_in(6, 77), 6))), "the same seed has the same places")


## Everybody gone but one of ours, and some of theirs around a place of the wanted kind.
func _scene(kind: String, foes: Array) -> CombatSimulator:
	var f: int = 23 if kind == "ice" else 6
	var sim: CombatSimulator = _go(_in(f, 41), f)
	for m: CombatUnit in sim.in_it(1):
		m.dead = true
	var at: Vector2 = sim.bp.land.sites[sim.bp.goal_room]
	sim.tour["ground"] = [{"kind": kind, "at": at, "radius": float(Ground.table()["kinds"][kind]["radius"]), "room": sim.bp.goal_room, "done": false, "called": false, "work": 0.0}]
	for i: int in foes.size():
		var m: CombatUnit = sim._spawn(foes[i], sim.bp.land.beside(at + Vector2.from_angle(i * 2.0) * 0.8, at), "")
		m.hidden = false
	var u: CombatUnit = sim.in_it(0)[0]
	for o: CombatUnit in sim.in_it(0):
		if o != u:
			o.gone = true
	u.pos = sim.bp.land.beside(at + Vector2(-3.6, 0), at)
	return sim


func _use() -> void:
	var sim: CombatSimulator = _scene("wall", ["goblin", "goblin", "goblin"])
	var p: Dictionary = Ground.places(sim)[0]
	var u: CombatUnit = sim.in_it(0)[0]
	same(Ground.worth(sim, p), 3, "three goblins under a cracked wall are worth it")
	u.pos = p["at"]
	check(not Ground.turn(sim, u, 0.05), "nobody brings it down on themselves")
	u.pos = sim.bp.land.beside((p["at"] as Vector2) + Vector2(-3.6, 0), p["at"])
	var hp: float = sim.in_it(1).reduce(func(a: float, m: CombatUnit) -> float: return a + m.hp, 0.0)
	for i: int in 80:
		if p["done"] or not Ground.turn(sim, u, 0.05):
			break
	check(p["done"] and sim.in_it(1).reduce(func(a: float, m: CombatUnit) -> float: return a + m.hp, 0.0) < hp * 0.8, "somebody near does it by themselves, and it hurts")
	check(sim.in_it(1).all(func(m: CombatUnit) -> bool: return m.stagger > 1.0), "whoever still stands is reeling")
	check(not Ground.order(sim, 0)["ok"], "once")

	sim = _scene("wall", ["goblin"])
	check(not Ground.turn(sim, sim.in_it(0)[0], 0.05), "for one goblin nobody bothers")
	same(Ground.best(sim), 0, "but the Master may ask for it")
	check(Ground.order(sim, 0)["ok"] and Ground.turn(sim, sim.in_it(0)[0], 0.05), "and then somebody goes")

	sim = _scene("grass", ["goblin", "goblin"])
	p = Ground.places(sim)[0]
	Ground.use(sim, p, sim.in_it(0)[0])
	var before: float = sim.in_it(1)[0].hp
	for i: int in 20:
		sim._tick_hazards(0.05)
	check(sim.burning(p["at"]).get("kind", "") == "fire" and sim.in_it(1)[0].hp < before, "grass burns, and they with it")
	for i: int in 200:
		Lands.tick(sim, 0.05)
	check(sim.burning(p["at"]).is_empty(), "and goes out")

	sim = _scene("grass", ["firebrand"])
	p = Ground.places(sim)[0]
	for u2: CombatUnit in sim.units:
		if u2.team == 0:
			u2.gone = false
			u2.pos = p["at"]
	for i: int in 16:
		sim.in_it(1)[0].pos = sim.bp.land.beside((p["at"] as Vector2) + Vector2.from_angle(TAU * i / 16.0) * 4.5, p["at"])
		if sim.in_it(1)[0].pos.distance_to(p["at"]) > 3.5 and sim.bp.sees(sim.in_it(1)[0].pos, p["at"]):
			break
	sim.ticks = 10
	Ground.tick(sim)
	check(p["done"], "a goblin with fire does the same to people")

	sim = _scene("ice", ["goblin"])
	p = Ground.places(sim)[0]
	var light: CombatUnit = sim.in_it(1)[0]
	light.armor = 0.0
	same(Ground.worth(sim, p), 0, "thin ice carries a goblin")
	light.armor = 9.0
	same(Ground.worth(sim, p), 2, "and nobody in iron")
	Ground.use(sim, p, sim.in_it(0)[0])
	check(light.stagger > 2.0 or light.dead, "who is stuck in it for a while")


func _together() -> void:
	var s: GameSession = _in(6, 52)
	s.bonds.ties.clear()
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	s.bonds.bind(a, b, "bonded", "Friends", "They are friends.")
	var r: Dictionary = {}
	for i: int in 60:
		s.cursors["RAID"] = i
		r = {"outcome": "clear", "survivors": ids(s), "floor": 6, "floor_name": "The Mill"}
		Pairs.after(s, r)
		if not s.pairs.is_empty():
			break
	check(s.pairs.size() == 1 and r.has("pair") and not str(r["pair"]).contains("{who}") and not str(r["pair"]["text"]).contains("{"), "two friends find something: %s" % str(r.get("pair", {}).get("text", "")))
	same(Pairs.of(s, a.hero_id).size(), 1, "it is on both their pages")
	Pairs.after(s, r)
	same(s.pairs.size(), 1, "one for each two")
	s = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(s.pairs.size(), 1, "a save keeps it")
	calm(s)
	var sim: CombatSimulator = _go(s, 6)
	check(sim.mind.has("pairs"), "they bring it along")
	for m: CombatUnit in sim.in_it(1):
		m.dead = true
	var two: Array = sim.in_it(0).filter(func(u: CombatUnit) -> bool: return s.pairs.keys()[0].contains(u.hero.hero_id))
	same(two.size(), 2, "both are up here")
	var at: Vector2 = sim.bp.land.sites[sim.bp.goal_room]
	var foe: CombatUnit = sim._spawn("goblin", at, "")
	foe.max_hp = 100000.0
	foe.hp = 100000.0
	for u: CombatUnit in two:
		u.pos = at + Vector2(-0.8, 0)
		u.cooldown = 0.0
		u.wind = 100.0
	two[1].pos = at + Vector2(-20, 0)
	check(not Pairs.turn(sim, two[0]), "nobody does the half of it alone")
	two[1].pos = at + Vector2(0, 0.8)
	check(Pairs.turn(sim, two[0]) and foe.hp < 100000.0, "side by side they do it")
	two[0].cooldown = 0.0
	check(not Pairs.turn(sim, two[0]), "once a fight")
	check(sim.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "pair"), "and the evening hears of it")
	sim.outcome = "evacuated"
	s.finish_expedition()
	s.taken = {"id": s.pairs.keys()[0].get_slice("|", 0)}
	var gone: HeroData = s.hero(s.pairs.keys()[0].get_slice("|", 0))
	s.heroes.erase(gone)
	Pairs.dawn(s)
	same(s.pairs.size(), 1, "somebody dragged off may still come back to it")
	s.taken = {}
	Pairs.dawn(s)
	same(s.pairs.size(), 0, "when one is dead it is over")
