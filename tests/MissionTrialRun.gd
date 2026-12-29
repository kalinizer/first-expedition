class_name MissionTrialRun extends RefCounted
## The body of tests/MissionTrial.gd, apart because it names project classes.


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 20
	var level: int = int(a[1]) if a.size() > 1 else 5
	var from: int = int(a[2]) if a.size() > 2 else 1
	var difficulty: String = a[3] if a.size() > 3 else "Standard"
	for row: Array in [[1, "", 0], [1, "escort", 0], [1, "escort", 80], [2, "", 0], [2, "siege", 0], [2, "siege", 80]]:
		if a.size() > 4 and row[1] != a[4]:
			continue
		var ends: Dictionary = {"clear": 0, "evacuated": 0, "wipe": 0, "": 0}
		var lost: int = 0
		var dead: int = 0
		var secs: float = 0.0
		var ward: float = 0.0
		var gold: int = 0
		for i: int in n:
			var s: GameSession = TestCase.account(from + i * 37, 5, difficulty)
			TestCase.calm(s)
			s.floors_cleared = 3
			for h: HeroData in s.heroes:
				h.artisan_aptitudes["carpentry"] = 0
				while h.level < level and not h.at_level_cap():
					h.gain_xp(h.xp_to_next())
			s.heroes[0].artisan_aptitudes["carpentry"] = row[2]
			s.start_expedition(row[0], TestCase.ids(s), s.heroes[0].hero_id, {}, [] as Array[String], row[1])
			var bot: TestBot = TestBot.new(s)
			while s.raid.outcome == "" and s.raid.ticks < 14000:
				s.raid.tick()
				if s.raid.ticks % 6 == 0:
					bot._command(s.raid)
			ends[s.raid.outcome] += 1
			secs += s.raid.time
			if row[1] != "":
				ward += float(s.raid.ward()["hp"]) / float(s.raid.ward()["max_hp"])
				lost += int(float(s.raid.ward()["hp"]) <= 0.0)
			if s.raid.outcome != "":
				var r: Dictionary = s.finish_expedition()["report"]
				dead += (r["dead"] as Array).size()
				gold += int((r["gains"] as Dictionary).get("gold", 0))
		print("%s L%d  floor %d %-7s wood %2d  clear %3d%%  out %3d%%  wipe %3d%%  stuck %d  ward lost %3d%%  ward left %3d%%  dead %.2f  %3d s  gold %d" % [difficulty, level, row[0], row[1] if row[1] != "" else "patrol", row[2],
			100 * ends["clear"] / n, 100 * ends["evacuated"] / n, 100 * ends["wipe"] / n, ends[""], 100 * lost / n, roundi(100.0 * ward / n), float(dead) / n, roundi(secs / n), gold / n])
