class_name EmptyPlace extends RefCounted
## Stage 2: the place of somebody who died. For a few trips the others leave room for them without a word, and enemies who feared them
## guard that side until one of them comes near enough to know better. Words and numbers in data/salin_empty.json.
## GameSession.salin["empty"]: [] or [{id, name, side, days, trips, shown}]. ["empty_slain"]: person -> {kind: how many they killed}, nobody else
## counts that. ["empty_seen"]: people whose place fools nobody any more, because somebody got away who knew.
## mind["salin"]["empty"]: {id, name, side, first, feared: [kinds], out, by: uid, at, off, up: how many of ours stood when off was chosen,
##   look: {uid: {left, way: "guard"|"round"}}, had: [uids], slain: {id: {kind: n}}, seen: [ids]}. id "" while there is no place.


static func table() -> Dictionary:
	return Tables.table("salin_empty")


# ------------------------------------------------------------------ before the fight

static func lay(s: GameSession) -> void:
	if not Salin.in_fight(s.raid, "empty") or not s.raid.night.is_empty():
		return                           # who creeps past a guard leaves no gaps
	var slain: Dictionary = {}
	for u: CombatUnit in s.raid.units:
		if u.hero != null and (s.salin.get("empty_slain", {}) as Dictionary).has(u.hero.hero_id):
			slain[u.hero.hero_id] = (s.salin["empty_slain"][u.hero.hero_id] as Dictionary).duplicate()
	for id: String in s.support:             # whoever holds the portal may still be sent in
		if (s.salin.get("empty_slain", {}) as Dictionary).has(id):
			slain[id] = (s.salin["empty_slain"][id] as Dictionary).duplicate()
	var d: Dictionary = {"id": "", "slain": slain, "seen": (s.salin.get("empty_seen", []) as Array).duplicate()}
	s.raid.mind["salin"]["empty"] = d
	var all: Array = s.salin.get("empty", [])
	if not all.is_empty():
		var p: Dictionary = all[0]
		_open(s.raid, p["id"], p["name"], p["side"], not bool(p["shown"]), (s.salin.get("empty_slain", {}) as Dictionary).get(p["id"], {}))


static func here(sim: CombatSimulator) -> bool:
	return Salin.in_fight(sim, "empty") and (sim.mind["salin"] as Dictionary).has("empty") and str(sim.mind["salin"]["empty"]["id"]) != ""


static func _open(sim: CombatSimulator, id: String, name: String, side: String, first: bool, slain: Dictionary) -> void:
	var d: Dictionary = sim.mind["salin"]["empty"]
	var feared: Array = [] if (d["seen"] as Array).has(id) else slain.keys().filter(func(k: String) -> bool: return int(slain[k]) >= int(table()["often"]))
	d.merge({"id": id, "name": name, "side": side, "first": first, "feared": feared, "out": false, "by": -1, "at": Vector2.INF, "off": Vector2.ZERO, "up": -1, "look": {}, "had": []}, true)
	_settle(sim, d, INF)


## Where somebody usually stands: a bow behind, a blade in front, and whoever has the wing in this formation on that wing.
static func side_of(sim: CombatSimulator, u: CombatUnit) -> String:
	var wing: float = sim._formation_place(u).y
	if absf(wing) >= float(table()["wing"]):
		return "right" if wing > 0.0 else "left"
	return "front" if u.style == "melee" else "back"


## How many fights two people have come home from together. Drill keeps it.
static func _trips(a: HeroData, id: String) -> int:
	return int((a.habits.get("with", {}) as Dictionary).get(id, 0))


## Enough of these knew them well enough to leave room. This trip counts, though nobody has written it down yet.
static func _missed(id: String, living: Array) -> bool:
	return living.filter(func(h: HeroData) -> bool: return h.hero_id != id and _trips(h, id) + 1 >= int(table()["trips"])).size() >= int(table()["friends"])


## What each of ours killed in this fight: whoever struck it last.
static func _killed(sim: CombatSimulator, u: CombatUnit) -> Dictionary:
	var out: Dictionary = {}
	for m: CombatUnit in sim.units:
		if m.team == 1 and m.dead and not m.boss and int(m.lived.get("last", -1)) == u.uid:
			out[m.kind] = int(out.get(m.kind, 0)) + 1
	return out


static func _sum(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate()
	for k: String in b:
		out[k] = int(out.get(k, 0)) + int(b[k])
	return out


# ------------------------------------------------------------------ in the fight

static func fell(sim: CombatSimulator, u: CombatUnit) -> void:
	if not Salin.in_fight(sim, "empty") or not (sim.mind["salin"] as Dictionary).has("empty"):
		return
	var id: String = u.hero.hero_id
	if _missed(id, sim.living(0).filter(func(a: CombatUnit) -> bool: return a != u and a.hero != null).map(func(a: CombatUnit) -> HeroData: return a.hero)):
		_open(sim, id, u.label, side_of(sim, u), true, _sum((sim.mind["salin"]["empty"]["slain"] as Dictionary).get(id, {}), _killed(sim, u)))


## Whether anybody has time for this: not at a fire, not in hiding, not on the way out.
static func _free(sim: CombatSimulator) -> bool:
	return sim.outcome == "" and not sim.ctl.evac_called and not Camp.on(sim) and not Surprise.waits(sim) and not WayBack.on(sim)


static func tick(sim: CombatSimulator, dt: float) -> void:
	if not here(sim):
		return
	var d: Dictionary = sim.mind["salin"]["empty"]
	_settle(sim, d, float(table()["pace"]) * dt)
	for uid: int in (d["look"] as Dictionary).keys():
		var m: CombatUnit = sim.unit(uid)
		d["look"][uid]["left"] = float(d["look"][uid]["left"]) - dt
		if float(d["look"][uid]["left"]) <= 0.0 or m == null or not m.active():
			d["look"].erase(uid)
	if bool(d["out"]) or (d["feared"] as Array).is_empty() or (d["at"] as Vector2) == Vector2.INF:
		return
	var near: float = float(table()["learns"])
	for m: CombatUnit in sim.in_it(1):
		if (d["feared"] as Array).has(m.kind) and m.pos.distance_to(d["at"]) < near and sim.bp.together(m.pos, d["at"]):
			_learn(sim, d, m)
			return
	for shot: Dictionary in sim.shots:   # or from far off: an arrow comes down there and nobody lifts a shield
		var by: CombatUnit = sim.unit(int(shot["from"]))
		var to: CombatUnit = sim.unit(int(shot["to"]))
		if by != null and to != null and by.team == 1 and by.active() and (d["feared"] as Array).has(by.kind) \
				and to.pos.distance_to(d["at"]) < near and (shot["at"] as Vector2).distance_to(to.pos) < 1.2:
			_learn(sim, d, by)
			return


static func _learn(sim: CombatSimulator, d: Dictionary, m: CombatUnit) -> void:
	d["out"] = true
	d["by"] = m.uid
	d["look"] = {}
	sim.events.append({"t": "empty_seen", "uid": m.uid, "at": d["at"], "id": d["id"]})
	sim.events.append({"t": "callout", "kind": "empty", "uid": m.uid, "text": str(table()["seen"])})


## The gap goes where the leader goes, at a walk, and never through a wall.
static func _settle(sim: CombatSimulator, d: Dictionary, step: float) -> void:
	var up: Array[CombatUnit] = sim.in_it(0)
	if up.is_empty():
		return
	var lead: CombatUnit = up[0]
	for u: CombatUnit in up:
		if u.leader:
			lead = u
	if int(d["up"]) != up.size():
		d["up"] = up.size()
		d["off"] = _gap(sim, d["side"], lead, up)
	var to: Vector2 = lead.pos + (d["off"] as Vector2)
	to = sim.bp.land.beside(to, lead.pos) if sim.bp.land != null else to.clamp(Vector2(0.8, 0.8), sim.bp.size - Vector2(0.8, 0.8))
	d["at"] = to if (d["at"] as Vector2) == Vector2.INF or step == INF else (d["at"] as Vector2).move_toward(to, step)


## The spot on that side of the leader where nobody else has their place anyway. So nobody has to be kept out of it for long.
## One behind the other needs more room than side by side, or nobody could see that there is a gap.
static func _gap(sim: CombatSimulator, side: String, lead: CombatUnit, up: Array[CombatUnit]) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var top: float = -INF
	for turn: float in table()["turn"]:
		for far: float in table()["far"]:
			var p: Vector2 = Vector2.from_angle(deg_to_rad(float(table()["sides"][side]) + turn)) * far
			var free: float = float(table()["clear"])
			for u: CombatUnit in up:
				var from: Vector2 = p - (_stand(sim, u) - _stand(sim, lead))
				free = minf(free, Vector2(from.x, from.y * float(table()["deep"])).length())
			var score: float = free * 3.0 - far * 0.3 - absf(turn) * 0.004
			if score > top:
				top = score
				best = p
	return best


static func _stand(sim: CombatSimulator, u: CombatUnit) -> Vector2:
	if Explore.on(sim) or str(sim.plan.get("formation", "loose")) != "loose":
		return sim._formation_place(u) * (0.8 if Explore.on(sim) else 1.0)
	return Vector2((0.6 if u.uid % 2 == 0 else -0.6) + (0.0 if u.style == "melee" else -2.4), (u.uid - 2) * 1.5)      # as in CombatSimulator._advance


## Whoever has nothing better to do edges out of it, and goes on with what they were doing: this never takes a turn from anybody.
static func turn(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if not here(sim) or not _free(sim) or u.order_left > 0.0 or u.windup >= 0.0 or sim._ward_stands() or float(u.special_cd.get("pinned", 0.0)) > 0.0:
		return false
	var d: Dictionary = sim.mind["salin"]["empty"]
	var off: Vector2 = u.pos - (d["at"] as Vector2)
	var room: float = float(table()["room"])
	if u.leader or off.length() >= room or not sim.bp.together(u.pos, d["at"]):
		return false
	for m: CombatUnit in sim.in_it(1):
		if m.pos.distance_to(u.pos) - m.radius < maxf(float(table()["calm"]), u.reach):
			return false
	var before: Vector2 = u.pos
	u.pos += (off.normalized() if off.length() > 0.05 else Vector2(0, 1 if u.uid % 2 == 0 else -1)) * minf(float(table()["edge"]) * dt, room - off.length())
	sim._keep_inside(u, before)
	return false


## True while one of them stands with its guard up toward somebody who is not there, or goes round them.
static func foe_turn(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if not here(sim) or not _free(sim):
		return false
	var d: Dictionary = sim.mind["salin"]["empty"]
	if bool(d["out"]) or u.boss or not (d["feared"] as Array).has(u.kind):
		return false
	var t: Dictionary = table()
	var at: Vector2 = d["at"]
	var look: Dictionary = d["look"]
	var closest: CombatUnit = sim._nearest(u.pos, sim.in_it(0))
	var busy: bool = u.order_left > 0.0 or u.special_cd.has("leaving") or float(u.special_cd.get("rout", 0.0)) > 0.0 or closest == null \
		or closest.pos.distance_to(u.pos) - closest.radius < float(t["lets_go"]) or sim.telegraphs.any(func(w: Dictionary) -> bool: return w["uid"] == u.uid)
	if busy:
		look.erase(u.uid)
		return false
	if not look.has(u.uid):
		var had: Array = d["had"]
		if had.has(u.uid) or had.size() >= int(t["many"]) or look.size() >= int(t["at_once"]) or u.pos.distance_to(at) > float(t["sees"]) or not sim.bp.sees(u.pos, at):
			return false
		var way: String = "round" if u.style == "melee" and had.size() % 2 == 1 else "guard"
		had.append(u.uid)
		look[u.uid] = {"left": float(t["round"] if way == "round" else t["looks"]), "way": way}
	if look[u.uid]["way"] == "round":
		var mid: Vector2 = Explore.middle(sim)
		sim._walk(u, mid + (mid - at).normalized() * 2.5, dt, 1.0)
	else:
		u.set_state("block")
	sim._face(u, at)
	return true


# ------------------------------------------------------------------ afterwards

static func after(s: GameSession, r: Dictionary) -> void:
	if not Salin.on(s, "empty"):
		return
	var slain: Dictionary = s.salin.get_or_add("empty_slain", {})
	for u: CombatUnit in s.raid.units:
		if u.hero != null:
			var more: Dictionary = _killed(s.raid, u)
			if not more.is_empty():
				slain[u.hero.hero_id] = _sum(slain.get(u.hero.hero_id, {}), more)
	var all: Array = s.salin.get_or_add("empty", [])
	var d: Dictionary = (s.raid.mind.get("salin", {}) as Dictionary).get("empty", {})
	if here(s.raid) and bool(d["out"]):
		var by: CombatUnit = s.raid.unit(int(d["by"]))
		if by != null and not by.dead and not (s.salin.get_or_add("empty_seen", []) as Array).has(d["id"]):
			s.salin["empty_seen"].append(d["id"])
	if not all.is_empty():
		all[0]["trips"] = int(all[0]["trips"]) - 1
		all[0]["shown"] = true
	_leave(s, r, all)
	_close(s)
	_tidy(s)


## The last of those who did not come back and whom enough of the living knew.
static func _leave(s: GameSession, r: Dictionary, all: Array) -> void:
	var living: Array = (r["survivors"] as Array).map(func(id: String) -> HeroData: return s.hero(id)).filter(func(h: HeroData) -> bool: return h != null)
	var fallen: Array = []
	if r.has("taken") and s.taken.has("hero"):
		var h: HeroData = HeroData.from_dict(s.taken["hero"])
		fallen.append([h.hero_id, h.given_name(), "front" if Habits.style_of(h) == "melee" else "back"])
	for e: Dictionary in s.raid.timeline:
		if e["kind"] == "death":
			for u: CombatUnit in s.raid.units:
				if u.dead and u.hero != null and u.hero.hero_id == str(e["hero"]):
					fallen.append([u.hero.hero_id, u.hero.given_name(), side_of(s.raid, u)])
	fallen.reverse()
	for f: Array in fallen:
		if _missed(f[0], living):
			all.assign([{"id": f[0], "name": f[1], "side": f[2], "days": int(table()["lasts"]["days"]), "trips": int(table()["lasts"]["trips"]), "shown": false}])
			return


static func dawn(s: GameSession) -> void:
	var all: Array = s.salin.get("empty", [])
	if not Salin.on(s, "empty") or all.is_empty():
		return
	all[0]["days"] = int(all[0]["days"]) - 1
	_close(s)


## Somebody closes the gap. Whoever came back after all needs nobody to say so.
static func _close(s: GameSession) -> void:
	var all: Array = s.salin["empty"]
	if all.is_empty():
		return
	var p: Dictionary = all[0]
	if s.hero(p["id"]) != null:
		all.clear()
	elif int(p["days"]) <= 0 or int(p["trips"]) <= 0:
		var who: HeroData = null
		for h: HeroData in s.heroes:
			if who == null or _trips(h, p["id"]) > _trips(who, p["id"]):
				who = h
		var lines: Array = table()["closed"]
		s.say(str(lines[1 if who == null else s.clock.day() % lines.size()]).format({"who": who.given_name() if who != null else "", "name": p["name"]}), "bond")
		all.clear()


## Whoever is gone for good and has no place left needs no list of kills.
static func _tidy(s: GameSession) -> void:
	var slain: Dictionary = s.salin["empty_slain"]
	for id: String in slain.keys():
		if s.hero(id) == null and str(s.taken.get("id", "")) != id and not (s.salin["empty"] as Array).any(func(p: Dictionary) -> bool: return p["id"] == id):
			slain.erase(id)
