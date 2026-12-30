class_name ArmsTrialRun extends RefCounted
## The body of tests/ArmsTrial.gd.


func run(a: PackedStringArray) -> void:
	for i: int in int(a[4]):
		for kind: String in (Tables.table("heroes")["weapons"] as Dictionary).keys() if a.size() < 6 else a.slice(5):
			var s: GameSession = TestCase.account(int(a[3]) + i * 101, 5)
			TestCase.calm(s)
			s.floors_cleared = int(a[0]) - 1
			s.heroes[0].weapon["kind"] = kind
			for h: HeroData in s.heroes:
				WayTrialRun.ready_for(h, int(a[1]), int(a[2]))
			s.start_expedition(int(a[0]), TestCase.ids(s), s.heroes[0].hero_id)
			s.raid.turn = {}
			var r: Dictionary = WayTrialRun.judged(s)
			print("ARMS ", JSON.stringify({"floor": int(a[0]), "seed": int(a[3]) + i * 101, "kind": kind, "worth": r["worth"], "won": int(r["won"]), "dead": r["dead"]}))
