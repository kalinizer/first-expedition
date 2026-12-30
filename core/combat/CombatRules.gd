class_name CombatRules extends RefCounted
## Footing, blockers, quivers, boss parts as targets, blows that follow on each other, formation changes.
## CombatSimulator asks. What has to be remembered lies on the units, so a fight can be saved at any step.
## Numbers in data/combat_rules.json, chains in data/chain_reactions.json.


static func rules(part: String) -> Dictionary:
	return Tables.table("combat_rules")[part]


# ------------------------------------------------------------------ footing

## A blow takes ground from under somebody. At nothing they are off their feet for a moment.
static func shake(sim: CombatSimulator, t: CombatUnit, amount: float) -> void:
	if not t.active() or float(t.special_cd.get("toppled", 0.0)) > 0.0:
		return
	var r: Dictionary = rules("footing")
	t.footing -= amount * (float(r["steady"]) if t.boss else 1.0)
	if t.footing > 0.0:
		return
	t.footing = 0.0
	t.shield_down = true
	t.stagger = maxf(t.stagger, float(r["stagger"]))
	t.special_cd["toppled"] = float(r["stagger"])
	t.windup = -1.0
	t.set_state("hit", true)
	t.tag = str(r["tag"])
	t.tag_left = float(r["stagger"])
	sim.events.append({"t": "topple", "uid": t.uid})


## What one of ours takes off an enemy's footing with a blow of this weight.
static func blow(u: CombatUnit, factor: float) -> float:
	var r: Dictionary = rules("footing")
	return float(r["loss"]) * factor * (float(r["crush"]) if (r["crush_by"] as Array).has(CombatSimulator.hand_kind(u)) else 1.0)


static func steady(u: CombatUnit, dt: float) -> void:
	var r: Dictionary = rules("footing")
	if u.special_cd.has("toppled"):
		if float(u.special_cd["toppled"]) > 0.0:
			return
		u.special_cd.erase("toppled")
		u.footing = float(r["again"])
	if u.stagger <= 0.0:
		u.footing = minf(float(r["max"]), u.footing + float(r["regen"]) * dt)


## How much harder a blade lands on somebody who is off their feet.
static func open_to(t: CombatUnit, style: String) -> float:
	return float(rules("footing")["melee_taken"]) if style == "melee" and float(t.special_cd.get("toppled", 0.0)) > 0.0 else 1.0


# ------------------------------------------------------------------ blockers

static func can_hold(h: CombatUnit) -> bool:
	return h.active() and not h.hidden and h.panic <= 0.0 and h.stagger <= 0.0 and h.footing > 0.0 \
		and (rules("intercept")["by"] as Array).has(CombatSimulator.hand_kind(h))


## Whether p is before this fighter, rather than past their shoulder.
static func before(h: CombatUnit, p: Vector2) -> bool:
	var to: Vector2 = p - h.pos
	return to.length() < 0.01 or absf(h.facing.angle_to(to)) <= deg_to_rad(float(rules("intercept")["angle"]))


static func rushes(u: CombatUnit) -> bool:
	return u.team == 1 and (rules("intercept")["rushers"] as Array).has(u.kind)


## The fighter this enemy cannot get past, or null.
static func holder(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit]) -> CombatUnit:
	if not rushes(u):
		return null
	var best: CombatUnit = null
	var top: float = float(rules("intercept")["radius"])
	for h: CombatUnit in foes:
		var d: float = h.pos.distance_to(u.pos)
		if d <= top and can_hold(h) and before(h, u.pos) and sim.bp.room_of(h.pos.x) == sim.bp.room_of(u.pos.x):
			top = d
			best = h
	return best


## Said once, when it happens.
static func held(sim: CombatSimulator, u: CombatUnit, h: CombatUnit) -> void:
	if u.held_by != h.uid:
		u.held_by = h.uid
		sim.events.append({"t": "intercept", "uid": u.uid, "by": h.uid})
	u.tag = str(rules("intercept")["tag"])
	u.tag_left = 0.3


## Where a leap along a line ends when somebody stands in its way: at the first who can hold it. Null when nobody does.
static func stops(sim: CombatSimulator, u: CombatUnit, t: Dictionary) -> CombatUnit:
	if not rushes(u) or t["shape"] != "line":
		return null
	var best: CombatUnit = null
	var top: float = INF
	for h: CombatUnit in sim.in_it(0):
		var along: float = (h.pos - (t["at"] as Vector2)).dot(t["dir"])
		if sim._inside(t, h.pos) and along > 0.0 and along < top and can_hold(h) and before(h, t["at"]):
			top = along
			best = h
	return best


# ------------------------------------------------------------------ quivers

static func holds(u: CombatUnit) -> int:
	return int(rules("quiver").get(CombatSimulator.hand_kind(u), 0)) if u.hero != null else 0


static func loose(sim: CombatSimulator, u: CombatUnit) -> void:
	var most: int = holds(u)
	if most == 0:
		return
	u.arrows = (most if u.arrows < 0 else mini(u.arrows, most)) - 1
	if u.arrows <= 0:
		u.special_cd["restock"] = float(rules("quiver")["restock"])
		sim.events.append({"t": "restock", "uid": u.uid})


## True while their hands are in the quiver.
static func restocking(u: CombatUnit) -> bool:
	if not u.special_cd.has("restock") or holds(u) == 0:
		return false
	if float(u.special_cd["restock"]) > 0.0:
		u.tag = str(rules("quiver")["tag"])
		u.tag_left = 0.2
		return true
	u.special_cd.erase("restock")
	u.arrows = holds(u)
	return false


## Shields that arrows stick in, until the shield is gone or somebody shoots from the side.
static func stops_arrows(u: CombatUnit, t: CombatUnit, front: bool) -> bool:
	return front and u.style == "ranged" and not t.shield_down and (rules("arrow_shield")["kinds"] as Array).has(t.kind)


# ------------------------------------------------------------------ parts of a boss

static func part(sim: CombatSimulator, id: String) -> Dictionary:
	for p: Dictionary in sim.boss_parts:
		if p["id"] == id:
			return p
	return {}


## Which part a finger that ends there means: his upper half (further from the camera) what arrows reach, his lower half
## what blades reach from the side. The other one when that is already gone, "" when it is not on him at all.
static func part_at(sim: CombatSimulator, at: Vector2) -> String:
	var boss: CombatUnit = sim.the_boss()
	if boss == null or not boss.active() or at.distance_to(boss.pos) > boss.radius + float(rules("parts")["touch"]):
		return ""
	var order: Array = ["shots", "flank"] if at.y < boss.pos.y else ["flank", "shots"]
	for hit: String in order + ["guard"]:
		for p: Dictionary in sim.boss_parts:
			if p["hit"] == hit and not p["broken"]:
				return p["id"]
	return ""


## Where somebody has to stand to reach it: at his side for a blade, within range for a bow, before him for his shield.
static func stand_for(sim: CombatSimulator, u: CombatUnit, boss: CombatUnit, p: Dictionary) -> Vector2:
	var far: float = boss.radius + u.reach * 0.8
	var way: Vector2 = (u.pos - boss.pos).normalized()
	if u.style == "melee":
		var side: Vector2 = boss.facing.orthogonal() * (1.0 if way.dot(boss.facing.orthogonal()) >= 0.0 else -1.0)
		way = boss.facing if p["hit"] == "guard" else (side - boss.facing * 0.35).normalized()
		if p["hit"] != "guard" and not Rect2(0.8, 0.8, sim.bp.size.x - 1.6, sim.bp.size.y - 1.6).has_point(boss.pos + way * far):
			way = (-side - boss.facing * 0.35).normalized()
	elif u.pos.distance_to(boss.pos) <= far:
		return u.pos
	return (boss.pos + way * far).clamp(Vector2(0.8, 0.8), sim.bp.size - Vector2(0.8, 0.8))


## Sent at a part: their place moves with him until it breaks. Null when nobody sent them.
static func aimed(sim: CombatSimulator, u: CombatUnit) -> CombatUnit:
	if u.aim_part == "":
		return null
	var boss: CombatUnit = sim.the_boss()
	var p: Dictionary = part(sim, u.aim_part)
	if boss == null or not boss.active() or p.is_empty() or p["broken"] or u.order_left <= 0.0 or u.panic > 0.0:
		u.aim_part = ""
		return null
	u.order_pos = stand_for(sim, u, boss, p)
	return boss


# ------------------------------------------------------------------ one blow after another

static func chains() -> Array:
	return Tables.table("chain_reactions")["chains"]


static func _fits(u: CombatUnit, act: String, step: Dictionary) -> bool:
	if not (step["weapons"] as Array).has(CombatSimulator.hand_kind(u)):
		return false
	if not step.has("acts") and not step.has("skills"):
		return true
	return (step.get("acts", []) as Array).has(act) or act == "" and (step.get("skills", []) as Array).any(func(s: String) -> bool: return u.hero.fused_skills.has(s))


## Leaves the opening the second of a pair needs.
static func open(u: CombatUnit, t: CombatUnit, act: String) -> void:
	for c: Dictionary in chains():
		if _fits(u, act, c["first"]):
			t.special_cd["chain_" + str(c["id"])] = float(Tables.table("chain_reactions")["window"])
			t.chain_by = u.uid


## What this blow completes, or {}. The opening is used up.
static func close(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, act: String) -> Dictionary:
	for c: Dictionary in chains():
		var key: String = "chain_" + str(c["id"])
		if float(t.special_cd.get(key, 0.0)) > 0.0 and t.chain_by != u.uid and _fits(u, act, c["then"]):
			t.special_cd[key] = 0.0
			sim.chained[c["id"]] = int(sim.chained.get(c["id"], 0)) + 1
			sim.events.append({"t": "chain", "id": c["id"], "name": c["name"], "uid": u.uid, "on": t.uid})
			sim.timeline.append({"at": sim.time, "kind": "chain", "hero": u.hero.hero_id, "name": u.label, "what": c["name"],
				"with": sim.unit(t.chain_by).label, "on": t.label})
			return c["effects"]
	return {}


## Whether somebody has opened this enemy up for exactly what u can do.
static func ready_for(u: CombatUnit, t: CombatUnit) -> bool:
	if t.chain_by < 0 or t.chain_by == u.uid:
		return false
	for c: Dictionary in chains():
		if float(t.special_cd.get("chain_" + str(c["id"]), 0.0)) > 0.0 and t.chain_by != u.uid and (c["then"]["weapons"] as Array).has(CombatSimulator.hand_kind(u)):
			return true
	return false


## Whether somebody stands ready to finish what u could begin on this enemy. People who fight together look for that.
static func partner(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> bool:
	for c: Dictionary in chains():
		if not (c["first"]["weapons"] as Array).has(CombatSimulator.hand_kind(u)):
			continue
		for a: CombatUnit in sim.in_it(0):
			if a != u and a.panic <= 0.0 and a.stagger <= 0.0 and not sim._estranged(u, a) and (c["then"]["weapons"] as Array).has(CombatSimulator.hand_kind(a)) \
					and a.pos.distance_to(t.pos) - t.radius < (a.reach + 1.0 if a.style == "melee" else a.reach) + (1.5 if c["effects"].has("behind") else 0.0) \
					and (not c["then"].has("acts") or sim.act_ready(a) and a.cooldown <= a.interval * 0.8):
				return true
	return false


# ------------------------------------------------------------------ changing formation in a fight

## Somebody who can pass it on without the Master: a standard, or a man who has done it for a living, as long as they keep their head.
static func caller(sim: CombatSimulator) -> CombatUnit:
	var r: Dictionary = rules("formation")
	for u: CombatUnit in sim.in_it(0):
		if u.fear < float(r["fear_below"]) and u.panic <= 0.0 and ((r["by_weapon"] as Array).has(CombatSimulator.hand_kind(u)) or (r["by_past"] as Array).has(u.hero.profession)):
			return u
	return null


static func shift_cost(sim: CombatSimulator) -> float:
	return 0.0 if sim.shift_rest <= 0.0 and caller(sim) != null else float(rules("formation")["cost"])


static func shift_problem(sim: CombatSimulator, to: String) -> String:
	if sim.outcome != "" or sim.ctl.evac_called:
		return "Too late for that"
	if not CombatSimulator.FORMATIONS.has(to) or sim.mock_side == "monsters":
		return "They do not know that one"
	if str(sim.plan.get("formation", "loose")) == to:
		return "They already stand like that"
	return "" if sim.ctl.ce >= shift_cost(sim) else "Not enough Command Energy"


## Everybody who still listens goes to their place around the middle of the squad, turned to the enemy.
static func shift(sim: CombatSimulator, to: String) -> Dictionary:
	var why: String = shift_problem(sim, to)
	if why != "":
		return {"ok": false, "reason": why}
	Rewatch.note(sim, "shift", [to])
	var r: Dictionary = rules("formation")
	var by: CombatUnit = caller(sim)
	if shift_cost(sim) <= 0.0:
		sim.shift_rest = float(r["free_every"])
	else:
		by = null
		sim.ctl.spend(float(r["cost"]))
	sim.plan["formation"] = to
	var who: Array[CombatUnit] = sim.in_it(0).filter(func(u: CombatUnit) -> bool: return u.panic <= 0.0 and not u.hidden)
	var middle: Vector2 = Vector2.ZERO
	for u: CombatUnit in who:
		middle += u.pos / who.size()
	for u: CombatUnit in who:
		if u.aim_part != "":
			continue
		var at: Vector2 = (middle + sim._formation_place(u)).clamp(Vector2(0.8, 0.8), sim.bp.size - Vector2(0.8, 0.8))
		if sim.bp.room_of(at.x) == sim.bp.room_of(u.pos.x):
			u.order_pos = at
			u.order_left = float(r["walk"])
			u.windup = -1.0
	sim.events.append({"t": "formation", "to": to, "by": by.uid if by != null else -1})
	sim.timeline.append({"at": sim.time, "kind": "formation", "what": to, "name": by.label if by != null else ""})
	return {"ok": true, "reason": "", "free": by != null}
