class_name LobbyLogRun extends RefCounted
## The body of tests/LobbyLog.gd, apart because it names project classes. Time goes by through the live clock at 3x.


func run(a: PackedStringArray) -> void:
	var seed_value: int = SeedManager.seed_from_text(a[0]) if a.size() > 0 else 2024
	var people: int = int(a[1]) if a.size() > 1 else 5
	var days: int = int(a[2]) if a.size() > 2 else 3
	var s: GameSession = GameSession.create(seed_value, "Standard")
	s.citadel.gold = 20000
	for i: int in people:
		s.summon("normal")
	var posts: Array[String] = ["yard", "mess", "smithy"]
	for i: int in mini(posts.size(), people):
		s.assign_hero_to_station(s.heroes[i].hero_id, posts[i])
	print("# %d people, %d days (seed %d)\n" % [people, days, seed_value])
	for h: HeroData in s.heroes:
		print("- **%s**, %s, %s. %s" % [h.given_name(), h.profession.to_lower(), "posted to %s" % LobbyLife.rules()["places"][h.station] if h.station != "barracks" else "free to choose", " and ".join(h.personality_traits)])
	var rows: Dictionary = {}                    # hero id -> [{do, why, from, to}]
	var said: Array[Dictionary] = []
	var had: int = s.notes.size()
	var end: int = s.clock.hours + days * 24
	while s.clock.hours < end:
		if s.feed_live(3.0 / 60.0) == 0:
			continue
		for n: Dictionary in s.notes.slice(had):
			said.append(n)
		if not s.decision.is_empty():
			said.append({"at": s.clock.label(), "text": "(You are asked: %s)" % s.decision["title"]})
			s.decision = {}
		had = s.notes.size()
		for h: HeroData in s.heroes:
			var mine: Array = rows.get_or_add(h.hero_id, [])
			var now: Dictionary = h.lately[-1]
			if not mine.is_empty() and mine[-1]["from"] == now["from"]:
				mine[-1] = now.duplicate()
			else:
				mine.append(now.duplicate())
	for h: HeroData in s.heroes:
		print("\n## %s\n" % h.given_name())
		for day: int in range(1, days + 2):
			var line: Array[String] = []
			for r: Dictionary in rows[h.hero_id]:
				if int(r["from"]) / 24 + 1 == day:
					line.append("%s %s (%s)" % [LobbyLife.span(r).replace(":00 to ", "-").replace(":00", ""), LobbyLife.name_of(r["do"]).to_lower(), LobbyLife.reason(r).trim_suffix(".")])
			if not line.is_empty():
				print("Day %d: %s\n" % [day, "; ".join(line)])
	print("\n## What was said\n")
	for n: Dictionary in said:
		print("- %s  %s" % [n["at"], n["text"]])
