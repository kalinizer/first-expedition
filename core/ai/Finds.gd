class_name Finds extends RefCounted
## What a squad brings home that is no loot: a key, a spoon, half a book. Each one once in an account. The report says that it was found, some
## morning soon after the house asks what is to be done with it (the events find_<id>), and what stays in the house does something small each dawn.
## It lies in s.hearth["finds"]: {seen: [id], open: {id, day, floor, who} while nobody has answered, kept: [{id, day, who}]}. Other mornings put things there too, see keep in data/events.json. Words and numbers: data/finds.json.


static func table() -> Dictionary:
	return Tables.table("finds")


static func of(s: GameSession) -> Dictionary:
	return s.hearth.get("finds", {})


## What waits for an answer, {} for nothing. After some days nobody asks any more.
static func open(s: GameSession) -> Dictionary:
	var o: Dictionary = of(s).get("open", {})
	return o if not o.is_empty() and s.clock.day() - int(o["day"]) <= int(table()["days"]) else {}


static func kept(s: GameSession) -> Array:
	return of(s).get("kept", [])


static func bring_home(s: GameSession, r: Dictionary) -> void:
	if r.get("outcome", "") != "clear" or not open(s).is_empty() or (r["survivors"] as Array).is_empty() or int(r["floor"]) < int(table()["from_floor"]):
		return
	var rng: DeterministicStream = s._next_stream("FINDS")
	if not rng.chance(float(table()["chance"])):
		return
	var book: Dictionary = s.hearth.get_or_add("finds", {})
	var seen: Array = book.get_or_add("seen", [])
	var left: Array = (table()["finds"] as Dictionary).keys().filter(func(id: String) -> bool: return not seen.has(id))
	if left.is_empty():
		return
	var id: String = rng.pick(left)
	var who: HeroData = s.hero(rng.pick(r["survivors"]))
	if who == null:
		return
	seen.append(id)
	book["open"] = {"id": id, "day": s.clock.day(), "floor": int(r["floor"]), "who": who.hero_id}
	var row: Dictionary = table()["finds"][id]
	r["brought"] = {"title": row["name"], "text": str(row["line"]).format({"who": who.given_name()})}


## After any answer of the Master's.
static func answered(s: GameSession, e: Dictionary, decision: Dictionary) -> void:
	if e.has("keep") and not has(s, e["keep"]):
		var book: Dictionary = s.hearth.get_or_add("finds", {})
		var it: Dictionary = {"id": str(e["keep"]), "day": s.clock.day()}
		if e.has("keeps"):                     # it is somebody, and goes when they go
			it["who"] = decision[e["keeps"]]
		(book.get_or_add("kept", []) as Array).append(it)
	if e.has("tale"):
		Reputation.note(s, e["tale"])
	if str(of(s).get("open", {}).get("id", "-")) == str(decision["id"]).trim_prefix("find_"):
		of(s).erase("open")


static func quiet(s: GameSession) -> bool:
	return not s.heroes.any(func(h: HeroData) -> bool: return s.bonds.feuds_of(h.hero_id).any(func(id: String) -> bool: return s.hero(id) != null))


static func has(s: GameSession, id: String) -> bool:
	return kept(s).any(func(k: Dictionary) -> bool: return k["id"] == id)


## A morning that is about something the house already has is not told again.
static func has_all(s: GameSession, row: Dictionary) -> bool:
	return (row["choices"] as Array).any(func(c: Dictionary) -> bool: return has(s, str((c["effects"] as Dictionary).get("keep", ""))))


## What all of it does together each dawn. However much a house has gathered, it stays small: see most.
static func sum(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	for k: Dictionary in kept(s):
		var row: Dictionary = table()["kept"].get(k["id"], {})
		if row.is_empty() or row.get("if", "") == "quiet" and not quiet(s):
			continue
		for what: String in row["does"]:
			out[what] = float(out.get(what, 0.0)) + float(row["does"][what])
	for what: String in out:
		var most: float = float(table()["most"][what])
		out[what] = clampf(out[what], -most, most)
	return out


static func dawn(s: GameSession) -> void:
	for k: Dictionary in kept(s).duplicate():
		if k.has("who") and s.hero(k["who"]) == null:
			kept(s).erase(k)
			s.say(str(table()["kept"][k["id"]]["gone"]), "bad")
	var does: Dictionary = sum(s)
	for what: String in does:
		match what:
			"rations":
				s.citadel.rations = maxf(0.0, s.citadel.rations + float(does[what]))
			"saddest":
				var low: HeroData = null
				for h: HeroData in s.heroes:
					if low == null or h.stress > low.stress:
						low = h
				if low != null:
					low.add_stress(float(does[what]))
			_:
				for h: HeroData in s.heroes:
					h.call("add_" + what, float(does[what]))
