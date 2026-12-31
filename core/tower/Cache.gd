class_name Cache extends RefCounted
## What a squad leaves on a floor for whoever comes next, with their name on it. In open country, when nobody is near, the Master can have
## them leave supplies or scratch a warning into a wall. The next squad on that floor finds it where it was left. What lies there for days may
## be found by the others first. One thing a floor. Numbers and words: data/mechanics.json, "cache".
## GameSession.caches: floor -> {kind, at, by, day, robbed}. In a fight sim.tour["leave"] is what was left just now, ["fed"] the band that ate the supplies.

const SUPPLIES: String = "supplies"
const WARNING: String = "warning"


static func table() -> Dictionary:
	return Tables.table("mechanics")["cache"]


static func problem(sim: CombatSimulator) -> String:
	if not bool(table()["on"]) or not Explore.on(sim):
		return "There is nowhere to leave anything here"
	if sim.outcome != "" or sim.ctl.evac_called:
		return "Too late for that"
	if sim.tour.has("leave") or bool(sim.tour.get("laid", false)):
		return "Something of ours lies here already"
	return "" if sim.in_it(1).is_empty() and sim.quiet >= float(table()["rest"]) else "Not with them so near"


static func order(sim: CombatSimulator, kind: String) -> Dictionary:
	if not (table()["kinds"] as Dictionary).has(kind):
		return {"ok": false, "reason": "Nobody knows what that is"}
	if problem(sim) != "":
		return {"ok": false, "reason": problem(sim)}
	Rewatch.note(sim, "leave", [kind])
	var who: CombatUnit = sim.in_it(0)[0]
	for u: CombatUnit in sim.in_it(0):
		if u.leader:
			who = u
	sim.tour["leave"] = {"kind": kind, "at": who.pos, "by": who.label}
	sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": str(table()["kinds"][kind]["left"]).format({"who": who.label})})
	sim.events.append({"t": "find", "kind": "cache", "at": who.pos, "uid": who.uid})
	sim.timeline.append({"at": sim.time, "kind": "leaves", "hero": who.hero.hero_id, "name": who.label, "what": table()["kinds"][kind]["name"]})
	return {"ok": true, "reason": ""}


## A squad that comes to a floor where something was left. It lies where it lay, unless the ground is not the same any more.
static func wait_for(s: GameSession, mission: String) -> void:
	if not Explore.on(s.raid) or mission != "" or not s.caches.has(s.raid.bp.floor_number):
		return
	var c: Dictionary = s.caches[s.raid.bp.floor_number]
	if s.raid.bp.land.at(c["at"]) != Country.OPEN or s.raid.bp.land.part_of(c["at"]) < 0:
		return
	s.raid.tour["laid"] = true
	var kind: String = "robbed" if c["robbed"] else c["kind"]
	if c["robbed"]:                      # whoever stands first in the list had a good breakfast
		var bands: Array = s.raid.bp.enemy_squad_definitions.filter(func(w: Dictionary) -> bool: return not w["goal"])
		s.raid.tour["fed"] = int(bands[0]["no"]) if not bands.is_empty() else -1
	s.raid.tour["finds"].append({"kind": kind, "room": s.raid.bp.room_of(c["at"]), "at": c["at"], "left": float(table()["kinds"][kind]["takes"]), "by": "", "from": c["by"]})


## What the band is worth that found the supplies first.
static func fed(sim: CombatSimulator, w: Dictionary) -> float:
	return float(table()["fed"]) if int(sim.tour.get("fed", -1)) == int(w.get("no", -2)) and sim.tour.has("fed") else 1.0


static func bring_home(s: GameSession) -> void:
	if not Explore.on(s.raid):
		return
	var f: int = s.raid.bp.floor_number
	if (s.raid.tour["finds"] as Array).any(func(o: Dictionary) -> bool: return (table()["kinds"] as Dictionary).has(o["kind"]) and o["by"] != ""):
		s.caches.erase(f)
	if s.raid.tour.has("leave") and s.raid.outcome != "wipe":
		s.caches[f] = {"kind": s.raid.tour["leave"]["kind"], "at": s.raid.tour["leave"]["at"], "by": s.raid.tour["leave"]["by"], "day": s.clock.day(), "robbed": false}


static func dawn(s: GameSession) -> void:
	for f: int in s.caches:
		var c: Dictionary = s.caches[f]
		if c["kind"] == SUPPLIES and not c["robbed"] and s.clock.day() - int(c["day"]) > int(table()["safe"]) \
				and DeterministicStream.derive(s.root, "CACHE", s.clock.day() * 64 + f).chance(float(table()["robbed"]) * Wild.dig(s, f)):
			c["robbed"] = true


## What the floor's page says, or "".
static func line(s: GameSession, floor_num: int) -> String:
	if not s.caches.has(floor_num):
		return ""
	var c: Dictionary = s.caches[floor_num]
	return str(table()["kinds"][c["kind"]]["line"]).format({"who": c["by"], "days": s.clock.day() - int(c["day"])})
