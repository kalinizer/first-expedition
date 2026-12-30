class_name Places extends RefCounted
## What a floor to explore used to be, before the Tower had it: a town, a mine, an abbey, how it ended and how long ago, and
## what each of its rooms was for. Put together from the parts in data/places.json by (seed, floor), and never saved.
## It decides the ground plan, what there is to find, and through render/arena/Ruins.gd how it looks.


const MOST: int = 40


static func table() -> Dictionary:
	return Tables.table("places")


static func begin(b: FloorBlueprint, root: int, town: String = "") -> void:
	var t: Dictionary = table()
	var rng: DeterministicStream = DeterministicStream.derive(root, "PLACE", b.floor_number)
	var fit: Dictionary = {}
	for k: String in t["kinds"]:
		var often: int = (t["kinds"][k]["lands"] as Array).count(b.biome_type)
		if often > 0:
			fit[k] = often
	if fit.is_empty():
		fit = {"village": 1}
	var kind: String = _drawn(fit, rng)
	var fate: String = rng.pick((t["fates"] as Dictionary).keys())
	var ages: Dictionary = {}
	for a: String in t["ages"]:
		ages[a] = int(t["ages"][a]["weight"])
	var row: Dictionary = t["kinds"][kind]
	var name: String = str(rng.pick(t["names"]["first"])) + str(rng.pick(t["names"]["middle"])) + str(rng.pick(row["ends"]))
	b.place = {"kind": kind, "fate": fate, "age": _drawn(ages, rng), "walls": rng.pick(row["walls"]), "name": town if town != "" else name}
	b.place["text"] = "%s, %s. %s. %s" % [b.place["name"], row["name"], t["fates"][fate]["text"], t["ages"][b.place["age"]]["text"]]


static func _drawn(weights: Dictionary, rng: DeterministicStream) -> String:
	var all: int = 0
	for k: String in weights:
		all += int(weights[k])
	var at: int = rng.range_i(1, all)
	for k: String in weights:
		at -= int(weights[k])
		if at <= 0:
			return k
	return str(weights.keys()[0])


## A number of the ground plan: the place's own, or the usual one.
static func plan(b: FloorBlueprint, key: String) -> float:
	var own: Dictionary = table()["plans"][table()["kinds"][b.place["kind"]]["plan"]] if not b.place.is_empty() else {}
	return float(own.get(key, Wilds.table()[key]))


static func fate(b: FloorBlueprint) -> Dictionary:
	return table()["fates"][b.place["fate"]]


## What every part was for, for as many as there may be. The same thing twice only once everything else in the place has had its turn.
static func rooms(b: FloorBlueprint, root: int) -> void:
	var rng: DeterministicStream = DeterministicStream.derive(root, "PLACE", -b.floor_number)
	var all: Dictionary = table()["kinds"][b.place["kind"]]["uses"]
	var left: Dictionary = {}
	b.uses.clear()
	for r: int in MOST:
		if left.is_empty():
			left = all.duplicate()
		var u: String = _drawn(left, rng)
		left.erase(u)
		b.uses.append(u)


static func use(b: FloorBlueprint, room: int) -> Dictionary:
	return table()["uses"][b.uses[room]] if room < b.uses.size() else {}
