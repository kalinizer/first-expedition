class_name LifeTrialRun extends RefCounted
## The body of tests/LifeTrial.gd. The same five people go up to the same floor again and again, and nothing about them grows
## but what they have learned: body, skills, nerves and wounds are put back after every fight, and the dead get up. So whatever
## changes over the fights is learning and nothing else. Every arm sees the same people and the same dice.
##   none  nobody learns     own  people and squads do     folk  only the enemy does     all  both sides
##   hunch  own, and the network of HUNCH (a state file of tools/dev/train_hunch.py) with it
##   stuck  five who drift apart in every fight, and never learn     mends  the same five, learning


func run(a: PackedStringArray) -> void:
	for i: int in int(a[4]):
		for arm: String in a.slice(6):
			var r: Dictionary = life(int(a[0]), int(a[1]), int(a[2]), int(a[3]) + i * 101, int(a[5]), arm)
			r.erase("account")
			print("LIFE ", JSON.stringify(r))


## The account such a career leaves behind, for tests/Minds.gd.
static func lived(floor_num: int, level: int, star: int, seed_value: int, fights: int) -> GameSession:
	return life(floor_num, level, star, seed_value, fights, "all")["account"]


static func life(floor_num: int, level: int, star: int, seed_value: int, fights: int, arm: String, changed: Dictionary = {}) -> Dictionary:
	var s: GameSession = TestCase.account(seed_value, 5)
	TestCase.calm(s)
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, level, star)
	var was: Array[Dictionary] = []
	for h: HeroData in s.heroes:
		was.append(h.to_dict())
	if arm == "stuck" or arm == "mends":
		for h: HeroData in s.heroes:
			h.habits = Habits.sound({"ways": {"swarm": {"together": -1.0}, "shots": {"together": -1.0}, "brutes": {"together": -1.0}, "boss": {"together": -1.0}}})
	Hunch.trial = PackedFloat32Array(JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("HUNCH")))["w"]) if arm == "hunch" else PackedFloat32Array()
	var trouble: Dictionary = {}
	var out: Dictionary = {"trouble": trouble, "floor": floor_num, "level": level, "seed": seed_value, "arm": arm, "worth": [], "won": [], "dead": [], "said": []}
	for n: int in fights:
		if n == int(changed.get("at", -1)):  # somebody else takes a place: see tests/cases/x_evolve.gd
			(changed["how"] as Callable).call(s, was)
		s.start_expedition(floor_num, TestCase.ids(s), s.heroes[0].hero_id)
		s.raid.turn = {}
		var r: Dictionary = WayTrialRun.judged(s)
		out["worth"].append(snappedf(r["worth"], 0.001))
		out["won"].append(int(r["won"]))
		out["dead"].append(r["dead"])
		for plan: String in s.raid.mind.get("held", {}):
			var gave: float = 0.0
			var took: float = 0.0
			for other: String in s.raid.mind["held"]:
				gave += float(s.raid.mind["held"][other][1])
				took += float(s.raid.mind["held"][other][2])
			var row: Array = s.raid.mind["held"][plan]
			if float(row[0]) >= 4.0 and float(row[1]) + float(row[2]) > 0.0:
				(out.get_or_add("held", {}) as Dictionary).get_or_add(plan, []).append(snappedf(float(row[1]) / (float(row[1]) + float(row[2])) - gave / (gave + took), 0.001))
		for u: CombatUnit in s.raid.units:
			if u.hero != null:
				for m: String in ["caught_alone", "worn_down", "swamped", "out_of_breath", "friend_fell", "big_hit", "caught_close"]:
					var seen: Array = trouble.get_or_add(m, [])
					seen.resize(n + 1)
					seen[n] = float(seen[n] if seen[n] != null else 0.0) + Lived.total(u, m)
		if arm in ["own", "all", "mends", "hunch"]:
			var home: Array[HeroData] = []
			for u: CombatUnit in s.raid.units:
				if u.hero != null:       # the dead of a trial get up again, and know what killed them
					home.append(u.hero)
					for l: Dictionary in Habits.learn(u.hero, s.raid, u, s.clock.day()):
						out["said"].append("%d %s" % [n + 1, l["line"]])
			for l: Dictionary in Drill.learn(s.raid, home, s.clock.day()):
				out["said"].append("%d %s" % [n + 1, l["line"]])
		if arm == "folk" or arm == "all":
			for l: Dictionary in Folk.learn(s, s.raid, floor_num):
				out["said"].append("%d %s" % [n + 1, l["line"]])
			Folk.dawn(s)
		s.raid = null
		s.raid_squad.clear()
		s.clock.hours += 24
		for i: int in s.heroes.size():
			var habits: Dictionary = s.heroes[i].habits
			s.heroes[i] = HeroData.from_dict(was[i])
			s.heroes[i].habits = habits
	out["ways"] = s.heroes.map(func(h: HeroData) -> Dictionary: return h.habits.get("ways", {}))
	out["plans"] = Drill.like(s.heroes)
	out["known"] = Drill.known(s.heroes)
	out["folk"] = Folk.for_fight(s, floor_num)
	out["account"] = s
	return out
