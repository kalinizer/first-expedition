class_name Folk extends RefCounted
## What the peoples of the Tower learn about yours. Only from one of their own who saw it and lived: somebody who ran, whom you
## let go, or who was still standing when you left. Kill every one of them and they know nothing. What one floor knows, the
## floors next to it hear a day later, and less of it. It fades. It changes whom they go for and where they stand, never how
## strong they are, and they can only carry so much of it at once: every answer costs them another one.
##   GameSession.evolve["folk"]  floor -> {ways: {way: value}, why: {way: {what, by, day, heard}}, fresh, form}, form only if they have one, see Stolen


static func rules() -> Dictionary:
	return Ways.table()["folk_learn"]


static func people_of(floor_num: int) -> String:
	for p: String in rules()["peoples"]:
		if floor_num >= int(rules()["peoples"][p][0]) and floor_num <= int(rules()["peoples"][p][1]):
			return p
	return ""


static func _den(s: GameSession, floor_num: int) -> Dictionary:
	return (s.evolve.get("folk", {}) as Dictionary).get(str(floor_num), {})


static func for_fight(s: GameSession, floor_num: int) -> Dictionary:
	return (_den(s, floor_num).get("ways", {}) as Dictionary).duplicate() if Habits.on() else {}


## Who of them can tell the others about it, by name.
static func witnesses(sim: CombatSimulator) -> Array[String]:
	var out: Array[String] = []
	for m: CombatUnit in sim.units:
		if m.team == 1 and not m.dead and not m.hidden and _noticed(sim, m):
			out.append(m.label)
	return out


## A guard nobody woke has nothing to tell.
static func _noticed(sim: CombatSimulator, m: CombatUnit) -> bool:
	return not NightWatch.quiet(sim) or str(m.watch.get("mind", "")) != "calm"


## What there was to notice, each 0 to 1.
static func seen(sim: CombatSimulator) -> Dictionary:
	var harm: float = 0.0
	var shot: float = 0.0
	var art: float = 0.0
	var out: float = 0.0
	var ours: int = 0
	var shields: int = 0
	var dead: Dictionary = {}
	var met: Dictionary = {}
	for u: CombatUnit in sim.units:
		if u.team == 0:
			ours += 1
			out += Lived.total(u, "stepped_out")
			shields += int(u.style == "melee" and u.block > 0.0 and u.lowest > 0.4)
			harm += Lived.total(u, "harm")
			art += Lived.total(u, "art_harm")
			shot += Lived.total(u, "harm") if u.style != "melee" else 0.0
		else:
			var back: bool = Ways.sort_of(u) == Ways.SHOTS
			met[back] = int(met.get(back, 0)) + 1
			dead[back] = int(dead.get(back, 0)) + int(u.dead)
	if harm <= 0.0:
		return {}
	var first: float = float(dead.get(true, 0)) / int(met[true]) - float(dead.get(false, 0)) / int(met[false]) if met.has(true) and met.has(false) else 0.0
	return {"shots": shot / harm, "blades": 1.0 - shot / harm, "arts": art / harm, "steps_out": clampf(out / maxi(1, ours), 0.0, 1.0),
		"back_first": clampf(first, 0.0, 1.0), "shields": float(shields) / maxi(1, ours)}


## What the house and the other side have learned, with every page there is and always in this order: a save must come back byte for byte.
static func book(s: GameSession) -> Dictionary:
	if not (s.evolve.has("v") and s.evolve.has("folk") and s.evolve.has("custom") and s.evolve.has("schools") and s.evolve.has("towers")):
		s.evolve = {"v": int(Ways.table()["version"]), "folk": s.evolve.get("folk", {}), "custom": s.evolve.get("custom", {}), "schools": s.evolve.get("schools", {}), "towers": s.evolve.get("towers", {})}
	return s.evolve


## After a fight. Returns the lines worth telling, for the report.
static func learn(s: GameSession, sim: CombatSimulator, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var who: Array[String] = witnesses(sim)
	if not Habits.on() or who.is_empty() or people_of(floor_num) == "":
		return out
	var saw: Dictionary = seen(sim)
	var folk: Dictionary = book(s)["folk"]
	var den: Dictionary = folk.get_or_add(str(floor_num), {"ways": {}, "why": {}, "fresh": false})
	var ways: Dictionary = den["ways"]
	var before: Dictionary = ways.duplicate()
	for k: String in saw:
		var row: Dictionary = rules()["seen"][k]
		var strong: float = (float(saw[k]) - float(row["over"])) / (1.0 - float(row["over"]))
		for way: String in row["ways"]:
			var step: float = float(rules()["own"]) * float(row["ways"][way]) * (clampf(strong, 0.0, 1.0) if strong > 0.0 else -0.4)
			_move(den, way, step, {"what": row["what"], "by": who[0], "many": who.size(), "day": s.clock.day(), "heard": 0})
	var lost: int = sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead).size()
	var brave: float = float(rules()["nerve"]["killed"]) * lost + (float(rules()["nerve"]["lost"]) if sim.outcome == "clear" else float(rules()["nerve"]["won"]))
	_move(den, "nerve", brave, {"what": "you beat them" if brave < 0.0 else "you can be beaten", "by": who[0], "many": who.size(), "day": s.clock.day(), "heard": 0})
	_afford(ways)
	den["fresh"] = true
	if ways.is_empty():                      # what they saw evens out: nothing to keep, and a save would not keep it
		folk.erase(str(floor_num))
	for way: String in ways:
		if absf(float(ways[way])) >= 0.2 and absf(float(before.get(way, 0.0))) < 0.2:
			out.append({"id": "", "kind": "folk", "way": way, "sort": "", "line": "%s got away, and will talk: %s." % [Tables.a_or_an(who[0]).capitalize() if who.size() == 1 else "Some of them", den["why"][way]["what"]] if sim.outcome == "clear" else
				"%s. They know now that %s." % ["None of yours came back from them" if sim.outcome == "wipe" else "They were still standing when you left", den["why"][way]["what"]]})
			break
	return out


static func _move(den: Dictionary, way: String, by: float, why: Dictionary) -> void:
	var ends: Array = Ways.table()["folk"][way]["ends"]
	var from: float = float(den["ways"].get(way, 0.0))
	var to: float = Habits._round(clampf(from + by, float(ends[0]), float(ends[1])))
	if absf(to) < 0.02:
		den["ways"].erase(way)
		den["why"].erase(way)
		return
	den["ways"][way] = to
	if not why.is_empty() and (absf(to) > absf(from) or from * to < 0.0 or not den["why"].has(way)):
		den["why"][way] = why


## They cannot do everything at once.
static func _afford(ways: Dictionary) -> void:
	var sum: float = 0.0
	for way: String in ways:
		sum += float(ways[way]) if way != "nerve" else 0.0
	var most: float = float(rules()["most"])
	if sum > most:
		for way: String in ways:
			if way != "nerve":
				ways[way] = Habits._round(float(ways[way]) * most / sum)


## Word goes round among them, and what nobody has seen again is forgotten.
static func dawn(s: GameSession) -> void:
	var folk: Dictionary = s.evolve.get("folk", {})
	if folk.is_empty() or not Habits.on():
		return
	var floors: Array = folk.keys()
	floors.sort_custom(func(a: String, b: String) -> bool: return a.to_int() < b.to_int())
	var tell: Array = floors.filter(func(f: String) -> bool: return bool(folk[f]["fresh"]))
	for f: String in floors:
		folk[f]["fresh"] = false
		for way: String in (folk[f]["ways"] as Dictionary).keys():
			_move(folk[f], way, float(folk[f]["ways"][way]) * (float(rules()["fade"]) - 1.0), {})
	for f: String in tell:
		for next: int in [f.to_int() - 1, f.to_int() + 1]:
			if people_of(next) == "" or people_of(next) != people_of(f.to_int()):
				continue
			var den: Dictionary = folk.get_or_add(str(next), {"ways": {}, "why": {}, "fresh": false})
			for way: String in folk[f]["ways"]:
				var heard: float = float(folk[f]["ways"][way]) * float(rules()["told"])
				var has: float = float(den["ways"].get(way, 0.0))
				if absf(heard) > absf(has) and heard * has >= 0.0 and folk[f]["why"].has(way):      # nobody passes on what they cannot say where they have it from
					_move(den, way, heard - has, (folk[f]["why"][way] as Dictionary).merged({"heard": f.to_int()}, true))
			_afford(den["ways"])
	for f: String in folk.keys():
		if (folk[f]["ways"] as Dictionary).is_empty():
			folk.erase(f)


## What your scouts can say about it before anybody goes up: [{text, why, answer, value}], the strongest first.
static func words(s: GameSession, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var den: Dictionary = _den(s, floor_num)
	if not Habits.on():
		return out
	for way: String in den.get("ways", {}):
		var v: float = float(den["ways"][way])
		if absf(v) < float(rules()["unsure"]):
			continue
		var t: Dictionary = Ways.table()["folk"][way]
		var y: Dictionary = den["why"].get(way, {})
		var why: String = ""
		if not y.is_empty():
			why = "On Day %d %s: %s" % [int(y["day"]), "word came from Floor %d" % int(y["heard"]) if int(y["heard"]) > 0 else "word came from %s" % y["by"] if int(y["heard"]) < 0 else "%s saw it" % Tables.a_or_an(str(y["by"])), y["what"]]
		out.append({"way": way, "value": v, "text": t["text"] if v > 0.0 else t["less"], "why": why, "answer": t["answer"] if v > 0.0 else ""})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a["value"]) > absf(b["value"]) or absf(a["value"]) == absf(b["value"]) and a["way"] < b["way"])
	return out


static func sound(d: Variant) -> Dictionary:
	var out: Dictionary = {}
	for f: Variant in Habits._dict(d):
		var from: Dictionary = Habits._dict(d[f])
		if not f is String or people_of(str(f).to_int()) == "":
			continue
		var den: Dictionary = {"ways": {}, "why": {}, "fresh": from.get("fresh", false) is bool and from.get("fresh", false)}
		for way: Variant in Habits._dict(from.get("ways")):
			if way is String and (Ways.table()["folk"] as Dictionary).has(way) and Habits._number(from["ways"][way]):
				den["ways"][way] = Ways.clamped(way, float(from["ways"][way]), "folk")
				var y: Dictionary = Habits._dict(Habits._dict(from.get("why")).get(way))
				if y.get("what") is String and y.get("by") is String and Habits._number(y.get("day")) and Habits._number(y.get("heard")):
					den["why"][way] = {"what": y["what"], "by": y["by"], "many": int(y.get("many", 1)) if Habits._number(y.get("many", 1)) else 1, "day": int(y["day"]), "heard": int(y["heard"])}
		_afford(den["ways"])
		var form: Dictionary = Stolen.sound(from.get("form"))
		if not form.is_empty():
			den["form"] = form
		if not (den["ways"] as Dictionary).is_empty():
			out[f] = den
	return out
