class_name Trace extends RefCounted
## One thing on every floor that no goal mentions: what it is, who may read it and when. The ten together tell why this
## world fell. It is found by looking: somebody comes near and says so, and an arrow to it sends them there. The text and
## the numbers are in data/traces.json. A fight keeps its state in CombatSimulator.trace:
## {floor, places: [bool], left, sent: [uid], seen, done, by: hero id}. {} when there is nothing left to find.

const LASTS: Array[String] = ["last", "last2", "last3"]     # what ten of them say together
const NEAR_FOE: float = 3.0            # with a blade this close nobody reads


static func table() -> Dictionary:
	return Tables.table("traces")


static func row(floor_num: int) -> Dictionary:
	return (table()["floors"] as Dictionary).get(str(floor_num), {})


static func rule(key: String) -> float:
	return float(table()["rules"][key])


## A page of the Archive: a floor's number, or one of LASTS.
static func page(key: String) -> Dictionary:
	return table()[key] if LASTS.has(key) else row(int(key))


## Those of LASTS for which everything has been found.
static func whole(s: GameSession) -> Array[String]:
	return LASTS.filter(func(k: String) -> bool:
		return range(int(table()[k]["floors"][0]), int(table()[k]["floors"][1]) + 1).all(func(f: int) -> bool: return s.traces.has(str(f))))


## Whether what has just been found here is the last of the ten that say what the light is.
static func last_of_ten(s: GameSession, sim: CombatSimulator) -> bool:
	if sim.trace.is_empty() or not sim.trace["done"] or s.traces.has(str(int(sim.trace["floor"]))):
		return false
	var ends: Array = table()["last"]["floors"]
	return int(sim.trace["floor"]) <= int(ends[1]) and range(int(ends[0]), int(ends[1]) + 1).all(func(f: int) -> bool: return f == int(sim.trace["floor"]) or s.traces.has(str(f)))


## Where it lies. From a stream of its own, so that nothing else on a floor has moved.
static func place(b: FloorBlueprint, root: int) -> void:
	var rng: DeterministicStream = DeterministicStream.derive(root, "TRACE", b.floor_number)
	for at: Array in row(b.floor_number).get("at", []):
		var x: float = clampf(float(at[0]) * b.size.x + rng.range_f(-1.0, 1.0), 2.0, b.size.x - 2.0)
		for w: Dictionary in b.walls:
			if absf(x - float(w["x"])) < 2.0:
				x = float(w["x"]) + (2.0 if x > float(w["x"]) else -2.0)
		b.trace.append(Vector2(x, 1.6 if float(at[1]) < 0.0 else b.size.y - 1.6))


## Before a fight. Nothing is laid out where it has been found, on a mission's ground, or in practice.
static func lay(sim: CombatSimulator, found: Dictionary) -> void:
	if sim.mock or sim.bp.trace.is_empty() or found.has(str(sim.bp.floor_number)):
		return
	var places: Array = []
	places.resize(sim.bp.trace.size())
	places.fill(false)
	sim.trace = {"floor": sim.bp.floor_number, "places": places, "left": float(row(sim.bp.floor_number)["seconds"]), "sent": [], "seen": false, "done": false, "by": ""}


static func open(sim: CombatSimulator) -> bool:
	return not sim.trace.is_empty() and not sim.trace["done"]


## Some things can only be read in peace, and some only while there is still somebody to stop you.
static func right_moment(sim: CombatSimulator) -> bool:
	var calm: bool = sim.in_it(1).is_empty()
	match str(row(int(sim.trace["floor"])).get("when", "")):
		"calm":
			return calm
		"fight":
			return not calm
	return true


## An arrow has been obeyed. The nearest of them goes to the thing if it points there; the others were only brought along.
static func sent(sim: CombatSimulator, goal: Vector2, obeyed: Array) -> void:
	if not open(sim):
		return
	for uid: int in obeyed:
		(sim.trace["sent"] as Array).erase(uid)
	var i: int = _next(sim, goal)
	if obeyed.is_empty() or i < 0 or sim.bp.trace[i].distance_to(goal) > rule("reach") + 0.9:
		return
	var best: CombatUnit = sim.unit(obeyed[0])
	for uid: int in obeyed:
		if sim.unit(uid).pos.distance_to(goal) < best.pos.distance_to(goal):
			best = sim.unit(uid)
	sim.trace["sent"].append(best.uid)


## The nearest place nobody has been to, or -1.
static func _next(sim: CombatSimulator, from: Vector2) -> int:
	var best: int = -1
	for i: int in sim.bp.trace.size():
		if not sim.trace["places"][i] and (best < 0 or sim.bp.trace[i].distance_to(from) < sim.bp.trace[best].distance_to(from)):
			best = i
	return best


## Whether this person is on their way to it: whoever was sent, everybody once somebody was sent and it takes all of them,
## and the Cautious of their own accord, once it is quiet.
static func goes(sim: CombatSimulator, u: CombatUnit) -> bool:
	if not open(sim) or u.panic > 0.0 or not right_moment(sim):
		return false
	if (sim.trace["sent"] as Array).has(u.uid):
		return true
	if not sim.in_it(1).is_empty() or not sim.trace["seen"]:
		return false
	return _all(sim) and _anyone(sim) or u.hero.has_trait("Cautious")


static func _all(sim: CombatSimulator) -> bool:
	return bool(row(int(sim.trace["floor"])).get("together", false))


static func _anyone(sim: CombatSimulator) -> bool:
	return sim.in_it(0).any(func(u: CombatUnit) -> bool: return (sim.trace["sent"] as Array).has(u.uid) or u.hero.has_trait("Cautious"))


static func _pressed(sim: CombatSimulator, u: CombatUnit) -> bool:
	return sim.in_it(1).any(func(m: CombatUnit) -> bool: return not m.hidden and m.pos.distance_to(u.pos) < NEAR_FOE)


## One person's part of a tick. True when that is what they are doing.
static func attend(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if not goes(sim, u) or _pressed(sim, u):
		return false
	var at: Vector2 = sim.bp.trace[_next(sim, u.pos)]
	if u.pos.distance_to(at) > rule("reach") * (0.7 if not _all(sim) else 1.4):
		sim._walk(u, at, dt, 1.15)
	else:
		sim._face(u, at)
		u.set_state("idle")
	return true


static func tick(sim: CombatSimulator, dt: float) -> void:
	if not open(sim) or sim.ctl.evac_called:
		return
	var t: Dictionary = sim.trace
	var r: Dictionary = row(int(t["floor"]))
	var up: Array[CombatUnit] = sim.in_it(0)
	if not t["seen"]:
		for u: CombatUnit in up:
			if u.panic <= 0.0 and u.pos.distance_to(sim.bp.trace[_next(sim, u.pos)]) < rule("notice"):
				t["seen"] = true
				sim.events.append({"t": "callout", "kind": "trace", "uid": u.uid, "text": "%s: %s" % [u.label, r["glimpse"]]})
				break
	if not right_moment(sim):
		return
	for i: int in sim.bp.trace.size():
		if t["places"][i]:
			continue
		var here: Array[CombatUnit] = up.filter(func(u: CombatUnit) -> bool:
			return goes(sim, u) and u.pos.distance_to(sim.bp.trace[i]) <= rule("reach") * (2.0 if _all(sim) else 1.0) and not _pressed(sim, u))
		if here.is_empty() or _all(sim) and here.size() < up.size():
			continue
		t["left"] = float(t["left"]) - dt
		if float(t["left"]) > 0.0:
			return
		t["places"][i] = true
		t["left"] = float(r["seconds"])
		sim.events.append({"t": "trace", "at": sim.bp.trace[i], "uid": here[0].uid})
		if (t["places"] as Array).has(false):
			return
		t["done"] = true
		t["by"] = here[0].hero.hero_id
		t["sent"] = []
		sim.timeline.append({"at": sim.time, "kind": "trace", "hero": t["by"], "name": here[0].label, "what": r["short"]})
		return


## A won fight does not end while somebody is still at it, and leaves a moment to send them once it has been noticed.
static func waiting(sim: CombatSimulator) -> bool:
	if not open(sim) or not sim.trace["seen"] or not right_moment(sim) or not sim.in_it(1).is_empty():
		return false
	return sim.quiet < rule("wait" if sim.in_it(0).any(func(u: CombatUnit) -> bool: return goes(sim, u)) else "grace")


## What the squad carries out, unless nobody came out. {} or {name, text, by, gems, renown}.
static func bring_home(s: GameSession) -> Dictionary:
	var t: Dictionary = s.raid.trace
	if t.is_empty() or not t["done"] or s.raid.outcome == "wipe" or s.traces.has(str(int(t["floor"]))):
		return {}
	var f: int = int(t["floor"])
	var r: Dictionary = row(f)
	var by: HeroData = s.hero(str(t["by"]))
	var before: Array[String] = whole(s)
	s.traces[str(f)] = {"day": s.clock.day(), "who": by.given_name()}
	by.remember({"kind": "trace", "day": s.clock.day(), "floor": f, "what": r["short"]})
	s.citadel.gems += int(rule("gems"))
	for k: String in whole(s):
		if not before.has(k):
			s.say(str(table()[k]["text"]))
	return {"name": r["name"], "text": WhyUs.text_of(s, str(f)), "by": by.given_name(), "gems": int(rule("gems")), "renown": int(rule("renown"))}
