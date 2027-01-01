class_name HandOver extends RefCounted
## The command in somebody else's hands: one of the squad decides, and the Master only looks on. What they would do is who they are. They
## close the squad up or spread it out, calm whoever loses heart, use the ground, call the others in, and go home when it is enough:
## a reckless one later, a careful one sooner. Kept in sim.mind["command"]: {id, name, next, rest: {what: until}, did: [what], back}.
## What they order comes out of the fight itself, so a fight that is fought again needs no record of it. Only giving it away and
## taking it back are the Master's orders. Words and numbers: data/regard.json, "lead" and "command".


static func _words() -> Dictionary:
	return Regard.table()["lead"]


static func of(sim: CombatSimulator) -> Dictionary:
	return sim.mind.get("command", {})


## Whose it is now, or null when it is the Master's.
static func who(sim: CombatSimulator) -> CombatUnit:
	var c: Dictionary = of(sim)
	if c.is_empty() or c["back"]:
		return null
	for u: CombatUnit in sim.in_it(0):
		if u.hero != null and u.hero.hero_id == c["id"]:
			return u
	return null


static func _leader(sim: CombatSimulator) -> CombatUnit:
	for u: CombatUnit in sim.in_it(0):
		if u.leader and u.panic <= 0.0:
			return u
	return null


static func problem(sim: CombatSimulator, give: bool) -> String:
	if sim.outcome != "" or sim.ctl.evac_called:
		return "Too late for that"
	if not give:
		return "" if who(sim) != null else "You have it"
	if sim.mock_side == "monsters" or not sim.night.is_empty():
		return "Not here"
	if of(sim).get("back", false):
		return "You took it back. Nobody takes it twice"
	if who(sim) != null:
		return "They have it"
	return "" if _leader(sim) != null else "There is nobody to give it to"


## The one who would get it, by name.
static func leads(sim: CombatSimulator) -> String:
	return _leader(sim).label if _leader(sim) != null else ""


static func promised(s: GameSession, sim: CombatSimulator) -> bool:
	var to: String = str((Regard.you(s).get("lead", {}) as Dictionary).get("id", "-"))
	return _leader(sim) != null and _leader(sim).hero.hero_id == to


static func order(sim: CombatSimulator, give: bool) -> Dictionary:
	if problem(sim, give) != "":
		return {"ok": false, "reason": problem(sim, give)}
	Rewatch.note(sim, "lead", [give])
	if give:
		var u: CombatUnit = _leader(sim)
		sim.mind["command"] = {"id": u.hero.hero_id, "name": u.hero.given_name(), "next": sim.time + 1.0, "rest": {}, "did": [], "back": false}
		return {"ok": true, "reason": "", "line": str(_words()["given"]).format({"name": u.hero.given_name()})}
	var had: CombatUnit = who(sim)
	sim.mind["command"]["back"] = true
	had.hero.add_loyalty(-4.0)
	return {"ok": true, "reason": "", "line": str(_words()["back"]).format({"name": had.hero.given_name()})}


static func tick(sim: CombatSimulator) -> void:
	var c: Dictionary = of(sim)
	if c.is_empty() or c["back"] or sim.time < float(c["next"]) or sim.outcome != "" or sim.ctl.evac_called:
		return
	var n: Dictionary = Regard.table()["command"]
	c["next"] = sim.time + float(n["every"])
	var u: CombatUnit = who(sim)
	if u == null:                        # whoever had it is down. The next one does what has to be done
		var next: CombatUnit = _next(sim)
		if next == null:
			return
		c["id"] = next.hero.hero_id
		c["name"] = next.hero.given_name()
		u = next
	if u.panic > 0.0:
		return
	sim.led = true                       # not the Master's doing: nothing of it goes into the record of orders
	for what: String in ["home", "reserve", "calm", "ground", "stand"]:
		if sim.time >= float((c["rest"] as Dictionary).get(what, 0.0)) and _does(sim, u, what):
			c["rest"][what] = sim.time + float(n["rest"]) * (4.0 if what == "stand" else 1.0)
			(c["did"] as Array).append(what)
			sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str((_words()[what] as Array)[(c["did"] as Array).size() % (_words()[what] as Array).size()] if what != "stand"
				else _words()[what][int(_loose(u))]).format({"name": u.label})})
			sim.timeline.append({"at": sim.time, "kind": "led", "hero": u.hero.hero_id, "name": u.label, "what": _words()["did"][what]})
			break
	sim.led = false


static func _next(sim: CombatSimulator) -> CombatUnit:
	var best: CombatUnit = null
	for a: CombatUnit in sim.in_it(0):
		if a.hero != null and a.panic <= 0.0 and (best == null or a.hero.composure > best.hero.composure):
			best = a
	return best


static func _loose(u: CombatUnit) -> bool:
	return u.hero.has_trait("Reckless") or u.hero.has_trait("Hot-Blooded") or u.hero.has_trait("Lone Wolf") or u.style == "ranged"


## How badly off the squad may be before this one goes home with it. 0 to 1, of all they came with.
static func limit(h: HeroData) -> float:
	var n: Dictionary = Regard.table()["command"]
	var at: float = float(n["home"])
	for t: String in n["traits"]:
		at += float(n["traits"][t]) if h.has_trait(t) else 0.0
	return clampf(at, 0.12, 0.6)


static func _does(sim: CombatSimulator, u: CombatUnit, what: String) -> bool:
	var ours: Array[CombatUnit] = sim.in_it(0)
	var theirs: Array[CombatUnit] = sim.in_it(1)
	match what:
		"home":
			if theirs.is_empty() or sim.mock:
				return false
			var left: float = 0.0
			var came: int = 0
			for a: CombatUnit in sim.units:
				if a.team == 0 and a.hero != null:
					came += 1
					left += a.ratio() if a.active() else 0.0
			# with one foe left that is worse off than they are, nobody turns round
			if theirs.size() == 1 and theirs[0].ratio() < 0.15:
				return false
			return left / maxf(1.0, came) < limit(u.hero) and sim.emergency_evacuate()["ok"]
		"reserve":
			return not sim.keepers.is_empty() and ours.any(func(a: CombatUnit) -> bool: return a.ratio() < 0.45) and Reserve.problem(sim) == "" and Reserve.send(sim)["ok"]
		"calm":
			for a: CombatUnit in ours:
				if a.panic > 0.0:
					return sim.rally_flare(a.pos)["ok"]
		"ground":
			var i: int = Ground.best(sim)
			return i >= 0 and Ground.order(sim, i)["ok"]
		"stand":
			var to: String = "loose" if _loose(u) else "line"
			return theirs.size() > 1 and ours.size() > 1 and CombatRules.shift_problem(sim, to) == "" and CombatRules.shift(sim, to)["ok"]
	return false
