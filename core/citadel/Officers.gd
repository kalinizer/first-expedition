class_name Officers extends RefCounted
## People of yours who run a part of the base: data/officers.json. They take chores off the Master, never decisions: whoever you
## sent to the cots by hand stays there, and nobody is taken from a post you gave them except by the trainer, to sleep.
## CitadelState.officers: office -> {id, last}. last is the name of whoever held it before, when they are gone.


static func table() -> Dictionary:
	return Tables.table("officers")


static func row(office: String) -> Dictionary:
	return table()["offices"].get(office, {})


static func holder(s: GameSession, office: String) -> HeroData:
	return s.hero(str((s.citadel.officers.get(office, {}) as Dictionary).get("id", "")))


## The office somebody holds, or "".
static func office_of(s: GameSession, id: String) -> String:
	for office: String in s.citadel.officers:
		if id != "" and s.citadel.officers[office].get("id", "") == id:
			return office
	return ""


## Why somebody cannot be asked, or "".
static func problem(s: GameSession, office: String, id: String) -> String:
	var h: HeroData = s.hero(id)
	if row(office).is_empty():
		return "There is no such office"
	if s.busy() != "":
		return s.busy()
	if h == null:
		return "They are gone"
	if office_of(s, id) != "":
		return "%s is %s already" % [h.given_name(), str(row(office_of(s, id))["name"]).to_lower()]
	if s.clock.day() - maxi(1, h.arrived_day) < int(table()["days"]):
		return "%s has only just come" % h.given_name()
	return "%s would not do it for you" % h.given_name() if h.loyalty < float(table()["loyalty"]) else ""


static func appoint(s: GameSession, office: String, id: String) -> Dictionary:
	var why: String = problem(s, office, id)
	if why != "":
		return s.no(why)
	var h: HeroData = s.hero(id)
	var before: HeroData = holder(s, office)
	if before != null:
		_step_down(before)
	var last: String = str((s.citadel.officers.get(office, {}) as Dictionary).get("last", ""))
	s.citadel.officers[office] = {"id": id, "last": ""}
	if not h.feats.has("office_once"):          # being asked is only an honour the first time
		h.feats["office_once"] = s.clock.day()
		h.add_loyalty(float(table()["chosen"]))
	s.say(str(row(office)["on"]).format({"name": h.given_name()}), "good")
	if last != "":
		s.say(str(table()["text"]["after"]).format({"last": last, "name": h.given_name()}), "bond")
	var hurt: HeroData = _passed_over(s, h)
	if hurt != null:
		hurt.feats["passed_over"] = s.clock.day()
		hurt.add_loyalty(float(table()["passed"]["loyalty"]))
		s.say(str(table()["passed"]["text"]).format({"who": hurt.given_name(), "name": h.given_name()}), "bad")
	return {"ok": true, "reason": ""}


static func dismiss(s: GameSession, office: String) -> Dictionary:
	if s.busy() != "":
		return s.no(s.busy())
	var h: HeroData = holder(s, office)
	if h == null:
		return s.no("Nobody has that job")
	s.citadel.officers.erase(office)
	_step_down(h)
	return {"ok": true, "reason": ""}


static func _step_down(h: HeroData) -> void:
	h.add_loyalty(float(table()["removed"]))


## The one person who thinks it should have been them. Once in a life, or every change of mind would cost.
static func _passed_over(s: GameSession, chosen: HeroData) -> HeroData:
	var out: HeroData = null
	for h: HeroData in s.heroes:
		if h == chosen or h.level <= chosen.level or h.feats.has("passed_over") or office_of(s, h.hero_id) != "":
			continue
		if (table()["passed"]["traits"] as Array).any(func(t: String) -> bool: return h.has_trait(t)) and (out == null or h.level > out.level):
			out = h
	return out


## Somebody is gone, however it happened. The office stays empty until the Master asks another.
static func left(s: GameSession, h: HeroData) -> void:
	var office: String = office_of(s, h.hero_id)
	if office == "":
		return
	s.citadel.officers[office] = {"id": "", "last": h.given_name()}
	s.say(str(row(office)["empty"]).format({"name": h.given_name()}), "bad")


## What the wall adds about them, or "".
static func for_the_wall(s: GameSession, h: HeroData) -> String:
	return str(row(office_of(s, h.hero_id)).get("wall", ""))


## How this person goes about it: {text, and any of loyalty, stress, drill, mend}.
static func way(office: String, h: HeroData) -> Dictionary:
	var ways: Dictionary = row(office).get("ways", {})
	for t: String in ways:
		if h.has_trait(t):
			return ways[t]
	return {}


static func way_text(office: String, h: HeroData) -> String:
	return str(way(office, h).get("text", table()["text"]["plain"])) if h.trait_known else str(table()["text"]["unknown"])


static func drill(s: GameSession) -> float:
	var h: HeroData = holder(s, "yard")
	return float(way("yard", h).get("drill", 1.0)) if h != null and works(h) else 1.0


static func works(h: HeroData) -> bool:
	return h.persistent_injuries.is_empty()


## Saves from the branch where offices were {role: hero id} on the session.
static func from_branch(s: GameSession, old: Dictionary) -> void:
	for role: String in old:
		var office: String = {"quartermaster": "stores", "drill": "yard"}.get(role, role)
		if s.citadel.officers.is_empty() or not s.citadel.officers.has(office):
			if s.hero(str(old[role])) != null and not row(office).is_empty():
				s.citadel.officers[office] = {"id": str(old[role]), "last": ""}


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	if s.busy() != "":
		return
	for office: String in ["yard", "stores", "second"]:      # the kitchen and the yard are asked first, then whoever is left
		var h: HeroData = holder(s, office)
		if h == null or not works(h):
			continue
		var w: Dictionary = way(office, h)
		for o: HeroData in s.heroes:
			o.add_loyalty(float(w.get("loyalty", 0.0)))
			o.add_stress(float(w.get("stress", 0.0)))
		var did: Array[String] = []
		match office:
			"yard": did = _yard(s)
			"stores": did = _stores(s, h)
			"second": did = _fill(s, s.post_plan())
		if not did.is_empty():
			s.say(str(table()["text"]["report"]).format({"name": h.given_name(), "what": ", ".join(did)}))


static func _yard(s: GameSession) -> Array[String]:
	var tired: int = 0
	for h: HeroData in s.heroes:
		if h.station == "yard" and (h.fatigue >= float(table()["pull"]["fatigue"]) or h.stress >= float(table()["pull"]["stress"])):
			h.station = "barracks"
			tired += 1
	var out: Array[String] = _fill(s, s.post_plan().filter(func(p: Dictionary) -> bool: return p["station"] == "yard"))
	if tired > 0:
		out.push_front("%d from the yard to bed" % tired)
	return out


static func _stores(s: GameSession, by: HeroData) -> Array[String]:
	var out: Array[String] = []
	if s.citadel.rations < s.heroes.size() * 2.0:
		out = _fill(s, s.post_plan().filter(func(p: Dictionary) -> bool: return p["station"] == "mess"))
	var poor: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.equipped_weapon_durability < float(way("stores", by).get("mend", table()["mend"])))
	poor.sort_custom(func(a: HeroData, b: HeroData) -> bool:
		return a.equipped_weapon_durability < b.equipped_weapon_durability if a.equipped_weapon_durability != b.equipped_weapon_durability else a.hero_id < b.hero_id)
	var spent: int = s.citadel.gold
	var n: int = 0
	for h: HeroData in poor.slice(0, int(table()["mends"])):
		if s.citadel.gold - int(Tables.economy("repair_gold")) >= s.daily_upkeep() * int(table()["keep"]) and s.repair(h.hero_id)["ok"]:
			n += 1
	if n > 0:
		out.append("%d blade%s mended for %d Gold" % [n, "" if n == 1 else "s", spent - s.citadel.gold])
	return out


## Only people who are up to it, and never somebody the Master sent to the cots by hand.
static func _fill(s: GameSession, plan: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in plan:
		var h: HeroData = s.hero(p["id"])
		if h.feats.has("kept_back") or h.stress > float(table()["calm"]):
			continue
		var sent: HeroData = s.hero(p["id"])
		var told: Dictionary = sent.first_order.duplicate() if sent != null else {}
		var done: bool = s.assign_hero_to_station(p["id"], p["station"])["ok"]
		if sent != null:
			sent.first_order = told           # an officer's word is not the Master's
		if done:
			out.append("%s to the %s" % [p["name"], str(CitadelState.rows()[p["station"]]["name"])])
	return out
