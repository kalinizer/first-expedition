class_name SideDoors extends RefCounted
## Doors beside the stairs that stand open for one day of the week: other ground, one rule of its own, and one thing
## worth having. Everything about them is in data/doors.json.
##
## To the rest of the game a door is a floor with a high number: n * 100 + how deep it goes, see depth().
## place_of() drops the second part, and that is what memories, stories and graves keep. So somebody who saw a friend die
## in the Cistern is afraid of the Cistern, by the same rule as on Floor 4.

const FIRST: int = 100
const DAYS: int = 7
static var _doors: Dictionary = {}


static func table() -> Dictionary:
	return Tables.table("doors")


## The doors of the week, and the crack to another Master, which has no day of its own.
static func doors() -> Dictionary:
	if _doors.is_empty():
		_doors = (table()["doors"] as Dictionary).duplicate()
		_doors[RiftRaidManager.DOOR] = RiftRaidManager.table()["door"]
	return _doors


static func is_door(floor_num: int) -> bool:
	return floor_num >= FIRST


static func depth_of(floor_num: int) -> int:
	return floor_num % FIRST


static func place_of(floor_num: int) -> int:
	return floor_num - depth_of(floor_num) if is_door(floor_num) else floor_num


## "" for an ordinary floor.
static func id_of(floor_num: int) -> String:
	var all: Dictionary = doors()
	for id: String in all:
		if is_door(floor_num) and int(all[id]["n"]) == floor_num / FIRST:
			return id
	return ""


static func row(floor_num: int) -> Dictionary:
	return doors().get(id_of(floor_num), {})


static func number(s: GameSession, id: String) -> int:
	return int(doors()[id]["n"]) * FIRST + depth(s)


## How deep the doors go: the highest cleared floor that the best five people here are ready for. After a disaster they
## are shallower and pay less, and whoever is left can still go through one.
static func depth(s: GameSession) -> int:
	var levels: Array = s.heroes.map(func(h: HeroData) -> int: return h.level)
	levels.sort()
	var ready: float = 0.0
	for l: int in levels.slice(-GameSession.FIRST_SQUAD):
		ready += float(l) / GameSession.FIRST_SQUAD
	var out: int = int(table()["after_floor"])
	for f: int in range(out, mini(s.floors_cleared, TowerGenerator.top_floor()) + 1):
		if ready >= asks(f):
			out = f
	return out


## The level a door of this depth is for.
static func asks(floor_deep: int) -> int:
	return int((table()["level"] as Dictionary).get(str(floor_deep), Tables.table("floors_1_20")["floors"][str(floor_deep)].get("level", 1)))


## "Floor 4", or "The Cistern".
static func name_of(floor_num: int) -> String:
	return str(row(floor_num)["name"]) if id_of(floor_num) != "" else "Floor %d" % floor_num


## A sentence written for a floor, said about a door.
static func words(text: String, floor_num: int) -> String:
	if id_of(floor_num) == "":
		return text
	return text.replace("on Floor {floor}", "in " + str(row(floor_num)["where"])).replace("Floor {floor}", name_of(floor_num))


# ------------------------------------------------------------------ the week

## A door opens at dawn and shuts at the next, so its day is not the calendar's before six in the morning.
static func day(s: GameSession) -> int:
	return maxi(0, s.clock.hours - DilationClock.DAWN_HOUR) / 24 + 1


static func on_day(d: int) -> Array[String]:
	var out: Array[String] = []
	out.assign(table()["week"][posmod(d - 1, DAYS)])
	return out


## Those of the week, and the crack while it is open.
static func today(s: GameSession) -> Array[String]:
	var out: Array[String] = on_day(day(s))
	if RiftRaidManager.is_open(s):
		out.append(RiftRaidManager.DOOR)
	return out


static func unlocked(s: GameSession) -> bool:
	return s.floors_cleared >= int(table()["after_floor"])


static func used(s: GameSession, id: String) -> bool:
	return s.doors_day == day(s) and s.doors_used.has(id)


## Those a squad can still go through today.
static func open(s: GameSession) -> Array[String]:
	return today(s).filter(func(id: String) -> bool: return unlocked(s) and not used(s, id)) as Array[String]


## Why nobody can go through now, or "".
static func problem(s: GameSession, floor_num: int) -> String:
	var id: String = id_of(floor_num)
	if id == "" or not unlocked(s):
		return "There is no such door"
	if not today(s).has(id):
		return "That door is shut today"
	if used(s, id):
		return "Somebody has been through today. It opens once"
	return "" if floor_num == number(s, id) else "That door goes somewhere else by now. Look again"


static func enter(s: GameSession, floor_num: int) -> void:
	if s.doors_day != day(s):
		s.doors_used.clear()
	s.doors_day = day(s)
	s.doors_used.append(id_of(floor_num))


static func morning(s: GameSession) -> void:
	if line(s) != "":
		s.say(line(s), "plain", true)


## Which doors are open and what for, in one line. "" when none is.
static func line(s: GameSession) -> String:
	var lines: Array[String] = []
	for id: String in open(s):
		lines.append(str(table()["text"]["one"]).format({"name": doors()[id]["short"], "pays": doors()[id]["gives"]}))
	return str(table()["text"]["morning"]).format({"doors": ". ".join(lines)}) if not lines.is_empty() else ""


# ------------------------------------------------------------------ the ground

## The highest ordinary floor that has been cleared. What a door pays is a share of that, so it grows with the climb and
## stays under the next new floor.
static func _measure(deep: int) -> Dictionary:
	var floors: Dictionary = Tables.table("floors_1_20")["floors"]
	for f: int in range(mini(deep, floors.size()), 0, -1):
		if floors[str(f)]["mode"] != "Boss":
			return floors[str(f)]
	return floors["1"]


static func reward(floor_num: int) -> Dictionary:
	var r: Dictionary = row(floor_num)
	var first: Dictionary = _measure(depth_of(floor_num))["reward"]
	var out: Dictionary = {"gold": 0, "gems": 0, "stones": 0, "scrap": 0, "rations": 0, "xp": 0}
	for k: String in r["pays"]:
		out[k] = maxi(1, roundi(float(first[k]) * float(r["pays"][k])))
	for k: String in r.get("flat", {}):
		out[k] = int(r["flat"][k]) + int(depth_of(floor_num) >= int(r["deeper"]))
	return out


## A door as a row of the floors table, for TowerGenerator.
static func ground(floor_num: int) -> Dictionary:
	var t: Dictionary = table()
	var deep: int = depth_of(floor_num)
	var out: Dictionary = row(floor_num).duplicate()
	var might: Array = t["might"]
	out["might"] = float(might[clampi(deep, 1, might.size()) - 1]) * float(out["hard"])
	out["eased"] = t["eased"]
	out["level"] = asks(deep)
	out["reward"] = reward(floor_num)
	return out


# ------------------------------------------------------------------ people

## What this place is to somebody, as a part of Bearing. Winning there once ends the fear of it.
static func parts(h: HeroData, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var r: Dictionary = row(floor_num)
	if r.is_empty():
		return out
	for k: String in ["drawn", "dread"]:
		var who: Dictionary = r[k]
		if k == "dread" and h.feats.has("faced_" + id_of(floor_num)):
			continue
		if (who.get("professions", []) as Array).has(h.profession) or (who["traumas"] as Array).has(h.trauma):
			var fear: float = float(table()[k + "_fear"])
			out.append({"fear": fear, "text": "%s: %s" % [who["text"], Bearing.words({"fear": fear})]})
	return out


## Puts what was earned into the stores and returns it. share is how much of it.
static func pay(s: GameSession, bp: FloorBlueprint, share: float) -> Dictionary:
	var g: Dictionary = {}
	for k: String in bp.reward:
		if k == "xp":
			continue
		var n: int = roundi(float(bp.reward[k]) * (share if k == "gold" else 1.0))
		g[k] = n
		if s.citadel.stock.has(k):
			s.citadel.stock[k] = int(s.citadel.stock[k]) + n
		elif s.citadel.elements.has(k):
			s.citadel.elements[k] = int(s.citadel.elements[k]) + n
		else:
			s.citadel.set(k, s.citadel.get(k) + n)
	return g


## After the fight, before the squad is home. r is the report.
static func bring_home(s: GameSession, r: Dictionary, share: float) -> void:
	var floor_num: int = s.raid.bp.floor_number
	var d: Dictionary = row(floor_num)
	var won: bool = r["outcome"] == "clear"
	r["held"] = won
	r["mission_line"] = str(d["done"]).format({"share": roundi(share * 100.0)}) if won else str(d["lost"]) if r["outcome"] == "wipe" else "They came back out before it was done."
	s.say(r["mission_line"], "good" if won else "bad")
	if not won:
		return
	r["renown"] = int(table()["renown"])
	var text: Dictionary = table()["text"]
	for id: String in r["survivors"]:
		var h: HeroData = s.hero(id)
		if bool(d.get("mends", false)):
			h.equipped_weapon_durability = 100.0
		if (d["dread"]["traumas"] as Array).has(h.trauma) and not h.feats.has("faced_" + id_of(floor_num)):
			h.add_feat("faced_" + id_of(floor_num))
			h.add_composure(float(table()["faced_composure"]))
			s.say(str(text["faced"]).format({"name": h.given_name(), "where": d["where"]}), "good")
	_found(s, r, d, s._next_stream("SIDE_DOOR"))


## Sometimes a thing from somebody's life lies there. Once for each person, and a dead friend's thing goes to who mourns them.
static func _found(s: GameSession, r: Dictionary, d: Dictionary, rng: DeterministicStream) -> void:
	if (r["survivors"] as Array).is_empty() or (d["things"] as Array).is_empty() or not rng.chance(float(table()["thing_chance"])):
		return
	var rule: Dictionary = table()["thing"]
	var text: Dictionary = table()["text"]
	var finder: HeroData = s.hero(rng.pick(r["survivors"]))
	var thing: String = rng.pick(d["things"])
	var mourners: Array = s.heroes.filter(func(h: HeroData) -> bool:
		return int(s.mourning.get(h.hero_id, 0)) > 0 and str((s.grief_for.get(h.hero_id, {}) as Dictionary).get("kind", "gone")) != "gone")
	var others: Array = s.heroes.filter(func(h: HeroData) -> bool: return not h.feats.has("got_back"))
	var owner: HeroData = rng.pick(mourners) if not mourners.is_empty() else rng.pick(others) if not others.is_empty() else null
	if owner == null:
		return
	var said: Dictionary = {"finder": finder.given_name(), "owner": owner.given_name(), "thing": thing, "where": d["where"]}
	var line: String = text["found_self"] if owner == finder else text["found"]
	var memory: Dictionary = {"kind": "got_back", "day": s.clock.day(), "what": thing, "where": d["where"]}
	if not mourners.is_empty():
		var gone: Dictionary = s.grief_for[owner.hero_id]
		said["dead"] = str(gone["name"]).get_slice(" ", 0)
		line = text["found_dead"]
		memory.merge({"kind": "kept_from", "who": said["dead"], "who_id": gone["id"]}, true)
		s.mourning[owner.hero_id] = roundi(int(s.mourning[owner.hero_id]) * float(rule["mourning"]))
	else:
		owner.add_feat("got_back")
	owner.remember(memory)
	owner.add_loyalty(float(rule["loyalty"]))
	owner.add_stress(float(rule["stress"]))
	if owner != finder:
		s.bonds.spend_time(finder, owner, float(rule["hours"]))
	r["found"] = {"owner": owner.hero_id, "line": line.format(said)}
	s.say(r["found"]["line"], "good")
