class_name TurnTrialRun extends RefCounted
## The body of tests/TurnTrial.gd, apart because it names project classes.


func run(a: PackedStringArray) -> void:
	var floor_num: int = int(a[0])
	var level: int = int(a[1])
	var n: int = int(a[2]) if a.size() > 2 else 20
	var from: int = int(a[3]) if a.size() > 3 else 1
	var star: int = int(a[4]) if a.size() > 4 else 3
	var ways: Array = [a[5].replace("plain", "")] if a.size() > 5 else ["", "bell", "gate", "head", "hold"]
	for way: String in ways:
		var ends: Dictionary = {"clear": 0, "evacuated": 0, "wipe": 0, "": 0}
		var dead: int = 0
		var turned: int = 0
		var secs: float = 0.0
		for i: int in n:
			var s: GameSession = TestCase.account(from + i * 37, 5)
			TestCase.calm(s)
			s.floors_cleared = floor_num - 1
			for h: HeroData in s.heroes:
				h.star_rank = maxi(h.star_rank, star)
				while h.level < level and not h.at_level_cap():
					h.gain_xp(h.xp_to_next())
			s.start_expedition(floor_num, TestCase.ids(s), s.heroes[0].hero_id)
			s.raid.turn = {}
			if way == "hold":
				s.hold_back(true)
			elif way != "":
				Turn.lay(s.raid, way)
			var bot: TestBot = TestBot.new(s)
			while s.raid.outcome == "" and s.raid.ticks < 14000:
				s.raid.tick()
				if s.raid.ticks % 6 == 0:
					bot._command(s.raid)
			ends[s.raid.outcome] += 1
			turned += int(Turn.on(s.raid))
			secs += s.raid.time
			dead += s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead).size()
		print("floor %d L%d %-5s clear %3d%%  out %3d%%  wipe %3d%%  stuck %d  dead %.2f  turned %d  %3d s" % [floor_num, level, way if way != "" else "plain",
			100 * ends["clear"] / n, 100 * ends["evacuated"] / n, 100 * ends["wipe"] / n, ends[""], float(dead) / n, turned, roundi(secs / n)])
