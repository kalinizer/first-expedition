class_name Wilds extends RefCounted
## Grows a floor to explore out of (seed, floor): a stretch of country with an uneven edge, woods and rock and water where they
## happen to lie, clearings, tracks that bend from one to the next, and what is left of the houses of the place it was, at
## whatever angle they were built. The squad comes in somewhere at the edge, and the goal is wherever is furthest on foot.
## The numbers are in data/floor_maps.json, and those of a kind of place in data/places.json.

const TRIES: int = 14

static var _kept: Dictionary = {}        # the last few, for whoever asks again


static func table() -> Dictionary:
	return Tables.table("floor_maps")


static func lay(b: FloorBlueprint, root: int) -> void:
	var key: String = "%d/%d/%s" % [root, b.floor_number, b.biome_type]
	if not _kept.has(key):
		if _kept.size() > 5:
			_kept.erase(_kept.keys()[0])
		var rng: DeterministicStream = DeterministicStream.derive(root, "MAP", b.floor_number)
		var l: Country = null
		for i: int in TRIES:
			l = _grow(b, rng)
			if way_of(l).size() >= int(table()["way"]):
				break
		raise(l, DeterministicStream.derive(root, "HEIGHT", b.floor_number))
		_kept[key] = l
	b.land = _kept[key]
	b.size = b.land.size()
	b.rooms.clear()
	for i: int in b.land.sites.size():
		b.rooms.append(Rect2(b.land.sites[i], Vector2.ZERO).grow(b.land.room_for[i]))
	b.room_nav_graph = b.land.graph
	b.start_room = b.land.start
	b.goal_room = b.land.goal


# ------------------------------------------------------------------ growing it

## Even ground between random heights so many metres apart, 0 to 1. Written out here because it has to come out the same everywhere.
static func _hills(rng: DeterministicStream, nx: int, ny: int, apart: float) -> PackedFloat32Array:
	var gx: int = ceili(nx / apart) + 2
	var gy: int = ceili(ny / apart) + 2
	var g: PackedFloat32Array = []
	for i: int in gx * gy:
		g.append(rng.randf01())
	var out: PackedFloat32Array = []
	out.resize(nx * ny)
	for y: int in ny:
		var v: float = y / apart
		var j: int = int(v)
		v -= j
		v = v * v * (3.0 - 2.0 * v)
		for x: int in nx:
			var u: float = x / apart
			var i: int = int(u)
			u -= i
			u = u * u * (3.0 - 2.0 * u)
			var a: int = j * gx + i
			out[y * nx + x] = lerpf(lerpf(g[a], g[a + 1], u), lerpf(g[a + gx], g[a + gx + 1], u), v)
	return out


static func _grow(b: FloorBlueprint, rng: DeterministicStream) -> Country:
	var t: Dictionary = table()
	var l: Country = Country.new()
	var span: Array = t["span"][clampi((b.floor_number - 1) / 10, 0, (t["span"] as Array).size() - 1)]
	var nx: int = rng.range_i(int(span[0]), int(span[1]))
	var ny: int = rng.range_i(int(span[2]), int(span[3]))
	l.wide = nx * 2
	l.deep = ny * 2
	# Where the parts of it are
	var apart: float = Places.plan(b, "apart")
	var most: int = roundi(nx * ny / (apart * apart) * 0.72)
	for i: int in most * 14:
		var p: Vector2 = Vector2(rng.range_f(7.5, nx - 7.5), rng.range_f(7.0, ny - 7.0))
		if l.sites.size() < most and not l.sites.any(func(o: Vector2) -> bool: return o.distance_to(p) < apart):
			l.sites.append(p)
	# What grows and lies between them
	var big: PackedFloat32Array = _hills(rng, nx + 1, ny + 1, 7.0)
	var small: PackedFloat32Array = _hills(rng, nx + 1, ny + 1, 2.6)
	var sort: PackedFloat32Array = _hills(rng, nx + 1, ny + 1, 11.0)
	var bend_x: PackedFloat32Array = _hills(rng, nx + 1, ny + 1, 6.0)
	var bend_y: PackedFloat32Array = _hills(rng, nx + 1, ny + 1, 6.0)
	var high: PackedFloat32Array = []
	high.resize(big.size())
	for i: int in big.size():
		high[i] = big[i] * 0.66 + small[i] * 0.34
	var ranked: PackedFloat32Array = high.duplicate()
	ranked.sort()
	var line: float = ranked[int((ranked.size() - 1) * (1.0 - Places.plan(b, "cover")))]
	for y: int in ny + 1:                # the edge of it wanders
		for x: int in nx + 1:
			var i: int = y * (nx + 1) + x
			high[i] += maxf(0.0, 1.0 - mini(mini(x, nx - x), mini(y, ny - y)) / (1.5 + 8.5 * big[i])) * 1.2
	var kinds: Array = _grounds(b)
	l.solid.resize(l.wide * l.deep)
	l.owner.resize(l.wide * l.deep)
	l.under.resize(l.wide * l.deep)
	l.trod.resize(l.wide * l.deep)
	for y: int in l.deep:
		for x: int in l.wide:
			var i: int = (y >> 1) * (nx + 1) + (x >> 1)
			var r: int = i + (x & 1)
			var d: int = i + (y & 1) * (nx + 1)
			var o: int = d + (x & 1)
			var c: int = y * l.wide + x
			l.under[c] = kinds[clampi(int(((sort[i] + sort[o]) * 0.95 - 0.45) * kinds.size()), 0, kinds.size() - 1)]
			if (high[i] + high[r] + high[d] + high[o]) * 0.25 > line:
				l.solid[c] = l.under[c]
			if (x | y) & 1:
				continue
			var p: Vector2 = Vector2(x, y) * 0.5 + Vector2(bend_x[i] - 0.5, bend_y[i] - 0.5) * 9.0
			var near: int = 0
			for s: int in l.sites.size():
				if p.distance_squared_to(l.sites[s]) < p.distance_squared_to(l.sites[near]):
					near = s
			l.owner[c] = near
			l.owner[c + 1] = near
			l.owner[c + l.wide] = near
			l.owner[c + l.wide + 1] = near
	if rng.chance(float(t["river"].get(b.biome_type, 0.0))):
		_river(l, rng)
	# Room to stand, and houses
	var lean: float = rng.range_f(0.0, TAU)
	var stray: float = Places.plan(b, "stray")
	for s: int in l.sites.size():
		var walls: Array = Places.use(b, s).get("walls", [])
		var r: float = rng.range_f(3.4, 5.2)
		if not walls.is_empty():
			var h: Dictionary = {"at": l.sites[s], "turn": lean + rng.range_f(-stray, stray), "size": Vector2(rng.range_f(float(walls[0]), float(walls[1])), rng.range_f(float(walls[2]), float(walls[3]))), "part": s}
			l.houses.append(h)
			r = (h["size"] as Vector2).length() * 0.5 + 0.9
		l.room_for.append(r)
		_clear(l, l.sites[s], r, small)
	for i: int in int(Places.plan(b, "sheds")) * 6:
		var p: Vector2 = Vector2(rng.range_f(6.0, nx - 6.0), rng.range_f(6.0, ny - 6.0))
		var own: Vector2 = Vector2(rng.range_f(4.0, 6.0), rng.range_f(3.4, 4.6))
		if l.houses.filter(func(h: Dictionary) -> bool: return int(h["part"]) < 0).size() >= int(Places.plan(b, "sheds")):
			break
		if range(l.sites.size()).any(func(s: int) -> bool: return p.distance_to(l.sites[s]) < l.room_for[s] + own.length() * 0.5 + 0.6) \
				or l.houses.any(func(h: Dictionary) -> bool: return p.distance_to(h["at"]) < ((h["size"] as Vector2).length() + own.length()) * 0.5 + 1.6):
			continue
		l.houses.append({"at": p, "turn": lean + rng.range_f(-stray, stray), "size": own, "part": -1})
		_clear(l, p, own.length() * 0.5 + 0.5, small)
	_tracks(b, l, rng)
	_mend(l)
	_link(l)
	_ends(l, rng)
	return l


## High and low ground, with luck of its own so that nothing else about a floor is any different for it. Water lies lowest, and a house
## stands level.
static func raise(l: Country, rng: DeterministicStream) -> void:
	var t: Dictionary = table()["heights"]
	var nx: int = l.wide >> 1
	var ny: int = l.deep >> 1
	var ground: PackedFloat32Array = _hills(rng, nx + 1, ny + 1, float(t["apart"]))
	var dry: PackedFloat32Array = []         # metres to the nearest water
	dry.resize(ground.size())
	for y: int in ny + 1:
		for x: int in nx + 1:
			var p: Vector2 = Vector2(x, y)
			var far: float = 99.0
			for off: Vector2 in [Vector2(0.2, 0.2), Vector2(-0.3, 0.2), Vector2(0.2, -0.3), Vector2(-0.3, -0.3)]:
				if l.at(p + off) == Country.WATER:
					far = 0.0
			for r: Vector3 in l.river:       # fords too
				far = minf(far, maxf(0.0, p.distance_to(Vector2(r.x, r.y)) - r.z))
			dry[y * (nx + 1) + x] = far
	for turn: int in 2:
		for a: int in dry.size():
			var i: int = a if turn == 0 else dry.size() - 1 - a
			var d: int = -1 if turn == 0 else 1
			var x: int = i % (nx + 1)
			var y: int = i / (nx + 1)
			if x + d >= 0 and x + d <= nx:
				dry[i] = minf(dry[i], dry[i + d] + 1.0)
			if y + d >= 0 and y + d <= ny:
				dry[i] = minf(dry[i], dry[i + d * (nx + 1)] + 1.0)
	for i: int in ground.size():
		dry[i] = smoothstep(0.5, float(t["shore"]), dry[i])
		ground[i] = float(t["top"]) * smoothstep(float(t["from"]), float(t["to"]), ground[i]) * dry[i]
	l.high = ground
	for h: Dictionary in l.houses:
		var at: Vector2 = h["at"]
		var own: float = (h["size"] as Vector2).length() * 0.5
		var round: float = own + float(t["yard"])
		var near: Array[Vector2i] = []
		var shore: float = 1.0
		for y: int in range(maxi(0, floori(at.y - round)), mini(ny, ceili(at.y + round)) + 1):
			for x: int in range(maxi(0, floori(at.x - round)), mini(nx, ceili(at.x + round)) + 1):
				if at.distance_to(Vector2(x, y)) < round:
					near.append(Vector2i(x, y))
					shore = minf(shore, dry[y * (nx + 1) + x])
		var level: float = l.rise(at) * shore      # nobody builds a terrace over a pond
		for c: Vector2i in near:
			var i: int = c.y * (nx + 1) + c.x
			l.high[i] = lerpf(level, l.high[i], smoothstep(own + 0.4, round, at.distance_to(Vector2(c))))


## What stops people in this country, the more often the more often it is named.
static func _grounds(b: FloorBlueprint) -> Array:
	var names: Array = Places.table()["plans"][Places.table()["kinds"][b.place["kind"]]["plan"]].get("grounds", []) if not b.place.is_empty() else []
	names = names + table()["grounds"].get(b.biome_type, ["wood", "rock"])
	return names.map(func(n: String) -> int: return {"wood": Country.WOOD, "rock": Country.ROCK, "water": Country.WATER}[n])


## From one edge to another, bending as it likes. Wherever a track meets it there is a ford.
static func _river(l: Country, rng: DeterministicStream) -> void:
	var all: Vector2 = l.size()
	var down: bool = rng.chance(0.6)
	var p: Vector2 = Vector2(rng.range_f(0.25, 0.75) * all.x, 0.0) if down else Vector2(0.0, rng.range_f(0.25, 0.75) * all.y)
	var to: Vector2 = Vector2(rng.range_f(0.2, 0.8) * all.x, all.y) if down else Vector2(all.x, rng.range_f(0.2, 0.8) * all.y)
	var turn: float = 0.0
	var half: float = rng.range_f(1.2, 1.9)
	for i: int in 260:
		if (p.y if down else p.x) >= (all.y if down else all.x):
			break
		if i % 6 == 0:
			turn = clampf(turn + rng.range_f(-0.7, 0.7), -1.0, 1.0)
			half = clampf(half + rng.range_f(-0.3, 0.3), 1.1, 2.4)
		l.river.append(Vector3(p.x, p.y, half))
		for y: int in range(maxi(0, floori((p.y - half) / Country.CELL)), mini(l.deep, ceili((p.y + half) / Country.CELL))):
			for x: int in range(maxi(0, floori((p.x - half) / Country.CELL)), mini(l.wide, ceili((p.x + half) / Country.CELL))):
				if Vector2((x + 0.5) * Country.CELL, (y + 0.5) * Country.CELL).distance_to(p) < half:
					l.solid[y * l.wide + x] = Country.WATER
		p += (to - p).normalized().rotated(turn) * 0.5


static func _clear(l: Country, p: Vector2, r: float, rough: PackedFloat32Array) -> void:
	for y: int in range(maxi(1, floori((p.y - r * 1.2) / Country.CELL)), mini(l.deep - 1, ceili((p.y + r * 1.2) / Country.CELL))):
		for x: int in range(maxi(1, floori((p.x - r * 1.2) / Country.CELL)), mini(l.wide - 1, ceili((p.x + r * 1.2) / Country.CELL))):
			var out: float = r if rough.is_empty() else r * (0.92 + 0.28 * rough[(y >> 1) * ((l.wide >> 1) + 1) + (x >> 1)])
			if Vector2((x + 0.5) * Country.CELL, (y + 0.5) * Country.CELL).distance_to(p) < out:
				l.solid[y * l.wide + x] = Country.OPEN


## The side of a house that looks towards a place: 0 and 1 along its length, 2 and 3 its ends.
static func _side(h: Dictionary, to: Vector2) -> int:
	var d: Vector2 = (to - (h["at"] as Vector2)).rotated(-float(h["turn"])) / (h["size"] as Vector2)
	return (0 if d.y < 0.0 else 1) if absf(d.y) > absf(d.x) else (2 if d.x < 0.0 else 3)


static func _corner(h: Dictionary, x: float, y: float) -> Vector2:
	return (h["at"] as Vector2) + (Vector2(x, y) * 0.5 * (h["size"] as Vector2)).rotated(h["turn"])


static func _door(h: Dictionary, side: int) -> Vector2:
	return _corner(h, [0.0, 0.0, -1.0, 1.0][side], [-1.0, 1.0, 0.0, 0.0][side])


## Tracks from part to part, as many as it takes and a few more, and then the walls with doors where a track arrives.
static func _tracks(b: FloorBlueprint, l: Country, rng: DeterministicStream) -> void:
	var pairs: Array[Dictionary] = []
	for i: int in l.sites.size():
		for j: int in range(i + 1, l.sites.size()):
			pairs.append({"a": i, "b": j, "d": l.sites[i].distance_to(l.sites[j]) * rng.range_f(0.7, 1.3)})
	pairs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["d"]) < float(y["d"]))
	var group: Array = range(l.sites.size())
	var more: int = roundi(l.sites.size() * Places.plan(b, "loops"))
	var doors: Dictionary = {}
	var home: Dictionary = {}
	for h: int in l.houses.size():
		doors[h] = {}
		if int(l.houses[h]["part"]) >= 0:
			home[l.houses[h]["part"]] = h
		else:
			doors[h][rng.range_i(0, 3)] = true
	for k: Dictionary in pairs:
		var one: int = group[k["a"]]
		var other: int = group[k["b"]]
		if one == other:
			if more <= 0 or float(k["d"]) > float(Places.plan(b, "apart")) * 1.7:
				continue
			more -= 1
		for r: int in group.size():
			if group[r] == other:
				group[r] = one
		var ends: Array[Vector2] = []
		for e: Array in [[k["a"], k["b"]], [k["b"], k["a"]]]:
			var p: Vector2 = l.sites[e[0]]
			if home.has(e[0]):
				var h: Dictionary = l.houses[home[e[0]]]
				var side: int = _side(h, l.sites[e[1]])
				doors[home[e[0]]][side] = true
				p += (_door(h, side) - p) * 1.25
			ends.append(p)
		var mid: Vector2 = (ends[0] + ends[1]) * 0.5 + (ends[1] - ends[0]).orthogonal() * rng.range_f(-0.28, 0.28)
		var half: float = rng.range_f(float(table()["track"][0]), float(table()["track"][1]))
		var n: int = maxi(2, ceili(ends[0].distance_to(ends[1]) / 0.7))
		for i: int in n + 1:
			var u: float = float(i) / n
			var p: Vector2 = ends[0].lerp(mid, u).lerp(mid.lerp(ends[1], u), u)
			_clear(l, p, half * (0.85 + 0.3 * absf(sin(i * 0.7))), [])
			for y: int in range(maxi(0, floori(p.y / Country.CELL) - 2), mini(l.deep, floori(p.y / Country.CELL) + 3)):
				for x: int in range(maxi(0, floori(p.x / Country.CELL) - 2), mini(l.wide, floori(p.x / Country.CELL) + 3)):
					l.trod[y * l.wide + x] = maxi(l.trod[y * l.wide + x], clampi(4 - roundi(Vector2((x + 0.5) * Country.CELL, (y + 0.5) * Country.CELL).distance_to(p) * 2.6), 0, 3))
	var fate: Dictionary = Places.fate(b) if not b.place.is_empty() else {"broken": 0.2}
	for h: int in l.houses.size():
		_wall(l, h, doors[h], float(fate["broken"]), rng)


## Four walls less their doors and less what has fallen. What has fallen down to the ground can be walked over.
static func _wall(l: Country, no: int, doors: Dictionary, broken: float, rng: DeterministicStream) -> void:
	var h: Dictionary = l.houses[no]
	for side: int in 4:
		var a: Vector2 = _corner(h, [-1.0, -1.0, -1.0, 1.0][side], [-1.0, 1.0, -1.0, -1.0][side])
		var z: Vector2 = _corner(h, [1.0, 1.0, -1.0, 1.0][side], [-1.0, 1.0, 1.0, 1.0][side])
		var long: float = a.distance_to(z)
		var gap: float = minf(rng.range_f(2.5, 3.2), long * 0.72) * 0.5 if doors.has(side) else 0.0
		var n: int = maxi(3, roundi(long / 1.15))
		var from: float = -1.0
		var hole: int = 0
		for i: int in n + 1:
			hole -= 1
			if i < n and hole <= 0 and rng.chance(broken * 0.45):
				hole = rng.range_i(1, 2)
			var stands: bool = i < n and hole <= 0
			var x: float = long * i / n
			if stands and from < 0.0:
				from = x
			elif not stands and from >= 0.0:
				_stretch(l, no, a, z, from, x, long * 0.5 - gap, long * 0.5 + gap)
				from = -1.0


static func _stretch(l: Country, no: int, a: Vector2, z: Vector2, from: float, to: float, gap_from: float, gap_to: float) -> void:
	for part: Array in ([[from, minf(to, gap_from)], [maxf(from, gap_to), to]] if gap_to > gap_from else [[from, to]]):
		if float(part[1]) - float(part[0]) < 0.4:
			continue
		var d: Vector2 = (z - a).normalized()
		var p: Vector2 = a + d * float(part[0])
		var q: Vector2 = a + d * float(part[1])
		l.walls.append({"a": p, "b": q, "of": no})
		for i: int in ceili(p.distance_to(q) / 0.2) + 1:
			for off: float in [-0.2, 0.0, 0.2]:
				var at: Vector2 = p.move_toward(q, i * 0.2) + d.orthogonal() * off
				var x: int = floori(at.x / Country.CELL)
				var y: int = floori(at.y / Country.CELL)
				if x > 0 and y > 0 and x < l.wide - 1 and y < l.deep - 1:
					l.solid[y * l.wide + x] = Country.WALL


## Every part has to be within reach. Where it is not, somebody has already been through there with an axe.
static func _mend(l: Country) -> void:
	for turn: int in l.sites.size() + 1:
		l.chart()
		var seen: PackedByteArray = _reach(l, l.nearest(l.sites[0]))
		var lost: int = -1
		for s: int in l.sites.size():
			var c: Vector2i = l.nearest(l.sites[s])
			if seen[c.y * (l.wide / 2) + c.x] == 0:
				lost = s
				break
		if lost < 0:
			var nx: int = l.wide / 2                       # and where no way leads, nothing was ever cleared
			for y: int in l.deep:
				for x: int in l.wide:
					if l.solid[y * l.wide + x] == Country.OPEN and not _by(seen, nx, l.deep / 2, x, y):
						l.solid[y * l.wide + x] = l.under[y * l.wide + x]
			l.chart()
			return
		var to: int = -1
		for s: int in l.sites.size():
			var c: Vector2i = l.nearest(l.sites[s])
			if seen[c.y * (l.wide / 2) + c.x] == 1 and (to < 0 or l.sites[s].distance_to(l.sites[lost]) < l.sites[to].distance_to(l.sites[lost])):
				to = s
		for i: int in ceili(l.sites[lost].distance_to(l.sites[to]) / 0.5) + 1:
			_clear(l, l.sites[lost].move_toward(l.sites[to], i * 0.5), 1.5, [])
		var kept: Array[Dictionary] = []                 # the walls it went through
		for w: Dictionary in l.walls:
			var n: int = maxi(1, roundi((w["a"] as Vector2).distance_to(w["b"]) / 0.8))
			for i: int in n:
				var a: Vector2 = (w["a"] as Vector2).lerp(w["b"], float(i) / n)
				var z: Vector2 = (w["a"] as Vector2).lerp(w["b"], float(i + 1) / n)
				if l.at((a + z) * 0.5) == Country.WALL:
					kept.append({"a": a, "b": z, "of": w["of"]})
		l.walls = kept


## Whether a cell lies on, or right beside, a square that can be reached.
static func _by(seen: PackedByteArray, nx: int, ny: int, x: int, y: int) -> bool:
	for q: int in range(maxi(0, (y - 1) >> 1), mini(ny, ((y + 1) >> 1) + 1)):
		for p: int in range(maxi(0, (x - 1) >> 1), mini(nx, ((x + 1) >> 1) + 1)):
			if seen[q * nx + p] == 1:
				return true
	return false


static func _reach(l: Country, from: Vector2i) -> PackedByteArray:
	var nx: int = l.wide / 2
	var out: PackedByteArray = []
	out.resize(nx * (l.deep / 2))
	var queue: Array[Vector2i] = [from]
	out[from.y * nx + from.x] = 1
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var o: Vector2i = c + d
			if l.walkable(o) and out[o.y * nx + o.x] == 0:
				out[o.y * nx + o.x] = 1
				queue.append(o)
	return out


## Which parts lead into each other, and where: in the middle of wherever they meet.
static func _link(l: Country) -> void:
	var nx: int = l.wide / 2
	var meet: Dictionary = {}
	for y: int in l.deep / 2:
		for x: int in nx:
			if not l.walkable(Vector2i(x, y)):
				continue
			var mine: int = l.owner[y * 2 * l.wide + x * 2]
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if not l.walkable(Vector2i(x, y) + d):
					continue
				var its: int = l.owner[(y + d.y) * 2 * l.wide + (x + d.x) * 2]
				if its != mine:
					(meet.get_or_add(Vector2i(mini(mine, its), maxi(mine, its)), []) as Array).append(Vector2(x, y) + Vector2(0.5, 0.5))
	for s: int in l.sites.size():
		l.graph[s] = []
	for pair: Vector2i in meet:
		var mid: Vector2 = Vector2.ZERO
		for p: Vector2 in meet[pair]:
			mid += p / (meet[pair] as Array).size()
		var best: Vector2 = meet[pair][0]
		for p: Vector2 in meet[pair]:
			if p.distance_squared_to(mid) < best.distance_squared_to(mid):
				best = p
		(l.graph[pair.x] as Array).append({"to": pair.y, "at": best})
		(l.graph[pair.y] as Array).append({"to": pair.x, "at": best})


## In at the edge, and out to wherever is furthest.
static func _ends(l: Country, rng: DeterministicStream) -> void:
	var edge: Array = range(l.sites.size())
	var reach: Callable = func(s: int) -> float:
		return minf(minf(l.sites[s].x, l.wide * 0.5 - l.sites[s].x), minf(l.sites[s].y, l.deep * 0.5 - l.sites[s].y))
	edge.sort_custom(func(a: int, b: int) -> bool: return float(reach.call(a)) < float(reach.call(b)))
	l.start = rng.pick(edge.slice(0, maxi(2, l.sites.size() / 2)))
	l.goal = l.start
	var top: float = 0.0
	for s: int in l.sites.size():
		var m: float = l.metres(l.sites[l.start], l.sites[s])
		if m > top:
			top = m
			l.goal = s


# ------------------------------------------------------------------ how its parts hang together

## How many parts away every part is.
static func steps(b: FloorBlueprint, from: int) -> Dictionary:
	return _steps(b.land, from)


static func _steps(l: Country, from: int) -> Dictionary:
	var out: Dictionary = {from: 0}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var r: int = queue.pop_front()
		for d: Dictionary in l.graph[r]:
			if not out.has(d["to"]):
				out[d["to"]] = int(out[r]) + 1
				queue.append(d["to"])
	return out


## The parts from the entrance to the goal, both counted.
static func way(b: FloorBlueprint) -> Array[int]:
	return way_of(b.land)


static func way_of(l: Country) -> Array[int]:
	var far: Dictionary = _steps(l, l.goal)
	var out: Array[int] = [l.start]
	while out[-1] != l.goal:
		if not far.has(out[-1]):
			return out
		for d: Dictionary in l.graph[out[-1]]:
			if int(far[d["to"]]) < int(far[out[-1]]):
				out.append(d["to"])
				break
	return out


# ------------------------------------------------------------------ who and what is in it

## Which floors are like this: plain ones. Bosses, sieges, night visits, missions and side doors keep their ground.
static func fits(b: FloorBlueprint) -> bool:
	return b.mission_mode == "Annihilation" and b.mission == "" and b.floor_number >= int(table()["from_floor"]) and not SideDoors.is_door(b.floor_number) \
		and b.ward.is_empty() and b.guards.is_empty()


## The last thing done to a floor: everything the tables put on the strip finds its place in the country. The bands of the
## strip stand on the way to the goal, the last of them at it. Off the way are smaller ones, and what they sit on.
static func furnish(b: FloorBlueprint, root: int, town: String = "") -> void:
	Places.begin(b, root, town)
	Places.rooms(b, root)
	lay(b, root)
	b.uses.resize(b.rooms.size())
	var t: Dictionary = table()
	var rng: DeterministicStream = DeterministicStream.derive(root, "MAP", -b.floor_number)
	b.walls.clear()
	b.barricades.clear()                 # they were for closing a gap in a strip
	b.time_limit_sec *= float(t["time"])
	var path: Array[int] = way(b)
	var off: Array[int] = []
	for r: int in b.rooms.size():
		b.lure.append(rng.randf01())
		if not path.has(r):
			off.append(r)
	# The bands, in their order, spread over the way
	var waves: Array[Dictionary] = b.enemy_squad_definitions
	var halls: int = path.size() - 1
	var full: Dictionary = {}
	for i: int in waves.size():
		var room: int = path[1 + (i * halls) / waves.size()] if i < waves.size() - 1 else b.goal_room
		_stand(b, waves[i], room, rng)
		waves[i]["after_clear"] = full.has(room)
		full[room] = true
		waves[i]["goal"] = room == b.goal_room
	# Whoever is off the way: a few out of one of the bands, never the marked ones
	var like: Array[Dictionary] = waves.duplicate()
	for r: int in off:
		if not rng.chance(float(t["side_band"])):
			continue
		var pool: Array = (rng.pick(like) as Dictionary)["units"]
		pool = pool.filter(func(u: Dictionary) -> bool: return not u.has("elite") and not bool(MonsterFactory.row(u["kind"]).get("boss", false)) and u["kind"] != "egg")
		if pool.is_empty():
			continue
		var few: Array = rng.shuffled(pool).slice(0, maxi(1, roundi(pool.size() * float(t["side_share"]))))
		var w: Dictionary = {"at_x": 0.0, "after_clear": false, "side": "front", "ambush": rng.chance(float(t["side_ambush"])), "at_t": 0.0,
			"units": few.map(func(u: Dictionary) -> Dictionary: return {"kind": u["kind"], "at": Vector2.ZERO}), "goal": false}
		_stand(b, w, r, rng)
		if not w["ambush"] and rng.chance(float(t["side_walk"])):
			_round(b, w, r, rng)
		waves.push_front(w)
	for i: int in waves.size():
		waves[i]["no"] = i
	# What there is to find, off the way, and some of it where they come by anyhow
	var spots: Array = rng.shuffled(off)
	for r: int in rng.shuffled(path.slice(1, -1)).slice(0, int(t["by_the_way"])):
		spots.push_front(r)
	var kinds: Array = rng.shuffled(t["finds"].keys())
	for i: int in mini(spots.size(), int(t["most_finds"])):
		var fits_it: String = str(Places.use(b, spots[i])["find"])
		b.finds.append({"kind": fits_it if fits_it != "" else kinds[i % kinds.size()], "room": spots[i], "at": spot(b, spots[i], 1.0, rng)})
	# And what comes in handy when somebody is after you
	var arms: Dictionary = t["arms"]
	for r: int in b.rooms.size():
		if (Places.use(b, r).get("props", []) as Array).has("rack"):
			for i: int in int(arms["rack"]):
				b.arms.append({"look": rng.pick(arms["looks"]), "pos": spot(b, r, 1.0, rng)})
	for i: int in int(arms["flasks"]):
		b.arms.append({"look": Grab.FLASK, "pos": spot(b, rng.range_i(0, b.rooms.size() - 1), 1.0, rng)})
	for i: int in b.trace.size():
		b.trace[i] = spot(b, spots[i % spots.size()] if not spots.is_empty() else b.start_room, 1.0, rng)
	# Mud, dry ground, ice, fires: as many for the space as the strip had
	var more: int = maxi(1, roundi(b.rooms.size() / 3.0))
	b.mud = _strewn(b, b.mud, more, rng)
	b.dry = _strewn(b, b.dry, more, rng)
	b.ice = _strewn(b, b.ice, more, rng)
	for z: Dictionary in b.hazards:
		z["pos"] = spot(b, rng.range_i(0, b.rooms.size() - 1), float(z["radius"]) + 1.0, rng)
	if not b.hearths.is_empty():
		b.hearths.clear()                # one in every part but the smallest risk: whoever explores in the cold needs them
		for r: int in b.rooms.size():
			if r == b.start_room or r == b.goal_room or rng.chance(float(t["hearths"])):
				b.hearths.append(spot(b, r, 1.0, rng))


static func _strewn(b: FloorBlueprint, had: Array[Vector3], more: int, rng: DeterministicStream) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n: int in more:
		for m: Vector3 in had:
			var at: Vector2 = spot(b, rng.range_i(0, b.rooms.size() - 1), m.z + 0.8, rng)
			out.append(Vector3(at.x, at.y, m.z))
	return out


## Somewhere in a part of it with open ground around, and not where people arrive.
static func spot(b: FloorBlueprint, room: int, wide: float, rng: DeterministicStream) -> Vector2:
	var mid: Vector2 = b.land.sites[room]
	var best: Vector2 = mid
	var most: float = -INF
	for i: int in 14:
		var at: Vector2 = b.land.beside(mid + Vector2.from_angle(rng.range_f(0.0, TAU)) * b.land.room_for[room] * sqrt(rng.randf01()), mid)
		var good: float = (2.0 if b.land.airy(at, minf(wide, 1.4)) else 0.0) + minf(at.distance_to(mid), 3.0) * (1.0 if room == b.start_room else 0.25)
		if good > most:
			most = good
			best = at
	return best


## A round for a band that does not stay where it lives: from part to part and back again. Where they are follows from the time
## alone, see Explore.whereabouts, so a saved fight has nothing to remember about it. Never past the entrance or the goal.
static func _round(b: FloorBlueprint, w: Dictionary, room: int, rng: DeterministicStream) -> void:
	var parts: Array[int] = [room]
	while parts.size() < int(table()["walk"]["parts"]):
		var on: Array = (b.room_nav_graph[parts[-1]] as Array).map(func(d: Dictionary) -> int: return int(d["to"])).filter(func(r: int) -> bool:
			return not parts.has(r) and r != b.start_room and r != b.goal_room and not (b.room_nav_graph[b.start_room] as Array).any(func(d: Dictionary) -> bool: return int(d["to"]) == r))
		if on.is_empty():
			break
		parts.append(int(rng.pick(on)))
	if parts.size() < 2:
		return
	var way: Array[Vector2] = [Vector2(b.land.nearest(b.land.sites[room])) + Vector2(0.5, 0.5)]
	for i: int in range(1, parts.size()):
		way.append_array(b.land.walk(b.land.sites[parts[i - 1]], b.land.sites[parts[i]]))
	w["round"] = way
	w["from"] = rng.range_f(0.0, 2.0 * way.size())
	for u: Dictionary in w["units"]:
		u["off"] = (u["at"] as Vector2) - b.land.sites[room]


## A band in its place, on the far side of whoever comes by the way, archers behind.
static func _stand(b: FloorBlueprint, w: Dictionary, room: int, rng: DeterministicStream) -> void:
	w["room"] = room
	var mid: Vector2 = b.land.sites[room]
	var from: Vector2 = b.land.next(mid, b.land.sites[b.start_room])
	var into: Vector2 = (mid - from).normalized()
	for u: Dictionary in w["units"]:
		var at: Vector2 = mid + into * (0.6 + (1.6 if MonsterFactory.row(u["kind"])["style"] != "melee" else 0.0)) + Vector2(rng.range_f(-2.6, 2.6), rng.range_f(-2.6, 2.6))
		if w["ambush"]:                  # wherever the trees and the walls begin, all around
			at = mid + Vector2.from_angle(rng.range_f(0.0, TAU)) * 8.0
		u["at"] = b.land.beside(at, mid)
