class_name DumbRun extends RefCounted
## The body of tests/Dumb.gd. All of it is seconds per fighter and minute with an enemy about, except where it says times.
##   gaze     stands with nothing to do, though an enemy is within ten metres and none in reach
##   limp     has an enemy in reach and its blow ready, and stands
##   stuck    walks and does not get anywhere
##   turns    times it turned right round while walking, within a second
##   whims    times it left an enemy who was still standing for another
##   pressed  shoots or heals for a living, and somebody with a blade stands next to it
##   apart    more than nine metres from every friend
##   swarm    more than four on one ordinary enemy while another one is free
##   struck   heavy blows that could be seen coming and still hit, out of "seen"
##   far      seconds of the fight in which nobody had an enemy in sight at all (of all seconds)

const STEP: int = 2                        # looks every tenth of a second

var show: bool = false


func run(a: PackedStringArray) -> void:
	show = a.size() > 5
	for i: int in int(a[4]):
		var s: GameSession = TestCase.account(int(a[3]) + i * 101, 5)
		TestCase.calm(s)
		s.maps = true
		s.floors_cleared = int(a[0]) - 1
		for h: HeroData in s.heroes:
			WayTrialRun.ready_for(h, int(a[1]), int(a[2]))
		s.start_expedition(int(a[0]), TestCase.ids(s), s.heroes[0].hero_id)
		if s.raid == null:
			print("no fight ", a[0])
			continue
		print("DUMB ", JSON.stringify(watch(s.raid, int(a[0]))))


func watch(sim: CombatSimulator, floor_num: int) -> Dictionary:
	var out: Dictionary = {"floor": floor_num, "us": _none(), "they": _none(), "why": {}, "far": 0.0}
	var mem: Dictionary = {}
	var looming: Dictionary = {}
	while sim.outcome == "" and sim.time < 420.0:
		sim.tick()
		for t: Dictionary in sim.telegraphs:
			var by: CombatUnit = sim.unit(t["uid"])
			if by != null and by.team == 1:
				var key: String = "%d %.2f" % [t["uid"], sim.time + float(t["left"])]
				if float(t["left"]) <= 0.1:
					looming[key] = sim.in_it(0).filter(func(u: CombatUnit) -> bool: return sim._inside(t, u.pos)).size()
				out["us"]["seen"] += int(float(t["left"]) >= float(t["total"]) - 0.051) * sim.in_it(0).filter(func(u: CombatUnit) -> bool: return sim._inside(t, u.pos)).size()
		if sim.ticks % STEP != 0:
			continue
		var dt: float = STEP * CombatSimulator.DT
		if sim.in_it(1).is_empty():
			out["far"] += dt
		for u: CombatUnit in sim.in_it(0) + sim.in_it(1):
			_one(sim, u, out, mem, dt)
	var hits: int = 0
	for k: String in looming:
		hits += int(looming[k])
	out["us"]["struck"] = hits
	out.merge({"won": int(sim.outcome == "clear"), "secs": snappedf(sim.time, 0.1), "dead": sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead).size()})
	return out


func _none() -> Dictionary:
	return {"man": 0.0, "gaze": 0.0, "limp": 0.0, "stuck": 0.0, "turns": 0, "whims": 0, "pressed": 0.0, "apart": 0.0, "swarm": 0.0, "struck": 0, "seen": 0}


func _one(sim: CombatSimulator, u: CombatUnit, out: Dictionary, mem: Dictionary, dt: float) -> void:
	var foes: Array[CombatUnit] = sim.in_it(1 - u.team).filter(func(o: CombatUnit) -> bool: return not o.hidden)
	var m: Dictionary = mem.get_or_add(u.uid, {"at": u.pos, "since": sim.time, "dir": Vector2.ZERO, "when": -9.0, "target": -1, "walked": 0.0})
	if foes.is_empty() or u.hidden or u.speed <= 0.0 or u.panic > 0.0 or sim.ctl.portal_left > 0.0 or Parley.on(sim):
		m["at"] = u.pos
		m["walked"] = 0.0
		m["target"] = -1
		return
	var row: Dictionary = out["us" if u.team == 0 else "they"]
	var why: Dictionary = out["why"]
	var near: CombatUnit = sim._nearest(u.pos, foes)
	var gap: float = near.pos.distance_to(u.pos) - near.radius
	if near.pos.distance_to(u.pos) > 14.0:
		return
	row["man"] += dt
	var busy: bool = u.windup >= 0.0 or u.stagger > 0.0 or u.dodge_left > 0.0 or sim._gathering(u) or u.state in ["hit", "block", "attack", "weapon_swing"] and u.state_time < 0.6
	var can: bool = foes.any(func(o: CombatUnit) -> bool: return o.pos.distance_to(u.pos) - o.radius <= u.reach and (sim.bp.together(u.pos, o.pos) or u.style != "melee" and sim.bp.sees(u.pos, o.pos)))
	if u.state == "idle" and not busy and not can and gap < 10.0:
		row["gaze"] += dt
		_why(why, sim, u, "gaze", dt)
	if not busy and can and u.cooldown <= 0.0 and u.state in ["idle", "walk"]:
		row["limp"] += dt
		_why(why, sim, u, "limp", dt)
	var moved: Vector2 = u.pos - (m["at"] as Vector2)
	if u.state == "walk":
		m["walked"] = float(m["walked"]) + dt
		if moved.length() > 0.02:
			var dir: Vector2 = moved.normalized()
			if (m["dir"] as Vector2) != Vector2.ZERO and dir.dot(m["dir"]) < -0.5 and sim.time - float(m["when"]) < 1.0:
				row["turns"] += 1
				_why(why, sim, u, "turns", 1.0)
				_turn(why, sim, u, m)
			m["dir"] = dir
			m["when"] = sim.time
		if moved.length() < u.speed * dt * 0.2:
			row["stuck"] += dt
			_why(why, sim, u, "stuck", dt)
	m["at"] = u.pos
	if u.slot != int(m.get("slot", -1)):
		m["slot_at"] = sim.time
		m["slot"] = u.slot
	if u.target != int(m["target"]):
		m["new"] = sim.time
		var old: CombatUnit = sim.unit(int(m["target"])) if int(m["target"]) >= 0 else null
		if old != null and old.active():
			row["whims"] += 1
			_why(why, sim, u, "whims", 1.0)
		m["target"] = u.target
	if u.style != "melee" and foes.any(func(o: CombatUnit) -> bool: return o.style == "melee" and o.pos.distance_to(u.pos) < 1.9):
		row["pressed"] += dt
	var friends: Array[CombatUnit] = sim.in_it(u.team).filter(func(o: CombatUnit) -> bool: return o != u)
	if not friends.is_empty() and sim._nearest(u.pos, friends).pos.distance_to(u.pos) > 9.0:
		row["apart"] += dt
	if u.team == 0 and foes.size() > 1:
		var t: CombatUnit = sim.unit(u.target) if u.target >= 0 else null
		if t != null and t.active() and not t.boss and sim.in_it(0).filter(func(o: CombatUnit) -> bool: return o.target == t.uid).size() > 4 - int(friends.size() < 5):
			row["swarm"] += dt


func _why(why: Dictionary, sim: CombatSimulator, u: CombatUnit, what: String, n: float) -> void:
	var key: String = "%s %s %s %s%s" % ["us" if u.team == 0 else "they", what, u.style if u.team == 0 else u.kind, u.tag if u.tag_left > 0.0 else "-", " reload" if u.team == 0 and CombatRules.restocking(u) else ""]
	why[key] = float(why.get(key, 0.0)) + n
	if show and what in ["gaze", "limp"] and fmod(sim.time, 1.0) < 0.11:
		print("  %.1f %s %s at %s state %s cd %.1f target %d tag %s" % [sim.time, key, u.label, u.pos.snapped(Vector2(0.1, 0.1)), u.state, u.cooldown, u.target, u.tag])


## What a turn had to do with.
func _turn(why: Dictionary, sim: CombatSimulator, u: CombatUnit, m: Dictionary) -> void:
	var t: CombatUnit = sim.unit(u.target) if u.target >= 0 else null
	var gap: float = t.pos.distance_to(u.pos) - t.radius if t != null else 99.0
	var what: String = "another enemy" if sim.time - float(m.get("new", -9.0)) < 0.6 else "backs off" if u.style != "melee" and gap < 3.8 \
		else "another place" if sim.time - float(m.get("slot_at", -9.0)) < 0.6 else "in reach, shuffles" if gap <= u.reach + 0.3 else "enemy moved" if t != null and t.state == "walk" else "on the way"
	var key: String = "%s turn: %s, %s" % ["us" if u.team == 0 else "they", u.style, what]
	why[key] = float(why.get(key, 0.0)) + 1.0
