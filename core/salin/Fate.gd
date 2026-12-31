class_name Fate extends RefCounted
## Stage 8: would they have died without the order?
## In a fight, mind["salin"]["fate"] is {seed: int, luck: {uid: int}}: everybody has a stream of their own, and its whole state is one number.
## While a fight is written down (see Rewatch), each order also gets who: [hero ids it came to] and t: the time in the fight.
## After it, last_fight["fate"] is {hero id of somebody who died: {order: place in the log, ago: seconds before the death}}.
## The counting itself is Fate.Work. It fights on copies, is never saved, and gives the account nothing and takes nothing.

const RUNS_FROM: int = 1000000           # FATE by uid is somebody's luck, FATE from here on is the luck of one run

static var _hand: DeterministicStream = DeterministicStream.new()      # one object for everybody: whose luck it is lies in its state


static func table() -> Dictionary:
	return Tables.table("salin_fate")


static func lay(s: GameSession) -> void:
	if Salin.on(s, "fate"):
		s.raid.mind["salin"]["fate"] = {"seed": s.raid.rng.state, "luck": {}}


## The luck this one goes into their step with. Null when everybody draws from the same one.
static func luck(sim: CombatSimulator, u: CombatUnit) -> DeterministicStream:
	if not sim.mind.has("salin"):
		return null
	var mine: Dictionary = (sim.mind["salin"] as Dictionary).get("fate", {})
	if mine.is_empty():
		return null
	if sim.recording:
		_whom(sim)
	var states: Dictionary = mine["luck"]
	if not states.has(u.uid):
		states[u.uid] = DeterministicStream.derive(mine["seed"], "FATE", u.uid).state
	_hand.state = states[u.uid]
	return _hand


## Their luck after this step, written down so that a saved fight goes on with it.
static func keep(sim: CombatSimulator, u: CombatUnit, own: DeterministicStream) -> void:
	sim.mind["salin"]["fate"]["luck"][u.uid] = own.state


## Orders come between two steps. The first who moves after one finds everybody where they stood when it came.
static func _whom(sim: CombatSimulator) -> void:
	var i: int = sim.log.size() - 1
	while i >= 0 and int(sim.log[i]["at"]) == sim.ticks - 1:
		var e: Dictionary = sim.log[i]
		if e.has("who"):
			return
		if (table()["orders"] as Dictionary).has(e["what"]):
			e["who"] = _reached(sim, e)
			e["t"] = sim.time
		i -= 1


static func _reached(sim: CombatSimulator, e: Dictionary) -> Array:
	var all: Array[CombatUnit] = sim.in_it(0)
	var hit: Array[CombatUnit] = []
	match table()["orders"][e["what"]]["reach"]:
		"all":
			hit = all
		"circle":
			hit = all.filter(func(u: CombatUnit) -> bool: return u.pos.distance_to(e["args"][0]) <= InterferenceController.FLARE_RADIUS)
		"arrow":
			hit = all.filter(func(u: CombatUnit) -> bool: return u.pos.distance_to(e["args"][0]) <= InterferenceController.ARROW_REACH)
			if hit.is_empty() and not all.is_empty():
				hit.append(sim._nearest(e["args"][0], all))
			for row: Dictionary in sim.timeline:             # who said no was not sent anywhere
				if row["kind"] == "refusal" and float(row["at"]) >= sim.time - CombatSimulator.DT * 1.5:
					hit = hit.filter(func(u: CombatUnit) -> bool: return u.hero.hero_id != row["hero"])
			for u: CombatUnit in all:
				if not hit.has(u) and u.pos.distance_to(e["args"][1]) <= float(table()["near"]):
					hit.append(u)
	return hit.map(func(u: CombatUnit) -> String: return u.hero.hero_id)


## For each of the dead, the last order that came to them in time to be blamed.
static func after(s: GameSession, r: Dictionary) -> void:
	if s.last_fight.is_empty() or not (s.raid.mind.get("salin", {}) as Dictionary).has("fate"):
		return
	var found: Dictionary = {}
	for d: Dictionary in r["dead"]:
		for row: Dictionary in s.raid.timeline:
			if row["kind"] == "death" and row["hero"] == d["id"]:
				var blamed: Dictionary = _last_order(s.last_fight["log"], d["id"], float(row["at"]))
				if not blamed.is_empty():
					found[d["id"]] = blamed
	s.last_fight["fate"] = found


static func _last_order(log: Array, id: String, died: float) -> Dictionary:
	for i: int in range(log.size() - 1, -1, -1):
		var ago: float = died - float(log[i].get("t", INF))
		if ago >= 0.0 and ago <= float(table()["before"]) and (log[i]["who"] as Array).has(id):
			return {"order": i, "ago": ago}
	return {}


static func dawn(_s: GameSession) -> void:
	pass


# ------------------------------------------------------------------ asked afterwards

## "" when it can be asked about this person, otherwise why not.
static func problem(s: GameSession, hero_id: String) -> String:
	if not Salin.on(s, "fate") or not Rewatch.ready(s) or not s.last_fight.has("fate"):
		return table()["text"]["no_fight"]
	if (s.last_fight["fate"] as Dictionary).has(hero_id):
		return ""
	var fell: bool = (s.last_fight["people"] as Array).any(func(p: Dictionary) -> bool: return p["hero_id"] == hero_id) and s.hero(hero_id) == null
	return str(table()["text"]["no_order"]).format({"name": _called(s, hero_id), "n": int(table()["before"])}) if fell else table()["text"]["no_fight"]


## The counting for this person, not begun yet, or null when it cannot be asked.
static func ask(s: GameSession, hero_id: String) -> Work:
	return Work.new(s, hero_id) if problem(s, hero_id) == "" else null


static func _called(s: GameSession, hero_id: String) -> String:
	for p: Dictionary in s.last_fight["people"]:
		if p["hero_id"] == hero_id:
			return HeroData.from_dict(p.duplicate(true)).given_name()
	return "Somebody"


## Which sentence two counts deserve. Only a gap that chance would seldom make is called one.
static func verdict(with: int, without: int, of: int) -> String:
	if with + without == 0:
		return "never"
	var share: float = (with + without) / (2.0 * of)
	var wide: float = sqrt(2.0 * share * (1.0 - share) / of)
	var gap: float = (with - without) / float(of)
	if absf(gap) > 0.0 and absf(gap) >= float(table()["clear"]) * wide:
		return "mattered" if gap > 0.0 else "helped"
	if absf(gap) > 0.0 and absf(gap) >= float(table()["close"]) * wide:
		return "close"
	return "same_often" if share >= 0.5 else "same_seldom"


## The last fight, many times over. Whoever holds one calls step() now and then until done.
class Work extends RefCounted:
	var hero_id: String
	var given: String                        # what they were called
	var order: String                        # which order it is about, in words
	var ago: float                           # seconds between it and the death
	var of: int
	var marks: Dictionary = {"with": [], "without": []}      # one bool for each run that is over: did they die in it
	var done: bool = false
	var failed: bool = false                 # the rules have changed, and the fight no longer gets as far as the order

	var _root: int
	var _at: int                             # the step before which the order came
	var _place: int                          # and where it stands in the log
	var _desks: Dictionary = {}              # "start", "with", "without" -> an empty account that holds nothing but a last fight
	var _sim: CombatSimulator
	var _arm: String = "start"


	func _init(s: GameSession, id: String) -> void:
		hero_id = id
		given = Fate._called(s, id)
		var row: Dictionary = s.last_fight["fate"][id]
		_place = row["order"]
		ago = row["ago"]
		_at = int(s.last_fight["log"][_place]["at"])
		order = Fate.table()["orders"][s.last_fight["log"][_place]["what"]]["words"]
		of = int(Fate.table()["runs"])
		_root = s.last_fight["raid"]["mind"]["salin"]["fate"]["seed"]
		_desks["start"] = _desk(s, s.last_fight.duplicate(true))


	static func _desk(like: GameSession, fight: Dictionary) -> GameSession:
		var d: GameSession = GameSession.new()
		d.root = like.root
		d.difficulty = like.difficulty
		d.last_fight = fight
		return d


	## Goes on for about this many milliseconds. The clock decides when to stop, never what comes out.
	func step(ms: float) -> void:
		var until: int = Time.get_ticks_usec() + int(ms * 1000.0)
		var fresh: bool = _sim == null
		while not done:
			_once()
			if fresh or _sim == null or Time.get_ticks_usec() >= until:      # laying out a fight is the longest single piece, so it has a slice of its own
				return


	func result() -> Dictionary:
		if not done or failed:
			return {}
		return {"with": marks["with"].count(true), "without": marks["without"].count(true), "of": of, "order": order}


	func sentence() -> String:
		var text: Dictionary = Fate.table()["text"]
		if not done:
			return text["going"]
		if failed:
			return text["changed"]
		var r: Dictionary = result()
		return str(text[Fate.verdict(r["with"], r["without"], of)]).format(r).format({"name": given})


	## One small piece: a fight laid out, or one step of it.
	func _once() -> void:
		if _sim == null:
			_sim = Rewatch.open(_desks[_arm])
			if _sim == null:
				_give_up()
			elif _arm != "start":
				_other_luck(_sim, marks[_arm].size())
			return
		if _arm == "start":
			if _sim.outcome != "" or _dead(_sim):
				_give_up()
			elif _sim.ticks < _at:
				_sim.tick()
			else:
				_part()
			return
		_sim.tick()
		if _dead(_sim) or _sim.outcome != "" or _sim.ticks >= FightRecord.LONGEST or _out(_sim):
			marks[_arm].append(_dead(_sim))
			_sim = null
			_arm = "without" if _arm == "with" else "with"
			done = marks["without"].size() == of


	func _give_up() -> void:
		failed = true
		done = true
		_sim = null


	## The moment of the order is reached. From here there are two fights: one in which it comes, and one in which it does not.
	func _part() -> void:
		var people: Dictionary = {}
		for u: CombatUnit in _sim.units:
			if u.hero != null:
				people[u.hero.hero_id] = u.hero.to_dict()
		for id: String in _sim.bench:
			if not people.has(id):
				people[id] = (_sim.bench[id] as HeroData).to_dict()
		var old: Dictionary = _desks["start"].last_fight
		for arm: String in ["with", "without"]:
			var rest: Array = (old["log"] as Array).duplicate()
			if arm == "without":
				rest[_place] = {"at": rest[_place]["at"], "what": "hand", "hand": rest[_place]["hand"]}      # slow time and energy were as they were, only nobody spoke
			_desks[arm] = _desk(_desks["start"], {"raid": _sim.to_dict(), "people": people.values(), "bonds": _sim.bonds.to_dict().duplicate(true),
				"day": old["day"], "air": old["air"], "log": rest.slice(_sim.log_at), "end": old["end"]})
		_desks.erase("start")
		_sim = null
		_arm = "with"


	## Up to here it was that day's luck. The same run has the same luck with the order and without it.
	func _other_luck(sim: CombatSimulator, run: int) -> void:
		var seed_of_run: int = DeterministicStream.derive(_root, "FATE", RUNS_FROM + run).state
		sim.mind["salin"]["fate"] = {"seed": seed_of_run, "luck": {}}
		sim.rng = DeterministicStream.derive(seed_of_run, "FATE", RUNS_FROM)
		sim.minds = DeterministicStream.derive(seed_of_run, "FATE", RUNS_FROM + 1)


	func _them(sim: CombatSimulator) -> CombatUnit:
		for u: CombatUnit in sim.units:
			if u.hero != null and u.hero.hero_id == hero_id:
				return u
		return null


	func _dead(sim: CombatSimulator) -> bool:
		var u: CombatUnit = _them(sim)
		return u != null and u.dead


	func _out(sim: CombatSimulator) -> bool:
		var u: CombatUnit = _them(sim)
		return u != null and u.gone
