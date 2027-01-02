class_name Mishaps extends RefCounted
## The small things that go wrong in a fight, and what they cost: a weapon caught in a shield, a swing that met only air, a foot
## on a body, two friends in each other's way, somebody down on one knee, the last of them running. Every chance is drawn from a
## stream of its own made of the fight, the moment and who, so that none of it moves anybody else's luck.
## What is going on is kept in special_cd, which is saved with the fight and counts down by itself.

const EVER: float = 1.0e9             # a mark in special_cd that only its being there matters


static func rules(id: String) -> Dictionary:
	return Tables.table("mishaps")[id]


static func _chance(sim: CombatSimulator, tag: String, who: int, p: float) -> bool:
	return DeterministicStream.derive(sim.body_seed, "mishap_" + tag, who).chance(p)


static func _left(u: CombatUnit, key: String) -> float:
	return float(u.special_cd.get(key, 0.0))


## 99. A blade that goes into a shield does not come straight out again.
static func sticks(sim: CombatSimulator, by: CombatUnit, holder: CombatUnit) -> void:
	if by.boss or by.style != "melee" or not by.active() or _left(by, "stuck") > 0.0:
		return
	var blunt: bool = (CombatRules.rules("footing")["crush_by"] as Array).has(CombatSimulator.hand_kind(by)) if by.hero != null else Wounds.harm_of(by.kind) == "blunt"
	if blunt or not _chance(sim, "stuck", sim.ticks * 512 + by.uid, float(rules("stuck")["chance"])):
		return
	by.special_cd["stuck"] = float(rules("stuck")["seconds"])
	by.windup = -1.0
	sim.events.append({"t": "stuck", "uid": by.uid, "in": holder.uid})
	Styles.kicks_free(sim, by, holder)


## 106. Whoever swung and met nothing is open for a moment, ours and theirs alike.
static func overreaches(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.style != "melee" or u.boss or not u.active():
		return
	u.special_cd["open"] = float(rules("open")["seconds"])
	sim.events.append({"t": "overreach", "uid": u.uid})


static func open_factor(t: CombatUnit, style: String) -> float:
	return float(rules("open")["taken"]) if style == "melee" and _left(t, "open") > 0.0 else 1.0


## 101. A foot on somebody who lies there. Once for each who could and each who lies.
static func underfoot(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.boss or not u.active():
		return
	var r: Dictionary = rules("stumble")
	for o: CombatUnit in sim.units:
		if not o.dead or o.gone or o == u or o.pos.distance_squared_to(u.pos) > float(r["reach"]) * float(r["reach"]):
			continue
		var key: String = "over_%d" % o.uid
		if u.special_cd.has(key):
			continue
		u.special_cd[key] = EVER
		if _chance(sim, "stumble", u.uid * 4096 + o.uid, float(r["chance"])):
			u.stagger = maxf(u.stagger, float(r["seconds"]))
			u.windup = -1.0
			sim.events.append({"t": "stumble", "uid": u.uid, "over": o.uid})


## 108. The last one, hurt, makes for the edge; and the squad has a mind about that.
static func last_one(sim: CombatSimulator) -> void:
	if sim.bp.mission_mode == "Survival" or not sim.night.is_empty() or sim.next_wave < sim.bp.enemy_squad_definitions.size():
		return
	var left: Array[CombatUnit] = sim.in_it(1)
	if left.size() != 1:
		return
	var m: CombatUnit = left[0]
	var r: Dictionary = rules("run")
	if m.boss or m.elite != "" or m.speed <= 0.0 or m.kind == LeftBehind.KIND or m.special_cd.has("last") or m.special_cd.has("leaving") or m.ratio() >= float(r["under"]):
		return
	m.special_cd["last"] = EVER
	if not _chance(sim, "run", m.uid, float(r["chance"])):
		return
	m.special_cd["leaving"] = float(r["seconds"])
	m.windup = -1.0
	sim.events.append({"t": "last_runs", "uid": m.uid})
	var squad: Array[CombatUnit] = sim.in_it(0)
	if squad.is_empty():
		return
	var speaks: CombatUnit = squad[0]
	for a: CombatUnit in squad:
		if a.leader:
			speaks = a
	# Nobody lets the last one walk once one of their own is dead, or while somebody hot-headed has the say
	var hot: bool = speaks.hero.has_trait("Reckless") or speaks.hero.has_trait("Hot-Blooded") or speaks.hero.has_trait("Vengeful") \
		or sim.units.any(func(a: CombatUnit) -> bool: return a.team == 0 and a.dead)
	if not hot:
		m.special_cd["let_be"] = EVER
	sim._callout(speaks, "get_it" if hot else "let_be", {}, {"foe": m.uid})


## Whom somebody will go for by themselves. An order of the Master's still counts.
static func foes(list: Array[CombatUnit]) -> Array[CombatUnit]:
	return list.filter(func(m: CombatUnit) -> bool: return not m.special_cd.has("let_be"))


## 109. Two who care make for the same person, and meet each other on the way.
static func collide(sim: CombatSimulator, a: CombatUnit, b: CombatUnit) -> void:
	var r: Dictionary = rules("bump")
	if not _chance(sim, "bump", sim.ticks * 512 + b.uid, float(r["chance"])):
		return
	var side: Vector2 = (b.pos - a.pos).normalized()
	if side == Vector2.ZERO:
		side = Vector2.RIGHT
	b.pos = a.pos + side * (a.radius + b.radius)
	sim._keep_inside(b, a.pos)
	a.stagger = maxf(a.stagger, float(r["seconds"]) * 0.5)
	b.stagger = maxf(b.stagger, float(r["seconds"]))
	b.windup = -1.0
	b.special_cd["shield_used"] = 0.0
	sim.events.append({"t": "collide", "uid": b.uid, "with": a.uid})
	sim._callout(b, "bump", {})


## 110. Once in a long while what falls out of a dead hand never reaches the ground.
static func catches(sim: CombatSimulator, t: CombatUnit) -> void:
	var r: Dictionary = rules("catch")
	if sim.record.has("caught") or sim.ground_weapons.is_empty() or not _chance(sim, "catch", 0, float(r["chance"])):
		return
	var w: Dictionary = sim.ground_weapons.back()
	if w["kind"] == Grab.FLASK or w["pos"] != t.pos:
		return
	var who: CombatUnit = null
	for a: CombatUnit in sim.in_it(0):
		if a.panic <= 0.0 and a.pos.distance_to(t.pos) < float(r["reach"]) and (who == null or a.pos.distance_squared_to(t.pos) < who.pos.distance_squared_to(t.pos)):
			who = a
	if who == null:
		return
	sim.record["caught"] = who.hero.hero_id
	sim.ground_weapons.pop_back()
	if who.hero.weapon_broken() and who.scavenged == "":       # somebody with nothing in their hands keeps it
		who.scavenged = str(w["look"])
		who.scavenged_hits = int(CombatSimulator.hand_row(who)["hits"])
		sim._refresh(who)
	sim.events.append({"t": "caught", "uid": who.uid, "from": t.pos, "look": w["look"]})
	sim._callout(who, "catch", {})


## 114. Badly hurt with a friend near, somebody goes to one knee; the friend comes and hauls them up.
static func knee(sim: CombatSimulator, t: CombatUnit) -> void:
	var r: Dictionary = rules("knee")
	if t.team != 0 or not t.active() or t.panic > 0.0 or t.ratio() >= float(r["under"]) or t.special_cd.has("knee_done") or sim.ctl.portal_left > 0.0:
		return
	if not sim.in_it(0).any(func(a: CombatUnit) -> bool: return a != t and a.panic <= 0.0 and a.pos.distance_to(t.pos) < float(r["friend"])):
		return
	t.special_cd["knee_done"] = EVER
	t.special_cd["down"] = float(r["seconds"])
	t.windup = -1.0
	sim.events.append({"t": "knee", "uid": t.uid})


const SOAKED: int = 3


## 112. What they walk through stays on their boots until they are washed. Snow and mud on the ground; blood from close work.
static func soils(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.hero == null or u.hero.boots == "bloody":
		return
	if not sim.winter.is_empty():
		u.hero.boots = "snow"
	elif sim._in_mud(u.pos):
		u.hero.boots = "mud"


## From the third one on it is on their clothes as well, and no snow takes that off.
static func bloodies(sim: CombatSimulator, by: CombatUnit) -> void:
	if by.hero == null or by.style != "melee":
		return
	var felled: int = (sim.record.get("slew", {}) as Dictionary).values().count(by.hero.hero_id)
	by.hero.boots = "bloody" if felled >= SOAKED or by.hero.boots == "bloody" else "blood"


## Whether somebody cannot do as they would this step, because of any of the above. Moves them if they have somewhere to be.
static func held(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if _left(u, "stuck") > 0.0 or _left(u, "hush") > 0.0:      # hush: see Above
		u.set_state("idle")
		return true
	if _left(u, "down") > 0.0:
		u.windup = -1.0
		u.set_state("idle")
		return true
	if u.team != 0 or u.order_left > 0.0:
		return false
	var r: Dictionary = rules("knee")
	for f: CombatUnit in sim.in_it(0):
		if f == u or _left(f, "down") <= 0.3 or f.special_cd.has("pulled"):
			continue
		var far: float = u.pos.distance_to(f.pos)
		if far >= float(r["friend"]) or sim.in_it(0).any(func(a: CombatUnit) -> bool: return a != u and a != f and _left(a, "down") <= 0.0 and a.pos.distance_squared_to(f.pos) < u.pos.distance_squared_to(f.pos)):
			continue                              # somebody nearer has it
		if sim.in_it(1).any(func(m: CombatUnit) -> bool: return m.pos.distance_to(u.pos) - m.radius < u.reach + 0.3):
			return false                          # a blade in their own face comes first
		if far > float(r["pull"]):
			sim._walk(u, f.pos, dt, 1.15)
		else:
			f.special_cd["pulled"] = EVER
			f.special_cd["down"] = 0.25           # a moment to get their feet under them
			sim._face(u, f.pos)
			u.set_state("idle")
			sim.events.append({"t": "collar", "uid": f.uid, "by": u.uid})
			sim._callout(u, "collar", {})
		return true
	return false
