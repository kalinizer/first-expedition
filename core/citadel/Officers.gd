class_name Officers extends RefCounted
## People who run a part of the base for you: data/officers.json. GameSession.officers is {role: hero id}, proposals what they would
## like to do and may not: [{id, role, kind, text, and what the answer needs}]. A proposal lasts until the next dawn.
## Nothing here summons, uses the Synthesis Pad or sends anybody into the Tower, and no proposal ever does either.


static func table() -> Dictionary:
	return Tables.table("officers")


static func role(id: String) -> Dictionary:
	return table()["roles"].get(id, {})


static func open(s: GameSession) -> bool:
	return s.floors_cleared >= int(table()["after_floor"]) and s.heroes.size() >= int(table()["people"]) or not s.officers.is_empty()


static func role_of(s: GameSession, id: String) -> String:
	for r: String in s.officers:
		if s.officers[r] == id:
			return r
	return ""


## Whoever holds it and can do it today, or null.
static func at(s: GameSession, r: String) -> HeroData:
	var h: HeroData = s.hero(s.officers.get(r, ""))
	if h == null or not h.persistent_injuries.is_empty() or Strike.out(s, h.hero_id) or s.raid != null and s.raid_squad.has(h.hero_id):
		return null
	return h


static func problem(s: GameSession, r: String, h: HeroData) -> String:
	if role(r).is_empty():
		return "There is no such office"
	if h == null:
		return "They are gone"
	if s.busy() != "":
		return s.busy()
	if s.officers.get(r, "") == h.hero_id:
		return ""
	if not open(s):
		return "Clear Floor %d first, and have %d people" % [int(table()["after_floor"]), int(table()["people"])]
	if h.star_rank < int(table()["stars"]):
		return "Nobody listens to them yet. It takes %d stars" % int(table()["stars"])
	if h.loyalty < float(table()["loyalty"]):
		return "They do not trust you enough to speak for you"
	return ""


## Gives somebody an office, or takes it back when it is already theirs. One person holds one at a time.
static func appoint(s: GameSession, r: String, id: String) -> Dictionary:
	var h: HeroData = s.hero(id)
	var why: String = problem(s, r, h)
	if why != "":
		return GameSession.no(why)
	if s.officers.get(r, "") == id:
		s.officers.erase(r)
		h.add_loyalty(float(table()["let_go"]))
		s.say(str(role(r)["off"]).format({"name": h.given_name()}))
		_forget(s, r)
		return {"ok": true, "reason": "", "on": false}
	var before: HeroData = s.hero(s.officers.get(r, ""))
	if before != null:
		before.add_loyalty(float(table()["let_go"]))
	var had: String = role_of(s, id)
	if had != "":
		s.officers.erase(had)
		_forget(s, had)
	_forget(s, r)
	s.officers[r] = id
	s.say(str(role(r)["on"]).format({"name": h.given_name()}), "good")
	return {"ok": true, "reason": "", "on": true}


static func left(s: GameSession, id: String) -> void:
	var r: String = role_of(s, id)
	if r != "":
		s.officers.erase(r)
		_forget(s, r)
	s.resting.erase(id)
	s.proposals.assign(s.proposals.filter(func(p: Dictionary) -> bool: return p.get("hero", "") != id))


static func _forget(s: GameSession, r: String) -> void:
	s.proposals.assign(s.proposals.filter(func(p: Dictionary) -> bool: return p["role"] != r))
	if r == "drill":
		s.resting.clear()


# ------------------------------------------------------------------ the day's work

static func dawn(s: GameSession) -> void:
	s.proposals.clear()
	if s.officers.is_empty() or s.busy() != "":
		return
	for r: String in ["drill", "quartermaster", "second"]:      # first who must rest, then who fills the gap
		var h: HeroData = at(s, r)
		if h == null:
			continue
		h.fatigue = minf(100.0, h.fatigue + float(table()["tired"]))
		h.add_loyalty(float(table()["trusted"]))
		match r:
			"drill":
				_drill(s, h)
			"quartermaster":
				_stores(s, h)
			"second":
				_second(s, h)


static func _drill(s: GameSession, by: HeroData) -> void:
	for h: HeroData in s.heroes:
		if h.overtime and h.fatigue >= float(table()["tired_at"]):
			s.set_overtime(h.hero_id, false)
		if h.station == "yard" and h.fatigue >= float(table()["tired_at"]):
			if s.assign_hero_to_station(h.hero_id, "barracks")["ok"] and not s.resting.has(h.hero_id):
				s.resting.append(h.hero_id)
		elif s.resting.has(h.hero_id) and (h.fatigue <= float(table()["rested_at"]) or h.station != "barracks"):
			s.resting.erase(h.hero_id)
			if h.station == "barracks" and h.persistent_injuries.is_empty():
				s.assign_hero_to_station(h.hero_id, "yard")
	for h: HeroData in s.heroes:
		if h != by and PromotionEngine.problem(h, s.citadel.stones) == "" and h.stress < 50.0 and h.persistent_injuries.is_empty():
			_propose(s, "drill", "promote", {"by": by.given_name(), "who": h.given_name()}, {"hero": h.hero_id})
			return


static func _stores(s: GameSession, by: HeroData) -> void:
	if s.citadel.built("mess") and s.citadel.rations < s.heroes.size() * float(table()["larder"]) and not s.heroes.any(func(h: HeroData) -> bool: return h.station == "mess"):
		var cook: HeroData = null
		for h: HeroData in s.heroes:
			if h.station in ["barracks", "yard"] and h.persistent_injuries.is_empty() and h.fatigue < 80.0 \
					and (cook == null or int(h.artisan_aptitudes["cooking"]) > int(cook.artisan_aptitudes["cooking"])):
				cook = h
		if cook != null:
			s.assign_hero_to_station(cook.hero_id, "mess")
	s.fill_posts()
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
		_propose(s, "quartermaster", "build", {"by": by.given_name(), "what": str(CitadelState.rows()[best]["name"]).trim_prefix("The "), "level": s.citadel.level(best) + 1, "cost": least},
			{"station": best}, "raise" if s.citadel.level(best) == 0 else "build")


static func _second(s: GameSession, by: HeroData) -> void:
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
		_propose(s, "second", "rest", {"by": by.given_name()}, {})


static func _propose(s: GameSession, r: String, kind: String, words: Dictionary, more: Dictionary, text: String = "") -> void:
	var p: Dictionary = {"id": "%s %d" % [r, s.clock.day()], "role": r, "kind": kind, "text": str(table()["propose"][text if text != "" else kind]).format(words)}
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
