class_name StairTrialRun extends RefCounted


func run(a: PackedStringArray) -> void:
	var fights: int = int(a[3]) if a.size() > 3 else 30
	var won: int = 0
	var dead: int = 0
	var there: int = 0
	var ends: Dictionary = {}
	for i: int in fights:
		var s: GameSession = TestCase.account(8000 + i, 5)
		var o: GameSession = TestCase.account(8500 + i, 5)       # the second five, from another account
		for h: HeroData in o.heroes:
			h.hero_id = "b" + h.hero_id
			s.heroes.append(h)
		TestCase.calm(s)
		s.floors_cleared = int(a[1]) - 1
		var all: Array[String] = []
		for h: HeroData in s.heroes:
			TestCase.raise_to(h, int(a[2]))
			h.stress = 10.0
			all.append(h.hero_id)
		var up: bool = a[0] == "stair"
		var second: Array[String] = []
		if up:
			second.assign(all.slice(5, 10))
		var r: Dictionary = s.start_expedition(int(a[1]), all.slice(0, 5), all[0], {}, second, "", up)
		if not r["ok"]:
			print("not started: ", r["reason"])
			continue
		while s.raid.outcome == "" and s.raid.ticks < 14000:
			s.raid.tick()
		won += int(s.raid.outcome == "clear")
		dead += s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.dead).size()
		if up:
			there += s.raid.front.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.dead).size()
			var end: String = s.raid.front.outcome if s.raid.front.outcome != "" else "saved"
			ends[end] = int(ends.get(end, 0)) + 1
	print("TRIAL %s floor %s level %s: won %d of %d, dead %.2f, on the other stair %.2f, %s" % [a[0], a[1], a[2], won, fights, dead / float(fights), there / float(fights), ends])
