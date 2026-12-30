class_name Depths extends RefCounted
## What is different in the Sunken Ruin: deep water, those who get up again in it, and what is spat on the ground and stays
## there. CombatSimulator asks. Water lies in the blueprint. A spill is a row of bp.hazards with a "left" that runs out, so
## people walk round it like any other fire; only the spills are kept when a fight is saved.

const DEEP: float = 0.80                 # how fast anybody wades who was not born in it
const WEIGHT: float = 3.0                # how many times over armour's weight counts in water
const SLOWEST: float = 0.45
const GETS_UP: String = "Gets up again"
const MOST_SPILLS: int = 9


## Whether this kind belongs to the Ruin and not to the Frontier.
static func lives_there(kind: String) -> bool:
	return bool(MonsterFactory.row(kind).get("swims", false))


static func in_water(sim: CombatSimulator, p: Vector2) -> bool:
	return sim.bp.water.any(func(w: Vector3) -> bool: return p.distance_to(Vector2(w.x, w.y)) < w.z)


## What water makes of somebody's step. 1.0 on dry ground, and for whatever lives in it.
static func pace(sim: CombatSimulator, u: CombatUnit) -> float:
	if sim.bp.water.is_empty() or not in_water(sim, u.pos):
		return 1.0
	if u.team == 0:
		return 1.0 if sim.bought.has("basic_riding") else maxf(SLOWEST, DEEP - WEIGHT * u.hero.armour_drag())
	return 1.0 if u.boss or bool(MonsterFactory.row(u.kind).get("swims", false)) else DEEP


## The dead of this place get up once if it is water they fall into. Until they stand they can be put down for good.
static func rises(sim: CombatSimulator, t: CombatUnit) -> bool:
	var row: Dictionary = MonsterFactory.row(t.kind).get("rises", {})
	if row.is_empty() or t.special_cd.has("risen") or not in_water(sim, t.pos):
		return false
	t.special_cd["risen"] = 0.0
	t.hp = t.max_hp * float(row["hp"])
	t.bleed = 0.0
	t.windup = -1.0
	t.stagger = float(row["down"])
	t.tag = GETS_UP
	t.tag_left = float(row["down"])
	for g: Dictionary in sim.telegraphs.duplicate():
		if g["uid"] == t.uid:
			sim.telegraphs.erase(g)
	sim.events.append({"t": "rises", "uid": t.uid, "at": t.pos})
	return true


## Venom or worse where a marked blow came down. spill: [kind, radius, seconds].
static func spill(sim: CombatSimulator, t: Dictionary) -> void:
	if not t.has("spill"):
		return
	var s: Array = t["spill"]
	var spots: Array[Vector2] = [t["at"]]
	if t["shape"] == "line":
		spots.clear()
		var along: float = 2.4
		while along < float(t["length"]):
			spots.append((t["at"] as Vector2) + (t["dir"] as Vector2) * along)
			along += float(s[1]) * 2.3
	for p: Vector2 in spots:
		if Rect2(Vector2.ZERO, sim.bp.size).has_point(p):
			sim.bp.hazards.append({"kind": s[0], "pos": p, "radius": float(s[1]), "left": float(s[2]), "all": false})
	while spills(sim).size() > MOST_SPILLS:
		sim.bp.hazards.erase(spills(sim)[0])


static func spills(sim: CombatSimulator) -> Array[Dictionary]:
	return sim.bp.hazards.filter(func(z: Dictionary) -> bool: return z.has("left"))


static func tick(sim: CombatSimulator, dt: float) -> void:
	for z: Dictionary in spills(sim):
		z["left"] = float(z["left"]) - dt
		if float(z["left"]) <= 0.0:
			sim.bp.hazards.erase(z)


## Whether anybody here, or still to come, spits.
static func venomous(sim: CombatSimulator) -> bool:
	var kinds: Array = sim.living(1).map(func(m: CombatUnit) -> String: return m.kind)
	for w: Dictionary in sim.bp.enemy_squad_definitions.slice(sim.next_wave):
		kinds.append_array((w["units"] as Array).map(func(m: Dictionary) -> String: return m["kind"]))
	return kinds.any(func(k: String) -> bool: return bool(MonsterFactory.row(k).get("venom", false)))


## The dead do not give up and do not run.
static func cold(m: CombatUnit) -> bool:
	return bool(MonsterFactory.row(m.kind).get("cold", false))
