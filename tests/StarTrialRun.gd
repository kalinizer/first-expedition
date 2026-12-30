class_name StarTrialRun extends RefCounted
## Only the rank is changed, not health or strength, so the difference is the act alone.


func run(a: PackedStringArray) -> void:
	var fights: int = int(a[3]) if a.size() > 3 else 40
	var won: int = 0
	var dead: int = 0
	var used: int = 0
	for i: int in fights:
		var s: GameSession = TestCase.account(9000 + i, 5)
		TestCase.calm(s)
		s.floors_cleared = int(a[1]) - 1
		var squad: Array[String] = TestCase.ids(s)
		for h: HeroData in s.heroes:
			TestCase.raise_to(h, int(a[2]))
			h.stress = 10.0
		var h: HeroData = s.heroes[i % 5]
		if a[0] != "none":
			h.star_rank = 5
		if not s.start_expedition(int(a[1]), squad, squad[0])["ok"]:
			continue
		s.raid.slighted.assign([h.hero_id] if a[0] == "broken" else [])
		while s.raid.outcome == "" and s.raid.ticks < 14000:
			s.raid.tick()
		won += int(s.raid.outcome == "clear")
		dead += s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.dead).size()
		used += int(s.raid.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "sign"))
	print("TRIAL %s floor %s level %s: won %d of %d, dead %.2f, act used in %d" % [a[0], a[1], a[2], won, fights, dead / float(fights), used])
