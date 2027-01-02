class_name BossTrialRun extends RefCounted
## The body of tests/BossTrial.gd. A kind may be given with its second half, as in "wed/hunts"; otherwise the halves go round.


func run(a: PackedStringArray) -> void:
	var kinds: Array = (BossWays.table()["kinds"] as Dictionary).keys() if a[4] == "all" else Array(a[4].split(","))
	var halves: Array = (BossWays.table()["asks"] as Dictionary).keys()
	for kind: String in ["plain"] + kinds:
		var sum: Dictionary = {"won": 0, "dead": 0, "secs": 0.0, "duels": 0, "stood": 0, "stuck": 0}
		var tail: Array = []
		for i: int in int(a[3]):
			var s: GameSession = set_up(int(a[0]), int(a[1]), int(a[2]), 4100 + i * 101, kind if kind.contains("/") or kind == "plain" else "%s/%s" % [kind, halves[i % halves.size()]])
			var r: Dictionary = WayTrialRun.judged(s)
			sum["won"] += int(r["won"])
			sum["dead"] += int(r["dead"])
			sum["secs"] += s.raid.time / int(a[3])
			sum["stuck"] += int(s.raid.outcome == "")
			for e: Dictionary in s.raid.timeline:
				sum["duels"] += int(e["kind"] == "boss_duel" and e["taken"])
				sum["stood"] += int(e["kind"] == "boss_duel_over" and e["stood"])
			tail.append("%s%d" % [{"clear": "c", "wipe": "w", "evacuated": "e", "": "?"}.get(s.raid.outcome, s.raid.outcome), roundi(s.raid.time)])
		print("BOSS %-7s %s %s" % [kind, JSON.stringify(sum), " ".join(tail)])


static func set_up(floor_num: int, level: int, star: int, seed_value: int, way: String) -> GameSession:
	var s: GameSession = TestCase.account(seed_value, 5)
	TestCase.calm(s)
	s.maps = true
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, level, star)
	BossWays.resting = true
	s.start_expedition(floor_num, TestCase.ids(s), s.heroes[0].hero_id)
	BossWays.resting = false
	if way != "plain":
		BossWays.put(s.raid, way.get_slice("/", 0), way.get_slice("/", 1), false, false)
	return s
