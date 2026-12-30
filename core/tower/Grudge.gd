class_name Grudge extends RefCounted
## An enemy that got away hurt and remembers who hurt it. It waits a floor higher and comes for that one person, and only if they come.
## GameSession.grudge: {last: day} between two, else {kind, name, lost, by, by_id, floor, day, looks}. One at a time.
## CombatSimulator.grudge: {uid, kind, name, by, by_id, killer}. Kills it whom it came for, Nemesis takes over: then it has their weapon as well.
## Numbers and words in data/known.json.


static func table() -> Dictionary:
	return KnownMasters.table()["grudge"]


static func words(key: String, s: GameSession, more: Dictionary = {}) -> String:
	return str(table()[key]).format(s.grudge.merged(more, true))


static func is_one(s: GameSession) -> bool:
	return s.grudge.has("name")


static func _over(s: GameSession) -> void:
	s.grudge = {"last": s.clock.day()}


static func dawn(s: GameSession) -> void:
	if is_one(s) and s.hero(s.grudge["by_id"]) == null:
		s.say(words("gone", s))
		_over(s)


## Whether it is on this floor or below: it follows, though not to a chieftain.
static func _here(s: GameSession, floor_num: int, mission: String) -> bool:
	return is_one(s) and mission == "" and not SideDoors.is_door(floor_num) and floor_num >= int(s.grudge["floor"]) and Nemesis.place(floor_num) == floor_num


static func line(s: GameSession, floor_num: int, mission: String) -> String:
	return words("line_here", s) if _here(s, floor_num, mission) else ""


# ------------------------------------------------------------------ in the fight

static func wait_for(s: GameSession, mission: String) -> void:
	if _here(s, s.raid.bp.floor_number, mission) and s.raid_squad.has(s.grudge["by_id"]) and s.raid.hunter.is_empty():
		s.raid.grudge = {"uid": -1, "kind": s.grudge["kind"], "name": s.grudge["name"], "by": s.grudge["by"], "by_id": s.grudge["by_id"], "killer": ""}


static func enter(sim: CombatSimulator, at: Vector2) -> void:
	var m: CombatUnit = sim._spawn(sim.grudge["kind"], (at + Vector2(0.6, 1.4)).clamp(Vector2(1, 1), sim.bp.size - Vector2(1, 1)), table()["elite"])
	m.label = sim.grudge["name"]
	sim.grudge["uid"] = m.uid
	sim.events.append({"t": "grudge", "uid": m.uid, "by": sim.grudge["by"]})
	sim.timeline.append({"at": sim.time, "kind": "grudge", "name": m.label, "with": sim.grudge["by"]})


## Metres nearer somebody seems to it because it came for them. And whoever was left behind goes round whom they know.
static func pull(sim: CombatSimulator, u: CombatUnit, h: CombatUnit) -> float:
	if u.uid == int(sim.grudge.get("uid", -1)) and h.hero.hero_id == sim.grudge["by_id"]:
		return float(table()["pull"])
	if u.kind == LeftBehind.KIND and h.hero.hero_id == sim.guest.get("friend", ""):
		return -float(LeftBehind.table()["friend"])
	return 0.0


static func fell(sim: CombatSimulator, m: CombatUnit, by: CombatUnit) -> void:
	if m.uid == int(sim.grudge.get("uid", -1)):
		sim.grudge["killer"] = by.hero.hero_id


# ------------------------------------------------------------------ afterwards

## After Nemesis.after(), which may have made more of it.
static func after(s: GameSession, r: Dictionary) -> void:
	if not is_one(s):
		_begin(s)
		return
	var h: HeroData = s.hero(s.grudge["by_id"])
	if h == null or not (r["survivors"] as Array).has(h.hero_id) and s.raid_squad.has(h.hero_id):
		_over(s)                         # it has what it came for
		return
	if s.raid.grudge.is_empty():
		_looked(s)
		return
	var m: CombatUnit = s.raid.unit(int(s.raid.grudge["uid"]))
	if m == null:
		return                           # they left before it came
	if m.dead:
		var own: bool = s.raid.grudge["killer"] == h.hero_id
		var by: HeroData = s.hero(s.raid.grudge["killer"])
		h.add_stress(-14.0 if own else -8.0)
		h.add_composure(4.0 if own else 1.0)
		if own:
			h.remember({"kind": "settled", "day": s.clock.day(), "floor": s.raid.bp.floor_number, "who": s.grudge["name"], "who_id": s.grudge["name"]})
		s.say(words("own" if own else "others", s, {"killer": by.given_name() if by != null else "Somebody"}), "good")
		_over(s)
	elif m.gone:
		var up: int = Nemesis.place(s.raid.bp.floor_number + 1)
		s.grudge["floor"] = up if up <= TowerGenerator.top_floor() else s.raid.bp.floor_number
		s.say(words("again", s), "bad")


static func _looked(s: GameSession) -> void:
	if not _here(s, s.raid.bp.floor_number, s.raid.bp.mission) or s.raid_squad.has(s.grudge["by_id"]):
		return
	s.grudge["looks"] = int(s.grudge["looks"]) + 1
	var enough: bool = int(s.grudge["looks"]) >= int(table()["looks"])
	s.say(words("gave_up" if enough else "looked", s, {"floor": s.raid.bp.floor_number}), "plain" if enough else "bad")
	if enough:
		_over(s)


static func _begin(s: GameSession) -> void:
	var floor_num: int = s.raid.bp.floor_number
	if SideDoors.is_door(floor_num) or s.raid.bp.mission != "" or floor_num < int(table()["from_floor"]) or Nemesis.place(floor_num + 1) > TowerGenerator.top_floor() \
			or s.raid.outcome == "wipe" or s.clock.day() - int(s.grudge.get("last", -99)) < int(table()["rest"]):
		return
	var best: CombatUnit = null
	for m: CombatUnit in s.raid.units:
		if m.team == 1 and m.gone and not m.boss and m.elite == "" and (table()["kinds"] as Array).has(m.kind) and _by(s, m) != "" \
				and m.ratio() < float(table()["hurt"]) and (best == null or m.ratio() < best.ratio()):
			best = m
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "REMEMBER", 100000 + int(s.cursors["RAID"]))
	if best == null or not rng.chance(float(table()["chance"])):
		return
	var called: Array = rng.pick(table()["names"])
	var h: HeroData = s.hero(_by(s, best))
	s.grudge = {"kind": best.kind, "name": called[0], "lost": called[1], "by": h.given_name(), "by_id": h.hero_id, "floor": Nemesis.place(floor_num + 1), "day": s.clock.day(), "looks": 0}
	s.say(words("away", s), "bad")


## Whoever hurt it most and is still here.
static func _by(s: GameSession, m: CombatUnit) -> String:
	var out: String = ""
	for id: String in m.scars:
		if s.hero(id) != null and (out == "" or float(m.scars[id]) > float(m.scars[out])):
			out = id
	return out
