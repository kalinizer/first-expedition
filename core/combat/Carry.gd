class_name Carry extends RefCounted
## The squad brings its dead home, when nobody is chasing them. It costs the one who does it time and both hands: they stop to
## lift, walk slowly and strike at nothing until they are out. An enemy that comes near makes them put the body down again.
## Nobody starts on a way out that the door would shut on. Everything is kept on the drop, so a saved fight goes on as it was.
## A drop gets {by_body: uid or -1, lift: seconds still to go, home: true once it is out}. Numbers: data/loss.json "carry".


static func rules() -> Dictionary:
	return Tables.table("loss")["carry"]


## The body this one has in hand, or {}.
static func held(sim: CombatSimulator, u: CombatUnit) -> Dictionary:
	for d: Dictionary in sim.drops:
		if int(d.get("by_body", -1)) == u.uid and not d.get("home", false):
			return d
	return {}


static func _chased(sim: CombatSimulator, at: Vector2) -> bool:
	return sim.in_it(1).any(func(m: CombatUnit) -> bool: return m.pos.distance_to(at) < float(rules()["chase"]))


## True when this turn went into the dead. leaving: the door home is open.
static func turn(sim: CombatSimulator, u: CombatUnit, dt: float, leaving: bool) -> bool:
	if sim.mock:
		return false
	var d: Dictionary = held(sim, u)
	if d.is_empty():
		d = _find(sim, u, leaving)
		if d.is_empty():
			return false
		d["by_body"] = u.uid
		d["lift"] = float(rules()["lift"])
		sim._callout(u, "lift", {"friend": sim._name_of(d["hero"])})
	if _chased(sim, u.pos):
		d["by_body"] = -1
		d["left"] = true                       # once put down for an enemy it is not asked of anybody twice
		sim._callout(u, "set_down", {"friend": sim._name_of(d["hero"])})
		return false
	var at: Vector2 = d["at"]
	if float(d["lift"]) > 0.0:
		if u.pos.distance_to(at) > 0.8:
			sim._walk(u, at, dt, 1.0)
		else:
			d["lift"] = float(d["lift"]) - dt
			u.set_state("idle")
		return true
	if not leaving and Explore.on(sim):        # on open land there is still a way to go, and they go it with what they carry
		var to: Vector2 = Explore.place(sim, u)
		if to == Vector2.INF or u.pos.distance_to(to) < 0.5:
			u.set_state("idle")
		else:
			sim._walk(u, to, dt, float(rules()["pace"]) * WayBack.pace(sim))
			d["at"] = u.pos
		return true
	if not leaving:
		u.set_state("idle")                    # nothing left to fight: they stand with it until the fight is counted
		return true
	sim._walk(u, sim.ctl.portal, dt, CombatSimulator.PORTAL_PACE * float(rules()["pace"]))
	d["at"] = u.pos
	return true


static func _find(sim: CombatSimulator, u: CombatUnit, leaving: bool) -> Dictionary:
	for d: Dictionary in sim.drops:
		var by: CombatUnit = sim.unit(int(d.get("by_body", -1)))
		if d.get("home", false) or d.get("left", false) or (by != null and by != u and by.active()):
			continue
		var at: Vector2 = d["at"]
		if _chased(sim, at) or _chased(sim, u.pos) or u.pos.distance_to(at) > float(rules()["reach"]):
			continue
		if leaving:
			var pace: float = u.speed * CombatSimulator.PORTAL_PACE
			var takes: float = maxf(0.0, u.pos.distance_to(at) - 0.8) / pace + float(rules()["lift"]) + at.distance_to(sim.ctl.portal) / (pace * float(rules()["pace"]))
			if not sim.bp.together(at, u.pos) or takes > sim.ctl.portal_left - float(rules()["margin"]):
				continue
		return d
	return {}


## Whether a fight that has been won still has somebody's dead on the ground that will be lifted in a moment.
static func busy(sim: CombatSimulator) -> bool:
	if sim.mock:
		return false
	return sim.drops.any(func(d: Dictionary) -> bool:
		var by: CombatUnit = sim.unit(int(d.get("by_body", -1)))
		return by != null and by.active() and not d.get("home", false) and float(d.get("lift", 0.0)) > 0.0)


## Somebody went through the door, or the floor is theirs: what they had in hand is home.
static func out(sim: CombatSimulator, u: CombatUnit) -> void:
	var d: Dictionary = held(sim, u)
	if not d.is_empty() and float(d.get("lift", 1.0)) <= 0.0:
		d["home"] = true


## The floor is won, so nobody chases anybody: one pair of hands for each body.
static func won(sim: CombatSimulator) -> void:
	if sim.mock:
		return
	var free: Array[CombatUnit] = sim.in_it(0).filter(func(u: CombatUnit) -> bool: return held(sim, u).is_empty())
	for d: Dictionary in sim.drops:
		if d.get("home", false):
			continue
		var by: CombatUnit = sim.unit(int(d.get("by_body", -1)))
		if by == null or not by.active():
			if free.is_empty():
				continue
			by = free.pop_front()
			d["by_body"] = by.uid
		d["home"] = true


## Who has this dead one in their arms at the moment, or null.
static func arms(sim: CombatSimulator, dead: CombatUnit) -> CombatUnit:
	for d: Dictionary in sim.drops:
		if dead.hero != null and d["hero"] == dead.hero.hero_id and float(d.get("lift", 1.0)) <= 0.0:
			var by: CombatUnit = sim.unit(int(d.get("by_body", -1)))
			return by if by != null and by.active() else null
	return null


## Who brought this one home, or "".
static func carrier(sim: CombatSimulator, dead_id: String) -> String:
	for d: Dictionary in sim.drops:
		if d["hero"] == dead_id and d.get("home", false):
			var by: CombatUnit = sim.unit(int(d.get("by_body", -1)))
			return by.hero.hero_id if by != null and by.hero != null else ""
	return ""
