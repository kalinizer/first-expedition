class_name DoorTrialRun extends RefCounted
## The body of tests/DoorTrial.gd, apart because it names project classes.


## An account whose squad has reached a level and may walk any door today.
static func squad_at(seed_value: int, depth: int, level: int, difficulty: String = "Standard") -> GameSession:
	var s: GameSession = TestCase.account(seed_value, 5, difficulty)
	s.floors_cleared = depth
	for h: HeroData in s.heroes:
		TestCase.raise_to(h, level)
		h.persistent_injuries.clear()
	TestCase.calm(s)
	return s


## Moves the clock to a day on which this door stands open.
static func wait_for(s: GameSession, id: String) -> void:
	while id != "" and not SideDoors.on_day(SideDoors.day(s)).has(id):
		s.clock.hours += 24


## Puts a squad through a door of any depth, whatever the rules would give them.
static func through(s: GameSession, f: int) -> void:
	var sworn: Array[String] = TestCase.ids(s)
	s.start_expedition(f, sworn, s.heroes[0].hero_id)
	if s.raid == null:
		push_error("Nobody went: depth %d, theirs is %d" % [f % 100, SideDoors.depth(s)])


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 20
	var depth: int = int(a[1]) if a.size() > 1 else 4
	var level: int = int(a[2]) if a.size() > 2 else 11
	var from: int = int(a[3]) if a.size() > 3 else 1
	var only: String = a[4] if a.size() > 4 else "all"
	var difficulty: String = a[5] if a.size() > 5 else "Standard"
	var kinds: Array = ["patrol"] + (SideDoors.table()["doors"] as Dictionary).keys()
	for id: String in kinds:
		if only != "all" and only != id:
			continue
		var ends: Dictionary = {"clear": 0, "evacuated": 0, "wipe": 0, "": 0}
		var sums: Dictionary = {"dead": 0.0, "hurt": 0.0, "xp": 0.0, "secs": 0.0, "burnt": 0.0}
		var got: Dictionary = {}
		for i: int in n:
			var s: GameSession = squad_at(from + i * 37, depth, level, difficulty)
			wait_for(s, "" if id == "patrol" else id)
			var f: int = depth if id == "patrol" else int(SideDoors.table()["doors"][id]["n"]) * 100 + depth
			while id == "patrol" and Tables.table("floors_1_20")["floors"][str(f)]["mode"] == "Boss":
				f -= 1
			through(s, f)
			var bot: TestBot = TestBot.new(s)
			while s.raid.outcome == "" and s.raid.ticks < 14000:
				s.raid.tick()
				if s.raid.ticks % 6 == 0:
					bot._command(s.raid)
			ends[s.raid.outcome] += 1
			sums["secs"] += s.raid.time / n
			if s.raid.outcome == "":
				continue
			for u: CombatUnit in s.raid.living(0):
				sums["burnt"] += float(int(u.lowest < 0.34)) / n
			var r: Dictionary = s.finish_expedition()["report"]
			sums["dead"] += float((r["dead"] as Array).size()) / n
			sums["hurt"] += float((r["injured"] as Dictionary).size()) / n
			for row: Dictionary in r["rows"]:
				sums["xp"] += float(row["xp"]) / n / (r["rows"] as Array).size()
			for k: String in r["gains"]:
				got[k] = float(got.get(k, 0.0)) + float(r["gains"][k]) / n
		var bits: Array[String] = []
		for k: String in got:
			if got[k] > 0.0:
				bits.append("%s %s" % [k, str(snappedf(got[k], 0.1))])
		print("%s depth %d L%d  %-8s  clear %3d%%  out %3d%%  wipe %3d%%  stuck %d  dead %.2f  hurt %.2f  %3d s  xp %d  %s" % [difficulty, depth, level, id, 100 * ends["clear"] / n,
			100 * ends["evacuated"] / n, 100 * ends["wipe"] / n, ends[""], sums["dead"], sums["hurt"], roundi(sums["secs"]), roundi(sums["xp"]), ", ".join(bits)])
