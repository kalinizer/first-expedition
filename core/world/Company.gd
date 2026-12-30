class_name Company extends RefCounted
## Whoever runs the client, inside the story. It says things in the news and in the terms, and the fairy reads them out because she is asked
## to. When something has really happened here that says otherwise, it turns up, and from then on somebody has written it in the margin.
## Words in data/company.json. The client itself is a little different on some days after that: crack(). That is only ever words.
## GameSession.company: {last: day, read: [claims], finds: {claim: {day, values}}}. Every key can be missing.


static func table() -> Dictionary:
	return Tables.table("company")


static func words(key: String) -> String:
	return str(table()["text"][key]).format({"client": Tables.word("client")})


static func row(id: String) -> Dictionary:
	return table()["claims"][id]


static func finds(s: GameSession) -> Dictionary:
	return s.company.get("finds", {})


static func found(s: GameSession, id: String) -> bool:
	return finds(s).has(id)


static func _read(s: GameSession) -> Array:
	return s.company.get("read", [])


# ------------------------------------------------------------------ every dawn

## One thing at a time, and never without the lie having been told before. Returns the morning on which the fairy owns up, or {}.
static func dawn(s: GameSession) -> Dictionary:
	var day: int = s.clock.day()
	if day < int(table()["from_day"]) or day - int(s.company.get("last", -99)) < int(table()["gap"]) or s.heroes.is_empty():
		return {}
	for id: String in table()["order"]:
		if found(s, id) or not _read(s).has(id):
			continue
		var v: Dictionary = proof(s, id)
		if v.is_empty():
			continue
		if id == "first":
			var out: Dictionary = CourtyardEvents._event(null, null, v)
			out["id"] = "fairy_first"
			return out
		_find(s, id, v)
		s.say(str(row(id)["found"]).format(v), "bond")
		return {}
	for id: String in table()["order"]:
		if _read(s).has(id):
			continue
		s.company["read"] = _read(s) + [id]
		s.company["last"] = day
		s.say(str(row(id)["read"]).replace("I am to read this out.", words("distrust")) if found(s, "first") else str(row(id)["read"]), "plain")
		return {}
	return {}


static func _find(s: GameSession, id: String, v: Dictionary) -> void:
	var all: Dictionary = finds(s)
	all[id] = {"day": s.clock.day(), "values": v}
	s.company["finds"] = all
	s.company["last"] = s.clock.day()


## What has happened here that says otherwise: the names for the sentence, or {} while nothing has.
static func proof(s: GameSession, id: String) -> Dictionary:
	var day: int = s.clock.day()
	match id:
		"first":
			if s.floors_cleared >= int(row(id)["floors"]) and (FairyWish.regard(s) >= 1 or day >= int(row(id)["day"])):
				var n: int = masters_before(s) + 1
				return {"n": n, "m": n - 1}
		"harm":
			if not s.memorial.fallen.is_empty():
				var f: Dictionary = s.memorial.fallen[-1]
				return {"who": str(f["name"]).get_slice(" ", 0), "day": int(f["day"])}
		"rest":
			for w: DimensionData in s.atlas:
				if s.collapsed.has(w.dimension_id):
					return {"world": w.world_name}
		"books":
			for g: Dictionary in s.sent_away:
				if day - int(g["day"]) >= int(row(id)["wait"]):
					return {"who": str(g["name"]).get_slice(" ", 0), "rival": g["rival"]}
		"gate":
			for d: int in s.deeds.get("gate", []):
				if day - d >= int(row(id)["wait"]):
					return {"day": d}
		"desks":
			if s.floors_cleared >= int(row(id)["floors"]):
				return {"count": RivalMasters.roster(s.root).size()}
		"hand":
			if finds(s).size() >= int(row(id)["needs"]):
				return {"count": finds(s).size()}
	return {}


## How many Masters she had before you. The same for the whole life of an account.
static func masters_before(s: GameSession) -> int:
	return DeterministicStream.derive(s.root, "COMPANY", 0).range_i(5, 13)


## She has told you herself.
static func confessed(s: GameSession, v: Dictionary, others: bool) -> void:
	_find(s, "first", {"n": v["n"], "m": v["m"]})
	if others:
		s.say(words("others").format(v), "plain")


# ------------------------------------------------------------------ for the client. saved is GameSession.company, also straight from a file

## What somebody has written beside a claim, or "".
static func margin(saved: Dictionary, id: String) -> String:
	var f: Dictionary = (saved.get("finds", {}) as Dictionary).get(id, {})
	return "" if f.is_empty() else str(row(id)["margin"]).format(f["values"])


## What the claim says, as it is printed.
static func claim(id: String) -> String:
	return str(row(id)["text"]).format({"fairy": Tables.word("fairy")})


## What the company has put into the news.
static func news() -> Array[String]:
	var out: Array[String] = []
	for id: String in table()["order"]:
		if row(id)["where"] == "news":
			out.append(id)
	return out


## The words of the client at one place, when they are not what they were: "" on most days, and always before anything was found. The same
## all day, so that looking twice shows it twice. It changes words and nothing else.
static func crack(root: int, day: int, saved: Dictionary, place: String) -> String:
	var known: int = (saved.get("finds", {}) as Dictionary).size()
	var ways: Array = (table()["cracks"][place] as Array).filter(func(w: Array) -> bool: return known >= int(w[0]))
	if ways.is_empty():
		return ""
	var rng: DeterministicStream = DeterministicStream.derive(root, "COMPANY", DeterministicStream.hash_text("%s %d" % [place, day]))
	return str(rng.pick(ways)[1]) if rng.chance(float(table()["crack_chance"])) else ""
