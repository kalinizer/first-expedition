class_name BossMoves extends RefCounted
## How the lord of Floor 10 fights: blows that come in a chain and not evenly, a leap, ground that breaks a moment after the hammer, and being
## open when it is over. The numbers are in his row in data/floors_1_20.json, where they come from is in docs/research/fight_vault.md.
## Any other boss gets this by having the same words in its row.

const REACH: float = 4.2                 # metres: if nobody is as near as this he does not finish the chain


## Three blows instead of one. False if he has no chain.
static func chain(sim: CombatSimulator, u: CombatUnit, near: CombatUnit, foes: Array[CombatUnit]) -> bool:
	if not MonsterFactory.row(u.kind).has("chain"):
		return false
	_blow(sim, u, near, foes, 0)
	return true


static func _blow(sim: CombatSimulator, u: CombatUnit, near: CombatUnit, foes: Array[CombatUnit], i: int) -> void:
	var b: Dictionary = MonsterFactory.row(u.kind)["chain"]["blows"][i]
	sim._face(u, near.pos)
	sim._telegraph({"uid": u.uid, "shape": "circle", "at": near.pos, "radius": b["radius"], "left": b["windup"], "total": b["windup"],
		"power": float(b["power"]) * sim.part_factor("slam"), "blow": true, "swing": b["swing"], "chain": i}, foes)
	u.set_state("weapon_swing", true)


## Up, over, and down on somebody who thought they were far enough away.
static func leap(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	var l: Dictionary = MonsterFactory.row(u.kind).get("leap", {})
	if l.is_empty() or float(u.special_cd.get("leap", 0.0)) > 0.0:
		return false
	var far: Array[CombatUnit] = foes.filter(func(h: CombatUnit) -> bool: return h.pos.distance_to(u.pos) > 3.5 and h.pos.distance_to(u.pos) < float(l["far"]))
	if far.is_empty():
		return false
	var prey: CombatUnit = far[sim.rng.range_i(0, far.size() - 1)]
	u.special_cd["leap"] = float(l["cooldown"]) * (0.75 if u.enraged else 1.0)
	sim._face(u, prey.pos)
	sim._telegraph({"uid": u.uid, "shape": "circle", "at": prey.pos, "radius": l["radius"], "left": l["windup"], "total": l["windup"],
		"power": float(l["power"]) * sim.part_factor("slam"), "blow": true, "leap": float(l["air"]), "from": u.pos}, foes)
	u.set_state("weapon_swing", true)
	return true


## One of his blows is down: the next one, or he has to get his breath and the hammer back.
static func came_down(sim: CombatSimulator, u: CombatUnit, t: Dictionary) -> void:
	var row: Dictionary = MonsterFactory.row(u.kind)
	if t.has("leap"):
		var was: Vector2 = u.pos
		u.pos = (t["at"] as Vector2).clamp(Vector2(1, 1), sim.bp.size - Vector2(1, 1))
		sim._keep_inside(u, was)
		u.last_pos = u.pos               # he came through the air: the picture has him there already
		_spent(sim, u, float(row["leap"]["open"]))
		return
	if not t.has("chain") or not u.active() or BossWays.kneels(sim, u):
		return
	var blows: Array = row["chain"]["blows"]
	var i: int = int(t["chain"]) + 1
	var foes: Array[CombatUnit] = sim.in_it(0).filter(func(h: CombatUnit) -> bool: return not h.hidden)
	var near: CombatUnit = null if foes.is_empty() else sim._nearest(u.pos, foes)
	if i < blows.size() and near != null and near.pos.distance_to(u.pos) - near.radius <= REACH:
		_blow(sim, u, near, foes, i)
		return
	if i >= blows.size():
		_breaks(sim, u, t["at"], foes)
	_spent(sim, u, float(row["chain"]["open"]))


## The ground gives way after the blow and not with it, straight on from where it fell. It comes whether he still stands or not.
static func _breaks(sim: CombatSimulator, u: CombatUnit, at: Vector2, foes: Array[CombatUnit]) -> void:
	var g: Dictionary = MonsterFactory.row(u.kind)["chain"].get("ground", {})
	if g.is_empty():
		return
	sim._telegraph({"uid": u.uid, "shape": "line", "at": at, "dir": u.facing, "length": g["length"], "width": g["width"], "left": g["windup"], "total": g["windup"],
		"power": float(g["power"]) * sim.part_factor("slam"), "ground": true, "after": true, "stays": true}, foes)


## Open: he cannot strike, and whoever comes close hits harder, see Mishaps.
static func _spent(sim: CombatSimulator, u: CombatUnit, seconds: float) -> void:
	if not u.active():
		return
	u.cooldown = maxf(u.cooldown, seconds)
	u.special_cd["open"] = seconds
	sim.events.append({"t": "boss_spent", "uid": u.uid, "left": seconds})
