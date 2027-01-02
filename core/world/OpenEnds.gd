class_name OpenEnds extends RefCounted
## What is not settled yet. Three things come out of it: two or three things to do that your own people want, one question to leave with,
## and for whoever comes back after hours what happened meanwhile. All of it is read from what is there. Kept is only the question that
## was asked last, so that it can be picked up again: GameSession.told["question"]. Words: data/open_ends.json.


static func table() -> Dictionary:
	return Tables.table("open_ends")


static func _said(key: String, more: Dictionary) -> String:
	return str(table()["goals"][key]).format(more)


static func _name(s: GameSession, id: String) -> String:
	var h: HeroData = s.hero(id)
	return h.given_name() if h != null else ""


# ------------------------------------------------------------------ what there is to do

## [{kind, text, who: hero id or "", floor: 0 when it is at home}], what cannot wait first. Never more than three, and each from somebody else.
static func goals(s: GameSession) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	if Taken.is_one(s):
		all.append({"kind": "taken", "text": _said("taken", {"who": s.taken["name"], "floor": s.taken["floor"], "left": Taken.left(s)}), "who": "", "floor": int(s.taken["floor"])})
	for w: Dictionary in s.wishes:
		if s.hero(str(w["who"])) != null:
			all.append({"kind": "wish", "text": _said("own", {"who": _name(s, w["who"]), "what": LastWish.line(s, w["who"])}), "who": w["who"], "floor": int(w["floor"]) if w["kind"] == "floor" else 0})
	if s.lived:
		for q: Dictionary in Errands.open(s):
			all.append({"kind": "errand", "text": Errands.task(s, q), "who": str(q["who"]), "floor": int(q["floor"])})
	for id: String in Saga.running(s):
		if Saga.task(s, id) != "":
			var o: Dictionary = Saga.open(s, id)
			all.append({"kind": "saga", "text": Saga.task(s, id), "who": str(o.get("who", "")), "floor": int(o.get("floor", 0))})
	var eager: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return Ambition.of(s, h) != "")
	eager.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.loyalty > b.loyalty or a.loyalty == b.loyalty and a.hero_id < b.hero_id)
	for h: HeroData in eager:
		all.append({"kind": "own", "text": _said("own", {"who": h.given_name(), "what": Ambition.line(s, h)}), "who": h.hero_id, "floor": 0})
	var out: Array[Dictionary] = []
	for g: Dictionary in all:
		if out.size() < 3 and str(g["text"]) != "" and not out.any(func(o: Dictionary) -> bool: return o["who"] != "" and o["who"] == g["who"]) \
				and (g["floor"] == 0 or SideDoors.is_door(g["floor"]) or int(g["floor"]) <= s.highest_open_floor()):
			out.append(g)
	return out


# ------------------------------------------------------------------ one question to leave with

## [[key, text]], the nearest to the heart first.
static func _questions(s: GameSession) -> Array:
	var out: Array = []
	var ask: Callable = func(key: String, about: String, more: Dictionary) -> void:
		out.append(["%s %s" % [key, about], str(table()["questions"][key]).format(more)])
	if Taken.is_one(s):
		ask.call("taken", str(s.taken["name"]), {"who": s.taken["name"], "floor": s.taken["floor"]})
	for w: Dictionary in s.wishes:
		if s.hero(str(w["who"])) != null:
			ask.call("wish", str(w["who"]), {"who": _name(s, w["who"]), "dead": w["name"]})
	for id: String in s.mourning:
		var whom: Dictionary = s.grief_for.get(id, {})
		if s.hero(id) != null and int(s.mourning[id]) > 0 and str(whom.get("name", "")) != "":
			ask.call("mourns", id, {"who": _name(s, id), "dead": str(whom["name"]).get_slice(" ", 0)})
	for h: HeroData in s.heroes:
		for other: String in s.bonds.feuds_of(h.hero_id):
			if h.hero_id < other and s.hero(other) != null:
				ask.call("feud", h.hero_id, {"who": h.given_name(), "other": _name(s, other)})
	for h: HeroData in s.heroes:
		if PromotionEngine.problem(h, s.citadel.stones) == "":
			ask.call("chamber", h.hero_id, {"who": h.given_name()})
	for f: int in range(s.floors_cleared, 1, -1):
		if Trodden.barred(s, f):
			ask.call("barred", str(f), {"floor": f, "below": f - 1})
			break
	if s.floors_cleared < TowerGenerator.top_floor():
		ask.call("next" if s.floors_cleared > 0 else "first", str(s.floors_cleared), {"floor": s.floors_cleared + 1})
	return out


## Never the one from last time, unless it is the only one. "" when nothing is open.
static func question(s: GameSession) -> String:
	var all: Array = _questions(s)
	if all.is_empty():
		return ""
	var last: String = str((s.told.get("question", {}) as Dictionary).get("about", ""))
	var one: Array = all[0]
	if one[0] == last and all.size() > 1:
		one = all[1]
	s.told["question"] = {"day": s.clock.day(), "times": int((s.told.get("question", {}) as Dictionary).get("times", 0)) + 1, "about": one[0], "text": one[1]}
	return one[1]


static func left_with(s: GameSession) -> String:
	return str((s.told.get("question", {}) as Dictionary).get("text", ""))


# ------------------------------------------------------------------ back again

## Whether somebody was gone for long enough that it is worth a page.
static func worth_it(s: GameSession, hours: int) -> bool:
	return hours > 0 and s.away_minutes >= int(table()["minutes"]) and not s.heroes.is_empty() and s.raid == null and s.decision.is_empty() and s.report.is_empty() and s.trial.is_empty()


## Up to three lines on the hours nobody was here, in the order they happened. Who it is about comes before what it is about.
static func meanwhile(s: GameSession, hours: int) -> Array[String]:
	var from: int = (s.clock.hours - hours) / 24 + 1
	var found: Array = []
	for i: int in s.notes.size():
		var n: Dictionary = s.notes[i]
		if int(str(n["at"]).get_slice(" ", 1)) >= from and not n.get("small", false):
			found.append([Today._weight(n) * 2 + int(s.hero(str(n.get("about", ""))) != null), i, str(n["text"])])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1] > b[1])
	found = found.slice(0, 3)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var out: Array[String] = []
	for f: Array in found:
		var line: String = f[2]
		var end: int = line.find(". ")
		out.append(line.left(end + 1) if line.length() > 90 and end > 24 else line)      # the log has the rest of it
	return out
