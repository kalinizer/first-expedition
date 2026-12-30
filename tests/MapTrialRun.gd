class_name MapTrialRun extends RefCounted
## The body of tests/MapTrial.gd.


func run(a: PackedStringArray) -> void:
	for i: int in int(a[4]):
		var seed_value: int = int(a[3]) + i * 101
		for with: bool in [false, true]:
			var s: GameSession = TestCase.account(seed_value, 5)
			TestCase.calm(s)
			s.maps = with
			s.floors_cleared = int(a[0]) - 1
			for h: HeroData in s.heroes:
				WayTrialRun.ready_for(h, int(a[1]), int(a[2]))
			s.start_expedition(int(a[0]), TestCase.ids(s), s.heroes[0].hero_id)
			s.raid.turn = {}
			var t0: int = Time.get_ticks_usec()
			var r: Dictionary = WayTrialRun.judged(s)
			var sim: CombatSimulator = s.raid
			var row: Dictionary = {"floor": int(a[0]), "seed": seed_value, "with": with, "worth": r["worth"], "won": int(r["won"]), "dead": r["dead"], "secs": sim.time, "out": sim.outcome, "us": (Time.get_ticks_usec() - t0) / maxf(1.0, sim.ticks)}
			if with and Explore.on(sim):
				row.merge({"rooms": sim.bp.rooms.size(), "been": (sim.tour["looked"] as Array).size(), "way": FloorRooms.way(sim.bp).size(), "finds": (sim.tour["finds"] as Array).size(),
					"got": (sim.tour["finds"] as Array).filter(func(f: Dictionary) -> bool: return f["by"] != "").size()})
			print("MAP ", JSON.stringify(row))
