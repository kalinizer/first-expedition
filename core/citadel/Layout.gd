class_name Layout extends RefCounted
## Where the Master has put things. A settlement comes with a plan, see HomePlan; CitadelState.laid says which of its buildings
## stand somewhere else by now: {key: {ward, at, yaw}}. key is a cell of the plan ("1/smithy") or one of its open plots ("2a"),
## which has whatever building stands on it. CitadelState.plan() gives the plan with all of that in it, so that the ways, the
## neighbours and the picture follow without knowing. Only settlements with a plan can be laid out.

const MARGIN: float = 1.2                 # from the wall of a ward. Closer than a seed would put it, not over the edge
const GAP: float = 1.4                    # between two buildings: a lane. The seed leaves 2, see HomePlan.GAP
const LANTERNS: float = 7.7               # the outer ring of them stands at 6.9
const AWAY: int = 3                       # a ward there is not: open ground or flowers there was no room left for
const SOFT: Array[String] = ["0/beds", "1/beds", "2/beds", "0/chat", "0/hearth"]      # makes way when something is put there
const GARDEN: Array[String] = ["0/beds", "1/beds", "2/beds"]                          # and may go altogether
const STEP: float = 0.75                  # metres, one square of the ground people walk on
const TURN_STEP: float = PI / 36.0        # 5 degrees
const KEEP: int = 6                       # layouts to keep
const PACE: float = 1.7                   # metres a second, somebody who is in no hurry
const ALSO: Array[String] = ["infirmary"]                            # has no row of its own in facilities.json


## The plan with what was moved in it. The plan itself is shared and stays as it is.
static func over(plan: Dictionary, laid: Dictionary) -> Dictionary:
	if laid.is_empty() or plan.is_empty():
		return plan
	var out: Dictionary = plan.duplicate()
	for shelf: String in ["cells", "plots"]:
		out[shelf] = (plan[shelf] as Dictionary).duplicate()
		for key: String in laid:
			if (plan[shelf] as Dictionary).has(key) and int(laid[key]["ward"]) == AWAY:
				(out[shelf] as Dictionary).erase(key)
			elif (plan[shelf] as Dictionary).has(key):
				out[shelf][key] = (plan[shelf][key] as Dictionary).merged(laid[key], true)
	return out


## A place as it is kept and sent: to the centimetre and the degree, so that every device has the same.
static func place(ward: int, x: int, y: int, degrees: int) -> Dictionary:
	return {"ward": ward, "at": Vector2(x / 100.0, y / 100.0), "yaw": deg_to_rad(degrees)}


static func rounded(ward: int, at: Vector2, yaw: float) -> Dictionary:
	return place(ward, roundi(at.x * 100.0), roundi(at.y * 100.0), clampi(roundi(rad_to_deg(yaw)), -35, 35))


static func spot(plan: Dictionary, key: String) -> Dictionary:
	return (plan["cells"] as Dictionary).get(key, (plan["plots"] as Dictionary).get(key, {}))


## Everything that can be picked up. What lies under rubble and the lanterns stay.
static func movable(c: CitadelState, in_plan: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	var p: Dictionary = in_plan if not in_plan.is_empty() else c.plan()
	for key: String in (p.get("cells", {}) as Dictionary).keys() + (p.get("plots", {}) as Dictionary).keys():
		if may_move(c, key) and Wards.open(c, int(spot(p, key)["ward"]) + 1):
			out.append(key)
	return out


static func may_move(c: CitadelState, key: String) -> bool:
	if not key.contains("/") or SOFT.has(key):
		return true
	var id: String = key.get_slice("/", 1)
	return CitadelState.rows().has(id) or ALSO.has(id)


## The building on a plot, or "" while it is open ground. A cell is its own building.
static func building(c: CitadelState, key: String) -> String:
	if key.contains("/"):
		return key.get_slice("/", 1)
	var on: Variant = c.plots.find_key(key)
	return str(on) if on != null else ""


## Where a building is in the plan, or "".
static func key_of(c: CitadelState, id: String) -> String:
	if c.plots.has(id):
		return c.plots[id]
	for key: String in c.plan().get("cells", {}):
		if key.get_slice("/", 1) == id:
			return key
	return ""


static func called(c: CitadelState, key: String) -> String:
	var id: String = building(c, key)
	return "open ground" if id == "" else "the cots" if id == "infirmary" else str(CitadelState.rows()[id]["name"]) if CitadelState.rows().has(id) else {"hearth": "the fire", "beds": "the flower bed", "chat": "the benches", "tents": "the tents", "step": "the steps", "field": "the field", "graves": "the graveyard", "jetty": "the jetty", "lookout": "the lookout"}.get(id, "the ruin")


static func _the(name: String) -> String:
	return name if name.begins_with("the ") or name == "open ground" else "the " + name


## The ward this point lies on, or -1.
static func ward_at(plan: Dictionary, at: Vector2) -> int:
	for t: int in 3:
		if Geometry2D.is_point_in_polygon(at, plan["outlines"][t]):
			return t
	return -1


static func corners(it: Dictionary) -> PackedVector2Array:
	return HomePlan.quad(it["at"], it["size"], it["yaw"])


# ------------------------------------------------------------------ may it stand there

## What is wrong with this thing where the plan has it now, in words for the Master, or "". Cheap enough for every frame of a
## finger that moves; whether everybody still gets everywhere is asked by cut_off() when the finger rests.
## but: these do not count.
static func problem(c: CitadelState, plan: Dictionary, key: String, but: Array = []) -> String:
	var it: Dictionary = spot(plan, key)
	var t: int = it["ward"]
	var q: PackedVector2Array = corners(it)
	var inner: PackedVector2Array = HomePlan._grown(plan["outlines"][t], -MARGIN)
	if ward_at(plan, it["at"]) != t or not Geometry2D.clip_polygons(q, inner).is_empty():
		return "It would stand over the edge"
	if not Wards.open(c, t + 1):
		return "That ward is still a ruin"
	if absf(float(it["yaw"])) > HomePlan.TURN + 0.001:
		return "Nobody would find the door"
	var id: String = building(c, key)
	if HomePlan.buildings().has(id) and t + 1 < int(HomePlan.table()["plot_needs"][id][2]):
		return "%s belongs higher up" % called(c, key)
	if t == 0 and HomePlan._apart(q, plan["lanterns"]) < LANTERNS:
		return "The lanterns of the dead stand there"
	for l: Dictionary in plan["links"]:
		for e: int in 2:
			if int(l["wards"][e]) == t and HomePlan._apart(q, l[["from", "to"][e]]) < HomePlan.GATE_CLEAR:
				return "It would block the %s" % ("stairs" if l["kind"] == "stairs" else "way up")
	var open: Array = HomePlan.table()["wards"]["no_walls"]
	for shelf: String in ["cells", "plots"]:
		for other: String in plan[shelf]:
			var o: Dictionary = plan[shelf][other]
			if other == key or int(o["ward"]) != t or but.has(other):
				continue
			var gap: float = HomePlan.TIGHT if open.has(other) or open.has(key) else GAP
			if (it["at"] as Vector2).distance_to(o["at"]) < ((it["size"] as Vector2).length() + (o["size"] as Vector2).length()) / 2.0 + gap \
					and HomePlan.between(corners(o), q) < gap:
				return "Too close to %s" % _the(called(c, other))
	return ""


## Worth knowing, and no reason against it.
static func remark(c: CitadelState, plan: Dictionary, key: String) -> String:
	var things: Dictionary = (plan["cells"] as Dictionary).merged(plan["plots"])
	var quads: Dictionary = {}
	for k: String in things:
		quads[k] = corners(things[k])
	var by: String = HomePlan._hidden(plan, key, things, quads)
	return "" if by == "" else "From here you will not see its door, %s is in front" % ("the wall" if by.begins_with("ward ") else _the(called(c, by)))


## Whether this makes way by itself: ground nobody has built on, flowers, benches, the fire.
static func yields(c: CitadelState, key: String) -> bool:
	return SOFT.has(key) or not key.contains("/") and building(c, key) == ""


## Puts a thing where it is wanted. What yields moves over, or goes when there is no room for it; a building that is in the way
## takes the place this one came from, if it can stand there. Returns {laid, problem, with}: laid is what the layout would be, with
## nothing changed yet, and with is the building it changed places with, or "".
static func put(c: CitadelState, laid: Dictionary, key: String, at: Vector2, yaw: float) -> Dictionary:
	var r: Dictionary = _put(c, laid, key, at, yaw, "")
	if not (r["problem"] as String).begins_with("Too close to"):
		return r
	var p: Dictionary = over(c.seed_plan(), laid)
	for other: String in movable(c, p):
		if other != key and not yields(c, other) and Geometry2D.is_point_in_polygon(at, corners(spot(p, other))):
			var swapped: Dictionary = _put(c, laid, key, spot(p, other)["at"], spot(p, other)["yaw"], other)
			return swapped if swapped["problem"] == "" else r
	return r


static func _put(c: CitadelState, laid: Dictionary, key: String, at: Vector2, yaw: float, other: String) -> Dictionary:
	var base: Dictionary = c.seed_plan()
	var now: Dictionary = laid.duplicate(true)
	var was: Dictionary = spot(over(base, laid), key)
	var t: int = ward_at(base, at)
	now[key] = rounded(t if t >= 0 or was.is_empty() else int(was["ward"]), at, yaw)
	if was.is_empty() and t < 0:
		return {"laid": laid, "problem": "It would stand over the edge", "with": ""}
	if other != "":
		now[other] = rounded(was["ward"], was["at"], was["yaw"])
	var p: Dictionary = over(base, now)
	var soft: Array = ((p["cells"] as Dictionary).keys() + (p["plots"] as Dictionary).keys()).filter(func(k: String) -> bool: return k != key and yields(c, k))
	for k: String in [key] if other == "" else [key, other]:
		var bad: String = problem(c, p, k, soft)
		if bad != "":
			return {"laid": now, "problem": bad, "with": ""}
	for k: String in soft:
		if not [int(now[key]["ward"]), int(now.get(other, now[key])["ward"])].has(int(spot(p, k)["ward"])) or problem(c, p, k) == "" or spot(over(base, laid), k) != spot(p, k):
			continue
		if [key, other].all(func(o: String) -> bool: return o == "" or int(spot(p, o)["ward"]) != int(spot(p, k)["ward"]) or HomePlan.between(corners(spot(p, o)), corners(spot(p, k))) >= (HomePlan.TIGHT if SOFT.has(k) else GAP)):
			continue                            # it stands badly, but not because of this
		var free: Dictionary = _somewhere(c, p, k)
		if free.is_empty() and k.contains("/") and not GARDEN.has(k):
			return {"laid": now, "problem": "Too close to %s" % _the(called(c, k)), "with": ""}
		now[k] = free if not free.is_empty() else place(AWAY, 0, 0, 0)
		p = over(base, now)
	var lost: String = cut_off(c, p)
	return {"laid": now, "problem": "Nobody could walk to %s any more" % lost if lost != "" else "", "with": other}


## The nearest place for something that has to move over, on the ward it was on. {} when there is none.
static func _somewhere(c: CitadelState, plan: Dictionary, key: String) -> Dictionary:
	var it: Dictionary = spot(plan, key)
	var p: Dictionary = plan.duplicate()
	p["plots"] = (plan["plots"] as Dictionary).duplicate()
	for ring: int in range(1, 19):
		for i: int in ring * 6:
			var at: Vector2 = (it["at"] as Vector2) + Vector2.from_angle(TAU * i / (ring * 6.0)) * ring * 1.5
			if ward_at(plan, at) != int(it["ward"]):
				continue
			var there: Dictionary = rounded(it["ward"], at, it["yaw"])
			p["plots"][key] = it.merged(there, true)
			if problem(c, p, key) == "":
				return there
	return {}


# ------------------------------------------------------------------ on foot

## The ground of one ward as squares one can or cannot stand on.
static func _ground(plan: Dictionary, t: int) -> AStarGrid2D:
	var line: PackedVector2Array = HomePlan._grown(plan["outlines"][t], -0.6)
	var box: Rect2 = Rect2(line[0], Vector2.ZERO)
	for p: Vector2 in line:
		box = box.expand(p)
	var g: AStarGrid2D = AStarGrid2D.new()
	var from: Vector2i = Vector2i((box.position / STEP).floor())
	g.region = Rect2i(from, Vector2i((box.end / STEP).ceil()) - from + Vector2i.ONE)
	g.cell_size = Vector2.ONE * STEP
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for y: int in range(g.region.position.y, g.region.end.y):
		for x: int in range(g.region.position.x, g.region.end.x):
			if not Geometry2D.is_point_in_polygon(Vector2(x, y) * STEP, line):
				g.set_point_solid(Vector2i(x, y))
	for shelf: String in ["cells", "plots"]:
		for key: String in plan[shelf]:
			if int(plan[shelf][key]["ward"]) != t or (HomePlan.table()["wards"]["no_walls"] as Array).has(key):
				continue
			var wall: PackedVector2Array = HomePlan._grown(corners(plan[shelf][key]), 0.45)
			var b: Rect2 = Rect2(wall[0], Vector2.ZERO)
			for p: Vector2 in wall:
				b = b.expand(p)
			for y: int in range(floori(b.position.y / STEP), ceili(b.end.y / STEP) + 1):
				for x: int in range(floori(b.position.x / STEP), ceili(b.end.x / STEP) + 1):
					if g.is_in_bounds(x, y) and Geometry2D.is_point_in_polygon(Vector2(x, y) * STEP, wall):
						g.set_point_solid(Vector2i(x, y))
	for bar: PackedVector2Array in Garden.bars(plan.get("garden", []), t):
		var b: Rect2 = Rect2(bar[0], Vector2.ZERO).expand(bar[1]).grow(Garden.SOLID)
		for y: int in range(floori(b.position.y / STEP), ceili(b.end.y / STEP) + 1):
			for x: int in range(floori(b.position.x / STEP), ceili(b.end.x / STEP) + 1):
				var p: Vector2 = Vector2(x, y) * STEP
				if g.is_in_bounds(x, y) and Geometry2D.get_closest_point_to_segment(p, bar[0], bar[1]).distance_to(p) < Garden.SOLID:
					g.set_point_solid(Vector2i(x, y))
	return g


static func _free_near(g: AStarGrid2D, p: Vector2) -> Vector2i:
	var c: Vector2i = Vector2i((p / STEP).round())
	var best: Vector2i = Vector2i.MAX
	var least: float = INF
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			var q: Vector2i = c + Vector2i(x, y)
			var d: float = (Vector2(q) * STEP).distance_to(p)
			if d < least and g.is_in_boundsv(q) and not g.is_point_solid(q):
				least = d
				best = q
	return best


## The first place nobody can walk to any more, by its name, or "". A ruined ward is nobody's concern yet.
static func cut_off(c: CitadelState, plan: Dictionary) -> String:
	for t: int in 3:
		if not Wards.open(c, t + 1):
			continue
		var g: AStarGrid2D = _ground(plan, t)
		var gates: Dictionary = {}
		for l: Dictionary in plan["links"]:
			for e: int in 2:
				if int(l["wards"][e]) == t:
					gates["the stairs" if l["kind"] == "stairs" else "the way up"] = l[["from", "to"][e]]
		var goals: Dictionary = {}
		for shelf: String in ["cells", "plots"]:
			for key: String in plan[shelf]:
				if int(plan[shelf][key]["ward"]) == t and (may_move(c, key)):
					goals[_the(called(c, key))] = HomePlan.door(plan[shelf][key]["at"], plan[shelf][key]["size"], plan[shelf][key]["yaw"])
		goals.merge(gates, true)
		if goals.is_empty():
			continue
		var start: Vector2i = _free_near(g, (gates if not gates.is_empty() else goals).values()[0])
		for name: String in goals:
			var to: Vector2i = _free_near(g, goals[name])
			if start == Vector2i.MAX or to == Vector2i.MAX or start != to and g.get_id_path(start, to).is_empty():
				return name
	return ""


## The way on foot between two things, round what stands in between and over the stairs: corners in metres, each with its ward,
## as Vector3(x, y of the plan, ward). Empty when there is none.
static func way(plan: Dictionary, a: String, b: String) -> Array[Vector3]:
	var from: Dictionary = spot(plan, a)
	var to: Dictionary = spot(plan, b)
	var legs: Array = _legs(plan, HomePlan.door(from["at"], from["size"], from["yaw"]), int(from["ward"]), HomePlan.door(to["at"], to["size"], to["yaw"]), int(to["ward"]), [int(from["ward"])])
	var out: Array[Vector3] = []
	for leg: Array in legs:
		var g: AStarGrid2D = _ground(plan, leg[0])
		var p: Vector2i = _free_near(g, leg[1])
		var q: Vector2i = _free_near(g, leg[2])
		if p == Vector2i.MAX or q == Vector2i.MAX:
			return []
		out.append(Vector3(leg[1].x, leg[1].y, leg[0]))
		for s: Vector2 in _straightened(g, g.get_id_path(p, q)):
			out.append(Vector3(s.x, s.y, leg[0]))
		out.append(Vector3(leg[2].x, leg[2].y, leg[0]))
	return out


## [ward, from, to] for each ward that is crossed, the shortest way.
static func _legs(plan: Dictionary, p: Vector2, at: int, to: Vector2, goal: int, been: Array) -> Array:
	if at == goal:
		return [[at, p, to]]
	var best: Array = []
	var least: float = INF
	for l: Dictionary in plan["links"]:
		for e: int in 2:
			var next: int = int(l["wards"][1 - e])
			if int(l["wards"][e]) != at or been.has(next):
				continue
			var head: Vector2 = l[["to", "from"][e]]
			var rest: Array = _legs(plan, head, next, to, goal, been + [next])
			if rest.is_empty():
				continue
			var all: Array = [[at, p, l[["from", "to"][e]]]] + rest
			var far: float = 0.0
			for i: int in all.size():
				far += (all[i][1] as Vector2).distance_to(all[i][2]) + ((all[i][2] as Vector2).distance_to(all[i + 1][1]) if i + 1 < all.size() else 0.0)
			if far < least:
				least = far
				best = all
	return best


static func _straightened(g: AStarGrid2D, path: Array[Vector2i]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var i: int = 0
	while i < path.size():
		out.append(Vector2(path[i]) * STEP)
		var far: int = i + 1
		for j: int in range(path.size() - 1, i + 1, -1):
			if _sees(g, path[i], path[j]):
				far = j
				break
		i = far
	return out


static func _sees(g: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var n: int = ceili(Vector2(a).distance_to(Vector2(b)) * 2.0)
	for i: int in n + 1:
		if g.is_point_solid(Vector2i(Vector2(a).lerp(Vector2(b), float(i) / n).round())):
			return false
	return true


static func metres(line: Array[Vector3]) -> float:
	var sum: float = 0.0
	for i: int in range(1, line.size()):
		sum += Vector2(line[i].x, line[i].y).distance_to(Vector2(line[i - 1].x, line[i - 1].y))
	return sum


# ------------------------------------------------------------------ for good

## Why this layout cannot be, or "".
static func wrong(c: CitadelState, laid: Dictionary) -> String:
	if not HomeDimension.planned(c.dimension):
		return "This settlement was laid out by hand and stays as it is"
	var base: Dictionary = c.seed_plan()
	var p: Dictionary = over(base, laid)
	for key: String in laid:
		var was: Dictionary = spot(c.plan(), key)
		if (laid[key] as Dictionary).size() != 3 or spot(base, key).is_empty() or not may_move(c, key):
			return "That cannot be moved"
		if int(laid[key]["ward"]) == AWAY:
			if not GARDEN.has(key) and (key.contains("/") or building(c, key) != ""):
				return "That cannot be moved"
			continue
		if not was.is_empty() and same(was, laid[key]):
			continue
		if not was.is_empty() and not Wards.open(c, int(was["ward"]) + 1):
			return "That cannot be moved"
		var bad: String = problem(c, p, key)
		if bad != "":
			return bad
	for key: String in c.laid:                # what goes back to where the seed had it has to have room there
		if not laid.has(key) and problem(c, p, key) != "":
			return problem(c, p, key)
	var lost: String = cut_off(c, p)
	return "Nobody could walk to %s any more" % lost if lost != "" else ""


static func same(a: Dictionary, b: Dictionary) -> bool:
	return int(a["ward"]) == int(b["ward"]) and (a["at"] as Vector2).is_equal_approx(b["at"]) and is_equal_approx(float(a["yaw"]), float(b["yaw"]))


## Makes it so. What stood before is kept for one step back.
static func settle(c: CitadelState, laid: Dictionary) -> String:
	var bad: String = wrong(c, laid)
	if bad == "" and laid != c.laid:
		c.laid_before = c.laid.duplicate(true)
		c.laid = laid.duplicate(true)
		Garden.make_way(c)
	return bad


static func keep(c: CitadelState, name: String) -> String:
	name = name.strip_edges().left(24)
	if name == "":
		return "It needs a name"
	for l: Dictionary in c.layouts:
		if l["name"] == name:
			l["laid"] = c.laid.duplicate(true)
			return ""
	if c.layouts.size() >= KEEP:
		return "%d layouts are kept at most" % KEEP
	c.layouts.append({"name": name, "laid": c.laid.duplicate(true)})
	return ""
