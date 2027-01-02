class_name Camp extends RefCounted
## A fire in the middle of a floor. On open land, once enough of it is seen and nobody is near, the squad can sit down for a while:
## health, breath and warmth come back, something happens between two of them, and one keeps watch. The fire is seen, and a band that is
## still out there may come to it. How likely that is stands on the button. Once a floor. The numbers are in data/mechanics.json, "camp".
## What there is to keep lies in sim.tour["camp"], so that it is saved with the rest of the way:
## {at, left, watch, a, b, scene, told, comes: number of the band or -1, when, heard, over}.


static func table() -> Dictionary:
	return Tables.table("mechanics")["camp"]


static func made(sim: CombatSimulator) -> bool:
	return sim.tour.has("camp")


## They are sitting there now.
static func on(sim: CombatSimulator) -> bool:
	return made(sim) and not bool(sim.tour["camp"]["over"])


static func _pick(sim: CombatSimulator, key: String) -> String:
	return sim.minds.pick(table()["says"][key])


## "" when they can sit down here and now, otherwise why not.
static func problem(sim: CombatSimulator) -> String:
	var r: Dictionary = table()
	if not bool(r["on"]) or not Explore.on(sim):
		return "There is nowhere to sit down here"
	if sim.outcome != "" or sim.ctl.evac_called:
		return "Too late for that"
	if WayBack.on(sim):
		return "They want to go home"
	if Surprise.waits(sim):
		return "There is something else to decide first"
	if made(sim):
		return "One fire a floor. The smoke hangs for hours"
	if not sim.in_it(1).is_empty() or sim.quiet < float(r["rest"]) or Explore.about_to_meet(sim):
		return "Not with them so near"
	if Trodden.camp_near(sim).is_empty() and (sim.tour["seen"] as Array).size() < ceili(sim.bp.rooms.size() * float(r["from"])):
		return "They do not know the land well enough yet"
	return ""


## Bands that could still come: not the one that holds the goal, and nobody lying in wait.
static func _about(sim: CombatSimulator, at: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(sim.next_wave, sim.bp.enemy_squad_definitions.size()):
		var w: Dictionary = sim.bp.enemy_squad_definitions[i]
		if not w["goal"] and not w["ambush"] and not w["after_clear"] and sim.bp.land.metres(at, sim.bp.land.sites[int(w["room"])]) <= float(table()["reach"]):
			out.append(w)
	return out


## How likely it is that somebody comes to the fire. The button says it, and it is what is thrown for.
static func risk(sim: CombatSimulator) -> float:
	if not Explore.on(sim):
		return 0.0
	var n: int = _about(sim, Explore.middle(sim)).size()
	var safer: float = float(Trodden.things()["fence"]["risk"]) if Trodden.has(sim, "fence") else 1.0
	return 0.0 if n == 0 else safer * minf(float(table()["most"]), float(table()["risk"]) + float(table()["each"]) * n)


## Whoever is least worn out sits up. How well they hear is how little weighs on them.
static func _ears(u: CombatUnit) -> float:
	return clampf(1.0 - u.hero.stress / 100.0, 0.1, 0.95) * (0.6 + 0.4 * u.ratio())


static func order(sim: CombatSimulator) -> Dictionary:
	var why: String = problem(sim)
	if why != "":
		return {"ok": false, "reason": why}
	Rewatch.note(sim, "camp", [])
	var squad: Array[CombatUnit] = sim.in_it(0)
	var watch: CombatUnit = squad[0]
	for u: CombatUnit in squad:
		if _ears(u) > _ears(watch):
			watch = u
	var old: Dictionary = Trodden.camp_near(sim)         # a fireplace of theirs from last time, and what has been brought there since
	var c: Dictionary = {"at": old["at"] if not old.is_empty() else sim.bp.land.beside(Explore.middle(sim), watch.pos), "left": float(table()["takes"]), "watch": watch.uid, "a": -1, "b": -1, "scene": "", "told": false,
		"comes": -1, "when": 0.0, "heard": sim.minds.chance(_ears(watch)), "over": false}
	if sim.minds.chance(risk(sim)):
		var near: Array[Dictionary] = _about(sim, c["at"])
		near.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return sim.bp.land.metres(c["at"], sim.bp.land.sites[int(p["room"])]) < sim.bp.land.metres(c["at"], sim.bp.land.sites[int(q["room"])]))
		c["comes"] = int(near[0]["no"])
		c["when"] = sim.minds.range_f(0.5, float(table()["takes"]) * 0.6)
	if not old.is_empty():
		c["has"] = (old["has"] as Array).duplicate()
		c["heard"] = bool(c["heard"]) or (c["has"] as Array).has("bell")
	_scene(sim, c, squad, watch)
	sim.tour["camp"] = c
	Pot.put_on(sim)
	sim.events.append({"t": "camp", "at": c["at"]})
	sim.timeline.append({"at": sim.time, "kind": "camp", "hero": watch.hero.hero_id, "name": watch.label})
	_say(sim, "watch", watch, watch)
	return {"ok": true, "reason": "", "line": ""}


## What the evening is about: a wound first, then a quarrel, then somebody who can teach, and otherwise somebody talks.
static func _scene(sim: CombatSimulator, c: Dictionary, squad: Array[CombatUnit], watch: CombatUnit) -> void:
	var by: Array[CombatUnit] = squad.filter(func(u: CombatUnit) -> bool: return u != watch)
	if by.size() < 2:
		return
	by.sort_custom(func(p: CombatUnit, q: CombatUnit) -> bool: return p.ratio() < q.ratio() or p.ratio() == q.ratio() and p.uid < q.uid)
	var a: CombatUnit = by[-1]
	var b: CombatUnit = by[0]
	var scene: String = "patch" if b.ratio() < 0.5 else "tale"
	if scene != "patch":
		for p: CombatUnit in by:
			for q: CombatUnit in by:
				if p.uid < q.uid and sim.bonds != null and sim.bonds.feuding(p.hero.hero_id, q.hero.hero_id):
					scene = "peace"
					a = p
					b = q
		if scene == "tale":
			by.sort_custom(func(p: CombatUnit, q: CombatUnit) -> bool: return p.hero.level > q.hero.level or p.hero.level == q.hero.level and p.uid < q.uid)
			a = by[0]
			b = by[-1]
			scene = "teach" if a.hero.level >= b.hero.level + 5 else "tale"
	c.merge({"a": a.uid, "b": b.uid, "scene": scene}, true)


static func _say(sim: CombatSimulator, key: String, a: CombatUnit, b: CombatUnit) -> void:
	sim.events.append({"t": "callout", "kind": "look", "uid": a.uid, "text": _pick(sim, key).format({"a": a.label, "b": b.label})})


static func tick(sim: CombatSimulator, dt: float) -> void:
	if not on(sim):
		return
	var c: Dictionary = sim.tour["camp"]
	if not sim.in_it(1).is_empty() or sim.ctl.evac_called:
		_put_out(sim, c)
		return
	var r: Dictionary = table()
	var part: float = dt / float(r["takes"])
	var there: Array = c.get("has", [])
	var beds: float = float(Trodden.things()["beds"]["heal"]) if there.has("beds") else 1.0
	var kettle: float = float(Trodden.things()["kettle"]["stress"]) if there.has("kettle") else 1.0
	for u: CombatUnit in sim.in_it(0):
		if u.pos.distance_to(c["at"]) > 4.0:
			continue                     # still on their way to it
		u.hp = minf(u.max_hp, u.hp + u.max_hp * float(r["heal"]) * beds * part)
		u.wind = 100.0
		u.bleed = 0.0
		u.cold = maxf(0.0, u.cold - float(r["thaw"]) * dt)
		u.hero.add_stress(-float(r["stress"]) * kettle * part)
	c["left"] = float(c["left"]) - dt
	if float(c["left"]) < float(r["takes"]) * 0.4:
		Pot.serve(sim)
	if not bool(c["told"]) and float(c["left"]) < float(r["takes"]) * 0.55 and c["scene"] != "":
		c["told"] = true
		var a: CombatUnit = sim.unit(int(c["a"]))
		var b: CombatUnit = sim.unit(int(c["b"]))
		if a != null and b != null and a.active() and b.active():
			_say(sim, c["scene"], a, b)
			if c["scene"] == "patch":
				b.hp = minf(b.max_hp, b.hp + b.max_hp * float(r["wound"]))
			elif c["scene"] == "tale":
				for u: CombatUnit in [a, b]:
					u.hero.add_stress(-float(r["tale"]))
	if float(c["left"]) <= 0.0:
		_put_out(sim, c)


static func _put_out(sim: CombatSimulator, c: Dictionary) -> void:
	c["over"] = true
	sim.events.append({"t": "camp_out", "at": c["at"]})


## Open ground this far from the fire, as nearly as can be on the side they come from. With walls all around, the furthest there is.
static func _from(sim: CombatSimulator, fire: Vector2, home: Vector2, far: float) -> Vector2:
	var best: Vector2 = fire
	for i: int in 16:
		var turn: float = TAU / 16.0 * ((i + 1) / 2) * (1 if i % 2 == 0 else -1)
		var to: Vector2 = sim.bp.land.beside(fire + (home - fire).normalized().rotated(turn) * far, fire)
		if to.distance_to(fire) > best.distance_to(fire) + 0.5:
			best = to
		if best.distance_to(fire) > far - 0.6:
			break
	return best


## Whether this band is the one that comes to the fire, and now. Then they stand where the watch heard them, or nearer.
static func brings(sim: CombatSimulator, w: Dictionary) -> bool:
	if not on(sim) or int(sim.tour["camp"]["comes"]) != int(w["no"]) or float(sim.tour["camp"]["left"]) > float(sim.tour["camp"]["when"]):
		return false
	var c: Dictionary = sim.tour["camp"]
	var r: Dictionary = table()
	var heard: bool = c["heard"]
	var at: Vector2 = _from(sim, c["at"], sim.bp.land.sites[int(w["room"])], float(r["far" if heard else "near"]))
	var mid: Vector2 = Vector2.ZERO
	for u: Dictionary in w["units"]:
		mid += (u["at"] as Vector2) / (w["units"] as Array).size()
	for u: Dictionary in w["units"]:
		u["at"] = sim.bp.land.beside(at + ((u["at"] as Vector2) - mid).limit_length(2.0), at)
	var watch: CombatUnit = sim.unit(int(c["watch"]))
	if heard and watch != null and watch.active():
		_say(sim, "heard", watch, watch)
	else:
		var near: CombatUnit = sim.in_it(0)[0]
		_say(sim, "caught", near, near)
		for u: CombatUnit in sim.in_it(0):
			u.stagger = maxf(u.stagger, float(r["caught"]))
	return true


## Where somebody sits: in a ring around the fire, whoever keeps watch with their back to it. INF when they are there.
static func seat(sim: CombatSimulator, u: CombatUnit) -> Vector2:
	var c: Dictionary = sim.tour["camp"]
	var squad: Array[CombatUnit] = sim.in_it(0)
	var way: Vector2 = Vector2.from_angle(TAU * squad.find(u) / squad.size() + 0.4)
	var to: Vector2 = sim.bp.land.beside((c["at"] as Vector2) + way * (2.6 if u.uid == int(c["watch"]) else 1.9), c["at"])
	if u.pos.distance_to(to) < 0.35:
		sim._face(u, u.pos + way if u.uid == int(c["watch"]) else c["at"])
		return Vector2.INF
	return to


## What the evening changes for good: the two it was about are closer, and a quarrel has lost some of its heat.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	if not made(s.raid) or s.raid.outcome == "wipe":
		return
	var c: Dictionary = s.raid.tour["camp"]
	var a: CombatUnit = s.raid.unit(int(c["a"]))
	var b: CombatUnit = s.raid.unit(int(c["b"]))
	if not bool(c["told"]) or a == null or b == null or a.dead or b.dead:
		return
	if s.bonds.feuding(a.hero.hero_id, b.hero.hero_id):
		return                           # they shared a fire. That is all for now
	var key: String = SocialBondManager._key(a.hero.hero_id, b.hero.hero_id)
	s.bonds.closeness[key] = float(s.bonds.closeness.get(key, 0.0)) + float(table()["hours"])
	r["camp"] = {"a": a.label, "b": b.label, "scene": c["scene"]}
