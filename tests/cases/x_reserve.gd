extends TestCase
## The second squad steps into the fight.


func title() -> String:
	return "The second squad steps in"


func open(seed_value: int, floor_num: int = 2, level: int = 8) -> GameSession:
	var s: GameSession = account(seed_value, 8)
	calm(s)
	s.floors_cleared = 3
	for h: HeroData in s.heroes:
		raise_to(h, level)
	var all: Array[String] = ids(s, 8)
	s.start_expedition(floor_num, all.slice(0, 5), all[0], {}, all.slice(5, 8))
	return s


func fall(s: GameSession, n: int) -> void:
	for i: int in n:
		s.raid._kill_hero(s.raid.living(0)[0], "a test")


func run() -> void:
	var s: GameSession = open(8800)
	if s.raid == null:
		check(false, "the expedition starts with eight people")
		return
	var sim: CombatSimulator = s.raid
	same([sim.keepers.size(), sim.bench.size()], [3, 3], "three hold the portal")
	check(not s.send_reserve()["ok"], "with five on the field there is no room")
	for i: int in 60:
		sim.tick()
	fall(s, 2)
	sim.ctl.ce = Reserve.COST - 1.0
	check(not s.send_reserve()["ok"] and sim.living(0).size() == 3, "it takes energy")
	sim.ctl.ce = 100.0
	var going: Array[String] = Reserve.willing(sim).slice(0, 2)
	sim.bench[sim.keepers[2]].loyalty = 60.0
	var r: Dictionary = s.send_reserve()
	same([r["ok"], r["went"], sim.living(0).size()], [true, going, 5], "two step in for the two who fell")
	same([sim.keepers.size(), s.support.size(), s.raid_squad.size()], [1, 1, 7], "one is left at the portal")
	check(going.all(func(id: String) -> bool: return s.raid_start.has(id)), "they are part of the squad now")
	check(sim.ctl.ce == 100.0 - Reserve.COST, "and it was paid for")
	for u: CombatUnit in sim.living(0):
		check(Rect2(Vector2.ZERO, sim.bp.size).has_point(u.pos), "%s stands on the field" % u.label)
	for f: String in ["line", "wedge", "column", "loose"]:
		sim.plan["formation"] = f
		var seats: Array = sim.living(0).map(func(u: CombatUnit) -> Vector2: return sim._formation_place(u))
		same(seats.size(), 5, "everybody has a place in a %s" % f)
	# saved and opened again in the middle
	var copy: GameSession = GameSession.from_dict(s.to_dict())
	same([copy.raid.living(0).size(), copy.raid.bench.size()], [5, 1], "a save keeps who is in and who waits")
	copy.raid.living(0)[0].dead = true
	copy.raid.ctl.ce = 100.0
	check(copy.send_reserve()["ok"], "and the last one can still go in")
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
	var rep: Dictionary = s.finish_expedition()["report"]
	same((rep["dead"] as Array).size() + (rep["survivors"] as Array).size(), 7, "all seven are accounted for")
	check((rep["timeline"] as Array).any(func(e: Dictionary) -> bool: return e["kind"] == "reserve"), "the debrief tells who stepped in")
	same([s.support.size(), s.raid_squad.size()], [0, 0], "nobody is left behind in a list")
	_again()
	_unwilling()
	finished = true


## Looked at again, they step in at the same moment.
func _again() -> void:
	var s: GameSession
	var in_it: bool = false
	for n: int in 8:                     # the first of these fights in which it comes to that
		s = open(8801 + n, 3, 2)
		while s.raid.outcome == "" and s.raid.ticks < 9000:
			s.raid.tick()
			if Reserve.problem(s.raid) == "":
				s.send_reserve()
		in_it = s.raid.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "reserve")
		if in_it:
			break
	check(in_it, "somebody fell and somebody stepped in")
	s.finish_expedition()
	var sim: CombatSimulator = Rewatch.open(s)
	while sim.outcome == "" and sim.ticks < 9000:
		sim.tick()
	check(Rewatch.same(s, sim), "the fight can be looked at again and comes out the same")


func _unwilling() -> void:
	var s: GameSession = open(8802)
	for id: String in s.support:
		s.hero(id).loyalty = 0.0
		s.hero(id).stress = 100.0
	fall(s, 1)
	s.raid.ctl.ce = 100.0
	check(not s.send_reserve()["ok"], "nobody is pushed through who would not go")
