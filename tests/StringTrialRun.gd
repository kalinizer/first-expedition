class_name StringTrialRun extends RefCounted
## The body of tests/StringTrial.gd.


func run(a: PackedStringArray) -> void:
	for off: bool in [true, false]:
		var sum: Dictionary = {"won": 0, "dead": 0, "secs": 0.0}
		for i: int in int(a[4]):
			var s: GameSession = TestCase.account(int(a[3]) + i * 101, 5)
			TestCase.calm(s)
			s.floors_cleared = int(a[0]) - 1
			for h: HeroData in s.heroes:
				WayTrialRun.ready_for(h, int(a[1]), int(a[2]))
			Strings.resting = off
			s.start_expedition(int(a[0]), TestCase.ids(s), s.heroes[0].hero_id)
			s.raid.turn = {}
			var r: Dictionary = WayTrialRun.judged(s)
			sum["won"] += int(r["won"])
			sum["dead"] += int(r["dead"])
			sum["secs"] += s.raid.time / int(a[4])
		Strings.resting = false
		print("STRINGS floor %s %s %s" % [a[0], "without" if off else "with", JSON.stringify(sum)])
