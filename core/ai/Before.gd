class_name Before extends RefCounted
## People who knew each other before the light took them. Somebody new can turn out to have grown up in the same house as one of yours,
## or to have come too late for them: then they ask for a person who is on your wall, and you decide what they are told.
## Who, and what they were to each other, is worked out from the seed and the arrival alone. The rows are in data/before.json.


static func table() -> Dictionary:
	return Tables.table("before")


static func row(id: String) -> Dictionary:
	for r: Dictionary in table()["rows"]:
		if r["id"] == id:
			return r
	return {}


static func _against(a: String, b: String) -> bool:
	return [a, b].has("Loyalist") and [a, b].has("Rebel")


## The rows that can be true of two people with so many years between them. side "" asks for either.
static func _fitting(years: int, side: String) -> Array:
	return (table()["rows"] as Array).filter(func(r: Dictionary) -> bool:
		return (side == "" or r["side"] == side) and years <= int(r.get("near", 999)) and years >= int(r.get("gap", 0)))


## Called once for each arrival, before the plain tie between people from one town. Ties them to somebody here, or has them ask for somebody buried.
static func arrive(s: GameSession, h: HeroData) -> void:
	if h.feats.has("of_house"):               # whom they know is known: the house
		return
	if h.home_dimension_id < 0 or (Tables.table("bonds")["authored"] as Array).any(func(r: Dictionary) -> bool: return h.summon_index == int(r["second"])):
		return
	var town: String = s.world_of(h).world_name
	var here: Array = s.heroes.filter(func(o: HeroData) -> bool: return o != h and o.home_dimension_id == h.home_dimension_id)
	var gone: Array = s.memorial.fallen.filter(func(f: Dictionary) -> bool: return f["world"] == town)
	if here.is_empty() and gone.is_empty():
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "BEFORE", h.summon_index)
	var i: int = rng.range_i(0, here.size() + gone.size() - 1)
	if not rng.chance(float(table()["chance"]["living" if i < here.size() else "dead"])):
		return
	if i < here.size():
		var o: HeroData = here[i]
		var r: Dictionary = rng.pick(_fitting(absi(o.age() - h.age()), "against" if _against(o.faction_polarity, h.faction_polarity) else "with"))
		_one_name(s, h, o.hero_name, r)
		s.bonds.bind(o, h, "sworn_enemies" if r["side"] == "against" else "bonded", r["title"],
			str(rng.pick(r["texts"])).format({"a": o.given_name(), "b": h.given_name(), "world": town}))
		s.bonds.between(o.hero_id, h.hero_id)["before"] = r["id"]
		return
	var f: Dictionary = gone[i - here.size()]
	# Nobody crosses worlds to ask for whoever shut the gate on them
	var why: Dictionary = rng.pick(_fitting(absi(int(f.get("age", h.age())) - h.age()), "with"))
	_one_name(s, h, f["name"], why)
	h.remember({"kind": "came_for", "day": s.clock.day(), "who": str(f["name"]).get_slice(" ", 0), "who_id": f["id"], "what": str(why["what"]).format({"world": town}), "before": why["id"]})


## Those from one house have one family name, unless somebody already has exactly that one.
static func _one_name(s: GameSession, h: HeroData, other: String, r: Dictionary) -> void:
	var family: String = family_name(other)
	var called: String = "%s %s" % [h.given_name(), family]
	var key: String = called + "@" + str(h.home_dimension_id)
	if bool(r.get("house", false)) and family != "" and not s.taken_names.has(key):
		h.hero_name = called
		s.taken_names[key] = true


## Everything after the first name: in some worlds that is more than one word.
static func family_name(whole: String) -> String:
	return whole.substr(whole.find(" ") + 1) if whole.contains(" ") else ""


## Whether these two are family, whichever side they were on.
static func kin(s: GameSession, a: String, b: String) -> bool:
	return bool(row(str(s.bonds.between(a, b).get("before", ""))).get("kin", false))


## What the Master said to somebody who came for one of the dead. Told the truth, they mourn from today; told a lie, they wait.
static func answered(s: GameSession, d: Dictionary, choice: String) -> void:
	var h: HeroData = s.hero(d["subject"])
	if h == null or not d["id"] in ["asks_after", "asks_after_wall"]:
		return
	for m: Dictionary in h.memories:
		if m["kind"] != ("came_for" if d["id"] == "asks_after" else "waits_for"):
			continue
		if d["id"] == "asks_after" and choice == "lie":
			m["kind"] = "waits_for"
			return
		m["kind"] = "too_late" if d["id"] == "asks_after" else "lied_about"
		s.mourning[h.hero_id] = maxi(int(s.mourning.get(h.hero_id, 0)), int(table()["told"]["hours"]))
		s.grief_for[h.hero_id] = {"id": m["who_id"], "name": m["who"], "kind": "kin" if bool(row(str(m.get("before", ""))).get("kin", false)) else "friend", "weight": float(table()["told"]["weight"])}
		return
