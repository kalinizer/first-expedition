class_name Outland extends RefCounted
## More land. After some floors the people of the base may take in a piece of ground outside the old wall: it costs Gold and work,
## and then the outline of the courtyard is wider there for good. It is ground like any other, to build on and to lay out; or a
## field, a graveyard or a jetty is made of it. CitadelState.land is a list of {way, hours, done, use}: way is the corner of the
## outline in its middle, of the 48 there are (HomePlan.SIDES). Where it may be is the same on every device.

const REACH: int = 4                                            # corners to each side of the middle one
const SHAPE: Array[float] = [1.0, 1.0, 0.96, 0.80, 0.42]         # how far out each goes, of DEEP
const DEEP: float = 8.5
const WARD: int = 0
const CLEAR: float = 4.0                                        # from another ward


static func table() -> Dictionary:
	return Tables.table("outland")


static func uses() -> Dictionary:
	return table()["uses"]


static func read_all(v: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it: Variant in v if v is Array else []:
		if it is Dictionary and it.get("use", "") is String and (it.get("use", "") == "" or uses().has(it["use"])):
			out.append({"way": posmod(int(it.get("way", 0)), HomePlan.SIDES), "hours": float(it.get("hours", 0.0)), "done": bool(it.get("done", false)), "use": it.get("use", "")})
	return out


# ------------------------------------------------------------------ the ground

## The plan with every finished piece in it. The plan itself is shared and stays as it is.
static func over(plan: Dictionary, land: Array) -> Dictionary:
	var won: Array = land.filter(func(l: Dictionary) -> bool: return l["done"])
	if won.is_empty() or plan.is_empty():
		return plan
	var out: Dictionary = plan.duplicate()
	out["outlines"] = (plan["outlines"] as Array).duplicate()
	out["radii"] = (plan["radii"] as Array).duplicate()
	out["cells"] = (plan["cells"] as Dictionary).duplicate()
	out["island"] = (plan["island"] as Dictionary).duplicate()
	var middle: Vector2 = plan["middles"][WARD]
	var limits: Array = plan["island"]["limits"]
	var box: Rect2 = Rect2(limits[0], limits[1], limits[2], limits[3])
	for l: Dictionary in won:
		out["outlines"][WARD] = grown(out["outlines"][WARD], middle, l["way"])
		box = box.expand(out["outlines"][WARD][l["way"]])
		if l["use"] != "":
			out["cells"]["%d/%s" % [WARD, l["use"]]] = _spot(plan, l)
	for p: Vector2 in out["outlines"][WARD]:
		out["radii"][WARD] = maxf(out["radii"][WARD], p.distance_to(middle))
	out["island"]["limits"] = [box.position.x, box.position.y, box.size.x, box.size.y]
	return out


static func grown(line: PackedVector2Array, middle: Vector2, way: int) -> PackedVector2Array:
	var out: PackedVector2Array = line.duplicate()
	for d: int in range(-REACH, REACH + 1):
		var i: int = posmod(way + d, HomePlan.SIDES)
		out[i] = line[i] + (line[i] - middle).normalized() * DEEP * SHAPE[absi(d)]
	return out


## The new ground alone, between the old wall and the new one.
static func piece(line: PackedVector2Array, middle: Vector2, way: int) -> PackedVector2Array:
	var wider: PackedVector2Array = grown(line, middle, way)
	var out: PackedVector2Array = []
	for d: int in range(-REACH - 1, REACH + 2):
		out.append(line[posmod(way + d, HomePlan.SIDES)])
	for d: int in range(REACH, -REACH - 1, -1):
		out.append(wider[posmod(way + d, HomePlan.SIDES)])
	return out


## Where the field, the graves or the planks are on their piece: along the wall, as straight to it as a house may be turned.
static func _spot(plan: Dictionary, l: Dictionary) -> Dictionary:
	var middle: Vector2 = plan["middles"][WARD]
	var at: Vector2 = plan["outlines"][WARD][l["way"]]
	var out: Vector2 = (at - middle).normalized()
	var size: Array = uses()[l["use"]]["size"]
	var deep: float = DEEP - 1.5 - float(size[1]) * 0.5 if planks(l["use"]) else DEEP * 0.5 - 0.6
	var side: float = out.angle() - PI / 2.0                 # how far the wall is turned here, and the nearest quarter of it
	var quarter: int = roundi(side / (PI / 2.0))
	var long: bool = posmod(quarter, 2) == 0
	var it: Dictionary = {"ward": WARD, "at": at + out * deep, "size": Vector2(size[0], size[1]) if long else Vector2(size[1], size[0]),
		"yaw": clampf(-(side - quarter * PI / 2.0), -HomePlan.TURN, HomePlan.TURN), "way": l["way"]}
	var room: PackedVector2Array = HomePlan._grown(grown(plan["outlines"][WARD], middle, l["way"]), -Layout.MARGIN - 0.02)
	for i: int in 20:                                         # a wall runs as it likes: in from it until all of it has room
		if Geometry2D.clip_polygons(Layout.corners(it), room).is_empty():
			break
		it["at"] -= out * 0.25
	return it


static func planks(use: String) -> bool:
	return use in ["jetty", "lookout"]


## Whether a piece may be taken in here: clear of the other wards, of the ways up to them and of the pieces there are.
static func fits(plan: Dictionary, land: Array, way: int) -> bool:
	for l: Dictionary in land:
		var off: int = absi(posmod(int(l["way"]) - way + HomePlan.SIDES / 2, HomePlan.SIDES) - HomePlan.SIDES / 2)
		if off < REACH * 2:
			return false
	var middle: Vector2 = plan["middles"][WARD]
	var new: PackedVector2Array = piece(plan["outlines"][WARD], middle, way)
	var room: PackedVector2Array = Geometry2D.offset_polygon(new, CLEAR)[0]
	for t: int in 3:
		if t != WARD and not Geometry2D.intersect_polygons(room, plan["outlines"][t]).is_empty():
			return false
	for l: Dictionary in plan["links"]:
		if not (l["wards"] as Array).has(WARD) and not (l["wards"] as Array).has(float(WARD)):
			continue
		if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([l["from"], l["to"]]), Geometry2D.offset_polygon(new, 3.0)[0]).is_empty():
			return false
	return true


## The places one can choose from: never more than one in each eighth of the way round, the ones in front first.
static func sides(c: CitadelState) -> Array[int]:
	var plan: Dictionary = HomeDimension.row(c.dimension).get("plan", {})
	var out: Array[int] = []
	if plan.is_empty():
		return out
	for eighth: int in [2, 1, 3, 0, 4, 7, 5, 6]:             # 2 is toward the camera: corner 12 of 48
		for d: int in [0, 1, -1, 2, -2]:
			var way: int = posmod(eighth * 6 + d, HomePlan.SIDES)
			if fits(plan, c.land, way) and out.all(func(o: int) -> bool: return absi(posmod(o - way + 24, 48) - 24) >= 4):
				out.append(way)
				break
	return out


## "in front, on the right" for a corner of the outline.
static func where(way: int) -> String:
	return ["On the right", "In front, on the right", "In front", "In front, on the left", "On the left", "At the back, on the left", "At the back", "At the back, on the right"][posmod(roundi(way / 6.0), 8)]


# ------------------------------------------------------------------ taking it in

static func allowed(s: GameSession) -> int:
	return (table()["floors"] as Array).filter(func(f: float) -> bool: return s.floors_cleared >= int(f)).size()


## The piece they are working on, or {}.
static func site(c: CitadelState) -> Dictionary:
	for l: Dictionary in c.land:
		if not l["done"]:
			return l
	return {}


static func price(c: CitadelState) -> int:
	return int(table()["gold"][mini(c.land.size(), (table()["gold"] as Array).size() - 1)])


static func hours(c: CitadelState, l: Dictionary) -> float:
	return float(table()["hours"][clampi(c.land.find(l), 0, (table()["hours"] as Array).size() - 1)])


## Why no more land can be taken in now, in words, or "".
static func problem(s: GameSession) -> String:
	var c: CitadelState = s.citadel
	if not HomeDimension.planned(c.dimension):
		return "This settlement was laid out by hand and stays as it is"
	if not site(c).is_empty():
		return "They are still at the last piece"
	if c.land.size() >= (table()["floors"] as Array).size() or sides(c).is_empty():
		return "There is no more land round here to take in"
	if c.land.size() >= allowed(s):
		return "Nobody goes outside the wall before Floor %d is cleared" % int(table()["floors"][c.land.size()])
	if not s.crew_job() in ["", "clear"]:
		return "The crew is digging elsewhere. One site at a time"
	if c.gold < price(c):
		return "Needs %d Gold. There is %d" % [price(c), c.gold]
	return ""


static func start(s: GameSession, way: int) -> Dictionary:
	if s.busy() != "":
		return GameSession.no(s.busy())
	var why: String = problem(s)
	if why != "":
		return GameSession.no(why)
	if not sides(s.citadel).has(way):
		return GameSession.no("There is no room there")
	s.citadel.gold -= price(s.citadel)
	s.citadel.land = s.citadel.land + ([{"way": way, "hours": 0.0, "done": false, "use": ""}] as Array[Dictionary])
	_tell(s, table()["begun"])
	return GameSession.OK


## One person, one hour.
static func work(s: GameSession) -> void:
	var l: Dictionary = site(s.citadel)
	if l.is_empty():
		return
	l["hours"] = float(l["hours"]) + 1.0
	if float(l["hours"]) < hours(s.citadel, l):
		return
	l["done"] = true
	s.citadel.land = s.citadel.land.duplicate()
	s.renown += int(Tables.economy("renown_ruin"))
	_tell(s, table()["done"], "good")
	s.crew_home()


## What can still be made of the ground that was won: one of each, and a jetty only where there is water.
static func offers(c: CitadelState) -> Array[String]:
	var out: Array[String] = []
	var wet: bool = water(c)
	for use: String in uses():
		if c.land.any(func(l: Dictionary) -> bool: return l["use"] == use) or use == ("lookout" if wet else "jetty"):
			continue
		out.append(use)
	return out


static func water(c: CitadelState) -> bool:
	return int((HomeDimension.row(c.dimension).get("below", {}) as Dictionary).get("mode", -1)) == 0


## which: of the pieces, in the order they were won.
static func use_problem(s: GameSession, which: int, use: String) -> String:
	var c: CitadelState = s.citadel
	if which < 0 or which >= c.land.size() or not c.land[which]["done"]:
		return "That ground is not ours yet"
	if use == "":
		return "" if c.land[which]["use"] != "" else "It is open ground already"
	if not offers(c).has(use):
		return "There is one already" if uses().has(use) and c.land.any(func(l: Dictionary) -> bool: return l["use"] == use) else "Not here"
	if c.gold < int(uses()[use]["gold"]):
		return "Needs %d Gold. There is %d" % [int(uses()[use]["gold"]), c.gold]
	var there: Dictionary = Layout.over(over(HomeDimension.row(c.dimension)["plan"], c.land.map(func(l: Dictionary) -> Dictionary: return l if l != c.land[which] else l.merged({"use": use}, true))), c.laid)
	var bad: String = Layout.problem(c, there, "%d/%s" % [WARD, use])
	return bad


static func make(s: GameSession, which: int, use: String) -> Dictionary:
	var why: String = use_problem(s, which, use)
	if why != "":
		return GameSession.no(why)
	var c: CitadelState = s.citadel
	if use != "":
		c.gold -= int(uses()[use]["gold"])
	var next: Array[Dictionary] = []
	next.assign(c.land.duplicate(true))
	next[which]["use"] = use
	c.land = next
	Garden.make_way(c)
	if use != "":
		_tell(s, table()["made"][use])
	return GameSession.OK


static func gives(c: CitadelState, what: String) -> float:
	var sum: float = 0.0
	for l: Dictionary in c.land:
		if l["use"] != "":
			sum += float((uses()[l["use"]]["gives"] as Dictionary).get(what, 0.0))
	return sum


static func dawn(s: GameSession) -> void:
	var food: float = gives(s.citadel, "food") * HomeDimension.times(s, "food")
	if food > 0.0 and s.citadel.rations < 60.0:
		Household.put(s, "sacks", food)


static func _tell(s: GameSession, lines: Array, tone: String = "plain") -> void:
	var crew: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station == "dig")
	if crew.is_empty():
		crew = s.heroes
	if crew.is_empty():
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "OUTLAND", s.clock.hours)
	s.say(str(rng.pick(lines)).format({"a": (rng.pick(crew) as HeroData).given_name()}), tone)
