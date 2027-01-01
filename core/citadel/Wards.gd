class_name Wards extends RefCounted
## The two wards above the courtyard, in a settlement with a plan of its own: ruins first, then a building site, then
## open. CitadelState.wards holds {"2": {state, hours}, "3": ...}. Where that is empty there is nothing to win back: the
## first settlement, those of version 1, and every save from before this.

const LOCKED_RUIN: String = "LOCKED_RUIN"
const RESTORING: String = "RESTORING"
const UNLOCKED: String = "UNLOCKED"


static func table() -> Dictionary:
	return Tables.table("wards")


static func row(ward: int) -> Dictionary:
	return table().get(str(ward), {})


## For a new account. Loading never calls this.
static func begin(c: CitadelState) -> void:
	c.wards = {}
	if HomeDimension.planned(c.dimension):
		for w: String in ["2", "3"]:
			c.wards[w] = {"state": LOCKED_RUIN, "hours": 0.0}


static func state(c: CitadelState, ward: int) -> String:
	return str((c.wards.get(str(ward), {}) as Dictionary).get("state", UNLOCKED))


static func open(c: CitadelState, ward: int) -> bool:
	return state(c, ward) == UNLOCKED


## 0 to 1.
static func progress(c: CitadelState, ward: int) -> float:
	if open(c, ward):
		return 1.0
	return clampf(float(c.wards[str(ward)]["hours"]) / float(row(ward)["hours"]), 0.0, 1.0)


## The ward being worked on, or 0.
static func site(c: CitadelState) -> int:
	for w: String in c.wards:
		if c.wards[w]["state"] == RESTORING:
			return int(w)
	return 0


## The next one that could be won back, or 0.
static func next(c: CitadelState) -> int:
	for ward: int in [2, 3]:
		if state(c, ward) == LOCKED_RUIN:
			return ward
	return 0


## The lowest ward a building may stand in, for those that stand on open plots. 1 for the rest.
static func least_ward(c: CitadelState, station: String) -> int:
	return int(HomePlan.table()["plot_needs"][station][2]) if HomeDimension.planned(c.dimension) and HomePlan.buildings().has(station) else 1


## Everything it takes, in the order it is shown: [{what, have, need, ok}]
static func needs(s: GameSession, ward: int) -> Array[Dictionary]:
	var r: Dictionary = row(ward)
	var out: Array[Dictionary] = []
	for n: Array in [["level", BaseLevel.level(s), int(r["base_level"])], ["gold", s.citadel.gold, int(r["gold"])], ["scrap", s.citadel.scrap, int(r["scrap"])]]:
		out.append({"what": n[0], "have": n[1], "need": n[2], "ok": int(n[1]) >= int(n[2])})
	return out


## Why work cannot start, in words, or "".
static func problem(s: GameSession, ward: int) -> String:
	if row(ward).is_empty() or open(s.citadel, ward):
		return "There is nothing to clear"
	if state(s.citadel, ward) == RESTORING:
		return "They are already at it"
	if not open(s.citadel, int(row(ward)["after"])):
		return "The way up goes through the %s" % row(int(row(ward)["after"]))["name"]
	if not s.crew_job() in ["", "clear"]:
		return "The crew is digging elsewhere. One site at a time"
	for n: Dictionary in needs(s, ward):
		if not n["ok"]:
			return {"level": "Needs base level %d. It is %d", "gold": "Needs %d Gold. There is %d", "scrap": "Needs %d Scrap. There is %d"}[n["what"]] % [n["need"], n["have"]]
	return ""


static func start(s: GameSession, ward: int) -> Dictionary:
	if s.busy() != "":
		return GameSession.no(s.busy())
	var why: String = problem(s, ward)
	if why != "":
		return GameSession.no(why)
	s.citadel.gold -= int(row(ward)["gold"])
	s.citadel.scrap -= int(row(ward)["scrap"])
	s.citadel.wards[str(ward)] = {"state": RESTORING, "hours": 0.0}
	_tell(s, "begun", ward)
	return GameSession.OK


## One person, one hour. Everybody lifts the same here: the price of a ward should not depend on who was summoned.
static func work(s: GameSession) -> void:
	var ward: int = site(s.citadel)
	if ward == 0:
		return
	var it: Dictionary = s.citadel.wards[str(ward)]
	var half: float = float(row(ward)["hours"]) / 2.0
	it["hours"] = float(it["hours"]) + 1.0
	if it["hours"] == half:
		_tell(s, "half", ward)
	if float(it["hours"]) < float(row(ward)["hours"]):
		return
	it["state"] = UNLOCKED
	it["day"] = s.clock.day()
	s.renown += int(Tables.economy("renown_ruin"))
	s.say(table()["opened"][str(ward)], "good")
	for h: HeroData in s.heroes:
		if h.station == "dig":
			h.station = "barracks"
			h.add_loyalty(3.0)


## The first morning after it opened, two of them talk about who goes up.
static func dawn(s: GameSession) -> void:
	for w: String in s.citadel.wards:
		var it: Dictionary = s.citadel.wards[w]
		if not it.has("day") or int(it["day"]) >= s.clock.day() or s.heroes.size() < 2:
			continue
		it.erase("day")
		var rng: DeterministicStream = DeterministicStream.derive(s.root, "WARD", 10 + int(w))
		var two: Array = rng.shuffled(s.heroes).slice(0, 2)
		for line: String in rng.pick(table()["morning"][w]):
			s.say(line.format({"a": two[0].given_name(), "b": two[1].given_name(), "n": s.heroes.size()}), "bond")


static func _tell(s: GameSession, what: String, ward: int) -> void:
	if s.heroes.is_empty():
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "WARD", ward + (20 if what == "half" else 0))
	var crew: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station == "dig")
	s.say(str(rng.pick(table()[what][str(ward)])).format({"a": (rng.pick(crew if not crew.is_empty() else s.heroes) as HeroData).given_name()}))


## Does this person lie in the courtyard and resent who sleeps above?
static func resents(s: GameSession, h: HeroData) -> bool:
	if s.citadel.wards.is_empty() or h.terrace != 1 or spared(s, h) or not (table()["grudge"]["traits"] as Array).any(func(t: String) -> bool: return h.has_trait(t)):
		return false
	return s.heroes.any(func(o: HeroData) -> bool: return o.terrace > 1 and o.star_rank < h.star_rank)


static func spared(s: GameSession, h: HeroData) -> bool:
	return not s.citadel.wards.is_empty() and (table()["grudge"]["spared"] as Array).any(func(t: String) -> bool: return h.has_trait(t))


## After loading: a ward that something stands in is open, whatever was written down.
static func mend(c: CitadelState) -> void:
	for station: String in c.plots:
		var plot: Dictionary = (c.plan().get("plots", {}) as Dictionary).get(c.plots[station], {})
		if c.built(station) and not plot.is_empty() and c.wards.has(str(int(plot["ward"]) + 1)):
			c.wards[str(int(plot["ward"]) + 1)]["state"] = UNLOCKED
