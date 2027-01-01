class_name Earlier extends RefCounted
## Houses there were before this one. When somebody begins anew, a few facts about the account that is put away are kept beside the save, and
## now and then the oldest at the fire tells of it as if it were a legend. It gives nothing. Words: data/again.json, "earlier".
##   GameSession.hearth["earlier"]  [{house, floor, people, dead, first, name, last, day, well}], the newest last. "earlier_day": last told

const MOST: int = 4


static func table() -> Dictionary:
	return Tables.table("again")["earlier"]


static func _path(slot: String) -> String:
	return slot + ".earlier"


static func read(slot: String) -> Array:
	if not FileAccess.file_exists(_path(slot)):
		return []
	var j: JSON = JSON.new()
	if j.parse(FileAccess.get_file_as_string(_path(slot))) != OK or not j.data is Array:
		return []
	return (j.data as Array).filter(func(e: Variant) -> bool: return e is Dictionary and e.get("house") is String and e.has_all(["floor", "people", "dead", "first", "name", "last", "day", "well"])).slice(-MOST)


## What there is to say about an account, out of its save, or {} when it had hardly begun.
static func facts(d: Dictionary) -> Dictionary:
	var day: int = int((d["clock"] as Dictionary)["hours"]) / 24 + 1
	var fallen: Array = (d["memorial"] as Dictionary).get("fallen", [])
	if day < 3 or (d["heroes"] as Array).is_empty() and fallen.is_empty():
		return {}
	var house: String = str(d.get("base_name", ""))
	if house == "":
		var home: Variant = d.get("home")
		house = str(home.get("name", "")) if home is Dictionary else ""
	var last: Dictionary = fallen[-1] if not fallen.is_empty() else {}
	return {"house": house if house != "" else "a house without a name", "floor": int(d["floors_cleared"]), "people": (d["heroes"] as Array).size(), "dead": fallen.size(),
		"first": str(fallen[0]["name"]).get_slice(" ", 0) if not fallen.is_empty() else "", "name": str(last.get("name", "")).get_slice(" ", 0), "last": int(last.get("floor", 0)), "day": day,
		"well": bool((d.get("ending", {}) as Dictionary).get("closed", false))}


## Called before a new account takes the slot. Returns everything known of houses before it.
static func keep(slot: String) -> Array:
	var out: Array = read(slot)
	var r: Dictionary = IronmanSerializer.newest(slot)
	if r["status"] == IronmanSerializer.Status.OK:
		var f: Dictionary = facts(r["data"])
		if not f.is_empty():
			out.append(f)
			out = out.slice(-MOST)
			var file: FileAccess = FileAccess.open(_path(slot), FileAccess.WRITE)
			if file != null:
				file.store_string(JSON.stringify(out))
	return out


static func lines(e: Dictionary) -> Array:
	var t: Dictionary = table()
	if bool(e["well"]):
		return t["well"]
	return t["alive"] + (t["dead"] if int(e["dead"]) > 0 else t["none"] if int(e["people"]) == 0 else [])


## In the evening, after it is clear who sits at the fire.
static func hour(s: GameSession) -> void:
	var all: Array = s.hearth.get("earlier", [])
	if all.is_empty() or s.clock.hour_of_day() != 20 or s.clock.day() < int(table()["from_day"]) or s.clock.day() - int(s.hearth.get("earlier_day", -99)) < int(table()["every"]):
		return
	var night: Dictionary = s.hearth.get("night", {})
	if int(night.get("day", 0)) != s.clock.day() or night["kind"] == "song":
		return
	var old: HeroData = null
	for id: String in night["who"]:
		var h: HeroData = s.hero(id)
		if h != null and (old == null or h.age() > old.age()):
			old = h
	if old == null:
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "WORKS", 1000000 + s.clock.hours)
	var e: Dictionary = rng.pick(all)
	var can: Array = lines(e)
	(night["lines"] as Array).push_front({"who": old.hero_id, "text": str(rng.pick(can)).format({"house": e["house"], "floor": e["floor"], "n": e["people"], "dead": e["dead"], "first": e["first"], "name": e["name"], "last": e["last"]})})
	s.hearth["earlier_day"] = s.clock.day()
	s.say(str(table()["say"]).format({"a": old.given_name(), "house": e["house"]}))
