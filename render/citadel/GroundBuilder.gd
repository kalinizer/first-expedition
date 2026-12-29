class_name GroundBuilder extends RefCounted
## The ground of a settlement made for one account (core/world/HomeMaker.gd): floor, edge, what holds it up, what lies
## underneath and round about, and everything between the stations. Nothing has a fixed place. A thing is put down only
## where no station, seat, door or way to the stairs is, because the stairs leave in another direction in every world.
## Scenery that stands outside the wards is in SceneryBuilder. All positions here are in the world, not from a ward.

const SIDES: int = 48
## Tiles that glare when a whole ward is laid with them.
const DIM: Dictionary = {"field_gold": 0.62, "hay": 0.66, "leaf_gold": 0.62, "bone": 0.62, "marble": 0.86, "field_green": 0.85}

static var _roads: Array[Array] = [[], [], []]     # per ward: the ways people take, as pairs of points
static var _taken: Array[Vector3] = []          # x, z and radius of what is kept clear, and of what already stands
static var _rects: Array[Rect2] = []
static var _quads: Array[PackedVector2Array] = []      # the same in a plan, where buildings are turned


static func build(host: Node3D) -> Array[CitadelKit]:
	var row: Dictionary = HomeDimension.row(ThreeTerraceCitadel.dimension)
	var look: Dictionary = row["look"]
	var lamp: Color = Color(row["lamps"][0])
	var rng: DeterministicStream = DeterministicStream.new(int(ThreeTerraceCitadel.variant["scatter"]))
	var out: Array[CitadelKit] = []
	_lay_roads()
	_keep_clear()
	for t: int in 3:
		var k: CitadelKit = CitadelKit.new()
		k.ruin = ThreeTerraceCitadel.ruined(t)
		_floor(k, t, look, lamp, rng)
		_middle(k, t, look, lamp, rng)
		_houses(k, t, look, lamp, rng)
		_plants(k, t, look, rng)
		if k.ruin > 0.0:
			k.lamps.clear()
			k.fires.clear()
			RuinBuilder.ward(k, t)
		out.append(k)
		host.add_child(k.node())
	var under: CitadelKit = CitadelKit.new()
	under.fine = 0.0
	SceneryBuilder.hold(under, look, rng)
	SceneryBuilder.land(under, look, rng)
	SceneryBuilder.scatter(under, look, rng)
	SceneryBuilder.mark(under, look, lamp, rng)
	host.add_child(under.node(false))
	out[0].lamps.append_array(under.lamps)
	out[0].fires.append_array(under.fires)
	var walk: CitadelKit = CitadelKit.new()
	for i: int in ThreeTerraceCitadel.FLIGHTS.size():
		if ThreeTerraceCitadel.way_state(i) == Wards.LOCKED_RUIN:
			RuinBuilder.broken(walk, i, look)
			continue
		if ThreeTerraceCitadel.way_state(i) == Wards.RESTORING:
			RuinBuilder.scaffold(walk, i)
		match ThreeTerraceCitadel.LINK_KIND[i]:
			"stairs":
				IslandBuilder.flight(walk, i, look["wall"])
			_:
				SceneryBuilder.crossing(walk, i, look)
	host.add_child(walk.node())
	out.append(walk)
	return out


# ------------------------------------------------------------------ what is free

static func _keep_clear() -> void:
	_taken.clear()
	_rects.clear()
	_quads.clear()
	for p: Dictionary in ThreeTerraceCitadel.PADS.values():
		_taken.append(Vector3(p["at"].x, p["at"].z, float(p["radius"]) + 0.4))
	for at: Vector3 in ThreeTerraceCitadel.RUINS.values() + ThreeTerraceCitadel.GROUND.values():
		_taken.append(Vector3(at.x, at.z, 2.8))
	for table: Dictionary in [CitadelCrowd.SPOTS, CitadelCrowd.KEEP_SPOTS]:
		for wish: String in table:
			for spot: Array in CitadelCrowd.moved(table, wish):
				_taken.append(Vector3(spot[0].x, spot[0].z, 0.9))
	for at: Vector3 in ThreeTerraceCitadel.EMPTY_BEDS:
		_taken.append(Vector3(at.x, at.z, 1.6))
	_taken.append(Vector3(ThreeTerraceCitadel.LANTERN_PLAZA.x, ThreeTerraceCitadel.LANTERN_PLAZA.y, 8.4))
	for c: Dictionary in ThreeTerraceCitadel._cells:
		var by: Vector3 = ThreeTerraceCitadel._offset[c["ward"]] + c["by"]
		_rects.append(Rect2((c["rect"] as Rect2).position + Vector2(by.x, by.z), (c["rect"] as Rect2).size))
	if ThreeTerraceCitadel.planned():
		for id: String in _things():
			var it: Dictionary = _things()[id]
			_quads.append(HomePlan.quad(it["at"], (it["size"] as Vector2) + Vector2.ONE * 0.4, it["yaw"]))
	for room: Dictionary in ThreeTerraceCitadel.ROOMS:
		if not ThreeTerraceCitadel.planned():
			_rects.append((room["rect"] as Rect2).grow(0.6))
		for d: Vector3 in room["door"]:
			_taken.append(Vector3(d.x, d.z, 1.4))


## Everything the plan has a place for, open plots with it.
static func _things() -> Dictionary:
	return (ThreeTerraceCitadel._plan["cells"] as Dictionary).merged(ThreeTerraceCitadel._plan["plots"])


## Can something this wide stand here on ward t?
static func has_room(p: Vector2, r: float, t: int) -> bool:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var by: Vector2 = p - Vector2(g.x, g.y)
	if by.length() > ThreeTerraceCitadel.edge(t, by) - r - (0.4 if not ThreeTerraceCitadel.planned() else 0.9):
		return false
	for thing: Vector3 in _taken:
		if p.distance_to(Vector2(thing.x, thing.y)) < thing.z + r:
			return false
	for rect: Rect2 in _rects:
		if rect.grow(r).has_point(p):
			return false
	for q: PackedVector2Array in _quads:
		if HomePlan._apart(q, p) < r:
			return false
	for way: PackedVector2Array in _roads[t]:
		if Geometry2D.get_closest_point_to_segment(p, way[0], way[1]).distance_to(p) < r + 1.8:
			return false
	return true


static func _take(p: Vector2, r: float) -> void:
	_taken.append(Vector3(p.x, p.y, r))


## The roads of a ward: from its stairs to every door, the way people walk it, so nothing is ever built across one.
static func _lay_roads() -> void:
	for t: int in 3:
		_roads[t] = []
		var gates: Array[Vector3] = []
		for f: int in ThreeTerraceCitadel.FLIGHTS.size():
			for e: int in 2:
				if ThreeTerraceCitadel.LINKS[f][e] == t:
					var a: Vector3 = ThreeTerraceCitadel.FLIGHTS[f][e]
					var along: Vector3 = (ThreeTerraceCitadel.FLIGHTS[f][1 - e] - a) * Vector3(1, 0, 1)
					gates.append(a - along.normalized() * 1.2)
		var ends: Array[Vector3] = []
		if ThreeTerraceCitadel.planned():
			var things: Dictionary = _things()
			for id: String in things:
				if things[id]["ward"] == t and not (HomePlan.table()["wards"]["no_walls"] as Array).has(id):
					var d: Vector2 = HomePlan.door(things[id]["at"], things[id]["size"], things[id]["yaw"])
					ends.append(Vector3(d.x, ThreeTerraceCitadel.FLOOR[t], d.y))
		for id: String in FacilityBuilder.ON_TERRACE[t] if not ThreeTerraceCitadel.planned() else []:
			var at: Vector3 = ThreeTerraceCitadel.PADS[id]["at"]
			var room: int = ThreeTerraceCitadel._room_of(at)
			ends.append(ThreeTerraceCitadel.ROOMS[room]["door"][0] if room >= 0 else at + Vector3(0, 0, float(ThreeTerraceCitadel.PADS[id]["radius"])))
		if t == 0:
			ends.append(Vector3(ThreeTerraceCitadel.LANTERN_PLAZA.x, ThreeTerraceCitadel.FLOOR[0], ThreeTerraceCitadel.LANTERN_PLAZA.y - 7.0))
		for i: int in range(1, gates.size()):
			_road(t, gates[0], gates[i])
		# Each door joins the nearest road there is already, so that it grows like one, and not like a star
		ends.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.distance_to(gates[0]) < y.distance_to(gates[0]))
		for end: Vector3 in ends:
			var best: Vector3 = gates[0]
			for way: PackedVector2Array in _roads[t]:
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(end.x, end.z), way[0], way[1])
				if q.distance_to(Vector2(end.x, end.z)) < Vector2(best.x - end.x, best.z - end.z).length():
					best = Vector3(q.x, end.y, q.y)
			_road(t, best, end)


static func _road(t: int, from: Vector3, to: Vector3) -> void:
	var p: Vector2 = Vector2(from.x, from.z)
	var round: Array[PackedVector2Array] = []
	if ThreeTerraceCitadel.planned():                 # round the open plots as well: something will stand there
		for id: String in _things():
			var it: Dictionary = _things()[id]
			if it["ward"] == t and not (HomePlan.table()["wards"]["no_walls"] as Array).has(id):
				round.append(HomePlan.quad(it["at"], it["size"], it["yaw"]))
	for s: Vector3 in ThreeTerraceCitadel._between_walls(from, to, round) + ([to] as Array[Vector3]):
		var q: Vector2 = Vector2(s.x, s.z)
		if p.distance_to(q) > 0.3:
			_roads[t].append(PackedVector2Array([p, q]))
		p = q


## What the buildings are made of here.
static func materials() -> Dictionary:
	if not ThreeTerraceCitadel.dimension.begins_with(HomeDimension.OWN):
		return {}
	var look: Dictionary = HomeDimension.row(ThreeTerraceCitadel.dimension)["look"]
	var roof: String = look["house"][1] if look["house"][1] != "roof" else "slate"      # red tiles are how a better building shows
	return {"thatch": roof, "wall": look["house"][0], "moss_wall": look["wall"], "wall_top": look["lip"]}


# ------------------------------------------------------------------ floor and edge

## The outline of a ward: a circle, a polygon round that circle, or a torn edge outside it. Never inside it.
static func outline(t: int, look: Dictionary, more: float = 0.0) -> PackedVector2Array:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var n: int = int(look["sides"][t])
	var out: PackedVector2Array = []
	if ThreeTerraceCitadel.planned():
		for i: int in SIDES + 1:
			var by: Vector2 = ThreeTerraceCitadel.OUTLINE[t][i % SIDES] - Vector2(g.x, g.y)
			out.append(Vector2(g.x, g.y) + by * (1.0 + more / by.length()))
		return out
	for i: int in SIDES + 1:
		var a: float = TAU * i / SIDES
		var r: float = g.z + more
		if n == 0:
			var j: int = i % SIDES
			r += 0.5 + 0.45 * sin(j * 3.7 + t) + 0.35 * sin(j * 1.9 + t * 2.0)
		elif n < 0:                                    # grown, not built: three to five lobes
			r += 1.5 + 1.4 * sin(a * (3 + t) + look["shade"][0] * 40.0) + 0.6 * sin(a * 7.0 + look["shade"][1] * 40.0)
		elif n < SIDES:
			var wedge: float = TAU / n
			r /= cos(fposmod(a, wedge) - wedge / 2.0)
		out.append(Vector2(g.x, g.y) + Vector2.from_angle(a) * r)
	return out


static func _floor(k: CitadelKit, t: int, look: Dictionary, lamp: Color, rng: DeterministicStream) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var c: Vector2 = Vector2(g.x, g.y)
	var y: float = ThreeTerraceCitadel.FLOOR[t]
	var tile: String = look["floor"][t % (look["floor"] as Array).size()]
	var shade: float = float(look["shade"][t]) * float(DIM.get(tile, 1.0))
	var edge: PackedVector2Array = outline(t, look)
	for i: int in range(0, SIDES, 2):
		IslandBuilder._face(k, [Vector3(c.x, y, c.y), Vector3(edge[i].x, y, edge[i].y), Vector3(edge[i + 1].x, y, edge[i + 1].y), Vector3(edge[i + 2].x, y, edge[i + 2].y)],
			Vector3.UP, tile, [c, edge[i], edge[i + 1], edge[i + 2]], shade, shade)
	for i: int in 9:                                   # worn places, so that no floor is one flat picture
		var p: Vector2 = c + Vector2.from_angle(rng.range_f(0, TAU)) * sqrt(rng.range_f(0.05, 0.7)) * g.z * (1.0 if not ThreeTerraceCitadel.planned() else 0.72)
		k.patch(p, rng.range_f(1.0, 2.8), y + 0.012 + i * 0.001, look["floor"][(t + 1 + i % 2) % 3], 300 + i, rng.range_f(0.8, 1.0) * float(DIM.get(look["floor"][(t + 1 + i % 2) % 3], 1.0)))
	if int(look["sides"][t]) > 0:
		var inner: PackedVector2Array = outline(t, look, -2.4)
		IslandBuilder.band(k, inner, outline(t, look, -0.3), y + 0.028, look["path"], 0.92 * float(DIM.get(look["path"], 1.0)))
	var n: int = 0
	for way: PackedVector2Array in _roads[t]:
		n += 1
		_way(k, way[0], way[1], y + 0.034 + n * 0.0012, look["path"])
		IslandBuilder.disc(k, way[1], 1.05, y + 0.0345 + n * 0.0012, look["path"], 1.06 * float(DIM.get(look["path"], 1.0)))
	_edge(k, edge, c, y, look, lamp)


static func _way(k: CitadelKit, a: Vector2, b: Vector2, y: float, tile: String) -> void:
	var side: Vector2 = (b - a).normalized().orthogonal() * 1.1
	IslandBuilder.band(k, PackedVector2Array([a - side, b - side]), PackedVector2Array([a + side, b + side]), y, tile, 1.06 * float(DIM.get(tile, 1.0)))


static func _edge(k: CitadelKit, edge: PackedVector2Array, c: Vector2, y: float, look: Dictionary, lamp: Color) -> void:
	var wall: String = look["wall"]
	var lip: String = look["lip"]
	for i: int in SIDES:
		var p: Vector2 = edge[i]
		var q: Vector2 = edge[i + 1]
		var mid: Vector2 = (p + q) / 2.0
		var out: Vector2 = (mid - c).normalized()
		var wide: float = p.distance_to(q) + 0.08
		var yaw: float = rad_to_deg(atan2(-(q - p).y, (q - p).x))
		k.at(Vector3(mid.x, y - 1.1, mid.y), yaw).box(Vector3.ZERO, Vector3(wide, 1.08, 0.5), wall, lip)
		if IslandBuilder._open(mid):
			continue
		var high: float = IslandBuilder._rise(out, float(look["wall_high"]))
		k.at(Vector3(mid.x, y, mid.y), yaw)
		match look["edge"]:
			"wall":
				k.box(Vector3.ZERO, Vector3(wide, high, 0.6), wall)
				k.box(Vector3(0, high, 0), Vector3(wide, 0.2, 0.85), lip)
			"palisade":
				if out.y > 0.3:
					k.box(Vector3.ZERO, Vector3(wide, 0.8, 0.25), "logs", "planks")
				else:
					k.palisade(Vector3(-wide / 2.0, 0, 0), wide, clampf(high, 1.2, 3.0))
			"hedge":
				k.box(Vector3.ZERO, Vector3(wide, minf(high, 1.7) + 0.12 * (i % 3), 0.9), "leaf" if i % 5 != 0 else "forest", "leaf")
			"fence":
				if i % 2 == 0:
					k.drum(Vector3(-wide / 2.0, 0, 0), 0.14, 0.11, 1.0, "dark_wood", "logs", 6)
				k.box(Vector3(0, 0.72, 0), Vector3(wide, 0.07, 0.07), "rope")
				k.box(Vector3(0, 0.38, 0), Vector3(wide, 0.07, 0.07), "rope")
			"rail":
				for x: float in [-0.33, 0.0, 0.33]:
					k.drum(Vector3(x * wide, 0, 0), 0.13, 0.10, 0.75, lip, "", 6)
				k.box(Vector3(0, 0.75, 0), Vector3(wide, 0.18, 0.4), lip)
			"stones":
				if i % 3 != 2:
					var h: float = high * (0.55 + 0.45 * absf(sin(i * 2.3)))
					k.box(Vector3(0, 0, 0), Vector3(wide * 0.62, h, 0.7), wall, lip)
		k.at(Vector3.ZERO)
		if i % 8 == 4:
			var at: Vector2 = mid - out * 0.9
			DimensionBuilder._post_lamp(k, Vector3(at.x, y, at.y), 1.9, lamp)


# ------------------------------------------------------------------ the thing in the middle of each ward

static func _middle(k: CitadelKit, t: int, look: Dictionary, lamp: Color, rng: DeterministicStream) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var y: float = ThreeTerraceCitadel.FLOOR[t]
	if t == 0:
		_heart(k, ThreeTerraceCitadel.LANTERN_PLAZA, y, look, lamp, rng)
		k.campfire(ThreeTerraceCitadel.moved(Vector3(-5.6, 0, 12.0)))      # where people sit of an evening
		return
	# Straight ahead first, and round the ward from there until there is room
	var from: float = PI / 2.0 if t == 1 else -PI / 2.0
	for i: int in 24:
		var turn: float = from + (1.0 if i % 2 == 0 else -1.0) * ceilf(i / 2.0) * TAU / 24.0
		for reach: float in [0.6, 0.7, 0.5]:
			var p: Vector2 = Vector2(g.x, g.y) + Vector2.from_angle(turn) * g.z * reach
			if not has_room(p, 2.6, t):
				continue
			_take(p, 3.0)
			if t == 1:
				_well(k, Vector3(p.x, y, p.y), look, lamp)
			else:
				_head(k, Vector3(p.x, y, p.y), look, lamp, rng)
			return


## Where the lanterns of the dead stand. They need the outer half of it, so only the middle may rise.
static func _heart(k: CitadelKit, c: Vector2, y: float, look: Dictionary, lamp: Color, rng: DeterministicStream) -> void:
	var at: Vector3 = Vector3(c.x, y, c.y)
	match look["heart"]:
		"pool":
			k.drum(at, 8.1, 8.1, 0.02, look["wall"], "water", 36)
			IslandBuilder.band(k, IslandBuilder.circle(c, 7.7), IslandBuilder.circle(c, 8.3), y + 0.06, look["lip"])
			for i: int in 14:
				var p: Vector2 = c + Vector2.from_angle(rng.range_f(0, TAU)) * rng.range_f(2.0, 7.2)
				k.drum(Vector3(p.x, y + 0.025, p.y), 0.35, 0.35, 0.01, "leaf", "leaf", 7)
			DimensionBuilder._post_lamp(k, at, 2.6, lamp)
		"fire":
			IslandBuilder.plaza(k, c, 7.9, y + 0.05, look["path"], "dark", 0.9)
			k.drum(at, 1.9, 1.6, 0.5, look["wall"], "coal", 10)
			k.drum(at + Vector3(0, 0.5, 0), 1.1, 0.0, 2.4, "flame", "", 7, 1.0)
			k.lamp(at + Vector3(0, 2.4, 0), 13.0, lamp, 2.2, true)
			k.fires.append({"at": at + Vector3(0, 1.8, 0), "kind": "campfire"})
		"garden":
			k.drum(at, 7.9, 7.9, 0.05, look["lip"], "forest", 32)
			for i: int in 40:
				var p: Vector2 = c + Vector2.from_angle(rng.range_f(0, TAU)) * rng.range_f(1.6, 7.4)
				k.drum(Vector3(p.x, y + 0.05, p.y), 0.16, 0.0, 0.3, ["linen", "banner_red", "gold", "banner_blue"][i % 4], "", 5)
			_plant(k, at, look["plant"][0], 2.6, rng)
			k.lamp(at + Vector3(0, 1.6, 0.8), 7.0, lamp, 1.2)
		"mosaic":
			IslandBuilder.plaza(k, c, 7.9, y + 0.05, "marble", "gold", 0.95)
			for i: int in 8:
				var p: Vector2 = c + Vector2.from_angle(TAU * i / 8.0) * 3.9
				k.drum(Vector3(p.x, y + 0.07, p.y), 0.7, 0.7, 0.01, "slate", "slate" if i % 2 == 0 else "gold", 10)
			IslandBuilder.shrine(k, at, 1.4)
		"sand":
			IslandBuilder.disc(k, c, 7.9, y + 0.045, "bone", 0.68)
			for r: float in [2.2, 2.9, 3.6, 4.3, 6.1, 7.4]:
				IslandBuilder.band(k, IslandBuilder.circle(c, r), IslandBuilder.circle(c, r + 0.12), y + 0.055, "path", 0.85)
			k.rock(at, 1.3, 71)
			k.rock(at + Vector3(1.4, 0, 0.5), 0.6, 72)
			k.lamp(at + Vector3(0, 1.8, 0.6), 7.0, lamp, 1.2)
		"runes":
			IslandBuilder.plaza(k, c, 7.9, y + 0.05, look["wall"], "crystal", 0.8)
			for i: int in 6:
				var p: Vector2 = c + Vector2.from_angle(TAU * (i + 0.5) / 6.0) * 1.7
				k.box(Vector3(p.x, y, p.y), Vector3(0.45, 1.3 if sin(TAU * (i + 0.5) / 6.0) > 0.0 else 2.4, 0.45), "slate", "crystal")
			k.drum(at + Vector3(0, 0.9, 0), 0.0, 0.42, 0.6, "crystal", "", 6, 0.8)
			k.drum(at + Vector3(0, 1.5, 0), 0.42, 0.0, 0.8, "crystal", "", 6, 0.8)
			k.lamp(at + Vector3(0, 1.6, 0), 9.0, lamp, 1.6, true)


static func _well(k: CitadelKit, p: Vector3, look: Dictionary, lamp: Color) -> void:
	match look["well"]:
		"cistern":
			k.drum(p, 2.1, 2.1, 0.7, look["wall"], "water", 14)
		"pit":
			k.drum(p, 1.7, 1.5, 0.6, look["wall"], "coal", 12)
			k.brazier(p + Vector3(0, 0.5, 0), 1.3)
		"statue":
			SceneryBuilder.figure(k, p, 2.8, look["wall"])
		"crystal":
			for i: int in 5:
				var a: float = TAU * i / 5.0
				k.drum(p + Vector3(cos(a), 0, sin(a)) * 0.8, 0.4, 0.0, 1.2 + 0.5 * (i % 3), "crystal", "", 5, 0.5)
			k.lamp(p + Vector3(0, 1.4, 0.6), 6.0, lamp, 1.2)
		"planter":
			k.drum(p, 2.0, 2.1, 0.6, look["wall"], "fresh_earth", 8)
			_plant(k, p + Vector3(0, 0.6, 0), look["plant"][-1], 2.4, DeterministicStream.new(9))


static func _head(k: CitadelKit, p: Vector3, look: Dictionary, lamp: Color, rng: DeterministicStream) -> void:
	match look["head"]:
		"bell":
			for x: float in [-1.8, 1.8]:
				for z: float in [-1.4, 1.4]:
					k.drum(p + Vector3(x, 0, z), 0.28, 0.22, 3.4, "dark_wood", "", 8)
			k.tent(p + Vector3(0, 3.3, 0), 5.0, 4.0, 1.9, look["house"][1])
			k.drum(p + Vector3(0, 1.6, 0), 1.0, 0.4, 1.4, "gold", "gold", 12)
		"fire":
			k.drum(p, 2.2, 1.7, 1.2, look["wall"], "coal", 9)
			k.drum(p + Vector3(0, 1.2, 0), 1.1, 0.0, 2.8, "flame", "", 7, 1.0)
		"stone":
			k.box(p, Vector3(2.4, 0.5, 2.0), look["wall"], look["lip"])
			k.box(p + Vector3(0, 0.5, 0), Vector3(1.5, 4.2, 0.8), look["wall"], look["lip"])
			k.box(p + Vector3(0, 2.4, 0.42), Vector3(0.7, 1.1, 0.06), "rune")
		"crystals":
			k.drum(p, 0.9, 0.0, 4.6, "crystal", "", 6, 0.5)
			for i: int in 5:
				var a: float = TAU * i / 5.0
				k.drum(p + Vector3(cos(a), 0, sin(a)) * 1.3, 0.5, 0.0, 1.6 + 0.4 * i, "crystal", "", 5, 0.4)
		"statue":
			SceneryBuilder.figure(k, p, 4.8, look["lip"])
		"dome":
			IslandBuilder.dome(k, p, 2.2)
		"tree":
			_plant(k, p, look["plant"][0], 5.0, rng)
	k.lamp(p + Vector3(0, 2.0, 1.6), 7.0, lamp, 1.5, true)


# ------------------------------------------------------------------ houses and what grows

static func _houses(k: CitadelKit, t: int, look: Dictionary, lamp: Color, rng: DeterministicStream) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var left: int = [8, 6, 4][t]
	for i: int in 26:                                  # along the far side, where nobody ends up behind one
		if left == 0:
			break
		var a: float = PI * 0.95 + (float((i * 11) % 26) + rng.range_f(0.0, 0.8)) / 26.0 * PI * 1.1
		var p: Vector2 = Vector2(g.x, g.y) + Vector2.from_angle(a) * (ThreeTerraceCitadel.edge(t, Vector2.from_angle(a)) - rng.range_f(3.0, 5.4))
		if not has_room(p, 1.9, t):
			continue
		_take(p, 2.1)
		left -= 1
		_house(k, Vector3(p.x, ThreeTerraceCitadel.FLOOR[t], p.y), rad_to_deg(-a) - 90.0, look, rng)
	for i: int in 30:                                  # and small things anywhere there is a gap
		var p: Vector2 = Vector2(g.x, g.y) + Vector2.from_angle(rng.range_f(0, TAU)) * sqrt(rng.range_f(0.1, 1.0)) * g.z
		var what: int = rng.range_i(0, 3)
		if i > 12 or not has_room(p, 0.8, t):
			continue
		_take(p, 0.9)
		var at: Vector3 = Vector3(p.x, ThreeTerraceCitadel.FLOOR[t], p.y)
		match what:
			0: k.crate(at, rng.range_f(0.5, 0.8), rng.range_f(0, 90))
			1: k.barrel(at, rng.range_f(0.7, 1.0), "water")
			2: k.rock(at, rng.range_f(0.3, 0.7), i)
			3: DimensionBuilder._post_lamp(k, at, 1.7, lamp)


static func _house(k: CitadelKit, p: Vector3, yaw: float, look: Dictionary, rng: DeterministicStream) -> void:
	var wall: String = look["house"][0]
	var roof: String = look["house"][1]
	match look["house"][2]:
		"round":
			k.drum(p, 1.5, 1.45, 1.6, wall, "", 12)
			k.drum(p + Vector3(0, 1.6, 0), 1.95, 0.1, rng.range_f(1.3, 1.9), roof, "", 12)
			k.at(p, yaw).box(Vector3(0, 0, 1.42), Vector3(0.65, 1.15, 0.12), "dark_wood").at(Vector3.ZERO)
		"tent":
			k.at(p, yaw).tent(Vector3.ZERO, 2.8, 3.0, rng.range_f(1.7, 2.3), roof)
			k.at(p, yaw).box(Vector3(0, 0, 0.9), Vector3(1.2, 1.0, 0.06), "dark").at(Vector3.ZERO)
			k.drum(p, 0.06, 0.05, 2.7, "logs", "", 5)
		"tower":
			var h: float = rng.range_f(2.6, 4.6)
			k.at(p, yaw).box(Vector3.ZERO, Vector3(2.1, h, 2.1), wall, look["lip"], 0.0, 0.6)
			k.box(Vector3(0, 0, 1.05), Vector3(0.62, 1.15, 0.08), "dark_wood").box(Vector3(0, h - 1.1, 1.05), Vector3(0.5, 0.6, 0.06), "dark")
			k.drum(Vector3(0, h, 0), 1.7, 0.0, 1.5, roof, "", 4)
			k.at(Vector3.ZERO)
		_:
			TerraceBuilder._shut_house(k, p, yaw, roof, wall)


static func _plants(k: CitadelKit, t: int, look: Dictionary, rng: DeterministicStream) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var left: int = [16, 12, 10][t]
	for i: int in 90:
		var a: float = rng.range_f(0, TAU)
		var p: Vector2 = Vector2(g.x, g.y) + Vector2.from_angle(a) * ThreeTerraceCitadel.edge(t, Vector2.from_angle(a)) * rng.range_f(0.5, 0.96)
		var h: float = rng.range_f(1.0, 1.6) if sin(a) > 0.0 else rng.range_f(2.2, 3.8)      # low toward the camera
		if left == 0 or not has_room(p, 0.7, t):
			continue
		_take(p, 1.0)
		left -= 1
		_plant(k, Vector3(p.x, ThreeTerraceCitadel.FLOOR[t], p.y), look["plant"][i % 2], h, rng)


static func _plant(k: CitadelKit, p: Vector3, kind: String, h: float, rng: DeterministicStream) -> void:
	match kind:
		"pine":
			k.pine(p, h)
		"gold":
			k.autumn(p, h)
		"bare":
			DimensionBuilder._bare_tree(k, p, h, rng)
		"cone":
			k.drum(p, 0.12, 0.1, h * 0.15, "logs", "", 5)
			k.drum(p + Vector3(0, h * 0.12, 0), h * 0.16, h * 0.13, h * 0.5, "leaf", "", 7)
			k.drum(p + Vector3(0, h * 0.62, 0), h * 0.13, 0.0, h * 0.4, "leaf", "", 7)
		"palm":
			k.drum(p, 0.16, 0.1, h * 0.8, "logs", "", 6)
			for i: int in 7:
				k.at(p + Vector3(0, h * 0.8, 0), i * 51.0).box(Vector3(h * 0.17, -0.05, 0), Vector3(h * 0.34, 0.08, 0.3), "leaf").box(Vector3(h * 0.38, -0.28, 0), Vector3(0.12, 0.3, 0.24), "leaf")
			k.at(Vector3.ZERO)
		"cactus":
			k.drum(p, 0.24, 0.2, h * 0.75, "field_green", "leaf", 7)
			for s: float in [-1.0, 1.0]:
				k.box(p + Vector3(s * 0.34, h * 0.3, 0), Vector3(0.4, 0.2, 0.2), "field_green")
				k.drum(p + Vector3(s * 0.52, h * 0.3, 0), 0.13, 0.11, h * 0.26, "field_green", "leaf", 6)
		"cap":
			k.drum(p, 0.2, 0.13, h * 0.5, "bone", "", 7)
			k.drum(p + Vector3(0, h * 0.45, 0), h * 0.34, h * 0.2, h * 0.13, "banner_red", "", 9)
			k.drum(p + Vector3(0, h * 0.58, 0), h * 0.2, 0.05, h * 0.08, "banner_red", "bone", 9)
		"reed":
			for j: int in 9:
				k.drum(p + Vector3(rng.range_f(-0.5, 0.5), 0, rng.range_f(-0.5, 0.5)), 0.06, 0.0, h * rng.range_f(0.4, 0.75), "hay" if j % 3 == 0 else "leaf", "", 4)
		"sheaf":
			k.drum(p, 0.34, 0.2, 0.6, "hay", "", 7)
			k.drum(p + Vector3(0, 0.6, 0), 0.2, 0.42, 0.45, "field_gold", "hay", 7)
		_:
			for j: int in 3:
				k.drum(p + Vector3(0.3 * (j - 1), 0, 0.2 * (j % 2)), 0.42, 0.2, 0.5 + 0.15 * j, "leaf" if j != 1 else "forest", "leaf", 7)
