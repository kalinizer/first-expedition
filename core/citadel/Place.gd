class_name Place extends RefCounted
## What it does where things stand: noise beside beds, green before windows, a bench with the sun on it. And what people say about
## it, which is always something that is true of their own bed or their own work. Only where the Master can lay things out.

static var _key: int = 0
static var _now: Array[Dictionary] = []


static func table() -> Dictionary:
	return Tables.table("place")


## Everything that counts now: {id, at: [buildings], text, gives, ward, say}. ward 0 is for everybody.
static func facts(c: CitadelState) -> Array[Dictionary]:
	if not HomeDimension.planned(c.dimension):
		return []
	var key: int = [c.dimension, c.plots, c.levels, c.laid, c.garden].hash()
	if key != _key:                          # asked for everybody every hour
		_key = key
		_now = _find(c)
	return _now


static func _find(c: CitadelState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var plan: Dictionary = c.plan()
	var n: Dictionary = table()["noise"]
	for bed: String in n["in"]:
		var here: Dictionary = _where(c, plan, bed)
		if here.is_empty():
			continue
		for loud: String in n["from"]:
			var there: Dictionary = _where(c, plan, loud)
			if there.is_empty() or int(there["ward"]) != int(here["ward"]) or HomePlan.between(Layout.corners(here), Layout.corners(there)) > float(n["within"]) or _hushed(c, here, there):
				continue
			out.append({"id": "noise", "at": [bed, loud], "ward": int(n["in"][bed]), "gives": {"sleep" if bed != "infirmary" else "cots": float(n["gives"])}, "say": n["say"],
				"text": _big((n["text"] as String).format({"what": n["from"][loud], "n": roundi(-float(n["gives"]) * 100.0)}))})
	for row: Dictionary in table()["comfort"]:
		if row.has("open"):
			if c.garden.any(func(i: Dictionary) -> bool: return (row["of"] as Array).has(i["kind"]) and _sunny(plan, i, float(row["open"]))):
				out.append({"id": row["id"], "at": [], "ward": 0, "gives": row["gives"], "text": row["text"], "say": row["say"]})
			continue
		if not row.has("near"):
			if c.garden.filter(func(i: Dictionary) -> bool: return (row["of"] as Array).has(i["kind"])).size() >= int(row["count"]):
				out.append({"id": row["id"], "at": [], "ward": 0, "gives": row["gives"], "text": row["text"], "say": row["say"]})
			continue
		for near: String in row["near"]:
			var it: Dictionary = _where(c, plan, near)
			if it.is_empty() or _count(c, row, it) < int(row["count"]):
				continue
			out.append({"id": row["id"], "at": [near], "ward": int(row.get("ward", 0)), "gives": row["gives"], "text": row["text"], "say": row["say"]})
			break                                # two yards with flags are not twice as proud
	return out


static func _big(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Where a building that stands is, or {}.
static func _where(c: CitadelState, plan: Dictionary, id: String) -> Dictionary:
	if id != "infirmary" and not c.built(id):
		return {}
	var key: String = Layout.key_of(c, id)
	var it: Dictionary = Layout.spot(plan, key) if key != "" else {}
	return it if not it.is_empty() and Wards.open(c, int(it["ward"]) + 1) else {}


static func _count(c: CitadelState, row: Dictionary, it: Dictionary) -> int:
	var q: PackedVector2Array = Layout.corners(it)
	return c.garden.filter(func(i: Dictionary) -> bool:
		return int(i["ward"]) == int(it["ward"]) and (row["of"] as Array).has(i["kind"]) and Array(Garden.points(i)).any(func(p: Vector2) -> bool: return HomePlan._apart(q, p) <= float(row["within"]))).size()


## A hedge or a wall on the line between the two.
static func _hushed(c: CitadelState, a: Dictionary, b: Dictionary) -> bool:
	var quiet: Array = c.garden.filter(func(i: Dictionary) -> bool: return (table()["noise"]["hush"] as Array).has(i["kind"]))
	return Garden.bars(quiet, a["ward"]).any(func(bar: PackedVector2Array) -> bool: return Geometry2D.segment_intersects_segment(a["at"], b["at"], bar[0], bar[1]) != null)


## Nothing tall toward the side the sun comes from, which is the viewer's.
static func _sunny(plan: Dictionary, item: Dictionary, free: float) -> bool:
	var at: Vector2 = Garden.points(item)[0]
	for shelf: String in ["cells", "plots"]:
		for key: String in plan[shelf]:
			var it: Dictionary = plan[shelf][key]
			if int(it["ward"]) == int(item["ward"]) and not (HomePlan.table()["wards"]["no_walls"] as Array).has(key) and (HomePlan._apart(Layout.corners(it), at + Vector2(0, free / 2.0)) < free / 2.0):
				return false
	return true


## What all of it adds of one kind for whoever sleeps on this ward, see Neighbours.gives().
static func gives(c: CitadelState, what: String, ward: int = 0) -> float:
	var good: float = 0.0
	var bad: float = 0.0
	for f: Dictionary in facts(c):
		if f["ward"] == 0 or ward == 0 or f["ward"] == ward:
			var v: float = float((f["gives"] as Dictionary).get(what, 0.0))
			good += maxf(0.0, v) if what != "grief" else v
			bad += minf(0.0, v) if what != "grief" else 0.0
	return good + maxf(bad, float(table()["noise"]["most"]))


static func words(c: CitadelState, id: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for f: Dictionary in facts(c):
		if (f["at"] as Array).has(id):
			out.append(f["text"] + ".")
	return out


# ------------------------------------------------------------------ what they think of it

## One true thing this person could say about the place today, or "". Most say nothing on most days.
static func over(s: GameSession, h: HeroData) -> String:
	if not HomeDimension.planned(s.citadel.dimension) or h.activity not in ["Rest", "Eat", "Own", "Stroll", "Talk"]:
		return ""
	var rng: DeterministicStream = DeterministicStream.new(DeterministicStream.hash_text("place %s %d" % [h.hero_id, s.clock.day()]))
	if not rng.chance(0.3):
		return ""
	var said: Array = []
	var bed: String = "barracks" if h.terrace == 1 else "quarters" if h.terrace == 3 else ""
	for f: Dictionary in facts(s.citadel):
		if f["id"] == "noise" and (f["at"] as Array).has(h.station):
			continue                             # not from whoever makes it
		if f["ward"] == 0 and f["id"] != "noise" or f["ward"] == h.terrace:
			said.append(rng.pick(f["say"]))
	if bed != "" and h.station != bed and s.citadel.built(h.station):
		var far: float = HomePlan.walk(s.citadel.plan(), s.citadel.plots, bed, h.station)
		for end: String in ["far", "near"]:
			if far != INF and (far > float(table()[end].get("from", INF)) or far < float(table()[end].get("to", 0.0))):
				said.append(_big((rng.pick(table()[end]["say"]) as String).format({"what": "the " + str(CitadelState.rows()[h.station]["name"])})))
	return rng.pick(said) if not said.is_empty() else ""


## Buildings were moved: somebody has something to say about it, once.
static func moved(s: GameSession, before: Dictionary) -> void:
	if s.heroes.is_empty():
		return
	var keys: Array = s.citadel.laid.keys().filter(func(k: String) -> bool: return not before.has(k) or not Layout.same(before[k], s.citadel.laid[k]))
	keys = keys.filter(func(k: String) -> bool: return CitadelState.rows().has(Layout.building(s.citadel, k)))
	if keys.is_empty() or int((s.told.get("moved", {}) as Dictionary).get("day", -9)) == s.clock.day():
		return
	var rng: DeterministicStream = DeterministicStream.new(DeterministicStream.hash_text("moved %d %d %s" % [s.root, s.clock.day(), keys[0]]))
	s.told["moved"] = {"day": s.clock.day(), "times": 1}
	s.say((rng.pick(table()["moved"]) as String).format({"a": (rng.pick(s.heroes) as HeroData).given_name(), "what": CitadelState.rows()[Layout.building(s.citadel, rng.pick(keys))]["name"]}))
