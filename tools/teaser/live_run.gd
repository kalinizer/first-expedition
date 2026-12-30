extends RefCounted
## SEED DAYS FOLDER: the bot of ClimbRun lives an account, and it is kept for the film (user://teaser/lived_SEED.bin)
func run(a: PackedStringArray) -> void:
	var c: ClimbRun = ClimbRun.new()
	var s: GameSession = GameSession.create(int(a[0]), "Standard")
	HomeDimension.begin(s)
	var bot: TestBot = TestBot.new(s)
	var out: Dictionary = {"trials": 0, "promoted": 0, "doors": {}}
	while s.clock.day() < int(a[1]) and s.floors_cleared < 22:
		c._morning(s, bot, out)
		var f: int = s.floors_cleared + 1
		var level: float = bot.average_level()
		var patrol: bool = f > 1 and s.heroes.size() >= 5 and (bot.squad().size() < 5 or level < c._ready_for(s, f))
		var hurt: int = s.heroes.filter(func(h: HeroData) -> bool: return not h.persistent_injuries.is_empty() or h.stress > 60.0).size()
		if hurt * 2 <= s.heroes.size():
			bot.go(c._patrol(s, level) if patrol else f)
		c._morning(s, bot, out)
		s.wait_until_dawn()
		if s.clock.day() % 10 == 0 or s.clock.day() >= int(a[1]):
			var w: FileAccess = FileAccess.open(a[2] + "/lived_%s.bin" % a[0], FileAccess.WRITE)
			w.store_buffer(var_to_bytes(s.to_dict()))
			w.close()
	print("LIVED seed %s day %d floor %d people %d dead %d stars %s techniques %s schools %s nemesis %s grudge %s left %s house %s" % [a[0], s.clock.day(), s.floors_cleared, s.heroes.size(), s.memorial.fallen.size(), s.heroes.map(func(h: HeroData) -> int: return h.star_rank),
		s.heroes.map(func(h: HeroData) -> int: return h.fused_skills.size()), (s.evolve.get("schools", {}) as Dictionary).values().map(func(r: Dictionary) -> String: return r["name"]), s.nemesis.get("name", ""), s.grudge.get("name", ""), s.left.get("name", ""), s.citadel.levels])
	for h: HeroData in s.heroes:
		print("  ", h.hero_id, " ", h.given_name(), " star ", h.star_rank, " lv ", h.level, " ", h.personality_traits, " memories ", h.memories.size(), " trauma ", h.trauma, " forms ", h.fused_skills)
