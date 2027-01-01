class_name Proposals extends RefCounted
## What officers (Officers.gd) would like to do and may not: GameSession.proposals, [{id, office, kind, text, and what the answer needs}].
## The quartermaster proposes something to build, the trainer somebody to promote, the second in command a day off. They last until the
## next dawn. Nothing here summons, uses the Synthesis Pad or sends anybody into the Tower, and no proposal ever does either.


static func table() -> Dictionary:
	return Officers.table()["proposals"]


## Whoever holds an office and can do it today, or null.
static func at(s: GameSession, office: String) -> HeroData:
	var h: HeroData = Officers.holder(s, office)
	if h == null or not Officers.works(h) or Strike.out(s, h.hero_id) or Revolt.refuses(s, h) != "":
		return null
	return h


static func dawn(s: GameSession) -> void:
	s.proposals.clear()
	if s.busy() != "":
		return
	_yard(s, at(s, "yard"))
	_stores(s, at(s, "stores"))
	_second(s, at(s, "second"))


## Somebody is gone: nothing is proposed about them any more, or by them.
static func left(s: GameSession, h: HeroData) -> void:
	s.proposals.assign(s.proposals.filter(func(p: Dictionary) -> bool: return p.get("hero", "") != h.hero_id and p.get("by", "") != h.hero_id))


static func _yard(s: GameSession, by: HeroData) -> void:
	if by == null:
		return
	for h: HeroData in s.heroes:
		if h != by and not StarRoad.at_limit(h) and PromotionEngine.problem(h, s.citadel.stones) == "" and h.stress < 50.0 and h.persistent_injuries.is_empty():
			_propose(s, "yard", by, "promote", {"who": h.given_name()}, {"hero": h.hero_id})
			return


static func _stores(s: GameSession, by: HeroData) -> void:
	if by == null:
		return
	var best: String = ""
	var least: int = 0
	for id: String in CitadelState.rows():
		if s.build_lock(id) != "":
			continue
		var cost: int = s.build_cost(id, s.ground_for(id))
		if cost > 0 and cost <= s.citadel.gold * float(table()["purse"]) and (best == "" or cost < least):
			best = id
			least = cost
	if best != "":
		_propose(s, "stores", by, "build", {"what": str(CitadelState.rows()[best]["name"]).trim_prefix("The "), "level": s.citadel.level(best) + 1, "cost": least},
			{"station": best}, "raise" if s.citadel.level(best) == 0 else "build")


static func _second(s: GameSession, by: HeroData) -> void:
	if by == null:
		return
	var low: HeroData = null
	var strain: float = 0.0
	for h: HeroData in s.heroes:
		strain += h.stress / s.heroes.size()
		if h != by and (low == null or h.loyalty < low.loyalty):
			low = h
	if low != null:
		low.add_loyalty(float(table()["talk"]["loyalty"]))
		low.add_stress(float(table()["talk"]["stress"]))
		s.bonds.spend_time(by, low, 1.0)
	if strain >= float(table()["strained"]) or Strike.on(s) and s.strike["want"] == "rest":
		_propose(s, "second", by, "rest", {}, {})


static func _propose(s: GameSession, office: String, by: HeroData, kind: String, words: Dictionary, more: Dictionary, text: String = "") -> void:
	words["by"] = by.given_name()
	var p: Dictionary = {"id": "%s %d" % [office, s.clock.day()], "office": office, "by": by.hero_id, "kind": kind, "text": str(table()["text"][text if text != "" else kind]).format(words)}
	p.merge(more)
	s.proposals.append(p)


## Yes or no to a proposal. A promotion is only pointed out: the Chamber asks for itself, and says what it can cost.
static func answer(s: GameSession, id: String, yes: bool) -> Dictionary:
	for p: Dictionary in s.proposals:
		if p["id"] != id:
			continue
		var r: Dictionary = {"ok": true, "reason": ""}
		if yes and p["kind"] == "build":
			r = s.upgrade_facility(p["station"])
		elif yes and p["kind"] == "rest":
			r = s.order_everyone("rest")
		if r["ok"]:
			s.proposals.erase(p)
		return r
	return GameSession.no("That is no longer on the table")


## How much rarer refusals are with somebody to speak for you.
static func calms(s: GameSession) -> float:
	return float(table()["refuse"]) if at(s, "second") != null else 1.0
