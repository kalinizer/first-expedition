class_name Arcs extends RefCounted
## Which of the many things that happened belong together: a life that is owed, the weapon of a dead friend, the floor where somebody died.
## Reads the deeds, the memories and who carries what, finds the patterns and follows them until they end. It is only shown: nothing in the
## game reads an arc to decide anything, and nothing is rolled. Words and weights in data/arcs.json.
##
## GameSession.mesh: arcs {open: [arc], done: [arc], follow: hero id}
## An arc: {id, a, b: hero ids, names: {a, b}, floor, day, last, deeds: [deed ids it stands on], n, weapon, end: "" or how it came out}


static func table() -> Dictionary:
	return Tables.table("arcs")


static func rules() -> Dictionary:
	return table()["rules"]


static func row(arc: Dictionary) -> Dictionary:
	return table()["arcs"][arc["id"]]


static func open(s: GameSession) -> Array:
	return (s.mesh.get("arcs", {}) as Dictionary).get("open", [])


static func done(s: GameSession) -> Array:
	return (s.mesh.get("arcs", {}) as Dictionary).get("done", [])


## Whose arc it is, or {}.
static func of(s: GameSession, id: String) -> Dictionary:
	for x: Dictionary in open(s):
		if x["a"] == id:
			return x
	return {}


static func followed(s: GameSession) -> String:
	return str((s.mesh.get("arcs", {}) as Dictionary).get("follow", ""))


## One person the Master keeps an eye on: theirs comes first. "" for nobody.
static func follow(s: GameSession, id: String) -> void:
	_own(s)["follow"] = id
	look(s)


static func _own(s: GameSession) -> Dictionary:
	if not s.mesh.has("arcs"):
		s.mesh["arcs"] = {"open": [], "done": [], "follow": ""}
	return s.mesh["arcs"]


# ------------------------------------------------------------------ finding them

## Goes over everything once: what has ended, what has faded, what is new. After a fight and at dawn.
static func look(s: GameSession) -> void:
	if Deeds.all(s).is_empty() and open(s).is_empty() and followed(s) == "":
		return
	var own: Dictionary = _own(s)
	var day: int = s.clock.day()
	for x: Dictionary in (own["open"] as Array).duplicate():
		var end: String = _end(s, x)
		if end == "" and day - int(x["last"]) <= int(row(x)["days"]) and s.hero(x["a"]) != null:
			continue
		(own["open"] as Array).erase(x)
		x["end"] = end
		x["last"] = day
		(own["done"] as Array).append(x)
		if end != "":
			s.say(ending(x), "bad" if end in ["twice", "late"] else "bond")
	while (own["done"] as Array).size() > int(rules()["done_kept"]):
		(own["done"] as Array).pop_front()
	var all: Array[Dictionary] = found(s)
	var mine: String = own["follow"]
	all.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _before(x, y, mine))
	for x: Dictionary in all:
		if not of(s, x["a"]).is_empty() or x["id"] == "back_there" and open(s).any(func(o: Dictionary) -> bool: return o["id"] == "back_there" and o["b"] == x["b"]):
			continue                                        # one of them carries it, not the whole squad
		if (mine == "" or x["a"] != mine) and (open(s) + done(s)).any(func(o: Dictionary) -> bool: return o["id"] == x["id"] and absi(int(x["day"]) - int(o["day"])) < int(row(x).get("rest", 0))):
			continue                                        # people get each other out every other day: not each time is a story
		var full: Array = open(s).filter(func(o: Dictionary) -> bool: return o["id"] == x["id"])      # three of the same would be one story told three times
		if full.size() < int(rules()["of_a_kind"]):
			full = open(s) if open(s).size() >= int(rules()["at_once"]) else []
		if not full.is_empty():
			var least: Dictionary = full[0]              # a heavier one goes before the lightest, which can come back
			for o: Dictionary in full:
				if _before(least, o, mine):
					least = o
			if int(row(x)["weight"]) <= int(row(least)["weight"]) and (mine == "" or x["a"] != mine) or least["a"] == mine and mine != "":
				continue
			(own["open"] as Array).erase(least)
		x["last"] = day
		(own["open"] as Array).append(x)
	(own["open"] as Array).sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _before(x, y, mine))


static func _before(x: Dictionary, y: Dictionary, mine: String) -> bool:
	if mine != "" and (x["a"] == mine) != (y["a"] == mine):
		return x["a"] == mine
	var a: int = int(row(x)["weight"])
	var b: int = int(row(y)["weight"])
	return a > b if a != b else int(x["day"]) > int(y["day"]) if int(x["day"]) != int(y["day"]) else str(x["a"]) + x["id"] < str(y["a"]) + y["id"]


## Every pattern there is now that was not told before.
static func found(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: HeroData in s.heroes:
		if h.inherited() and h.weapon.has("owner"):
			var death: Dictionary = _last(s, "death", h.weapon["owner_id"])
			if not death.is_empty():
				_add(s, out, "their_weapon", h.hero_id, h.weapon["owner_id"], death, {"weapon": str(h.weapon["name"])})
		for m: Dictionary in h.memories:
			if m["kind"] == "saw_die" and not bool(m.get("faced", false)):
				var there: Dictionary = _last(s, "death", str(m["who_id"]))
				if not there.is_empty() and int(there["floor"]) > 0:
					_add(s, out, "back_there", h.hero_id, str(m["who_id"]), there)
			elif m["kind"] == "surpassed" and s.hero(str(m["who_id"])) != null:      # the lessons themselves are over by the next dawn
				_add(s, out, "outgrew", h.hero_id, str(m["who_id"]), {"id": 0, "floor": 0, "day": int(m["day"]), "names": {}})
			elif m["kind"] == "broke_word":
				var word: Dictionary = _deed(s, func(d: Dictionary) -> bool: return d["kind"] == "word_broken" and int(d["day"]) == int(m["day"]))
				if not word.is_empty():
					_add(s, out, "broken_word", h.hero_id, "", word)
	for d: Dictionary in Deeds.all(s):
		match str(d["kind"]):
			"rescue":
				if s.hero(d["who"][0]) != null and s.hero(d["to"][0]) != null and _times(s, d["who"][0], d["to"][0]) > _times(s, d["to"][0], d["who"][0]):
					_add(s, out, "life_owed", d["to"][0], d["who"][0], d)
			"lost", "won":
				var home: Array = d["saw"]
				if home.size() == 1 and (d["who"] as Array).size() >= 3 and int((d["facts"] as Dictionary).get("dead", 0)) >= 2:
					_add(s, out, "only_one", home[0], "", d, {"n": (d["who"] as Array).size()})
				if d["kind"] == "won" and int((d["facts"] as Dictionary).get("dead", 0)) == 0 and float(d["facts"].get("unhurt", 1.0)) <= float(rules()["close_call"]):
					for t: Dictionary in s.bonds.ties:
						if t["type"] == "sworn_enemies" and not t["settled"] and home.has(t["a"]) and home.has(t["b"]):
							_add(s, out, "needed", t["a"], t["b"], d)
	for l: Dictionary in Accounts.list(s):
		if l["state"] == "stands" and str(l["friend"]) != "":
			var about: Dictionary = _last(s, "death", str(l["dead"]))
			_add(s, out, "lie", l["teller"], l["friend"], {"id": int(about.get("id", 0)), "floor": int(l["floor"]), "day": int(l["day"]), "names": {}})
	return out


static func _add(s: GameSession, out: Array[Dictionary], id: String, a: String, b: String, d: Dictionary, more: Dictionary = {}) -> void:
	if s.hero(a) == null or a == b or s.clock.day() - int(d["day"]) > int(table()["arcs"][id]["days"]):
		return
	for x: Dictionary in open(s) + done(s):           # once each, and a pair does not owe each other every week
		if x["id"] == id and x["a"] == a and x["b"] == b and (b != "" or (x["deeds"] as Array).has(d["id"]) or x in open(s)):
			return
	if out.any(func(x: Dictionary) -> bool: return x["id"] == id and x["a"] == a and x["b"] == b):
		return
	out.append({"id": id, "a": a, "b": b, "names": {"a": s.hero(a).given_name(), "b": (d["names"] as Dictionary).get(b, Deeds.name_of(s, b) if b != "" else "")},
		"floor": int(d["floor"]), "day": int(d["day"]), "last": s.clock.day(), "deeds": [d["id"]] if int(d["id"]) > 0 else [], "n": int(more.get("n", 0)), "weapon": str(more.get("weapon", "")), "end": ""})


# ------------------------------------------------------------------ how they come out

## "" while it goes on. Adds the deed that ended it to those it stands on.
static func _end(s: GameSession, x: Dictionary) -> String:
	var a: HeroData = s.hero(x["a"])
	var b: HeroData = s.hero(x["b"]) if x["b"] != "" else null
	if a == null:
		var fell: Dictionary = _last(s, "death", x["a"])
		if fell.is_empty() or x["id"] == "back_there" and int(fell["floor"]) != int(x["floor"]):
			return ""                                       # gone some other way: there is nothing to say about it that is true
		return _by(x, fell, "twice")
	var from: int = 0 if (x["deeds"] as Array).is_empty() else int(x["deeds"][0])
	match str(x["id"]):
		"their_weapon":
			if str(a.weapon.get("owner_id", "")) != x["b"]:
				return "laid_down"
			return _by(x, _deed(s, func(d: Dictionary) -> bool: return d["kind"] == "avenged" and int(d["id"]) > from and d["what"] == x["names"]["b"] and (d["who"] as Array).has(x["a"])), "avenged")
		"back_there":
			return _by(x, _deed(s, func(d: Dictionary) -> bool: return d["kind"] == "won" and int(d["id"]) > from and int(d["floor"]) == int(x["floor"]) and (d["saw"] as Array).has(x["a"])), "faced")
		"only_one":
			return _by(x, _deed(s, func(d: Dictionary) -> bool: return d["kind"] == "won" and int(d["id"]) > from and (d["who"] as Array).has(x["a"]) and (d["who"] as Array).size() >= 3 and int(d["facts"].get("dead", 0)) == 0), "together")
		"life_owed":
			if b == null:
				return _by(x, _last(s, "death", x["b"]), "late")
			return _by(x, _deed(s, func(d: Dictionary) -> bool: return d["kind"] == "rescue" and int(d["id"]) > from and d["who"][0] == x["a"] and d["to"][0] == x["b"]), "paid")
		"lie":
			for l: Dictionary in Accounts.list(s):
				if l["teller"] == x["a"] and l["friend"] == x["b"] and int(l["day"]) == int(x["day"]) and l["state"] in ["confessed", "out"]:
					return "out"
		"broken_word":
			if not a.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "kept_word" and int(m["day"]) > int(x["day"])):
				return ""                                   # a word kept to somebody else does not help them
			return _by(x, _deed(s, func(d: Dictionary) -> bool: return d["kind"] == "word_kept" and int(d["id"]) > from), "kept")
		"needed":
			if b == null:
				return _by(x, _last(s, "death", x["b"]), "late")
			return "" if s.bonds.feuding(x["a"], x["b"]) else "settled"
		"outgrew":
			if b == null:
				return _by(x, _last(s, "death", x["b"]), "late")
	return ""


static func _by(x: Dictionary, d: Dictionary, end: String) -> String:
	if d.is_empty():
		return ""
	(x["deeds"] as Array).append(d["id"])
	return end


static func _deed(s: GameSession, fits: Callable) -> Dictionary:
	var all: Array = Deeds.all(s)
	for i: int in range(all.size() - 1, -1, -1):
		if fits.call(all[i]):
			return all[i]
	return {}


static func _last(s: GameSession, kind: String, who: String) -> Dictionary:
	return _deed(s, func(d: Dictionary) -> bool: return d["kind"] == kind and (d["who"] as Array).has(who))


## How often one got the other out. Paying a debt back is not a new one.
static func _times(s: GameSession, who: String, to: String) -> int:
	return Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] == "rescue" and (d["who"] as Array).has(who) and (d["to"] as Array).has(to)).size()


# ------------------------------------------------------------------ what is said

static func _say(s: GameSession, x: Dictionary, text: String) -> String:
	var ago: int = s.clock.day() - int(x["day"]) if s != null else 0
	return text.format({"a": x["names"]["a"], "b": x["names"]["b"], "floor": x["floor"], "place": SideDoors.name_of(int(x["floor"])) if int(x["floor"]) > 0 else "the base", "n": _count(int(x["n"])),
		"weapon": str(x["weapon"]), "days": "today" if ago <= 0 else "yesterday" if ago == 1 else "%d days ago" % ago})


static func _count(n: int) -> String:
	return ["Nobody", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"][clampi(n, 0, 8)]


static func title(s: GameSession, x: Dictionary) -> String:
	return _say(s, x, row(x)["name"])


static func ending(x: Dictionary) -> String:
	return _say(null, x, str(row(x)["ends"].get(x["end"], "")))


## For their own page: what it is, and how others like it came out.
static func page(s: GameSession, id: String) -> String:
	var x: Dictionary = of(s, id)
	return "" if x.is_empty() else _say(s, x, row(x)["page"][0])


## Who stands at the door and what this floor is to them: {hero, text}, or {}. Only what belongs to this floor or to those who go.
static func door(s: GameSession, squad: Array, floor_num: int) -> Dictionary:
	for x: Dictionary in open(s):
		if not squad.has(x["a"]) or x["id"] == "back_there" and int(x["floor"]) != floor_num or x["id"] in ["needed", "outgrew"] and not squad.has(x["b"]):
			continue
		var ways: Array = row(x)["door"]
		return {"hero": x["a"], "text": _say(s, x, ways[(s.clock.day() + int(x["day"])) % ways.size()]), "arc": x}
	return {}


## What can be shown between people in a fight: [{a, b, words}]. b is "" when the other one is not there.
static func in_fight(s: GameSession, squad: Array, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for x: Dictionary in open(s):
		if squad.has(x["a"]) and str(row(x)["fight"]) != "" and (x["id"] != "back_there" or int(x["floor"]) == floor_num) and (x["id"] != "life_owed" or squad.has(x["b"])):
			out.append({"a": x["a"], "b": x["b"] if squad.has(x["b"]) else "", "words": _say(s, x, row(x)["fight"])})
	return out


## For a grave: what was still open between them and the living, and what ended with them.
static func grave(s: GameSession, id: String) -> String:
	for x: Dictionary in open(s):
		if x["b"] == id:
			return _say(s, x, row(x)["page"][0])
	for i: int in range(done(s).size() - 1, -1, -1):
		var x: Dictionary = done(s)[i]
		if (x["a"] == id or x["b"] == id) and x["end"] != "":
			return ending(x)
	return ""


## Checks the whole thing, for tests: "" or what is wrong.
static func sound(s: GameSession) -> String:
	var seen: Dictionary = {}
	if open(s).size() > int(rules()["at_once"]):
		return "%d open" % open(s).size()
	for x: Dictionary in open(s):
		if seen.has(x["a"]):
			return "two for " + str(x["names"]["a"])
		seen[x["a"]] = true
		if s.hero(x["a"]) == null or x["end"] != "":
			return "open and over: " + str(x["id"])
		for text: String in [title(s, x), page(s, x["a"])]:
			if text.contains("{") or text == "":
				return "not filled in: " + text
	return ""
