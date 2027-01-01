class_name HouseName extends RefCounted
## What a house is called elsewhere, by how it is played: nobody lost, nobody called, everybody gone. It is looked at once a week and when
## the house stands empty, and it only says what is so. It gives nothing and costs nothing. Words and numbers: data/again.json, "titles".
##   GameSession.hearth["title"]  {id, day, had: [[id, day]]}


static func table() -> Dictionary:
	return Tables.table("again")["titles"]


static func rule(key: String) -> float:
	return float(Tables.table("again")["title_rules"][key])


static func now(s: GameSession) -> String:
	return str((s.hearth.get("title", {}) as Dictionary).get("id", "quiet"))


static func name_of(id: String) -> String:
	return str(table()[id]["name"])


static func words(s: GameSession, id: String, key: String = "why") -> String:
	return str(table()[id][key]).format({"n": _count(s, id), "f": s.floors_cleared})


static func had(s: GameSession) -> Array:
	return (s.hearth.get("title", {}) as Dictionary).get("had", [])


static func _count(s: GameSession, id: String) -> int:
	match id:
		"closed":
			return s.clock.day() - _last_call(s)
		"red":
			return Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] == "synthesis").size()
		"long":
			return s.memorial.fallen.size()
		"open":
			return int(s.cursors.get("HERO", 0))
		"road":
			return s.memorial.fallen.filter(func(f: Dictionary) -> bool: return int(f["floor"]) > 0 and bool(f.get("home", false))).size()
		"town":
			return Village.folk(s)
	return s.clock.day()


static func _last_call(s: GameSession) -> int:
	var last: int = 1
	for h: HeroData in s.heroes:
		last = maxi(last, h.arrived_day)
	return last


## Which of them fits. The first in the list that is true.
static func fits(s: GameSession) -> String:
	if s.heroes.is_empty():
		return "empty" if int(s.cursors.get("HERO", 0)) > 0 else "quiet"
	var day: int = s.clock.day()
	var dead: int = s.memorial.fallen.size()
	for id: String in table()["_order"]:
		var n: int = _count(s, id)
		var so: bool = false
		match id:
			"closed":
				so = n >= int(rule("closed")) and s.heroes.size() >= int(rule("closed_people"))
			"nobody":
				so = dead == 0 and day >= int(rule("nobody_days")) and s.floors_cleared >= int(rule("nobody_floors"))
			"red", "long", "road", "town":
				so = n >= int(rule(id))
			"open":
				so = n >= int(rule("open")) and s.heroes.size() * 3 >= n * 2
			"first":
				so = s.floors_cleared >= int(rule("first_floors")) and day <= s.floors_cleared * rule("first")
		if so:
			return id
	return "quiet"


static func dawn(s: GameSession) -> void:
	if s.clock.day() % int(rule("every")) != 0 and not (s.heroes.is_empty() and now(s) != "empty"):
		return
	var id: String = fits(s)
	if id == now(s):
		return
	var t: Dictionary = s.hearth.get_or_add("title", {"id": "quiet", "day": 1, "had": []})
	t["id"] = id
	t["day"] = s.clock.day()
	(t["had"] as Array).append([id, s.clock.day()])
	if table()[id].has("say"):
		s.say(words(s, id, "say"))
