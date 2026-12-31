class_name Origins extends RefCounted
## A technique carries where it came from. What its founder went through before they taught it is told along with it, and grows in the
## telling; it also is one more thing that is copied there. And a school that is over leaves traces. Some are of schools from long before
## this house, and lie about up the Tower. Some are in the heads of people who lived with the last one who knew it. Each trace could belong
## to several techniques, only one fits them all: whoever puts it together has it, and the school goes on. Numbers and words: data/origins.json.
##
##   school row      tale {creed, line, big}
##   HeroData.handed {.., told}: how far the story had grown when they heard it, 0 to 3
##   GameSession.mesh lost {id: {name, founder, weapon, form, when: [4], then: [4], traces: [ids still to be found], has: [ids], asked: [ids],
##                    tried: ["when then"], school: id of a school of this house or "", day}}, rolls


static func table() -> Dictionary:
	return Tables.table("origins")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func _say(key: String, words: Dictionary = {}) -> String:
	return str(table()["text"][key]).format(words)


# ------------------------------------------------------------------ what is told of it

## What is told of whoever founds one: the first of the creeds that is in their life. {} if nothing is.
static func tale(s: GameSession, m: HeroData) -> Dictionary:
	for creed: String in table()["creeds"]:
		var last: Dictionary = {}
		for d: Dictionary in Deeds.all(s):
			if d["kind"] == creed and (d["who"] as Array).has(m.hero_id):
				last = d
		if last.is_empty():
			continue
		var words: Dictionary = Deeds.words(last)
		words["founder"] = m.given_name()
		var row: Dictionary = table()["creeds"][creed]
		return {"creed": creed, "line": str(row["line"]).format(words), "big": str(row["big"]).format(words)}
	return {}


## Called once a school has its row. What it is told for is copied there like the rest.
static func give(s: GameSession, row: Dictionary, m: HeroData) -> void:
	var t: Dictionary = tale(s, m)
	if t.is_empty():                     # nothing of their own to tell: they pass on what they were told
		t = (Schools.all(s).get(row["from"], {}) as Dictionary).get("tale", {}).duplicate()
	if t.is_empty():
		return
	row["tale"] = t
	var way: Array = table()["creeds"][t["creed"]]["way"]
	var there: Dictionary = (row["ways"] as Dictionary).get_or_add(way[0], {})
	if not there.has(way[1]):
		there[way[1]] = Ways.clamped(way[1], float(way[2]))


## How far the story has grown by the time this pupil hears it from this teacher.
static func retold(s: GameSession, m: HeroData, form: String, school: String, rng: DeterministicStream) -> int:
	if Schools.all(s)[school]["founder_id"] == m.hero_id:
		return 0
	var had: int = 0
	for f: String in m.handed:
		if Forms.same(f, form):
			had = int((m.handed[f] as Dictionary).get("told", 0))
	return mini(3, had + int(rng.chance(rule("grows"))))


## As this person tells it. "" if there is nothing to tell.
static func told(s: GameSession, h: HeroData, form: String) -> String:
	var id: String = Schools.of(s, form)
	if id == "":                         # they do it their own way: it still is what they were shown
		id = str((h.handed.get(form, {}) as Dictionary).get("school", ""))
	var t: Dictionary = (s.evolve.get("schools", {}).get(id, {}) as Dictionary).get("tale", {})
	if t.is_empty():
		return ""
	return str(t["big" if int((h.handed.get(form, {}) as Dictionary).get("told", 0)) >= 2 else "line"])


static func sound_tale(d: Variant) -> Dictionary:
	var r: Dictionary = Habits._dict(d)
	return {"creed": r["creed"], "line": r["line"], "big": r["big"]} if r.get("line") is String and r.get("big") is String and r.get("creed") is String and (table()["creeds"] as Dictionary).has(r["creed"]) else {}


# ------------------------------------------------------------------ what is left of one

static func lost(s: GameSession) -> Dictionary:
	return s.mesh.get("lost", {})


static func _fitting(part: String, what: String) -> Array[String]:
	var out: Array[String] = []
	for t: String in table()["traces"]:
		if table()["traces"][t]["part"] == part and (table()["traces"][t]["fits"] as Array).has(what):
			out.append(t)
	return out


## What it could be: the real one, and others that at least one of its traces rules out.
static func _choices(part: String, real: String, weapon: String, other: String, rng: DeterministicStream) -> Array[String]:
	var mine: Array[String] = _fitting(part, real)
	var may: Array[String] = []
	for x: String in Forms.table()[part]:
		if x != real and (Forms.goes(weapon, x, other, "plain") if part == "when" else Forms.goes(weapon, other, x, "plain")) \
				and mine.any(func(t: String) -> bool: return not (table()["traces"][t]["fits"] as Array).has(x)):
			may.append(x)
	var out: Array[String] = [real]
	while out.size() < int(rule("choices")) and not may.is_empty():
		out.append(may.pop_at(rng.range_i(0, may.size() - 1)))
	out.sort()
	return out


## As few traces as it takes to be sure, in the order they turn up.
static func _traces(part: String, real: String, among: Array[String], rng: DeterministicStream) -> Array[String]:
	var pool: Array[String] = _fitting(part, real)
	var open: Array[String] = among.filter(func(x: String) -> bool: return x != real)
	var out: Array[String] = []
	while not pool.is_empty() and (not open.is_empty() or out.size() < 2) and out.size() < int(rule("each")) + 1:
		var t: String = pool.pop_at(rng.range_i(0, pool.size() - 1))
		var left: Array[String] = open.filter(func(x: String) -> bool: return (table()["traces"][t]["fits"] as Array).has(x))
		if left.size() == open.size() and not open.is_empty():
			continue                     # says nothing new
		open = left
		out.append(t)
	return out


static func _open(s: GameSession, row: Dictionary, rng: DeterministicStream) -> String:
	var form: String = row["form"]
	var when: String = Forms.part(form, 2)
	var then: String = Forms.part(form, 3)
	row["when"] = _choices("when", when, row["weapon"], then, rng)
	row["then"] = _choices("then", then, row["weapon"], when, rng)
	var a: Array[String] = _traces("when", when, row["when"], rng)
	var b: Array[String] = _traces("then", then, row["then"], rng)
	var all: Array[String] = []
	while not a.is_empty() or not b.is_empty():
		for part: Array[String] in [a, b]:
			if not part.is_empty():
				all.append(part.pop_front())
	row.merge({"traces": all, "has": [], "asked": [], "tried": [], "day": s.clock.day()})
	var n: int = int(s.mesh.get("lost_next", 1))
	s.mesh["lost_next"] = n + 1
	s.mesh.get_or_add("lost", {})["L%d" % n] = row
	return "L%d" % n


## After a floor that was won: now and then a trace of a school from before this house, for hands that were there to see it.
static func after(s: GameSession, r: Dictionary) -> void:
	if r["outcome"] != "clear" or int(r["floor"]) < int(rule("from_floor")) or not Habits.on():
		return
	var n: int = int(s.mesh.get("rolls", 0))
	s.mesh["rolls"] = n + 1
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "LOST", n)
	if not rng.chance(rule("chance")):
		return
	for id: String in lost(s):
		if lost(s)[id]["school"] == "" and not (lost(s)[id]["traces"] as Array).is_empty():
			var t: String = _next(s, id)
			r["lost_trace"] = _say("trace", {"name": lost(s)[id]["name"], "text": t})
			s.say(r["lost_trace"], "good")
			return
	if lost(s).values().any(func(x: Dictionary) -> bool: return x["school"] == ""):
		return                           # one at a time: that one is waiting to be put together
	var hands: Array = (r["survivors"] as Array).map(func(id: String) -> HeroData: return s.hero(id)).filter(func(h: HeroData) -> bool: return h != null)
	if hands.is_empty():
		return
	var weapon: String = str((hands[rng.range_i(0, hands.size() - 1)] as HeroData).weapon["kind"])
	var founder: String = table()["founders"][rng.range_i(0, (table()["founders"] as Array).size() - 1)]
	var ways: Dictionary = Forms.table()["ways"]
	var way: String = ways.keys()[rng.range_i(0, ways.size() - 1)]
	var names: Array = table()["names"]
	var called: String = str(names[rng.range_i(0, names.size() - 1)]).format({"founder": founder, "way": ways[way][rng.range_i(0, 1)], "arm": Forms.table()["arms"][weapon][rng.range_i(0, 1)]})
	var made: String = _open(s, {"name": called, "founder": founder, "weapon": weapon, "form": _any(weapon, rng), "school": ""}, rng)
	_next(s, made)
	r["lost_trace"] = _say("opened", {"name": called})
	s.say(r["lost_trace"], "good")


static func _any(weapon: String, rng: DeterministicStream) -> String:
	var can: Array[String] = []
	for w: String in Forms.table()["when"]:
		for t: String in Forms.table()["then"]:
			for p: String in Forms.table()["price"]:
				if Forms.goes(weapon, w, t, p) and _fitting("when", w).size() >= 2:
					can.append("form:%s:%s:%s:%s:%d" % [weapon, w, t, p, 0])
	var one: String = can[rng.range_i(0, can.size() - 1)]
	return one.substr(0, one.length() - 1) + str(rng.range_i(0, 15))


static func _next(s: GameSession, id: String) -> String:
	var row: Dictionary = lost(s)[id]
	var t: String = (row["traces"] as Array).pop_front()
	(row["has"] as Array).append(t)
	return str(table()["traces"][t]["text"])


## One of this house's own is over. Those who were here then still have it in front of their eyes.
static func went(s: GameSession, school: String) -> void:
	var r: Dictionary = Schools.all(s)[school]
	if lost(s).values().any(func(x: Dictionary) -> bool: return x["school"] == school) or not _fitting("when", Forms.part(r["forms"][0], 2)).size() >= 1:
		return
	_open(s, {"name": r["name"], "founder": r["founder"], "weapon": r["weapon"], "form": r["forms"][0], "school": school},
		DeterministicStream.derive(s.root, "LOST", 100000 + int(s.mesh.get("lost_next", 1))))
	s.say(_say("gone", {"name": r["name"]}), "plain")


static func recall_problem(s: GameSession, id: String, who: String) -> String:
	var h: HeroData = s.hero(who)
	var row: Dictionary = lost(s).get(id, {})
	if h == null or row.is_empty() or (row["traces"] as Array).is_empty() or (row["asked"] as Array).has(who):
		return _say("nothing_left")
	if row["school"] == "":
		return _say("not_yours")
	if h.arrived_day >= int(row["day"]):
		return _say("not_here_then")
	if Minds.away(s, h):
		return _say("away")
	return Inquiry.words("no_talks") if Inquiry.talks_left(s) <= 0 else ""


static func recall(s: GameSession, id: String, who: String) -> Dictionary:
	var why: String = recall_problem(s, id, who)
	if why != "":
		return GameSession.no(why)
	Inquiry._talk(s)
	(lost(s)[id]["asked"] as Array).append(who)
	return {"ok": true, "reason": "", "text": _say("recalls", {"who": s.hero(who).given_name(), "text": _next(s, id)})}


static func try_problem(s: GameSession, id: String, who: String, when: String = "", then: String = "") -> String:
	var h: HeroData = s.hero(who)
	var row: Dictionary = lost(s).get(id, {})
	if h == null or row.is_empty():
		return _say("nothing_left")
	if Forms.hands(str(h.weapon["kind"])) != Forms.hands(row["weapon"]) or Forms.in_hands(row["form"], str(h.weapon["kind"])) == "":
		return _say("hands")
	if Forms.of(h).size() >= int(Forms.rule("most")):
		return _say("full")
	if h.skill_level(h.main_skill()) < int(Forms.rule("pupil_skill")):
		return _say("raw")
	if Minds.away(s, h):
		return _say("away")
	if not Masters._fit(s, h):
		return _say("unfit")
	if when != "" and (row["tried"] as Array).has(when + " " + then):
		return _say("tried")
	return Inquiry.words("no_talks") if Inquiry.talks_left(s) <= 0 else ""


## Somebody tries it the way the Master thinks it went.
static func put_together(s: GameSession, id: String, who: String, when: String, then: String) -> Dictionary:
	var why: String = try_problem(s, id, who, when, then)
	var row: Dictionary = lost(s).get(id, {})
	if why == "" and not ((row["when"] as Array).has(when) and (row["then"] as Array).has(then)):
		why = Inquiry.words("no_piece")
	if why != "":
		return GameSession.no(why)
	Inquiry._talk(s)
	var h: HeroData = s.hero(who)
	if when != Forms.part(row["form"], 2) or then != Forms.part(row["form"], 3):
		(row["tried"] as Array).append(when + " " + then)
		h.fatigue = minf(100.0, h.fatigue + rule("tired"))
		h.stress = minf(100.0, h.stress + rule("stress"))
		return {"ok": true, "reason": "", "right": false, "text": _say("wrong", {"who": h.given_name()})}
	var form: String = Forms.in_hands(row["form"], str(h.weapon["kind"]))
	var school: String = row["school"]
	if not Schools.all(s).has(school):   # one from before this house: it has a place among the others from today
		var n: int = 1
		while Schools.all(s).has("S%d" % n):
			n += 1
		school = "S%d" % n
		Schools.all(s)[school] = {"name": row["name"], "weapon": row["weapon"], "forms": [row["form"]], "founder": row["founder"], "founder_id": "", "day": s.clock.day(),
			"from": "", "ways": Schools._style(h), "taught": 0, "over": 0}
	Schools.all(s)[school]["over"] = 0
	h.fused_skills.append(form)
	h.handed[form] = {"from": row["founder"], "from_id": "", "school": school, "found": true}
	h.forming = {}
	EventBus.skill_fused.emit(h, Forms.called(form))
	lost(s).erase(id)
	s.mesh["insight"] = int(s.mesh.get("insight", 0)) + 1
	Deeds.note(s, "revived", [who], {"what": str(row["name"]), "saw": s.heroes.filter(func(x: HeroData) -> bool: return x != h and not Minds.away(s, x)).map(func(x: HeroData) -> String: return x.hero_id).slice(0, 2)})
	var text: String = _say("right", {"who": h.given_name(), "form": Forms.called(form), "name": row["name"]})
	s.say(text, "good")
	return {"ok": true, "reason": "", "right": true, "text": text}


## Those that somebody here knows again by another way are not lost.
static func dawn(s: GameSession) -> void:
	for id: String in lost(s).keys():
		var school: String = lost(s)[id]["school"]
		if school != "" and (not Schools.all(s).has(school) or int(Schools.all(s)[school]["over"]) == 0):
			lost(s).erase(id)
	while lost(s).size() > int(rule("keep")):
		lost(s).erase(lost(s).keys()[0])
