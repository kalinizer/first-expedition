class_name Twists extends RefCounted
## What is wrong with a floor, beside who lives there: one thing that is no number. A bell, a bridge that holds three, water that rises.
## Every account has its own, the same each time it goes up, so a lost floor can be thought about. data/twists.json has words and numbers.
## Only the first way up of a floor to explore, see Wilds; such a floor has no Turn, and a Surprise or a WayBack only
## where the two do not get in each other's way, see "beside".
## CombatSimulator asks. It lies in sim.twist, empty everywhere else: {kind, state "far"|"on"|"done", at, two, room, t, n, uid, who, out, late, told}.

const FAR: String = "far"
const ON: String = "on"
const DONE: String = "done"
const QUIET: String = "nobody"                       # the one that is never announced
const BRINGS_MOST: int = 6
const PASSED: float = 6.0                             # seconds of quiet at the end before somebody thinks of what they ran past

static var asked: String = ""                        # and one that wants to look at a certain one
static var resting: bool = false                     # a test that wants a floor as plain as it used to be


static func table() -> Dictionary:
	return Tables.table("twists")


static func row(sim: CombatSimulator) -> Dictionary:
	return table()["kinds"][sim.twist["kind"]]


static func has(sim: CombatSimulator, kind: String) -> bool:
	return not sim.twist.is_empty() and sim.twist["kind"] == kind


## And under way.
static func on(sim: CombatSimulator, kind: String) -> bool:
	return has(sim, kind) and sim.twist["state"] == ON


# ------------------------------------------------------------------ which floor has which

## The one of this floor, or "". A pack of cards: no kind comes twice before all that can have been dealt.
static func of(root: int, floor_num: int) -> String:
	if asked != "":
		return asked
	var t: Dictionary = table()
	var left: Array = []
	for f: int in range(int(t["from_floor"]), floor_num + 1):
		var row_of: Dictionary = Tables.table("floors_1_20")["floors"].get(str(f), {})
		if row_of.is_empty() or row_of["mode"] != "Annihilation":
			continue
		var rng: DeterministicStream = DeterministicStream.derive(root, "TWIST", f)
		if f > int(t["always_to"]) and not rng.chance(float(t["share"])):
			if f == floor_num:
				return ""
			continue
		if left.is_empty():
			left = (t["kinds"] as Dictionary).keys()
		var can: Array = left.filter(func(k: String) -> bool: return int(t["kinds"][k]["from"]) <= f)
		if can.is_empty():
			if f == floor_num:
				return ""
			continue
		var got: String = rng.pick(can)
		left.erase(got)
		if f == floor_num:
			return got
	return ""


## What stands at the door for whoever has been in there before, or "".
static func known(s: GameSession, floor_num: int) -> String:
	var kind: String = str((s.hearth.get("twists", {}) as Dictionary).get(str(floor_num), ""))
	if kind == "" or not (table()["kinds"] as Dictionary).has(kind) or floor_num <= s.floors_cleared:
		return ""
	var says: String = str(table()["kinds"][kind]["knows"])
	return str(table()["known"]).format({"knows": says}) if says != "" else ""


static func lay(s: GameSession, mission: String) -> void:
	var sim: CombatSimulator = s.raid
	if resting or not bool(table()["on"]) or not Explore.on(sim) or mission != "" or sim.bp.patrol or sim.taken.has("held") or sim.front != null:
		return
	var kind: String = of(s.root, sim.bp.floor_number)
	sim.tour["knows"] = (s.hearth.get("twists", {}) as Dictionary).get(str(sim.bp.floor_number), "") == kind and kind != ""
	if kind != "":
		put(sim, kind, DeterministicStream.derive(s.root, "TWIST", -sim.bp.floor_number))
	if not sim.twist.is_empty() and kind != QUIET:
		(s.hearth.get_or_add("twists", {}) as Dictionary)[str(sim.bp.floor_number)] = kind


## Finds its place on this ground. Leaves nothing where there is none for it.
static func put(sim: CombatSimulator, kind: String, rng: DeterministicStream) -> void:
	var bp: FloorBlueprint = sim.bp
	var way: Array[int] = Wilds.way(bp)
	var goal: Vector2 = bp.objective_point()
	var q: Dictionary = {"kind": kind, "state": FAR, "at": goal, "two": goal, "room": bp.goal_room, "t": 0.0, "n": 0, "uid": -1, "who": -1, "out": [], "late": [], "told": 0}
	var mids: Array = way.slice(1, -1)
	match kind:
		"bell", "runner":
			pass
		"bridge", "gives":
			var at: Vector2 = _on_the_way(sim, 0.35 if kind == "gives" else 0.5, kind == "bridge")
			if at == Vector2.INF:
				return
			q["at"] = at
			q["room"] = bp.room_of(at)
		"two":                       # the two that are farthest from each other, and neither is where they come in
			var best: float = 0.0
			for a: int in bp.rooms.size():
				for b: int in range(a + 1, bp.rooms.size()):
					if a != bp.start_room and b != bp.start_room and bp.land.metres(bp.land.sites[a], bp.land.sites[b]) > best:
						best = bp.land.metres(bp.land.sites[a], bp.land.sites[b])
						q["at"] = bp.land.sites[a]
						q["two"] = bp.land.sites[b]
			if best <= 0.0:
				return
			q["state"] = ON
			q["t"] = float(table()["kinds"]["two"]["every"])
			q["late"] = [float(table()["kinds"]["two"]["holds"]), float(table()["kinds"]["two"]["holds"])]
		"plate":                     # the door stands before the goal, and the plate as far from it as the land allows
			var far: float = 0.0
			for r: int in bp.rooms.size():
				if r != bp.start_room and r != bp.goal_room and bp.land.metres(bp.land.sites[r], goal) > far:
					far = bp.land.metres(bp.land.sites[r], goal)
					q["at"] = bp.land.sites[r]
					q["room"] = r
			if far <= 0.0:
				return
			q["two"] = _before(sim, goal, 7.0)
		"water":
			bp.water = maxf(bp.water, 0.02)          # so that there is water to rise
			q["n"] = bp.water
			q["state"] = ON
		"lamp":
			q["state"] = ON
			q["at"] = bp.spawn_point()
		"bare":
			if mids.is_empty():
				mids = [bp.goal_room]
			q["room"] = mids[0]
			q["at"] = Wilds.spot(bp, q["room"], 1.0, rng)
			q["state"] = ON
		"heavy", "guide", "merchant":
			if mids.is_empty():
				return
			q["room"] = mids[mids.size() / 2] if kind != "guide" else mids[0]
			q["at"] = Wilds.spot(bp, q["room"], 1.2, rng)
		"watcher":
			if mids.is_empty():
				return
			q["at"] = bp.land.sites[mids[mids.size() / 2]]
			q["room"] = mids[mids.size() / 2]
		QUIET:
			bp.enemy_squad_definitions.clear()
			sim.tour["order"] = []
			sim.next_wave = 0
		"ears", "fog", "asleep", "late", "wind":
			q["state"] = ON
	sim.twist = q
	if kind == "bare":
		for u: CombatUnit in sim.in_it(0):
			u.special_cd["bare"] = 1.0
			sim._refresh(u)


## Whether something else may happen on the same floor: what takes the squad by the hand leaves room for nothing beside it.
static func leaves_room(sim: CombatSimulator, what: String) -> bool:
	return sim.twist.is_empty() or (table()["beside"][what] as Array).has(sim.twist["kind"])


## What a saved fight has changed about its ground, which was drawn anew.
static func restore(sim: CombatSimulator) -> void:
	if sim.twist.is_empty():
		return
	if has(sim, "water"):
		sim.bp.water = maxf(0.02, float(sim.twist["n"]) * float(row(sim)["deep"]))
	if has(sim, "bridge") and sim.twist["state"] == DONE or has(sim, "gives") and sim.twist["state"] == DONE:
		_hole(sim)
	if has(sim, QUIET):
		sim.bp.enemy_squad_definitions.clear()


## A point of the way from the entrance to the goal; narrow: where there is least room beside it.
static func _on_the_way(sim: CombatSimulator, part: float, narrow: bool) -> Vector2:
	var bp: FloorBlueprint = sim.bp
	var way: Array[Vector2] = bp.land.walk(bp.spawn_point(), bp.objective_point())
	var fit: Array = way.filter(func(p: Vector2) -> bool: return p.distance_to(bp.spawn_point()) > 7.0 and p.distance_to(bp.objective_point()) > 6.0)
	if fit.is_empty():
		return Vector2.INF
	var best: Vector2 = fit[int((fit.size() - 1) * part)]
	if narrow:
		var least: int = 99
		for p: Vector2 in fit:
			var free: int = range(12).filter(func(i: int) -> bool: return bp.land.passes(p, p + Vector2.from_angle(TAU * i / 12.0) * 3.0)).size()
			if free < least:
				least = free
				best = p
	return best


## The last point of the way in that is still so many metres from there.
static func _before(sim: CombatSimulator, to: Vector2, far: float) -> Vector2:
	var out: Vector2 = sim.bp.spawn_point()
	for p: Vector2 in sim.bp.land.walk(sim.bp.spawn_point(), to):
		if p.distance_to(to) < far:
			break
		out = p
	return out


# ------------------------------------------------------------------ what happens

static func _tell(sim: CombatSimulator, key: String, words: Dictionary = {}, good: bool = false) -> void:
	var line: String = str(row(sim).get(key, "")).format(words)
	if line != "":
		sim.events.append({"t": "turned" if good else "turn", "kind": sim.twist["kind"], "at": sim.twist["at"], "line": line})


## It shows, once.
static func _begins(sim: CombatSimulator, words: Dictionary = {}) -> void:
	if int(sim.twist["told"]) > 0:
		return
	sim.twist["told"] = 1
	sim.twist["state"] = ON
	_tell(sim, "said", words)
	sim.timeline.append({"at": sim.time, "kind": "twist", "what": sim.twist["kind"]})


static func _over(sim: CombatSimulator, key: String = "won") -> void:
	sim.twist["state"] = DONE
	_tell(sim, key, {}, true)


static func _somebody(sim: CombatSimulator, at: Vector2, near: float, sees: bool = true) -> CombatUnit:
	var best: CombatUnit = null
	for u: CombatUnit in sim.in_it(0):
		if u.pos.distance_to(at) <= near and (not sees or sim.bp.sees(u.pos, at)) and (best == null or u.pos.distance_to(at) < best.pos.distance_to(at)):
			best = u
	return best


## Some of those who live here, in front of whoever they have heard.
static func _bring(sim: CombatSimulator, how_many: int, at: Vector2) -> void:
	var kinds: Array = []
	for w: Dictionary in sim.bp.enemy_squad_definitions:
		for u: Dictionary in w["units"]:
			if not bool(MonsterFactory.row(u["kind"]).get("boss", false)) and u["kind"] != "egg" and float(MonsterFactory.row(u["kind"]).get("speed", 1.0)) > 0.0:
				kinds.append(u["kind"])
	if kinds.is_empty():
		return
	var from: Vector2 = sim.bp.land.beside(at, sim.bp.objective_point())
	for i: int in mini(how_many, BRINGS_MOST):
		var m: CombatUnit = sim._spawn(str(kinds[(i * 3 + int(sim.time)) % kinds.size()]), sim.bp.land.beside(from + Vector2.from_angle(TAU * i / 5.0) * 1.3, from))
		m.band = sim.bp.enemy_squad_definitions.size()
	sim.quiet = 0.0


## A place out of sight of them but not out of reach, on the far side.
static func _from_there(sim: CombatSimulator, to: Vector2) -> Vector2:
	var out: Vector2 = to
	for p: Vector2 in sim.bp.land.walk(to, sim.bp.objective_point() if to.distance_to(sim.bp.objective_point()) > 9.0 else sim.bp.spawn_point()):
		out = p
		if p.distance_to(to) > 9.0:
			break
	return out


static func _band(sim: CombatSimulator) -> int:
	var most: int = 2
	for w: Dictionary in sim.bp.enemy_squad_definitions:
		most = maxi(most, (w["units"] as Array).size())
	return most


static func tick(sim: CombatSimulator, dt: float) -> void:
	if sim.twist.is_empty() or sim.ctl.evac_called or sim.outcome != "" or sim.in_it(0).is_empty():
		return
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if int(q["told"]) == 0 and q["state"] == ON and sim.time > 2.5 and q["kind"] != "asleep":
		_begins(sim)
	match q["kind"]:
		"bell":
			_bell(sim, dt)
		"lamp":
			_lamp(sim)
		"bridge":
			_bridge(sim, dt)
		"ears":
			q["n"] = maxf(0.0, float(q["n"]) - float(r["fades"]) * dt)
		"water":
			_water(sim, dt)
		"plate":
			_plate(sim, dt)
		"fog":
			for o: Dictionary in (q["late"] as Array).duplicate():
				o["left"] = float(o["left"]) - dt
				if float(o["left"]) <= 0.0:
					(q["late"] as Array).erase(o)
					_arrives(sim, o)
		"watcher":
			_watcher(sim, dt)
		"gives":
			_weak(sim, dt)
		"guide":
			_guide(sim, dt)
		"asleep":
			_asleep(sim)
		"bare":
			for u: CombatUnit in sim.in_it(0):
				if u.special_cd.has("bare") and u.pos.distance_to(q["at"]) < 1.6:
					u.special_cd.erase("bare")
					sim._refresh(u)
					sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": "%s: %s" % [u.label, r["got"]]})
			if q["state"] == ON and not sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.special_cd.has("bare")):
				_over(sim)
		"two":
			_two(sim, dt)
		"runner":
			_runner(sim, dt)
		"late":
			_late(sim)
		"merchant":
			if q["state"] == FAR and _somebody(sim, q["at"], Explore.EYES) != null:
				_begins(sim)
			elif q["state"] == ON and int(q["told"]) == 1 and _somebody(sim, q["at"], float(r["near"])) != null:
				q["told"] = 2
				_tell(sim, "met", {}, true)
		"heavy":
			_heavy(sim)
		QUIET:
			if q["state"] == FAR and (sim.tour["looked"] as Array).has(sim.bp.goal_room):
				q["state"] = DONE
				sim.events.append({"t": "callout", "kind": "look", "uid": Surprise._speaks(sim).uid, "text": str(r["end"])})


static func _bell(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == FAR:
		if _somebody(sim, q["at"], 13.0, false) == null:
			return
		var m: CombatUnit = _one_of_them(sim, sim.bp.land.beside((q["at"] as Vector2) + Vector2(0.9, 0.3), q["at"]), float(r["hp"]))
		if m == null:
			q["state"] = DONE
			return
		q["uid"] = m.uid
		q["t"] = float(r["first"])
		_begins(sim)
		return
	if q["state"] != ON:
		return
	var ringer: CombatUnit = sim.unit(int(q["uid"]))
	if ringer == null or not ringer.active():
		_over(sim)
		return
	if ringer.stagger > 0.0:
		return                           # nobody rings while he is being hit hard
	q["t"] = float(q["t"]) - dt
	if float(q["t"]) > 0.0:
		return
	q["t"] = float(r["every"])
	q["n"] = int(q["n"]) + 1
	ringer.set_state("weapon_swing", true)
	sim.events.append({"t": "stroke", "at": q["at"], "n": q["n"]})
	sim.events.append({"t": "turn", "kind": "bell", "at": q["at"], "line": str(r["strokes_said"][int(q["n"]) - 1])})
	if int(q["n"]) >= int(r["strokes"]):
		q["state"] = DONE
		_bring(sim, ceili(_band(sim) * float(r["brings"])), _from_there(sim, Explore.middle(sim)))


## Somebody of this floor who has a job, which takes hands. Where only beasts live a raider has found his way in.
static func _one_of_them(sim: CombatSimulator, at: Vector2, hp: float) -> CombatUnit:
	for w: Dictionary in sim.bp.enemy_squad_definitions:
		for u: Dictionary in w["units"]:
			var k: Dictionary = MonsterFactory.row(u["kind"])
			if k["style"] == "melee" and not bool(k.get("boss", false)) and u["kind"] != "egg" and float(k.get("speed", 1.0)) > 0.0 and (k.get("layers", []) as Array).any(func(l: String) -> bool: return l.begins_with("main_")):
				return _hired(sim, str(u["kind"]), at, hp)
	return _hired(sim, "raider", at, hp)


static func _hired(sim: CombatSimulator, kind: String, at: Vector2, hp: float) -> CombatUnit:
	var m: CombatUnit = sim._spawn(kind, at)
	m.max_hp *= hp
	m.hp = m.max_hp
	m.band = sim.bp.enemy_squad_definitions.size()
	return m


static func bearer(sim: CombatSimulator) -> CombatUnit:
	return sim.unit(int(sim.twist["who"])) if has(sim, "lamp") else null


static func _lamp(sim: CombatSimulator) -> void:
	var q: Dictionary = sim.twist
	var u: CombatUnit = bearer(sim)
	if u != null and u.active() and u.panic <= 0.0:
		q["at"] = u.pos
		return
	q["who"] = -1                        # it lies where it fell
	if u == null and int(q["n"]) == 0:       # at the door: whoever does the least harm with both hands
		for o: CombatUnit in sim.in_it(0):
			if u == null or o.power / o.interval < u.power / u.interval:
				u = o
	else:
		u = _somebody(sim, q["at"], 0.9, false)
		if u == null or u.panic > 0.0 or u.stagger > 0.0:
			return
		_tell(sim, "passed", {"name": u.label}, true)
	q["n"] = int(q["n"]) + 1
	q["who"] = u.uid
	u.windup = -1.0


static func _hole(sim: CombatSimulator) -> void:
	sim.bp.mud.append(Vector3(sim.twist["at"].x, sim.twist["at"].y, float(row(sim)["radius"])))


static func _falls(sim: CombatSimulator) -> void:
	var r: Dictionary = row(sim)
	sim.twist["state"] = DONE
	for u: CombatUnit in sim.in_it(0) + sim.in_it(1):
		if u.pos.distance_to(sim.twist["at"]) <= float(r["radius"]) and not u.boss:
			u.hp = maxf(1.0, u.hp - u.max_hp * float(r["hurt"]))          # a fall, and not the end of anybody
			u.lowest = minf(u.lowest, u.ratio())
			u.stagger = maxf(u.stagger, float(r["stagger"]))
			u.windup = -1.0
			sim.events.append({"t": "fell_in", "uid": u.uid})
	_hole(sim)
	_tell(sim, "broke")


static func _standing(sim: CombatSimulator, both: bool) -> Array:
	var all: Array = Array(sim.in_it(0)) + (Array(sim.in_it(1)) if both else [])
	return all.filter(func(u: CombatUnit) -> bool: return u.pos.distance_to(sim.twist["at"]) <= float(row(sim)["radius"]))


static func _bridge(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == DONE:
		return
	if _somebody(sim, q["at"], 6.5) != null:
		_begins(sim)
	for u: CombatUnit in _standing(sim, false):
		if not (q["out"] as Array).has(u.uid):
			(q["out"] as Array).append(u.uid)
	# The first are over and the last are not: that is when somebody comes
	if int(q["n"]) == 0 and (q["out"] as Array).size() >= int(r["holds"]) and sim.in_it(0).size() > int(r["holds"]) and sim.in_it(1).is_empty() and sim.in_it(0).any(func(u: CombatUnit) -> bool: return not (q["out"] as Array).has(u.uid)):
		q["n"] = 1
		var over: CombatUnit = sim.unit(int(q["out"][0]))
		if over != null and over.active():
			_bring(sim, int(r["brings"]), sim.bp.land.beside(over.pos + (over.pos - (q["at"] as Vector2)).normalized() * 6.0, over.pos))
	if _standing(sim, true).size() > int(r["holds"]):
		if float(q["t"]) == 0.0:
			_tell(sim, "creak")
		q["t"] = float(q["t"]) + dt
		if float(q["t"]) >= float(r["creaks"]):
			_falls(sim)
	else:
		q["t"] = maxf(0.0, float(q["t"]) - dt)


static func _weak(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == DONE:
		return
	var there: Array = _standing(sim, true)
	if int(q["told"]) == 0 and not there.is_empty() and (there[0] as CombatUnit).team == 0:
		_begins(sim, {"name": there[0].label})
	if float(q["t"]) > 0.0:
		q["t"] = float(q["t"]) - dt
		if float(q["t"]) <= 0.0:
			_falls(sim)
	elif there.size() >= int(r["holds"]):
		q["t"] = float(r["after"])


static func _water(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	var before: float = float(q["n"])
	q["n"] = minf(1.0, before + dt / float(r["full"]))
	sim.bp.water = float(q["n"]) * float(r["deep"])
	if before < 0.5 and float(q["n"]) >= 0.5:
		_tell(sim, "half")
	if before < float(r["high_at"]) and float(q["n"]) >= float(r["high_at"]):
		_tell(sim, "high")
	if float(q["n"]) >= float(r["high_at"]):
		for u: CombatUnit in sim.in_it(0):
			if not Lands.on_dry_ground(sim.bp, u.pos) and sim.bp.land.rise(u.pos) < float(r["above"]):
				u.hp = maxf(minf(u.hp, u.max_hp * float(r["least"])), u.hp - u.max_hp * float(r["hurt"]) * dt)
				u.lowest = minf(u.lowest, u.ratio())


## Who stands on it: whoever the Master sent there, or whoever can best take being alone.
static func _plate(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == FAR:
		if sim.in_it(1).is_empty() and (_somebody(sim, q["two"], 7.0) != null or _somebody(sim, q["at"], 7.0) != null):
			_begins(sim)
		return
	if q["state"] != ON:
		return
	var who: CombatUnit = sim.unit(int(q["who"]))
	if who == null or not who.active():
		var sent: CombatUnit = _somebody(sim, q["at"], 1.5, false)
		who = sent
		for u: CombatUnit in sim.in_it(0):
			if sent == null and u.panic <= 0.0 and (who == null or u.hp + u.armor * 12.0 > who.hp + who.armor * 12.0):
				who = u
		q["who"] = who.uid if who != null else -1
	if sim.in_it(0).size() < 2:
		_over(sim, "alone")                  # one person cannot be in two places, and the door knows it
		return
	if open(sim):
		if int(q["told"]) == 1:
			q["told"] = 2
			q["t"] = float(r["every"]) * 0.5
			sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": "%s: %s" % [who.label, r["holds"]]})
		q["t"] = float(q["t"]) - dt
		if float(q["t"]) <= 0.0 and int(q["n"]) < int(r["times"]):
			q["t"] = float(r["every"])
			q["n"] = int(q["n"]) + 1
			_bring(sim, int(r["brings"]), _from_there(sim, q["at"]))
	if sim.in_it(0).all(func(u: CombatUnit) -> bool: return u.uid == int(q["who"]) or _inside(sim, u.pos)):
		_over(sim)


static func _inside(sim: CombatSimulator, p: Vector2) -> bool:
	return p.distance_to(sim.bp.objective_point()) < (sim.twist["two"] as Vector2).distance_to(sim.bp.objective_point()) - 0.8


## Whether the door stands open just now.
static func open(sim: CombatSimulator) -> bool:
	return has(sim, "plate") and (sim.twist["state"] == DONE or _somebody(sim, sim.twist["at"], 1.3, false) != null)


static func _watcher(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == FAR:
		if sim.time > 4.0 and sim.in_it(1).is_empty():
			var m: CombatUnit = _one_of_them(sim, q["at"], float(r["hp"]))
			q["state"] = ON if m != null else DONE
			q["uid"] = m.uid if m != null else -1
			if m != null:
				m.gone = true            # he is somewhere, and until somebody sees him he is no reason not to walk on
		return
	if q["state"] != ON:
		return
	var him: CombatUnit = sim.unit(int(q["uid"]))
	if him == null or him.dead:
		_over(sim)
		return
	var near: CombatUnit = _somebody(sim, him.pos, Explore.EYES if him.gone else Explore.EYES + 2.0)
	if him.gone and near == null:
		var to: Vector2 = _leg(sim, him)
		him.last_pos = him.pos
		him.pos = him.pos.move_toward(sim.bp.land.next(him.pos, to), him.speed * float(r["pace"]) * 0.6 * dt)
		return
	him.gone = near == null
	if near != null:
		_begins(sim)
	q["t"] = maxf(0.0, float(q["t"]) - dt)
	if near == null or float(q["t"]) > 0.0 or near.pos.distance_to(him.pos) > float(r["eyes"]) or him.facing.dot((near.pos - him.pos).normalized()) < 0.2:
		return
	q["n"] = int(q["n"]) + 1
	q["t"] = float(r["again"])
	him.special_cd["unsure"] = 1.4
	_tell(sim, "once" if int(q["n"]) == 1 else "twice")
	if int(q["n"]) >= 2:
		q["state"] = DONE
		_bring(sim, ceili(_band(sim) * float(r["brings"])), _from_there(sim, him.pos))


## Up and down the way between the entrance and the goal.
static func _leg(sim: CombatSimulator, him: CombatUnit) -> Vector2:
	var way: Array[int] = Wilds.way(sim.bp)
	var leg: int = int(him.watch.get("leg", 0))
	var to: Vector2 = sim.bp.land.sites[way[1] if leg % 2 == 0 else way[maxi(1, way.size() - 2)]]
	if him.pos.distance_to(to) < 1.2:
		him.watch["leg"] = leg + 1
	return to


static func _guide(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == FAR:
		if sim.in_it(1).is_empty() and _somebody(sim, q["at"], Explore.EYES) != null:
			_begins(sim)
		return
	if int(q["n"]) == 1:                     # walks behind them, a little slower than they would like
		var to: Vector2 = Explore.middle(sim)
		if (q["at"] as Vector2).distance_to(to) > 1.7:
			q["at"] = (q["at"] as Vector2).move_toward(sim.bp.land.next(q["at"], to), 3.0 * dt)
		return
	if not sim.in_it(1).is_empty() or _somebody(sim, q["at"], 1.3, false) == null:
		return
	q["t"] = float(q["t"]) + dt
	if float(q["t"]) >= float(r["frees"]):
		q["n"] = 1
		sim.tour["warned"] = true
		for w: Dictionary in sim.bp.enemy_squad_definitions.slice(sim.next_wave):
			w["ambush"] = false              # they know where the others lie, and so does everybody now
		q["told"] = 2
		_tell(sim, "freed", {}, true)


static func _asleep(sim: CombatSimulator) -> void:
	var q: Dictionary = sim.twist
	for m: CombatUnit in sim.in_it(1):
		if m.band >= 0 and m.band < sim.bp.enemy_squad_definitions.size() and not m.boss and not m.lurker and not m.special_cd.has("slept"):
			m.special_cd["slept"] = 1.0
			m.watch["sleeps"] = 0.0
			_begins(sim)
	q["n"] = sim.in_it(1).filter(func(m: CombatUnit) -> bool: return sleeps(m)).size()


static func sleeps(m: CombatUnit) -> bool:
	return m.watch.has("sleeps")


static func _wake(sim: CombatSimulator, m: CombatUnit) -> void:
	m.watch.erase("sleeps")
	m.cooldown = maxf(m.cooldown, 0.9)
	m.stagger = maxf(m.stagger, 0.5)
	if float(sim.twist["t"]) <= 0.0 or sim.time - float(sim.twist["t"]) > 9.0:
		sim.twist["t"] = sim.time
		_tell(sim, "woke")


## Fires that have to be put out, by standing at them.
static func _two(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] != ON:
		return
	for i: int in 2:
		if float(q["late"][i]) <= 0.0:
			continue
		var u: CombatUnit = _somebody(sim, q["at"] if i == 0 else q["two"], 1.9, false)
		if u == null or u.panic > 0.0 or sim._nearest(u.pos, sim.in_it(1)) != null and sim._nearest(u.pos, sim.in_it(1)).pos.distance_to(u.pos) < 2.2:
			continue                         # nobody puts a fire out with a blade at their back
		q["late"][i] = float(q["late"][i]) - dt
		if float(q["late"][i]) <= 0.0:
			q["n"] = int(q["n"]) + 1
			if int(q["n"]) == 2:
				_over(sim)
				return
			_tell(sim, "one", {}, true)
	q["t"] = float(q["t"]) - dt
	if float(q["t"]) <= 0.0 and (q["out"] as Array).size() < int(r["times"]):
		q["t"] = float(r["every"])
		(q["out"] as Array).append(sim.time)
		_bring(sim, int(r["brings"]), _from_there(sim, Explore.middle(sim)))


## The fire they make for now. INF when both are out.
static func _fire(sim: CombatSimulator) -> Vector2:
	var q: Dictionary = sim.twist
	var best: Vector2 = Vector2.INF
	var mid: Vector2 = Explore.middle(sim)
	for i: int in 2:
		var at: Vector2 = q["at"] if i == 0 else q["two"]
		if float(q["late"][i]) > 0.0 and (best == Vector2.INF or sim.bp.land.metres(mid, at) < sim.bp.land.metres(mid, best)):
			best = at
	return best


static func _runner(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == FAR:
		if sim.next_wave > 0 and sim.time > 5.0 and sim.in_it(1).size() > 0:
			var m: CombatUnit = _one_of_them(sim, _from_there(sim, Explore.middle(sim)), float(r["hp"]))
			if m == null:
				q["state"] = DONE
				return
			q["uid"] = m.uid
			m.special_cd["last"] = Mishaps.EVER             # nobody lets this one go, see Mishaps.last_one
			q["t"] = float(r["pace"])
			_begins(sim)
		return
	if q["state"] != ON:
		return
	var m: CombatUnit = sim.unit(int(q["uid"]))
	if m == null or m.dead:
		_over(sim)
		return
	m.gone = _somebody(sim, m.pos, Explore.EYES if m.gone else Explore.EYES + 2.0) == null      # out of sight they go and look for him, and meet others


static func _late(sim: CombatSimulator) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	q["t"] = sim.bp.time_limit_sec * float(r["share"]) - sim.time
	if int(q["told"]) == 1 and float(q["t"]) < float(r["warns"]):
		q["told"] = 2
		_tell(sim, "soon")
	if float(q["t"]) <= 0.0:
		q["state"] = DONE
		_tell(sim, "over")
		sim.timeline.append({"at": sim.time, "kind": "evac"})
		sim._open_portal(Explore.middle(sim))


static func carriers(sim: CombatSimulator) -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	for uid: int in sim.twist["out"]:
		out.append(sim.unit(uid))
	return out


static func _heavy(sim: CombatSimulator) -> void:
	var q: Dictionary = sim.twist
	var r: Dictionary = row(sim)
	if q["state"] == FAR:
		if sim.in_it(1).is_empty() and (_somebody(sim, q["at"], Explore.EYES) != null or sim.quiet > PASSED and sim.next_wave >= sim.bp.enemy_squad_definitions.size()):      # whoever fought their way past it remembers it at the end
			_begins(sim)
		return
	if q["state"] != ON:
		return
	q["out"] = (q["out"] as Array).filter(func(uid: int) -> bool: return sim.unit(uid).active() and sim.unit(uid).panic <= 0.0)
	var need: int = mini(int(r["hands"]), sim.in_it(0).size())
	if (q["out"] as Array).size() < need:    # the strongest who have nothing else to do
		var all: Array = Array(sim.in_it(0)).filter(func(u: CombatUnit) -> bool: return u.panic <= 0.0 and not (q["out"] as Array).has(u.uid))
		all.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return a.hero.strength > b.hero.strength if a.hero.strength != b.hero.strength else a.uid < b.uid)
		for u: CombatUnit in all:
			if (q["out"] as Array).size() < need:
				(q["out"] as Array).append(u.uid)
	q["n"] = 1 if lifted(sim) else 0
	if lifted(sim):
		var mid: Vector2 = Vector2.ZERO
		for u: CombatUnit in carriers(sim):
			mid += u.pos / need
		q["at"] = (q["at"] as Vector2).lerp(mid, 0.3)
	if (q["at"] as Vector2).distance_to(sim.bp.objective_point()) < 3.0:
		_over(sim)


## Off the ground: everybody who has a handle is at it, and nobody is trying to kill them.
static func lifted(sim: CombatSimulator) -> bool:
	return sim.in_it(1).is_empty() and not (sim.twist["out"] as Array).is_empty() and carriers(sim).all(func(u: CombatUnit) -> bool: return u.pos.distance_to(sim.twist["at"]) < float(row(sim)["reach"]))


# ------------------------------------------------------------------ what people do about it

## In the middle of everything, before they look for somebody to fight. True: that was their step.
static func turn(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if sim.twist.is_empty() or sim.twist["state"] != ON:
		return false
	var q: Dictionary = sim.twist
	var at: Vector2 = q["at"]
	match q["kind"]:
		"lamp":
			if int(q["who"]) == u.uid:       # both hands full: with the others, and never in front of them
				if foes.is_empty():
					return false
				var near: CombatUnit = sim._nearest(u.pos, foes)
				if near.pos.distance_to(u.pos) < 3.2 and sim._went(u, sim._open_ground(u, near.pos, 2.5), dt, 1.0):
					return true
				var mid: Vector2 = Vector2.ZERO
				var others: Array = Array(sim.in_it(0)).filter(func(o: CombatUnit) -> bool: return o != u)
				for o: CombatUnit in others:
					mid += o.pos / others.size()
				if others.is_empty():
					return false             # then it goes on the ground and they fight, see hands_full
				if u.pos.distance_to(mid) > 3.0:
					sim._walk(u, mid, dt, 1.0)
				else:
					u.set_state("idle")
				return true
			if int(q["who"]) < 0 and sim._nearest(at, sim.in_it(0)) == u:
				sim._walk(u, at, dt, 1.15)
				return true
		"plate":
			if int(q["who"]) == u.uid and not foes.any(func(m: CombatUnit) -> bool: return m.pos.distance_to(u.pos) - m.radius < u.reach + 0.6):
				if u.pos.distance_to(at) > 0.6:
					sim._walk(u, at, dt, 1.0)
				else:
					u.set_state("idle")
				return true
		"bare":
			if u.special_cd.has("bare") and Explore.seen(sim, int(q["room"])) and not foes.any(func(m: CombatUnit) -> bool: return m.target == u.uid and m.pos.distance_to(u.pos) < 1.4):
				sim._walk(u, at, dt, 1.15)
				return true
		"bell":                              # one goes for whoever rings, once it gets serious. Or the Master sends somebody before that
			var ringer: CombatUnit = sim.unit(int(q["uid"]))
			if int(q["n"]) >= 1 and ringer != null and ringer.active() and u.style == "melee" and not foes.any(func(m: CombatUnit) -> bool: return m != ringer and m.target == u.uid and m.pos.distance_to(u.pos) < 1.6) and _first(sim, u, ringer):
				if u.pos.distance_to(ringer.pos) - ringer.radius > u.reach:
					sim._walk(u, ringer.pos, dt, 1.1)
					return true
		"merchant":
			var rest: float = float(u.special_cd.get("rests", float(row(sim)["rest"])))      # once each, and then back to the others
			if foes.is_empty() or rest <= 0.0 or not u.special_cd.has("rests") and (u.ratio() > float(row(sim)["under"]) or u.pos.distance_to(at) > 12.0):
				return false
			if u.pos.distance_to(at) > float(row(sim)["near"]) * 0.7:
				sim._walk(u, at, dt, 1.15)
				return true
			if not u.special_cd.has("rests"):
				u.special_cd["rests"] = rest
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(row(sim)["heals"]) * dt / float(row(sim)["rest"]))
			u.set_state("idle")
			return true
		"wind":
			if u.style == "ranged" and blows(sim) and heeds(sim, u) and not foes.is_empty() and u.cooldown <= 0.0 and sim._nearest(u.pos, foes).pos.distance_to(u.pos) > float(row(sim)["far"]):
				sim._face(u, sim._nearest(u.pos, foes).pos)
				u.set_state("idle")
				return true
	return false


static func _first(sim: CombatSimulator, u: CombatUnit, to: CombatUnit) -> bool:
	return not sim.in_it(0).any(func(o: CombatUnit) -> bool: return o != u and o.style == "melee" and o.panic <= 0.0 and o.pos.distance_to(to.pos) < u.pos.distance_to(to.pos))


## Whether this, and not the land, says where they walk when nobody is there to fight.
static func leads(sim: CombatSimulator, u: CombatUnit) -> bool:
	if sim.twist.is_empty() or sim.twist["state"] != ON:
		return false
	match sim.twist["kind"]:
		"lamp":
			return int(sim.twist["who"]) < 0
		"bare":
			return Explore.seen(sim, int(sim.twist["room"])) and u.special_cd.has("bare")
		"bridge":
			return _would_step(sim, u)
		"plate", "heavy":
			return true
		"two":
			return true
		"guide":
			return int(sim.twist["n"]) == 0
		"runner":
			var m: CombatUnit = sim.unit(int(sim.twist["uid"]))
			return m != null and m.gone
	return false


## Where to. INF: stand.
static func place(sim: CombatSimulator, u: CombatUnit) -> Vector2:
	var q: Dictionary = sim.twist
	var at: Vector2 = q["at"]
	match q["kind"]:
		"lamp":
			return at if sim._nearest(at, sim.in_it(0)) == u else Vector2.INF
		"bare":
			return at
		"bridge":
			return Vector2.INF
		"plate":
			if u.uid == int(q["who"]):
				return at
			if open(sim):
				return sim.bp.land.beside(sim.bp.objective_point() + sim._formation_place(u) * 0.6, sim.bp.objective_point())
			return q["two"] if u.pos.distance_to(q["two"]) > 3.5 else Vector2.INF
		"two":
			return _fire(sim)
		"runner":
			return sim.unit(int(q["uid"])).pos
		"guide":
			return at if u.pos.distance_to(at) > 1.1 else Vector2.INF
		"heavy":
			if not (q["out"] as Array).has(u.uid):
				return at if u.pos.distance_to(at) > 2.6 else Vector2.INF
			var side: Vector2 = (Vector2(0, 0.75) if (q["out"] as Array)[0] == u.uid else Vector2(0, -0.75)) if (q["out"] as Array).size() > 1 else Vector2.ZERO
			if int(q["n"]) == 1:
				return sim.bp.land.beside(sim.bp.objective_point() + side, sim.bp.objective_point())
			return sim.bp.land.beside(at + side, at)
	return Vector2.INF


## Three are on it and this one would be the fourth.
static func _would_step(sim: CombatSimulator, u: CombatUnit) -> bool:
	var at: Vector2 = sim.twist["at"]
	var wide: float = float(row(sim)["radius"])
	var d: float = u.pos.distance_to(at)
	if d <= wide or d > wide + 0.9:
		return false
	var there: int = _standing(sim, false).size()
	for o: CombatUnit in sim.in_it(0):       # and of those who stand at the edge, the one with the lower number goes first
		if o.uid < u.uid and o.pos.distance_to(at) > wide and o.pos.distance_to(at) <= wide + 0.9:
			there += 1
	return there >= int(row(sim)["holds"]) and (Explore.heading(sim).dot(at - u.pos) > 0.0)


## How fast, when nobody is there to fight.
static func pace(sim: CombatSimulator, u: CombatUnit) -> float:
	if on(sim, "guide") and int(sim.twist["n"]) == 1:
		return float(row(sim)["slow"])
	if on(sim, "heavy") and int(sim.twist["n"]) == 1:
		return float(row(sim)["pace"])
	return 1.0


## Round a place they know is bad: the next step of the way, pushed aside.
static func round_it(sim: CombatSimulator, u: CombatUnit, next: Vector2) -> Vector2:
	if not has(sim, "gives") or int(sim.twist["told"]) == 0 and not bool(sim.tour.get("knows", false)) or u.team == 1 or u.order_left > 0.0:
		return next
	var at: Vector2 = sim.twist["at"]
	var r: float = float(row(sim)["radius"]) + 0.5
	if u.pos.distance_to(at) <= r or Geometry2D.get_closest_point_to_segment(at, u.pos, next).distance_to(at) >= r:
		return next
	var side: Vector2 = (next - u.pos).normalized().orthogonal()
	if side.dot(u.pos - at) < 0.0:
		side = -side
	for s: Vector2 in [side, -side]:
		var by: Vector2 = at + s * (r + 0.5)
		if sim.bp.land.passes(u.pos, by):
			return by
	return next


## A closed door is a closed door, for both sides of it.
static func shut(sim: CombatSimulator, before: Vector2, now: Vector2) -> bool:
	return has(sim, "plate") and not open(sim) and not _inside(sim, before) and _inside(sim, now)


# ------------------------------------------------------------------ what they do about it on the other side

static func mind(sim: CombatSimulator, m: CombatUnit, dt: float) -> bool:
	if sim.twist.is_empty():
		return false
	var q: Dictionary = sim.twist
	if sleeps(m):
		m.set_state("idle")
		return true
	if q["state"] != ON or int(q["uid"]) != m.uid:
		return false
	match q["kind"]:
		"bell":
			if m.pos.distance_to(q["at"]) > 1.6:
				sim._walk(m, q["at"], dt, 1.2)
			elif m.state != "weapon_swing" or m.state_time > 0.8:
				m.set_state("idle")
				sim._face(m, q["at"])
			return true
		"watcher":
			if float(m.special_cd.get("unsure", 0.0)) > 0.0:
				m.set_state("idle")
				return true
			sim._walk(m, _leg(sim, m), dt, float(row(sim)["pace"]) * 0.6)
			return true
		"runner":
			var near: CombatUnit = sim._nearest(m.pos, sim.in_it(0))
			if near == null or near.pos.distance_to(m.pos) > float(row(sim)["shies"]):
				m.set_state("idle")
				return true
			var best: Vector2 = Vector2.INF     # the next part of the land that leads away from all of them
			var top: float = -INF
			for d: Dictionary in sim.bp.room_nav_graph.get(sim.bp.room_of(m.pos), []):
				var to: Vector2 = sim.bp.land.sites[int(d["to"])]
				var step: Vector2 = (sim.bp.land.next(m.pos, to) - m.pos).normalized()
				var good: float = -step.dot((near.pos - m.pos).normalized()) + 0.03 * to.distance_to(near.pos)
				if good > top:
					top = good
					best = to
			if best == Vector2.INF or top < -0.3 and near.pos.distance_to(m.pos) < 1.8:
				return false                 # with the wall behind them everybody fights
			q["t"] = maxf(0.45, float(q["t"]) - float(row(sim)["tires"]) * dt)
			sim._walk(m, best, dt, float(q["t"]))
			return true
	return false


## Nobody lays a hand on a guest of the merchant. Whoever strikes from there is no guest for a while.
static func sheltered(sim: CombatSimulator, u: CombatUnit) -> bool:
	return has(sim, "merchant") and u.team == 0 and float(u.special_cd.get("no_guest", 0.0)) <= 0.0 and u.pos.distance_to(sim.twist["at"]) <= float(row(sim)["near"])


## Whom they could go for.
static func prey(sim: CombatSimulator, all: Array[CombatUnit]) -> Array[CombatUnit]:
	if not has(sim, "merchant"):
		return all
	return all.filter(func(h: CombatUnit) -> bool: return not sheltered(sim, h))


# ------------------------------------------------------------------ blows, arrows, orders, prices

## What this does to a blow.
static func blow(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> float:
	if sim.twist.is_empty():
		return 1.0
	var out: float = 1.0
	if u.team == 0:
		_loud(sim, u, t)
		u.special_cd["no_guest"] = 5.0
		if on(sim, "lamp") and u.uid != int(sim.twist["who"]) and u.pos.distance_to(sim.twist["at"]) > float(row(sim)["reach"]):
			out *= float(row(sim)["blind"])
		if sleeps(t):
			out *= float(row(sim)["first"])
	return out


static func noise(u: CombatUnit) -> float:
	var all: Dictionary = table()["loud"]
	return float(all.get(CombatSimulator.hand_kind(u), all["other"]))


static func _loud(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> void:
	var q: Dictionary = sim.twist
	if has(sim, "asleep"):
		for m: CombatUnit in sim.in_it(1):
			if sleeps(m) and m != t and m.pos.distance_to(t.pos) < 7.0:
				m.watch["sleeps"] = float(m.watch["sleeps"]) + noise(u)
				if float(m.watch["sleeps"]) >= float(row(sim)["wakes"]):
					_wake(sim, m)
	elif on(sim, "ears"):
		var r: Dictionary = row(sim)
		var before: float = float(q["n"])
		q["n"] = before + noise(u)
		if before < float(r["most"]) * 0.6 and float(q["n"]) >= float(r["most"]) * 0.6:
			_tell(sim, "near")
		if float(q["n"]) >= float(r["most"]):
			q["n"] = 0.0
			q["t"] = float(q["t"]) + 1.0
			_tell(sim, "came")
			_bring(sim, ceili(_band(sim) * float(r["brings"])), _from_there(sim, Explore.middle(sim)))
			if int(q["t"]) >= int(r["times"]):
				q["state"] = DONE            # there is nobody left to hear it


## A blow has landed: nobody sleeps through their own.
static func struck(sim: CombatSimulator, t: CombatUnit) -> void:
	if not sim.twist.is_empty() and sleeps(t) and t.active():
		_wake(sim, t)


## Whoever has the lamp has no hand for a weapon, wherever they are sent.
static func hands_full(sim: CombatSimulator, u: CombatUnit) -> bool:
	return on(sim, "lamp") and int(sim.twist["who"]) == u.uid and sim.in_it(0).size() > 1


static func blows(sim: CombatSimulator) -> bool:
	return has(sim, "wind") and fmod(sim.time, float(row(sim)["blows"]) + float(row(sim)["calm"])) >= float(row(sim)["calm"])


## Somebody who knows about such things says when to shoot, if there is one.
static func heeds(sim: CombatSimulator, u: CombatUnit) -> bool:
	return u.hero.has_trait("Cautious") or sim.in_it(0).any(func(o: CombatUnit) -> bool: return o.leader and int(o.hero.artisan_aptitudes.get("tactics", 0)) >= 45)


## Whether the wind takes this arrow.
static func carries_off(sim: CombatSimulator, s: Dictionary, from: CombatUnit, t: CombatUnit) -> bool:
	if s["kind"] == "bolt" or not blows(sim) or (s["start"] as Vector2).distance_to(t.pos) < float(row(sim)["far"]) or not sim.minds.chance(float(row(sim)["miss"])):
		return false
	sim.events.append({"t": "astray", "uid": from.uid, "at": t.pos + Vector2(1.1, 0.6), "way": (t.pos - (s["start"] as Vector2)).normalized()})
	return true


## An order into the fog. True: it is on its way, and nobody has heard it yet.
static func swallows(sim: CombatSimulator, from: Vector2, to: Vector2, part: String, relayed: bool) -> bool:
	if not on(sim, "fog"):
		return false
	(sim.twist["late"] as Array).append({"left": float(row(sim)["late"]), "from": from, "to": to, "part": part, "relayed": relayed})
	return true


static func _arrives(sim: CombatSimulator, o: Dictionary) -> void:
	sim.arrow_lands(o["from"], o["to"], o["part"], bool(o["relayed"]))


## What a gem is worth here.
static func price(sim: CombatSimulator, gems: int) -> int:
	if sim == null or not has(sim, "merchant") or _somebody(sim, sim.twist["at"], float(row(sim)["near"]) + 0.6, false) == null:
		return gems
	return maxi(1, ceili(gems * float(row(sim)["off"]))) if gems > 0 else 0


# ------------------------------------------------------------------ the end

## Whether the floor cannot be over yet, however quiet it is.
static func holds(sim: CombatSimulator) -> bool:
	if sim.twist.is_empty() or sim.twist["state"] == DONE:
		return false
	match sim.twist["kind"]:
		"two", "heavy":
			return true
		"runner", "bell", "plate":
			return sim.twist["state"] == ON
		QUIET:
			return true
	return false


## Top left in the fight, or "".
static func goal(sim: CombatSimulator) -> String:
	if sim.twist.is_empty() or sim.twist["state"] != ON or int(sim.twist["told"]) == 0:
		return ""
	var q: Dictionary = sim.twist
	var n: String = str(q["n"])
	match q["kind"]:
		"water":
			n = str(roundi(float(q["n"]) * 100.0))
		"ears":
			n = str(roundi(float(q["n"]) / float(row(sim)["most"]) * 100.0))
		"guide":
			if int(q["n"]) == 1:
				return str(row(sim)["with"])
		"asleep":
			if int(q["n"]) == 0:
				return ""
	var left: int = maxi(0, ceili(float(q["t"]))) if q["kind"] == "late" else 0
	return str(row(sim)["goal"]).format({"n": n, "t": "%d:%02d" % [left / 60, left % 60], "w": str(row(sim).get("blowing" if blows(sim) else "still", ""))})


## What it was worth, in the report.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	var sim: CombatSimulator = s.raid
	if sim.twist.is_empty() or sim.outcome != "clear":
		return
	var w: Dictionary = row(sim)
	var got: bool = sim.twist["kind"] == "heavy" and sim.twist["state"] == DONE or sim.twist["kind"] == "guide" and int(sim.twist["n"]) == 1
	if got:
		s.citadel.gold += roundi(float(sim.bp.reward["gold"]) * float(w.get("gold", 0.0)))
		s.renown += int(w.get("renown", 0))
	r["twist"] = {"kind": sim.twist["kind"], "gold": roundi(float(sim.bp.reward["gold"]) * float(w.get("gold", 0.0))) if got else 0, "text": str(w.get("home", "")) if got else ""}
