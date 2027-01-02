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
	Peoples.built(b, root)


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


## The one thing of this place that stands taller than everything, so that a floor is known by it from afar: {at, form, name},
## or {}. It stands near the goal where nobody can walk, behind it if there is ground for it. Worked out and never saved.
static func landmark(b: FloorBlueprint) -> Dictionary:
	if b.land == null or b.place.is_empty():
		return {}
	var row: Dictionary = table()["landmarks"][b.place["kind"]]
	var l: Country = b.land
	var mid: Vector2 = l.sites[b.goal_room]
	for n: int in 34:                     # behind it or beside it; towards the eye only where there is nothing else
		for side: int in [0, 1, -1, 2, -2, 3, -3] if n < 17 else [4, -4, 5, -5, 6]:
			var at: Vector2 = mid + Vector2.UP.rotated(side * PI / 6.0) * (5 + n % 17)
			if at.x > 2.0 and at.y > 1.0 and at.x < l.size().x - 2.0 and at.y < l.size().y - 2.0 and _stands(l, at):
				return {"at": at, "form": "pillar", "name": Peoples.called(b.place["pillar"])} if b.place.has("pillar") else {"at": at, "form": row["form"], "name": row["name"]}
	return {}


static func _stands(l: Country, at: Vector2) -> bool:
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			if l.walkable(Vector2i(floori(at.x) + x, floori(at.y) + y)):
				return false
	return not l.river.any(func(r: Vector3) -> bool: return at.distance_to(Vector2(r.x, r.y)) < r.z + 1.2)
