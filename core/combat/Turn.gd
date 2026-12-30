class_name Turn extends RefCounted
## A goal that changes in the middle of a fight, see data/turns.json. CombatSimulator asks. What is under way lies in
## sim.turn: {kind, begun, left, next, at, head}. Empty in every fight that stays what it was.


static func table() -> Dictionary:
	return Tables.table("turns")


static func row(sim: CombatSimulator) -> Dictionary:
	return table()["kinds"][sim.turn["kind"]] if not sim.turn.is_empty() else {}


static func fits(bp: FloorBlueprint) -> bool:
	return bp.mission_mode == "Annihilation" and bp.mission == "" and bp.floor_number >= int(table()["from_floor"]) and not SideDoors.is_door(bp.floor_number) \
		and bp.ward.is_empty() and bp.guards.is_empty() and bp.enemy_squad_definitions.size() >= 2


## Decided before the door opens, and told to nobody.
static func draw(sim: CombatSimulator, rng: DeterministicStream) -> void:
	if fits(sim.bp) and rng.chance(float(table()["chance"])):
		lay(sim, rng.pick((table()["kinds"] as Dictionary).keys()))


static func lay(sim: CombatSimulator, kind: String) -> void:
	sim.turn = {"kind": kind, "begun": false, "left": 0.0, "next": 0.0, "at": Vector2.ZERO, "head": -1}


static func on(sim: CombatSimulator, kind: String = "") -> bool:
	return not sim.turn.is_empty() and bool(sim.turn["begun"]) and (kind == "" or sim.turn["kind"] == kind)


## The last band waits until everybody before it is gone: that is when it turns.
static func holds_back(sim: CombatSimulator) -> bool:
	return not sim.turn.is_empty() and not sim.turn["begun"] and sim.next_wave == sim.bp.enemy_squad_definitions.size() - 1


static func tick(sim: CombatSimulator, dt: float) -> void:
	if sim.turn.is_empty() or sim.ctl.evac_called or sim.outcome != "":
		return
	if not sim.turn["begun"]:
		if holds_back(sim) and sim.living(1).is_empty() and sim.quiet > 0.8 and not sim.living(0).is_empty():
			_begin(sim)
		return
	var r: Dictionary = row(sim)
	if sim.turn["kind"] == "head":
		var head: CombatUnit = sim.unit(int(sim.turn["head"]))
		if head != null and (not head.active() or head.special_cd.has("leaving")):
			sim.turn["head"] = -1
			_won(sim)
			WarBand.leaderless(sim)
		return
	sim.turn["left"] = maxf(0.0, float(sim.turn["left"]) - dt)
	sim.turn["next"] = float(sim.turn["next"]) - dt
	if float(sim.turn["next"]) <= 0.0 and float(sim.turn["left"]) > 0.0:
		sim.turn["next"] = float(r["every"])
		var x: float = 1.0 if sim.turn["kind"] == "gate" and (sim.turn["at"] as Vector2).x > sim.bp.size.x * 0.5 else sim.bp.size.x - 1.5
		for i: int in int(r["sends"]):
			sim._spawn(TowerGenerator.stand_in(str(r["with"]), sim.bp.floor_number), Vector2(x, sim.rng.range_f(2.0, sim.bp.size.y - 2.0)))
	if sim.turn["kind"] == "gate" and float(sim.turn["left"]) <= 0.0:
		for u: CombatUnit in sim.living(0):
			if not there(sim, u):
				u.hp -= u.max_hp * float(r["falls"]) * dt
				u.lowest = minf(u.lowest, maxf(u.ratio(), 0.0))
				if u.hp <= 0.0:
					sim._kill_hero(u, "the falling roof")


static func _begin(sim: CombatSimulator) -> void:
	var r: Dictionary = row(sim)
	sim.turn["begun"] = true
	sim.turn["left"] = float(r.get("left", 0.0))
	sim.turn["next"] = float(r.get("every", 0.0))
	var mid: Vector2 = Vector2.ZERO
	var squad: Array[CombatUnit] = sim.living(0)
	for u: CombatUnit in squad:
		mid += u.pos / squad.size()
	sim.turn["at"] = mid
	if sim.turn["kind"] == "gate":       # at the end of the field they are not at
		var ends: Array[Vector2] = [sim.bp.spawn_point(), sim.bp.objective_point()]
		sim.turn["at"] = ends[0] if mid.distance_to(ends[0]) > mid.distance_to(ends[1]) else ends[1]
	if sim.turn["kind"] == "gate":
		_chase(sim)
	sim.events.append({"t": "turn", "kind": sim.turn["kind"], "at": sim.turn["at"], "line": r["said"]})
	sim.timeline.append({"at": sim.time, "kind": "turn", "what": sim.turn["kind"]})


## Whoever was still to come runs for the same gate, and comes from the other side.
static func _chase(sim: CombatSimulator) -> void:
	var from_left: bool = (sim.turn["at"] as Vector2).x > sim.bp.size.x * 0.5
	var seat: int = 0
	for s: Dictionary in sim.bp.enemy_squad_definitions[-1]["units"]:
		var x: float = 1.0 + seat * 0.7
		var m: CombatUnit = sim._spawn(s["kind"], Vector2(x if from_left else sim.bp.size.x - x, (s["at"] as Vector2).y), s.get("elite", ""))
		m.band = sim.next_wave
		seat += 1
	sim.next_wave += 1


static func _won(sim: CombatSimulator) -> void:
	sim.events.append({"t": "turned", "line": row(sim)["won"]})


## The last band has come in: the strongest of them is the one.
static func arrived(sim: CombatSimulator, band: Array[CombatUnit]) -> void:
	if not on(sim, "head") or int(sim.turn["head"]) != -1 or band.is_empty() or sim.next_wave != sim.bp.enemy_squad_definitions.size() - 1:
		return
	var head: CombatUnit = band[0]
	for m: CombatUnit in band:
		if m.max_hp > head.max_hp:
			head = m
	head.max_hp *= float(row(sim)["hp"])
	head.hp = head.max_hp
	head.power *= float(row(sim)["power"])
	head.label = str(row(sim)["name"])
	sim.turn["head"] = head.uid


static func there(sim: CombatSimulator, u: CombatUnit) -> bool:
	return u.pos.distance_to(sim.turn["at"]) <= float(row(sim)["near"])


## Where the squad belongs now, or INF when the floor itself says so.
static func ground(sim: CombatSimulator) -> Vector2:
	return sim.turn["at"] if on(sim, "bell") or on(sim, "gate") else Vector2.INF


## On the way to the gate nobody turns round for an enemy who is not upon them.
static func runs(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	if not on(sim, "gate") or there(sim, u):
		return false
	var near: CombatUnit = sim._nearest(u.pos, foes)
	return near == null or near.pos.distance_to(u.pos) > float(row(sim)["busy"])


## Whether the new goal alone decides how this ends. Then sim._check_end() asks nothing else.
static func ends(sim: CombatSimulator) -> bool:
	if not (on(sim, "bell") or on(sim, "gate")) or sim.ctl.evac_called:
		return false
	var done: bool = float(sim.turn["left"]) <= 0.0
	if sim.turn["kind"] == "gate":
		done = sim.living(0).all(func(u: CombatUnit) -> bool: return there(sim, u))
	if done:
		_won(sim)
		sim.outcome = "clear"
		for d: Dictionary in sim.drops:
			d["taken"] = true
	return true
