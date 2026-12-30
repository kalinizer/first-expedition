class_name Seasons extends RefCounted
## Fourteen days of the account's own calendar with rules of their own and one goal. Words and numbers in data/seasons.json.
##
## A season is asked at dawn and only begins with a yes, so nobody can miss one: the days do not go by while nobody plays, a no costs
## nothing, and what was passed by comes round again. Which one comes next follows from the seed and from what this account has
## had so far. No server and no clock of a device has a say in it.
##
## GameSession.season, every key of it can be missing:
##   now     {id, began: day, and what the season counts: nights, walked | been, dead | names}
##   over    how the last one ended, until the Master has heard it
##   done    [{id, day, how: kept|part|lost, have, of}], the chronicle of them
##   seen    {id: times it was asked}
##   next    the first day on which another one may be asked

const HOW: Array[String] = ["kept", "part", "lost"]
const WALKERS: int = 500                  # numbers of people who stayed, behind those of MoebiusSummoner.CAPTIVES


static func table() -> Dictionary:
	return Tables.table("seasons")


static func row(id: String) -> Dictionary:
	return table()["seasons"][id]


static func words(key: String) -> String:
	return str(table()["text"][key])


static func now(s: GameSession) -> Dictionary:
	return s.season.get("now", {})


static func on(s: GameSession, id: String) -> bool:
	return now(s).get("id", "") == id


## 1 on the day it was begun.
static func day_of(s: GameSession) -> int:
	return s.clock.day() - int(now(s)["began"]) + 1


static func done(s: GameSession) -> Array:
	return s.season.get("done", [])


## How many this account has kept. The one thing about seasons that other people can see.
static func kept(s: GameSession) -> int:
	return done(s).filter(func(d: Dictionary) -> bool: return d["how"] == "kept").size()


## What has to be set again after an account was loaded: hours together count double in the dark.
static func tune(s: GameSession) -> void:
	s.bonds.pace = float(row("dark")["pace"]) if on(s, "dark") else 1.0


static func _list(names: Array) -> String:
	return ", ".join(names) if names.size() <= 6 else "%s and %d more" % [", ".join(names.slice(0, 5)), names.size() - 5]


# ------------------------------------------------------------------ which one, and when

## The next to be asked: whatever came round least often, in an order of the seed's own.
static func next(s: GameSession) -> String:
	var seen: Dictionary = s.season.get("seen", {})
	var best: String = ""
	for id: String in DeterministicStream.derive(s.root, "SEASON", 0).shuffled(table()["order"]):
		if (id != "names" or not _waiting(s).is_empty()) and (best == "" or int(seen.get(id, 0)) < int(seen.get(best, 0))):
			best = id
	return best


## The question for this morning, or {}. Asked only when nothing else is.
static func asks(s: GameSession) -> Dictionary:
	if s.season.has("over"):
		var o: Dictionary = s.season["over"]
		var e: Dictionary = CourtyardEvents._event(null, null, {"name": row(o["id"])["name"], "how": o["text"], "count": s.heroes.size(), "cost": 15 * s.heroes.size()})
		e["id"] = "season_over"
		return e
	if not now(s).is_empty() or s.clock.day() < maxi(int(table()["from_day"]), int(s.season.get("next", 0))) \
			or s.floors_cleared < int(table()["after_floor"]) or s.heroes.size() < int(table()["people"]):
		return {}
	var id: String = next(s)
	var r: Dictionary = row(id)
	var q: Dictionary = CourtyardEvents._event(null, null, {"name": r["name"], "season": id, "begins": r["begins"], "take": r["take"], "goal": r["goal"], "rules": " ".join(rules(id))})
	q["id"] = "season_begins"
	return q


static func answered(s: GameSession, e: Dictionary, decision: Dictionary) -> void:
	match str(e.get("season", "")):
		"take":
			_begin(s, str(decision["values"]["season"]))
		"pass":
			_count(s, str(decision["values"]["season"]))
			s.season["next"] = s.clock.day() + int(table()["passed"])
			s.say(words("passed"))
		"over":
			s.season.erase("over")


static func _count(s: GameSession, id: String) -> void:
	var seen: Dictionary = s.season.get("seen", {})
	seen[id] = int(seen.get(id, 0)) + 1
	s.season["seen"] = seen


static func _begin(s: GameSession, id: String) -> void:
	_count(s, id)
	var n: Dictionary = {"id": id, "began": s.clock.day()}
	match id:
		"road":
			n.merge({"nights": 0, "walked": 0})
		"roll":
			n.merge({"been": {}, "dead": 0})
		"names":
			n["names"] = _waiting(s)
	s.season["now"] = n
	tune(s)
	s.say(words("took").format({"name": row(id)["name"]}), "good")


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	if now(s).is_empty():
		return
	match str(now(s)["id"]):
		"dark":
			for h: HeroData in s.heroes:
				h.add_stress(float(row("dark")["alone" if alone(s, h) else "near"]))
		"road":
			_night(s)
	var day: int = day_of(s)
	if day > int(table()["days"]):
		_end(s)
	elif (table()["remind"] as Array).has(float(day)):
		var m: Dictionary = measure(s)
		if m["how"] != "kept":
			s.say("%s: %s. %s" % [row(now(s)["id"])["name"], progress(s), missing(s)], "plain")


## Somebody is alone when nobody they are close to lives here.
static func alone(s: GameSession, h: HeroData) -> bool:
	return not s.bonds.bonded_partners(h.hero_id).any(func(id: String) -> bool: return s.hero(id) != null)


static func _night(s: GameSession) -> void:
	var r: Dictionary = row("road")
	var n: int = DeterministicStream.derive(s.root, "SEASON", 1000 + s.clock.day()).range_i(int(r["knock"][0]), int(r["knock"][1]))
	var beds: int = maxi(0, s.beds_left())
	var bread: int = maxi(0, floori(s.citadel.rations - s.heroes.size()))
	var took: int = mini(n, mini(beds, bread))
	s.citadel.rations -= took
	var row_of: Dictionary = now(s)
	row_of["nights"] = int(row_of["nights"]) + took
	row_of["walked"] = int(row_of["walked"]) + n - took
	var hungry: bool = took < n and bread < beds
	for h: HeroData in s.heroes:
		h.add_loyalty(float(r["shame"]) if hungry else float(r["glad"]) if took > 0 else 0.0)
	var v: Dictionary = {"n": n, "took": took, "left": n - took}
	s.say((str(r["night" if took > 0 else "night_none"]) + ("" if took == n else str(r["for_bread" if hungry else "for_beds"]))).format(v), "bond" if took == n else "plain")


# ------------------------------------------------------------------ the Tower

## The dead of the Tower who are waiting on a floor somebody can get to, the latest first: [{id, name, floor, home}].
static func _waiting(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(s.memorial.fallen.size() - 1, -1, -1):
		var f: Dictionary = s.memorial.fallen[i]
		if int(f["floor"]) >= 1 and int(f["floor"]) <= s.highest_open_floor() and out.size() < int(row("names")["most"]):
			out.append({"id": f["id"], "name": str(f["name"]).get_slice(" ", 0), "floor": int(f["floor"]), "home": false})
	return out


## Everybody alive who lived here while they did.
static func knew(s: GameSession, dead_id: String) -> Array[HeroData]:
	var day: int = int(s.memorial.of(dead_id).get("day", 0))
	return s.heroes.filter(func(h: HeroData) -> bool: return h.arrived_day <= day)


## Those of them who can still go up.
static func _could_go(s: GameSession, dead_id: String) -> Array[HeroData]:
	return knew(s, dead_id).filter(func(h: HeroData) -> bool: return not Enough.stopped(h))


## Who of a squad can bring a name home: somebody who knew them, or anybody when nobody of those can go any more.
static func _brings(s: GameSession, dead_id: String, squad: Array) -> HeroData:
	var those: Array[HeroData] = _could_go(s, dead_id)
	for id: String in squad:
		if s.hero(id) != null and (those.is_empty() or those.has(s.hero(id))):
			return s.hero(id)
	return null


static func _here(s: GameSession, floor_num: int) -> Array:
	return (now(s).get("names", []) as Array).filter(func(n: Dictionary) -> bool: return not n["home"] and int(n["floor"]) == floor_num)


## What a season makes of the pay of a patrol or a side door. A first clear is never touched: it comes once.
static func pay(s: GameSession, floor_num: int, squad: Array) -> float:
	if on(s, "roll"):
		var been: Dictionary = now(s)["been"]
		var out: float = 1.0
		for id: String in squad:
			var times: int = int(been.get(id, 0))
			out += float(row("roll")["fresh"]) / 100.0 if times == 0 else -float(row("roll")["worn"]) / 100.0 if times >= 2 else 0.0
		return maxf(float(row("roll")["least"]), out)
	if on(s, "names") and not SideDoors.is_door(floor_num) and _here(s, floor_num).is_empty() and measure(s)["how"] != "kept":
		return float(row("names")["elsewhere"])
	return 1.0


## After a fight, with everybody back or buried.
static func after(s: GameSession, r: Dictionary) -> void:
	if on(s, "roll"):
		var n: Dictionary = now(s)
		n["dead"] = int(n["dead"]) + (r["dead"] as Array).size()
		if r["outcome"] == "clear":
			for id: String in r["survivors"]:
				n["been"][id] = int(n["been"].get(id, 0)) + 1
			_said_when_kept(s)
	elif on(s, "names") and r["outcome"] == "clear":
		for name_of: Dictionary in _here(s, int(r["floor"])):
			var who: HeroData = _brings(s, name_of["id"], r["survivors"])
			if who == null:
				continue
			name_of["home"] = true
			for h: HeroData in knew(s, name_of["id"]):
				h.add_stress(float(row("names")["went" if (r["survivors"] as Array).has(h.hero_id) else "knew"]))
				if (s.grief_for.get(h.hero_id, {}) as Dictionary).get("id", "") == name_of["id"]:
					s.mourning.erase(h.hero_id)
					s.grief_for.erase(h.hero_id)
			s.say(str(row("names")["home"]).format({"who": who.given_name(), "dead": name_of["name"]}), "bond")
			_said_when_kept(s)


static func _said_when_kept(s: GameSession) -> void:
	if measure(s)["how"] == "kept" and not now(s).has("told"):
		now(s)["told"] = true
		s.say(words("kept_now"), "good")


## What the page of a floor says about it for this squad, or "".
static func squad_line(s: GameSession, floor_num: int, squad: Array) -> String:
	if squad.is_empty():
		return ""
	if on(s, "roll") and (floor_num <= s.floors_cleared or SideDoors.is_door(floor_num)):
		var fresh: Array = squad.filter(func(id: String) -> bool: return int(now(s)["been"].get(id, 0)) == 0).map(func(id: String) -> String: return s.hero(id).given_name())
		var share: int = roundi(pay(s, floor_num, squad) * 100.0)
		return words("squad_fresh").format({"who": _list(fresh), "pay": share}) if not fresh.is_empty() else words("squad_worn").format({"pay": share}) if share < 100 else ""
	if on(s, "names") and not SideDoors.is_door(floor_num):
		var here: Array = _here(s, floor_num)
		if here.is_empty():
			return words("squad_elsewhere") if floor_num <= s.floors_cleared and pay(s, floor_num, squad) < 1.0 else ""
		var lines: Array[String] = []
		for n: Dictionary in here:
			var who: HeroData = _brings(s, n["id"], squad)
			lines.append(words("squad_name_any" if _could_go(s, n["id"]).is_empty() else "squad_name" if who != null else "squad_name_none").format(
				{"dead": n["name"], "who": who.given_name() if who != null else ""}))
		return " ".join(lines)
	return ""


# ------------------------------------------------------------------ how it stands

## Who the Roll Call asks for: everybody who can go. Not whoever has stopped, came in the last days, or is hurt and has not been.
static func _asked(s: GameSession) -> Array[HeroData]:
	var n: Dictionary = now(s)
	var last: int = int(n["began"]) + int(table()["days"]) - int(row("roll")["late"])
	return s.heroes.filter(func(h: HeroData) -> bool:
		return n["been"].has(h.hero_id) or not Enough.stopped(h) and h.arrived_day < last and h.persistent_injuries.is_empty())


## {have, of, how} as if it ended now.
static func measure(s: GameSession) -> Dictionary:
	var n: Dictionary = now(s)
	var have: int = 0
	var of: int = 0
	var clean: bool = true
	match str(n["id"]):
		"dark":
			of = s.heroes.size()
			have = s.heroes.filter(func(h: HeroData) -> bool: return not alone(s, h)).size()
		"road":
			of = int(row("road")["nights"])
			have = int(n["nights"])
			return {"have": have, "of": of, "how": "kept" if have >= of else "part" if have >= int(row("road")["part_nights"]) else "lost"}
		"roll":
			of = _asked(s).size()
			have = _asked(s).filter(func(h: HeroData) -> bool: return n["been"].has(h.hero_id)).size()
			clean = int(n["dead"]) == 0
		"names":
			of = (n["names"] as Array).size()
			have = (n["names"] as Array).filter(func(x: Dictionary) -> bool: return x["home"]).size()
	return {"have": have, "of": of, "how": "lost" if of == 0 or have < of * float(table()["part"]) else "kept" if have == of and clean else "part"}


static func progress(s: GameSession) -> String:
	var m: Dictionary = measure(s)
	return str(row(now(s)["id"])["count"]).format(m)


## Who or what it still lacks, as a sentence, or "".
static func missing(s: GameSession) -> String:
	var n: Dictionary = now(s)
	var r: Dictionary = row(n["id"])
	var who: Array = _left_out(s)
	if n["id"] == "road":
		return str(r["missing"]).format(n) if int(n["walked"]) > 0 else ""
	return ((str(r["missing"]).format({"who": _list(who)}) if not who.is_empty() else "") + (" " + str(r["dead"]).format(n) if int(n.get("dead", 0)) > 0 else "")).strip_edges()


static func _left_out(s: GameSession) -> Array:
	match str(now(s)["id"]):
		"dark":
			return s.heroes.filter(func(h: HeroData) -> bool: return alone(s, h)).map(func(h: HeroData) -> String: return h.given_name())
		"roll":
			return _asked(s).filter(func(h: HeroData) -> bool: return not now(s)["been"].has(h.hero_id)).map(func(h: HeroData) -> String: return h.given_name())
		"names":
			return (now(s)["names"] as Array).filter(func(x: Dictionary) -> bool: return not x["home"]).map(func(x: Dictionary) -> String: return "%s, Floor %d" % [x["name"], x["floor"]])
	return []


static func rules(id: String) -> Array[String]:
	var out: Array[String] = []
	for line: String in row(id)["rules"]:
		out.append(line.format({"alone": "%+d" % int(row(id).get("alone", 0)), "near": "%+d" % int(row(id).get("near", 0)), "shame": "%+d" % int(row(id).get("shame", 0)),
			"fresh": int(row(id).get("fresh", 0)), "worn": int(row(id).get("worn", 0))}))
	return out


# ------------------------------------------------------------------ the end

static func _end(s: GameSession) -> void:
	var n: Dictionary = now(s)
	var id: String = n["id"]
	var r: Dictionary = row(id)
	var m: Dictionary = measure(s)
	var v: Dictionary = {"have": m["have"], "of": m["of"], "who": _list(_left_out(s)), "walked": n.get("walked", 0)}
	var text: String = str(r["ends"][m["how"]]).format(v)
	if m["how"] == "part" and int(n.get("dead", 0)) > 0:
		text += " " + str(r["dead"]).format(n)
	s.season.erase("now")
	s.season["next"] = s.clock.day() + int(table()["gap"])
	tune(s)
	for h: HeroData in s.heroes:
		h.remember({"kind": "season", "day": s.clock.day(), "who_id": id, "what": r["memory"][m["how"]]})
	if m["how"] == "kept":
		for h: HeroData in s.heroes:
			for k: String in r["all"]:
				h.call("add_" + k, float(r["all"][k]))
		if id == "road":
			text += " " + _somebody_stays(s)
		elif id == "names":
			for name_of: Dictionary in n["names"]:
				Witness.funeral(s, name_of["id"])       # everybody has heard about them now, and will not forget the face so soon
	var rows: Array = done(s)
	rows.append({"id": id, "day": s.clock.day(), "how": m["how"], "have": m["have"], "of": m["of"]})
	if rows.size() > int(table()["kept_rows"]):
		rows.pop_front()
	s.season["done"] = rows
	s.season["over"] = {"id": id, "how": m["how"], "text": text}
	s.say(text, "bond" if m["how"] == "kept" else "plain")


## One of the people from the road does not go on.
static func _somebody_stays(s: GameSession) -> String:
	if s.beds_left() <= 0:
		return str(row("road")["stays_not"])
	var nth: int = done(s).filter(func(d: Dictionary) -> bool: return d["id"] == "road").size()
	var h: HeroData = MoebiusSummoner.captive(DeterministicStream.derive(s.root, "SEASON", 100000 + nth), s.atlas, WALKERS + nth, s.taken_names)
	h.feats.erase("freed")
	h.stress = 25.0
	s.taken_names[h.hero_name + "@" + str(h.home_dimension_id)] = true
	s._welcome(h, false)
	return str(row("road")["stays"]).format({"name": h.hero_name, "given": h.given_name()})


## One line for the chronicle.
static func line(d: Dictionary) -> String:
	return "%s, over on day %d. %s." % [row(d["id"])["name"], int(d["day"]), str(row(d["id"])["count"]).format(d)]


static func how(d: Dictionary) -> String:
	return str(table()["text"]["how"][d["how"]])
