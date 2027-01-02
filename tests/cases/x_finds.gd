extends TestCase
## Things brought home that are no loot: once each, a morning that asks about it, and what stays in the house. See Finds.


func title() -> String:
	return "Finds: brought home, asked about, kept"


func run() -> void:
	_table()
	_home()
	_mornings()
	_kept()
	_on()
	_days()
	finished = true


func _table() -> void:
	var wrong: Array[String] = []
	var stays: Array[String] = []
	for id: String in Finds.table()["finds"]:
		if Chains.row("find_" + id).is_empty():
			wrong.append(id)
	for e: Dictionary in Tables.table("events")["events"]:
		for c: Dictionary in e["choices"]:
			for k: String in c:
				if not ["id", "label", "hint", "effects", "next", "gold", "gold_each", "scrap", "rations", "needs"].has(k):
					wrong.append("%s %s: %s is not read" % [e["id"], c["id"], k])
			if (c["effects"] as Dictionary).has("keep"):
				stays.append(c["effects"]["keep"])
			if (c["effects"] as Dictionary).has("closer") and e.has("cast") and not (e["cast"] as Dictionary).has("friend"):
				wrong.append("%s: closer to nobody" % e["id"])
	for k: String in stays:
		if not (Finds.table()["kept"] as Dictionary).has(k):
			wrong.append("kept " + k)
	for k: String in Finds.table()["kept"]:
		if k != "_note" and not stays.has(k):
			wrong.append("nobody can keep " + k)
	check(wrong.is_empty(), "every find has a morning, and every choice does what it says", str(wrong))


func _report(s: GameSession) -> Dictionary:
	return {"outcome": "clear", "floor": 2, "survivors": s.heroes.map(func(h: HeroData) -> String: return h.hero_id)}


func _home() -> void:
	var s: GameSession = account(811, 6)
	var seen: Array = []
	var won: int = 0
	while won < 400 and seen.size() < (Finds.table()["finds"] as Dictionary).size():
		won += 1
		var r: Dictionary = _report(s)
		Finds.bring_home(s, r)
		if r.has("brought"):
			seen.append(Finds.open(s)["id"])
			check(not str(r["brought"]["text"]).contains("{"), "the report names who found it", r["brought"]["text"])
			var again: Dictionary = _report(s)
			for i: int in 20:
				Finds.bring_home(s, again)
			check(not again.has("brought"), "one at a time")
			s.hearth["finds"].erase("open")
	var once: Dictionary = {}
	for id: String in seen:
		once[id] = true
	check(once.size() == seen.size() and seen.size() == (Finds.table()["finds"] as Dictionary).size(), "everything comes once and nothing twice", "%d in %d floors" % [seen.size(), won])
	check(won > 15, "not after every floor", str(won))
	var lost: Dictionary = _report(s)
	s.hearth.erase("finds")
	lost["outcome"] = "wipe"
	for i: int in 30:
		Finds.bring_home(s, lost)
	check(not lost.has("brought"), "nothing from a floor that was lost")


## Each of them comes up, can be answered in every way, and a story of two mornings has its second.
func _mornings() -> void:
	var wrong: Array[String] = []
	for id: String in Finds.table()["finds"]:
		for c: Dictionary in Chains.row("find_" + id)["choices"]:
			var s: GameSession = account(812, 7)
			s.citadel.gold = 5000
			s.hearth["finds"] = {"seen": [id], "open": {"id": id, "day": s.clock.day(), "floor": 2, "who": s.heroes[2].hero_id}}
			var e: Dictionary = CourtyardEvents._find("find_" + id, s, DeterministicStream.derive(1, "EVENT", 1))
			if e.is_empty() or e["subject"] != s.heroes[2].hero_id:
				wrong.append("%s does not come up" % id)
				continue
			e["id"] = "find_" + id
			s.decision = e
			for w: Dictionary in s.decision_choices():
				if str(w["label"] + w["hint"]).contains("{"):
					wrong.append("%s %s: %s" % [id, w["id"], w["hint"]])
			var got: Dictionary = s.resolve_decision(c["id"])
			if not got["ok"] or not Finds.open(s).is_empty():
				wrong.append("%s %s: %s" % [id, c["id"], got])
			if (c["effects"] as Dictionary).has("keep") and Finds.kept(s).size() != 1:
				wrong.append("%s %s is not kept" % [id, c["id"]])
			if c.has("next"):
				var back: Dictionary = Chains.due(s, s.clock.day() + 30)
				if back.get("id", "") != c["next"]["ways"][0]["id"]:
					wrong.append("%s %s does not come back" % [id, c["id"]])
	check(wrong.is_empty(), "every one of them can be answered in every way", str(wrong.slice(0, 6)))


func _kept() -> void:
	var s: GameSession = account(813, 6)
	s.hearth["finds"] = {"seen": [], "kept": [{"id": "bread_row", "day": 1}, {"id": "lantern", "day": 1}, {"id": "leaning_leaf", "day": 1}]}
	for h: HeroData in s.heroes:
		h.stress = 40.0
	s.heroes[3].stress = 70.0
	s.bonds.ties.clear()                  # some arrive with an old quarrel
	var food: float = s.citadel.rations
	Finds.dawn(s)
	check(s.citadel.rations > food, "the row of bread gives bread")
	check(s.heroes[0].stress < 40.0, "the lantern burns in a house without quarrels")
	check(70.0 - s.heroes[3].stress > 40.0 - s.heroes[0].stress, "the leaf leans to the saddest")
	s.bonds.bind(s.heroes[0], s.heroes[1], "sworn_enemies", "Bad Blood", "")
	var was: float = s.heroes[0].stress
	Finds.dawn(s)
	check(is_equal_approx(s.heroes[0].stress, was), "and it goes out when two of them hate each other")
	var again: GameSession = GameSession.from_dict(s.to_dict())
	same(Finds.kept(again).size(), 3, "what stays is saved")


## Left alone, one that waits is asked about before the days are over, more often than not.
func _on() -> void:
	var asked: int = 0
	for n: int in 12:
		var s: GameSession = account(820 + n, 7)
		for h: HeroData in s.heroes:
			h.loyalty = 70.0
		s.citadel.rations = 200.0
		s.hearth["finds"] = {"seen": ["spoon"], "open": {"id": "spoon", "day": 5, "floor": 2, "who": s.heroes[0].hero_id}}
		for d: int in range(5, 13):
			if CourtyardEvents.roll(s, d).get("id", "") == "find_spoon":
				asked += 1
				break
	check(asked >= 8, "the house asks about it soon", "%d of 12" % asked)


## Every ordinary morning with a cast can be answered in every way, and what it says has no holes.
func _days() -> void:
	var wrong: Array[String] = []
	var s: GameSession = account(840, 7)
	for row: Dictionary in Tables.table("events")["events"]:
		if row["when"] != "dawn" or not row.has("cast") or row["cast"].has("dead") or str(row["id"]).begins_with("find_"):
			continue
		for c: Dictionary in row["choices"]:
			if not (c["effects"] as Dictionary).keys().any(func(k: String) -> bool: return k in ["keep", "tale"]):
				continue
			s.citadel.gold = 9000
			s.hearth.erase("finds")
			var e: Dictionary = CourtyardEvents._event(s.heroes[0], s.heroes[1], Casting.words(s, s.heroes[0], s.heroes[1], {}, {}, row["cast"]))
			e["id"] = row["id"]
			s.decision = e
			for w: Dictionary in s.decision_choices():
				if str(w["label"] + w["hint"]).contains("{"):
					wrong.append("%s %s: %s" % [row["id"], w["id"], w["hint"]])
			if not s.resolve_decision(c["id"])["ok"]:
				wrong.append("%s %s" % [row["id"], c["id"]])
			if c["effects"].has("keep") and not Finds.has_all(s, row):
				wrong.append("%s %s is not kept" % [row["id"], c["id"]])
	check(wrong.is_empty(), "every morning that leaves something in the house leaves it", str(wrong.slice(0, 6)))
	s.hearth["finds"] = {"kept": [{"id": "deputy", "day": 1, "who": "nobody"}]}
	Finds.dawn(s)
	check(Finds.kept(s).is_empty(), "a voice they chose goes when its owner goes")
	for k: String in Finds.table()["kept"]:
		if k != "_note" and k != "deputy":
			s.hearth["finds"]["kept"].append({"id": k, "day": 1})
	var does: Dictionary = Finds.sum(s)
	check(float(does["stress"]) >= -2.0 and float(does["rations"]) <= 2.5, "a house full of things is no cure for everything", str(does))
