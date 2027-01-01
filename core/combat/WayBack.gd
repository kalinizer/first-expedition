class_name WayBack extends RefCounted
## The goal is won, and the portal is back where they came in. On open land that is now and then a way of its own: the weather has turned,
## somebody has walked in on their tracks, or one of them has to be carried. The Master chooses between going now, waiting and leaving the loot
## where it lies. How likely it is that somebody stands in the way is on the button, with what it is made of, and that number is thrown for.
## Leaving the loot is always safe, and calling them back on the way counts as that: the floor stays won, so nobody has to die of the way home.
## It lies in sim.tour["wayback"]: {kind, state "laid"|"open"|"doing"|"done", left, said, odds: [percent for each way], pick, comes, met,
## keep, far, spent, on, hurt: uid, by: uid}. Numbers and words: data/mechanics.json, "wayback".

const NOT_THEM: Array[String] = ["egg"]


static func table() -> Dictionary:
	return Tables.table("mechanics")["wayback"]


static func of(sim: CombatSimulator) -> Dictionary:
	return sim.tour.get("wayback", {})


static func row(sim: CombatSimulator) -> Dictionary:
	return table()["kinds"][of(sim)["kind"]]


static func options(sim: CombatSimulator) -> Array:
	return row(sim)["options"]


static func lay(s: GameSession, mission: String) -> void:
	var sim: CombatSimulator = s.raid
	if not bool(table()["on"]) or not Explore.on(sim) or mission != "" or sim.bp.floor_number < int(table()["from_floor"]) or sim.taken.has("held") or not Twists.leaves_room(sim, "wayback"):
		return
	var rng: DeterministicStream = s._next_stream("WAYBACK")
	if rng.chance(float(table()["chance"])):
		put(sim, rng.pick((table()["kinds"] as Dictionary).keys()))


static func put(sim: CombatSimulator, kind: String) -> void:
	sim.tour["wayback"] = {"kind": kind, "state": "laid"}


## The floor is won and they are not home yet.
static func on(sim: CombatSimulator) -> bool:
	return not of(sim).is_empty() and of(sim)["state"] in ["open", "doing"]


static func open(sim: CombatSimulator) -> bool:
	return not of(sim).is_empty() and of(sim)["state"] == "open"


static func walking(sim: CombatSimulator) -> bool:
	return on(sim) and of(sim)["state"] == "doing" and float(of(sim)["left"]) <= 0.0


## Asked when a fight would be over: whether there is still a way to go. The first time it is asked the squad looks back.
static func holds(sim: CombatSimulator) -> bool:
	var q: Dictionary = of(sim)
	if q.is_empty() or q["state"] == "done":
		return false
	if q["state"] == "laid":
		_look_back(sim)
	return on(sim)


static func _look_back(sim: CombatSimulator) -> void:
	var q: Dictionary = of(sim)
	var worst: CombatUnit = sim.in_it(0)[0]
	var best: CombatUnit = null
	for u: CombatUnit in sim.in_it(0):
		if u.ratio() < worst.ratio():
			worst = u
	for u: CombatUnit in sim.in_it(0):
		if u != worst and (best == null or u.hp > best.hp):
			best = u
	var far: float = sim.bp.land.metres(Explore.middle(sim), sim.bp.spawn_point())
	if far < float(table()["short"]) or q["kind"] == "carried" and (best == null or worst.ratio() > float(table()["down"])):
		q["state"] = "done"              # they can see the door from here, or everybody can walk
		return
	q.merge({"state": "open", "left": float(table()["think"]), "pick": -1, "comes": false, "met": false, "keep": 1.0, "far": far, "spent": 0.0, "on": 0.0,
		"hurt": worst.uid if q["kind"] == "carried" else -1, "by": best.uid if best != null else -1, "said": _reasons(sim)}, true)
	q["odds"] = options(sim).map(func(o: Dictionary) -> int: return _sum(o, q["said"]))
	var who: CombatUnit = Surprise._speaks(sim)
	sim.events.append({"t": "wayback", "at": sim.bp.spawn_point(), "kind": q["kind"]})
	sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": sees(sim)})


static func sees(sim: CombatSimulator) -> String:
	var hurt: CombatUnit = sim.unit(int(of(sim).get("hurt", -1)))
	return str(row(sim)["sees"]).format({"hurt": hurt.label if hurt != null else ""})


# ------------------------------------------------------------------ the number

## What makes it likelier or less likely today that somebody stands in the way: [{text, n}]. All of it has happened.
static func _reasons(sim: CombatSimulator) -> Array:
	var why: Dictionary = table()["why"]
	var out: Array = []
	var ran: int = sim.units.filter(func(m: CombatUnit) -> bool: return m.team == 1 and m.gone and not m.dead and not m.special_cd.has("spared")).size()
	if ran > 0:
		out.append({"text": str(why["ran"]["text"]).format({"n": ran}), "n": mini(ran * int(why["ran"]["n"]), int(why["ran"]["most"]))})
	var passed: int = int(sim.tour.get("passed", 0))
	if passed > 0:                       # whoever was left standing beside the way in stands beside the way out
		out.append({"text": str(why["passed"]["text"]).format({"n": "One band" if passed == 1 else "%d bands" % passed}), "n": mini(passed * int(why["passed"]["n"]), int(why["passed"]["most"]))})
	if Mercy.spared(sim) > 0:
		out.append({"text": str(why["mercy"]["text"]), "n": int(why["mercy"]["n"])})
	if bool(sim.tour.get("warned", false)):
		out.append({"text": str(why["warned"]["text"]), "n": int(why["warned"]["n"])})
	if sim.time > sim.bp.time_limit_sec * float(why["late"]["from"]):
		out.append({"text": str(why["late"]["text"]), "n": int(why["late"]["n"])})
	for u: CombatUnit in sim.in_it(0):
		if (why["eyes"]["traits"] as Array).any(func(t: String) -> bool: return u.hero.has_trait(t)):
			out.append({"text": str(why["eyes"]["text"]).format({"who": u.label}), "n": int(why["eyes"]["n"])})
			break
	return out


static func _sum(o: Dictionary, said: Array) -> int:
	if int(o["risk"]) <= 0:
		return 0
	var n: int = int(o["risk"])
	for r: Dictionary in said:
		n += int(r["n"])
	return clampi(n, int(table()["least"]), int(table()["most"]))


## Percent, as the button says it. This is what is thrown for.
static func chance(sim: CombatSimulator, i: int) -> int:
	return int(of(sim)["odds"][i])


## What stands under a button: what it does, and how likely it is that somebody is there.
static func hint(sim: CombatSimulator, i: int) -> String:
	var o: Dictionary = options(sim)[i]
	return "%s. %s" % [o["hint"], str(table()["nobody" if chance(sim, i) == 0 else "somebody"]).format({"n": chance(sim, i)})]


static func lines(sim: CombatSimulator) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in of(sim)["said"]:
		out.append("%s %+d" % [r["text"], int(r["n"])])
	return out


# ------------------------------------------------------------------ choosing

static func order(sim: CombatSimulator, i: int) -> Dictionary:
	if not open(sim) or sim.outcome != "" or sim.ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if i < 0 or i >= options(sim).size():
		return {"ok": false, "reason": "Nobody understands that"}
	Rewatch.note(sim, "wayback", [i])
	_choose(sim, i)
	return {"ok": true, "reason": ""}


## Nobody said anything. Whoever leads goes while the others can still walk, waits when they need it, and drops everything when it is bad.
static func own_mind(sim: CombatSimulator) -> int:
	var whole: float = 0.0
	for u: CombatUnit in sim.in_it(0):
		whole += u.ratio() / sim.in_it(0).size()
	if whole < float(table()["drops"]):
		return 2
	return 1 if chance(sim, 1) < chance(sim, 0) or whole < float(table()["waits"]) else 0


static func _choose(sim: CombatSimulator, i: int) -> void:
	var q: Dictionary = of(sim)
	var o: Dictionary = options(sim)[i]
	q["pick"] = i
	q["state"] = "doing"
	q["left"] = float(o["takes"])
	q["keep"] = float(o["keep"])
	q["comes"] = chance(sim, i) > 0 and sim.minds.chance(chance(sim, i) / 100.0)
	var u: CombatUnit = Surprise._speaks(sim)
	sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str(o["says"])})
	sim.timeline.append({"at": sim.time, "kind": "wayback", "hero": u.hero.hero_id, "name": u.label, "what": str(o["did"])})
	if bool(o.get("here", false)):       # the portal comes to them, and takes nothing that is heavy
		q["state"] = "done"
		sim.events.append({"t": "portal", "at": Explore.middle(sim)})


# ------------------------------------------------------------------ the way

static func tick(sim: CombatSimulator, dt: float) -> void:
	if not on(sim) or sim.in_it(0).is_empty() or not sim.in_it(1).is_empty():
		return
	var q: Dictionary = of(sim)
	if q["state"] == "open":
		q["left"] = float(q["left"]) - dt
		if float(q["left"]) <= 0.0:
			_choose(sim, own_mind(sim))
		return
	var o: Dictionary = options(sim)[int(q["pick"])]
	if float(q["left"]) > 0.0:
		q["left"] = float(q["left"]) - dt
		for u: CombatUnit in sim.in_it(0):
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(o.get("heal", 0.0)) * dt / float(o["takes"]))
			u.wind = 100.0
		return
	q["on"] = float(q["on"]) + dt
	var left: float = sim.bp.land.metres(Explore.middle(sim), sim.bp.spawn_point())
	if o.has("hurt"):                    # the weather. It wears everybody down by so much on the whole way and finishes nobody
		var part: float = clampf(1.0 - left / maxf(1.0, float(q["far"])), 0.0, 1.0) * float(o["hurt"])
		if part > float(q["spent"]):
			for u: CombatUnit in sim.in_it(0):
				u.hp = maxf(minf(u.hp, u.max_hp * float(table()["floor"])), u.hp - u.max_hp * (part - float(q["spent"])))
				u.lowest = minf(u.lowest, u.ratio())
			q["spent"] = part
	if bool(q["comes"]) and not bool(q["met"]) and left < float(q["far"]) * 0.5:
		_met(sim)
	elif sim.in_it(0).all(func(u: CombatUnit) -> bool: return u.panic > 0.0 or u.pos.distance_to(sim.bp.spawn_point()) < 3.2) or float(q["on"]) > float(q["far"]) + 60.0:
		q["state"] = "done"


## Somebody stands in the way: the largest band of this floor, as many and as fresh as the kind of way says.
static func _met(sim: CombatSimulator) -> void:
	var q: Dictionary = of(sim)
	q["met"] = true
	var band: Array = []
	for w: Dictionary in sim.bp.enemy_squad_definitions:
		var fit: Array = (w["units"] as Array).filter(func(u: Dictionary) -> bool: return not bool(MonsterFactory.row(u["kind"]).get("boss", false)) and not NOT_THEM.has(u["kind"]))
		if not fit.is_empty() and (band.is_empty() or fit.size() > band.size()):
			band = fit
	var from: Vector2 = Explore.middle(sim)
	var at: Vector2 = from
	for p: Vector2 in sim.bp.land.walk(from, sim.bp.spawn_point()):       # far enough off to be seen coming
		at = p
		if from.distance_to(p) >= float(table()["ahead"]):
			break
	at = sim.bp.land.beside(at, from)
	for i: int in mini(band.size(), int(row(sim)["band"])):
		var m: CombatUnit = sim._spawn(band[i]["kind"], sim.bp.land.beside(at + Vector2.from_angle(TAU * i / 5.0) * 1.4, at), "")
		m.band = sim.bp.enemy_squad_definitions.size()
		m.hp *= float(row(sim)["worth"])
	for uid: int in [int(q["hurt"]), int(q["by"])]:
		var u: CombatUnit = sim.unit(uid)
		if q["kind"] == "carried" and u != null and u.active():
			u.stagger = maxf(u.stagger, float(table()["put_down"]))      # one has to be laid down, the other has to lay them down
	sim.quiet = 0.0
	sim.rush = CombatSimulator.RUSH_TIME
	var who: CombatUnit = Surprise._speaks(sim)
	sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": str(table()["met"])})
	sim.timeline.append({"at": sim.time, "kind": "wayback", "hero": who.hero.hero_id, "name": who.label, "what": str(table()["met_did"])})


## Where somebody walks. INF where they should stand.
static func place(sim: CombatSimulator, u: CombatUnit) -> Vector2:
	var q: Dictionary = of(sim)
	if not walking(sim):
		return Vector2.INF
	var by: CombatUnit = sim.unit(int(q["by"]))
	if u.uid == int(q["hurt"]) and by != null and by.active():
		return Vector2.INF if u.pos.distance_to(by.pos) < 0.9 else by.pos
	var goal: Vector2 = sim.bp.spawn_point()
	var mine: float = sim.bp.land.metres(u.pos, goal)
	for a: CombatUnit in sim.in_it(0):
		if a != u and a.panic <= 0.0 and a.pos.distance_to(u.pos) > Explore.TOGETHER and sim.bp.land.metres(a.pos, goal) > mine + Explore.TOGETHER:
			return Vector2.INF
	return sim.bp.land.beside(goal + sim._formation_place(u) * 0.6, goal)


static func pace(sim: CombatSimulator) -> float:
	return float(row(sim).get("pace", 1.0)) if walking(sim) else 1.0


## Called back after the goal was won, with somebody home: the floor stays won and the loot stays there.
static func called_back(sim: CombatSimulator) -> bool:
	if not on(sim):
		return false
	of(sim)["state"] = "done"
	of(sim)["keep"] = float(table()["called"])
	return true


# ------------------------------------------------------------------ home

## After everything has been paid: what was left up there is taken off again.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	var q: Dictionary = of(s.raid)
	if q.is_empty() or not q.has("pick") or q["state"] != "done" or r["outcome"] != "clear":
		return
	var t: Dictionary = table()
	var o: Dictionary = options(s.raid)[maxi(0, int(q["pick"]))]
	var kept: float = float(q["keep"])
	for k: String in t["heavy"]:
		var lost: int = mini(roundi(float(r["gains"].get(k, 0)) * (1.0 - kept)), int(s.citadel.get(k)))
		if lost > 0:
			r["gains"][k] = int(r["gains"][k]) - lost
			s.citadel.set(k, s.citadel.get(k) - lost)
	var text: String = str(t["called_home"]) if s.raid.ctl.evac_called else str(t["met_home"]) if q["met"] else str(o["home"])
	if kept >= 1.0:
		for id: String in r["survivors"]:
			s.hero(id).add_loyalty(float(t["loyalty"]))
			s.hero(id).add_composure(float(t["composure"]) if q["met"] else 0.0)
	r["wayback"] = {"title": str(row(s.raid)["title"]), "text": text}
