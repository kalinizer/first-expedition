class_name Custom extends RefCounted
## How a way of fighting outlives whoever found it. A teacher shows it in lessons; and what several people here are sure of
## becomes how things are done in this house, and whoever lives here picks some of it up. What nobody does any more is lost.
## Only the way is passed on. What it cost to learn stays with whoever paid for it: no memory is ever copied.
##   GameSession.evolve["custom"]  "sort/way" -> {value, from, from_id, day}


static func rules() -> Dictionary:
	return Ways.table()["custom"]


## An hour of a lesson, see Masters._teach.
static func lesson(s: GameSession, m: HeroData, p: HeroData) -> void:
	if not Habits.on():
		return
	var best: Dictionary = {}
	for l: Dictionary in Habits.lines(m, 20):
		if l["state"] != "trying" and Habits.fits(p, l["way"]) and absf(l["value"]) >= 0.25 and _open(p, l["sort"], l["way"], float(l["value"]) * float(rules()["share"])):
			best = l
			break
	if not best.is_empty():
		_nudge(s, p, best["sort"], best["way"], float(best["value"]) * float(rules()["share"]), float(rules()["lesson"]), {"taught": m.given_name()})


## Whether there is anything left for them to take over. What they are trying out themselves, gave up, or see the other way stays theirs.
static func _open(h: HeroData, sort: String, way: String, goal: float) -> bool:
	var has: float = Habits.value(h, sort, way)
	return absf(goal) - absf(has) > 0.01 and has * goal >= 0.0 and not (h.habits.get("off", {}) as Dictionary).has(sort + "/" + way) \
		and str((h.habits.get("trying", {}) as Dictionary).get(sort, {}).get("way", "")) != way


static func _nudge(s: GameSession, h: HeroData, sort: String, way: String, goal: float, step: float, why: Dictionary) -> void:
	var from: float = Habits.value(h, sort, way)
	var log: Array = h.habits.get_or_add("log", [])
	var row: Dictionary = {}
	for r: Dictionary in log:
		if r["sort"] == sort and r["way"] == way and r["state"] == "custom" and r["why"].hash() == why.hash():
			row = r
	Habits._put(h, sort, way, from + clampf(goal - from, -step, step))
	if absf(Habits.value(h, sort, way)) < 0.02:       # smaller than anything that is written down: a first step has to be a real one
		Habits._put(h, sort, way, 0.02 * signf(goal))
	if row.is_empty():
		row = {"day": s.clock.day(), "floor": 0, "sort": sort, "way": way, "from": from, "to": from, "why": why, "state": "custom"}
		log.append(row)
		while log.size() > int(Habits.rule("log")):
			log.pop_front()
	row["to"] = Habits.value(h, sort, way)


static func dawn(s: GameSession) -> void:
	if not Habits.on():
		return
	var all: Dictionary = Folk.book(s)["custom"]
	for sort: String in Ways.SORTS:
		for way: String in Ways.table()["heroes"]:
			_day(s, all, sort, way)
	for h: HeroData in s.heroes:
		if Masters.away(s, h):
			continue
		for key: String in all:              # one thing a day
			var goal: float = float(all[key]["value"]) * float(rules()["share"])
			if all[key]["from_id"] != h.hero_id and absf(all[key]["value"]) >= float(rules()["least"]) and Habits.fits(h, key.get_slice("/", 1)) and _open(h, key.get_slice("/", 0), key.get_slice("/", 1), goal):
				_nudge(s, h, key.get_slice("/", 0), key.get_slice("/", 1), goal, float(rules()["teach"]), {"house": all[key]["from"]})
				break


static func _day(s: GameSession, all: Dictionary, sort: String, way: String) -> void:
	var key: String = sort + "/" + way
	var up: Array[HeroData] = []
	var down: Array[HeroData] = []
	for h: HeroData in s.heroes:
		var v: float = Habits.value(h, sort, way)
		if absf(v) >= float(rules()["holds"]) and str((h.habits.get("trying", {}) as Dictionary).get(sort, {}).get("way", "")) != way:
			(up if v > 0.0 else down).append(h)
	var who: Array[HeroData] = up if up.size() >= down.size() else down
	var side: float = 1.0 if who == up else -1.0
	var row: Dictionary = all.get(key, {})
	if who.size() - (down if side > 0.0 else up).size() >= int(rules()["people"]) and (row.is_empty() or float(row["value"]) * side > 0.0):
		var sum: float = 0.0
		for h: HeroData in who:
			sum += Habits.value(h, sort, way)
		if row.is_empty():
			var first: HeroData = _first(who, sort, way)
			row = {"value": 0.0, "from": first.given_name(), "from_id": first.hero_id, "day": s.clock.day()}
			all[key] = row
			s.say("%s began it, and now others do it too: against %s, %s." % [first.given_name(), Habits.sort_text(sort), _to_do(way, side)], "good")
		row["value"] = Habits._round(move_toward(float(row["value"]), sum / who.size(), float(rules()["grow"])))
	elif not row.is_empty() and (up if float(row["value"]) > 0.0 else down).is_empty():      # nobody does it, or they have all come to do the opposite
		row["value"] = Habits._round(move_toward(float(row["value"]), 0.0, float(rules()["fade"])))
		if absf(float(row["value"])) < 0.02:
			all.erase(key)
			s.say("Nobody here fights %s the way %s did any more." % [Habits.sort_text(sort), row["from"]])


static func _to_do(way: String, side: float) -> String:
	return "one " + Habits.way_text(way, side)


## Who had it first, by what is written down about them.
static func _first(who: Array[HeroData], sort: String, way: String) -> HeroData:
	var best: HeroData = who[0]
	var day: int = 1 << 30
	for h: HeroData in who:
		for r: Dictionary in h.habits.get("log", []):
			if r["sort"] == sort and r["way"] == way and r["state"] != "dropped" and r["state"] != "custom" and int(r["day"]) < day:
				day = int(r["day"])
				best = h
	return best


## For the Archive.
static func words(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	var all: Dictionary = s.evolve.get("custom", {})
	for key: String in all:
		var row: Dictionary = all[key]
		if absf(float(row["value"])) < float(rules()["least"]):
			continue
		var here: bool = s.hero(row["from_id"]) != null
		out.append("Against %s, %s. %s began it, about Day %d%s." % [Habits.sort_text(key.get_slice("/", 0)), _to_do(key.get_slice("/", 1), float(row["value"])), row["from"], int(row["day"]), "" if here else ", and is no longer here"])
	return out


static func sound(d: Variant) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in Habits._dict(d):
		var r: Dictionary = Habits._dict(d[key])
		if Habits._key(key) and Habits._number(r.get("value")) and r.get("from") is String and r.get("from_id") is String and Habits._number(r.get("day")):
			out[key] = {"value": Ways.clamped(str(key).get_slice("/", 1), float(r["value"])), "from": r["from"], "from_id": r["from_id"], "day": int(r["day"])}
	return out
