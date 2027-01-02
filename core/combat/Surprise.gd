class_name Surprise extends RefCounted
## You go up for one thing and find another. On open land, somewhere on the way, there is now and then something nobody was told about: a house on
## fire with somebody in it, one of theirs who has had enough, two of their bands at each other. The squad stops and says what it sees, the
## Master chooses, and what every choice costs and brings is written on it. Whoever says nothing leaves it to the one who leads.
## It lies in sim.tour["surprise"]: {kind, room, at, state "far"|"open"|"doing"|"done", left, pick, by, bands: [no], half: the bad moment is over}.
## Numbers and words: data/mechanics.json, "surprise", and everything that is no fight in data/met.json.


static func table() -> Dictionary:
	return Tables.table("mechanics")["surprise"]


static func kind_row(kind: String) -> Dictionary:
	return table()["kinds"][kind] if (table()["kinds"] as Dictionary).has(kind) else Tables.table("met")["kinds"][kind]


static func kinds() -> Array:
	return (table()["kinds"] as Dictionary).keys() + (Tables.table("met")["kinds"] as Dictionary).keys()


static func of(sim: CombatSimulator) -> Dictionary:
	return sim.tour.get("surprise", {})


static func row(sim: CombatSimulator) -> Dictionary:
	return kind_row(of(sim)["kind"])


static func options(sim: CombatSimulator) -> Array:
	return row(sim)["options"]


## The way they chose, and how it turned out where it could go either way: that was settled when the floor was laid.
static func chosen(sim: CombatSimulator) -> Dictionary:
	var o: Dictionary = options(sim)[int(of(sim)["pick"])]
	var other: Dictionary = o.get("or", {})
	return o.merged(other, true) if not other.is_empty() and float(of(sim).get("luck", 1.0)) < float(other["odds"]) else o


static func lay(s: GameSession, mission: String) -> void:
	var sim: CombatSimulator = s.raid
	if not Explore.on(sim) or mission != "" or sim.bp.patrol or not bool(table()["on"]) or sim.bp.floor_number < int(table()["from_floor"]) or sim.taken.has("held") or not Twists.leaves_room(sim, "surprise"):
		return
	var rng: DeterministicStream = s._next_stream("SURPRISE")
	if rng.chance(float(table()["chance"])):
		var met: Array = s.hearth.get_or_add("met", [])          # the same thing does not stand at every second way
		var can: Array = kinds().filter(func(k: String) -> bool: return not met.has(k) and (not kind_row(k).has("needs") or not s.memorial.fallen.is_empty()))
		put(sim, rng.pick(can), rng)
		if not of(sim).is_empty():
			met.append(of(sim)["kind"])
			while met.size() > int(table()["new"]):
				met.pop_front()


## Beside the way to the goal, where they will come past.
static func put(sim: CombatSimulator, kind: String, rng: DeterministicStream) -> void:
	var bp: FloorBlueprint = sim.bp
	var start: int = bp.room_of(Explore.middle(sim))
	var free: Array = bp.enemy_squad_definitions.filter(func(w: Dictionary) -> bool: return not w["goal"] and not w["ambush"] and not w["after_clear"] and not w.has("round") and int(w["room"]) != start)
	var rooms: Array = Wilds.way(bp).filter(func(r: int) -> bool: return r != start and r != bp.goal_room)
	var bands: Array = []
	if kind == "quarrel":
		if free.size() < 2:
			return
		bands = [int(free[0]["no"]), int(free[1]["no"])]
		rooms = [int(free[0]["room"])]
	else:                                # where nobody lives, if there is such a place. Otherwise they have to fight for it first
		var empty: Array = rooms.filter(func(r: int) -> bool: return not bp.enemy_squad_definitions.any(func(w: Dictionary) -> bool: return int(w["room"]) == r))
		rooms = empty if not empty.is_empty() else rooms
	if rooms.is_empty():
		return
	var room: int = rng.pick(rooms)
	sim.tour["surprise"] = {"kind": kind, "room": room, "at": bp.land.sites[room], "state": "far", "left": 0.0, "pick": -1, "by": "", "bands": bands, "half": false, "luck": rng.randf01()}


## Two bands who are busy with each other do not come for anybody while it is not decided.
static func holds(sim: CombatSimulator, w: Dictionary) -> bool:
	var q: Dictionary = of(sim)
	return not q.is_empty() and q["state"] != "done" and (q["bands"] as Array).has(int(w["no"]))


static func waits(sim: CombatSimulator) -> bool:
	return not of(sim).is_empty() and of(sim)["state"] in ["open", "doing"]


static func tick(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = of(sim)
	if q.is_empty() or q["state"] == "done" or sim.in_it(0).is_empty():
		return
	if not sim.in_it(1).is_empty():
		return                           # one thing after the other
	if q["state"] == "far":
		if sim.quiet > 1.0 and sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(q["at"]) < Explore.EYES and sim.bp.sees(u.pos, q["at"])):
			q["state"] = "open"
			q["left"] = float(table()["think"])
			var who: CombatUnit = _speaks(sim)
			q["by"] = who.hero.hero_id
			sim.events.append({"t": "surprise", "at": q["at"], "kind": q["kind"]})
			sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": str(row(sim)["sees"])})
		return
	q["left"] = float(q["left"]) - dt
	if q["state"] == "open":
		if float(q["left"]) <= 0.0:
			_choose(sim, _own_mind(sim), false)
		return
	var o: Dictionary = chosen(sim)
	if o.has("hurt"):                    # it costs whoever does it, never their life
		var u: CombatUnit = _doer(sim)
		if u != null and u.pos.distance_to(q["at"]) < 2.5:
			u.hp = maxf(u.max_hp * 0.1, u.hp - u.max_hp * float(o["hurt"]) * dt / float(o["takes"]))
			u.lowest = minf(u.lowest, u.ratio())
	if float(q["left"]) <= 0.0:
		_done(sim, o)


static func _speaks(sim: CombatSimulator) -> CombatUnit:
	for u: CombatUnit in sim.in_it(0):
		if u.leader:
			return u
	return sim.in_it(0)[0]


## Whoever is best on their feet does it, and sees it through.
static func _doer(sim: CombatSimulator) -> CombatUnit:
	var at_it: CombatUnit = sim.unit(int(of(sim).get("doer", -1)))
	if at_it != null and at_it.active():
		return at_it
	var best: CombatUnit = null
	for u: CombatUnit in sim.in_it(0):
		if best == null or u.max_hp * u.ratio() > best.max_hp * best.ratio():
			best = u
	if best != null:
		of(sim)["doer"] = best.uid
	return best


## Nobody told them anything: the one who leads does what they would do. The first way is the open-handed one.
static func _own_mind(sim: CombatSimulator) -> int:
	var u: CombatUnit = _speaks(sim)
	var fit: bool = sim.in_it(0).all(func(a: CombatUnit) -> bool: return a.ratio() > float(table()["fit"]))
	return 0 if fit and Mercy.listens(u) else options(sim).size() - 1


static func order(sim: CombatSimulator, i: int) -> Dictionary:
	var q: Dictionary = of(sim)
	if q.is_empty() or q["state"] != "open" or sim.outcome != "" or sim.ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if i < 0 or i >= options(sim).size():
		return {"ok": false, "reason": "Nobody understands that"}
	Rewatch.note(sim, "surprise", [i])
	_choose(sim, i, true)
	return {"ok": true, "reason": ""}


static func _choose(sim: CombatSimulator, i: int, told: bool) -> void:
	var q: Dictionary = of(sim)
	var o: Dictionary = options(sim)[i]
	q["pick"] = i
	q["state"] = "doing"
	q["left"] = float(o["takes"])
	q["told"] = told
	var u: CombatUnit = _speaks(sim)
	sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str(o["says"])})
	sim.timeline.append({"at": sim.time, "kind": "surprise", "hero": u.hero.hero_id, "name": u.label, "what": o["did"]})
	if float(q["left"]) <= 0.0:
		_done(sim, chosen(sim))


static func _done(sim: CombatSimulator, o: Dictionary) -> void:
	var q: Dictionary = of(sim)
	q["state"] = "done"
	if bool(o.get("warned", false)):
		sim.tour["warned"] = true
	if o.has("last_seen"):
		sim.mind["last_seen"] = {"uid": _speaks(sim).uid, "until": sim.time + float(o["last_seen"])}
	for u: CombatUnit in sim.in_it(0):
		u.hero.add_stress(float(o.get("stress", 0.0)))
		u.hp = minf(u.max_hp, u.hp + u.max_hp * float(o.get("heal", 0.0)))
	var worn: Dictionary = sim.tour.get_or_add("bands", {})
	var all: Array[Dictionary] = sim.bp.enemy_squad_definitions
	for i: int in (q["bands"] as Array).size():
		var how: float = float((o.get("bands", [1.0, 1.0]) as Array)[i])
		if how > 0.0:
			worn[int(q["bands"][i])] = how
			continue
		for n: int in range(sim.next_wave, all.size()):
			if int(all[n]["no"]) == int(q["bands"][i]):
				all.remove_at(n)
				break
	if o.has("goal"):                    # those who were let be are where it matters, later
		for w: Dictionary in all:
			if w["goal"]:
				worn[int(w["no"])] = float(o["goal"])
	sim.tour["order"] = all.map(func(w: Dictionary) -> int: return int(w["no"]))
	if o.has("then"):
		var u: CombatUnit = _speaks(sim)
		sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str(o["then"])})


## What a band is worth after what happened to it.
static func worn(sim: CombatSimulator, w: Dictionary) -> float:
	return float((sim.tour.get("bands", {}) as Dictionary).get(int(w.get("no", -1)), 1.0))


## Where they stand meanwhile. INF when they are there.
static func place(sim: CombatSimulator, u: CombatUnit) -> Vector2:
	var q: Dictionary = of(sim)
	var o: Dictionary = chosen(sim) if q["state"] == "doing" else {}
	var near: float = 0.9 if o.has("hurt") and _doer(sim) == u else 4.0
	if u.pos.distance_to(q["at"]) <= near:
		sim._face(u, q["at"])
		return Vector2.INF
	return q["at"]


static func bring_home(s: GameSession, r: Dictionary) -> void:
	var q: Dictionary = of(s.raid)
	if q.is_empty() or q["state"] != "done" or s.raid.outcome == "wipe":
		return
	var o: Dictionary = chosen(s.raid)
	for k: String in ["gold", "rations"]:
		if o.has(k):
			var n: int = roundi(float(s.raid.bp.reward["gold"]) * float(o[k])) if k == "gold" else int(o[k])
			s.citadel.set(k, maxf(0.0, s.citadel.get(k) + n))
	s.renown += int(o.get("renown", 0))
	if o.has("note"):
		Reputation.note(s, str(o["note"]))
	for id: String in r["survivors"]:
		s.hero(id).add_loyalty(float(o.get("loyalty", 0.0)))
	r["surprise"] = {"title": row(s.raid)["title"], "text": str(o["home"])}
	var u: CombatUnit = s.raid.unit(int(q.get("doer", -1))) if o.has("deed") else null
	if u != null and u.hero != null:     # written down by Deeds, with the rest of the day
		r["surprise"].merge({"deed": str(o["deed"]), "who": u.hero.hero_id})
