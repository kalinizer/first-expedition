class_name Onward extends RefCounted
## What feet do while hands are busy. Somebody with a dagger goes round to the back of whoever is looking elsewhere while they
## lift it; an archer with a blade coming at them walks backwards and draws all the same, and shoots less well for it; whoever has a
## crossbow to load does it behind somebody with a shield. Draws no luck of its own.

const SLIPS: float = 0.62             # of their pace, while the dagger goes up
const DRAWS: float = 0.50             # of their pace, while the bow is drawn
const HURRIED: float = 0.85           # what is left of a shot let go on the move
const TOO_NEAR: float = 3.4           # metres at which an archer begins to give way
const COVER_FROM: float = 5.0         # metres somebody goes to load behind a shield
const COVERED: float = 0.55           # of an arrow that has to get past that shield first

static var on: bool = true            # a test turns it off to compare


## Every step of a wind-up, before the blow lands.
static func during(sim: CombatSimulator, u: CombatUnit, dt: float) -> void:
	if not on or u.hero == null or u.stagger > 0.0 or u.order_left > 0.0:
		return
	var t: CombatUnit = sim.unit(u.target)
	if t == null or not t.active():
		return
	match CombatSimulator.hand_kind(u):
		"dagger":
			if t.target == u.uid or t.stagger > 0.0 and t.facing.dot(u.pos - t.pos) < 0.0:
				return
			var far: float = clampf(u.pos.distance_to(t.pos), t.radius + u.radius, t.radius + u.reach)
			var now: float = (u.pos - t.pos).angle()
			var turn: float = wrapf((-t.facing).angle() - now, -PI, PI)
			var step: float = u.speed * SLIPS * dt / maxf(far, 0.4)
			_to(sim, u, t.pos + Vector2.from_angle(now + clampf(turn, -step, step)) * far, t)
		"bow":
			var near: CombatUnit = null
			for m: CombatUnit in sim.in_it(1):
				if m.style == "melee" and not m.hidden and m.pos.distance_to(u.pos) - m.radius < TOO_NEAR and (near == null or m.pos.distance_to(u.pos) < near.pos.distance_to(u.pos)) and sim.bp.together(u.pos, m.pos):
					near = m
			if near == null:
				return
			var was: Vector2 = u.pos
			_to(sim, u, u.pos + near.pos.direction_to(u.pos) * u.speed * DRAWS * dt, t)
			if u.pos.distance_to(was) > 0.001 and not u.special_cd.has("hurried"):
				u.special_cd["hurried"] = 1.2
				u.tempo *= HURRIED


static func _to(sim: CombatSimulator, u: CombatUnit, goal: Vector2, t: CombatUnit) -> void:
	if not sim.burning(goal).is_empty() or sim.in_it(0).any(func(o: CombatUnit) -> bool: return o != u and o.pos.distance_to(goal) < o.radius + u.radius and o.pos.distance_to(goal) < o.pos.distance_to(u.pos)):
		return
	var before: Vector2 = u.pos
	u.pos = goal
	sim._keep_inside(u, before)
	sim._face(u, t.pos)


## Loads a crossbow behind a friend with a shield, when one stands near and something comes. True while they are on the way there.
static func loads(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if not on or u.hero == null or u.order_left > 0.0 or u.cooldown < u.interval * 0.3 or CombatSimulator.hand_kind(u) != "crossbow":
		return false
	var wall: CombatUnit = shield_near(sim, u)
	if wall == null:
		return false
	var from: CombatUnit = sim._nearest(wall.pos, foes)
	var goal: Vector2 = sim._behind(wall, from.pos, 1.3)
	if goal.distance_to(u.pos) < 0.45 or goal.distance_to(t.pos) - t.radius > u.reach or not sim.burning(goal).is_empty():
		return false
	sim._walk(u, goal, dt, 0.8)
	return true


static func shield_near(sim: CombatSimulator, u: CombatUnit) -> CombatUnit:
	return sim._nearest(u.pos, sim.in_it(0).filter(func(a: CombatUnit) -> bool:
		return a != u and not a.hidden and a.panic <= 0.0 and a.stagger <= 0.0 and a.block > 0.0 and a.pos.distance_to(u.pos) < COVER_FROM and sim.bp.together(a.pos, u.pos)))


## What is left of an arrow for whoever loads behind a shield that stands between: 1 when none does.
static func cover(sim: CombatSimulator, from: CombatUnit, t: CombatUnit) -> float:
	if not on or t.hero == null or from.style != "ranged" or t.cooldown <= 0.0 or CombatSimulator.hand_kind(t) != "crossbow":
		return 1.0
	var way: Vector2 = from.pos.direction_to(t.pos)
	var far: float = from.pos.distance_to(t.pos)
	for a: CombatUnit in sim.in_it(0):
		if a == t or a.block <= 0.0:
			continue
		var along: float = (a.pos - from.pos).dot(way)
		if along > 0.0 and far - along > 0.0 and far - along < 2.6 and absf((a.pos - from.pos).dot(way.orthogonal())) < a.radius + 0.35:
			return COVERED
	return 1.0
