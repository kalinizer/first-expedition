class_name Quirks extends RefCounted
## The small things that make somebody one person: what they said once, on the day they came, a knack that is no use in a
## fight, one ordinary thing they are afraid of, and a birthday by the calendar of their own world. All follow from the seed
## and the person, so people of older accounts have them too; only the first words are kept, because they were really said.
## Words and numbers: data/loss.json.


static func table() -> Dictionary:
	return Tables.table("loss")


static func _of(s: GameSession, what: String, id: String, n: int) -> int:
	return posmod(DeterministicStream.hash_text("%s %d %s" % [what, s.root, id]), n)


## Somebody has just arrived.
static func arrive(s: GameSession, h: HeroData) -> void:
	var lines: Array = table()["first_words"]
	h.first_words = str(lines[_of(s, "first", h.hero_id, lines.size())])
	s.say(str(table()["first_said"]).format({"who": h.given_name(), "words": h.first_words}), "plain", true)


static func first_line(f: Dictionary) -> String:
	var words: String = str(f.get("first_words", ""))
	return "" if words == "" else str(table()["first_page"]).format({"words": words})


static func knack(s: GameSession, h: HeroData) -> Dictionary:
	var rows: Array = table()["knacks"]
	return rows[_of(s, "knack", h.hero_id, rows.size())]


static func fear(s: GameSession, h: HeroData) -> Dictionary:
	var rows: Array = table()["fears"]
	return rows[_of(s, "fear", h.hero_id, rows.size())]


## {month, day, name, today}: by a year of ten months of thirty days, which starts somewhere else in every world.
static func birthday(s: GameSession, h: HeroData) -> Dictionary:
	var t: Dictionary = table()["calendar"]
	var months: Array = t["months"]
	var per: int = int(t["days"])
	var year: int = months.size() * per
	var born: int = _of(s, "born", h.hero_id, year)
	var turn: int = posmod(DeterministicStream.hash_text("calendar %d %d" % [s.root, h.home_dimension_id]), months.size())
	return {"day": born % per + 1, "month": str(months[(born / per + turn) % months.size()]), "today": (s.clock.day() + turn * per) % year == born}


static func birthday_line(s: GameSession, h: HeroData) -> String:
	var b: Dictionary = birthday(s, h)
	return str(table()["calendar"]["page"]).format({"day": b["day"], "month": b["month"], "world": s.world_of(h).world_name})


static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		var b: Dictionary = birthday(s, h)
		if b["today"] and s.clock.day() > h.arrived_day:
			h.add_stress(float(table()["calendar"]["stress"]))
			s.say(str(table()["calendar"]["line"]).format({"who": h.given_name(), "day": b["day"], "month": b["month"]}), "bond", true)
		var f: Dictionary = fear(s, h)
		if h.station == f.get("station", ""):       # kept at the post where the thing is
			h.add_stress(float(table()["fear_stress"]))
