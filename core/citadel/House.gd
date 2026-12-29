class_name House extends RefCounted
## The rules of the house: data/decrees.json. CitadelState.decrees holds which stand, and since which day.


static func table() -> Dictionary:
	return Tables.table("decrees")


static func row(id: String) -> Dictionary:
	return table()["decrees"].get(id, {})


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


## Why a rule cannot be turned on or off now, or "".
static func problem(s: GameSession, id: String) -> String:
	if row(id).is_empty():
		return "There is no such rule"
	if s.busy() != "":
		return s.busy()
	if not open(s):
		return "The High Keep is still a ruin"
	if stands(s.citadel, id):
		return "It was read out today. It stands until tomorrow" if int(s.citadel.decrees[id]) == s.clock.day() else ""
	return "Two rules are enough for one house" if s.citadel.decrees.size() >= int(table()["most"]) else ""


static func turn(s: GameSession, id: String) -> Dictionary:
	var why: String = problem(s, id)
	if why != "":
		return s.no(why)
	var on: bool = not stands(s.citadel, id)
	if on:
		s.citadel.decrees[id] = s.clock.day()
	else:
		s.citadel.decrees.erase(id)
	s.say(str(row(id)["on" if on else "off"]), "plain")
	return {"ok": true, "reason": "", "on": on}
