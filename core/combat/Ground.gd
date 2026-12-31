class_name Ground extends RefCounted
## The land as a weapon. In open country a few places are good for more than standing on: a cracked wall that can be brought down, dry
## grass that burns, thin ice that does not carry anybody in iron. People see it and use it by themselves when it is worth it: at least two of
## the enemy in the way, or a big one, and none of their own. The Master can call for it at any time. Goblins with fire use the grass too.
## Where the places are comes from the seed and the floor, so everybody finds the same. They lie in sim.tour["ground"]:
## [{kind, at, radius, room, done, called, work}]. Numbers and words: data/mechanics.json, "ground".


static func table() -> Dictionary:
	return Tables.table("mechanics")["ground"]


static func row(p: Dictionary) -> Dictionary:
	return table()["kinds"][p["kind"]]


static func places(sim: CombatSimulator) -> Array:
	return sim.tour.get("ground", [])


## One beside most of the bands, where there is something to use.
static func lay(s: GameSession) -> void:
	var sim: CombatSimulator = s.raid
	if not Explore.on(sim) or not bool(table()["on"]):
		return
	var l: Country = sim.bp.land
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "GROUND", sim.bp.floor_number)
	var out: Array = []
	var rooms: Array = []
	for w: Dictionary in sim.bp.enemy_squad_definitions:
		if not rooms.has(int(w["room"])):
			rooms.append(int(w["room"]))
	for room: int in rooms:
		if out.size() >= int(table()["most"]) or not rng.chance(float(table()["share"])):
			continue
		var site: Vector2 = l.sites[room]
		var wall: Vector2 = Vector2.INF
		var turn: float = rng.range_f(0.0, TAU)
		for i: int in 24:                # a wall somebody stands under, near where they are
			var way: Vector2 = Vector2.from_angle(turn + TAU * i / 24.0)
			var foot: Vector2 = l.beside(site + way * 7.0, site)
			if foot.distance_to(site) > 1.5 and foot.distance_to(site) < 6.0 and l.at(foot + way * 0.7) in [Country.WALL, Country.ROCK]:
				wall = foot - way * 0.8
				break
		var kind: String = "wall" if wall != Vector2.INF and rng.chance(0.6) else "ice" if not sim.winter.is_empty() else "grass"
		var at: Vector2 = wall if kind == "wall" else l.beside(site + Vector2.from_angle(turn) * rng.range_f(1.0, 3.0), site)
		if kind != "wall" and not l.airy(at, 1.2):
			continue
		if sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(at) < 5.0):
			continue                     # not where they come in
		out.append({"kind": kind, "at": at, "radius": float(table()["kinds"][kind]["radius"]), "room": room, "done": false, "called": false, "work": 0.0})
	sim.tour["ground"] = out


## Nothing burns in the rain.
static func _wet(sim: CombatSimulator, p: Dictionary) -> bool:
	return p["kind"] == "grass" and Wild.wet(sim)


static func _in(p: Dictionary, units: Array) -> Array:
	return units.filter(func(u: CombatUnit) -> bool: return u.pos.distance_to(p["at"]) < float(p["radius"]) and not u.hidden and not Parley.parted(u))


## What it would hit. Two small ones are worth it, or one that is not small. Ice only minds the heavy.
static func worth(sim: CombatSimulator, p: Dictionary) -> int:
	var n: int = 0
	if _wet(sim, p):
		return 0
	for m: CombatUnit in _in(p, sim.in_it(1)):
		if p["kind"] == "ice" and not heavy(m):
			continue
		n += 2 if m.boss or m.elite != "" or p["kind"] == "ice" else 1
	return n


static func heavy(u: CombatUnit) -> bool:
	return u.boss or u.armor >= float(table()["heavy"])


## True when this is what they are busy with.
static func turn(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	for p: Dictionary in places(sim):
		if p["done"] or p["at"].distance_to(u.pos) > float(table()["called" if p["called"] else "reach"]):
			continue
		if not p["called"] and (worth(sim, p) < 2 or not _in(p, sim.in_it(0)).is_empty()):
			continue
		if _hand(sim, p) != u:
			continue
		var edge: Vector2 = sim.bp.land.beside((p["at"] as Vector2) + (u.pos - (p["at"] as Vector2)).normalized() * (float(p["radius"]) + 0.5), u.pos)
		if u.pos.distance_to(edge) > 0.5 and u.pos.distance_to(p["at"]) > float(p["radius"]) + 1.0:
			sim._walk(u, edge, dt, 1.2)
			return true
		sim._face(u, p["at"])
		p["work"] = float(p["work"]) + dt
		if float(p["work"]) >= float(row(p)["takes"]):
			use(sim, p, u)
		return true
	return false


## The nearest who has their wits about them and can get there.
static func _hand(sim: CombatSimulator, p: Dictionary) -> CombatUnit:
	var best: CombatUnit = null
	for u: CombatUnit in sim.in_it(0):
		if u.panic <= 0.0 and u.stagger <= 0.0 and not u.hidden and u.order_left <= 0.0 and sim.bp.together(u.pos, p["at"]) \
				and (best == null or u.pos.distance_to(p["at"]) < best.pos.distance_to(p["at"])):
			best = u
	return best


static func use(sim: CombatSimulator, p: Dictionary, by: CombatUnit) -> void:
	p["done"] = true
	var r: Dictionary = row(p)
	var hit: Array = _in(p, sim.in_it(1) + sim.in_it(0))
	sim.events.append({"t": "ground", "kind": p["kind"], "at": p["at"], "radius": p["radius"], "uid": by.uid})
	if by.hero != null:
		sim.events.append({"t": "callout", "kind": "look", "uid": by.uid, "text": sim.minds.pick(r["says"])})
		sim.timeline.append({"at": sim.time, "kind": "ground", "hero": by.hero.hero_id, "name": by.label, "what": r["did"], "with": hit.filter(func(u: CombatUnit) -> bool: return u.team == 1).size()})
	if p["kind"] == "grass":
		sim.bp.hazards.append({"kind": "fire", "pos": p["at"], "radius": p["radius"], "left": float(r["burns"]), "all": true})
		return
	for u: CombatUnit in hit:
		if p["kind"] == "ice" and not heavy(u):
			continue
		var share: float = float(r["boss" if u.boss else "share"])
		u.windup = -1.0
		u.stagger = maxf(u.stagger, float(r["stagger"]))
		u.hp -= u.max_hp * share
		u.lowest = minf(u.lowest, maxf(0.0, u.ratio()))
		if u.hp > 0.0:
			continue
		if u.team == 0:
			sim._kill_hero(u, str(r["killer"]))
		elif by.hero != null:
			sim._kill_monster(u, by)


## Goblins with fire look for dry grass with people standing in it.
static func tick(sim: CombatSimulator) -> void:
	if sim.ticks % 10 != 0 or Parley.on(sim):
		return
	for p: Dictionary in places(sim):
		if p["done"] or p["kind"] != "grass" or _wet(sim, p) or _in(p, sim.in_it(0)).size() < 2 or not _in(p, sim.in_it(1)).is_empty():
			continue
		for m: CombatUnit in sim.in_it(1):
			if (table()["burners"] as Array).has(m.kind) and m.stagger <= 0.0 and m.pos.distance_to(p["at"]) < float(table()["throws"]) and sim.bp.sees(m.pos, p["at"]):
				use(sim, p, m)
				break


## The place the Master would call for now, or -1: enemies in it, and somebody near enough. The best first.
static func best(sim: CombatSimulator) -> int:
	var at: int = -1
	var top: int = 0
	var all: Array = places(sim)
	for i: int in all.size():
		var p: Dictionary = all[i]
		if p["done"] or p["called"] or worth(sim, p) <= top or _hand(sim, p) == null or _hand(sim, p).pos.distance_to(p["at"]) > float(table()["called"]):
			continue
		top = worth(sim, p)
		at = i
	return at


static func order(sim: CombatSimulator, i: int) -> Dictionary:
	var all: Array = places(sim)
	if sim.outcome != "" or sim.ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if i < 0 or i >= all.size() or all[i]["done"]:
		return {"ok": false, "reason": "There is nothing there to use"}
	if _wet(sim, all[i]):
		return {"ok": false, "reason": "It is too wet to burn"}
	Rewatch.note(sim, "ground", [i])
	Parley.broken(sim)
	all[i]["called"] = true
	return {"ok": true, "reason": ""}
