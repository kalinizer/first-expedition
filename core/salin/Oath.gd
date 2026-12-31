class_name Oath extends RefCounted
## Stage 6: when two people tell it differently, the Master can swear to it, but only to what was really on the screen. Which stretches those
## were only the client knows (ui/salin/Watching.gd); here they are checked for what cannot be, and otherwise believed.
## Every tick in here is one of the fight's own clock, sim.time / DT, because the timeline has the time and no ticks. sim.ticks runs ahead of it
## whenever the Master slows the field down.
## GameSession.salin: watched: [{fight, day, floor, spans: ["hero id:from tick:to tick"]}], the last three
##   oath: {next: number of the coming fight, fights: [fight], sworn: [ids], told: [ids]}
##   fight: {n, day, floor, end: last tick, who: [ids], deaths: [{id, name, tick, near: [ids], idle: [ids], ran}], accounts: [{kind, teller, day, at}]}
## Words and numbers in data/salin_oath.json.


static func table() -> Dictionary:
	return Tables.table("salin_oath")


static func words(key: String) -> String:
	return str(table()["text"][key])


## Only a fight or what was seen of it puts this into the account: asking, or a no, leaves nothing behind.
static func _own(s: GameSession) -> Dictionary:
	return s.salin.get("oath", {"next": 1, "fights": [], "sworn": [], "told": []})


static func tick_of(seconds: float) -> int:
	return roundi(seconds / CombatSimulator.DT)


# ------------------------------------------------------------------ what was on the screen

## Comes once for each fight: either while it is over and not yet put away, or right after.
static func watched(s: GameSession, spans: Array[String]) -> Dictionary:
	if not Salin.on(s, "oath"):
		return GameSession.no(words("off"))
	var own: Dictionary = _own(s)
	var row: Dictionary = {}
	var who: Array = []
	var end: int = 0
	if s.raid != null:
		if s.raid.outcome == "" or not s.mock.is_empty() or not Salin.in_fight(s.raid, "oath"):
			return GameSession.no(words("no_fight"))
		who = _squad(s.raid)
		end = tick_of(s.raid.time)
		row = {"fight": int(own["next"]), "day": s.clock.day(), "floor": SideDoors.place_of(s.raid.bp.floor_number)}
	elif not (own["fights"] as Array).is_empty():
		var f: Dictionary = own["fights"][-1]
		who = f["who"]
		end = int(f["end"])
		row = {"fight": int(f["n"]), "day": int(f["day"]), "floor": int(f["floor"])}
	else:
		return GameSession.no(words("no_fight"))
	if not _seen_of(s, int(row["fight"])).is_empty():
		return GameSession.no(words("twice"))
	if spans.size() > int(table()["look"]["most"]):
		return GameSession.no(words("cannot_be"))
	for span: String in spans:
		var p: Dictionary = parse(span)
		if p.is_empty() or not who.has(p["id"]) or int(p["to"]) > end:
			return GameSession.no(words("cannot_be"))
	row["spans"] = Array(spans)
	s.salin["oath"] = own
	var list: Array = s.salin.get_or_add("watched", [])
	list.append(row)
	while list.size() > int(table()["keep"]):
		list.remove_at(0)
	return GameSession.OK


## {id, from, to}, or {} when it is no stretch of time.
static func parse(span: String) -> Dictionary:
	var p: PackedStringArray = span.rsplit(":", true, 2)
	if p.size() != 3 or p[0] == "":
		return {}
	for i: int in [1, 2]:
		if p[i].length() > 7 or not p[i].is_valid_int() or p[i] != str(p[i].to_int()):
			return {}
	if p[1].to_int() < 0 or p[2].to_int() < p[1].to_int():
		return {}
	return {"id": p[0], "from": p[1].to_int(), "to": p[2].to_int()}


static func _squad(sim: CombatSimulator) -> Array:
	return sim.units.filter(func(u: CombatUnit) -> bool: return u.hero != null).map(func(u: CombatUnit) -> String: return u.hero.hero_id)


static func _seen_of(s: GameSession, fight: int) -> Dictionary:
	for w: Dictionary in s.salin.get("watched", []):
		if int(w["fight"]) == fight:
			return w
	return {}


## Whether the stretches of this person leave nothing out from shortly before the moment until shortly after it.
static func covers(spans: Array, id: String, tick: int, end: int) -> bool:
	var need: int = maxi(0, tick - tick_of(float(table()["moment"]["before"])))
	var until: int = mini(end, tick + tick_of(float(table()["moment"]["after"])))
	var mine: Array = spans.map(parse).filter(func(p: Dictionary) -> bool: return p.get("id", "") == id)
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"] < b["from"])
	for p: Dictionary in mine:
		if int(p["from"]) <= need and int(p["to"]) >= need:
			if int(p["to"]) >= until:
				return true
			need = int(p["to"]) + 1
	return false


# ------------------------------------------------------------------ after the fight

static func after(s: GameSession, r: Dictionary) -> void:
	if not Salin.on(s, "oath"):
		return
	var own: Dictionary = _own(s)
	s.salin["oath"] = own
	var f: Dictionary = {"n": int(own["next"]), "day": s.clock.day(), "floor": int(r["floor"]), "end": tick_of(s.raid.time), "who": _squad(s.raid), "deaths": [], "accounts": []}
	own["next"] = int(own["next"]) + 1
	var off: String = str((r.get("taken", {}) as Dictionary).get("id", ""))      # dragged away, and no longer among the units: they were there
	if off != "" and not (f["who"] as Array).has(off):
		f["who"].append(off)
	for e: Dictionary in r["timeline"]:
		if e["kind"] != "death" or not (r["dead"] as Array).any(func(d: Dictionary) -> bool: return d["id"] == e["hero"]):
			continue
		f["deaths"].append({"id": e["hero"], "name": str(e["name"]).get_slice(" ", 0), "tick": tick_of(float(e["at"])), "near": (e.get("near", []) as Array).duplicate(), "idle": (e.get("idle", []) as Array).duplicate(),
			"ran": (r["timeline"] as Array).any(func(p: Dictionary) -> bool: return p["kind"] == "panic" and p["hero"] == e["hero"] and float(p["at"]) <= float(e["at"]) and float(e["at"]) - float(p["at"]) <= float(table()["before"]))})
	var a: Dictionary = s.accounts.get("open", {})
	if not a.is_empty() and int(a["day"]) == s.clock.day() and int(a["floor"]) == int(r["floor"]) and not (own["fights"] as Array).any(func(o: Dictionary) -> bool: return (o["accounts"] as Array).any(_is.bind(a))):
		f["accounts"].append({"kind": a["kind"], "teller": a["teller"], "day": int(a["day"]), "at": float(a["at"])})
	(own["fights"] as Array).append(f)
	while (own["fights"] as Array).size() > int(table()["keep"]):
		var gone: String = "%d:" % int(own["fights"][0]["n"])
		(own["fights"] as Array).remove_at(0)
		for key: String in ["sworn", "told"]:
			own[key] = (own[key] as Array).filter(func(id: String) -> bool: return not id.begins_with(gone))


static func _is(key: Dictionary, a: Dictionary) -> bool:
	return key["kind"] == a["kind"] and key["teller"] == a["teller"] and int(key["day"]) == int(a["day"]) and is_equal_approx(float(key["at"]), float(a["at"]))


## In the morning the Master hears once of each thing there is to swear to.
static func dawn(s: GameSession) -> void:
	if not Salin.on(s, "oath"):
		return
	for d: Dictionary in open(s):
		if d["seen"] and not (_own(s)["told"] as Array).has(d["id"]):
			_own(s)["told"].append(d["id"])
			s.say(words("dawn").format({"a": Deeds.name_of(s, d["a"]), "b": Deeds.name_of(s, d["b"])}))


# ------------------------------------------------------------------ what is told in two ways

## [{id, a, b, says_a, says_b, seen, why, about: whom one must have seen, tick, fight, deed: where it stands in the Chronicle Mesh or 0}].
## a and b both live. Which of them is right is not said here.
static func open(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in _all(s):
		out.append({"id": d["id"], "a": d["a"], "b": d["b"], "says_a": d["says_a"], "says_b": d["says_b"], "seen": d["seen"], "why": "" if d["seen"] else words("not_seen"),
			"about": d["about"], "tick": d["tick"], "fight": d["fight"], "deed": _deed(s, d)})
	return out


static func _all(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Salin.on(s, "oath") or not s.salin.has("oath"):
		return out
	var own: Dictionary = _own(s)
	for i: int in range((own["fights"] as Array).size() - 1, -1, -1):
		var f: Dictionary = own["fights"][i]
		var found: Array[Dictionary] = []
		for k: int in (f["accounts"] as Array).size():
			_from_account(s, f, k, found)
		for k: int in (f["deaths"] as Array).size():
			_from_death(s, f, k, found)
		var spans: Array = _seen_of(s, int(f["n"])).get("spans", [])
		for d: Dictionary in found:
			if (own["sworn"] as Array).has(d["id"]):
				continue
			d.merge({"fight": int(f["n"]), "day": int(f["day"]), "floor": int(f["floor"]), "seen": covers(spans, d["about"], int(d["tick"]), int(f["end"]))})
			out.append(d)
	return out


## The account itself, wherever it lies by now, as long as it is still told the wrong way.
static func _account(s: GameSession, key: Dictionary) -> Dictionary:
	for a: Dictionary in [s.accounts.get("open", {})] + Accounts.list(s):
		if not a.is_empty() and _is(key, a) and not a["state"] in ["truth", "confessed", "out"]:
			return a
	return {}


static func _from_account(s: GameSession, f: Dictionary, k: int, out: Array[Dictionary]) -> void:
	var a: Dictionary = _account(s, f["accounts"][k])
	if a.is_empty() or s.hero(a["teller"]) == null:
		return
	var b: String = ""
	for id: String in [a["other"]] + (a["saw"] as Array):       # whoever was there and tells it as it was
		if b == "" and id != "" and id != a["teller"] and s.hero(id) != null:
			b = id
	if b == "":
		return
	var v: Dictionary = Accounts.values(s, a)
	var said: String = v["said"]
	out.append({"id": "%d:a%d" % [int(f["n"]), k], "sort": "account", "a": a["teller"], "b": b, "says_a": said.left(1).to_upper() + said.substr(1) + ".", "says_b": str(table()["accounts"][a["kind"]]).format(v),
		"about": a["other"] if a["kind"] == "credit" else a["dead"] if a["kind"] in ["kind", "portal"] else a["teller"], "tick": tick_of(float(a["at"])), "wrong": a["teller"], "dead": a["dead"], "other": a["other"], "key": f["accounts"][k]})


static func _story(s: GameSession, f: Dictionary, dead: String) -> Dictionary:
	for story: Dictionary in s.stories:
		if story["kind"] == "death" and story["about_id"] == dead and int(story["day"]) == int(f["day"]):
			return story
	return {}


static func _from_death(s: GameSession, f: Dictionary, k: int, out: Array[Dictionary]) -> void:
	var d: Dictionary = f["deaths"][k]
	var told: Dictionary = _story(s, f, d["id"]).get("versions", {})
	if told.is_empty():
		return
	var first: String = "%d:d%d:" % [int(f["n"]), k]
	for claim: String in ["alone", "running"]:
		var against: String = "shielding" if claim == "alone" else "standing"
		var a: String = _holder(s, told, claim)
		var b: String = _holder(s, told, against)
		if a != "" and b != "":
			var so: bool = (d["near"] as Array).is_empty() if claim == "alone" else bool(d["ran"])
			out.append(_two(first + claim, "stance", claim, d, a, b, d["id"], b if so else a, claim if so else against, ""))
	for i: int in (f["who"] as Array).size():
		var x: String = f["who"][i]
		if s.hero(x) == null or not told.has(x):
			continue
		for id: String in told:
			if id != x and s.hero(id) != null and _blames(s, told[id], x):
				out.append(_two(first + "b%d" % i, "blame", "blame", d, id, x, x, x if (d["idle"] as Array).has(x) else id, "", s.hero(x).given_name()))
				break


static func _two(id: String, sort: String, row: String, d: Dictionary, a: String, b: String, about: String, wrong: String, so: String, name: String) -> Dictionary:
	var t: Dictionary = table()["deaths"][row]
	var v: Dictionary = {"dead": d["name"], "name": name}
	return {"id": id, "sort": sort, "a": a, "b": b, "says_a": str(t["says"]).format(v), "says_b": str(t["other"]).format(v), "about": about, "tick": int(d["tick"]), "wrong": wrong, "so": so, "dead": d["id"], "other": ""}


## Whoever tells it this way, somebody who was there before anybody who only heard it.
static func _holder(s: GameSession, told: Dictionary, stance: String) -> String:
	var best: String = ""
	for id: String in told:
		if s.hero(id) != null and told[id]["stance"] == stance and (best == "" or told[id]["saw"] and not told[best]["saw"]):
			best = id
	return best


## Two people can be called the same: a version without an id only counts when the name leaves no doubt.
static func _blames(s: GameSession, v: Dictionary, x: String) -> bool:
	if str(v["blame"]) in ["", "master"]:
		return false
	if v.has("blame_id"):
		return v["blame_id"] == x
	var called: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.given_name() == v["blame"])
	return called.size() == 1 and (called[0] as HeroData).hero_id == x


## The deed it belongs to: the death, the boss, or else the fight as a whole.
static func _deed(s: GameSession, d: Dictionary) -> int:
	var whole: int = 0
	for deed: Dictionary in Deeds.all(s):
		if int(deed["day"]) != int(d["day"]) or int(deed["floor"]) != int(d["floor"]):
			continue
		if d["dead"] != "" and deed["kind"] == "death" and (deed["who"] as Array).has(d["dead"]) or d["dead"] == "" and deed["kind"] == "boss" and (deed["who"] as Array).has(d["other"]):
			return int(deed["id"])
		if deed["kind"] in ["won", "lost"]:
			whole = int(deed["id"])
	return whole


# ------------------------------------------------------------------ the oath

static func _find(s: GameSession, id: String) -> Dictionary:
	for d: Dictionary in _all(s):
		if d["id"] == id:
			return d
	return {}


## "" or why the Master cannot swear to it.
static func problem(s: GameSession, id: String) -> String:
	if not Salin.on(s, "oath"):
		return words("off")
	if (_own(s)["sworn"] as Array).has(id):
		return words("sworn")
	var d: Dictionary = _find(s, id)
	if d.is_empty():
		return words("nothing")
	if not d["seen"]:
		return words("not_seen")
	return words("away") if s.raid != null and (s.raid_squad.has(d["a"]) or s.raid_squad.has(d["b"])) else ""


static func swear(s: GameSession, id: String) -> Dictionary:
	var why: String = problem(s, id)
	if why != "":
		return GameSession.no(why)
	var d: Dictionary = _find(s, id)
	var wrong: String = d["wrong"]
	var right: String = d["b"] if wrong == d["a"] else d["a"]
	var deed: int = _deed(s, d)
	_own(s)["sworn"].append(id)
	ToldBoss.sworn(s, int(d["floor"]))            # one thing less that is disputed about the one on that floor
	match str(d["sort"]):
		"account":
			_say_it(s, _account(s, d["key"]))
		"stance":
			var bad: String = "alone" if d["so"] == "shielding" else "shielding" if d["so"] == "alone" else "running" if d["so"] == "standing" else "standing"
			for v: Dictionary in _told(s, d):
				if v["stance"] == bad:
					_old(s, v, bad, "")
					v["stance"] = "" if d["so"] == "shielding" else d["so"]      # that others were near is certain, what it was for is not
		"blame":
			if wrong == d["a"]:
				for v: Dictionary in _told(s, d):
					if _blames(s, v, d["b"]):
						_old(s, v, "could_have", str(v["blame"]))
						v["blame"] = ""
						v.erase("blame_id")
	for who: Array in [[wrong, "wrong"], [right, "right"]]:
		s.hero(who[0]).add_stress(float(table()[who[1]]["stress"]))
		s.hero(who[0]).add_loyalty(float(table()[who[1]]["loyalty"]))
	# An oath has a line of its own in data/mesh.json. Where that is missing it counts as a word that was kept.
	Deeds.note(s, "oath" if (Deeds.table()["kinds"] as Dictionary).has("oath") else "word_kept", [right], {"to": [wrong], "floor": int(d["floor"]), "of": deed, "saw": [right, wrong]})
	var text: String = words("after").format({"right": Deeds.name_of(s, right), "wrong": Deeds.name_of(s, wrong)})
	s.say(text, "bond")
	return {"ok": true, "reason": "", "text": text, "right": right, "wrong": wrong}


## Every version of that death which somebody alive holds: an oath is heard by everybody.
static func _told(s: GameSession, d: Dictionary) -> Array:
	var told: Dictionary = _story(s, d, d["dead"])["versions"]
	return told.keys().filter(func(id: String) -> bool: return s.hero(id) != null).map(func(id: String) -> Dictionary: return told[id])


## What they thought before stays with them, as in Inquiry.set_right.
static func _old(s: GameSession, v: Dictionary, take: String, who: String) -> void:
	v.get_or_add("old", []).append({"take": take, "day": s.clock.day(), "why": words("why"), "who": who})


## An untrue account ends the way it does when the Master says what they saw. See Accounts.answered.
static func _say_it(s: GameSession, a: Dictionary) -> void:
	if is_same(s.accounts.get("open", {}), a):
		s.accounts["open"] = {}
		s.accounts["last"] = s.clock.day()
		(s.accounts.get_or_add("list", []) as Array).append(a)
		if s.decision.get("id", "") == "account":              # the question has its answer
			s.decision = {}
	a["state"] = "truth"
	a["due"] = 0
	if a["kind"] in ["ran", "late"]:
		Mornings.apart(s, a["friend"], a["teller"], int(a["floor"]))
	Reading.seen(s, "word", true, a["saw"])
	Accounts._blame(s, a, false)
	Accounts._wall(s, a, "")
