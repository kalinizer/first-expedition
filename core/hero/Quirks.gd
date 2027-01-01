class_name Quirks extends RefCounted
## The small things that make somebody one person: what they said once, on the day they came, a knack that is no use in a
## fight, and one ordinary thing they are afraid of. All follow from the seed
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


static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		var f: Dictionary = fear(s, h)
		if h.station == f.get("station", ""):       # kept at the post where the thing is
			h.add_stress(float(table()["fear_stress"]))
