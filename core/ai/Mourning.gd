class_name Mourning extends RefCounted
## How each of them carries a death. Some want to be among people and some want something in their hands, and it is who they
## are, not what happened: the Master finds out from their page. Leaving them the other way costs a little every dawn. A month
## on, one of them goes to the lantern alone. Words and numbers: data/loss.json.


static func table() -> Dictionary:
	return Tables.table("loss")


## "talk" or "work".
static func need(s: GameSession, h: HeroData) -> String:
	return "work" if posmod(DeterministicStream.hash_text("carry %d %s" % [s.root, h.hero_id]), 2) == 0 else "talk"


## At a post is work; left in the barracks they have the hours to sit with somebody.
static func got(h: HeroData) -> String:
	return "talk" if h.station == "barracks" else "work"


static func mourning(s: GameSession, h: HeroData) -> bool:
	return int(s.mourning.get(h.hero_id, 0)) > 0 and str((s.grief_for.get(h.hero_id, {}) as Dictionary).get("kind", "")) in Mannerisms.CLOSE


static func page(s: GameSession, h: HeroData) -> String:
	return str(table()["carry_grief"]["page"][need(s, h)]) if mourning(s, h) else ""


static func dawn(s: GameSession) -> void:
	var t: Dictionary = table()["carry_grief"]
	for h: HeroData in s.heroes:
		if not mourning(s, h) or (s.raid != null and s.raid_squad.has(h.hero_id)) or h.persistent_injuries.size() > 0 and h.station == "infirmary":
			continue
		var wants: String = need(s, h)
		if got(h) == wants:
			h.add_stress(float(t["right_stress"]))
			continue
		h.add_stress(float(t["wrong_stress"]))
		h.add_loyalty(float(t["wrong_loyalty"]))
		var g: Dictionary = s.grief_for[h.hero_id]
		if not g.has("told"):              # said once, not every morning
			g["told"] = true
			s.say(str(t["wrong"][wants]).format({"who": h.given_name(), "dead": g["name"]}), "grief", true)
	var month: Dictionary = table()["month"]
	for f: Dictionary in s.memorial.fallen:
		if s.clock.day() - int(f["day"]) != int(month["days"]) or f.has("month"):
			continue
		var close: Array = (f.get("mourners", []) as Array).filter(func(m: Dictionary) -> bool: return Mannerisms.CLOSE.has(str(m.get("kind", ""))) and s.hero(str(m["id"])) != null)
		var who: HeroData = s.hero(str(close[0]["id"])) if not close.is_empty() else null
		if who == null:
			continue
		f["month"] = who.hero_id
		s.say(str(table()["month"]["line"]).format({"who": who.given_name(), "dead": str(f["name"]).get_slice(" ", 0)}), "grief", true)


## Who is on their way to a lantern this evening: {who, dead: row}, or {}.
static func at_the_lantern(s: GameSession) -> Dictionary:
	var month: Dictionary = table()["month"]
	if s.clock.hour_of_day() < int(month["from"]) or s.clock.hour_of_day() > int(month["to"]):
		return {}
	for f: Dictionary in s.memorial.fallen:
		if s.clock.day() - int(f["day"]) == int(month["days"]) and f.has("month") and s.hero(f["month"]) != null:
			return {"who": f["month"], "dead": f}
	return {}
