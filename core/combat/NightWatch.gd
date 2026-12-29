class_name NightWatch extends RefCounted
## Infiltration: guards who can fail to see somebody, and people who can give the others away. CombatSimulator asks
## here when the blueprint has guards. Until the alarm nobody fights; after it the guards are ordinary monsters.
## sim.night is empty in every other fight, and so is unit.watch.

const DARK: float = 5.0                  # how far a guard sees somebody who stands in the dark
const LIT: float = 9.5                   # and somebody who stands by a fire
const UNDER_FLARE: float = 15.0
const CONE: float = 0.77                 # cosine of half the angle a guard sees
const CLOSE: float = 1.1                 # nobody stands this near a guard unnoticed
const SEES: float = 1.5                  # certainty a second, for somebody right in front of him
const WARY: float = 0.35                 # he stops and turns that way
const GOES: float = 0.7                  # he goes and looks
const HEARD_MOST: float = 0.85           # what is only heard never makes him sure
const COOLS: float = 0.10
const SHOUT: float = 1.6                 # seconds from being sure to the alarm. It can still be stopped
const SEARCH: float = 3.0
const TURN: float = 2.6                  # radians a second
const MUFFLED: float = 0.6               # a noise on the other side of the wall
const CREEP: float = 0.58                # share of their speed
const BLUNDER: float = 0.85              # the Reckless do not creep
const RUN: float = 1.15
const ORDER_TIME: float = 12.0           # an arrow in the dark: go there, and wait there
const AT_A_GUARD: float = 1.8            # an arrow that ends this near a guard means him
const QUIET_BLOW: Dictionary = {"dagger": 14.0, "fists": 13.0, "bow": 11.0, "crossbow": 11.0, "staff": 6.0, "wand": 6.0}      # against somebody who does not know
const QUIET_OTHER: float = 10.0
const LUNGE: float = 4.0                 # how near a guard has to be to be stopped before he shouts
const STEADY: float = 50.0               # Composure it takes to do that, or to throw a stone
const STONE_REACH: float = 9.0
const ALONE: float = 10.0                # fear, with no friend near in the dark
const INSIDE: float = 6.0                # and beyond the wall
const STARED_AT: float = 25.0            # and while a guard is making up his mind about them
const NERVE: float = 48.0                # in the dark people lose their nerve sooner
const ROOTED: float = 40.0               # whoever freezes stays there until somebody comes for them
const TOUCH: float = 1.3
const EDGE: float = 0.17                 # what every flare leaves behind in a guard
const PATIENCE: float = 7.0              # seconds they wait for a guard to look away
const HOLD_REACH: float = 5.5            # after an alarm: how near an enemy comes to whoever holds the gap


static func quiet(sim: CombatSimulator) -> bool:
	return not sim.night.is_empty() and float(sim.night["alarm"]) < 0.0


## What there is to do now, for the line at the top.
static func aim(sim: CombatSimulator) -> String:
	var n: Dictionary = sim.night
	if n["out"]:
		return "out of there" if quiet(sim) else "they are out. Everybody home"
	var held: bool = int(n["by"]) >= 0
	if not quiet(sim):
		return "they know. " + ("Get them to the door" if held else "The cage, or the door")
	if held:
		return "bring them to the door"
	return "the cage is open" if float(n["opened"]) >= 1.0 else "opening the cage, %d%%" % int(float(n["opened"]) * 100.0) if float(n["opened"]) > 0.0 else "get to the cage unseen"


## Seconds since the alarm, or -1.
static func since(sim: CombatSimulator) -> float:
	return sim.time - float(sim.night["alarm"]) if not sim.night.is_empty() and not quiet(sim) else -1.0


static func door(bp: FloorBlueprint) -> Vector2:
	return Vector2(0.9, bp.size.y / 2.0)


static func nerve(sim: CombatSimulator) -> float:
	return NERVE if quiet(sim) else 64.0


static func guards(sim: CombatSimulator) -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	if quiet(sim):
		for m: CombatUnit in sim.living(1):
			if not m.watch.is_empty():
				out.append(m)
	return out


static func beyond(sim: CombatSimulator, p: Vector2) -> bool:
	return sim.bp.room_of(p.x) == sim.bp.walls.size()


## 0 in the dark, 1 at the foot of a fire, 2 under a flare.
static func light_at(sim: CombatSimulator, p: Vector2) -> float:
	if float(sim.night["light_left"]) > 0.0 and p.distance_to(sim.night["light"]) < InterferenceController.FLARE_RADIUS * 1.5:
		return 2.0
	var most: float = 0.0
	for f: Vector3 in sim.bp.fires:
		most = maxf(most, 1.0 - p.distance_to(Vector2(f.x, f.y)) / f.z)
	return most


static func reach_at(sim: CombatSimulator, p: Vector2) -> float:
	var l: float = light_at(sim, p)
	return UNDER_FLARE if l > 1.0 else lerpf(DARK, LIT, l)


static func walled(bp: FloorBlueprint, a: Vector2, b: Vector2) -> bool:
	for w: Dictionary in bp.walls:
		var x: float = w["x"]
		if (a.x < x) == (b.x < x):
			continue
		var y: float = lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
		if y < float(w["gap_from"]) or y > float(w["gap_to"]):
			return true
	return false


## How plainly this guard has that spot in view, 0 to 1. slack widens it, for people judging where it is safe.
static func sight(sim: CombatSimulator, g: CombatUnit, p: Vector2, slack: float = 0.0) -> float:
	var v: Vector2 = p - g.pos
	var d: float = v.length()
	var far: float = reach_at(sim, p) + slack
	if d > far or walled(sim.bp, g.pos, p):
		return 0.0
	if d < CLOSE:
		return 1.0
	return 1.0 - 0.75 * d / far if g.facing.dot(v / d) > CONE - slack * 0.1 else 0.0


## How much of somebody there is to see: less of whoever stands still or has light feet.
static func figure(u: CombatUnit) -> float:
	var f: float = 0.55 if u.state != "walk" else 1.5 if u.panic > 0.0 else 1.25 if u.hero.has_trait("Reckless") else 1.0
	return f * clampf(1.15 - u.hero.dexterity * 0.01, 0.6, 1.1)


## How far away somebody can be heard, in metres.
static func loud(sim: CombatSimulator, u: CombatUnit) -> float:
	if u.panic > 0.0 and not u.flees:
		return 1.6                       # they cannot help it
	if u.state != "walk":
		return 1.6 if float(u.special_cd.get("at_cage", 0.0)) > 0.0 else 0.0
	return armour_noise(u.hero) + (5.0 if u.panic > 0.0 else 1.0) + (1.2 if u.hero.has_trait("Reckless") else 0.0) \
		+ (1.0 if sim._in_mud(u.pos) else 0.0) + (0.6 if u.uid == int(sim.night["by"]) else 0.0) + clampf((u.fear - 45.0) * 0.05, 0.0, 1.2)


static func armour_noise(h: HeroData) -> float:
	return h.armour_drag() * 20.0


static func menace(sim: CombatSimulator, u: CombatUnit) -> float:
	if not quiet(sim):
		return 0.0
	var m: float = INSIDE if beyond(sim, u.pos) else 0.0
	if not sim.living(0).any(func(a: CombatUnit) -> bool: return a != u and a.pos.distance_to(u.pos) < CombatSimulator.FRIEND_REACH):
		m += ALONE
	var stare: float = 0.0
	for g: CombatUnit in guards(sim):
		if int(g.watch["of"]) == u.uid:
			stare = maxf(stare, float(g.watch["sure"]))
	return m + stare * STARED_AT


# ------------------------------------------------------------------ the night itself

static func begin(sim: CombatSimulator) -> void:
	sim.night = {"alarm": -1.0, "why": "", "gave": "", "opened": 0.0, "by": -1, "at": sim.bp.cage_at, "out": false, "goes": -1,
		"light": Vector2.ZERO, "light_left": 0.0, "edge": 0.0}
	for row: Dictionary in sim.bp.guards:
		var first: Dictionary = row["stops"][int(row["from"])]
		var g: CombatUnit = sim._spawn(row["kind"], first["at"])
		g.watch = {"stops": row["stops"], "i": int(row["from"]), "look": 0, "left": float(row["left"]), "sure": 0.0, "mind": "calm", "at": g.pos, "of": -1, "why": ""}
		g.facing = Vector2.from_angle(deg_to_rad(float(first["looks"][0][0])))


static func tick(sim: CombatSimulator, dt: float) -> void:
	var n: Dictionary = sim.night
	n["light_left"] = maxf(0.0, float(n["light_left"]) - dt)
	if quiet(sim) and sim.time >= sim.bp.time_limit_sec:
		raise(sim, null, "dawn")
	var by: CombatUnit = sim.unit(int(n["by"]))
	if by != null and not n["out"]:
		if not by.active() or by.panic > 0.0:
			n["by"] = -1                 # let go of. They stand where they were left
		else:
			n["at"] = (n["at"] as Vector2).move_toward(by.pos - by.facing * 0.75, by.speed * 1.5 * dt)
	var goes: CombatUnit = sim.unit(int(n["goes"]))
	if goes == null or not goes.active() or goes.panic > 0.0:
		_choose(sim)


## Who goes in: light feet and a steady head, or whoever is in there already.
static func _choose(sim: CombatSimulator) -> void:
	var best: CombatUnit = null
	var top: float = -INF
	for u: CombatUnit in sim.living(0):
		var s: float = u.hero.dexterity + u.hero.composure * 0.15 - armour_noise(u.hero) * 6.0 - u.fear * 0.15 \
			- (8.0 if u.hero.has_trait("Reckless") else 0.0) + (12.0 if beyond(sim, u.pos) else 0.0)
		if u.panic <= 0.0 and s > top:
			top = s
			best = u
	sim.night["goes"] = best.uid if best != null else -1


## A blow or iron. A guard is never sure of what he only heard.
static func hear(sim: CombatSimulator, at: Vector2, far: float) -> void:
	for g: CombatUnit in guards(sim):
		if g.pos.distance_to(at) < far * (MUFFLED if walled(sim.bp, g.pos, at) else 1.0):
			_draw_eye(g, at, "noise")


static func _draw_eye(g: CombatUnit, at: Vector2, why: String) -> void:
	if g.watch["mind"] != "shout":
		g.watch.merge({"sure": GOES, "at": at, "of": -1, "why": why, "mind": "calm"}, true)


## A flare, or the portal. Nobody on this floor misses it, and afterwards they stay half awake.
static func shine(sim: CombatSimulator, at: Vector2) -> void:
	sim.night["light"] = at
	sim.night["light_left"] = InterferenceController.FLARE_TIME
	sim.night["edge"] = minf(WARY - 0.01, float(sim.night["edge"]) + EDGE)
	for g: CombatUnit in guards(sim):
		_draw_eye(g, at, "light")


static func raise(sim: CombatSimulator, who: CombatUnit, why: String) -> void:
	if not quiet(sim):
		return
	sim.night["alarm"] = sim.time
	sim.night["why"] = why
	sim.night["gave"] = who.hero.hero_id if who != null else ""
	sim.events.append({"t": "alarm", "why": why})
	sim.timeline.append({"at": sim.time, "kind": "alarm", "why": why, "hero": sim.night["gave"], "name": who.label if who != null else ""})
	for u: CombatUnit in sim.living(0):
		u.hero.add_stress(6.0)
		u.panic = minf(u.panic, 3.0)     # there is nothing left to be quiet for


static func ending(sim: CombatSimulator) -> String:
	if sim.night["out"]:
		return "clear"
	return "evacuated" if sim.units.any(func(u: CombatUnit) -> bool: return u.gone) else "wipe"


# ------------------------------------------------------------------ guards

## True while this one is only a guard. After the alarm he fights like any other of his kind.
static func think_guard(sim: CombatSimulator, g: CombatUnit, dt: float) -> bool:
	if g.watch.is_empty() or not quiet(sim):
		return false
	var w: Dictionary = g.watch
	_notice(sim, g, dt)
	var sure: float = w["sure"]
	if w["mind"] != "shout" and sure >= 1.0:
		w["mind"] = "shout"
		w["left"] = SHOUT
	w["left"] = float(w["left"]) - (dt if w["mind"] != "calm" else 0.0)
	match str(w["mind"]):
		"shout":
			_tag(g, "Shouts")
			sim._face(g, w["at"])
			g.set_state("block")
			if float(w["left"]) <= 0.0:
				raise(sim, sim.unit(int(w["of"])), w["why"])
		"calm":
			if sure >= WARY:
				w["mind"] = "wary"
				w["left"] = 1.8
			else:
				_on_his_round(sim, g, dt)
		"wary":
			_tag(g, "Hears something" if w["why"] == "noise" else "Sees something")
			g.set_state("idle")
			_turn(g, (w["at"] as Vector2) - g.pos, dt)
			if sure >= GOES:
				w["mind"] = "goes"
				w["left"] = 9.0
			elif float(w["left"]) <= 0.0 and sure < WARY:
				_back_to_it(w)
		"goes":
			_tag(g, "Goes to look")
			if g.pos.distance_to(w["at"]) > 0.9 and float(w["left"]) > 0.0:
				if _turn(g, (w["at"] as Vector2) - g.pos, dt):
					sim._walk(g, w["at"], dt, 0.75)
			else:
				w["mind"] = "searches"
				w["left"] = SEARCH
		"searches":
			_tag(g, "Goes to look")
			g.set_state("idle")
			g.facing = g.facing.rotated((1.7 if float(w["left"]) > SEARCH * 0.6 else -1.9) * dt)
			if float(w["left"]) <= 0.0:
				w["sure"] = sim.night["edge"]
				_back_to_it(w)
	return true


static func _back_to_it(w: Dictionary) -> void:
	w.merge({"mind": "calm", "of": -1, "left": 0.0, "look": 99}, true)      # on to the next stop


static func _tag(g: CombatUnit, text: String) -> void:
	g.tag = text
	g.tag_left = 0.3


## Turns him that way. True once he looks there.
static func _turn(g: CombatUnit, to: Vector2, dt: float) -> bool:
	if to.length() < 0.05:
		return true
	var off: float = g.facing.angle_to(to)
	g.facing = g.facing.rotated(clampf(off, -TURN * dt, TURN * dt)).normalized()
	return absf(off) < 0.12


## From stop to stop, looking the same ways each time, so that somebody who watches him can learn it.
static func _on_his_round(sim: CombatSimulator, g: CombatUnit, dt: float) -> void:
	var w: Dictionary = g.watch
	var stop: Dictionary = w["stops"][int(w["i"])]
	g.set_state("idle" if g.pos.distance_to(stop["at"]) <= 0.35 else g.state)
	if g.pos.distance_to(stop["at"]) > 0.35:
		if _turn(g, _next(sim, g, stop["at"]) - g.pos, dt):
			sim._walk(g, stop["at"], dt, 0.55)
		return
	var looks: Array = stop["looks"]
	if int(w["look"]) < looks.size():
		if _turn(g, Vector2.from_angle(deg_to_rad(float(looks[int(w["look"])][0]))), dt):
			w["left"] = float(w["left"]) - dt
			if float(w["left"]) <= 0.0:
				w["look"] = int(w["look"]) + 1
				w["left"] = float(looks[int(w["look"])][1]) if int(w["look"]) < looks.size() else 0.0
		return
	w["i"] = (int(w["i"]) + 1) % (w["stops"] as Array).size()
	w["look"] = 0
	w["left"] = float(w["stops"][int(w["i"])]["looks"][0][1])


static func _next(sim: CombatSimulator, u: CombatUnit, to: Vector2) -> Vector2:
	var path: Array[Vector2] = sim.bp.route(u.pos, to)
	return path[0] if not path.is_empty() else to


static func _notice(sim: CombatSimulator, g: CombatUnit, dt: float) -> void:
	var w: Dictionary = g.watch
	if w["mind"] == "shout":
		return
	var best: float = 0.0
	var of: CombatUnit = null
	var heard: float = 0.0
	var from: CombatUnit = null
	for h: CombatUnit in sim.living(0):
		var s: float = sight(sim, g, h.pos) * figure(h)
		if s > best:
			best = s
			of = h
		var far: float = loud(sim, h) * (MUFFLED if walled(sim.bp, g.pos, h.pos) else 1.0)
		var d: float = g.pos.distance_to(h.pos)
		if d < far and 1.0 - d / far > heard:
			heard = 1.0 - d / far
			from = h
	if of != null:
		w.merge({"sure": minf(1.0, float(w["sure"]) + best * SEES * dt), "at": of.pos, "of": of.uid, "why": "sight"}, true)
		_stone(sim, g, of)
		return
	for b: CombatUnit in sim.units:
		if b.dead and sight(sim, g, b.pos) > 0.0:
			w.merge({"sure": minf(1.0, float(w["sure"]) + 0.8 * dt), "at": b.pos, "of": -1, "why": "body"}, true)
			return
	if from != null:
		w.merge({"sure": maxf(float(w["sure"]), minf(HEARD_MOST, float(w["sure"]) + (0.3 + heard * 0.9) * dt)), "at": from.pos, "of": from.uid, "why": "noise"}, true)
	elif w["mind"] in ["calm", "wary"]:
		w["sure"] = maxf(float(sim.night["edge"]), float(w["sure"]) - COOLS * dt)


## Somebody with a steady hand throws a stone when a guard is about to be sure of a friend. Once a night each.
static func _stone(sim: CombatSimulator, g: CombatUnit, seen: CombatUnit) -> void:
	if float(g.watch["sure"]) < 0.6:
		return
	for a: CombatUnit in sim.living(0):
		if a == seen or a.watch.has("stone") or a.panic > 0.0 or a.hero.composure < STEADY or a.hero.has_trait("Reckless") or sim._estranged(a, seen) \
				or a.pos.distance_to(g.pos) > STONE_REACH or sight(sim, g, a.pos) > 0.0 or a.fear > NERVE:
			continue
		a.watch["stone"] = true
		_draw_eye(g, (g.pos + (g.pos - seen.pos).normalized() * 4.5).clamp(Vector2(1, 1), sim.bp.size - Vector2(1, 1)), "noise")
		sim._callout(a, "stone", {"friend": seen.label})
		return


# ------------------------------------------------------------------ the squad

## What an arrow means in the dark: go there and wait there. One that ends at a guard means him.
static func ordered(sim: CombatSimulator, u: CombatUnit, goal: Vector2) -> void:
	if not quiet(sim):
		return
	u.order_left = ORDER_TIME
	u.watch["prey"] = -1
	for g: CombatUnit in guards(sim):
		if g.pos.distance_to(goal) < AT_A_GUARD:
			u.watch["prey"] = g.uid
	if beyond(sim, goal) and int(sim.night["by"]) < 0 and int(u.watch["prey"]) < 0:
		sim.night["goes"] = u.uid


## True when the night, and not the fight, decides what this person does now.
static func think_hero(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if not quiet(sim):
		return _after_the_alarm(sim, u, dt)
	for g: CombatUnit in guards(sim):
		if g.watch["mind"] == "shout" and g.pos.distance_to(u.pos) < LUNGE and not walled(sim.bp, g.pos, u.pos) and u.hero.composure >= STEADY:
			_at_him(sim, u, g, dt)
			return true
	if _hands_on(sim, u, dt):
		return true
	if u.order_left > 0.0:
		_obey(sim, u, dt)
	elif not _for_a_friend(sim, u, dt):
		var goal: Vector2 = _own_goal(sim, u)
		if goal == door(sim.bp) and u.pos.distance_to(goal) < 1.0:
			_leave(sim, u)
		else:
			_creep(sim, u, goal, dt)
	return true


static func _obey(sim: CombatSimulator, u: CombatUnit, dt: float) -> void:
	var prey: CombatUnit = sim.unit(int(u.watch.get("prey", -1)))
	if prey != null and prey.active():
		_at_him(sim, u, prey, dt)
	elif prey != null:
		u.order_left = 0.0               # done. Back to what they were doing
	elif not _sent_home(sim, u):
		if u.pos.distance_to(u.order_pos) > 0.6:
			sim._walk(u, u.order_pos, dt, pace(u))
		else:
			u.set_state("idle")


## An arrow to the door sends somebody home.
static func _sent_home(sim: CombatSimulator, u: CombatUnit) -> bool:
	if u.order_pos.distance_to(door(sim.bp)) > 1.6 or u.pos.distance_to(door(sim.bp)) > 1.6:
		return false
	_leave(sim, u)
	return true


static func pace(u: CombatUnit) -> float:
	return BLUNDER if u.hero.has_trait("Reckless") else CREEP


## Up behind a guard and down with him. A big one takes two.
static func _at_him(sim: CombatSimulator, u: CombatUnit, g: CombatUnit, dt: float) -> void:
	var knew: bool = g.watch["mind"] == "shout"
	var near: float = 5.5 if u.style == "ranged" else 1.5
	if u.pos.distance_to(g.pos) - g.radius > near or walled(sim.bp, u.pos, g.pos):
		if knew:
			sim._walk(u, g.pos, dt, 1.5)
		else:
			_step(sim, u, g.pos - g.facing * 0.8, dt, 0.35)
		return
	sim._face(u, g.pos)
	if u.cooldown > 0.0:
		return
	u.cooldown = u.interval * 0.6
	u.set_state(u.swing, true)
	var kind: String = CombatSimulator.hand_kind(u)
	sim._strike(u, g, float(QUIET_BLOW.get(kind, QUIET_OTHER)) * (0.6 if knew else 1.0))
	if not g.active():
		sim.timeline.append({"at": sim.time, "kind": "silenced", "hero": u.hero.hero_id, "name": u.label})
	elif not knew:                       # not enough, and now he knows
		g.watch.merge({"mind": "shout", "left": SHOUT, "sure": 1.0, "of": u.uid, "at": u.pos, "why": "sight"}, true)
	hear(sim, g.pos, 1.5 if kind in ["dagger", "bow", "crossbow", "fists"] else 3.0)


## At the cage, or beside whoever came out of it.
static func _hands_on(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	var n: Dictionary = sim.night
	if int(n["by"]) >= 0 or n["out"]:
		return false
	if float(n["opened"]) >= 1.0:
		if u.pos.distance_to(n["at"]) <= TOUCH:
			n["by"] = u.uid
			n["goes"] = u.uid
			u.order_left = 0.0
		return false
	if u.pos.distance_to(sim.bp.cage) > 0.9 or spotted(sim, u.pos) > 0.0 and not u.hero.has_trait("Reckless"):
		return false
	u.special_cd["at_cage"] = 0.3
	sim._face(u, sim.bp.cage_at)
	u.set_state("block")
	n["opened"] = minf(1.0, float(n["opened"]) + (0.7 + u.hero.dexterity * 0.02) / sim.bp.cage_time * dt)
	if float(n["opened"]) >= 1.0:
		n["at"] = sim.bp.cage
		sim.timeline.append({"at": sim.time, "kind": "cage", "hero": u.hero.hero_id, "name": u.label})
	return true


## Whoever froze in the dark does not come back alone. Somebody who loves them goes, or somebody made that way.
static func _for_a_friend(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if u.uid == int(sim.night["by"]):
		return false
	for a: CombatUnit in sim.living(0):
		if a == u or a.panic <= 0.0 or a.flees or sim._estranged(u, a):
			continue
		if u.pos.distance_to(a.pos) < TOUCH:
			a.panic = 0.0
			a.special_cd["steady"] = 8.0
			if a.saved_by == "":
				a.saved_by = u.hero.hero_id
			sim._callout(u, "fetch", {"friend": a.label})
			sim.timeline.append({"at": sim.time, "kind": "fetched", "hero": u.hero.hero_id, "name": u.label, "friend": a.label})
			return true
		if not (sim._dear(u, a.hero.hero_id) or u.hero.has_trait("Protective") or u.hero.composure >= 60.0) \
				or sim.living(0).any(func(o: CombatUnit) -> bool: return o != u and int(o.watch.get("fetches", -1)) == a.uid):
			continue
		if int(u.watch.get("fetches", -1)) != a.uid:
			u.watch["fetches"] = a.uid
			sim._callout(u, "go_back", {"friend": a.label})
		_creep(sim, u, a.pos, dt)
		return true
	u.watch["fetches"] = -1
	return false


## Without an order: one goes in, whoever loves them goes too, the others wait in the dark at the wall.
static func _own_goal(sim: CombatSimulator, u: CombatUnit) -> Vector2:
	var n: Dictionary = sim.night
	if u.uid == int(n["by"]) or n["out"] or _coming_home(sim):
		return door(sim.bp)
	if u.uid == int(n["goes"]):
		return n["at"] if float(n["opened"]) >= 1.0 else sim.bp.cage
	var lead: CombatUnit = sim.unit(int(n["goes"]))
	if lead != null and (beyond(sim, u.pos) or sim._dear(u, lead.hero.hero_id)):
		return lead.pos - lead.facing * 1.9 + Vector2(0, 0.8 if u.uid % 2 == 0 else -0.8)
	var wall: Dictionary = sim.bp.walls[0]      # beside the opening, where nobody inside can see them
	return Vector2(float(wall["x"]) - 1.3 - 1.2 * (u.uid % 2), minf(float(wall["gap_to"]) + 0.8 + u.uid * 0.75, sim.bp.size.y - 0.9))


## The captive is on this side of the wall, held by the hand.
static func _coming_home(sim: CombatSimulator) -> bool:
	return int(sim.night["by"]) >= 0 and sim.bp.room_of((sim.night["at"] as Vector2).x) == 0


## Through the door. Nobody goes home before somebody they love, unless they are sent.
static func _leave(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.uid != int(sim.night["by"]) and u.order_left <= 0.0 and sim.time < sim.bp.time_limit_sec \
			and sim.living(0).any(func(a: CombatUnit) -> bool: return a != u and sim._dear(u, a.hero.hero_id) and a.pos.distance_to(u.pos) > 3.0):
		u.set_state("idle")
		return
	u.gone = true
	sim.events.append({"t": "escape", "uid": u.uid})
	if u.uid == int(sim.night["by"]):
		sim.night["out"] = true


## How plainly any guard has that spot in view. People leave themselves a little room.
static func spotted(sim: CombatSimulator, p: Vector2, slack: float = 0.0) -> float:
	var most: float = 0.0
	for g: CombatUnit in guards(sim):
		most = maxf(most, maxf(sight(sim, g, p, slack), 0.6 - g.pos.distance_to(p) * 0.3))
	return most


static func patience(u: CombatUnit) -> float:
	return 0.0 if u.hero.has_trait("Reckless") else PATIENCE + u.hero.composure * 0.12 + (4.0 if u.hero.has_trait("Cautious") else 0.0)


## Goes there out of sight, and waits for a guard to look away. Nobody waits for ever.
static func _creep(sim: CombatSimulator, u: CombatUnit, goal: Vector2, dt: float) -> void:
	if u.pos.distance_to(goal) < 0.45 and spotted(sim, u.pos) <= 0.0:
		u.set_state("idle")
		u.watch["waits"] = 0.0
		return
	_step(sim, u, goal, dt, 0.9 if float(u.watch.get("waits", 0.0)) > patience(u) else 0.0)


## One step towards goal, round whatever is being watched. dares: how plainly they may be seen and still go on.
static func _step(sim: CombatSimulator, u: CombatUnit, goal: Vector2, dt: float, dares: float) -> void:
	var w: Dictionary = u.watch
	w["think"] = float(w.get("think", 0.0)) - dt
	if float(w["think"]) <= 0.0:
		w["think"] = 0.25
		var next: Vector2 = _next(sim, u, goal)
		var ahead: Vector2 = (next - u.pos).normalized()
		var stride: float = clampf(next.distance_to(u.pos), 0.4, 1.3)
		var top: float = INF
		var risk: float = 0.0
		var back: bool = false
		for a: float in [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, PI]:
			var dir: Vector2 = ahead.rotated(a)
			var p: Vector2 = (u.pos + dir * stride).clamp(Vector2(0.6, 0.6), sim.bp.size - Vector2(0.6, 0.6))
			if walled(sim.bp, u.pos, p) or p.distance_to(u.pos) < 0.3:
				continue
			var seen: float = spotted(sim, p, 0.6)
			var cost: float = absf(a) * 0.8 + seen * (2.0 if dares > 0.0 else 8.0) + light_at(sim, p) * 0.8 + (0.4 if sim._in_mud(p) else 0.0)
			if cost < top:
				top = cost
				risk = seen
				back = absf(a) > 1.5
				w["dir"] = dir
		w["stop"] = top == INF or spotted(sim, u.pos) <= 0.0 and (back or risk > dares)
	if w["stop"]:
		w["waits"] = float(w.get("waits", 0.0)) + dt
		u.set_state("idle")
		return
	w["waits"] = maxf(0.0, float(w.get("waits", 0.0)) - dt * 3.0)
	sim._walk(u, u.pos + (w["dir"] as Vector2) * 1.2, dt, pace(u))


# ------------------------------------------------------------------ once they know

## Whoever has the captive runs for the door. The others hold the gap, and somebody who loves whoever is still inside
## goes in after them. False when they should simply fight.
static func _after_the_alarm(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	var n: Dictionary = sim.night
	if u.order_left > 0.0:
		return _sent_home(sim, u)
	var foes: Array[CombatUnit] = sim.living(1)
	var near: CombatUnit = sim._nearest(u.pos, foes)
	var gap: float = near.pos.distance_to(u.pos) if near != null else INF
	if gap > 2.5 and _hands_on(sim, u, dt):
		return true
	if u.uid == int(n["by"]):
		return _run_for(sim, u, door(sim.bp), dt)
	if n["out"] or _coming_home(sim) or sim.time >= sim.bp.time_limit_sec:
		if gap < 4.0:
			return false
		return gap > 6.0 and sim._go_back(u, dt, false) or _run_for(sim, u, door(sim.bp), dt)
	if foes.is_empty():
		return _run_for(sim, u, _own_goal(sim, u), dt)
	var lead: CombatUnit = sim.unit(int(n["goes"]))
	if u == lead and beyond(sim, u.pos) and gap > 5.0:
		return _run_for(sim, u, n["at"] if float(n["opened"]) >= 1.0 else sim.bp.cage, dt)
	if lead != null and u != lead and lead.active() and beyond(sim, lead.pos) and (sim._dear(u, lead.hero.hero_id) or u.hero.has_trait("Protective") or u.hero.has_trait("Reckless")):
		if not u.watch.has("went_in"):
			u.watch["went_in"] = true
			sim._callout(u, "goes_in", {"friend": lead.label})
			sim.timeline.append({"at": sim.time, "kind": "went_in", "hero": u.hero.hero_id, "name": u.label, "friend": lead.label})
		return gap > 3.0 and u.pos.distance_to(lead.pos) > 2.5 and _run_for(sim, u, lead.pos, dt)
	var wall: Dictionary = sim.bp.walls[0]
	var post: Vector2 = Vector2(float(wall["x"]) - 3.0, (float(wall["gap_from"]) + float(wall["gap_to"])) / 2.0) + sim._formation_place(u) * 0.8
	if beyond(sim, u.pos):
		return gap > 2.0 and _run_for(sim, u, post, dt)
	return near.pos.distance_to(post) > HOLD_REACH + (0.0 if u.style == "melee" else u.reach * 0.5) and _run_for(sim, u, post, dt)


static func _run_for(sim: CombatSimulator, u: CombatUnit, goal: Vector2, dt: float) -> bool:
	if goal == door(sim.bp) and u.pos.distance_to(goal) < 1.0:
		_leave(sim, u)
	elif u.pos.distance_to(goal) > 0.5:
		sim._walk(u, goal, dt, RUN * (0.9 if u.uid == int(sim.night["by"]) else 1.0))
	else:
		u.set_state("idle")
	return true
