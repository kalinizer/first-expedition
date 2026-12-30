class_name MindsRun extends RefCounted
## The body of tests/Minds.gd.


func run(a: PackedStringArray) -> void:
	var s: GameSession
	if a.is_empty() or a[0] == "life":
		s = LifeTrialRun.lived(4, 9, 2, 5, 12)
	else:
		s = _open(a[0])
	for line: String in report(s, a[1] if a.size() > 1 else ""):
		print(line)


static func report(s: GameSession, who: String = "") -> Array[String]:
	var out: Array[String] = ["DAY %d, learning is %s, rules version %d" % [s.clock.day(), "on" if Habits.on() else "OFF", int(Ways.table()["version"])]]
	for h: HeroData in s.heroes:
		if h.habits.is_empty() or who != "" and not h.hero_name.contains(who):
			continue
		out.append("")
		out.append("%s, %s, %s" % [h.hero_name, h.weapon["kind"], ", ".join(h.personality_traits)])
		for sort: String in h.habits.get("met", {}):
			out.append("  %-7s met %2d, usual %s, sure %+.2f, ways %s" % [sort, h.habits["met"][sort], h.habits["usual"].get(sort, []), Habits.sure(h, sort), (h.habits["ways"] as Dictionary).get(sort, {})])
		for key: String in h.habits.get("sum", {}):
			var row: Array = h.habits["sum"][key]
			out.append("  evidence %-16s %+.2f of %.1f, from %d fights: %s" % [key, row[0], Habits.rule("need"), row[1], row[2]])
		for sort: String in h.habits.get("trying", {}):
			var t: Dictionary = h.habits["trying"][sort]
			out.append("  on trial %s/%s: %d of %d fights, %+.3f a fight against what was usual" % [sort, t["way"], t["n"], Habits.rule("try"), float(t["sum"]) / maxi(1, int(t["n"]))])
		for key: String in h.habits.get("off", {}):
			out.append("  left alone %s for %d more fights" % [key, h.habits["off"][key]])
		for row: Dictionary in h.habits.get("log", []):
			out.append("  Day %d, Floor %d: %s/%s %+.2f -> %+.2f because %s | %s%s | \"%s\"" % [row["day"], row["floor"], row["sort"], row["way"], row["from"], row["to"], row["why"], row["state"],
				" at %+.3f a fight on Day %d" % [row["better"], row["judged"]] if row.has("better") else "", Habits.told(h, row)])
		out.append("  fought beside %s, plans %s" % [h.habits.get("with", {}), h.habits.get("plans", {})])
	out.append("")
	out.append("THE HOUSE  known %.2f, leans to %s" % [Drill.known(s.heroes), Drill.like(s.heroes)])
	for key: String in s.evolve.get("custom", {}):
		out.append("  custom %s %s" % [key, s.evolve["custom"][key]])
	out.append("THE OTHER SIDE")
	for f: String in s.evolve.get("folk", {}):
		out.append("  floor %s: %s, because %s" % [f, s.evolve["folk"][f]["ways"], s.evolve["folk"][f]["why"]])
	return out


static func _open(path: String) -> GameSession:
	var d: Dictionary = IronmanSerializer.read(path)
	return GameSession.from_dict(d["data"])
