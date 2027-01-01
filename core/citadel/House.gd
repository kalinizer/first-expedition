class_name House extends RefCounted
## The rules of the house: data/decrees.json. CitadelState.decrees holds which stand, and since which day.


static func table() -> Dictionary:
	return Tables.table("decrees")


static func row(id: String) -> Dictionary:
	return table()["decrees"].get(id, {})


## "" for the rules of the High Keep.
static func group(id: String) -> String:
	return str(row(id).get("group", ""))


## The rule of a group that stands, or "".
static func chosen(c: CitadelState, of: String) -> String:
	for id: String in c.decrees:
		if group(id) == of:
			return id
	return ""


static func open(s: GameSession) -> bool:
	return Wards.open(s.citadel, int(table()["ward"]))


static func stands(c: CitadelState, id: String) -> bool:
	return c.decrees.has(id)


## Added up, or multiplied, over the rules that stand.
static func sum(c: CitadelState, key: String) -> float:
	var out: float = 0.0
	for id: String in c.decrees:
		out += float(row(id).get(key, 0.0))
	return out


static func times(c: CitadelState, key: String) -> float:
	var out: float = 1.0
	for id: String in c.decrees:
		out *= float(row(id).get(key, 1.0))
	return out


static func quiets(c: CitadelState, event: String) -> bool:
	return c.decrees.keys().any(func(id: String) -> bool: return (row(id).get("quiet", []) as Array).has(event))


static func bars(c: CitadelState, what: String) -> bool:
	return c.decrees.keys().any(func(id: String) -> bool: return row(id).get("bars", "") == what)


## What the rules make somebody think of the Master in a day.
static func loyalty(s: GameSession, h: HeroData) -> float:
	var out: float = sum(s.citadel, "loyalty")
	for id: String in s.citadel.decrees:
		var r: Dictionary = row(id)
		if r.has("top"):
			var above: int = s.heroes.filter(func(o: HeroData) -> bool: return o.level > h.level or (o.level == h.level and o.hero_id < h.hero_id)).size()
			out += float(r["top"] if above < 3 else r["rest"])
		if r.has("sore"):
			var sore: bool = (r["sore"]["traits"] as Array).any(func(t: String) -> bool: return h.has_trait(t))
			out += float(r["sore"]["loyalty"] if sore else r["even"])
	return out


## What they carry into the Tower of it, for Bearing.
static func parts(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in s.citadel.decrees:
		if row(id).has("obey"):
			var p: Dictionary = {"obey": float(row(id)["obey"])}
			p["text"] = "Your rule, %s: %s" % [str(row(id)["name"]).to_lower(), Bearing.words(p)]
			out.append(p)
	return out


## Why a rule cannot be turned on or off now, or "".
static func problem(s: GameSession, id: String) -> String:
	if row(id).is_empty():
		return "There is no such rule"
	if s.busy() != "":
		return s.busy()
	if group(id) == "" and not open(s):
		return "The High Keep is still a ruin"
	if stands(s.citadel, id):
		return "It was read out today. It stands until tomorrow" if int(s.citadel.decrees[id]) == s.clock.day() else ""
	if group(id) != "":
		var other: String = chosen(s.citadel, group(id))
		return "\"%s\" was read out today. It stands until tomorrow" % row(other)["name"] if other != "" and int(s.citadel.decrees[other]) == s.clock.day() else ""
	return "Two rules are enough for one house" if s.citadel.decrees.keys().filter(func(k: String) -> bool: return group(k) == "").size() >= int(table()["most"]) else ""


static func turn(s: GameSession, id: String) -> Dictionary:
	var why: String = problem(s, id)
	if why != "":
		return s.no(why)
	var on: bool = not stands(s.citadel, id)
	if on:
		if group(id) != "":
			s.citadel.decrees.erase(chosen(s.citadel, group(id)))
		s.citadel.decrees[id] = s.clock.day()
	else:
		var since: int = int(s.citadel.decrees[id])
		s.citadel.decrees.erase(id)
		Regard.withdrew(s, id, since)
	s.say(str(row(id)["on" if on else "off"]), "plain")
	return {"ok": true, "reason": "", "on": on}


## Whom hired teachers would take tonight and for how much: [{who, cost}], the furthest behind first, as far as the gold goes.
## They stop well short of the next floor: the last part is only learned up there.
static func school(s: GameSession, id: String = "hired_teachers") -> Array[Dictionary]:
	var t: Dictionary = row(id)["school"]
	var goal: int = floori(float(t["up_to"]) * SideDoors.asks(mini(s.floors_cleared + 1, TowerGenerator.top_floor())))
	var people: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool:
		return h.level < goal and not h.at_level_cap() and not Enough.stopped(h) and Officers.works(h) and h.activity != "Tower")
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.level < b.level if a.level != b.level else a.hero_id < b.hero_id)
	var gold: int = s.citadel.gold - int(t["keep"])
	var out: Array[Dictionary] = []
	for h: HeroData in people.slice(0, int(t["most"])):
		var cost: int = int(t["base"]) + int(t["level"]) * h.level
		if cost > gold:
			break
		gold -= cost
		out.append({"who": h, "cost": cost})
	return out


static func teach(s: GameSession) -> void:
	if not stands(s.citadel, "hired_teachers"):
		return
	for l: Dictionary in school(s):
		var h: HeroData = l["who"]
		s.citadel.gold -= int(l["cost"])
		h.gain_xp(h.xp_to_next() - h.experience)
