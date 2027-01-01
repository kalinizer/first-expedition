class_name GoingHome extends RefCounted
## Where somebody goes who leaves through the door on Floor 30. It opens on a different place for everybody, and what stands behind it comes
## out of the life they had here: whom they buried, what they wear of a friend, what they did before. Some time later a few of them write one
## line on the other side of it. And once it has been asked about the door, the whole house can be closed: everybody goes, one after
## another, the lanterns of the dead are carried through, and nobody is called here again. That is an end, and it is a good one.
##   GameSession.ending  {…, where: [{name, line, word, word_day}], closed, closed_day}.   Words: data/ending.json, "where"


static func table() -> Dictionary:
	return Tables.table("ending")["where"]


static func _is(s: GameSession, h: HeroData, what: String) -> bool:
	match what:
		"keeps":
			return str(h.wears.get("name", "")) != ""
		"buried":
			return h.last_lost != ""
		"unsaid":
			return h.loyalty < float(Tables.table("ending")["rules"]["distrust"])
		"homesick":
			return h.has_trait("Homesick")
		"stopped":
			return Enough.stopped(h)
		"marked":
			return not h.lasting_marks.is_empty()
		"first":
			return not s.heroes.is_empty() and s.heroes.all(func(o: HeroData) -> bool: return o.summon_index >= h.summon_index)
		"cook", "land", "craft", "book", "sword":
			return (table()["work"][what] as Array).has(h.profession)
	return what == "any"


## Two things at most that are true of them, and never one somebody else has already been given as long as there are others.
static func of(s: GameSession, h: HeroData, taken: Array = []) -> Dictionary:
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "GOING", h.summon_index)
	var all: Array = []
	for row: Dictionary in table()["places"]:
		if _is(s, h, row["if"]):
			all.append(row)
	var fresh: Array = all.filter(func(r: Dictionary) -> bool: return not taken.has(r["line"]))
	var own: Array = fresh.filter(func(r: Dictionary) -> bool: return r["if"] != "any")
	var row: Dictionary = rng.pick(own if not own.is_empty() and rng.chance(0.8) else fresh if not fresh.is_empty() else all)
	taken.append(row["line"])
	var words: Dictionary = {"name": h.given_name(), "friend": str(h.last_lost).get_slice(" ", 0), "kept": str(h.wears.get("name", "")).get_slice(" ", 0), "thing": str(h.wears.get("thing", "")), "world": LastDoor._world(s)}
	return {"name": h.given_name(), "line": str(row["line"]).format(words), "word": str(row["word"]).format(words), "word_day": s.clock.day() + rng.range_i(4, 16)}


static func all_of(s: GameSession, people: Array[HeroData]) -> Array:
	var taken: Array = []
	return people.map(func(h: HeroData) -> Dictionary: return of(s, h, taken))


## What was written on the other side of the door since yesterday. One at most, or it would be a mailbox.
static func dawn(s: GameSession) -> void:
	if closed(s):
		return
	for w: Dictionary in s.ending.get("where", []):
		if int(w["word_day"]) > 0 and int(w["word_day"]) <= s.clock.day():
			w["word_day"] = 0
			s.say(str(table()["found"]).format({"name": w["name"], "word": w["word"]}), "bond")
			return


## Those whose line has been found, for the page in the Archive.
static func words_of(w: Dictionary) -> String:
	return str(w["word"]) if int(w["word_day"]) == 0 else ""


static func closed(s: GameSession) -> bool:
	return bool(s.ending.get("closed", false))


static func problem(s: GameSession) -> String:
	if LastDoor.chosen(s) == "":
		return "There is no such door yet"
	if closed(s):
		return table()["shut"]
	if s.busy() != "":
		return s.busy()
	return "" if not s.heroes.is_empty() else "Nobody is left to go"


static func close(s: GameSession) -> Dictionary:
	var why: String = problem(s)
	if why != "":
		return s.no(why)
	var t: Dictionary = table()
	var people: Array[HeroData] = s.heroes.duplicate()
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.summon_index > b.summon_index)      # whoever came first goes last
	var went: Array = all_of(s, people)
	var page: Array = [str(t["begin"]).format({"n": people.size(), "base": s.home.get("name", ""), "day": s.clock.day()})]
	page.append_array(went.map(func(w: Dictionary) -> String: return w["line"]))
	var dead: int = s.memorial.fallen.size()
	page.append(str(t["none" if dead == 0 else "one" if dead == 1 else "lanterns"]).format({"n": dead, "name": s.memorial.fallen[0]["name"] if dead > 0 else ""}))
	page.append(str(t["last"]).format({"name": people[-1].given_name()}))
	for h: HeroData in people:
		s._remove(h, false)
		s.bonds.forget(h.hero_id)
	s.ending["closed"] = true
	s.ending["closed_day"] = s.clock.day()
	s.ending["last_page"] = page
	s.say(t["said"], "good")
	return {"ok": true, "reason": ""}
