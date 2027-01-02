class_name Trip extends RefCounted
## Several floors in one go. After a won floor the same squad may go up to the next one instead of home. What was won is
## banked by then, as on any day. Between the floors there is one short rest at the fire: some health comes back and nothing
## else does. What goes along lies in GameSession.trip: {count, floor, leader, squad, body: id -> what they are like,
## asks: {id, line} or {}, held: a choice that waits until they are home, going}. Numbers and words: data/trip.json.

## What a body keeps from one fight to the next, besides its health.
const BODY: Array[String] = ["gave", "parts", "bound_up", "scavenged", "borrowed", "scavenged_hits"]
const HURTS: Array[String] = ["persistent_injuries", "injury_hours", "injury_grade", "injury_care", "injury_from"]


static func table() -> Dictionary:
	return Tables.table("trip")


static func words(key: String) -> String:
	return str(table()["text"][key])


## A plain fight on a plain floor: no boss, no siege, no door at the side.
static func _plain(bp: FloorBlueprint) -> bool:
	return bp != null and bp.mission == "" and bp.mission_mode == "Annihilation" and not SideDoors.is_door(bp.floor_number)


## What the floors after the first pay on top, as a factor. Adds it to what was just brought home.
static func pay(s: GameSession, r: Dictionary) -> float:
	var count: int = int(s.trip.get("count", 1))
	if count < 2 or s.raid.outcome != "clear":
		return 1.0
	var more: float = float(table()["pay"]) * (count - 1)
	for k: String in ["gold", "gems", "scrap", "rations"]:
		var extra: int = roundi(float(r["gains"].get(k, 0)) * more)
		if extra > 0:
			r["gains"][k] = int(r["gains"][k]) + extra
			s.citadel.set(k, s.citadel.get(k) + extra)
	r["trip"] = {"n": count, "pct": roundi(more * 100.0)}
	return 1.0 + more


## While the finished fight is still there: whether there is a way on, and what the squad is like.
static func after(s: GameSession, r: Dictionary) -> void:
	var count: int = int(s.trip.get("count", 1))
	var held: Dictionary = s.trip.get("held", {})
	s.trip = {} if held.is_empty() else {"held": held}
	var sim: CombatSimulator = s.raid
	var floor_num: int = int(r["floor"])
	var up: int = floor_num + 1
	if sim.outcome != "clear" or sim.front != null or StarRoad.is_hard(sim) or not _plain(sim.bp) or count >= int(table()["most"]) \
			or up > s.highest_open_floor() or not _plain(TowerGenerator.blueprint(s.root, up, s.difficulty, up <= s.floors_cleared, "", s.tower_air)):
		return
	var camp: Dictionary = Trodden.of(s, floor_num).get("camp", {})
	var beds: float = float(Trodden.things()["beds"]["heal"]) if (camp.get("has", []) as Array).has("beds") else 1.0
	var heal: float = float(Camp.table()["heal"]) * beds
	var squad: Array[String] = []
	var body: Dictionary = {}
	var leader: String = ""
	for u: CombatUnit in sim.units:
		if u.hero == null or u.dead or squad.size() >= 5:
			continue
		var h: HeroData = u.hero
		var row: Dictionary = {"hp": minf(1.0, u.ratio() + heal), "stress": h.stress}
		for k: String in BODY:
			var v: Variant = u.get(k)
			row[k] = v.duplicate(true) if v is Dictionary else v
		for k: String in HURTS:
			row[k] = h.get(k).duplicate(true)
		body[h.hero_id] = row
		squad.append(h.hero_id)
		if u.leader:
			leader = h.hero_id
	if squad.is_empty():
		return
	s.trip.merge({"floor": floor_num, "count": count, "leader": leader if leader != "" else squad[0], "squad": squad, "body": body}, true)
	s.trip["asks"] = _asks(s)
	r["onward"] = true


## Whoever is worst off says so, if anybody is bad enough.
static func _asks(s: GameSession) -> Dictionary:
	var who: HeroData = null
	var why: String = ""
	var worst: float = 0.0
	for id: String in s.trip["squad"]:
		var h: HeroData = s.hero(id)
		var hp: float = float(s.trip["body"][id]["hp"])
		var hurt: bool = not Reading.hides(h) and (hp < float(table()["hurt"]) or h.persistent_injuries.any(func(i: String) -> bool: return h.wound_grade(i) >= Wounds.SERIOUS))
		var afraid: bool = h.stress >= float(table()["stress"])
		if not hurt and not afraid:
			continue
		var bad: float = 1.0 - hp + h.stress / 100.0
		if who == null or bad > worst:
			who = h
			worst = bad
			why = "hurt" if hurt else "afraid"
	if who == null:
		return {}
	var line: String = s._next_stream("TRIP").pick(table()["says"][why])
	return {"id": who.hero_id, "line": line.format({"name": who.given_name()})}


## Whether the page after the fight has a way on to offer.
static func offered(s: GameSession) -> bool:
	return s.raid == null and s.trip.has("squad") and bool(s.report.get("onward", false)) and int(s.report.get("floor", 0)) == int(s.trip["floor"])


static func _squad(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for id: String in s.trip["squad"]:
		if s.hero(id) != null:
			out.append(id)
	return out


static func _leader(s: GameSession, squad: Array[String]) -> String:
	return str(s.trip["leader"]) if squad.has(s.trip["leader"]) else squad[0]


## "" when they can go up now, otherwise why not.
static func problem(s: GameSession) -> String:
	if not offered(s):
		return words("none")
	if GoingHome.closed(s):
		return GoingHome.table()["shut"]
	if not s.trial.is_empty():
		return "The Promotion Chamber is sealed"
	var squad: Array[String] = _squad(s)
	if squad.is_empty():
		return words("none")
	for id: String in squad:
		if not Selves.sick(s.hero(id)).is_empty():
			return "%s is ill and is not going anywhere" % s.hero(id).given_name()
	var wont: Dictionary = s.squad_objections(squad, _leader(s, squad))
	if not wont.is_empty():
		var first: String = wont.keys()[0]
		return "%s will not go. %s" % [s.hero(first).given_name(), wont[first]]
	return ""


static func go_on(s: GameSession) -> Dictionary:
	var why: String = problem(s)
	if why != "":
		return GameSession.no(why)
	var squad: Array[String] = _squad(s)
	var held: Dictionary = s.decision
	s.decision = {}                        # nobody is at home to be asked
	if not held.is_empty():
		s.trip["held"] = held
	s.trip["going"] = true
	var result: Dictionary = s.start_expedition(int(s.trip["floor"]) + 1, squad, _leader(s, squad))
	if not result["ok"]:
		s.decision = held
		s.trip.erase("held")
		s.trip.erase("going")
		return result
	s.report = {}
	return result


## Called by start_expedition with the new fight set up. Any other way out begins a new trip.
static func begin(s: GameSession) -> void:
	if not s.trip.get("going", false):
		s.trip = {}
		return
	var body: Dictionary = s.trip["body"]
	for u: CombatUnit in s.raid.units:
		if u.hero == null or not body.has(u.hero.hero_id):
			continue
		var h: HeroData = u.hero
		var row: Dictionary = body[h.hero_id]
		h.stress = maxf(h.stress, float(row["stress"]))
		h.persistent_injuries.assign(row["persistent_injuries"])      # the hours at the fire mended nothing
		for k: String in HURTS.slice(1):
			h.set(k, (row[k] as Dictionary).duplicate(true))
		for k: String in BODY:
			var v: Variant = row[k]
			u.set(k, v.duplicate(true) if v is Dictionary else v)
		s.raid._refresh(u)
		u.hp = u.max_hp * float(row["hp"])
		s.raid_start[h.hero_id].merge({"stress": h.stress, "wounds": h.persistent_injuries.duplicate()}, true)      # the page afterwards counts from here
	var asks: Dictionary = s.trip["asks"]
	var who: HeroData = s.hero(str(asks.get("id", "")))
	if who != null:
		who.remember({"kind": "made_go", "day": s.clock.day(), "floor": int(s.trip["floor"])})
		who.add_loyalty(float(table()["made_loyalty"]))
		who.add_stress(float(table()["made_stress"]))
	var next: Dictionary = {"count": int(s.trip["count"]) + 1}
	if s.trip.has("held"):
		next["held"] = s.trip["held"]
	s.trip = next


## They go home with somebody having asked for it.
static func turn_back(s: GameSession) -> Dictionary:
	if not offered(s):
		return GameSession.no(words("none"))
	var who: HeroData = s.hero(str(s.trip["asks"].get("id", "")))
	if who != null:
		who.remember({"kind": "heeded", "day": s.clock.day(), "floor": int(s.trip["floor"])})
		who.add_loyalty(float(table()["heeded_loyalty"]))
	s.trip = {}
	return GameSession.OK


## The choice after a fight. One that was put off while they went on is asked now, unless there is a newer one.
static func asked(s: GameSession, d: Dictionary) -> Dictionary:
	var held: Dictionary = s.trip.get("held", {})
	s.trip.erase("held")
	if not d.is_empty() or held.is_empty():
		return d
	for k: String in ["subject", "friend"]:
		if str(held.get(k, "")) != "" and s.hero(held[k]) == null:
			return d
	return held
