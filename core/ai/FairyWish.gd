class_name FairyWish extends RefCounted
## What the fairy wants for herself. It is not always good for the Master, and she never goes about it in secret: she asks, and whatever
## she does on her own she announces the day before and tells again afterwards. Words and numbers in data/fairy.json, her mornings in
## data/events.json (when "fairy").
## GameSession.wish: {last: day, was: event of the last wish, regard: -3..3, own: {id, due, subject}, word: {what, until}, quiet: day until which
## she says nothing about squads, book: "" | "shelf" | "flour" | "given"}. Every key can be missing.


static func table() -> Dictionary:
	return Tables.table("fairy")


static func words(key: String) -> String:
	return str(table()["text"][key])


static func row(id: String) -> Dictionary:
	return table()["wants"].get(id, {})


static func regard(s: GameSession) -> int:
	return int(s.wish.get("regard", 0))


static func warm(s: GameSession, by: int) -> void:
	var most: int = int(table()["most"])
	s.wish["regard"] = clampi(regard(s) + by, -most, most)


## Called every dawn, before anybody is asked anything: she does what she announced the day before.
static func dawn(s: GameSession) -> void:
	var day: int = s.clock.day()
	if s.wish.has("own") and day >= int(s.wish["own"]["due"]):
		_does_it(s)
	if s.wish.has("word") and day >= int(s.wish["word"]["until"]):
		s.wish.erase("word")
		warm(s, 1)
		Reputation.note(s, "kept")
		s.say(words("kept"), "good")
	if s.wish.has("quiet") and day >= int(s.wish["quiet"]):
		s.wish.erase("quiet")
		s.say(words("speaks"), "plain")


## Whether this is a morning on which she asks, and what for. Changes nothing.
static func asks(s: GameSession) -> Dictionary:
	var day: int = s.clock.day()
	if day < int(table()["from_day"]) or s.floors_cleared < int(table()["floors"]) or s.heroes.size() < 2:
		return {}
	if s.wish.has("own") or s.wish.has("word") or day - int(s.wish.get("last", 0)) < int(table()["rest"]):
		return {}
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "FAIRY", day)
	if not rng.chance(float(table()["chance"])):
		return {}
	if Company.found(s, "first") and not s.wish.has("book"):
		return _morning(s, "fairy_stay", rng)
	var fits: Array = (table()["wants"] as Dictionary).keys().filter(func(id: String) -> bool:
		return row(id).get("quirk", "") == s.home["fairy_quirk"] and s.memorial.fallen.size() >= int(row(id).get("dead", 0)) \
			and not (row(id).get("word", {}).get("what", "") == "pad" and House.bars(s.citadel, "synthesis")))
	var other: Array = fits.filter(func(id: String) -> bool: return id != s.wish.get("was", ""))
	return {} if other.is_empty() else _morning(s, rng.pick(other), rng)


static func _morning(s: GameSession, id: String, rng: DeterministicStream) -> Dictionary:
	var h: HeroData = null
	if row(id).has("subject"):
		var people: Array = s.heroes.filter(func(o: HeroData) -> bool: return row(id)["subject"] != "well" or o.persistent_injuries.is_empty())
		if people.is_empty():
			return {}
		h = rng.pick(people)
	var v: Dictionary = {"count": mini(s.memorial.fallen.size(), int(table()["names_most"]))}
	if not s.memorial.fallen.is_empty():
		v["who"] = str(s.memorial.fallen[-1]["name"]).get_slice(" ", 0)
	var out: Dictionary = CourtyardEvents._event(h, null, v)
	out["id"] = id
	return out


## The answer to one of her mornings. d is the decision, e the effects of the choice.
static func answered(s: GameSession, e: Dictionary, d: Dictionary) -> void:
	var what: String = str(e.get("wish", ""))
	if what == "":
		return
	if what == "said":
		warm(s, int(e.get("warm", 0)))
		Company.confessed(s, d["values"], e.has("others"))
		return
	var id: String = d["id"]
	s.wish["last"] = s.clock.day()
	s.wish["was"] = id
	match what:
		"yes":
			if row(id).has("word"):
				s.wish["word"] = {"what": row(id)["word"]["what"], "until": s.clock.day() + int(row(id)["word"]["days"])}
			else:
				warm(s, 1)
			if row(id).has("book"):
				s.wish["book"] = "shelf"
		"own":
			s.wish["own"] = {"id": id, "due": s.clock.day() + 1, "subject": d["subject"], "values": (d["values"] as Dictionary).duplicate()}
			s.say(str(row(id)["own"]["say"]).format(d["values"]), "plain")
			if row(id).has("book"):
				s.wish["book"] = "flour"
		"no":
			warm(s, -1)
			if row(id).has("book"):
				s.wish["book"] = "given"
				s.say(words("gave"), "plain")
			else:
				_quiet(s, "no")


## She says it first, and only then keeps anything to herself.
static func _quiet(s: GameSession, text: String) -> void:
	s.say(words(text).format({"days": int(table()["quiet"])}), "bad")
	s.wish["quiet"] = s.clock.day() + int(table()["quiet"])


## What she said she would do. If the person it was about is gone, she lets it be.
static func _does_it(s: GameSession) -> void:
	var o: Dictionary = s.wish["own"]
	var own: Dictionary = row(o["id"])["own"]
	s.wish.erase("own")
	var h: HeroData = s.hero(str(o["subject"]))
	if own.has("subject") and h == null:
		return
	var v: Dictionary = (o["values"] as Dictionary).duplicate()
	v["gold"] = mini(s.citadel.gold, int(own.get("gold_each", 0)) * int(v.get("count", 0)))
	v["renown"] = mini(s.renown, int(own.get("renown", 0)))
	v["rations"] = mini(int(s.citadel.rations), int(own.get("rations", 0)))
	s.citadel.gold -= int(v["gold"])
	s.renown -= int(v["renown"])
	s.citadel.rations -= float(v["rations"])
	for k: String in own.get("all", {}):
		for x: HeroData in s.heroes:
			x.call("add_" + k, float(own["all"][k]))
	for k: String in own.get("subject", {}):
		h.call("add_" + k, float(own["subject"][k]))
	s.say(str(own["done"]).format(v), "plain")


## what is "door", somebody goes up, or "pad", somebody goes on the Pad.
static func broke(s: GameSession, what: String) -> void:
	if not gave_word(s, what):
		return
	s.wish.erase("word")
	warm(s, -2)
	Reputation.note(s, "broke")
	_quiet(s, "broken")


static func gave_word(s: GameSession, what: String) -> bool:
	return str((s.wish.get("word", {}) as Dictionary).get("what", "")) == what


## Instead of her worries about a squad, while she keeps them to herself: she never lets silence pass for good news.
static func silence(s: GameSession) -> String:
	return words("advice").format({"day": int(s.wish["quiet"])}) if s.wish.has("quiet") else ""


# ------------------------------------------------------------------ for the screens

## What you promised her, or "".
static func line(s: GameSession) -> String:
	if not s.wish.has("word"):
		return ""
	var left: int = maxi(1, int(s.wish["word"]["until"]) - s.clock.day())
	return words("word").format({"fairy": Tables.word("fairy"), "what": words(s.wish["word"]["what"]), "days": "1 more day" if left == 1 else "%d more days" % left})


static func manner(s: GameSession) -> String:
	return str((table()["regard"] as Array)[regard(s) + int(table()["most"])])


## All there is to know about her: what she wants, and what she is doing about it.
static func about(s: GameSession) -> Array[String]:
	var out: Array[String] = [str(table()["interest"][s.home["fairy_quirk"]]) if s.wish.has("was") else words("none")]
	if s.wish.has("own"):
		out.append(words("will"))
	if line(s) != "":
		out.append(line(s))
	if s.wish.has("quiet"):
		out.append(words("quiet").format({"day": int(s.wish["quiet"])}))
	if s.wish.has("book"):
		out.append(str(table()["text"]["book"][s.wish["book"]]))
	return out
