class_name Moments extends RefCounted
## What in a fight is worth going near for. Reads the events of one tick and says what happened, to whom and by whom.
## It only reads. A fight is the same every time, so whoever films plays it once without a picture, keeps this list and
## knows before the blow falls where the camera has to be.
##
## A moment: {kind, at: seconds into the fight, tick, who: uid of the one it is about, with: uid of the other or -1,
## also: a third one who belongs in the picture or -1, name, other, where: {uid: position} of everybody standing}

const KINDS: Array[String] = ["kill", "boss_kill", "fall", "parry", "shield", "hold", "throw", "awaken", "heavy", "break", "block"]
## What wins when two things happen at once.
const WORTH: Dictionary = {"boss_kill": 10.0, "keeper": 9.0, "awaken": 9.0, "shield": 8.0, "fall": 7.0, "parry": 7.0, "throw": 6.0, "heavy": 5.0, "break": 5.0, "kill": 4.0, "hold": 2.0, "block": 1.0}


static func read(sim: CombatSimulator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in sim.events:
		match str(e["t"]):
			"die":
				var u: CombatUnit = sim.unit(int(e["uid"]))
				out.append(_moment(sim, "boss_kill" if u.boss else "kill", _struck_by(sim, u.uid), u.uid))
			"hero_die":
				out.append(_moment(sim, "fall", int(e["uid"]), _nearest_foe(sim, int(e["uid"]))))
			"keeper":
				out.append(_moment(sim, "keeper", int(e["uid"]), _nearest_foe(sim, int(e["uid"]))))
			"block":
				out.append(_moment(sim, "block", int(e["uid"]), _nearest_foe(sim, int(e["uid"]))))
			"awaken":
				out.append(_moment(sim, "awaken", int(e["uid"]), _nearest_foe(sim, int(e["uid"]))))
			"callout" when str(e["kind"]) == "parry":
				out.append(_moment(sim, "parry", int(e["uid"]), _nearest_foe(sim, int(e["uid"]))))
			"callout" when str(e["kind"]) == "shield":
				out.append(_moment(sim, "shield", int(e["uid"]), _nearest_foe(sim, int(e["uid"])), int(e["over"])))
			"intercept":
				out.append(_moment(sim, "hold", int(e["by"]), int(e["uid"])))
			"shoot" when str(e["kind"]) == "thrown":
				var to: int = -1
				for s: Dictionary in sim.shots:
					if int(s["from"]) == int(e["uid"]) and str(s["kind"]) == "thrown":
						to = int(s["to"])
				out.append(_moment(sim, "throw", int(e["uid"]), to))
			"impact" when not bool(e.get("small", false)):
				var boss: CombatUnit = sim.the_boss()
				if boss != null:
					out.append(_moment(sim, "heavy", boss.uid, _under(sim, e["at"])))
			"guard_break", "part_break":
				out.append(_moment(sim, "break", int(e["uid"]), _nearest_foe(sim, int(e["uid"]))))
	for u: CombatUnit in sim.units:              # let go after "Hold back", in the tick in which they turn round
		if u.team == 1 and u.special_cd.has("leaving") and not u.has_meta("seen_off"):
			u.set_meta("seen_off", true)            # not part of the fight: it is never saved
			out.append(_moment(sim, "mercy", u.uid, _nearest_foe(sim, u.uid)))
	return out


static func _moment(sim: CombatSimulator, kind: String, who: int, other: int, third: int = -1) -> Dictionary:
	var where: Dictionary = {}
	for u: CombatUnit in sim.units:
		if u.active() or u.uid in [who, other, third]:
			where[u.uid] = u.pos
	var a: CombatUnit = sim.unit(who)
	var b: CombatUnit = sim.unit(other)
	return {"kind": kind, "at": sim.time, "tick": sim.ticks, "who": who, "with": other, "also": third, "name": a.label if a != null else "", "other": b.label if b != null else "", "where": where}


## Who landed the blow somebody died of. It is announced in the same tick, before or after the death.
static func _struck_by(sim: CombatSimulator, uid: int) -> int:
	for e: Dictionary in sim.events:
		if e["t"] == "hit" and int(e["uid"]) == uid:
			return int(e["by"])
	return _nearest_foe(sim, uid)


## Whom a heavy blow was for: somebody it hurt or who blocked it, and of those the nearest to where it came down.
static func _under(sim: CombatSimulator, at: Vector2) -> int:
	var hit: Array[int] = []
	for e: Dictionary in sim.events:
		if str(e["t"]) in ["hurt", "block"]:
			hit.append(int(e["uid"]))
	var best: CombatUnit = null
	for u: CombatUnit in sim.units:
		if u.team == 0 and (hit.has(u.uid) or hit.is_empty() and u.active()) and (best == null or u.pos.distance_squared_to(at) < best.pos.distance_squared_to(at)):
			best = u
	return best.uid if best != null else -1


static func _nearest_foe(sim: CombatSimulator, uid: int) -> int:
	var u: CombatUnit = sim.unit(uid)
	var best: CombatUnit = null
	for o: CombatUnit in sim.units:
		if u != null and o.team != u.team and o.active() and (best == null or o.pos.distance_squared_to(u.pos) < best.pos.distance_squared_to(u.pos)):
			best = o
	return best.uid if best != null else -1
