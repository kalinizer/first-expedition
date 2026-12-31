class_name Echo extends RefCounted
## What the Tower keeps of a won boss fight. Some days after, on a floor that is long cleared, it stands there again, made out of how it was
## beaten: it knows the hand that struck last, the order the squad came in, and the gap it was hit through. Everything else it has forgotten,
## and it is open where nobody tried. All of it is said at the door. Only what has happened there is used: without a won fight there is no echo.
## GameSession.echoes: {won: {floor: record}, open: {floor, until, gap, was: record}, met: {floor: stretch of days it last stood there}, day}.
## A record is {day, name, who, who_id, hand, formation, gap, used, tried: {gap: damage}}. In a fight: sim.mind["echo"] is the open one, and
## sim.mind["boss"] counts what hits a boss: {gap: damage that found the gap, tried}. Numbers and words: data/mechanics.json, "echo".

const LOOSE: String = "loose"


static func table() -> Dictionary:
	return Tables.table("mechanics")["echo"]


static func gaps() -> Array:
	return (Tables.table("floors_1_20")["boss_weak_points"] as Dictionary).keys()


## Where on this one the gap for that kind of weapon is, in the words of the floor.
static func gap_text(floor_num: int, gap: String) -> String:
	var t: Dictionary = Tables.table("floors_1_20")
	return str((t["floors"][str(floor_num)] as Dictionary).get("weak", t["boss_weak_points"])[gap])


static func open(s: GameSession) -> Dictionary:
	return s.echoes.get("open", {})


static func at(s: GameSession, floor_num: int, mission: String = "") -> Dictionary:
	return open(s) if mission == "" and int(open(s).get("floor", 0)) == floor_num else {}


## Seasons of the account only run after a yes, so this counts days: one echo of each boss in so many.
static func stretch(s: GameSession) -> int:
	return s.clock.day() / int(table()["season"])


# ------------------------------------------------------------------ the fight it remembers

## Every blow that lands on a boss, by the gap it would have fitted.
static func note(sim: CombatSimulator, u: CombatUnit, dmg: float) -> void:
	if sim.mock or sim.bp.mission_mode != "Boss" or sim.bp.mission != "":
		return
	var b: Dictionary = sim.mind.get_or_add("boss", {"gap": 0.0, "tried": {}})
	var kind: String = CombatSimulator.hand_kind(u)
	if CombatSimulator.finds_weak_point(kind, gap(sim)):
		b["gap"] = float(b["gap"]) + dmg
	for g: String in gaps():
		if CombatSimulator.finds_weak_point(kind, g):
			b["tried"][g] = float(b["tried"].get(g, 0.0)) + dmg


## How this fight was won, or {} when nobody struck a boss down in it.
static func record(sim: CombatSimulator, day: int) -> Dictionary:
	for i: int in range(sim.timeline.size() - 1, -1, -1):
		var e: Dictionary = sim.timeline[i]
		if e["kind"] != "boss_kill":
			continue
		var by: CombatUnit = null
		for u: CombatUnit in sim.units:
			if u.hero != null and u.hero.hero_id == e["hero"]:
				by = u
		if by == null:
			return {}
		var b: Dictionary = sim.mind.get("boss", {"gap": 0.0, "tried": {}})
		var boss: float = 1.0
		for m: CombatUnit in sim.units:
			if m.team == 1 and m.boss:
				boss = maxf(boss, m.max_hp)
		return {"day": day, "name": sim.bp.boss_title, "who": e["name"], "who_id": e["hero"], "hand": CombatSimulator.hand_kind(by),
			"formation": str(sim.plan.get("formation", LOOSE)), "gap": gap(sim), "used": float(b["gap"]) >= boss * float(table()["used"]), "tried": (b["tried"] as Dictionary).duplicate()}
	return {}


## Where it is open now: the old gap if nobody went for it, else whichever they tried least.
static func _elsewhere(was: Dictionary, rng: DeterministicStream) -> String:
	if not bool(was["used"]):
		return was["gap"]
	var best: String = ""
	for g: String in rng.shuffled(gaps()):
		if g != was["gap"] and (best == "" or float(was["tried"].get(g, 0.0)) < float(was["tried"].get(best, 0.0))):
			best = g
	return best


# ------------------------------------------------------------------ the days between

static func dawn(s: GameSession) -> void:
	var t: Dictionary = table()
	if not open(s).is_empty() and s.clock.day() >= int(open(s)["until"]):
		s.say(_words(open(s), str(t["gone"])))
		s.echoes.erase("open")
	if not bool(t["on"]) or s.raid != null or not open(s).is_empty() or s.clock.day() - int(s.echoes.get("day", -999)) < int(t["rest"]):
		return
	var fit: Array = []
	for f: String in s.echoes.get("won", {}):
		if s.clock.day() - int(s.echoes["won"][f]["day"]) >= int(t["after"]) and int((s.echoes.get("met", {}) as Dictionary).get(f, -1)) != stretch(s) and int(f) <= s.floors_cleared:
			fit.append(int(f))
	fit.sort()
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "ECHO", s.clock.day())
	if not fit.is_empty() and rng.chance(float(t["chance"])):
		rise(s, rng.pick(fit), rng)


static func rise(s: GameSession, floor_num: int, rng: DeterministicStream) -> void:
	var was: Dictionary = (s.echoes["won"][str(floor_num)] as Dictionary).duplicate(true)
	s.echoes["open"] = {"floor": floor_num, "until": s.clock.day() + int(table()["stands"]), "gap": _elsewhere(was, rng), "was": was}
	(s.echoes.get_or_add("met", {}) as Dictionary)[str(floor_num)] = stretch(s)
	s.echoes["day"] = s.clock.day()
	s.say(_words(open(s), str(table()["rises"])), "bad")


static func _words(e: Dictionary, text: String) -> String:
	var was: Dictionary = e["was"]
	return text.format({"boss": was["name"], "floor": int(e["floor"]), "until": int(e["until"]), "day": int(was["day"]), "who": was["who"], "gap": gap_text(int(e["floor"]), was["gap"]),
		"open": gap_text(int(e["floor"]), e["gap"]), "weapon": e["gap"], "formation": str(table()["orders"][was["formation"]])})


## The signs at the door: [icon, sentence, "bad" | "good" | ""]. Each is one thing it does in the fight, and nothing it does is left out.
static func signs(s: GameSession, floor_num: int, mission: String = "") -> Array[Array]:
	var out: Array[Array] = []
	var e: Dictionary = at(s, floor_num, mission)
	if e.is_empty():
		return out
	var t: Dictionary = table()["signs"]
	out.append(["crown", _words(e, str(t["stands"])), ""])
	out.append(["person", _words(e, str(t["hand" if s.hero(e["was"]["who_id"]) != null else "hand_gone"])), "bad" if s.hero(e["was"]["who_id"]) != null else ""])
	out.append(["plan", _words(e, str(t["order"])), "bad"])
	out.append(["eye", _words(e, str(t["shut" if bool(e["was"]["used"]) else "still"])), "good"])
	out.append(["star", _words(e, str(t["prize"])).format(prize(floor_num)), "good"])
	return out


# ------------------------------------------------------------------ in the fight

static func wait_for(s: GameSession, mission: String) -> void:
	var e: Dictionary = at(s, s.raid.bp.floor_number, mission)
	if e.is_empty():
		return
	s.raid.mind["echo"] = e.duplicate(true)
	for m: CombatUnit in s.raid.units:
		if m.team == 1 and m.boss:
			m.max_hp *= float(table()["hp"])
			m.hp = m.max_hp
			m.label = str(table()["name"]).format({"boss": s.raid.bp.boss_title})
	var who: CombatUnit = s.raid.in_it(0)[0]
	s.raid.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": str(table()["seen"])})


static func on(sim: CombatSimulator) -> bool:
	return sim.mind.has("echo")


## The gap in this one's armour. The blueprint only knows the first.
static func gap(sim: CombatSimulator) -> String:
	return str(sim.mind["echo"]["gap"]) if sim.mind.has("echo") else sim.bp.boss_weak_point


## It has seen this hand before.
static func knows(sim: CombatSimulator, u: CombatUnit) -> float:
	return float(table()["knows"]) if on(sim) and u.hero.hero_id == sim.mind["echo"]["was"]["who_id"] else 1.0


## And this order. Changing it in the middle of the fight helps from that moment on.
static func presses(sim: CombatSimulator, m: CombatUnit) -> float:
	return float(table()["presses"]) if m.boss and on(sim) and str(sim.plan.get("formation", LOOSE)) == sim.mind["echo"]["was"]["formation"] else 1.0


# ------------------------------------------------------------------ what becomes of it

static func prize(floor_num: int) -> Dictionary:
	var first: Dictionary = Tables.table("floors_1_20")["floors"][str(floor_num)]["reward"]
	var out: Dictionary = {}
	for k: String in table()["prize"]:
		out[k] = maxi(1, roundi(float(first[k]) * float(table()["prize"][k])))
	return out


## After everything else has been paid. What was won last is what the Tower will remember next time, an echo included.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	if r["outcome"] != "clear" or s.raid.bp.mission_mode != "Boss" or s.raid.bp.mission != "":
		return
	var f: int = s.raid.bp.floor_number
	if on(s.raid) and not (r["survivors"] as Array).is_empty():
		var won: Dictionary = prize(f)
		for k: String in won:
			s.citadel.set(k, int(s.citadel.get(k)) + int(won[k]))
			r["gains"][k] = int(r["gains"].get(k, 0)) + int(won[k])
		var last: Dictionary = record(s.raid, s.clock.day())
		var other: bool = not last.is_empty() and last["who_id"] != s.raid.mind["echo"]["was"]["who_id"]
		r["echo"] = {"title": str(table()["title"]), "text": _words(s.raid.mind["echo"], str(table()["won_other" if other else "won_same"])).format({"now": last.get("who", "")})}
		s.say(r["echo"]["text"], "good")
		s.echoes.erase("open")
	var how: Dictionary = record(s.raid, s.clock.day())
	if not how.is_empty():
		(s.echoes.get_or_add("won", {}) as Dictionary)[str(f)] = how
