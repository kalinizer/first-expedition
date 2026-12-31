class_name Heights extends RefCounted
## High and low ground in a fight. The land has it from the start (Country.rise, grown by Wilds.raise); this is what it is good for: a
## blow or an arrow from above does more, one from below less, a slope is slower going up, and whoever shoots looks for a rise close by
## between two shots. The same for both sides. Numbers in data/floor_maps.json, "heights".
##
## A fight that began before there were heights goes on without them, and is watched again without them: sim.tour["heights"].

const CLIMBS: String = "Takes the high ground"


static func table() -> Dictionary:
	return Tables.table("floor_maps")["heights"]


static func on(sim: CombatSimulator) -> bool:
	return sim.tour.has("heights") and sim.bp.land != null


## How much more one of them hits the other for: 0.1 is a tenth more, below zero is less.
static func edge(sim: CombatSimulator, by: Vector2, to: Vector2) -> float:
	if not on(sim):
		return 0.0
	var t: Dictionary = table()
	var over: float = sim.bp.land.rise(by) - sim.bp.land.rise(to)
	if absf(over) < float(t["counts_from"]):
		return 0.0
	return clampf(over / float(t["full_at"]), -1.0, 1.0) * float(t["edge"])


## What a slope leaves of a step this way. Down is as good as level.
static func pace(sim: CombatSimulator, from: Vector2, way: Vector2) -> float:
	if not on(sim) or way == Vector2.ZERO:
		return 1.0
	var steep: float = sim.bp.land.rise(from + way.normalized() * 0.5) - sim.bp.land.rise(from)
	return 1.0 - clampf(steep * 2.0, 0.0, 1.0) * float(table()["uphill"])


## Between two shots, to a rise near by from which they still have their shot. True while they are on their way.
static func climb(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if not on(sim) or u.style == "melee" or u.boss:
		return false
	if float(u.special_cd.get("climbing", 0.0)) > 0.0:
		u.tag = CLIMBS
		u.tag_left = 0.3
		return sim._back_off(u, t, dt, false)
	var r: Dictionary = table()
	if u.order_left > 0.0 or u.cooldown < u.interval * 0.35 or float(u.special_cd.get("climbed", 0.0)) > 0.0 or float(u.special_cd.get("backing", 0.0)) > 0.0:
		return false
	u.special_cd["climbed"] = float(r["thinks"])
	var to: Vector2 = better(sim, u, t, foes)
	if to == Vector2.INF:
		return false
	u.dodge_plan = to
	u.special_cd["climbing"] = 2.4
	u.special_cd["backing"] = 2.4
	u.special_cd["climbed"] = float(r["again"])
	return sim._back_off(u, t, dt, false)


## The best rise within a few steps, or INF: clearly higher, in sight and reach of who they shoot at, and away from every blade.
static func better(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, foes: Array[CombatUnit]) -> Vector2:
	var r: Dictionary = table()
	var l: Country = sim.bp.land
	var here: float = l.rise(u.pos)
	var best: float = here + float(r["worth_it"])
	var out: Vector2 = Vector2.INF
	for far: float in [2.0, 3.5, 5.0]:
		for i: int in 12:
			var p: Vector2 = u.pos + Vector2.from_angle(TAU * i / 12.0) * far
			var h: float = l.rise(p) - far * 0.05
			if h <= best or l.at(p) != Country.OPEN or p.distance_to(t.pos) - t.radius > u.reach * 0.95 or not l.passes(u.pos, p) or not sim.bp.sees(p, t.pos):
				continue
			if foes.any(func(m: CombatUnit) -> bool: return m.style == "melee" and m.pos.distance_to(p) < float(r["blade"])) \
					or not sim.burning(p).is_empty() or sim.in_it(u.team).any(func(a: CombatUnit) -> bool: return a != u and a.pos.distance_to(p) < 0.9):
				continue
			best = h
			out = p
	return out
