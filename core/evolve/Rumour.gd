class_name Rumour extends RefCounted
## What the enemies of one player have learned, told to those of another: a code of at most 43 letters, to be sent however you like.
## In it are a number for the Tower, up to five floors and how sure they are of each thing there (see Folk). No name, nothing
## anybody typed, nothing about the house. It is told like news from the next floor: less of it arrives, it fades, and your scouts
## hear of it before anybody goes up. A code can ask for nothing Folk could not have learned here.
##   GameSession.evolve["towers"]  tag -> {day, floors, beaten}

const MARK: String = "TR1-"
const MOST: float = 0.8


static func table() -> Dictionary:
	return Tables.table("rumours")


static func words(key: String) -> String:
	return str(table()["text"][key])


## The number this Tower goes by. It says nothing about the seed.
static func tag(s: GameSession) -> int:
	return DeterministicStream.derive(s.root, "RUMOUR", 0).range_i(1, 0xffffff)


static func called(t: int) -> String:
	return words("name").format({"first": table()["first"][t & 15], "last": table()["last"][(t >> 4) & 15]})


static func _ways() -> Array:
	return ["reach_back", "shield", "pick_off", "break_up", "surround", "keep_off", "nerve"]


# ------------------------------------------------------------------ the code

static func _small(way: String, v: float) -> int:
	return clampi(roundi(v / MOST * 7.0) + 7, 0, 14) if way == "nerve" else clampi(roundi(v / MOST * 15.0), 0, 15)


static func _large(way: String, n: int) -> float:
	return Habits._round((clampi(n, 0, 14) - 7) / 7.0 * MOST if way == "nerve" else n / 15.0 * MOST)


## What they know here, the floors that know most. "" when that is nothing.
static func code(s: GameSession) -> String:
	var floors: Array = []
	for f: String in s.evolve.get("folk", {}):
		var sum: float = 0.0
		for way: String in s.evolve["folk"][f]["ways"]:
			sum += absf(float(s.evolve["folk"][f]["ways"][way]))
		if sum >= float(Folk.rules()["unsure"]):
			floors.append([sum, f.to_int()])
	if floors.is_empty():
		return ""
	floors.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	floors = floors.slice(0, int(table()["most"]))
	var t: int = tag(s)
	var d: PackedByteArray = [t & 255, (t >> 8) & 255, (t >> 16) & 255]
	for row: Array in floors:
		var ways: Dictionary = s.evolve["folk"][str(row[1])]["ways"]
		d.append(row[1])
		var n: Array = _ways().map(func(w: String) -> int: return _small(w, float(ways.get(w, 0.0))))
		for i: int in 4:
			d.append(int(n[i * 2]) * 16 + (int(n[i * 2 + 1]) if i < 3 else 0))
	d.append(Dna._check(d))
	return MARK + Marshalls.raw_to_base64(d).replace("+", "-").replace("/", "_").replace("=", "")


## {tag, floors: floor -> {way: value}}, or {} for anything else.
static func read(text: String) -> Dictionary:
	if not text.begins_with(MARK) or text.length() > 48:
		return {}
	var b: String = text.substr(MARK.length())
	for c: String in b:
		if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_":
			return {}
	if b.length() % 4 == 1:
		return {}
	b = b.replace("-", "+").replace("_", "/")
	while b.length() % 4 != 0:
		b += "="
	var d: PackedByteArray = Marshalls.base64_to_raw(b)
	if d.size() < 9 or (d.size() - 4) % 5 != 0 or (d.size() - 4) / 5 > int(table()["most"]):
		return {}
	var sum: int = d[d.size() - 1]
	d.resize(d.size() - 1)
	if sum != Dna._check(d):
		return {}
	var out: Dictionary = {"tag": d[0] + d[1] * 256 + d[2] * 65536, "floors": {}}
	for at: int in range(3, d.size(), 5):
		if Folk.people_of(d[at]) == "" or (out["floors"] as Dictionary).has(d[at]):
			return {}
		var ways: Dictionary = {}
		for i: int in 7:
			var v: float = _large(_ways()[i], (d[at + 1 + i / 2] >> 4) if i % 2 == 0 else d[at + 1 + i / 2] & 15)
			if v != 0.0:
				ways[_ways()[i]] = v
		Folk._afford(ways)
		out["floors"][d[at]] = ways
	return out


# ------------------------------------------------------------------ hearing it

static func _no(key: String) -> Dictionary:
	return {"ok": false, "reason": words(key)}


## Why they do what they do, said in our words: a code brings none.
static func _what(way: String, v: float) -> String:
	if way == "nerve":
		return "you can be beaten" if v > 0.0 else "you beat them"
	for k: String in Folk.rules()["seen"]:
		if (Folk.rules()["seen"][k]["ways"] as Dictionary).has(way):
			return Folk.rules()["seen"][k]["what"]
	return ""


static func hear(s: GameSession, text: String) -> Dictionary:
	if not Habits.on():
		return _no("off")
	var got: Dictionary = read(text)
	if got.is_empty():
		return _no("bad")
	if got["tag"] == tag(s):
		return _no("own")
	var towers: Dictionary = s.evolve.get("towers", {})
	if towers.values().any(func(r: Dictionary) -> bool: return int(r["day"]) == s.clock.day()):
		return _no("today")
	var folk: Dictionary = (s.evolve.get("folk", {}) as Dictionary).duplicate(true)
	var told: Array[int] = []
	for f: int in got["floors"]:
		var den: Dictionary = folk.get(str(f), {"ways": {}, "why": {}, "fresh": false})
		var before: Dictionary = (den["ways"] as Dictionary).duplicate()
		for way: String in got["floors"][f]:
			var v: float = float(got["floors"][f][way]) * float(table()["told"])
			var has: float = float(den["ways"].get(way, 0.0))
			if v > has and has >= 0.0:           # they pass on what they know, not that they are afraid
				Folk._move(den, way, v - has, {"what": _what(way, v), "by": called(got["tag"]), "many": 1, "day": s.clock.day(), "heard": -1})
		Folk._afford(den["ways"])
		if den["ways"] != before:
			folk[str(f)] = den
			told.append(f)
	if told.is_empty():
		return _no("known")
	told.sort()
	Folk.book(s)["folk"] = folk
	towers = s.evolve["towers"]
	towers.erase(str(got["tag"]))        # the latest word from there, at the end
	towers[str(got["tag"])] = {"day": s.clock.day(), "floors": told, "beaten": [] as Array[int]}
	while towers.size() > int(table()["keep"]):
		towers.erase(towers.keys()[0])
	s.say(words("heard").format({"name": called(got["tag"]), "floors": _list(told)}), "bad")
	return {"ok": true, "reason": ""}


static func _list(floors: Array) -> String:
	return ("Floor " if floors.size() == 1 else "Floors ") + Drill.listed(floors.map(func(f: int) -> String: return str(f)))


## A floor that had been warned, cleared all the same. Asked before they learn anything new.
static func beaten(s: GameSession, sim: CombatSimulator, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if sim.outcome != "clear" or Folk.for_fight(s, floor_num).is_empty():
		return out
	for t: String in s.evolve.get("towers", {}):
		var r: Dictionary = s.evolve["towers"][t]
		if (r["floors"] as Array).has(floor_num) and not (r["beaten"] as Array).has(floor_num):
			r["beaten"].append(floor_num)
			out.append({"id": "", "kind": "folk", "way": "", "sort": "", "line": words("beaten").format({"name": called(t.to_int())})})
	return out


## For the Archive, the latest first.
static func lines(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for t: String in s.evolve.get("towers", {}):
		var r: Dictionary = s.evolve["towers"][t]
		var name: String = called(t.to_int())
		out.push_front(words("line").format({"name": name.left(1).to_upper() + name.substr(1), "day": int(r["day"]), "floors": _list(r["floors"])})
			+ (words("beat").format({"beaten": _list(r["beaten"])}) if not (r["beaten"] as Array).is_empty() else ""))
	return out.slice(0, 5)


static func sound(d: Variant) -> Dictionary:
	var out: Dictionary = {}
	for t: Variant in Habits._dict(d):
		var r: Dictionary = Habits._dict(d[t])
		if not t is String or not (t as String).is_valid_int() or not Habits._number(r.get("day")) or not r.get("floors") is Array or not r.get("beaten") is Array or out.size() >= int(table()["keep"]):
			continue
		var kept: Array = []
		for k: String in ["floors", "beaten"]:
			var row: Array[int] = []
			for f: Variant in r[k]:
				if Habits._number(f) and Folk.people_of(int(f)) != "" and not row.has(int(f)):
					row.append(int(f))
			kept.append(row)
		out[t] = {"day": int(r["day"]), "floors": kept[0], "beaten": kept[1]}
	return out
