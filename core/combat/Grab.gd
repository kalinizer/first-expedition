class_name Grab extends RefCounted
## What people snatch off the ground in the middle of a fight, and only when the situation asks for it. Four of them:
## empty hands take up a fallen friend's weapon, or anything else that will do. An archer or mage with a blade in their face
## takes the nearest one and drops it again when there is room. A fighter too far from a friend who is about to die throws
## whatever lies at their feet. And whoever is bleeding badly goes for a flask. All of it lies in sim.ground_weapons and
## sim.drops, so a saved fight knows where everything is. No dice: the same fight always does the same.

const FLASK: String = "flask"


static func rules(key: String) -> Dictionary:
	return CombatRules.rules("grab")[key]


## True when this is what they are busy with.
static func turn(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	var foe: CombatUnit = sim._nearest(u.pos, foes)
	var gap: float = foe.pos.distance_to(u.pos) - foe.radius if foe != null else INF
	if u.scavenged != "" and not u.hero.weapon_broken() and gap > float(rules("cornered")["room"]):
		_let_go(sim, u)
	if _flask(sim, u, gap, dt):
		return true
	if u.hero.weapon_broken():
		return u.scavenged == "" and (_friends(sim, u, dt) or _anything(sim, u, dt))
	return _cornered(sim, u, gap) or _throw(sim, u, foes, dt)


## The nearest thing on the ground they can walk to in a straight line. like: a kind that is worth going two metres further for.
static func _near(sim: CombatSimulator, u: CombatUnit, reach: float, fits: Callable, like: String = "") -> Dictionary:
	var best: Dictionary = {}
	var top: float = reach
	for w: Dictionary in sim.ground_weapons:
		var d: float = u.pos.distance_to(w["pos"]) - (2.0 if w["kind"] == like else 0.0)
		if d < top and fits.call(w) and sim.bp.together(u.pos, w["pos"]):
			top = d
			best = w
	return best


static func _take_up(sim: CombatSimulator, u: CombatUnit, look: String, borrowed: Dictionary = {}) -> void:
	u.scavenged = look
	u.borrowed = borrowed
	u.scavenged_hits = int(CombatSimulator.hand_row(u)["hits"])
	u.slot = -1
	u.windup = -1.0
	sim._refresh(u)
	sim.events.append({"t": "scavenge", "uid": u.uid, "look": look})
	sim.timeline.append({"at": sim.time, "kind": "scavenge", "hero": u.hero.hero_id, "name": u.label, "what": CombatSimulator.hand_row(u)["name"]})


## Back to their own.
static func _let_go(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.borrowed.is_empty():
		sim.ground_weapons.append({"kind": CombatSimulator.hand_kind(u), "look": u.scavenged, "pos": u.pos})
	for d: Dictionary in sim.drops:          # what was a friend's stays a friend's
		if d["hero"] == u.borrowed.get("of", ""):
			d["at"] = u.pos
			d["taken"] = false
	u.borrowed = {}
	u.scavenged = ""
	u.slot = -1
	sim._refresh(u)


# ------------------------------------------------------------------ empty hands

## What a friend was carrying, before anything a goblin made. It comes home with them as well.
static func _friends(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	var best: Dictionary = {}
	var top: float = CombatSimulator.SCAVENGE_REACH
	for d: Dictionary in sim.drops:
		if not d["taken"] and _owner(sim, d) != null and u.pos.distance_to(d["at"]) < top and sim.bp.together(u.pos, d["at"]):
			top = u.pos.distance_to(d["at"])
			best = d
	if best.is_empty():
		return false
	if top > 0.7:
		sim._walk(u, best["at"], dt, 1.2)
		return true
	_arm(sim, u, best, _owner(sim, best).hero)
	return true


static func _arm(sim: CombatSimulator, u: CombatUnit, best: Dictionary, h: HeroData) -> void:
	var row: Dictionary = h.weapon_row().duplicate()
	row.merge({"kind": h.weapon["kind"], "name": h.weapon["name"], "atk": float(row["atk"]) * float(h.weapon["quality"]), "power": 1.0, "hits": int(rules("friend")["hits"]), "of": h.hero_id}, true)
	best["taken"] = true
	_take_up(sim, u, str(h.visual["main"]), row)
	sim._callout(u, "arms_of", {"friend": h.given_name()})


## Somebody whose weapon was still whole when they fell.
static func _owner(sim: CombatSimulator, d: Dictionary) -> CombatUnit:
	for o: CombatUnit in sim.units:
		if o.hero != null and o.hero.hero_id == d["hero"]:
			return o if not o.hero.weapon_broken() else null
	return null


static func _anything(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	var w: Dictionary = _near(sim, u, CombatSimulator.SCAVENGE_REACH, func(o: Dictionary) -> bool: return o["kind"] != FLASK, u.hero.weapon["kind"])
	if w.is_empty():
		return false
	if u.pos.distance_to(w["pos"]) > 0.6:
		sim._walk(u, w["pos"], dt, 1.2)
		return true
	sim.ground_weapons.erase(w)
	u.hero.add_stress(-4.0)
	_take_up(sim, u, w["look"])
	return true


# ------------------------------------------------------------------ a blade in their face

static func _cornered(sim: CombatSimulator, u: CombatUnit, gap: float) -> bool:
	var r: Dictionary = rules("cornered")
	if u.style == "melee" or u.scavenged != "" or gap > float(r["gap"]):
		return false
	var empty: bool = CombatRules.restocking(u)
	var own: float = u.power / u.interval
	if bool(r.get("friends", false)):    # a fallen friend's blade before any goblin's
		for d: Dictionary in sim.drops:
			var o: CombatUnit = _owner(sim, d) if not d["taken"] and u.pos.distance_to(d["at"]) < float(r["reach"]) and sim.bp.together(u.pos, d["at"]) else null
			if o != null and str(o.hero.weapon_row()["style"]) == "melee":
				_arm(sim, u, d, o.hero)
				return true
	var w: Dictionary = _near(sim, u, float(r["reach"]), func(o: Dictionary) -> bool:
		var row: Dictionary = Tables.table("floors_1_20")["scavenged"].get(o["look"], {})
		return not row.is_empty() and row["style"] == "melee" and (empty or (float(row["atk"]) + float(u.hero.get(row["stat"]))) * 0.8 / float(row["interval"]) > own * float(r["worth"])))
	if w.is_empty():
		return false
	sim.ground_weapons.erase(w)
	_take_up(sim, u, w["look"])
	sim._callout(u, "cornered", {})
	return true


# ------------------------------------------------------------------ too far away to help

static func _throw(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	var r: Dictionary = rules("throw")
	if u.style != "melee" or u.scavenged != "" or float(u.special_cd.get("throw", 0.0)) > 0.0 or sim.ground_weapons.is_empty():
		return false
	var at: CombatUnit = null
	var whom: CombatUnit = null
	for a: CombatUnit in sim.in_it(0):
		if a == u or a.ratio() >= float(r["peril"]) or sim._estranged(u, a) or a.hidden:
			continue
		for m: CombatUnit in foes:
			var far: float = m.pos.distance_to(u.pos)
			if a.hp <= m.power * float(r["hits"]) and m.target == a.uid and m.pos.distance_to(a.pos) - a.radius <= m.reach + 0.7 and far > u.reach + m.radius + float(r["beyond"]) and far < float(r["far"]) \
					and (at == null or m.ratio() < at.ratio()) and sim.bp.sees(u.pos, m.pos):
				at = m
				whom = a
	if at == null:
		return false
	var w: Dictionary = _near(sim, u, float(r["reach"]), func(o: Dictionary) -> bool: return o["kind"] != FLASK)
	if w.is_empty():
		return false
	if u.pos.distance_to(w["pos"]) > 0.7:
		sim._walk(u, w["pos"], dt, 1.3)
		return true
	sim.ground_weapons.erase(w)
	u.special_cd["throw"] = float(r["again"])
	u.windup = -1.0
	sim._face(u, at.pos)
	u.set_state(u.swing, true)
	u.cooldown = maxf(u.cooldown, 0.5)
	var v: Vector2 = (at.pos - u.pos).normalized()
	sim.shots.append({"from": u.uid, "to": at.uid, "at": u.pos + v * 0.5, "start": u.pos, "kind": "thrown", "look": w["look"], "speed": float(r["speed"]), "pierce": 0, "factor": float(r["factor"])})
	sim.events.append({"t": "shoot", "uid": u.uid, "kind": "thrown"})
	sim._callout(u, "throws", {"friend": whom.label})
	sim.timeline.append({"at": sim.time, "kind": "throws", "hero": u.hero.hero_id, "name": u.label, "what": whom.label})
	return true


## It got there: whoever it hit has something else to think about, and it lies beside them now.
static func landed(sim: CombatSimulator, s: Dictionary, t: CombatUnit) -> void:
	if not t.boss:
		t.stagger = maxf(t.stagger, float(rules("throw")["stagger"]))
		t.windup = -1.0
	drop(sim, {"kind": Tables.table("floors_1_20")["scavenged"].get(s["look"], {"kind": "sword"})["kind"], "look": s["look"], "pos": t.pos})


# ------------------------------------------------------------------ bleeding

static func _flask(sim: CombatSimulator, u: CombatUnit, gap: float, dt: float) -> bool:
	var r: Dictionary = rules("flask")
	if u.ratio() >= float(r["under"]):
		return false
	var w: Dictionary = _near(sim, u, float(r["reach"]) if gap > float(r["gap"]) else 1.4, func(o: Dictionary) -> bool: return o["kind"] == FLASK)
	if w.is_empty() or sim.in_it(0).any(func(a: CombatUnit) -> bool: return a != u and a.ratio() < u.ratio() and a.panic <= 0.0 and a.pos.distance_to(w["pos"]) < float(r["reach"])):
		return false                     # there is somebody who needs it more
	if u.pos.distance_to(w["pos"]) > 0.7:
		sim._walk(u, w["pos"], dt, 1.2)
		return true
	sim.ground_weapons.erase(w)
	u.hp = minf(u.max_hp, u.hp + u.max_hp * float(r["heal"]))
	u.wind = 100.0
	sim.events.append({"t": "heal", "uid": u.uid, "from": u.uid})
	sim._callout(u, "flask", {})
	sim.timeline.append({"at": sim.time, "kind": "flask", "hero": u.hero.hero_id, "name": u.label, "what": ""})
	return true


## Puts something on the ground, and the oldest weapon goes when there is too much of it.
static func drop(sim: CombatSimulator, w: Dictionary) -> void:
	sim.ground_weapons.append(w)
	var most: int = 8 if not Explore.on(sim) else 20
	if sim.ground_weapons.size() > most:
		for o: Dictionary in sim.ground_weapons:
			if o["kind"] != FLASK:
				sim.ground_weapons.erase(o)
				break
