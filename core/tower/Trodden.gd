class_name Trodden extends RefCounted
## What stays of your people on a floor once they are home: the way they went, a camp if they made one, what you wrote on the map, a
## door that was unbarred from the floor above, and in the long run what the whole land has become because of what was done there.
## Words and numbers: data/trodden.json.
##
##   GameSession.trodden  {floors: {"4": {way: [x, y, ...] in tenths of a metre, size: [w, h], day, who: [names], outcome,
##                         fell: [[x, y, name]], camp: {at, day, has: [], lost}, note, pins: [[x, y, text]], short, by}},
##                         lands: {"Goblin Country": {killed, spared, came: day, stage, since: day}}}
## It goes into a fight as mood["trodden"] {camp, fell, door, short, land}, which is kept with the fight, and from there to FloorBlueprint.trodden.

const KIND: String = "shortway"


static func table() -> Dictionary:
	return Tables.table("trodden")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func words(key: String, more: Dictionary = {}) -> String:
	return str(table()["text"][key]).format(more)


## What is kept of one floor, {} if nothing is.
static func of(s: GameSession, f: int) -> Dictionary:
	return (s.trodden.get("floors", {}) as Dictionary).get(str(f), {})


static func _row(s: GameSession, f: int) -> Dictionary:
	return s.trodden.get_or_add("floors", {}).get_or_add(str(f), {})


static func land_of(s: GameSession, f: int) -> Dictionary:
	return (s.trodden.get("lands", {}) as Dictionary).get(str(Lands.of(f)["name"]), {})


static func stage(s: GameSession, f: int) -> String:
	return str(land_of(s, f).get("stage", "")) if not SideDoors.is_door(f) else ""


# ------------------------------------------------------------------ into a fight

static func mood(s: GameSession, f: int, mission: String) -> Dictionary:
	var out: Dictionary = {}
	if mission != "" or SideDoors.is_door(f) or f > s.floors_cleared:
		return out
	if of(s, f).has("camp"):
		out["camp"] = {"at": of(s, f)["camp"]["at"], "has": (of(s, f)["camp"]["has"] as Array).duplicate()}
	if of(s, f).has("fell"):
		out["fell"] = (of(s, f)["fell"] as Array).duplicate(true)
	if barred(s, f):
		out["door"] = f - 1
	if takes_short(s, f):
		out["short"] = true
	if stage(s, f) != "":
		out["land"] = stage(s, f)
	return out


## Called by TowerGenerator last of all, with luck of its own: without an entry a floor is as it always was.
static func apply(b: FloorBlueprint, root: int, t: Dictionary) -> void:
	if b.land == null or not b.patrol:
		return
	b.trodden = t.duplicate(true)
	var rng: DeterministicStream = DeterministicStream.derive(root, "TRODDEN", b.floor_number)
	_changed(b, str(t.get("land", "")), rng)
	if t.has("door"):
		var far: Array[int] = []
		for r: int in b.rooms.size():
			if r != b.start_room and r != b.goal_room:
				far.append(r)
		if far.is_empty():
			b.trodden.erase("door")
		else:
			var room: int = rng.pick(far)
			b.finds.append({"kind": KIND, "room": room, "at": Wilds.spot(b, room, 1.0, rng)})
	if t.has("camp") and (b.land.at(t["camp"]["at"]) != Country.OPEN or b.land.part_of(t["camp"]["at"]) < 0):
		b.trodden.erase("camp")
	if t.has("short") and not _from_above(b, rng):
		b.trodden.erase("short")


## They come out of the door in the part next to the goal. Whoever stood there stands where they would have come in otherwise.
static func _from_above(b: FloorBlueprint, rng: DeterministicStream) -> bool:
	var best: int = -1
	for d: Dictionary in b.room_nav_graph.get(b.goal_room, []):
		var r: int = d["to"]
		if r != b.start_room and (best < 0 or b.land.metres(b.land.sites[r], b.land.sites[b.start_room]) > b.land.metres(b.land.sites[best], b.land.sites[b.start_room])):
			best = r
	if best < 0:
		return false
	var old: int = b.start_room
	b.start_room = best
	for w: Dictionary in b.enemy_squad_definitions:
		if int(w["room"]) == best:
			w.erase("round")
			Wilds._stand(b, w, old, rng)
	b.reward = b.reward.duplicate(true)
	for k: String in ["gold", "scrap", "xp"]:
		if b.reward.has(k):
			b.reward[k] = roundi(float(b.reward[k]) * rule("short_pays"))
	return true


## What a land has become. Only bands off the way come or go, never the one at the goal.
static func _changed(b: FloorBlueprint, what: String, rng: DeterministicStream) -> void:
	if what == "":
		return
	var row: Dictionary = table()["stages"][what]
	var aside: Array = b.enemy_squad_definitions.filter(func(w: Dictionary) -> bool: return not w["goal"])
	for i: int in int(row.get("fewer", 0)):
		if aside.size() > 1:
			var w: Dictionary = aside.pop_at(rng.range_i(0, aside.size() - 1))
			b.enemy_squad_definitions.erase(w)
	if int(row.get("hidden", 0)) > 0 and not aside.is_empty():
		(rng.pick(aside) as Dictionary)["ambush"] = true
	if int(row.get("finds", 0)) < 0 and not b.finds.is_empty():
		b.finds.pop_at(rng.range_i(0, b.finds.size() - 1))
	elif str(row.get("find", "")) != "":
		var free: Array[int] = []
		for r: int in b.rooms.size():
			if r != b.start_room and r != b.goal_room and not b.finds.any(func(f: Dictionary) -> bool: return int(f["room"]) == r):
				free.append(r)
		if not free.is_empty():
			var room: int = rng.pick(free)
			b.finds.append({"kind": row["find"], "room": room, "at": Wilds.spot(b, room, 1.0, rng)})


# ------------------------------------------------------------------ the short way

## Between which floors there is a door at all, is the world's own business.
static func exists(s: GameSession, below: int) -> bool:
	return s.maps and below >= int(Wilds.table()["from_floor"]) and below < TowerGenerator.top_floor() and _open_country(below) and _open_country(below + 1) \
		and DeterministicStream.derive(s.root, "TRODDEN", 5000 + below).chance(rule("door"))


static func _open_country(f: int) -> bool:
	var row: Dictionary = Tables.table("floors_1_20")["floors"][str(f)]
	return row["mode"] == "Annihilation" and not row.has("ward")


## There is a door on this floor that leads down, and it is still barred.
static func barred(s: GameSession, f: int) -> bool:
	return f > 1 and f <= s.floors_cleared and exists(s, f - 1) and not bool(of(s, f - 1).get("short", false))


static func takes_short(s: GameSession, f: int) -> bool:
	return bool(of(s, f).get("short", false)) and bool(of(s, f).get("by", false))


static func choose(s: GameSession, f: int, on: bool) -> Dictionary:
	if not bool(of(s, f).get("short", false)):
		return s.no(words("no_short"))
	_row(s, f)["by"] = on
	return {"ok": true, "reason": ""}


# ------------------------------------------------------------------ a camp that stays

## The camp that stands on this floor, if they are near enough to use it.
static func camp_near(sim: CombatSimulator) -> Dictionary:
	var c: Dictionary = sim.bp.trodden.get("camp", {})
	return c if not c.is_empty() and sim.bp.land.metres(Explore.middle(sim), c["at"]) <= rule("reach") else {}


static func has(sim: CombatSimulator, what: String) -> bool:
	return (camp_near(sim).get("has", []) as Array).has(what)


static func things() -> Dictionary:
	return table()["things"]


static func fit_problem(s: GameSession, f: int, what: String) -> String:
	if not things().has(what) or not of(s, f).has("camp"):
		return words("no_camp")
	if (of(s, f)["camp"]["has"] as Array).has(what):
		return words("has_it")
	if s.raid != null and s.raid.bp.floor_number == f:
		return words("they_are_there")
	var row: Dictionary = things()[what]
	if s.citadel.gold < int(row["gold"]) or s.citadel.scrap < int(row["scrap"]):
		return words("too_dear", {"gold": row["gold"], "scrap": row["scrap"]})
	return ""


static func fit(s: GameSession, f: int, what: String) -> Dictionary:
	var why: String = fit_problem(s, f, what)
	if why != "":
		return s.no(why)
	s.citadel.gold -= int(things()[what]["gold"])
	s.citadel.scrap -= int(things()[what]["scrap"])
	(_row(s, f)["camp"]["has"] as Array).append(what)
	return {"ok": true, "reason": ""}


# ------------------------------------------------------------------ what you write on it

static func _plain(typed: String, most: int) -> String:
	var text: String = ""
	for c: String in typed.strip_edges().left(most):
		text += c if c.unicode_at(0) >= 32 else " "
	return text.strip_edges()


static func _known(s: GameSession, f: int) -> bool:
	return f >= 1 and f <= mini(s.highest_open_floor(), TowerGenerator.top_floor())


## An empty one takes the old one away.
static func note(s: GameSession, f: int, typed: String) -> Dictionary:
	if not _known(s, f):
		return s.no(words("not_seen"))
	var text: String = _plain(typed, int(rule("note_long")))
	if text == "":
		if of(s, f).has("note"):
			_row(s, f).erase("note")
	else:
		_row(s, f)["note"] = text
	return {"ok": true, "reason": ""}


## at in tenths of a metre.
static func pin(s: GameSession, f: int, x: int, y: int, typed: String) -> Dictionary:
	var text: String = _plain(typed, int(rule("pin_long")))
	if not of(s, f).has("way"):
		return s.no(words("not_seen"))
	if text == "":
		return s.no(words("empty"))
	var size: Array = of(s, f)["size"]
	if x < 0 or y < 0 or x > int(size[0]) * 10 or y > int(size[1]) * 10:
		return s.no(words("outside"))
	var pins: Array = _row(s, f).get_or_add("pins", [])
	if pins.size() >= int(rule("pins")):
		return s.no(words("full", {"n": int(rule("pins"))}))
	pins.append([x, y, text])
	return {"ok": true, "reason": ""}


static func unpin(s: GameSession, f: int, i: int) -> Dictionary:
	var pins: Array = of(s, f).get("pins", [])
	if i < 0 or i >= pins.size():
		return s.no(words("empty"))
	pins.remove_at(i)
	return {"ok": true, "reason": ""}


# ------------------------------------------------------------------ while they walk

## Where the middle of them went, every few steps. Asked for by Explore.
static func step(sim: CombatSimulator) -> void:
	var line: Array = sim.tour.get_or_add("line", [])
	var at: Vector2 = Explore.middle(sim)
	var n: int = line.size()
	if n >= int(rule("line_most")) * 2:
		return
	if n == 0 or Vector2(line[n - 2], line[n - 1]).distance_to(at * 10.0) >= rule("line_step") * 10.0:
		line.append(roundi(at.x * 10.0))
		line.append(roundi(at.y * 10.0))


# ------------------------------------------------------------------ out of a fight

static func after(s: GameSession, r: Dictionary) -> void:
	var sim: CombatSimulator = s.raid
	var f: int = sim.bp.floor_number
	if SideDoors.is_door(f) or sim.bp.mission != "":
		return
	_remember(s, r, f)
	if not Explore.on(sim):
		return
	var row: Dictionary = _row(s, f)
	row["way"] = (sim.tour.get("line", []) as Array).duplicate()
	row["size"] = [roundi(sim.bp.size.x), roundi(sim.bp.size.y)]
	row["day"] = s.clock.day()
	row["outcome"] = r["outcome"]
	row["who"] = []
	for u: CombatUnit in sim.units:
		if u.hero == null:
			continue
		(row["who"] as Array).append(u.hero.given_name())
		if u.dead:
			var fell: Array = row.get_or_add("fell", [])
			fell.append([roundi(u.pos.x * 10.0), roundi(u.pos.y * 10.0), u.hero.given_name()])
			if fell.size() > int(rule("fell_most")):
				fell.pop_front()
	if r["outcome"] == "wipe":
		return
	_camp_after(s, row, f)
	for d: Dictionary in sim.tour["finds"]:
		if d["kind"] == KIND and str(d["by"]) != "":
			_row(s, f - 1)["short"] = true
			_row(s, f - 1)["by"] = true
			r["shortway"] = f - 1
			s.say(words("opened", {"above": f, "below": f - 1}), "good")


static func _camp_after(s: GameSession, row: Dictionary, f: int) -> void:
	if not Camp.made(s.raid):
		if row.has("camp") and s.raid.tour.get("seen_camp", false):
			row["camp"]["day"] = s.clock.day()
		return
	var at: Vector2 = s.raid.tour["camp"]["at"]
	if row.has("camp") and ((row["camp"]["at"] as Vector2).distance_to(at) < 1.0 or not (row["camp"]["has"] as Array).is_empty()):
		if (row["camp"]["at"] as Vector2).distance_to(at) < 1.0:
			row["camp"]["day"] = s.clock.day()
		return                           # a fire somewhere else does not move what was built
	row["camp"] = {"at": at, "day": s.clock.day(), "has": []}
	s.say(words("stays", {"floor": f}))


static func _remember(s: GameSession, r: Dictionary, f: int) -> void:
	var l: Dictionary = s.trodden.get_or_add("lands", {}).get_or_add(str(Lands.of(f)["name"]), {"killed": 0, "spared": 0, "came": 0, "stage": "", "since": s.clock.day()})
	l["came"] = s.clock.day()
	for u: CombatUnit in s.raid.units:
		l["killed"] = int(l["killed"]) + int(u.team == 1 and u.dead and not u.gone)
	l["spared"] = int(l["spared"]) + int(r.get("spared", 0))
	if r.has("parley") and r["parley"]["way"] == "pay" and bool(r["parley"]["taken"]):
		l["spared"] = int(l["spared"]) + int(rule("parley"))


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	var day: int = s.clock.day()
	for key: String in s.trodden.get("floors", {}):
		_plunder(s, int(key), s.trodden["floors"][key], day)
	if day % int(rule("week")) != 0:
		return
	for name: String in s.trodden.get("lands", {}):
		_week(s, name, s.trodden["lands"][name], day)


## Nobody has been at the fire for long. Whoever lives there takes something, and in the end the place itself.
static func _plunder(s: GameSession, f: int, row: Dictionary, day: int) -> void:
	if not row.has("camp"):
		return
	var c: Dictionary = row["camp"]
	var wait: int = int(rule("fence_days" if (c["has"] as Array).has("fence") else "days"))
	if day - int(c["day"]) < wait or stage(s, f) == "trusted":
		return
	c["day"] = day
	if (c["has"] as Array).is_empty():
		row.erase("camp")
		s.say(words("gone", {"floor": f}))
		return
	var what: String = (c["has"] as Array).pop_back()
	s.say(words("taken", {"floor": f, "what": things()[what]["name"]}), "bad")


## What the land has become after this week, one step at a time: nothing turns from hunted to friendly overnight.
static func heading(l: Dictionary, day: int) -> String:
	if day - int(l["came"]) >= int(rule("alone")):
		return "grown"
	if int(l["spared"]) >= int(rule("spared")) and int(l["spared"]) * int(rule("weighs")) >= int(l["killed"]):
		return "trusted"
	if int(l["killed"]) >= int(rule("killed")):
		return "emptied"
	return ""


static func _week(s: GameSession, name: String, l: Dictionary, day: int) -> void:
	var to: String = heading(l, day)
	var was: String = l["stage"]
	if to != was:
		l["stage"] = to if was == "" or to == "" else ""
		l["since"] = day
		s.say(words("back", {"land": name}) if l["stage"] == "" else str(table()["stages"][l["stage"]]["news"]).format({"land": name}))
	for k: String in ["killed", "spared"]:       # what was done is half forgotten in a week
		l[k] = int(l[k]) / 2


# ------------------------------------------------------------------ to be read at the door

## [[text, how: "" | "bad" | "good"]]
static func lines(s: GameSession, f: int, mission: String = "") -> Array:
	var out: Array = []
	if mission != "" or SideDoors.is_door(f) or not s.maps:
		return out
	if stage(s, f) != "" and f <= s.floors_cleared:
		var row: Dictionary = table()["stages"][stage(s, f)]
		out.append([row["line"], row["how"]])
	if barred(s, f):
		out.append([words("barred", {"below": f - 1}), ""])
	if of(s, f).has("camp"):
		out.append([words("camp"), "good"])
	return out
