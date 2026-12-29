class_name BaseLevel extends RefCounted
## The level of the whole base, and the name the Master gives it. The level is counted from what stands and what is cleared,
## so it is never saved. Only the last one that was announced is.


static func levels() -> Array:
	return Tables.table("base")["levels"]


static func points(s: GameSession) -> int:
	var p: Dictionary = Tables.table("base")["points"]
	var n: int = s.floors_cleared * int(p["floor"])
	for id: String in CitadelState.rows():
		n += maxi(0, s.citadel.level(id) - (0 if int(CitadelState.rows()[id]["build_cost"]) > 0 else 1)) * int(p["building"])
	return n


static func level(s: GameSession) -> int:
	var have: int = points(s)
	return levels().filter(func(l: Dictionary) -> bool: return have >= int(l["at"])).size()


## Everything the levels up to this one add of one kind.
static func gives(s: GameSession, what: String) -> float:
	var sum: float = 0.0
	for l: Dictionary in levels().slice(0, level(s)):
		sum += float((l["gives"] as Dictionary).get(what, 0.0))
	return sum


## The next one: {at, text}, or {} at the top.
static func next(s: GameSession) -> Dictionary:
	var n: int = level(s)
	return levels()[n] if n < levels().size() else {}


# ------------------------------------------------------------------ the name

static func rules() -> Dictionary:
	return Tables.table("base")["name"]


## Why it cannot be named now, or "". A name can be changed until the next dawn, and then it stays.
static func name_lock(s: GameSession) -> String:
	if s.floors_cleared < int(rules()["after_floor"]):
		return "Bring down the Chieftain on Floor %d first" % int(rules()["after_floor"])
	return "It has its name" if s.base_name != "" and s.named_day != s.clock.day() else ""


static func clean(typed: String) -> String:
	var out: String = ""
	for i: int in typed.length():
		out += typed[i] if typed.unicode_at(i) >= 32 else " "
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


static func give_name(s: GameSession, typed: String) -> Dictionary:
	var why: String = name_lock(s)
	if why != "":
		return GameSession.no(why)
	var called: String = clean(typed)
	if called.length() < int(rules()["least"]) or called.length() > int(rules()["most"]):
		return GameSession.no("Between %d and %d letters" % [int(rules()["least"]), int(rules()["most"])])
	s.base_name = called
	s.named_day = s.clock.day()
	return GameSession.OK


## Whose name is in it: {"dead": row of the Memorial} or {"living": HeroData} or {}. The dead come first.
static func named_for(s: GameSession) -> Dictionary:
	var words: PackedStringArray = s.base_name.to_lower().replace("'s", "").replace("’s", "").replace("-", " ").split(" ", false)
	for i: int in range(s.memorial.fallen.size() - 1, -1, -1):
		if words.has(str(s.memorial.fallen[i]["name"]).get_slice(" ", 0).to_lower()):
			return {"dead": s.memorial.fallen[i]}
	for h: HeroData in s.heroes:
		if words.has(h.given_name().to_lower()):
			return {"living": h}
	return {}


## The dawn after it was named, when it can no longer be changed: people have read the sign.
static func dawn(s: GameSession) -> void:
	if s.base_name == "" or s.name_read or s.named_day >= s.clock.day() or s.heroes.is_empty():
		return
	s.name_read = true
	var r: Dictionary = rules()
	var whose: Dictionary = named_for(s)
	if whose.has("dead"):
		var dead: Dictionary = whose["dead"]
		var knew: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.arrived_day <= int(dead["day"]))
		for h: HeroData in knew:
			h.add_loyalty(float(r["dead_loyalty"]))
		if not knew.is_empty():
			s.say(str(r["for_dead"]).format({"who": _closest(s, knew, str(dead["id"])).given_name(), "dead": str(dead["name"]).get_slice(" ", 0)}), "bond")
			return
	elif whose.has("living"):
		var h: HeroData = whose["living"]
		h.add_loyalty(float(r["living_loyalty"]))
		s.say(str(r["for_living"]).format({"who": h.given_name()}), "bond")
		return
	s.say(str(r["given"]).format({"name": s.base_name, "who": s.heroes[0].given_name()}))


## Whoever grieves for them most, or whoever has been here longest.
static func _closest(s: GameSession, knew: Array, id: String) -> HeroData:
	for h: HeroData in knew:
		if str((s.grief_for.get(h.hero_id, {}) as Dictionary).get("id", "")) == id:
			return h
	return knew[0]
