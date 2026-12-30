class_name Nemesis extends RefCounted
## The elite that killed one of yours and got away with it. It keeps the weapon, and waits two floors higher until somebody takes it back.
## GameSession.nemesis: {kind, elite, name, floor, weapon, of, of_id, day}. {} for none. One at a time: the first is not forgotten for a second.

const HIGHER: int = 2
const HP: float = 1.2                    # it has been eating well


## After a fight, while the raid still stands. Returns the line to say, or "".
static func after(s: GameSession, r: Dictionary) -> String:
	if not s.nemesis.is_empty():
		var m: CombatUnit = s.raid.unit(int(s.raid.hunter.get("uid", -1)))
		if m == null or not m.dead or s.raid.outcome == "wipe":
			return ""
		var w: Dictionary = (s.nemesis["weapon"] as Dictionary).duplicate(true)
		s.memorial.recovered.append(w)
		r["relics"].append(w)
		r["avenged"] = {"name": s.nemesis["name"], "of": s.nemesis["of"], "weapon": w["name"]}
		var line: String = "%s is dead, and %s's %s is coming home." % [str(s.nemesis["name"]), s.nemesis["of"], w["name"]]
		for id: String in r["survivors"]:
			s.hero(id).add_composure(3.0)
		s.nemesis = {}
		return line
	for e: Dictionary in s.raid.timeline:
		if e["kind"] != "death" or int(e.get("by", -1)) < 0:
			continue
		var by: CombatUnit = s.raid.unit(int(e["by"]))
		var h: HeroData = _dead(s, e["hero"])
		if by == null or h == null or by.elite == "" or by.boss or by.dead or s.raid.outcome == "clear" or _carried(s, h.hero_id):
			continue
		var up: int = place(s.raid.bp.floor_number + HIGHER)
		if not (Tables.table("floors_1_20")["floors"] as Dictionary).has(str(up)):
			continue
		var weapon: Dictionary = MemorialArchive.relic_of(h, s.world_of(h).world_name)
		s.nemesis = {"kind": by.kind, "elite": by.elite, "name": by.label, "floor": up, "weapon": weapon, "of": h.given_name(), "of_id": h.hero_id, "day": s.clock.day()}
		return "%s walked away with %s's %s. It went up. Floor %d, says the client." % [by.label, h.given_name(), weapon["name"], up]
	return ""


static func _dead(s: GameSession, id: String) -> HeroData:
	for u: CombatUnit in s.raid.units:
		if u.hero != null and u.hero.hero_id == id:
			return u.hero
	return null


## Whether somebody picked the weapon up and got it home.
static func _carried(s: GameSession, id: String) -> bool:
	return s.raid.outcome != "wipe" and s.raid.drops.any(func(d: Dictionary) -> bool: return d["hero"] == id and d["taken"])


## Where it can wait: a chieftain's floor has nobody else on it who would let it in, so there it goes one higher.
static func place(floor_num: int) -> int:
	var row: Dictionary = (Tables.table("floors_1_20")["floors"] as Dictionary).get(str(floor_num), {})
	return floor_num + 1 if row.get("mode", "") == "Boss" else floor_num


## Before a fight: it comes with the second of them.
static func wait_for(s: GameSession, mission: String) -> void:
	if not s.nemesis.is_empty() and mission == "" and place(int(s.nemesis["floor"])) == s.raid.bp.floor_number:
		s.raid.hunter = {"kind": s.nemesis["kind"], "elite": s.nemesis["elite"], "name": s.nemesis["name"], "of": s.nemesis["of"], "weapon": s.nemesis["weapon"]["name"], "uid": -1}


## What the floor's page says, or "".
static func line(s: GameSession, floor_num: int) -> String:
	if s.nemesis.is_empty() or place(int(s.nemesis["floor"])) != floor_num:
		return ""
	return "%s waits here with %s's %s." % [s.nemesis["name"], s.nemesis["of"], s.nemesis["weapon"]["name"]]


static func enter(sim: CombatSimulator, at: Vector2) -> void:
	var m: CombatUnit = sim._spawn(sim.hunter["kind"], (at + Vector2(1.2, 0.6)).clamp(Vector2(1, 1), sim.bp.size - Vector2(1, 1)), sim.hunter["elite"])
	m.max_hp *= HP
	m.hp = m.max_hp
	sim.hunter["uid"] = m.uid
	sim.events.append({"t": "nemesis", "uid": m.uid, "of": sim.hunter["of"], "weapon": sim.hunter["weapon"]})
	sim.timeline.append({"at": sim.time, "kind": "nemesis", "name": m.label, "of": sim.hunter["of"], "what": sim.hunter["weapon"]})
