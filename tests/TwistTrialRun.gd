class_name TwistTrialRun extends RefCounted
## The body of tests/TwistTrial.gd.


func run(a: PackedStringArray) -> void:
	var kinds: Array = (Twists.table()["kinds"] as Dictionary).keys() if a[4] == "all" else Array(a[4].split(","))
	for kind: String in ["plain"] + kinds:
		var sum: Dictionary = {"won": 0, "dead": 0, "secs": 0.0, "told": 0, "done": 0, "laid": 0, "stuck": 0}
		var tail: Array = []
		for i: int in int(a[3]):
			var s: GameSession = set_up(int(a[0]), int(a[1]), int(a[2]), 4100 + i * 101, kind)
			var laid: bool = not s.raid.twist.is_empty()
			var r: Dictionary = WayTrialRun.judged(s)
			sum["won"] += int(r["won"])
			sum["dead"] += int(r["dead"])
			sum["secs"] += s.raid.time / int(a[3])
			sum["stuck"] += int(s.raid.outcome == "")
			if laid:
				sum["laid"] += 1
				sum["told"] += int(int(s.raid.twist["told"]) > 0)
				sum["done"] += int(s.raid.twist["state"] == Twists.DONE)
			tail.append("%s%d" % [{"clear": "c", "wipe": "w", "evacuated": "e", "": "?"}.get(s.raid.outcome, s.raid.outcome), roundi(s.raid.time)])
		print("TWIST %-9s %s %s" % [kind, JSON.stringify(sum), " ".join(tail)])


static func set_up(floor_num: int, level: int, star: int, seed_value: int, kind: String) -> GameSession:
	var s: GameSession = TestCase.account(seed_value, 5)
	TestCase.calm(s)
	s.maps = true
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, level, star)
	s.start_expedition(floor_num, TestCase.ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	for k: String in ["surprise", "wayback", "parley"]:
		s.raid.tour.erase(k)
	fresh(s, kind)
	return s


## The same floor with this one instead of its own.
static func fresh(s: GameSession, kind: String) -> void:
	if not s.raid.twist.is_empty():
		var ids: Array[String] = s.raid_squad.duplicate()
		s.raid = null
		s.raid_squad.clear()
		Twists.resting = true
		s.start_expedition(s.floors_cleared + 1, ids, ids[0])
		Twists.resting = false
		s.raid.turn = {}
		for k: String in ["surprise", "wayback", "parley"]:
			s.raid.tour.erase(k)
	if kind != "plain":
		Twists.put(s.raid, kind, DeterministicStream.derive(s.root, "TWIST", -s.raid.bp.floor_number))


## Puts the squad on the way to it, so many metres off.
static func beside(sim: CombatSimulator, key: String, far: float) -> void:
	var at: Vector2 = Twists._before(sim, sim.twist[key], far)
	for m: CombatUnit in sim.in_it(1).duplicate():       # only the problem is to be looked at
		if m.uid != int(sim.twist["uid"]):
			m.gone = true
	for u: CombatUnit in sim.in_it(0):
		u.pos = sim.bp.land.beside(at + Vector2.from_angle(u.uid * 1.25) * 0.9, at)
		u.last_pos = u.pos
