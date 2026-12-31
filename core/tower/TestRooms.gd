class_name TestRooms extends RefCounted
## Side rooms without anybody in them worth fighting. Each asks something of the people: who holds the weight, who stays behind the door, who
## can wait in the dark, who goes without. The Master says who does what, and what speaks for and against it is listed with its number: their
## traits, their past, what happened to them on that floor, and what lies between the ones who go. The sum is the chance, and it is thrown for
## once. Nobody dies in there. GameSession.testroom: {open: {id, floor, until}, day, had: {id: times}}. Numbers and words:
## data/mechanics.json, "testroom".


static func table() -> Dictionary:
	return Tables.table("mechanics")["testroom"]


static func open(s: GameSession) -> Dictionary:
	return s.testroom.get("open", {})


static func at(s: GameSession, floor_num: int) -> Dictionary:
	return open(s) if int(open(s).get("floor", 0)) == floor_num else {}


static func row(s: GameSession) -> Dictionary:
	return table()["rooms"][open(s)["id"]]


## What has to be done in there, in order: [{does, and who suits it}].
static func roles(s: GameSession) -> Array:
	return row(s)["roles"]


# ------------------------------------------------------------------ the days

static func dawn(s: GameSession) -> void:
	var t: Dictionary = table()
	if not open(s).is_empty() and s.clock.day() >= int(open(s)["until"]):
		s.say(_words(s, str(t["shut"])))
		s.testroom.erase("open")
	if not bool(t["on"]) or not open(s).is_empty() or s.floors_cleared < int(t["from_floor"]) or s.clock.day() - int(s.testroom.get("day", -999)) < int(t["rest"]):
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "TESTROOM", s.clock.day())
	if not rng.chance(float(t["chance"])):
		return
	var had: Dictionary = s.testroom.get("had", {})
	var best: String = ""
	for id: String in rng.shuffled((t["rooms"] as Dictionary).keys()):       # whichever has been open least
		if best == "" or int(had.get(id, 0)) < int(had.get(best, 0)):
			best = id
	unlock(s, best, rng.range_i(1, mini(s.floors_cleared, TowerGenerator.top_floor())))


static func unlock(s: GameSession, id: String, floor_num: int) -> void:
	s.testroom["open"] = {"id": id, "floor": floor_num, "until": s.clock.day() + int(table()["stands"])}
	s.testroom["day"] = s.clock.day()
	var had: Dictionary = s.testroom.get_or_add("had", {})
	had[id] = int(had.get(id, 0)) + 1
	s.say(_words(s, str(table()["opens"])))


static func _words(s: GameSession, text: String, people: Array = []) -> String:
	var said: Dictionary = {"floor": int(open(s)["floor"]), "until": int(open(s)["until"]), "room": row(s)["name"]}
	for i: int in people.size():
		said["abc"[i]] = (people[i] as HeroData).given_name()
	return text.format(said)


static func line(s: GameSession, floor_num: int) -> String:
	return "" if at(s, floor_num).is_empty() else _words(s, str(table()["line"]))


# ------------------------------------------------------------------ who suits it

## What speaks for and against this one doing that: [{text, n, hidden}]. hidden: true, and the Master does not know it of them yet.
static func parts(s: GameSession, h: HeroData, role: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var r: Dictionary = roles(s)[role]
	var why: Dictionary = table()["why"]
	var who: String = h.given_name()
	for t: String in r["traits"]:
		if h.has_trait(t):
			out.append({"text": "%s: %s" % [who, t], "n": int(r["traits"][t]), "hidden": not h.trait_known})
	if (r["traumas"] as Dictionary).has(h.trauma):
		out.append({"text": "%s %s" % [who, Tables.table("heroes")["traumas"][h.trauma]], "n": int(r["traumas"][h.trauma]), "hidden": false})
	if r.has("stat"):
		var n: int = clampi(roundi((float(h.get(r["stat"]["is"])) - float(r["stat"]["from"])) * float(r["stat"]["per"])), -int(r["stat"]["most"]), int(r["stat"]["most"]))
		if n != 0:
			out.append({"text": str(r["stat"]["strong" if n > 0 else "weak"]).format({"who": who}), "n": n, "hidden": false})
	if h.stress >= float(why["stress"]["from"]):
		out.append({"text": str(why["stress"]["text"]).format({"who": who}), "n": int(why["stress"]["n"]), "hidden": false})
	elif h.composure >= float(why["calm"]["from"]):
		out.append({"text": str(why["calm"]["text"]).format({"who": who}), "n": int(why["calm"]["n"]), "hidden": false})
	for m: Dictionary in h.memories:
		if m["kind"] == "saw_die" and int(m.get("floor", 0)) == int(open(s)["floor"]) and not bool(m.get("faced", false)):
			out.append({"text": str(why["saw"]["text"]).format({"who": who, "dead": m["who"]}), "n": int(why["saw"]["n"]), "hidden": false})
			break
	return out


## What lies between the ones who go. Every room is about trusting somebody, so every pair counts.
static func ties(s: GameSession, people: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var why: Dictionary = table()["between"]
	for i: int in people.size():
		for j: int in range(i + 1, people.size()):
			var a: HeroData = people[i]
			var b: HeroData = people[j]
			var kind: String = str(s.bonds.between(a.hero_id, b.hero_id).get("type", ""))
			if kind == "" and float(s.bonds.closeness.get(SocialBondManager._key(a.hero_id, b.hero_id), 0.0)) < float(why["strangers"]["under"]):
				kind = "strangers"
			if kind == "sworn_enemies" and not s.bonds.feuding(a.hero_id, b.hero_id):
				continue
			if why.has(kind):
				out.append({"text": str(why[kind]["text"]).format({"a": a.given_name(), "b": b.given_name()}), "n": int(why[kind]["n"]), "hidden": false})
	return out


static func reasons(s: GameSession, people: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in people.size():
		out.append_array(parts(s, people[i], i))
	out.append_array(ties(s, people))
	return out


## Percent. known: as far as the Master can tell. What is thrown for counts everything.
static func chance(s: GameSession, people: Array, known: bool = false) -> int:
	var n: int = int(row(s)["base"])
	for r: Dictionary in reasons(s, people):
		if not known or not bool(r["hidden"]):
			n += int(r["n"])
	return clampi(n, int(table()["least"]), int(table()["most"]))


## For the screen: every reason with its number, and whom you do not know well enough to be sure.
static func lines(s: GameSession, people: Array) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in reasons(s, people):
		if not bool(r["hidden"]):
			out.append("%s %+d" % [r["text"], int(r["n"])])
	for h: HeroData in people:
		if not h.trait_known:
			out.append(str(table()["unknown"]).format({"who": h.given_name()}))
	return out


# ------------------------------------------------------------------ going in

static func objection(s: GameSession, id: String) -> String:
	if s.hero(id) == null:
		return "Not here"
	return s.support_objection(id) if s.support_objection(id) != "" else str(s.squad_objections([id] as Array[String], "").get(id, ""))


static func problem(s: GameSession, ids: Array) -> String:
	if s.busy() != "":
		return s.busy()
	if open(s).is_empty():
		return "There is no such room today"
	if ids.size() != roles(s).size():
		return "It takes %d people" % roles(s).size()
	for i: int in ids.size():
		if ids.find(ids[i]) != i:
			return "Nobody can do two things in there"
		if objection(s, ids[i]) != "":
			return objection(s, ids[i])
	return ""


static func prize(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	for k: String in row(s)["prize"]:
		out[k] = roundi(float(row(s)["prize"][k][0]) + float(row(s)["prize"][k][1]) * int(open(s)["floor"]))
	return out


## ids in the order of the roles. The room shuts behind them, however it went.
static func enter(s: GameSession, ids: Array) -> Dictionary:
	if problem(s, ids) != "":
		return GameSession.no(problem(s, ids))
	var t: Dictionary = table()
	var people: Array = ids.map(func(id: String) -> HeroData: return s.hero(id))
	var odds: int = chance(s, people)
	var held: bool = s._next_stream("TESTROOM").chance(odds / 100.0)
	var why: Array[Dictionary] = reasons(s, people)
	why.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["n"]) > int(b["n"]) if held else int(a["n"]) < int(b["n"]))
	var text: String = _words(s, str(row(s)["held" if held else "failed"]), people)
	var because: String = str(why[0]["text"]) + "." if not why.is_empty() and (int(why[0]["n"]) > 0) == held and int(why[0]["n"]) != 0 else ""
	var does: Dictionary = t["held" if held else "failed"]
	var got: Dictionary = prize(s) if held else {}
	for k: String in got:
		s.citadel.set(k, int(s.citadel.get(k)) + int(got[k]))
	for h: HeroData in people:
		h.trait_known = true             # in there everybody shows what they are
		h.fatigue = minf(100.0, h.fatigue + float(t["fatigue"]))
		h.add_stress(float(does["stress"]))
		h.add_composure(float(does["composure"]))
		h.add_loyalty(float(row(s).get("loyalty", 0.0)) if held else 0.0)
	(people[0] as HeroData).remember({"kind": "test_held" if held else "test_failed", "day": s.clock.day(), "floor": int(open(s)["floor"]), "what": row(s)["what"], "who_id": open(s)["id"]})
	for i: int in range(1, people.size()):
		if float(does["hours"]) > 0.0:
			s.bonds.spend_time(people[0], people[i], float(does["hours"]))
		else:
			var key: String = SocialBondManager._key(people[0].hero_id, people[i].hero_id)
			s.bonds.closeness[key] = maxf(0.0, float(s.bonds.closeness.get(key, 0.0)) + float(does["hours"]))
	s.testroom.erase("open")
	s.say(text, "good" if held else "bad")
	return {"ok": true, "reason": "", "held": held, "odds": odds, "text": text, "because": because, "prize": got}
