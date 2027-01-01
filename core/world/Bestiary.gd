class_name Bestiary extends RefCounted
## The book that fills: every kind of enemy, drawn by whoever of the squad saw the first one and came home. What is written beside it grows
## the more often it has been met. Nothing in it is guessed: the lines are the ones data/enemy_words.json has for that kind.
##   GameSession.hearth["beasts"]  {kind: {by: name, id, day, floor, hand, met, slain}}


static func table() -> Dictionary:
	return Tables.table("bestiary")


static func book(s: GameSession) -> Dictionary:
	return s.hearth.get("beasts", {})


## Every kind there is a page for. People who come down the stairs are not beasts.
static func kinds() -> Array:
	return (Tables.table("floors_1_20")["monsters"] as Dictionary).keys()


static func total() -> int:
	return kinds().size()


## After a fight, while the raid is still there.
static func after(s: GameSession) -> void:
	var there: Dictionary = {}                # kind -> [met, put down]
	for u: CombatUnit in s.raid.units:
		if u.team == 1 and not u.hidden and kinds().has(u.kind):
			var n: Array = there.get_or_add(u.kind, [0, 0])
			n[0] += 1
			n[1] += int(u.dead)
	if there.is_empty():
		return
	var back: Array = []
	for u: CombatUnit in s.raid.units:
		if u.team == 0 and u.hero != null and not u.dead and s.hero(u.hero.hero_id) != null:
			back.append(u.hero)
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "BESTIARY", s.clock.hours)
	var pages: Dictionary = s.hearth.get_or_add("beasts", {})
	var fresh: Array = []
	for kind: String in there:
		var p: Dictionary = pages.get_or_add(kind, {"by": "", "id": "", "day": s.clock.day(), "floor": s.raid.bp.floor_number, "hand": 0.0, "met": 0, "slain": 0})
		p["met"] = int(p["met"]) + 1
		p["slain"] = int(p["slain"]) + int(there[kind][1])
		if p["by"] == "" and not back.is_empty():
			var h: HeroData = rng.pick(back)
			p.merge({"by": h.given_name(), "id": h.hero_id, "day": s.clock.day(), "floor": s.raid.bp.floor_number, "hand": _hand(h)}, true)
			fresh.append(kind)
	if not fresh.is_empty():
		var p: Dictionary = pages[fresh[0]]
		s.say(str(table()["new"]).format({"a": p["by"], "kind": str(MonsterFactory.row(fresh[0])["name"]), "how": str(rng.pick(table()["how"])).format({"a": p["by"]})}))


## How steady the hand is that draws, 0 to 1.
static func _hand(h: HeroData) -> float:
	return clampf(0.25 + h.composure / 200.0 + (0.3 if h.has_trait("Patient") else 0.0) - (0.2 if h.has_trait("Reckless") else 0.0), 0.0, 1.0)


## What is written beside the picture so far.
static func lines(s: GameSession, kind: String) -> Array[String]:
	var all: Array[String] = known(kind)
	var met: int = int((book(s).get(kind, {}) as Dictionary).get("met", 0))
	var many: int = (table()["learns"] as Array).filter(func(n: float) -> bool: return met >= int(n)).size()
	return all.slice(0, many)


## Everything there is to know about it.
static func known(kind: String) -> Array[String]:
	var t: Dictionary = Tables.table("enemy_words")
	var row: Dictionary = MonsterFactory.row(kind)
	var out: Array[String] = []
	for line: String in [str(t["style"].get(str(row["style"]), "")), str(t["way"].get(str(row.get("way", "")), ""))]:
		if line != "":
			out.append(line)
	for key: String in t["has"]:
		if row.has(key):
			out.append(str(t["has"][key]))
	return out.slice(0, (table()["learns"] as Array).size())


## {name, by, met, more} for a page, in words.
static func page(s: GameSession, kind: String) -> Dictionary:
	var p: Dictionary = book(s)[kind]
	var t: Dictionary = table()
	var by: String = t["nobody"] if p["by"] == "" else str(t["by"]).format({"a": p["by"], "floor": SideDoors.name_of(int(p["floor"])), "day": p["day"]})
	if p["id"] != "" and not s.memorial.of(p["id"]).is_empty():
		by += " " + str(t["gone"]).format({"a": p["by"]})
	return {"name": MonsterFactory.row(kind)["name"], "by": by, "met": t["met_one"] if int(p["met"]) == 1 and int(p["slain"]) == 0 else str(t["met"]).format({"n": p["met"], "k": p["slain"]}).replace("Met 1 times", "Met once"),
		"more": t["all"] if lines(s, kind).size() == known(kind).size() else t["more"]}
