class_name Minds extends RefCounted
## What each of them holds to be true about what happened: the second layer of the Chronicle Mesh. Deeds.gd says what was, this says who knows
## of it, from whom, how sure they are, and how they see it. Nobody ever knows of a deed they neither saw nor were told about.
##
## A mind: {saw, from: hero id | "all" (it went round the base) | "", day, last: the day it was last spoken of, take, sure 0..1, grown 0..3, old: [{take, day, why}]}
## Deaths and rescues are not kept twice: their versions live in Witness.gd, and of() shows them in the same shape.


static func _own(s: GameSession, id: String) -> Dictionary:
	return (s.mesh.get("minds", {}) as Dictionary).get(id, {})


static func _story(s: GameSession, deed: Dictionary) -> Dictionary:
	if str(deed["story"]) != "":
		for story: Dictionary in s.stories:
			if story["id"] == deed["story"]:
				return story
	return {}


## What this person holds about it, or {} if they do not know that it happened.
static func of(s: GameSession, deed: Dictionary, id: String) -> Dictionary:
	if str(deed["story"]) == "":
		return _own(s, id).get(str(deed["id"]), {})
	var v: Dictionary = (_story(s, deed).get("versions", {}) as Dictionary).get(id, {})
	if v.is_empty():
		return {}
	return {"saw": v["saw"], "from": v["from"], "day": deed["day"], "last": deed["day"], "take": blames(v), "sure": float(Deeds.rules()["own_sure" if v["saw"] else "told_sure"]),
		"grown": {1: 0, 3: 1, 9: 2}.get(int(v["many"]), 0), "old": v.get("old", [])}


## How a version of a death sees it, in one word.
static func blames(v: Dictionary) -> String:
	return "sent" if v["blame"] == "master" else "could_have" if v["blame"] != "" else str(v["stance"])


static func holders(s: GameSession, deed: Dictionary) -> Array[HeroData]:
	return s.heroes.filter(func(h: HeroData) -> bool: return not of(s, deed, h.hero_id).is_empty())


## 0 to 1: how much of it is still there. Heavy things fade slowly, and speaking of them brings them back.
static func recall(s: GameSession, deed: Dictionary, m: Dictionary) -> float:
	var weight: int = int(Deeds.row(deed["kind"])["weight"])
	return clampf(1.0 - float(Deeds.rules()["fade_day"]) * (s.clock.day() - int(m["last"])) * (10 - weight), 0.0, 1.0)


## Their own words for it.
static func says(s: GameSession, deed: Dictionary, id: String) -> String:
	var story: Dictionary = _story(s, deed)
	if not story.is_empty():
		var v: Dictionary = (story["versions"] as Dictionary).get(id, {})
		return "" if v.is_empty() or story["kind"] != "death" else Witness.text(story, v)
	var m: Dictionary = of(s, deed, id)
	return "" if m.is_empty() else str(_take(deed, m["take"]).get("say", "")).format(Deeds.words(deed))


static func _take(deed: Dictionary, take: String) -> Dictionary:
	for t: Dictionary in Deeds.row(deed["kind"])["takes"]:
		if t["id"] == take:
			return t
	return {}


## "true", "false", or "" where it is a matter of opinion.
static func fair(deed: Dictionary, m: Dictionary) -> String:
	if int(m["grown"]) >= 2:
		return "false"
	var t: Dictionary = _take(deed, m["take"])
	if not t.has("fair"):
		return ""
	return "true" if (t["fair"] as Dictionary).keys().all(func(k: String) -> bool: return float(deed["facts"].get(k, 0)) >= float(t["fair"][k])) else "false"


# ------------------------------------------------------------------ how it gets into a head

## Whoever was there, and everybody, if it is the kind of thing that goes round by itself.
static func witness(s: GameSession, deed: Dictionary) -> void:
	if str(deed["story"]) != "":
		return
	var rules: Dictionary = Deeds.rules()
	for h: HeroData in s.heroes:
		var there: bool = (deed["saw"] as Array).has(h.hero_id) or Deeds.touches(deed, h.hero_id)
		if there or (Deeds.row(deed["kind"])["know"] == "all" and not away(s, h)):
			_put(s, deed, h, {"saw": there, "from": "" if there else "all", "day": s.clock.day(), "last": s.clock.day(), "take": sees(s, deed, h),
				"sure": float(rules["own_sure" if there else "all_sure"]), "grown": 0, "old": []})


static func away(s: GameSession, h: HeroData) -> bool:
	return s.raid != null and s.raid.outcome == "" and s.raid_squad.has(h.hero_id)


## How somebody sees it who thinks for themselves: the first way of seeing it that fits them.
static func sees(s: GameSession, deed: Dictionary, h: HeroData, only_fair: bool = false) -> String:
	for t: Dictionary in Deeds.row(deed["kind"])["takes"]:
		if only_fair and fair(deed, {"take": t["id"], "grown": 0}) == "false":
			continue
		if _part(s, deed, h, t.get("part", "")) and Casting.fits(s, h, t.get("if", {})):
			return t["id"]
	return ""


static func _part(s: GameSession, deed: Dictionary, h: HeroData, part: String) -> bool:
	var about: Array = (deed["who"] as Array) + (deed["to"] as Array)
	match part:
		"":
			return true
		"who", "to":
			return (deed[part] as Array).has(h.hero_id)
		"friend":
			return about.any(func(id: String) -> bool: return id != h.hero_id and s.bonds.between(h.hero_id, id).get("type", "") == "bonded")
		"foe":
			return about.any(func(id: String) -> bool: return id != h.hero_id and s.bonds.feuding(h.hero_id, id))
	return false


static func _put(s: GameSession, deed: Dictionary, h: HeroData, m: Dictionary) -> void:
	if not s.mesh.has("minds"):
		s.mesh["minds"] = {}
	if not s.mesh["minds"].has(h.hero_id):
		s.mesh["minds"][h.hero_id] = {}
	var mine: Dictionary = s.mesh["minds"][h.hero_id]
	mine[str(deed["id"])] = m
	_moves(s, deed, h, m["take"], 1.0)
	while mine.size() > int(Deeds.rules()["minds"]):
		var drop: String = ""
		var least: float = INF
		for id: String in mine:
			var d: Dictionary = Deeds.of(s, int(id))
			var worth: float = -1.0 if d.is_empty() else int(Deeds.row(d["kind"])["weight"]) * recall(s, d, mine[id]) + (4.0 if Deeds.touches(d, h.hero_id) else 0.0)
			if worth < least:
				least = worth
				drop = id
		mine.erase(drop)


## How somebody sees it is how they see whoever did it: a few hours closer, or further apart. Friendships and quarrels come from those hours.
static func _moves(s: GameSession, deed: Dictionary, h: HeroData, take: String, times: float) -> void:
	var hours: float = float(_take(deed, take).get("tie", 0.0)) * times
	if hours == 0.0 or h == null:
		return
	for id: String in deed["who"]:
		var o: HeroData = s.hero(id)
		if o == null or o == h:
			continue
		if hours > 0.0:
			s.bonds.spend_time(h, o, hours)
		else:
			s.bonds.cool(h.hero_id, id, -hours)


## The evening meal: everybody at home tells one thing at most, the heaviest they know that a friend, or whoever works beside them, has
## not heard. Nobody tells anything to somebody they are not on speaking terms with.
static func supper(s: GameSession) -> void:
	var rules: Dictionary = Deeds.rules()
	var fresh: Array = Deeds.all(s).filter(func(d: Dictionary) -> bool:
		return d["story"] == "" and s.clock.day() - int(d["day"]) <= int(rules["tell_days"]) and int(Deeds.row(d["kind"])["weight"]) >= int(rules["tell_from"]))
	var here: Array = s.heroes.filter(func(h: HeroData) -> bool: return not away(s, h))
	var dice: Array = [null]
	Inquiry.pass_on(s, here, func() -> DeterministicStream:
		if dice[0] == null:
			dice[0] = s._next_stream("MESH")
		return dice[0])
	if fresh.is_empty():
		return
	fresh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: int = int(Deeds.row(a["kind"])["weight"])
		var y: int = int(Deeds.row(b["kind"])["weight"])
		return x > y if x != y else int(a["id"]) > int(b["id"]))
	var told: Dictionary = {}                 # nobody passes on tonight what they have only just heard
	var rng: DeterministicStream = dice[0]
	for h: HeroData in here:
		var mine: Dictionary = _own(s, h.hero_id)
		for deed: Dictionary in fresh:
			var key: String = str(deed["id"])
			if not mine.has(key) or told.has(h.hero_id + key):
				continue
			var to: HeroData = _listener(s, h, key, here)
			if to == null:
				continue
			if rng == null:
				rng = s._next_stream("MESH")
			hear(s, deed, to, h, rng)
			told[to.hero_id + key] = true
			mine[key]["last"] = s.clock.day()
			break


static func _listener(s: GameSession, h: HeroData, key: String, here: Array) -> HeroData:
	var beside: HeroData = null
	for o: HeroData in here:
		if o == h or _own(s, o.hero_id).has(key):
			continue
		if s.bonds.between(h.hero_id, o.hero_id).get("type", "") == "bonded":
			return o
		if beside == null and o.station != "" and o.station == h.station and not s.bonds.feuding(h.hero_id, o.hero_id):
			beside = o
	return beside


## Heard from somebody: a little less sure, sometimes a little bigger, and seen their way unless the listener has a mind of their own.
static func hear(s: GameSession, deed: Dictionary, h: HeroData, from: HeroData, rng: DeterministicStream) -> void:
	var rules: Dictionary = Deeds.rules()
	var theirs: Dictionary = of(s, deed, from.hero_id)
	var take: String = theirs["take"]
	var own: bool = rng.chance(float(rules["own_mind"]))
	var grows: bool = rng.chance(float(rules["grows"]))
	if own or _take(deed, take).has("part") or Deeds.touches(deed, h.hero_id):          # "I did it" is nothing one can pass on
		take = sees(s, deed, h)
	_put(s, deed, h, {"saw": false, "from": from.hero_id, "day": s.clock.day(), "last": s.clock.day(), "take": take,
		"sure": snappedf(float(theirs["sure"]) * float(rules["told_sure"]), 0.01), "grown": mini(int(rules["grown_most"]), int(theirs["grown"]) + int(grows)), "old": []})


## Somebody sees it differently from now on, for a reason. What they thought before stays written down.
static func revise(s: GameSession, deed: Dictionary, id: String, take: String, why: String, sure: float = -1.0) -> bool:
	var m: Dictionary = _own(s, id).get(str(deed["id"]), {})
	if m.is_empty() or (m["take"] == take and int(m["grown"]) == 0):
		return false
	(m["old"] as Array).append({"take": m["take"], "day": s.clock.day(), "why": why})
	_moves(s, deed, s.hero(id), m["take"], -1.0)      # what the old view did between them is undone, and the new one counts
	_moves(s, deed, s.hero(id), take, 1.0)
	m["take"] = take
	m["grown"] = 0
	m["last"] = s.clock.day()
	if sure >= 0.0:
		m["sure"] = sure
	return true


## What has faded is gone. Whoever had a part in something never loses it.
static func dawn(s: GameSession) -> void:
	for id: String in (s.mesh.get("minds", {}) as Dictionary).keys():
		if s.hero(id) == null:
			s.mesh["minds"].erase(id)
			continue
		var mine: Dictionary = s.mesh["minds"][id]
		for key: String in mine.keys():
			var deed: Dictionary = Deeds.of(s, int(key))
			if deed.is_empty() or (not Deeds.touches(deed, id) and recall(s, deed, mine[key]) < float(Deeds.rules()["gone_under"])):
				mine.erase(key)


## Everything they know of, the latest first.
static func known(s: GameSession, id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in Deeds.all(s):
		if not of(s, d, id).is_empty():
			out.append(d)
	out.reverse()
	return out


## "Saw it", "Heard it from Lena", "Everybody knows".
static func source(s: GameSession, m: Dictionary) -> String:
	if m["saw"]:
		return "Was there"
	if m["from"] == "all" or m["from"] == "":
		return "It went round the base"
	return "Heard it from " + (Deeds.name_of(s, m["from"]) if s.hero(m["from"]) != null or not s.memorial.of(m["from"]).is_empty() else str(m["from"]).get_slice("_", 0) if not str(m["from"]).contains("_") else "somebody who has left")


## Checks the whole thing, for tests and for whoever builds on it: "" or what is wrong.
static func sound(s: GameSession) -> String:
	var last: int = 0
	for d: Dictionary in Deeds.all(s):
		if int(d["id"]) <= last:
			return "deed %d out of order" % int(d["id"])
		last = int(d["id"])
		if int(d["of"]) >= int(d["id"]):
			return "deed %d belongs to a later one" % int(d["id"])
	for id: String in s.mesh.get("minds", {}):
		for key: String in s.mesh["minds"][id]:
			var m: Dictionary = s.mesh["minds"][id][key]
			var d: Dictionary = Deeds.of(s, int(key))
			if d.is_empty():
				return "%s knows of deed %s, which is not written down" % [id, key]
			if m["saw"] and not (d["saw"] as Array).has(id) and not Deeds.touches(d, id):
				return "%s says they saw %s and were not there" % [id, key]
	return ""
