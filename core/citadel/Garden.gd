class_name Garden extends RefCounted
## What the Master laid out between the buildings with a finger: ways, fences, hedges, lamps, benches, flags, flowers. CitadelState
## has them as a list of {kind, ward, line, deg, hue}; line is x and y in centimetres, one after the other, and a thing that is put
## down has one point. Fences stand in people's way and they walk round them, so none may shut anybody in or out. Buildings come
## first: when one is put where something of this lies, it goes.

const EDGE: float = 0.5                    # metres from the wall of the ward
const SNAP: float = 0.8                    # a line that ends this near to another one joins it
const LEAST: float = 0.9                   # the shortest line
const GATE: float = 2.2                    # kept free at the stairs
const SOLID: float = 0.45                  # how near to a fence somebody can stand, see Layout._ground


static func table() -> Dictionary:
	return Tables.table("garden")


static func kinds() -> Dictionary:
	return table()["kinds"]


static func points(item: Dictionary) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var line: Array = item["line"]
	for i: int in range(0, line.size() - 1, 2):
		out.append(Vector2(line[i], line[i + 1]) / 100.0)
	return out


static func thing(kind: String, ward: int, at: PackedVector2Array, deg: int = 0, hue: String = "") -> Dictionary:
	var line: Array = []
	for p: Vector2 in at:
		line.append_array([roundi(p.x * 100.0), roundi(p.y * 100.0)])
	return {"kind": kind, "ward": ward, "line": line, "deg": posmod(deg, 360), "hue": hue}


static func long(item: Dictionary) -> float:
	var at: PackedVector2Array = points(item)
	var sum: float = 0.0
	for i: int in range(1, at.size()):
		sum += at[i].distance_to(at[i - 1])
	return sum


## What came from a save or over the wire, made anew out of what is known. {} when it is not one.
static func read(v: Variant) -> Dictionary:
	if not v is Dictionary or not v.get("kind") is String or not kinds().has(v["kind"]) or not v.get("line") is Array or not v.get("hue", "") is String:
		return {}
	for n: Variant in (v["line"] as Array) + [v.get("ward"), v.get("deg", 0)]:
		if not (n is int or n is float) or not is_finite(float(n)) or absf(float(n)) > 100000.0 or float(n) != floorf(float(n)):
			return {}
	var line: Array = (v["line"] as Array).map(func(n: Variant) -> int: return int(n))
	var ward: int = int(v["ward"])
	var draws: bool = kinds()[v["kind"]].has("draw")
	if ward < 0 or ward > 2 or line.size() % 2 == 1 or line.size() > 80 or (line.size() < 4 if draws else line.size() != 2):
		return {}
	var hue: String = v.get("hue", "")
	if v["kind"] == "trophy":
		if not (table()["trophies"] as Dictionary).has(hue):
			return {}
	elif hue != "" and (not kinds()[v["kind"]].has("hue") or not Dress.rows("colour").has(hue)):
		return {}
	return {"kind": v["kind"], "ward": ward, "line": line, "deg": posmod(int(v.get("deg", 0)), 360), "hue": hue}


static func read_all(v: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for each: Variant in v if v is Array else []:
		var it: Dictionary = read(each)
		if not it.is_empty():
			out.append(it)
	return out


# ------------------------------------------------------------------ clearing the ground

## The first spot that is marked for clearing, as its place in the list, or -1.
static func to_clear(c: CitadelState) -> int:
	for i: int in c.garden.size():
		if c.garden[i]["kind"] == "mark":
			return i
	return -1


static func marks(c: CitadelState) -> int:
	return c.garden.filter(func(i: Dictionary) -> bool: return i["kind"] == "mark").size()


## One person, one hour. What grew, lay or ran there is gone afterwards, and some of it is of use.
static func work(s: GameSession) -> void:
	var i: int = to_clear(s.citadel)
	if i < 0:
		return
	s.citadel.cleared_hours += 1.0
	if s.citadel.cleared_hours < float(table()["clear"]["hours"]):
		return
	s.citadel.cleared_hours = 0.0
	s.citadel.scrap += int(table()["clear"]["scrap"])
	var next: Array[Dictionary] = s.citadel.garden.duplicate(true)
	next[i]["kind"] = "bare"
	s.citadel.garden = next
	if to_clear(s.citadel) < 0:
		s.say(str(table()["clear"]["done"]))
		s.crew_home()


# ------------------------------------------------------------------ may it lie there

## What is wrong with something of this width here, or "". Cheap: it is asked for every centimetre a finger moves.
static func at_fault(c: CitadelState, plan: Dictionary, kind: String, ward: int, p: Vector2) -> String:
	var wide: float = float(kinds()[kind]["wide"])
	if ward < 0 or not Wards.open(c, ward + 1):
		return "That ward is still a ruin" if ward >= 0 else "That is over the edge"
	if not Geometry2D.is_point_in_polygon(p, plan["outlines"][ward]) or _to_edge(plan["outlines"][ward], p) < EDGE + wide:
		return "That is over the edge"
	for shelf: String in ["cells", "plots"]:
		for key: String in plan[shelf]:
			var o: Dictionary = plan[shelf][key]
			if int(o["ward"]) != ward or Layout.yields(c, key) or (p - (o["at"] as Vector2)).length() > (o["size"] as Vector2).length() / 2.0 + wide:
				continue
			if HomePlan._apart(Layout.corners(o), p) < (0.0 if kinds()[kind].has("surface") or kind == "way" else wide) + 0.01:
				return "%s stands there" % Layout.called(c, key)
	if kind in ["way", "mark", "bare"] or kinds()[kind].has("surface"):
		return ""
	if ward == 0 and p.distance_to(plan["lanterns"]) < Layout.LANTERNS + wide:
		return "The lanterns of the dead stand there"
	for l: Dictionary in plan["links"]:
		for e: int in 2:
			if int(l["wards"][e]) == ward and p.distance_to(l[["from", "to"][e]]) < GATE + wide:
				return "It would block the %s" % ("stairs" if l["kind"] == "stairs" else "way up")
	return ""


static func _to_edge(line: PackedVector2Array, p: Vector2) -> float:
	var least: float = INF
	for i: int in line.size():
		least = minf(least, Geometry2D.get_closest_point_to_segment(p, line[i], line[(i + 1) % line.size()]).distance_to(p))
	return least


static func problem(c: CitadelState, plan: Dictionary, item: Dictionary) -> String:
	var at: PackedVector2Array = points(item)
	if at.size() > 1:
		if long(item) < LEAST:
			return "That is too short"
		if long(item) > float(table()["longest"]) + 0.5:
			return "%d metres is the longest in one go" % int(table()["longest"])
	for p: Vector2 in _along(at, 0.4):
		var bad: String = at_fault(c, plan, item["kind"], item["ward"], p)
		if bad != "":
			return bad
	return ""


## Points on a line, no further apart than this.
static func _along(at: PackedVector2Array, step: float) -> PackedVector2Array:
	var out: PackedVector2Array = [at[0]]
	for i: int in range(1, at.size()):
		var n: int = maxi(1, ceili(at[i].distance_to(at[i - 1]) / step))
		for j: int in range(1, n + 1):
			out.append(at[i - 1].lerp(at[i], float(j) / n))
	return out


## The fences of a ward, as pairs of points.
static func bars(list: Array, ward: int) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for item: Dictionary in list:
		if int(item["ward"]) == ward and kinds()[item["kind"]].has("bars"):
			var at: PackedVector2Array = points(item)
			for i: int in range(1, at.size()):
				out.append(PackedVector2Array([at[i - 1], at[i]]))
	return out


## Whether something of the garden lies within this distance: what grew there by itself is gone then.
static func lies(list: Array, ward: int, p: Vector2, r: float) -> bool:
	for item: Dictionary in list:
		if int(item["ward"]) != ward or item["kind"] == "mark":
			continue
		var wide: float = float(kinds()[item["kind"]]["wide"]) + r
		var at: PackedVector2Array = points(item)
		if at.size() == 1 and at[0].distance_to(p) < wide:
			return true
		for i: int in range(1, at.size()):
			if Geometry2D.get_closest_point_to_segment(p, at[i - 1], at[i]).distance_to(p) < wide:
				return true
	return false


## All of it that stands up, and is not just ground to walk on.
static func standing(list: Array) -> Array:
	return list.filter(func(item: Dictionary) -> bool: return not item["kind"] in ["way", "bare", "mark"] and not kinds()[item["kind"]].has("surface"))


## Where people can sit that the Master put there: [ward, place, the way they face]. Two on a bench, four at a table.
static func seats(list: Array) -> Array[Array]:
	var out: Array[Array] = []
	for item: Dictionary in list:
		var turn: float = -deg_to_rad(float(item["deg"]))
		for row: Array in kinds()[item["kind"]].get("seats", []):
			out.append([int(item["ward"]), points(item)[0] + Vector2(row[0], row[1]).rotated(turn), Vector2(0, row[2]).rotated(turn)])
	return out


# ------------------------------------------------------------------ drawing it

## A line as a finger drew it, made into one that somebody would build: few corners, and its ends on those of its neighbours.
static func tidied(list: Array, kind: String, ward: int, drawn: PackedVector2Array) -> Dictionary:
	var at: PackedVector2Array = drawn.duplicate()
	if at.size() < 2:
		return {}
	for i: int in [0, at.size() - 1]:
		at[i] = joined(list, kind, ward, at[i])
	if not kinds()[kind].has("bars") and at.size() > 4:                    # a way may bend
		at = _thin(at, 0.14)
	else:
		at = _thin(at, 0.45)
	return thing(kind, ward, at)


static func joined(list: Array, kind: String, ward: int, p: Vector2) -> Vector2:
	var best: Vector2 = p
	var least: float = SNAP
	for item: Dictionary in list:
		if int(item["ward"]) == ward and item["kind"] == kind:
			var at: PackedVector2Array = points(item)
			for q: Vector2 in [at[0], at[-1]]:
				if q.distance_to(p) < least:
					least = q.distance_to(p)
					best = q
	return best


## Douglas and Peucker: leaves out every corner that is nearer than this to the line without it.
static func _thin(at: PackedVector2Array, least: float) -> PackedVector2Array:
	if at.size() < 3:
		return at
	var far: float = 0.0
	var which: int = 0
	for i: int in range(1, at.size() - 1):
		var d: float = Geometry2D.get_closest_point_to_segment(at[i], at[0], at[-1]).distance_to(at[i])
		if d > far:
			far = d
			which = i
	if far < least:
		return PackedVector2Array([at[0], at[-1]])
	var a: PackedVector2Array = _thin(at.slice(0, which + 1), least)
	a.resize(a.size() - 1)
	a.append_array(_thin(at.slice(which), least))
	return a


# ------------------------------------------------------------------ for good

static func price(item: Dictionary) -> int:
	var gold: float = float(kinds()[item["kind"]]["gold"])
	return roundi(gold * (long(item) if kinds()[item["kind"]].has("draw") else 1.0))


## For everything that is not there yet. What is taken away brings nothing back.
static func cost(was: Array, now: Array) -> int:
	var left: Array = was.duplicate()
	var sum: int = 0
	for item: Dictionary in now:
		var i: int = left.find(item)
		if i >= 0:
			left.remove_at(i)
		else:
			sum += price(item)
	return sum


## What came back from the floors that were cleared and does not stand anywhere yet.
## What the boss of this floor has on it, and what can be put up once the floor is won. "" where there is nothing.
static func prize_of(floor_num: int) -> String:
	for id: String in table()["trophies"]:
		if int(table()["trophies"][id]["floor"]) == floor_num:
			return id
	return ""


static func trophies(cleared: int, list: Array) -> Array:
	return (table()["trophies"] as Dictionary).keys().filter(func(id: String) -> bool:
		return int(table()["trophies"][id]["floor"]) <= cleared and not list.any(func(i: Dictionary) -> bool: return i["kind"] == "trophy" and i["hue"] == id))


static func wrong(c: CitadelState, now: Array, cleared: int) -> String:
	if not HomeDimension.planned(c.dimension):
		return "This settlement was laid out by hand and stays as it is"
	if now.size() > int(table()["most"]):
		return "%d pieces are the most there can be" % int(table()["most"])
	var plan: Dictionary = c.plan().duplicate()
	for item: Dictionary in now:
		if read(item) != item:
			return "Nobody knows what that is"
		if item["kind"] == "bare" and not c.garden.has(item):
			return "Nobody has cleared that yet"
		if item["kind"] == "trophy":
			if int(table()["trophies"][item["hue"]]["floor"]) > cleared or now.filter(func(i: Dictionary) -> bool: return i["hue"] == item["hue"]).size() > 1:
				return "Nobody has brought that back"
		elif item["hue"] != "" and not Dress.offers(c.dimension, "colour").has(item["hue"]):
			return "Nobody here has any of that"
		var bad: String = problem(c, plan, item) if not c.garden.has(item) else ""
		if bad != "":
			return bad
	if cost(c.garden, now) > c.gold:
		return "%d Gold short" % (cost(c.garden, now) - c.gold)
	plan["garden"] = now
	var lost: String = Layout.cut_off(c, plan)
	return "Nobody could walk to %s any more" % lost if lost != "" else ""


static func settle(c: CitadelState, now: Array, cleared: int) -> String:
	var bad: String = wrong(c, now, cleared)
	if bad == "":
		c.gold -= cost(c.garden, now)
		var next: Array[Dictionary] = []
		next.assign(now.duplicate(true))
		c.garden = next
	return bad


## After a building was put somewhere: what lies under it goes, and a fence that would now shut somebody in, the newest first.
static func make_way(c: CitadelState) -> void:
	if c.garden.is_empty():
		return
	var plan: Dictionary = c.plan().duplicate()
	var left: Array[Dictionary] = c.garden.filter(func(item: Dictionary) -> bool: return problem(c, plan, item) == "")
	plan["garden"] = left
	while Layout.cut_off(c, plan) != "":
		var i: int = left.size() - 1
		while i >= 0 and not kinds()[left[i]["kind"]].has("bars"):
			i -= 1
		if i < 0:
			break
		left.remove_at(i)
	if left.size() != c.garden.size():
		c.garden = left
