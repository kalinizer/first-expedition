class_name Inquiry extends RefCounted
## The Master looks into what somebody believes. People hold things that are not so: because it got bigger on the way, or because it suits
## them. To set it right the Master has to lay the one piece in front of them that speaks against it. What the record says is there for the
## reading. What somebody saw has to be asked for, and that takes one of the few talks there are in a day: so it pays to follow who had it
## from whom, back to somebody who was there. Words and numbers in data/mesh.json, "inquiry".
##
## GameSession.mesh: heard {deed id: [ids the Master has asked]}, talks {day, n}, insight: how many were set right


static func table() -> Dictionary:
	return Deeds.table()["inquiry"]


static func words(key: String) -> String:
	return str(table()["text"][key])


static func talks_left(s: GameSession) -> int:
	var t: Dictionary = s.mesh.get("talks", {})
	return int(table()["talks"]) + Mastery.more_talks(s) - (int(t["n"]) if int(t.get("day", -1)) == s.clock.day() else 0)


static func _talk(s: GameSession) -> void:
	s.mesh["talks"] = {"day": s.clock.day(), "n": int(table()["talks"]) + Mastery.more_talks(s) - talks_left(s) + 1}


## Whether what this person holds is not so.
static func wrong(s: GameSession, deed: Dictionary, id: String) -> bool:
	return not breaks(s, deed, id).is_empty()


## Everything somebody at home believes that is not so: [{deed, id}], the latest first.
static func open(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in Deeds.all(s):
		for h: HeroData in s.heroes:
			if wrong(s, d, h.hero_id):
				out.append({"deed": d, "id": h.hero_id})
	out.reverse()
	return out


# ------------------------------------------------------------------ what there is to lay in front of them

## [{id, text, from}]: what the record says of it and of the fight it was part of, and what those who were asked have said.
static func pieces(s: GameSession, deed: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var had: Dictionary = {}
	for d: Dictionary in [deed, Deeds.of(s, int(deed["of"]))]:
		for k: String in d.get("facts", {}):
			if (table()["facts"] as Dictionary).has(k) and not had.has(k):
				had[k] = true
				out.append({"id": "fact:" + k, "text": fact(k, float(d["facts"][k])), "from": words("record")})
	var story: Dictionary = Minds._story(s, deed)
	for id: String in story.get("fight", {}):
		if s.hero(id) != null and (story["fight"][id] as Array).has(WEAK):
			out.append({"id": "weak:" + id, "text": words("weak").format({"who": Deeds.name_of(s, id)}), "from": words("record")})
	for id: String in (s.mesh.get("heard", {}) as Dictionary).get(str(deed["id"]), []):
		var m: Dictionary = Minds.of(s, deed, id)
		if not m.is_empty():
			out.append({"id": "said:" + id, "text": "\u201c%s\u201d" % Minds.says(s, deed, id), "from": "%s. %s" % [Deeds.name_of(s, id), Minds.source(s, m)]})
	return out


const WEAK: String = "I could barely stand. All I could do was watch."      # as Witness._keep_facts writes it


static func fact(k: String, v: float) -> String:
	var f: Dictionary = table()["facts"][k]
	var n: int = roundi(v)
	return str(f["yes" if v >= float(f["from"]) else "no"]).format({"n": n, "clock": "%d:%02d" % [n / 60, n % 60]})


## The pieces that speak against what this person holds. Empty: it is so, or it is a matter of opinion.
static func breaks(s: GameSession, deed: Dictionary, id: String) -> Array[String]:
	var out: Array[String] = []
	var m: Dictionary = Minds.of(s, deed, id)
	if m.is_empty():
		return out
	if str(deed["story"]) != "":
		var story: Dictionary = Minds._story(s, deed)
		var version: Dictionary = (story.get("versions", {}) as Dictionary).get(id, {})
		var blamed: String = str(version.get("blame", ""))
		for o: String in story.get("fight", {}):
			if blamed != "" and blamed != "master" and o != id and s.hero(o) != null and (o == version["blame_id"] if version.has("blame_id") else s.hero(o).given_name() == blamed) and (story["fight"][o] as Array).has(WEAK):
				out.append("weak:" + o)
		return out
	var t: Dictionary = Minds._take(deed, m["take"])
	for k: String in t.get("fair", {}):
		if float(deed["facts"].get(k, 0)) < float(t["fair"][k]):
			out.append("fact:" + k)
			for also: String in t.get("also", []):
				out.append("fact:" + also)
	if int(m["grown"]) >= 2:                      # only somebody who was there, and has kept it as it was, can take the air out of it
		for h: HeroData in s.heroes:
			var o: Dictionary = Minds.of(s, deed, h.hero_id)
			if h.hero_id != id and not o.is_empty() and o["saw"] and int(o["grown"]) == 0:
				out.append("said:" + h.hero_id)
	return out


# ------------------------------------------------------------------ what the Master does

static func ask_problem(s: GameSession, deed: Dictionary, id: String) -> String:
	var h: HeroData = s.hero(id)
	if deed.is_empty() or h == null or Minds.of(s, deed, id).is_empty():
		return words("knows_nothing")
	if Minds.away(s, h):
		return words("away")
	if ((s.mesh.get("heard", {}) as Dictionary).get(str(deed["id"]), []) as Array).has(id):
		return words("asked")
	return words("no_talks") if talks_left(s) <= 0 else ""


static func ask(s: GameSession, deed_id: int, id: String) -> Dictionary:
	var deed: Dictionary = Deeds.of(s, deed_id)
	var why: String = ask_problem(s, deed, id)
	if why != "":
		return GameSession.no(why)
	_talk(s)
	s.mesh.get_or_add("heard", {}).get_or_add(str(deed_id), []).append(id)
	return {"ok": true, "reason": "", "text": Minds.says(s, deed, id)}


static func put_problem(s: GameSession, deed: Dictionary, id: String, piece: String) -> String:
	var h: HeroData = s.hero(id)
	if deed.is_empty() or h == null or Minds.of(s, deed, id).is_empty():
		return words("knows_nothing")
	if Minds.away(s, h):
		return words("away")
	if not pieces(s, deed).any(func(p: Dictionary) -> bool: return p["id"] == piece) or piece == "said:" + id:
		return words("no_piece")
	return words("no_talks") if talks_left(s) <= 0 else ""


## Lays one piece in front of somebody. right: whether it did anything.
static func put(s: GameSession, deed_id: int, id: String, piece: String) -> Dictionary:
	var deed: Dictionary = Deeds.of(s, deed_id)
	var why: String = put_problem(s, deed, id, piece)
	if why != "":
		return GameSession.no(why)
	_talk(s)
	var h: HeroData = s.hero(id)
	var t: Dictionary = table()
	if not breaks(s, deed, id).has(piece):
		h.add_loyalty(-float(t["miss_loyalty"]))
		return {"ok": true, "reason": "", "right": false, "text": words("miss" if wrong(s, deed, id) else "it_is_so").format({"who": h.given_name()})}
	set_right(s, deed, h, words("why_master"))
	h.add_loyalty(float(t["loyalty"]))
	s.mesh["insight"] = int(s.mesh.get("insight", 0)) + 1
	for o: String in _wronged(s, deed, h, piece):
		s.bonds.spend_time(h, s.hero(o), float(t["hours"]))
	var text: String = words("right").format({"who": h.given_name(), "says": Minds.says(s, deed, id)})
	s.say(text, "bond")
	return {"ok": true, "reason": "", "right": true, "text": text}


## Whom they had it wrong about, and can look in the eye again.
static func _wronged(s: GameSession, deed: Dictionary, h: HeroData, piece: String) -> Array:
	var about: Array = [piece.trim_prefix("weak:")] if piece.begins_with("weak:") else deed["who"]
	return about.filter(func(o: String) -> bool: return o != h.hero_id and s.hero(o) != null).slice(0, 1)


## From now on they see it in a way that holds. What they thought before stays with them.
static func set_right(s: GameSession, deed: Dictionary, h: HeroData, why: String) -> void:
	if str(deed["story"]) != "":
		var v: Dictionary = Minds._story(s, deed)["versions"][h.hero_id]
		v.get_or_add("old", []).append({"take": "could_have", "day": s.clock.day(), "why": why, "who": v["blame"]})
		v["blame"] = ""
		return
	Minds.revise(s, deed, h.hero_id, Minds.sees(s, deed, h, true), why, float(Deeds.rules()["all_sure"]))


## At supper: whoever was put right says so to one friend who still has it wrong. Not everybody wants to hear it.
static func pass_on(s: GameSession, here: Array, rng: Callable) -> void:
	for h: HeroData in here:
		var mine: Dictionary = Minds._own(s, h.hero_id)
		for key: String in mine:
			if (mine[key]["old"] as Array).is_empty():
				continue
			var deed: Dictionary = Deeds.of(s, int(key))
			if deed.is_empty() or s.clock.day() - int(mine[key]["last"]) > int(Deeds.rules()["tell_days"]) or wrong(s, deed, h.hero_id):
				continue
			var to: Array = s.bonds.bonded_partners(h.hero_id).filter(func(o: String) -> bool: return here.any(func(x: HeroData) -> bool: return x.hero_id == o) and wrong(s, deed, o))
			if to.is_empty():
				continue
			if (rng.call() as DeterministicStream).chance(float(table()["hears"])):
				set_right(s, deed, s.hero(to[0]), words("why_friend").format({"who": h.given_name()}))
			break
