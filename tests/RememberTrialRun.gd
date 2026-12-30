class_name RememberTrialRun extends RefCounted


func run(a: PackedStringArray) -> void:
	var fights: int = int(a[3]) if a.size() > 3 else 40
	var won: int = 0
	var dead: int = 0
	var secs: float = 0.0
	var ends: Dictionary = {}
	for i: int in fights:
		var s: GameSession = TestCase.account(7000 + i, 6)
		TestCase.calm(s)
		s.floors_cleared = int(a[1]) - 1
		var squad: Array[String] = TestCase.ids(s)
		for h: HeroData in s.heroes:
			TestCase.raise_to(h, int(a[2]))
			h.stress = 10.0
		if a[0] == "grudge":
			s.grudge = {"kind": "raider", "name": "Half-Ear", "lost": "an ear", "by": s.hero(squad[2]).given_name(), "by_id": squad[2], "floor": int(a[1]), "day": 1, "looks": 0}
		if a[0] == "left":
			var h: HeroData = s.heroes[5]
			s.left = {"state": "up", "id": "", "name": h.given_name(), "rival": "x", "doctrine": "Tactician", "floor": int(a[1]), "until": 99, "friend": "", "hero": h.to_dict()}
		if not s.start_expedition(int(a[1]), squad, squad[0])["ok"]:
			continue
		while s.raid.outcome == "" and s.raid.ticks < 14000:
			s.raid.tick()
		won += int(s.raid.outcome == "clear")
		dead += s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.dead).size()
		secs += s.raid.time
		var end: String = str(s.raid.guest.get("state", "")) if a[0] == "left" else "killed" if str(s.raid.grudge.get("killer", "")) != "" else "lives"
		ends[end] = int(ends.get(end, 0)) + 1
	print("TRIAL %s floor %s level %s: won %d of %d, dead %.2f, %.0f s, %s" % [a[0], a[1], a[2], won, fights, dead / float(fights), secs / fights, ends])
