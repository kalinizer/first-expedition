extends TestCase
## The cage behind the palisade: what a guard sees and hears, what he does about it, and what the squad does.


func title() -> String:
	return "Infiltration"


func run() -> void:
	_ground()
	_sight()
	_noise()
	_mind()
	_orders()
	_friends()
	_flare()
	_alarm()
	_home()
	_saved()
	finished = true


static func night(seed_value: int = 61) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.floors_cleared = 2
	for h: HeroData in s.heroes:
		h.personality_traits.clear()
		h.armour = {}
		h.composure = 45.0
	s.start_expedition(2, ids(s), s.heroes[0].hero_id, {}, [] as Array[String], "infiltration")
	return s


## One guard in the middle of the dark, looking east; everybody else out of the way.
func post(sim: CombatSimulator) -> CombatUnit:
	var g: CombatUnit = sim.living(1)[0]
	for m: CombatUnit in sim.living(1):
		m.gone = m != g
	for u: CombatUnit in sim.living(0):
		u.pos = Vector2(1, 1 + u.uid)
	g.pos = Vector2(6, 8)
	g.facing = Vector2.RIGHT
	g.watch.merge({"stops": [{"at": g.pos, "looks": [[0, 99.0]]}], "i": 0, "look": 0, "left": 99.0}, true)      # no round to walk
	return g


func _ground() -> void:
	var day: FloorBlueprint = TowerGenerator.blueprint(77, 2, "Standard", true)
	var b: FloorBlueprint = TowerGenerator.blueprint(77, 2, "Standard", true, "infiltration")
	same([b.size, b.walls, b.mud], [day.size, day.walls, day.mud], "the ground is the ground of the day")
	same(var_to_bytes(b.guards), var_to_bytes(TowerGenerator.blueprint(77, 2, "Standard", true, "infiltration").guards), "one account always meets the same guards")
	check(var_to_bytes(b.guards) != var_to_bytes(TowerGenerator.blueprint(78, 2, "Standard", true, "infiltration").guards), "another meets others")
	var s: GameSession = account(61)
	same(s.missions_open(2), [] as Array[String], "not before the floor is cleared")
	s.floors_cleared = 2
	same(s.missions_open(2), ["siege", "infiltration"] as Array[String], "then it stands beside the siege")


func _sight() -> void:
	var sim: CombatSimulator = night().raid
	var g: CombatUnit = post(sim)
	check(NightWatch.sight(sim, g, Vector2(9, 8)) > 0.0, "a guard sees what is in front of him")
	same([NightWatch.sight(sim, g, Vector2(3, 8)), NightWatch.sight(sim, g, Vector2(6, 11))], [0.0, 0.0], "not behind him, and not beside him")
	same(NightWatch.sight(sim, g, Vector2(12, 8)), 0.0, "and in the dark not far")
	sim.bp.fires.append(Vector3(12, 8, 4))
	check(NightWatch.sight(sim, g, Vector2(12, 8)) > 0.0, "a fire shows whoever stands by it")
	g.pos = Vector2(float(sim.bp.walls[0]["x"]) - 1.5, 1.5)
	same(NightWatch.sight(sim, g, g.pos + Vector2(3, 0)), 0.0, "nobody sees through the wall")


func _noise() -> void:
	var sim: CombatSimulator = night().raid
	var u: CombatUnit = sim.living(0)[0]
	u.set_state("idle")
	same(NightWatch.loud(sim, u), 0.0, "somebody who stands still makes no sound")
	u.set_state("walk")
	var bare: float = NightWatch.loud(sim, u)
	u.hero.armour = {"kind": "plate", "quality": 1.0}
	check(NightWatch.loud(sim, u) > bare + 1.5, "plate is heard")
	u.hero.armour = {}
	u.hero.personality_traits.assign(["Reckless"])
	check(NightWatch.loud(sim, u) > bare and NightWatch.pace(u) > NightWatch.CREEP, "the Reckless do not creep")
	u.hero.personality_traits.clear()
	u.panic = 2.0
	u.flees = true
	check(NightWatch.loud(sim, u) > bare + 3.0, "running is louder than anything")


func _mind() -> void:
	var sim: CombatSimulator = night().raid
	var g: CombatUnit = post(sim)
	var u: CombatUnit = sim.living(0)[0]
	u.pos = Vector2(8.5, 8)
	var minds: Array[String] = []
	for i: int in 200:
		if NightWatch.quiet(sim):
			NightWatch.think_guard(sim, g, 0.05)
			if minds.is_empty() or minds[-1] != g.watch["mind"]:
				minds.append(g.watch["mind"])
	check(minds.find("wary") >= 0 and minds.find("goes") > minds.find("wary") and minds.find("shout") > minds.find("goes"), "he wonders, goes to look, and only then is sure", str(minds))
	check(not NightWatch.quiet(sim) and sim.night["gave"] == u.hero.hero_id, "and the alarm knows whom he saw")
	sim = night().raid
	g = post(sim)
	u = sim.living(0)[0]
	u.pos = Vector2(5.2, 8)
	g.watch["sure"] = 0.0
	g.pos = Vector2(7.2, 8)
	u.panic = 40.0
	u.flees = true
	u.set_state("walk")
	for i: int in 200:
		NightWatch._notice(sim, g, 0.05)
	near(float(g.watch["sure"]), NightWatch.HEARD_MOST, "what he only hears never makes him sure")
	sim = night().raid
	g = post(sim)
	var body: CombatUnit = sim._spawn("goblin", Vector2(8, 8))
	body.dead = true
	for i: int in 40:
		NightWatch._notice(sim, g, 0.05)
	check(float(g.watch["sure"]) >= 1.0 and g.watch["why"] == "body", "a body does")


func _orders() -> void:
	var sim: CombatSimulator = night().raid
	var g: CombatUnit = post(sim)
	var u: CombatUnit = sim.living(0)[0]
	g.hp = 1.0
	g.watch["stops"] = [{"at": g.pos, "looks": [[0, 99.0]]}]
	g.watch["i"] = 0
	u.pos = Vector2(4, 8)
	NightWatch.ordered(sim, u, g.pos)
	same(int(u.watch["prey"]), g.uid, "an arrow at a guard means him")
	for i: int in 100:
		NightWatch.think_hero(sim, u, 0.05)
		sim._tick_timers(u, 0.05)
	check(g.dead and NightWatch.quiet(sim), "and he goes down without a sound")
	NightWatch.ordered(sim, u, NightWatch.door(sim.bp))
	u.order_pos = NightWatch.door(sim.bp)
	u.pos = u.order_pos
	NightWatch.think_hero(sim, u, 0.05)
	check(u.gone, "an arrow to the door sends somebody home")


func _friends() -> void:
	var sim: CombatSimulator = night().raid
	var g: CombatUnit = post(sim)
	var u: CombatUnit = sim.living(0)[0]
	var a: CombatUnit = sim.living(0)[1]
	u.pos = Vector2(8, 8)
	a.pos = Vector2(6, 11)
	g.watch["sure"] = 0.65
	NightWatch._notice(sim, g, 0.05)
	check(g.watch["why"] == "sight", "nobody shaky helps")
	a.hero.composure = 80.0
	a.fear = 0.0
	NightWatch._notice(sim, g, 0.05)
	check(g.watch["why"] == "noise" and a.watch.has("stone"), "somebody calm throws a stone")
	sim = night().raid
	post(sim).gone = true
	u = sim.living(0)[0]
	a = sim.living(0)[1]
	u.panic = NightWatch.ROOTED
	u.flees = false
	u.pos = Vector2(8, 11)
	a.hero.personality_traits.assign(["Protective"])
	for i: int in 300:
		sim.tick()
		if u.panic <= 0.0:
			break
	check(u.panic <= 0.0 and u.saved_by == a.hero.hero_id, "somebody goes back for a friend who froze")


func _flare() -> void:
	var s: GameSession = night()
	var sim: CombatSimulator = s.raid
	var at: Vector2 = Vector2(5, 6.5)
	check(sim.rally_flare(at)["ok"], "a flare can be sent up")
	check(NightWatch.guards(sim).all(func(g: CombatUnit) -> bool: return g.watch["at"] == at and float(g.watch["sure"]) >= NightWatch.GOES), "every guard goes to look at it")
	near(NightWatch.reach_at(sim, at), NightWatch.UNDER_FLARE, "whoever stands in it is seen from everywhere")
	check(float(sim.night["edge"]) > 0.0, "and they stay half awake")


func _alarm() -> void:
	var sim: CombatSimulator = night().raid
	var n: int = sim.living(1).size()
	NightWatch.raise(sim, sim.living(0)[0], "sight")
	for i: int in 180:
		sim.tick()
	check(sim.units.filter(func(m: CombatUnit) -> bool: return m.team == 1).size() == n + 3, "an alarm brings more of them")
	check(sim.outcome == "", "and is not the end")


func _home() -> void:
	var s: GameSession = night()
	var sim: CombatSimulator = s.raid
	for m: CombatUnit in sim.living(1):
		m.gone = true
	for i: int in 3600:
		sim.tick()
	same([sim.outcome, sim.night["out"]], ["clear", true], "with nobody watching they open the cage and bring them home")
	var r: Dictionary = s.finish_expedition()["report"]
	same(s.heroes.size(), 6, "the first one freed stays")
	check(s.heroes[-1].feats.has("freed") and s.world_of(s.heroes[-1]).whole == s.world["name"] and str(r["freed"]).contains(s.heroes[-1].hero_name), "and is somebody of this world, with a name")
	var next: HeroData = s._captive()
	check(next.hero_id != s.heroes[-1].hero_id and next.hero_name != s.heroes[-1].hero_name, "the next one is somebody else")
	check(r["unseen"] and int(r["renown"]) == 45 and int(r["pay"]) == 220, "unseen is worth more")
	s = night()
	s.raid.ctl.ce = 100.0
	s.raid.emergency_evacuate()
	while s.raid.outcome == "":
		s.raid.tick()
	r = s.finish_expedition()["report"]
	check(not r["held"] and (r["gains"] as Dictionary).is_empty(), "called out without them, nothing is paid")


func _saved() -> void:
	for at: int in [300, 1200]:
		var s: GameSession = night(64)
		for i: int in at:
			s.raid.tick()
		var t: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
		for x: GameSession in [s, t]:
			while x.raid.outcome == "" and x.raid.ticks < 8000:
				x.raid.tick()
		same(var_to_bytes(t.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "a night saved after %d s ends the same way to the last number" % (at / 20))
	var plain: GameSession = raid(64, 2)
	var d: Dictionary = plain.to_dict()
	d["raid"].erase("night")
	for row: Dictionary in d["raid"]["units"]:
		row.erase("watch")
	check(GameSession.from_dict(d).raid.night.is_empty(), "a fight from before knows no night")
