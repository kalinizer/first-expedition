class_name WarBand extends RefCounted
## What the enemies decide as a group: whom each kind goes for, where they stand, and when they have had enough.
## CombatSimulator asks. Nothing is kept here, so a fight can be saved at any step.

const LOOKS: String = "Looks for a shot"
const SHELTERS: String = "Stays behind them"
const GANGS_UP: String = "Gangs up"
const ALONE: float = 3.4                 # with no friend this near somebody stands alone
const ALONE_PULL: float = 0.8            # metres nearer they seem to a goblin
const HURT_PULL: float = 0.5
const GUARD_PULL: float = 0.6            # for whoever is on their chieftain
const GUARD_REACH: float = 8.0
const THIN: float = 0.7                  # metres further off each friend at their shoulder puts somebody, for a raider
const COVERED: float = 2.5               # and a fighter in the way of the arrow, for a bowman
const LINE_WIDE: float = 0.7
const LOOK_TIME: float = 1.0             # how long he tries for a better shot, and how often
const LOOK_REST: float = 6.0
const SHELTER_REACH: float = 8.0
const BAND: int = 3                      # fewer than this were never a band
const RUN_CHANCE: float = 0.5
const LEAVE_TIME: float = 7.0
const EDGE: float = 1.2
const NERVE: float = 0.28                # under this share of health a raider thinks of himself first
const NERVE_TIME: float = 2.4
const COWERS: String = "Loses his nerve"


## Metres nearer (or further, below zero) h seems to u because of how the rest of the squad stands.
static func pull(sim: CombatSimulator, u: CombatUnit, h: CombatUnit, way: String) -> float:
	match way:
		"pack":
			var p: float = (ALONE_PULL if beside(sim, h, ALONE) == 0 else 0.0) + (HURT_PULL if h.ratio() < 0.45 else 0.0)
			var chief: CombatUnit = sim.the_boss()
			if chief != null and chief.active() and h.target == chief.uid and chief.pos.distance_to(u.pos) < GUARD_REACH:
				p += GUARD_PULL
			return p
		"cull":
			return -THIN * beside(sim, h, CombatSimulator.SHOULDER)
		"skirmish":
			return 0.0 if clear_shot(sim, u, h) else -COVERED
	return 0.0


## Badly hurt and with somebody better off beside him, he lets the other go first. Once, and not under a standard or beside
## his chieftain: there he is more afraid of them.
static func cowers(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if u.boss or u.elite != "" or u.style != "melee" or not ["pack", "stalk"].has(CombatSimulator.way_of(u)):
		return false
	if float(u.special_cd.get("cower", 0.0)) <= 0.0:
		if u.special_cd.has("cower") or u.ratio() >= NERVE * (1.0 - 0.6 * Ways.folk(sim, "nerve")) or sim.rallied(u) > 0.0:
			return false
		var chief: CombatUnit = sim.the_boss()
		if chief != null and chief.active() and chief.pos.distance_to(u.pos) < GUARD_REACH:
			return false
		u.special_cd["cower"] = NERVE_TIME
	var other: CombatUnit = sim._nearest(u.pos, sim.in_it(1).filter(func(m: CombatUnit) -> bool:
		return m != u and m.ratio() > 0.5 and m.pos.distance_to(u.pos) < SHELTER_REACH and sim.bp.together(m.pos, u.pos)))
	var near: CombatUnit = sim._nearest(u.pos, foes)
	if other == null or near == null:
		u.special_cd["cower"] = 0.0
		return false
	u.tag = COWERS
	u.tag_left = 0.3
	var goal: Vector2 = sim._behind(other, near.pos, 1.6)
	if u.pos.distance_to(goal) > 0.4:
		sim._walk(u, goal, dt, 1.1)
	else:
		u.set_state("idle")
	return true


## How many of their own stand this near somebody.
static func beside(sim: CombatSimulator, h: CombatUnit, reach: float) -> int:
	var n: int = 0
	for a: CombatUnit in sim.units:
		if a.team == h.team and a != h and a.active() and not a.hidden and a.pos.distance_to(h.pos) < reach:
			n += 1
	return n


## Whether no fighter stands between a bowman and whoever he is after.
static func clear_shot(sim: CombatSimulator, u: CombatUnit, h: CombatUnit) -> bool:
	return not _screened(sim, u.pos, h.pos, h, 0)


## Whether a blade of that side stands on the line from one place to another.
static func _screened(sim: CombatSimulator, from: Vector2, to: Vector2, but: CombatUnit, team: int) -> bool:
	var line: Vector2 = to - from
	var far: float = line.length()
	if far < 0.1:
		return false
	var dir: Vector2 = line / far
	for a: CombatUnit in sim.units:
		if a.team != team or a == but or a.style != "melee" or not a.active() or a.panic > 0.0:
			continue
		var v: Vector2 = a.pos - from
		var along: float = v.dot(dir)
		if along > 0.6 and along < far - 0.6 and absf(v.cross(dir)) < LINE_WIDE:
			return true
	return false


## What can be read over goblins that have picked out somebody on their own.
static func mark(sim: CombatSimulator, u: CombatUnit, h: CombatUnit, way: String) -> void:
	if way == "pack" and u.tag == "" and u.pos.distance_to(h.pos) < 5.0 and beside(sim, h, ALONE) == 0 \
			and sim.units.any(func(o: CombatUnit) -> bool: return o.team == 1 and o != u and o.active() and o.target == h.uid):
		u.tag = GANGS_UP
		u.tag_left = 0.3


## A bowman with somebody in the way steps aside for a moment before he settles for what he has.
static func find_shot(sim: CombatSimulator, u: CombatUnit, h: CombatUnit, dt: float) -> bool:
	if u.cooldown > 0.0 or not sim.bp.together(u.pos, h.pos) or clear_shot(sim, u, h):
		return false
	if float(u.special_cd.get("looking", 0.0)) <= 0.0:
		if float(u.special_cd.get("looked", 0.0)) > 0.0:
			return false
		u.special_cd["looking"] = LOOK_TIME
		u.special_cd["looked"] = LOOK_REST
	var side: Vector2 = (h.pos - u.pos).normalized().orthogonal()
	if side.y * (sim.bp.size.y * 0.5 - u.pos.y) < 0.0:
		side = -side                     # towards the middle, where there is room
	u.tag = LOOKS
	u.tag_left = 0.3
	sim._walk(u, u.pos + side * 2.0, dt, 1.0)
	return true


## Between spells a shaman keeps a body between himself and the squad, before anybody is close to him.
static func shelter(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if u.cooldown <= u.interval * 0.3:
		return false
	var near: CombatUnit = sim._nearest(u.pos, foes)
	if near.pos.distance_to(u.pos) > SHELTER_REACH or _screened(sim, near.pos, u.pos, u, 1):
		return false
	var body: CombatUnit = sim._nearest(u.pos, sim.in_it(1).filter(func(m: CombatUnit) -> bool:
		return m != u and m.style == "melee" and sim.bp.together(m.pos, u.pos) \
			and float(m.special_cd.get("rout", 0.0)) <= 0.0 and not m.special_cd.has("leaving")))
	if body == null:
		return false
	var goal: Vector2 = sim._behind(body, near.pos, 1.8)
	if goal.distance_to(u.pos) < 0.4:
		return false
	u.tag = SHELTERS
	u.tag_left = 0.3
	sim._walk(u, goal, dt, 0.95)
	return true


## Asked when one of them falls. With half of those who came together dead, each of the rest makes up his mind once.
## Not raiders, and nobody while a shaman or the chieftain is watching.
static func thinned(sim: CombatSimulator, fallen: CombatUnit) -> void:
	var size: int = 0
	var down: int = 0
	for m: CombatUnit in sim.units:
		if m.team != 1:
			continue
		if m.active() and (m.boss or MonsterFactory.row(m.kind).has("heals") or MonsterFactory.row(m.kind).has("rally")):
			return
		if m.band == fallen.band:
			size += 1
			down += int(m.dead)
	if fallen.boss or size < BAND or down * 2 < size:
		return
	for m: CombatUnit in sim.in_it(1):
		if m.band != fallen.band or not CombatSimulator.way_of(m) in ["pack", "skirmish"] or m.special_cd.has("wavered"):
			continue
		m.special_cd["wavered"] = 0.0
		if sim.minds.chance(RUN_CHANCE * (1.0 - 0.6 * Ways.folk(sim, "nerve"))):
			_go(sim, m)


## Their chieftain is down. Nobody stays for what comes after.
static func leaderless(sim: CombatSimulator) -> void:
	for m: CombatUnit in sim.in_it(1):
		_go(sim, m)


static func _go(sim: CombatSimulator, m: CombatUnit) -> void:
	m.special_cd["leaving"] = LEAVE_TIME
	Vows.spared(sim, m)
	m.windup = -1.0
	m.block_id = -1
	for t: Dictionary in sim.telegraphs.duplicate():
		if t["uid"] == m.uid:
			sim.telegraphs.erase(t)
	sim.events.append({"t": "rout", "uid": m.uid})


## Out in the country nobody runs for an edge. They run for wherever nobody can see them.
static func _slips_out(sim: CombatSimulator, u: CombatUnit, near: CombatUnit, dt: float) -> bool:
	u.tag = CombatSimulator.ROUTED if not Parley.parted(u) else Parley.PARTS
	u.tag_left = 0.3
	var far: float = near.pos.distance_to(u.pos) if near != null else INF
	if float(u.special_cd["leaving"]) <= 0.0 or far > Explore.EYES or far > 6.0 and not sim.in_it(0).any(func(a: CombatUnit) -> bool: return a.pos.distance_to(u.pos) < Explore.EYES and sim.bp.sees(a.pos, u.pos)):
		u.gone = true
		sim.events.append({"t": "ran", "uid": u.uid})
		Lived.got_away(sim, u)
		return true
	var best: Dictionary = {}
	var top: float = -INF
	for d: Dictionary in sim.bp.room_nav_graph[sim.bp.room_of(u.pos)]:
		var good: float = near.pos.distance_to(sim.bp.land.sites[d["to"]]) - u.pos.distance_to(sim.bp.land.sites[d["to"]])
		if good > top:
			top = good
			best = d
	sim._walk(u, sim.bp.land.sites[best["to"]], dt, CombatSimulator.PANIC_PACE if not Parley.parted(u) else 1.0)
	return true


## Running for the edge of the field, away from the squad. Whoever gets there is out of this fight.
static func leaves(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if not u.special_cd.has("leaving"):
		return false
	var near: CombatUnit = sim._nearest(u.pos, sim.in_it(0))
	if not sim.bp.rooms.is_empty():      # out of sight and gone
		return _slips_out(sim, u, near, dt)
	var right: bool = near == null or u.pos.x >= near.pos.x
	u.tag = CombatSimulator.ROUTED
	u.tag_left = 0.3
	if float(u.special_cd["leaving"]) <= 0.0 or (u.pos.x > sim.bp.size.x - EDGE if right else u.pos.x < EDGE):
		u.gone = true
		sim.events.append({"t": "ran", "uid": u.uid})
		Lived.got_away(sim, u)
		return true
	sim._walk(u, Vector2(sim.bp.size.x - 0.5 if right else 0.5, u.pos.y), dt, CombatSimulator.PANIC_PACE)
	return true
