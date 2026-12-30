class_name Lands extends RefCounted
## What each land of the Tower does to a fight, beyond its enemies. The numbers are in data/floors_1_20.json, "lands".
## The drowned streets: water that is heavier the more iron you wear, and a bell that gets the drowned up again.
## The nest: eggs that hatch when they are left alone, and spit that stays on the ground. The cold lands have a file of their own, Winter.

const RISEN: String = "risen"


static func table() -> Dictionary:
	return Tables.table("floors_1_20")["rules"]


## The land a floor lies in: {name, floors}.
static func of(floor_num: int) -> Dictionary:
	var all: Array = Tables.table("floors_1_20")["lands"]
	for l: Dictionary in all:
		if floor_num >= int(l["floors"][0]) and floor_num <= int(l["floors"][1]):
			return l
	return all[0]


static func on_dry_ground(bp: FloorBlueprint, p: Vector2) -> bool:
	return bp.dry.any(func(d: Vector3) -> bool: return p.distance_to(Vector2(d.x, d.y)) < d.z)


## How fast somebody still is in the water. 1.0 on dry ground, and for whoever lives in it.
static func wading(sim: CombatSimulator, u: CombatUnit) -> float:
	if sim.bp.water <= 0.0 or u.boss or on_dry_ground(sim.bp, u.pos) or (u.team == 1 and bool(MonsterFactory.row(u.kind).get("swims", false))):
		return 1.0
	var w: Dictionary = table()["water"]
	return maxf(float(w["least"]), 1.0 - sim.bp.water * (float(w["plain"]) + float(w["iron"]) * u.armor))


static func tick(sim: CombatSimulator, dt: float) -> void:
	Winter.tick(sim, dt)
	for z: Dictionary in sim.bp.hazards.duplicate():
		if z.has("left"):
			z["left"] = float(z["left"]) - dt
			if float(z["left"]) <= 0.0:
				sim.bp.hazards.erase(z)
	for u: CombatUnit in sim.living(1):
		if float(u.special_cd.get("hatch", 1.0)) <= 0.0:
			_hatch(sim, u)


static func spawned(sim: CombatSimulator, u: CombatUnit) -> void:
	var row: Dictionary = MonsterFactory.row(u.kind)
	if row.has("hatches"):
		u.special_cd["hatch"] = float(row["hatches"]["after"]) + u.uid % 4 * float(row["hatches"]["apart"])
	if row.has("bell"):
		u.special_cd["bell"] = float(row["bell"]["first"])
	Winter.spawned(sim, u)


static func _hatch(sim: CombatSimulator, egg: CombatUnit) -> void:
	var into: String = MonsterFactory.row(egg.kind)["hatches"]["into"]
	egg.dead = true
	egg.gone = true
	egg.set_state("death", true)
	var young: CombatUnit = sim._spawn(into, egg.pos)
	young.band = egg.band
	sim.events.append({"t": "hatch", "uid": young.uid, "at": egg.pos})
	sim._warn("hatch")


## The bell. Whoever drowned here and has been put down once gets up again, the nearest first. Kill the ringer and they stay down.
static func rings(sim: CombatSimulator, u: CombatUnit) -> bool:
	var row: Dictionary = MonsterFactory.row(u.kind).get("bell", {})
	if row.is_empty() or float(u.special_cd.get("bell", 0.0)) > 0.0:
		return false
	var best: CombatUnit = null
	for m: CombatUnit in sim.units:
		if m.team == 1 and m.dead and not m.gone and not m.special_cd.has(RISEN) and bool(MonsterFactory.row(m.kind).get("drowned", false)) \
				and (best == null or m.pos.distance_to(u.pos) < best.pos.distance_to(u.pos)):
			best = m
	if best == null:
		return false
	u.special_cd["bell"] = float(row["every"])
	u.cooldown = 1.2
	u.set_state("block", true)
	best.dead = false
	best.hp = best.max_hp * float(row["share"])
	best.bleed = 0.0
	best.special_cd[RISEN] = 0.0
	best.stagger = 1.0
	best.set_state("hit", true)
	sim.events.append({"t": "bell", "uid": u.uid, "from": best.uid})
	sim._warn("bell")
	return true


## Spit that stays where it lands. t: the telegraph that has just come down.
static func leaves(sim: CombatSimulator, t: Dictionary) -> void:
	if not t.has("leaves"):
		return
	var pool: Dictionary = t["leaves"]
	if t["shape"] == "line":
		var n: int = int(pool.get("count", 3))
		for i: int in n:
			_pool(sim, (t["at"] as Vector2) + (t["dir"] as Vector2) * float(t["length"]) * (i + 1.0) / n, pool)
	else:
		_pool(sim, t["at"], pool)


static func _pool(sim: CombatSimulator, at: Vector2, pool: Dictionary) -> void:
	if at.x < 0.0 or at.y < 0.0 or at.x > sim.bp.size.x or at.y > sim.bp.size.y:
		return
	if pool.get("kind", "") == "ice":
		Winter.freeze(sim, at, float(pool["radius"]))
		return
	var mine: Array[Dictionary] = sim.bp.hazards.filter(func(z: Dictionary) -> bool: return z.has("left"))
	if mine.size() >= int(table()["pools"]["most"]):
		sim.bp.hazards.erase(mine[0])
	sim.bp.hazards.append({"kind": "poison", "pos": at, "radius": float(pool["radius"]), "left": float(pool["lasts"])})


## What a save has to know: the floor itself is made anew from the seed.
static func pools(sim: CombatSimulator) -> Array:
	return sim.bp.hazards.filter(func(z: Dictionary) -> bool: return z.has("left")).duplicate(true)
