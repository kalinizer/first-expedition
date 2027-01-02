class_name Rewatch extends RefCounted
## The last expedition, to be looked at again. A fight is the same whenever the same people meet the same floor with the
## same luck and the same orders, so only the first moment and the orders are kept, and it is fought again on copies.
## Nothing that happens in it reaches the account.

const ORDERS: Array[String] = ["arrow", "flare", "evac", "hold", "shift", "shop", "reserve", "point", "camp", "leave", "ground", "surprise", "parley", "duel", "wayback", "salin", "lead"]


## Called when everything about an expedition is settled and nobody has moved yet.
static func begin(s: GameSession) -> void:
	if s.raid.front != null:                 # two fights at once are not kept: one alone would come out differently
		s.last_fight = {}
		return
	var people: Array[Dictionary] = []
	for u: CombatUnit in s.raid.units:
		if u.hero != null:
			people.append(u.hero.to_dict())
	for id: String in s.raid.keepers:
		people.append((s.raid.bench[id] as HeroData).to_dict())
	s.last_fight = {"raid": s.raid.to_dict(), "people": people, "bonds": s.bonds.to_dict().duplicate(true), "day": s.clock.day(), "air": s.tower_air, "log": []}
	s.raid.recording = true


static func end(s: GameSession) -> void:
	if s.last_fight.is_empty() or not s.raid.recording:
		s.last_fight = {}                # it began before anybody kept a record
		return
	s.last_fight["log"] = s.raid.log.duplicate(true)
	s.last_fight["end"] = {"outcome": s.raid.outcome, "ticks": s.raid.ticks, "mark": mark(s.raid)}
	s.last_fight["fell"] = []
	for e: Dictionary in s.raid.timeline:
		if e["kind"] == "death":
			s.last_fight["fell"].append({"hero": e["hero"], "name": e["name"], "at": e["at"], "by": _friend(s.raid, e)})


const LAST: float = 3.2          # seconds before somebody falls that are looked at again


## Who saw it: of those near enough, the one they meant most to. "" when nobody was there.
static func _friend(sim: CombatSimulator, death: Dictionary) -> String:
	var best: String = ""
	var most: float = -INF
	for id: String in death["near"]:
		var close: float = (1000.0 if sim.bonds.bonded_partners(id).has(death["hero"]) else 0.0) + float(sim.bonds.closeness.get(SocialBondManager._key(id, death["hero"]), 0.0))
		if close > most:
			most = close
			best = id
	return best


## The last one who fell with somebody there to see it, or {}.
static func last_fall(s: GameSession) -> Dictionary:
	var seen: Array = (s.last_fight.get("fell", []) as Array).filter(func(e: Dictionary) -> bool: return e["by"] != "")
	return {} if seen.is_empty() else seen.back()



## A fight that was saved half way goes on being written down.
static func resume(s: GameSession) -> void:
	if s.raid == null or not s.mock.is_empty() or s.last_fight.is_empty() or s.last_fight.has("end"):
		return
	s.raid.log.assign((s.last_fight["log"] as Array).duplicate(true))
	s.raid.hand_left = (s.last_fight.get("hand", []) as Array).duplicate()
	s.last_fight.erase("hand")
	s.raid.recording = true


static func ready(s: GameSession) -> bool:
	return s != null and s.last_fight.has("end") and TowerGenerator.blueprint(s.root, int(s.last_fight["raid"]["floor"]), s.difficulty) != null


## The fight from its first moment, or null. It plays its own orders and takes none.
static func open(s: GameSession) -> CombatSimulator:
	if not ready(s):
		return null
	var kept: Dictionary = s.last_fight.duplicate(true)      # a fight writes in what it is given
	var cast: Dictionary = {}
	for row: Dictionary in kept["people"]:
		cast[row["hero_id"]] = HeroData.from_dict(row.duplicate(true))
	var ties: SocialBondManager = SocialBondManager.new()
	ties.from_dict(kept["bonds"])
	var d: Dictionary = kept["raid"]
	var bp: FloorBlueprint = TowerGenerator.blueprint(s.root, int(d["floor"]), s.difficulty, d["patrol"], d.get("mission", ""), bool(kept["air"]), d.get("mood", {}), not (d.get("tour", {}) as Dictionary).is_empty())
	var sim: CombatSimulator = CombatSimulator.from_dict(d, bp, cast, ties, s.difficulty)
	for id: String in sim.keepers:
		sim.bench[id] = cast[id]
	sim.log.assign((kept["log"] as Array).duplicate(true))
	sim.replaying = true
	return sim


## Whether it came out as it did then. After a change to the rules an old fight may not.
static func same(s: GameSession, sim: CombatSimulator) -> bool:
	return s.last_fight["end"] == {"outcome": sim.outcome, "ticks": sim.ticks, "mark": mark(sim)}


static func mark(sim: CombatSimulator) -> int:
	return hash(sim.units.map(func(u: CombatUnit) -> Array: return [u.uid, u.dead, u.gone, snappedf(u.hp, 0.01), u.pos.snappedf(0.01)]))


# ------------------------------------------------------------------ written down and read back

static func _hand(sim: CombatSimulator) -> Array:
	return [sim.ctl.ce, sim.ctl.slowmo, sim.ctl.reserve]


## An order, just before it is carried out.
static func note(sim: CombatSimulator, what: String, args: Array) -> void:
	if sim.led:                              # the one who has the command does this by themselves, every time the fight is fought
		Aftermath.order(sim, what if what == "evac" else "led")
		return
	Aftermath.order(sim, what)
	if sim.recording:
		sim.log.append({"at": sim.ticks, "what": what, "args": args, "hand": _hand(sim)})


## Before every step: slow time and energy may have been touched since the last one.
static func before(sim: CombatSimulator) -> void:
	if sim.replaying:
		while sim.log_at < sim.log.size() and int(sim.log[sim.log_at]["at"]) <= sim.ticks:
			sim.log_at += 1
			_play(sim, sim.log[sim.log_at - 1])
	elif sim.recording and sim.hand_left != _hand(sim):
		sim.log.append({"at": sim.ticks, "what": "hand", "hand": _hand(sim)})


static func after(sim: CombatSimulator) -> void:
	if sim.recording:
		sim.hand_left = _hand(sim)


static func _play(sim: CombatSimulator, e: Dictionary) -> void:
	sim.ctl.ce = e["hand"][0]
	sim.ctl.slowmo = e["hand"][1]
	sim.ctl.reserve = e["hand"][2]
	var a: Array = e.get("args", [])
	match e["what"]:
		"arrow":
			sim.issue_tactical_arrow(a[0], a[1], a[2])
		"flare":
			sim.rally_flare(a[0])
		"evac":
			sim.emergency_evacuate()
		"hold":
			Mercy.order(sim, a[0])
		"lead":
			HandOver.order(sim, a[0])
		"point":
			Explore.point(sim, a[0])
		"surprise":
			Surprise.order(sim, a[0])
		"wayback":
			WayBack.order(sim, a[0])
		"ground":
			Ground.order(sim, a[0])
		"salin":
			SalinFight.order(sim, a[0], a[1])
		"duel":
			BossWays.order(sim, a[0])
		"parley":
			Parley.order(sim, a[0])
		"leave":
			Cache.order(sim, a[0])
		"camp":
			Camp.order(sim)
		"reserve":
			Reserve.send(sim)
		"shift":
			CombatRules.shift(sim, a[0])
		"shop":
			sim.apply_shop(a[0], a[1])
