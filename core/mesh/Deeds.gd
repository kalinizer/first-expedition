class_name Deeds extends RefCounted
## What really happened, once and for good: the floor of the Chronicle Mesh. Nobody at the base reads this list. What each of them
## makes of it lies in Minds.gd, and may be wrong. Words and numbers in data/mesh.json.
##
## GameSession.mesh = {next, deeds: [deed], minds: {hero id: {deed id: mind}}}
## A deed: {id, kind, day, hour, floor (0 is the base), who: [ids], to: [ids], by, what, names: {id: given name}, saw: [ids],
##          facts: {}, of: the deed this one belongs to or 0, story: the story in GameSession.stories that has the versions, or ""}
## A deed is written once and never changed. Only small, old ones are ever dropped.


static func table() -> Dictionary:
	return Tables.table("mesh")


static func rules() -> Dictionary:
	return table()["rules"]


static func row(kind: String) -> Dictionary:
	return table()["kinds"][kind]


static func all(s: GameSession) -> Array:
	return s.mesh.get("deeds", [])


static func of(s: GameSession, id: int) -> Dictionary:
	var list: Array = all(s)                 # ids only ever go up, so half the list can be left out at every step
	var low: int = 0
	var high: int = list.size() - 1
	while low <= high:
		var mid: int = (low + high) / 2
		var at: int = int(list[mid]["id"])
		if at == id:
			return list[mid]
		if at < id:
			low = mid + 1
		else:
			high = mid - 1
	return {}


## Writes down that something happened, and lets those who were there make up their minds. more: to, by, what, floor, saw, facts, of, story.
static func note(s: GameSession, kind: String, who: Array, more: Dictionary = {}) -> int:
	assert(table()["kinds"].has(kind), "Unknown deed: " + kind)
	var id: int = int(s.mesh.get("next", 1))
	s.mesh["next"] = id + 1
	var to: Array = more.get("to", [])
	var names: Dictionary = {}               # a name is kept here, because its owner may not be there any more
	for h: String in who + to:
		names[h] = str((more.get("names", {}) as Dictionary).get(h, name_of(s, h)))
	var deed: Dictionary = {"id": id, "kind": kind, "day": s.clock.day(), "hour": s.clock.hour_of_day(), "floor": int(more.get("floor", 0)), "who": who.duplicate(),
		"to": to.duplicate(), "by": str(more.get("by", "")), "what": str(more.get("what", "")), "names": names, "saw": (more.get("saw", []) as Array).duplicate(),
		"facts": (more.get("facts", {}) as Dictionary).duplicate(), "of": int(more.get("of", 0)), "story": str(more.get("story", ""))}
	if not s.mesh.has("deeds"):
		s.mesh["deeds"] = []
	(s.mesh["deeds"] as Array).append(deed)
	_tidy(s)
	Minds.witness(s, deed)
	return id


## The living by name, the dead from the memorial.
static func name_of(s: GameSession, id: String) -> String:
	var h: HeroData = s.hero(id)
	if h != null:
		return h.given_name()
	var grave: Dictionary = s.memorial.of(id)
	return str(grave.get("name", "Somebody")).get_slice(" ", 0)


## What can be said for certain.
static func line(deed: Dictionary) -> String:
	return str(row(deed["kind"])["line"]).format(words(deed))


static func words(deed: Dictionary) -> Dictionary:
	var by: String = str(deed["by"])
	return {"who": deed["names"].get(deed["who"][0], "Somebody") if not (deed["who"] as Array).is_empty() else "Nobody", "names": list_of(deed, "who"), "to": list_of(deed, "to"),
		"by": by.left(1).to_upper() + by.substr(1) if str(row(deed["kind"])["line"]).contains(". {by}") else by if by != "" else "something", "what": deed["what"],
		"place": SideDoors.name_of(int(deed["floor"])) if int(deed["floor"]) != 0 else "the base"}


static func list_of(deed: Dictionary, key: String) -> String:
	var names: Array = (deed[key] as Array).map(func(id: String) -> String: return str(deed["names"].get(id, "Somebody")))
	if names.is_empty():
		return "nobody"
	if names.size() == 1:
		return names[0]
	return "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


static func touches(deed: Dictionary, id: String) -> bool:
	return (deed["who"] as Array).has(id) or (deed["to"] as Array).has(id)


## Everything that belongs to one: what it was part of, and what was part of it.
static func beside(s: GameSession, deed: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var root: int = int(deed["of"]) if int(deed["of"]) > 0 else int(deed["id"])
	for d: Dictionary in all(s):
		if d["id"] != deed["id"] and (int(d["id"]) == root or int(d["of"]) == root):
			out.append(d)
	return out


## The smallest and oldest go first. What weighs enough stays for as long as the account does.
static func _tidy(s: GameSession) -> void:
	var list: Array = s.mesh["deeds"]
	if list.size() <= int(rules()["cap"]):
		return
	var worth: Dictionary = {}               # what others belong to weighs as much as the heaviest of them
	for d: Dictionary in list:
		var w: int = int(row(d["kind"])["weight"])
		worth[d["id"]] = maxi(int(worth.get(d["id"], 0)), w)
		if int(d["of"]) > 0 and worth.has(d["of"]):
			worth[d["of"]] = maxi(int(worth[d["of"]]), w)
	while list.size() > int(rules()["cap"]):
		var drop: int = 0
		for i: int in list.size() - 1:
			if int(worth[list[i]["id"]]) < int(worth[list[drop]["id"]]):
				drop = i
		var gone: String = str(list[drop]["id"])
		list.remove_at(drop)
		for id: String in s.mesh.get("minds", {}):
			(s.mesh["minds"][id] as Dictionary).erase(gone)


# ------------------------------------------------------------------ an expedition

## Reads a finished fight once, out of its report, and writes down everything in it that will be talked about. Last thing before the
## raid is put away, so the report says all it will ever say.
static func after(s: GameSession, r: Dictionary) -> void:
	var floor_num: int = int(r["floor"])
	var home: Array = r["survivors"]
	var names: Dictionary = {}
	var squad: Array = []
	var fell: Array = (r["dead"] as Array).map(func(d: Dictionary) -> String: return d["id"])
	for u: CombatUnit in s.raid.units:
		if u.hero != null:
			squad.append(u.hero.hero_id)
			names[u.hero.hero_id] = u.hero.given_name()
	if squad.is_empty():
		return
	var strong: float = 0.0
	for u: CombatUnit in s.raid.units:
		if u.hero != null and not u.dead and u.hp >= u.max_hp * 0.5:
			strong += 1.0
	var clear: bool = r["outcome"] == "clear"
	var root: int = note(s, "won" if clear else "lost", squad, {"floor": floor_num, "names": names, "saw": home, "facts": {
		"dead": fell.size(), "unhurt": snappedf(strong / squad.size(), 0.01), "short": int(s.raid.bp.patrol == false and squad.size() < 4), "first": int(r.get("first_clear", false)), "seconds": int(r["seconds"])}})
	var story_of: Dictionary = {}
	for story: Dictionary in s.stories:
		if int(story["day"]) == s.clock.day():
			story_of["%s %s" % [story["kind"], story["about_id"]]] = story
	for d: Dictionary in r["dead"]:
		var story: Dictionary = story_of.get("death " + str(d["id"]), {})
		note(s, "death", [d["id"]], {"floor": floor_num, "names": names, "by": d["killer"], "of": root, "story": story.get("id", ""),
			"saw": (story.get("versions", {}) as Dictionary).keys().filter(func(id: String) -> bool: return bool(story["versions"][id]["saw"]))})
	for u: CombatUnit in s.raid.units:
		if u.hero != null and not u.dead and u.saved_by != "" and home.has(u.saved_by):
			note(s, "rescue", [u.saved_by], {"to": [u.hero.hero_id], "floor": floor_num, "names": names, "of": root, "saw": [u.saved_by, u.hero.hero_id],
				"story": (story_of.get("rescue " + u.hero.hero_id, {}) as Dictionary).get("id", "")})
	var out: String = str((r.get("taken", {}) as Dictionary).get("id", ""))
	if out != "":
		note(s, "taken", [out], {"floor": floor_num, "names": names, "of": root, "saw": home})
	var back: String = str((r.get("fetched", {}) as Dictionary).get("id", ""))
	if back != "":
		note(s, "fetched", home, {"to": [back], "floor": floor_num, "of": root, "saw": home})
	if r.has("avenged"):
		note(s, "avenged", home, {"floor": floor_num, "by": str(r["avenged"]["name"]), "what": str(r["avenged"]["of"]), "of": root, "saw": home})
	if int(s.nemesis.get("day", -1)) == s.clock.day() and fell.has(s.nemesis.get("of_id", "")):
		note(s, "killer", [s.nemesis["of_id"]], {"floor": floor_num, "names": names, "by": str(s.nemesis["name"]), "of": root, "saw": home})
	if (r.get("surprise", {}) as Dictionary).has("deed"):
		note(s, r["surprise"]["deed"], [r["surprise"]["who"]], {"floor": floor_num, "names": names, "of": root, "saw": home})
	if r.has("pair"):
		note(s, "found", home.filter(func(id: String) -> bool: return str(r["pair"]["text"]).contains(names.get(id, "?"))).slice(0, 2), {"what": str(r["pair"]["name"]), "floor": floor_num, "names": names, "of": root, "saw": home})
	var said_no: Dictionary = {}
	for e: Dictionary in r["timeline"]:
		if e["kind"] == "boss_kill" and squad.has(e.get("hero", "")):
			var near: int = home.size() - 1
			note(s, "boss", [e["hero"]], {"floor": floor_num, "names": names, "by": _boss(s), "of": root, "saw": home, "facts": {"helped": near, "alone": int(near <= 0)}})
		elif e["kind"] == "refusal" and home.has(e.get("hero", "")) and not said_no.has(e["hero"]):
			said_no[e["hero"]] = true
			var after_it: int = (r["timeline"] as Array).filter(func(d: Dictionary) -> bool: return d["kind"] == "death" and float(d["at"]) >= float(e["at"]) and float(d["at"]) < float(e["at"]) + 20.0).size()
			note(s, "refused", [e["hero"]], {"floor": floor_num, "names": names, "of": root, "saw": home, "facts": {"cost": after_it, "spared": int(after_it == 0 and clear)}})


static func _boss(s: GameSession) -> String:
	for u: CombatUnit in s.raid.units:
		if u.boss:
			return u.label if u.label.begins_with("The ") else "the " + u.label
	return "it"
