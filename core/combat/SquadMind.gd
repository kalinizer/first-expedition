class_name SquadMind extends RefCounted
## What the squad decides together, the way WarBand decides for the enemy: one plan at a time, kept long enough to be seen,
## and who steps out of the line before it kills them. No chance is used here. What it remembers is CombatSimulator.mind.

const PRESS: String = "press"            # nothing special: everyone on their own judgement
const CLOSE: String = "close"            # outmatched: nobody chases, they fight shoulder to shoulder
const COVER: String = "cover"            # somebody is in trouble: the fresh ones take the enemy off them
const FINISH: String = "finish"          # nearly over: nobody steps back now
const THINK: int = 10                    # ticks between two looks at the whole fight
const KEEP: float = 4.0                  # seconds a plan is kept before another may replace it
const MARGIN: float = 0.15               # and by how much the other must be better

const HURT: float = 0.55                 # above this share of health nobody steps out
const SOON: float = 9.0                  # seconds they would last with these enemies on them
const FRESHER: float = 0.2               # how much more health whoever takes over must have
const LAME: float = 0.1                  # whoever drags a leg or has an arm hanging is taken out of it this much earlier
const OUT_TIME: float = 3.0
const OUT_REST: float = 7.0
const OUT_REACH: float = 10.0
const BIND_TIME: float = 2.5             # seconds out of reach it takes to bind a wound, each time
const BIND_SHARE: float = 0.22           # of their full health
const BIND_ROOM: float = 3.0             # no enemy nearer than this
const COVER_PULL: float = 3.5            # metres nearer whoever takes over seems to the enemy he takes
const OTHER_ROOM: float = 2.0            # metres further somebody beyond a wall seems
const LESSON: float = 0.04               # earlier, for each of ours this kind of enemy has killed
const LESSONS_MOST: int = 3

const STEPS_OUT: String = "Steps back"
const BINDS: String = "Binds a wound"
const COVERS: String = "Takes over"


static func plan_of(sim: CombatSimulator) -> String:
	return str(sim.mind.get("plan", PRESS))


## Looks at the whole fight now and then. A plan needs somebody calm to give it: without a leader there is none.
static func think(sim: CombatSimulator) -> void:
	if sim.ticks % THINK != 0:
		return
	var ours: Array[CombatUnit] = sim.in_it(0)
	var theirs: Array[CombatUnit] = sim.in_it(1)
	Drill.tally(sim, THINK * CombatSimulator.DT)
	if not theirs.is_empty() and not sim.mind.has("edge0"):
		sim.mind["edge0"] = edge_of(ours, theirs)            # how it stood when it began, for whoever looks back on it
	if theirs.is_empty() or not ours.any(func(u: CombatUnit) -> bool: return u.leader and u.panic <= 0.0):
		_take(sim, PRESS)
		return
	var edge: float = edge_of(ours, theirs)
	var hurt: int = ours.filter(func(u: CombatUnit) -> bool: return u.ratio() < HURT).size()
	var fresh: int = ours.filter(func(u: CombatUnit) -> bool: return u.ratio() > HURT + FRESHER).size()
	var worth: Dictionary = {
		PRESS: 0.5,
		CLOSE: clampf(1.25 - edge, 0.0, 1.0),
		COVER: 0.0 if hurt == 0 or fresh == 0 else 0.6 + 0.1 * mini(hurt, 2),
		FINISH: 0.95 if edge > 4.0 and sim.next_wave >= sim.bp.enemy_squad_definitions.size() else 0.0,
	}
	for k: String in worth:              # what these people have come to trust, where it is an answer at all
		if float(worth[k]) > 0.0:
			worth[k] = float(worth[k]) + Drill.liking(sim, k)
	var best: String = PRESS
	for k: String in worth:
		if float(worth[k]) > float(worth[best]):
			best = k
	sim.mind["edge"] = edge
	Hunch.feel(sim, ours, theirs, edge)
	var now: String = plan_of(sim)
	if best != now and sim.time - float(sim.mind.get("since", -99.0)) >= KEEP - Drill.keep(sim) and float(worth[best]) > float(worth[now]) + MARGIN - Drill.margin(sim):
		_take(sim, best)


static func _take(sim: CombatSimulator, plan: String) -> void:
	if plan == plan_of(sim):
		return
	sim.mind["plan"] = plan
	sim.mind["since"] = sim.time
	if plan == PRESS or sim.mock:
		return
	for u: CombatUnit in sim.in_it(0):
		if u.leader and u.panic <= 0.0:
			sim._callout(u, "plan_" + plan, {})      # said out loud, or nobody would know there was one


## How long they would last against us, over how long we would last against them. Above 1 we are winning.
static func edge_of(ours: Array[CombatUnit], theirs: Array[CombatUnit]) -> float:
	var a: Vector2 = _weight(ours)
	var b: Vector2 = _weight(theirs)
	return (a.x * a.y) / maxf(1.0, b.x * b.y)


## x: health left. y: damage a second.
static func _weight(side: Array[CombatUnit]) -> Vector2:
	var w: Vector2 = Vector2.ZERO
	for u: CombatUnit in side:
		w += Vector2(u.hp, u.power / maxf(0.2, u.interval))
	return w


## Everyone who is after them and near enough for it to matter.
static func hunters(u: CombatUnit, foes: Array[CombatUnit]) -> Array[CombatUnit]:
	return foes.filter(func(m: CombatUnit) -> bool: return m.target == u.uid and m.pos.distance_to(u.pos) < maxf(3.5, m.reach + 1.0))


## Seconds they last if nothing changes.
static func seconds_left(u: CombatUnit, on: Array[CombatUnit]) -> float:
	var dps: float = 0.0
	for m: CombatUnit in on:
		dps += maxf(1.0, m.power - u.armor) / maxf(0.2, m.interval)
	return INF if dps <= 0.0 else u.hp / dps


## What the dead taught: a kind of enemy that has killed ours is left earlier.
static func wary(sim: CombatSimulator, on: Array[CombatUnit]) -> float:
	var most: int = 0
	for m: CombatUnit in on:
		most = maxi(most, int((sim.mind.get("lessons", {}) as Dictionary).get(m.label, 0)))
	return LESSON * mini(most, LESSONS_MOST)


## Out of the line and behind somebody fresher, before it is too late. True while they are on their way.
static func step_out(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	var on: Array[CombatUnit] = hunters(u, foes)
	if float(u.special_cd.get("out", 0.0)) <= 0.0:
		if on.is_empty() or u.hero.has_trait("Reckless") or float(u.special_cd.get("been_out", 0.0)) > 0.0 or plan_of(sim) == FINISH:
			return false
		var more: float = wary(sim, on) + 0.15 * Ways.of(u, on[0], "care") + (LAME if not u.gave.is_empty() else 0.0)
		if u.ratio() >= HURT + more or seconds_left(u, on) > SOON * (1.0 + more * 2.0):
			return false
		var friend: CombatUnit = relief(sim, u)
		if friend == null:
			return false                 # nobody better off: turning their back would only cost them
		u.special_cd["out"] = OUT_TIME
		u.special_cd["been_out"] = OUT_REST
		friend.special_cd["covering"] = OUT_TIME
		friend.target = on[0].uid
		friend.tag = COVERS
		friend.tag_left = 1.2
		sim._step_out(u)
	var to: CombatUnit = relief(sim, u)
	if to == null:
		u.special_cd["out"] = 0.0        # there is nobody left to go to
		return false
	if on.is_empty():
		if _bind(sim, u, foes, dt):
			u.special_cd["out"] = maxf(0.3, float(u.special_cd["out"]))
			to.special_cd["covering"] = maxf(0.3, float(to.special_cd.get("covering", 0.0)))
			return true
		u.special_cd["out"] = 0.0        # it worked
		Lived.stepped_out(sim, u)
		return false
	var goal: Vector2 = sim._behind(to, on[0].pos, 1.8)
	if float(u.special_cd.get("hold", 0.0)) > 0.0 or u.pos.distance_to(goal) < 0.5:
		u.special_cd["hold"] = maxf(float(u.special_cd.get("hold", 0.0)), minf(CombatSimulator.HOLDS, float(u.special_cd["out"])))
		return false                     # there: they stay behind him, and hit what comes after them
	u.tag = STEPS_OUT
	u.tag_left = 0.3
	sim._walk(u, goal, dt, 1.15)
	return true


## Nobody on them: a strip of cloth round it, once in a fight, and again for an arm or a leg that gave after that; only the first
## time gives them health back. True while their hands are busy.
static func _bind(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	var again: bool = u.bound >= BIND_TIME
	if again and u.gave.is_empty() or sim._nearest(u.pos, foes).pos.distance_to(u.pos) < BIND_ROOM:
		return false
	u.bound += dt
	u.tag = BINDS
	u.tag_left = 0.3
	u.set_state("idle")
	if u.bound >= BIND_TIME * (2.0 if again else 1.0):
		if again:
			u.bound = BIND_TIME
		else:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * BIND_SHARE)
			sim.events.append({"t": "heal", "uid": u.uid, "from": u.uid})
		Anatomy.bound(sim, u)
	return true


## Who could take over: near, calm, a blade, and clearly better off.
static func relief(sim: CombatSimulator, u: CombatUnit) -> CombatUnit:
	return sim._nearest(u.pos, sim.in_it(0).filter(func(a: CombatUnit) -> bool:
		return a != u and not a.hidden and a.panic <= 0.0 and a.style == "melee" and a.ratio() > u.ratio() + FRESHER and not sim._estranged(a, u) \
			and a.pos.distance_to(u.pos) + (OTHER_ROOM if not sim.bp.together(a.pos, u.pos) else 0.0) < OUT_REACH))


## Metres nearer (below zero: further) an enemy seems because of the plan.
static func pull(sim: CombatSimulator, u: CombatUnit, m: CombatUnit, victim: CombatUnit) -> float:
	var p: float = 0.0
	if u.hero.has_trait("Reckless"):
		return p
	if u.ratio() < HURT and m.target == u.uid and float(u.special_cd.get("been_out", 0.0)) > 0.0:
		p -= 2.5                         # back in the fight, but not with the one who nearly had them
	if victim != null and victim.team == 0 and victim != u and victim.ratio() < HURT and u.ratio() > victim.ratio() + FRESHER and not sim._estranged(u, victim):
		p += 2.0 if plan_of(sim) == COVER else 0.0
		p += 2.0 if float(u.special_cd.get("covering", 0.0)) > 0.0 else 0.0
	if plan_of(sim) == FINISH:
		p += (1.0 - m.ratio()) * 2.0
	return p


## How far from the others somebody goes after an enemy.
static func leash(sim: CombatSimulator, usual: float) -> float:
	return usual * 0.4 if plan_of(sim) == CLOSE else usual
