class_name OtherStair extends RefCounted
## A second squad that really fights, at the same time as the first and out of its sight: CombatSimulator.front is a whole fight of its own.
## A part of the floor's last wave goes there instead, with the one before it as company. Held, that part never comes. Lost, whoever is left of
## it stands behind the first squad. Whoever clears their own ground first has saved the others. Numbers and words in data/other_stair.json.

const FAR: int = 1000                  # their uids, once both fights are settled as one


static func table() -> Dictionary:
	return Tables.table("other_stair")


static func open(bp: FloorBlueprint) -> bool:
	return bp != null and bp.floor_number >= int(table()["from_floor"]) and not SideDoors.is_door(bp.floor_number) and bp.mission == "" \
		and (table()["modes"] as Array).has(bp.mission_mode) and bp.enemy_squad_definitions.size() >= int(table()["waves"])


## What the page says about sending so few, or "".
static func thin(count: int) -> String:
	return "" if count >= int(table()["few"]) else str(table()["text"]["alone" if count == 1 else "thin"]).format({"count": count})


## Their ground: the same floor without its walls and traps. Takes a part of the last wave off the first squad's floor.
static func _ground(bp: FloorBlueprint, own: FloorBlueprint) -> void:
	var all: Array[Dictionary] = own.enemy_squad_definitions
	var first: Dictionary = all[all.size() - 2].duplicate(true)
	var last: Dictionary = all[all.size() - 1].duplicate(true)
	first.merge({"at_x": 0.0, "at_t": 0.0, "after_clear": false, "ambush": false}, true)
	last.merge({"at_x": 0.0, "at_t": 0.0, "after_clear": true, "ambush": false}, true)
	all.assign([first, last])
	own.walls.clear()
	own.room_nav_graph = {}
	own.hazards.clear()
	own.barricades.clear()
	own.trace.clear()
	own.ward = {}
	own.mission_mode = "Annihilation"
	var rest: Array = bp.enemy_squad_definitions[-1]["units"]
	bp.enemy_squad_definitions[-1]["units"] = rest.slice(0, ceili(rest.size() * float(table()["left"])))


static func begin(s: GameSession, squad: Array[HeroData], own: FloorBlueprint) -> void:
	var sim: CombatSimulator = s.raid
	_ground(sim.bp, own)
	var f: CombatSimulator = CombatSimulator.new()
	f.minds = DeterministicStream.new(sim.minds.next_u64())
	f.setup(own, squad, squad[0].hero_id, s.bonds, s.difficulty, DeterministicStream.new(sim.minds.next_u64()), sim.grief, {}, "", Winter.fed(s, squad, own.floor_number))
	f.mind["lessons"] = s.memorial.lessons()
	f.slighted = HighStars.slighted(squad, squad[0].hero_id)
	sim.front = f


static func _say(sim: CombatSimulator, key: String, words: Dictionary = {}) -> void:
	var by: Array[CombatUnit] = sim.living(0)
	if not by.is_empty():
		sim.events.append({"t": "callout", "kind": "stair", "uid": by[0].uid, "text": str(table()["text"][key]).format(words)})


## One step of theirs for every step of the first squad's.
static func tick(sim: CombatSimulator) -> void:
	var f: CombatSimulator = sim.front
	if f == null or f.outcome != "" or f.time > sim.time:      # slow motion is slow there as well
		return
	var before: int = f.drops.size()
	f.tick()
	for d: Dictionary in f.drops.slice(before):
		var who: Array[CombatUnit] = f.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == d["hero"])
		_say(sim, "down", {"name": who[0].label if not who.is_empty() else "Somebody"})
	var ours: int = f.units.filter(func(u: CombatUnit) -> bool: return u.hero != null).size()
	if f.outcome == "" and f.living(0).size() < ours * float(table()["stand"]):
		f.outcome = "evacuated"
	if f.outcome == "clear":
		_say(sim, "held")
		sim.timeline.append({"at": sim.time, "kind": "stair_held"})
	elif f.outcome != "":
		_lost(sim, f)


## Whoever still stands there comes in at the first squad's back, hurt as they are, and what had not come yet comes in its turn.
static func _lost(sim: CombatSimulator, f: CombatSimulator) -> void:
	_say(sim, "fell")
	sim.timeline.append({"at": sim.time, "kind": "stair_fell"})
	var i: int = 0
	for m: CombatUnit in f.living(1):
		var n: CombatUnit = sim._spawn(m.kind, Vector2(1.2 + 0.7 * (i / 6), clampf(sim.bp.size.y / 2.0 + (i % 6 - 2.5) * 1.3, 0.9, sim.bp.size.y - 0.9)), m.elite)
		n.hp = n.max_hp * m.ratio()
		n.band = sim.next_wave
		i += 1
	if f.next_wave < f.bp.enemy_squad_definitions.size():
		sim.bp.enemy_squad_definitions.append(f.bp.enemy_squad_definitions[-1].duplicate(true))


static func standing(sim: CombatSimulator) -> int:
	return sim.front.living(0).size() if sim.front != null else 0


static func held(sim: CombatSimulator) -> bool:
	return sim.front != null and sim.front.outcome in ["", "clear"] and sim.outcome == "clear"


## After a save. bp and own are the floor as the seed makes it, both still whole.
static func restore(sim: CombatSimulator, d: Dictionary, own: FloorBlueprint, heroes: Dictionary, bonds: SocialBondManager, diff: String) -> void:
	_ground(sim.bp, own)
	sim.front = CombatSimulator.from_dict(d, own, heroes, bonds, diff)
	var f: CombatSimulator = sim.front
	if f.outcome in ["evacuated", "wipe"] and f.next_wave < own.enemy_squad_definitions.size():
		sim.bp.enemy_squad_definitions.append(own.enemy_squad_definitions[-1].duplicate(true))


## Both fights are over: from here on they are settled as one.
static func join(sim: CombatSimulator) -> void:
	var f: CombatSimulator = sim.front
	if f == null:
		return
	for u: CombatUnit in f.units:
		if u.hero != null:
			u.uid += FAR
			sim.units.append(u)
	for d: Dictionary in f.drops:
		d["taken"] = f.outcome in ["", "clear"] and sim.outcome == "clear"
		sim.drops.append(d)
	sim.timeline.append_array(f.timeline)
	sim.timeline.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
