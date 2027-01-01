class_name Neighbours extends RefCounted
## Buildings that help each other because the way between them is short. Only where buildings stand on ground the seed or
## the Master chose; the settlements laid out by hand have no such bonus and never had.

static var _key: String = ""
static var _now: Array[Dictionary] = []


static func pairs() -> Array:
	return Tables.table("adjacency")["pairs"]


## Every pair that is close enough and stands.
static func active(c: CitadelState) -> Array[Dictionary]:
	if not HomeDimension.planned(c.dimension):
		return []
	var key: String = "%s %s %s %s" % [c.dimension, c.plots, c.levels, c.laid]
	if key != _key:                                 # asked for every person every hour, and it changes when something is built
		_key = key
		_now.assign(pairs().filter(func(p: Dictionary) -> bool:
			return c.built(p["a"]) and c.built(p["b"]) and _near(c, c.plots, p)))
	return _now


static func _near(c: CitadelState, spots: Dictionary, p: Dictionary) -> bool:
	return HomePlan.walk(c.plan(), spots, p["a"], p["b"]) <= float(p["within"])


## What this building would gain on this plot, with the ones that are up already.
static func would(c: CitadelState, station: String, plot: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not HomeDimension.planned(c.dimension):
		return out
	var spots: Dictionary = c.plots.duplicate()
	spots[station] = plot
	for p: Dictionary in pairs():
		var other: String = p["b"] if p["a"] == station else p["a"] if p["b"] == station else ""
		if other != "" and c.built(other) and _near(c, spots, p):
			out.append(p)
	return out


## What all of them add of one kind. ward: only those that are for whoever sleeps there.
static func gives(c: CitadelState, what: String, ward: int = 0) -> float:
	var sum: float = Place.gives(c, what, ward) + Outland.gives(c, what)
	for p: Dictionary in active(c):
		if ward == 0 or int(p.get("ward", ward)) == ward:
			sum += float((p["gives"] as Dictionary).get(what, 0.0))
	return sum


## {station: text} for the ones that count now.
static func words(c: CitadelState, station: String) -> PackedStringArray:
	var out: PackedStringArray = Place.words(c, station)
	for p: Dictionary in active(c):
		if station in [p["a"], p["b"]]:
			out.append("Close to the %s: %s." % [CitadelState.rows()[p["b"] if p["a"] == station else p["a"]]["name"], (p["text"] as String).to_lower()])
	return out
