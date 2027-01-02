class_name Oddities extends RefCounted
## Small things in the Tower that are not right: a warm stair, a cup still wet, somebody who counts. Nobody explains them. Each comes once in an
## account, in a quiet moment, and is then written into the house book. Words and numbers: data/oddities.json.
## s.hearth["oddities"]: [{id, day, floor}]. In a fight: sim.mind["odd"] {id, dead, many, told}.


static func table() -> Dictionary:
	return Tables.table("oddities")


static func seen(s: GameSession) -> Array:
	return s.hearth.get("oddities", [])


static func _can(s: GameSession, row: Dictionary) -> bool:
	match str(row.get("when", "")):
		"dead":
			return s.memorial.fallen.any(func(f: Dictionary) -> bool: return s.clock.day() - int(f["day"]) <= 10)
		"tenth":
			return s.raid.bp.floor_number % 10 == 0
		"again", "loud":
			return s.raid.bp.floor_number <= s.floors_cleared
	return true


static func lay(s: GameSession, mission: String) -> void:
	if mission != "" or s.raid == null or s.raid.mock or SideDoors.is_door(s.raid.bp.floor_number):
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "ODDITY", int(s.cursors["RAID"]))
	if not rng.chance(float(table()["chance"])):
		return
	var had: Array = seen(s).map(func(o: Dictionary) -> String: return o["id"])
	var can: Array = (table()["all"] as Dictionary).keys().filter(func(id: String) -> bool: return not had.has(id) and _can(s, table()["all"][id]))
	var due: Array = can.filter(func(id: String) -> bool: return table()["all"][id].has("when"))      # what fits only now comes before what always fits
	if can.is_empty():
		return
	s.raid.mind["odd"] = {"id": rng.pick(due if not due.is_empty() else can), "told": false,
		"dead": str(s.memorial.fallen[-1]["name"]).get_slice(" ", 0) if not s.memorial.fallen.is_empty() else ""}


## In the first quiet moment.
static func tick(sim: CombatSimulator) -> void:
	var o: Dictionary = sim.mind.get("odd", {})
	if o.is_empty() or o["told"] or sim.quiet < float(table()["after"]) or not sim.in_it(1).is_empty() or sim.in_it(0).size() < 2 or Camp.on(sim) or Surprise.waits(sim) or WayBack.on(sim):
		return
	o["told"] = true
	var row: Dictionary = table()["all"][o["id"]]
	var ours: Array[CombatUnit] = sim.in_it(0)
	var who: CombatUnit = ours[DeterministicStream.derive(sim.body_seed, "oddity", 0).range_i(0, ours.size() - 1)]
	sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": "%s: %s" % [who.label, str(row["says"]).format({"dead": o["dead"], "many": ours.size()})]})
	for u: CombatUnit in ours:
		u.hero.add_stress(float(row.get("stress", 0.0)))
		u.hero.add_composure(float(row.get("composure", 0.0)))


static func bring_home(s: GameSession, r: Dictionary) -> void:
	var o: Dictionary = s.raid.mind.get("odd", {})
	if o.is_empty() or not o["told"] or (r["survivors"] as Array).is_empty():
		return                                  # nobody is left to tell of it
	(s.hearth.get_or_add("oddities", []) as Array).append({"id": o["id"], "day": s.clock.day(), "floor": s.raid.bp.floor_number})
	r["odd"] = str(table()["all"][o["id"]]["home"])
