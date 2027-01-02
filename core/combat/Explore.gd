class_name Explore extends RefCounted
## A squad in country nobody has drawn for them, see Wilds. They know what they have laid eyes on and nothing else.
## Between fights they agree where to look next, and who they are decides how far they stray from the way to the goal.
## The Master can point somewhere and they go there first. What is under way lies in sim.tour:
## {seen: [room], order: [wave], aim, told, looked: [room], finds: [{kind, room, at, left, by}],
## trail: squares of two metres somebody has stood on, from which whoever watches knows what has been seen}. A room is a part of the land. {} on every other floor.

const NEAR_ENOUGH: float = 16.0          # metres to a band in plain sight at which nobody sits down
const EYES: float = 10.5                 # how far they see, where nothing is in the way
const THERE: float = 4.0                 # this near the middle of a part they have been to it
const TRAIL: float = 2.0
const CLOSE: float = 6.5                 # and this near a second band joins a fight that is already on
const TOGETHER: float = 5.0              # nobody goes on further than this ahead of the last
const AT_HAND: float = 1.0


static func table() -> Dictionary:
	return Wilds.table()


## A thing that lies there: out of the land itself, or put there by people, see Taken and Cache.
static func row(kind: String) -> Dictionary:
	if kind == Taken.KIND:
		return Taken.table()
	if kind == Trodden.KIND:
		return Trodden.table()["door"]
	return Cache.table()["kinds"][kind] if (Cache.table()["kinds"] as Dictionary).has(kind) else table()["finds"][kind]


static func begin(sim: CombatSimulator) -> void:
	if sim.bp.rooms.is_empty():
		return
	sim.tour = {"seen": [], "order": sim.bp.enemy_squad_definitions.map(func(w: Dictionary) -> int: return int(w["no"])), "aim": -1, "told": -1, "looked": [], "trail": [],
		"finds": sim.bp.finds.map(func(f: Dictionary) -> Dictionary: return {"kind": f["kind"], "room": f["room"], "at": f["at"], "left": float(row(f["kind"])["takes"]), "by": ""})}
	for a: Dictionary in sim.bp.arms:
		sim.ground_weapons.append({"kind": Grab.FLASK if a["look"] == Grab.FLASK else Tables.table("floors_1_20")["scavenged"][a["look"]]["kind"], "look": a["look"], "pos": a["pos"]})
	sim.tour["heights"] = true
	_look(sim)


## A saved fight: the bands in the order they came, without those that no longer matter.
static func restore(sim: CombatSimulator) -> void:
	if sim.tour.is_empty():
		return
	var by: Dictionary = {}
	for w: Dictionary in sim.bp.enemy_squad_definitions:
		by[int(w["no"])] = w
	sim.bp.enemy_squad_definitions.assign((sim.tour["order"] as Array).filter(func(n: int) -> bool: return by.has(n)).map(func(n: int) -> Dictionary: return by[n]))      # the country may have been drawn anew since


static func on(sim: CombatSimulator) -> bool:
	return not sim.tour.is_empty()


static func seen(sim: CombatSimulator, room: int) -> bool:
	return (sim.tour["seen"] as Array).has(room)


## Whether a band is due, which then becomes the next one. Those in a room come when it is seen, those in hiding when
## somebody is inside, and the second in one room once the first is dead. With the goal in sight nobody waits elsewhere.
static func due(sim: CombatSimulator) -> bool:
	if Parley.on(sim):
		return false
	var all: Array[Dictionary] = sim.bp.enemy_squad_definitions
	for i: int in range(sim.next_wave, all.size()):
		var w: Dictionary = all[i]
		var room: int = w["room"]
		if Surprise.holds(sim, w):
			continue
		if Camp.brings(sim, w):
			all.remove_at(i)
			all.insert(sim.next_wave, w)
			sim.tour["order"] = all.map(func(o: Dictionary) -> int: return int(o["no"]))
			return true
		if w.has("round"):
			if not _run_into(sim, w):
				continue
			all.remove_at(i)
			all.insert(sim.next_wave, w)
			sim.tour["order"] = all.map(func(o: Dictionary) -> int: return int(o["no"]))
			return true
		if not seen(sim, room):
			continue
		if w["after_clear"] and (not sim.in_it(1).is_empty() or sim.quiet < 1.8 or range(sim.next_wave, i).any(func(o: int) -> bool: return int(all[o]["room"]) == room)):
			continue
		if w["ambush"] and not sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(sim.bp.land.sites[room]) < THERE + 1.5 and sim.bp.sees(u.pos, sim.bp.land.sites[room])):
			continue
		if not sim.in_it(1).is_empty() and not sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(sim.bp.land.sites[room]) < CLOSE):
			continue                     # across open ground they watch the others fight first
		all.remove_at(i)
		all.insert(sim.next_wave, w)
		if w["goal"]:
			for o: int in range(all.size() - 1, sim.next_wave, -1):
				if not all[o]["goal"]:
					sim.tour["passed"] = int(sim.tour.get("passed", 0)) + 1      # they are still there on the way home, see WayBack
					all.remove_at(o)
		sim.tour["order"] = all.map(func(o: Dictionary) -> int: return int(o["no"]))
		return true
	return false


## Whether they have just come in sight of somebody who stands up the next moment. Changes nothing, unlike due().
static func about_to_meet(sim: CombatSimulator) -> bool:
	for i: int in range(sim.next_wave, sim.bp.enemy_squad_definitions.size()):
		var w: Dictionary = sim.bp.enemy_squad_definitions[i]
		if w["ambush"] or Surprise.holds(sim, w):
			continue                         # nobody can know that yet
		if w["after_clear"] or not w.has("round") and not seen(sim, int(w["room"])):
			continue
		var at: Vector2 = whereabouts(sim, w) if w.has("round") else sim.bp.land.sites[int(w["room"])]
		if sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(at) < (EYES if w.has("round") else NEAR_ENOUGH) and sim.bp.land.sees(u.pos, at)):
			return true
	return false


## Where a band on its round is now: up it and down it again, at one pace, whether anybody looks or not.
static func whereabouts(sim: CombatSimulator, w: Dictionary) -> Vector2:
	var way: Array[Vector2] = w["round"]
	var last: int = way.size() - 1
	var on: float = fposmod(float(w["from"]) + sim.time * float(table()["walk"]["pace"]), 2.0 * last)
	on = on if on <= last else 2.0 * last - on
	var i: int = mini(floori(on), last - 1)
	return way[i].lerp(way[i + 1], on - i)


## Whether they and the squad have come in sight of each other, and then they stand where they were walking. Nobody
## walks into the middle of a fight: they go on, and somebody has got their breath back when they come round again.
static func _run_into(sim: CombatSimulator, w: Dictionary) -> bool:
	if not sim.in_it(1).is_empty() or sim.quiet < float(table()["walk"]["rest"]):
		return false
	var at: Vector2 = whereabouts(sim, w)
	if not sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(at) < EYES and sim.bp.land.sees(u.pos, at)):
		return false
	for u: Dictionary in w["units"]:
		var off: Vector2 = u.get("off", (u["at"] as Vector2) - sim.bp.land.sites[int(w["room"])])      # whoever joined them later, see Wild.apply
		u["at"] = sim.bp.land.beside(at + off, at)
	return true


## Steps in the dark, once for every band that comes near.
static func _listen(sim: CombatSimulator) -> void:
	for i: int in range(sim.next_wave, sim.bp.enemy_squad_definitions.size()):
		var w: Dictionary = sim.bp.enemy_squad_definitions[i]
		var heard: Array = sim.tour.get_or_add("heard", [])
		if w.has("round") and not heard.has(int(w["no"])) and whereabouts(sim, w).distance_to(middle(sim)) < float(table()["walk"]["heard"]):
			heard.append(int(w["no"]))
			_say(sim, "steps")


static func tick(sim: CombatSimulator, dt: float) -> void:
	if not on(sim) or sim.ctl.evac_called:
		return
	_look(sim)
	Parley.tick(sim, dt)
	Camp.tick(sim, dt)
	Surprise.tick(sim, dt)
	WayBack.tick(sim, dt)
	if Camp.on(sim) or Surprise.waits(sim) or WayBack.on(sim):
		return
	var calm: bool = sim.in_it(1).is_empty()
	_listen(sim)
	for f: Dictionary in sim.tour["finds"]:
		if f["by"] != "" or not calm:
			continue
		for u: CombatUnit in sim.in_it(0):
			if u.panic <= 0.0 and u.pos.distance_to(f["at"]) <= AT_HAND:
				f["left"] = float(f["left"]) - dt
				if float(f["left"]) <= 0.0:
					_take(sim, f, u)
				break
	if calm and (int(sim.tour["aim"]) < 0 or _done(sim, int(sim.tour["aim"]))):
		sim.tour["aim"] = _choose(sim)


static func _look(sim: CombatSimulator) -> void:
	var l: Country = sim.bp.land
	var looked: Array = sim.tour["looked"]
	Trodden.step(sim)
	for u: CombatUnit in sim.in_it(0):
		var square: int = floori(u.pos.y / TRAIL) * 1000 + floori(u.pos.x / TRAIL)
		if not (sim.tour["trail"] as Array).has(square):
			(sim.tour["trail"] as Array).append(square)
		for r: int in l.sites.size():
			var d: float = u.pos.distance_to(l.sites[r])
			if d > EYES or looked.has(r):
				continue
			if d < THERE and l.sees(u.pos, l.sites[r]):
				_see(sim, r, u)
				looked.append(r)
				if r == int(sim.tour["told"]):
					sim.tour["told"] = -1
			elif not seen(sim, r) and l.sees(u.pos, l.sites[r]):
				_see(sim, r, u)


static func _see(sim: CombatSimulator, room: int, u: CombatUnit) -> void:
	if seen(sim, room):
		return
	(sim.tour["seen"] as Array).append(room)
	sim.events.append({"t": "room", "room": room, "uid": u.uid})


## Been there, and nothing left lying that they know of.
static func _done(sim: CombatSimulator, room: int) -> bool:
	return (sim.tour["looked"] as Array).has(room) and lying(sim, room).is_empty()


static func lying(sim: CombatSimulator, room: int) -> Array:
	return (sim.tour["finds"] as Array).filter(func(f: Dictionary) -> bool: return int(f["room"]) == room and f["by"] == "")


## How much one of them would like to know what is in there, before anything speaks against it.
static func wish(u: CombatUnit) -> float:
	var out: float = 0.0
	for trait_name: String in table()["wish"]:
		if u.hero.has_trait(trait_name):
			out += float(table()["wish"][trait_name])
	return out


## What the squad has left for looking around: who they are, the leader twice, less what they have lost and how late it is.
static func appetite(sim: CombatSimulator) -> float:
	var up: Array[CombatUnit] = sim.in_it(0)
	if up.is_empty():
		return 0.0
	var sum: float = 0.0
	var heads: float = 0.0
	var whole: float = 0.0
	for u: CombatUnit in up:
		var says: float = 2.0 if u.leader else 1.0
		sum += wish(u) * says
		heads += says
		whole += u.ratio() / up.size()
	var t: Dictionary = table()
	return float(t["curious"]) + sum / heads - (1.0 - whole) * float(t["hurt"]) - sim.time / sim.bp.time_limit_sec * float(t["late"])


## The next room. Where the Master points comes first. Otherwise a room they have not been in beside one they know, if it
## is worth the way round, and else the next one towards the goal, which they always know the direction of.
static func _choose(sim: CombatSimulator) -> int:
	var told: int = int(sim.tour["told"])
	if told >= 0 and not _done(sim, told):
		return told
	sim.tour["told"] = -1
	var here: int = sim.bp.room_of(middle(sim))
	var from_here: Dictionary = Wilds.steps(sim.bp, here)
	var to_goal: Dictionary = Wilds.steps(sim.bp, sim.bp.goal_room)
	var t: Dictionary = table()
	var urge: float = appetite(sim)
	var best: int = -1
	var top: float = float(t["worth"])
	for r: int in sim.bp.rooms.size():
		if r == sim.bp.goal_room or _done(sim, r) or not (sim.bp.room_nav_graph[r] as Array).any(func(d: Dictionary) -> bool: return (sim.tour["looked"] as Array).has(d["to"])):
			continue
		var round_about: int = int(from_here[r]) + int(to_goal[r]) - int(to_goal[here])
		var score: float = urge + sim.bp.lure[r] * float(t["lure"]) - round_about * float(t["detour"]) + (float(t["known"]) if seen(sim, r) and not lying(sim, r).is_empty() else 0.0)
		if score > top:
			top = score
			best = r
	if best < 0:
		best = here                      # the first part on the way that is not done with: one they have been to is no aim, and which way leads on from it depends on where they stand
		while best != sim.bp.goal_room and (best == here or _done(sim, best)):
			var on_from: int = best
			for d: Dictionary in sim.bp.room_nav_graph[best]:
				if int(to_goal[d["to"]]) < int(to_goal[on_from]):
					on_from = d["to"]
			best = on_from
	elif int(from_here[best]) + int(to_goal[best]) > int(to_goal[here]):
		_say(sim, "aside")
	return best


## Somebody says why they are leaving the way: whoever wanted it most.
static func _say(sim: CombatSimulator, key: String) -> void:
	var who: CombatUnit = null
	for u: CombatUnit in sim.in_it(0):
		if u.panic <= 0.0 and (who == null or wish(u) > wish(who)):
			who = u
	if who != null:
		var lines: Array = table()["says"][key]
		sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": "%s: %s" % [who.label, lines[(sim.tour["looked"] as Array).size() % lines.size()]]})


static func middle(sim: CombatSimulator) -> Vector2:
	var up: Array[CombatUnit] = sim.in_it(0)
	for u: CombatUnit in up:
		if u.leader:
			return u.pos
	return up[0].pos if not up.is_empty() else sim.bp.spawn_point()


## From the leader to where they are going next, for whoever is watching.
static func heading(sim: CombatSimulator) -> Vector2:
	var at: Vector2 = middle(sim)
	return sim.bp.land.next(at, sim.bp.land.sites[int(sim.tour["aim"])]) - at if int(sim.tour["aim"]) >= 0 else Vector2.ZERO


## The Master points at a room. It costs nothing and is no order: they go there next, once nobody is trying to kill them.
static func point(sim: CombatSimulator, at: Vector2) -> Dictionary:
	if not on(sim) or sim.outcome != "" or sim.ctl.evac_called:
		return {"ok": false, "reason": "There is nowhere to point"}
	if not (at.x >= 0.0 and at.y >= 0.0 and at.x < sim.bp.size.x and at.y < sim.bp.size.y):
		return {"ok": false, "reason": "There is nothing there"}
	if WayBack.on(sim):
		return {"ok": false, "reason": "They are on their way home"}
	var room: int = sim.bp.room_of(at)
	if _done(sim, room) and room != sim.bp.goal_room:
		return {"ok": false, "reason": "They have been there"}
	Rewatch.note(sim, "point", [at])
	Parley.broken(sim)
	sim.tour["told"] = room
	sim.tour["aim"] = room
	_say(sim, "told")
	return {"ok": true, "reason": ""}


## Where somebody walks when there is nobody to fight. INF when they should stand and wait for the others.
static func place(sim: CombatSimulator, u: CombatUnit) -> Vector2:
	if Camp.on(sim):
		return Camp.seat(sim, u)
	if Surprise.waits(sim):
		return Surprise.place(sim, u)
	if WayBack.on(sim):
		return WayBack.place(sim, u)
	if Twists.leads(sim, u):
		return Twists.place(sim, u)
	var room: int = int(sim.tour["aim"])
	if room < 0:
		return Vector2.INF
	var goal: Vector2 = sim.bp.rooms[room].get_center()
	for f: Dictionary in lying(sim, room):
		if seen(sim, room) and _hand(sim, f) == u:
			goal = f["at"]
			return goal
	var mine: float = sim.bp.land.metres(u.pos, goal)
	for a: CombatUnit in sim.in_it(0):
		if a != u and not a.hidden and a.panic <= 0.0 and a.pos.distance_to(u.pos) > TOGETHER and sim.bp.land.metres(a.pos, goal) > mine + TOGETHER:
			return Vector2.INF
	return sim.bp.land.beside(goal + sim._formation_place(u) * 0.8, goal)


## Whoever has the shortest walk picks it up. Not whoever is nearest: with a wall in between that is somebody else with every step.
static func _hand(sim: CombatSimulator, f: Dictionary) -> CombatUnit:
	var best: CombatUnit = null
	var top: float = INF
	for u: CombatUnit in sim.in_it(0):
		if u.panic <= 0.0 and not u.hidden:
			var far: float = sim.bp.land.metres(u.pos, f["at"])
			if far < top:
				top = far
				best = u
	return best


static func _take(sim: CombatSimulator, f: Dictionary, by: CombatUnit) -> void:
	f["by"] = by.hero.hero_id
	var r: Dictionary = row(f["kind"])
	if f["kind"] == Cache.WARNING:
		sim.tour["warned"] = true
	if r.has("heal"):
		for u: CombatUnit in sim.in_it(0):
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(r["heal"]))
			u.wind = 100.0
	sim.events.append({"t": "find", "kind": f["kind"], "at": f["at"], "uid": by.uid})
	sim.events.append({"t": "callout", "kind": "look", "uid": by.uid, "text": "%s: %s" % [by.label, str(r["says"]).format({"from": f.get("from", "")})]})
	sim.timeline.append({"at": sim.time, "kind": "find", "hero": by.hero.hero_id, "name": by.label, "what": r["name"] if f["kind"] != Taken.KIND else sim.taken["held"]})


## What they carry out of there, unless nobody came out: [{name, by, gold, scrap}]. A page tells something that happened here.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	if not on(s.raid) or s.raid.outcome == "wipe":
		return
	var out: Array[Dictionary] = []
	for f: Dictionary in s.raid.tour["finds"]:
		if f["by"] == "" or not (table()["finds"] as Dictionary).has(f["kind"]):
			continue
		var row: Dictionary = table()["finds"][f["kind"]]
		var who: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == f["by"])       # they may have died since
		var one: Dictionary = {"name": row["name"], "by": (who[0] as CombatUnit).hero.given_name() if not who.is_empty() else "", "gold": 0, "scrap": 0}
		if row.has("gold"):
			var share: float = float(row["gold"]) * (1.0 if not s.raid.bp.patrol else float(table()["patrol"]))
			one["gold"] = roundi(float(s.raid.bp.reward["gold"]) * share)
			one["scrap"] = 0 if s.raid.bp.patrol else int(row["scrap"])
			s.citadel.gold += int(one["gold"])
			s.citadel.scrap += int(one["scrap"])
		if f["kind"] == "page" and s.lived:
			var all: Array = Lore.annals(s)["events"]
			for e: Dictionary in ([all[s.raid.bp.lore["event"]]] if s.raid.bp.lore.has("event") else []) + all:      # what happened here, before anything else
				if not Lore.told(s, e["n"]):
					Lore.tell(s, e["n"], e["by"], r)
					break
		out.append(one)
	if not out.is_empty():
		r["finds"] = out
