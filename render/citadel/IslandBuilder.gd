class_name IslandBuilder extends RefCounted
## The floating island: five round wards inside high walls, each on its own drum of rock, three lived in and two not.
## The walls are high on the far side and low toward the camera, so nobody is ever behind one.

const LOW: float = ThreeTerraceCitadel.LOW
const SIDES: int = 48
const FOOT: float = -1.0            # where walls meet rock


# ------------------------------------------------------------------ floors

## A face that looks the way it is told to, whatever order its corners come in. a and d are the lower corners.
static func _face(k: CitadelKit, p: Array[Vector3], out: Vector3, tile: String, uv: Array[Vector2], low: float, high: float, glow: float = 0.0) -> void:
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(out) < 0.0:
		p.reverse()
		uv.reverse()
	k.quad(p[0], p[1], p[2], p[3], tile, uv, low, high, glow)


static func ring_floor(k: CitadelKit, ward: int, y: float, tile: String) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[ward]
	var c: Vector2 = Vector2(g.x, g.y)
	disc(k, c, g.z, y, tile)
	# A paved walk along the wall, as in every ward
	band(k, circle(c, g.z - 2.7, SIDES), circle(c, g.z - 0.3, SIDES), y + 0.03, "flag" if ward < 2 else "ashlar", 0.94)
	band(k, circle(c, g.z - 3.0, SIDES), circle(c, g.z - 2.7, SIDES), y + 0.045, "wall_top" if ward < 2 else "gold", 0.95)


static func disc(k: CitadelKit, c: Vector2, r: float, y: float, tile: String, shade: float = 1.0, squash: float = 1.0) -> void:
	var form: Vector2 = Vector2(r, r * squash)
	for i: int in SIDES / 2:
		var a: Vector2 = Vector2.from_angle(PI / 2.0 - PI * i / (SIDES / 2.0)) * form
		var b: Vector2 = Vector2.from_angle(PI / 2.0 - PI * (i + 1) / (SIDES / 2.0)) * form
		_face(k, [Vector3(c.x - a.x, y, c.y + a.y), Vector3(c.x - b.x, y, c.y + b.y), Vector3(c.x + b.x, y, c.y + b.y), Vector3(c.x + a.x, y, c.y + a.y)], Vector3.UP, tile,
			[Vector2(c.x - a.x, c.y + a.y), Vector2(c.x - b.x, c.y + b.y), c + b, c + a], shade, shade)


## A band of paving that follows a line, with the stones laid along it.
static func band(k: CitadelKit, inner: PackedVector2Array, outer: PackedVector2Array, y: float, tile: String, shade: float = 1.0, glow: float = 0.0) -> void:
	var run: float = 0.0
	for i: int in inner.size() - 1:
		var step: float = outer[i].distance_to(outer[i + 1])
		var wide: float = inner[i].distance_to(outer[i])
		_face(k, [Vector3(inner[i].x, y, inner[i].y), Vector3(outer[i].x, y, outer[i].y), Vector3(outer[i + 1].x, y, outer[i + 1].y), Vector3(inner[i + 1].x, y, inner[i + 1].y)],
			Vector3.UP, tile, [Vector2(run, 0), Vector2(run, wide), Vector2(run + step, wide), Vector2(run + step, 0)], shade, shade, glow)
		run += step


static func circle(at: Vector2, r: float, sides: int = 36) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in sides + 1:
		out.append(at + Vector2.from_angle(TAU * i / sides) * r)
	return out


## Kerbstones round a place.
static func kerb(k: CitadelKit, c: Vector2, r: float, y: float, tile: String) -> void:
	var n: int = roundi(TAU * r / 0.95)
	for i: int in n:
		var a: float = TAU * i / n
		k.at(Vector3(c.x + cos(a) * r, y, c.y + sin(a) * r), rad_to_deg(-a) + 90.0).box(Vector3.ZERO, Vector3(0.92, 0.16 + 0.02 * (i % 3), 0.42), tile)
	k.at(Vector3.ZERO)


## A round place laid in rings, with eight spokes.
static func plaza(k: CitadelKit, c: Vector2, r: float, y: float, tile: String, line: String, shade: float) -> void:
	band(k, circle(c, 0.4), circle(c, r), y, tile, shade)
	for at: float in [0.34, 0.62, 0.97]:
		band(k, circle(c, r * at - 0.12), circle(c, r * at + 0.12), y + 0.012, line, 0.92)
	for i: int in 8:
		var d: Vector2 = Vector2.from_angle(TAU * (i + 0.5) / 8.0)
		var side: Vector2 = d.orthogonal() * 0.11
		var a: Vector2 = c + d * r * 0.34
		var b: Vector2 = c + d * r * 0.97
		band(k, PackedVector2Array([a - side, b - side]), PackedVector2Array([a + side, b + side]), y + 0.010, line, 0.92)


# ------------------------------------------------------------------ walls

## How high a wall stands where it faces this way: full on the far side, a parapet toward the camera.
static func _rise(out: Vector2, high: float) -> float:
	return lerpf(0.95, high, smoothstep(0.30, -0.40, out.y))


static func _open(p: Vector2) -> bool:
	for f: Array in ThreeTerraceCitadel.FLIGHTS:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, Vector2(f[0].x, f[0].z), Vector2(f[1].x, f[1].z))
		if near.distance_to(p) < ThreeTerraceCitadel.STAIR_WIDTH / 2.0 + 0.55:
			return true
	return OutlandBuilder.open_at(p)


static func ring_wall(k: CitadelKit, ward: int, floor_y: float, high: float, tile: String, lip: String, banner: String = "") -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[ward]
	_wall(k, Vector2(g.x, g.y), g.z, floor_y, high, tile, lip, banner)


## A drum of wall in straight panels, with a pilaster at every third joint and two courses that run right round it.
## broken above 0 takes pieces out of the top.
static func _wall(k: CitadelKit, c: Vector2, r: float, floor_y: float, high: float, tile: String, lip: String, banner: String = "", broken: float = 0.0) -> void:
	var rng: DeterministicStream = DeterministicStream.new(int(r * 100.0))
	k.fine = 3.2
	for i: int in SIDES:
		var a: float = TAU * i / SIDES
		var b: float = TAU * (i + 1) / SIDES
		var p: Vector2 = c + Vector2.from_angle(a) * r
		var q: Vector2 = c + Vector2.from_angle(b) * r
		var out: Vector2 = Vector2.from_angle((a + b) / 2.0)
		var mid: Vector2 = (p + q) / 2.0
		var yaw: float = rad_to_deg(atan2(-(q - p).y, (q - p).x))
		var wide: float = p.distance_to(q) + 0.10
		var top: float = floor_y + _rise(out, high) * (1.0 - broken * rng.range_f(0.0, 1.0))
		if _open(mid):
			top = floor_y - 0.05                 # the stairs come through here
		k.at(Vector3(mid.x, FOOT, mid.y), yaw)
		k.box(Vector3.ZERO, Vector3(wide, top - FOOT, 0.7), tile, lip, 0.0, 0.5)
		if top < floor_y:
			continue
		k.box(Vector3(0, top - FOOT, 0), Vector3(wide, 0.24, 1.0), lip)
		if floor_y > 2.0:
			k.box(Vector3(0, floor_y - FOOT - 0.3, 0), Vector3(wide, 0.3, 0.96), lip)
		if i % 3 == 0 and not _open(p):
			var edge: float = floor_y + _rise(Vector2.from_angle(a), high) * (1.0 - broken * 0.4)
			k.at(Vector3(p.x, FOOT, p.y), rad_to_deg(-a) + 90.0)
			k.box(Vector3.ZERO, Vector3(0.85, edge - FOOT + 0.3, 1.25), tile, lip, 0.0, 0.5)
			k.box(Vector3(0, edge - FOOT + 0.3, 0), Vector3(1.1, 0.26, 1.5), lip)
			if banner != "" and out.y > 0.35:
				k.at(Vector3.ZERO)
				k.hang(Vector3(p.x, floor_y - 0.7, p.y + 0.78), 1.3, 3.0, banner if i % 2 == 0 else "banner_blue", 0.4)
	k.at(Vector3.ZERO)
	k.fine = 1.6


## The stairs between two wards, on a solid ramp with cheeks and a fire at each end.
static func flight(k: CitadelKit, i: int, tile: String) -> void:
	var a: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][0]
	var b: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][1]
	var run: float = Vector2(b.x - a.x, b.z - a.z).length()
	var rise: float = b.y - a.y
	var yaw: float = rad_to_deg(atan2(-(b.x - a.x), -(b.z - a.z)))
	var w: float = ThreeTerraceCitadel.STAIR_WIDTH
	var under: float = a.y - FOOT
	k.at(Vector3(a.x, FOOT, a.z), yaw)
	var steps: int = 16
	for n: int in steps:
		var h: float = under + rise * (n + 1) / steps
		var z: float = -run * (n + 0.5) / steps
		k.box(Vector3(0, 0, z), Vector3(w, h, run / steps + 0.01), tile, "flag", 0.0, 0.55)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * (w / 2.0 + 0.2), 0, z), Vector3(0.42, h + 0.55, run / steps + 0.01), tile, "wall_top" if i == 0 else "marble", 0.0, 0.55)
	k.at(Vector3.ZERO)
	for e: int in 2:
		var end: Vector3 = [a, b][e]
		var along: Vector2 = Vector2(b.x - a.x, b.z - a.z).normalized()
		for s: float in [-1.0, 1.0]:
			var p: Vector2 = Vector2(end.x, end.z) + along.orthogonal() * s * (w / 2.0 + 0.35)
			k.box(Vector3(p.x, end.y, p.y), Vector3(0.7, 0.9, 0.7), tile, "wall_top")
			k.brazier(Vector3(p.x, end.y + 0.9, p.y), 0.75)


## A round hall under a dome, for the top of the island.
static func dome(k: CitadelKit, p: Vector3, r: float) -> void:
	k.drum(p, r, r, 2.7, "ashlar", "marble", 16)
	for i: int in 8:
		var a: float = TAU * (i + 0.5) / 8.0
		k.drum(p + Vector3(cos(a), 0, sin(a)) * (r + 0.12), 0.24, 0.2, 2.7, "marble", "", 6)
	k.drum(p + Vector3(0, 2.7, 0), r * 1.1, r * 1.1, 0.24, "gold", "marble", 16)
	var y: float = 2.94
	var wide: float = r
	for s: Array in [[0.90, 0.36], [0.70, 0.30], [0.42, 0.20], [0.12, 0.09]]:
		k.drum(p + Vector3(0, y, 0), wide, r * float(s[0]), r * float(s[1]), "slate", "slate", 16)
		wide = r * float(s[0])
		y += r * float(s[1])
	k.drum(p + Vector3(0, y, 0), 0.24, 0.0, 1.2, "gold", "gold", 6)
	for x: float in [-1.0, 1.0]:
		k.pane(p + Vector3(x * r * 0.36, 0.8, r * 0.95), 0.55, 1.2)


## Eight columns and a small dome over a flame that was already burning when the first of them arrived.
static func shrine(k: CitadelKit, p: Vector3, r: float) -> void:
	k.drum(p, r * 1.35, r * 1.3, 0.22, "wall", "flag", 16)
	k.drum(p + Vector3(0, 0.22, 0), r * 1.12, r * 1.08, 0.2, "wall", "marble", 16)
	for i: int in 8:
		var a: float = TAU * (i + 0.5) / 8.0
		k.drum(p + Vector3(cos(a) * r * 0.95, 0.42, sin(a) * r * 0.95), 0.12, 0.10, 1.7, "ashlar", "", 6)
	k.drum(p + Vector3(0, 0.42, 0), 0.34, 0.42, 0.55, "ashlar", "coal", 8)
	k.drum(p + Vector3(0, 0.95, 0), 0.28, 0.0, 0.7, "flame", "", 6, 1.0)
	k.lamp(p + Vector3(0, 1.4, 0), 6.0, Color("ffc27a"), 1.6, true)
	k.drum(p + Vector3(0, 2.12, 0), r * 1.12, r * 1.12, 0.16, "marble", "marble", 16)
	k.drum(p + Vector3(0, 2.28, 0), r, r * 0.72, r * 0.34, "slate", "slate", 14)
	k.drum(p + Vector3(0, 2.28 + r * 0.34, 0), r * 0.72, r * 0.1, r * 0.24, "slate", "slate", 14)
	k.drum(p + Vector3(0, 2.28 + r * 0.56, 0), 0.12, 0.0, 0.6, "gold", "gold", 5)


# ------------------------------------------------------------------ the rock

static func rock() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 0.0
	var rng: DeterministicStream = DeterministicStream.new(4812)
	for g: Vector3 in ThreeTerraceCitadel.RING:
		_drum_of_rock(k, Vector2(g.x, g.y), g.z, FOOT + 0.02, 1.0, rng)
	for g: Vector4 in ThreeTerraceCitadel.DEAD_RING:
		_drum_of_rock(k, Vector2(g.x, g.y), g.z, FOOT + 0.02, 0.8, rng)
	# What holds them together, with the wood that took it over
	_drum_of_rock(k, Vector2(0, -8), 27.0, FOOT, 1.15, rng)
	_drum_of_rock(k, Vector2(24, 0), 13.0, FOOT - 0.01, 0.9, rng)
	_drum_of_rock(k, Vector2(-24, -4), 13.0, FOOT - 0.01, 0.9, rng)
	for i: int in 260:
		var p: Vector2 = Vector2(rng.range_f(-38, 40), rng.range_f(-34, 24))
		if not (p.distance_to(Vector2(0, -8)) < 26.0 or p.distance_to(Vector2(24, 0)) < 12.0 or p.distance_to(Vector2(-24, -4)) < 12.0) or _covered(p):
			continue
		if i % 5 == 0:
			k.autumn(Vector3(p.x, FOOT, p.y), rng.range_f(2.6, 3.8))
		else:
			k.pine(Vector3(p.x, FOOT, p.y), rng.range_f(2.6, 4.8))
	for i: int in 2:
		_dead_ward(k, ThreeTerraceCitadel.DEAD_RING[i], i, rng)
	for s: Array in [[-51.0, -8.0, 22.0, 2.4], [52.0, -9.0, -8.0, 3.0], [-45.0, -4.0, -22.0, 2.8], [30.0, -14.0, 38.0, 2.0]]:
		_shard(k, Vector3(s[0], s[1], s[2]), s[3], int(absf(s[0]) * 7.0))
	return k


## Is this spot under a ward, or in the way of the stairs?
static func _covered(p: Vector2) -> bool:
	for g: Vector3 in ThreeTerraceCitadel.RING:
		if p.distance_to(Vector2(g.x, g.y)) < g.z + 1.6:
			return true
	for g: Vector4 in ThreeTerraceCitadel.DEAD_RING:
		if p.distance_to(Vector2(g.x, g.y)) < g.z + 1.4:
			return true
	return _open(p)


## One ward's piece of the island: a cliff that bulges, breaks into ledges and hangs down in roots.
static func _drum_of_rock(k: CitadelKit, c: Vector2, r: float, top: float, depth: float, rng: DeterministicStream, line: PackedVector2Array = []) -> void:
	var layers: Array[Array] = [[0.0, 1.0, 0.0], [0.5, 1.035, 0.01], [2.8, 1.0, 0.015], [3.3, 1.03, 0.02], [6.4, 0.97, 0.025], [7.0, 0.99, 0.03], [10.5, 0.86, 0.04], [14.5, 0.64, 0.06], [19.0, 0.34, 0.06], [23.0, 0.04, 0.0]]
	var n: int = 36
	var wide: Callable = func(a: float) -> float: return r if line.is_empty() else HomePlan.edge(line, c, a)
	if line.is_empty():
		disc(k, c, r * 1.0, top, "forest", 0.85)
	var rings: Array[PackedVector3Array] = []
	for l: Array in layers:
		var ring: PackedVector3Array = []
		for i: int in n:
			var q: Vector2 = c + Vector2.from_angle(TAU * i / n) * float(wide.call(TAU * i / n)) * (float(l[1]) + rng.range_f(-1.0, 1.0) * float(l[2]))
			ring.append(Vector3(q.x, top - (float(l[0]) + rng.range_f(-1.0, 1.0) * float(l[2]) * 14.0) * depth * lerpf(0.6, 1.0, r / 22.0), q.y))
		rings.append(ring)
	for j: int in rings.size() - 1:
		var dark: float = lerpf(1.1, 0.45, float(j) / rings.size())
		var run: float = 0.0
		for i: int in n:
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][(i + 1) % n]
			var e: Vector3 = rings[j + 1][(i + 1) % n]
			var d: Vector3 = rings[j + 1][i]
			var step: float = a.distance_to(b)
			var tall: float = a.distance_to(d)
			_face(k, [d, a, b, e], Vector3(a.x - c.x, 0.0 if j > 0 else r * 2.0, a.z - c.y), "cliff", [Vector2(run, tall), Vector2(run, 0), Vector2(run + step, 0), Vector2(run + step, tall)], dark * 0.72, dark)
			run += step
	for i: int in 13:
		var a: float = TAU * (i + rng.range_f(0.0, 0.8)) / 13.0
		var deep: float = rng.range_f(0.0, 1.0)
		var q: Vector2 = c + Vector2.from_angle(a) * float(wide.call(a)) * lerpf(0.93, 0.74, deep)
		var hang: float = top - lerpf(6.0, 11.0, deep) * depth
		if i % 4 == 1:
			k.drum(Vector3(q.x, hang - 2.4, q.y), 0.06, r * 0.035, 3.2, "crystal", "crystal", 5, 0.7)
		else:
			var long: float = rng.range_f(0.28, 0.50) * r * depth
			k.drum(Vector3(q.x, hang - long, q.y), 0.06, r * rng.range_f(0.07, 0.12), long + 1.0, "cliff", "cliff", 6)


## A ward that was full once. The walls are still up, mostly; the houses are not.
static func _dead_ward(k: CitadelKit, g: Vector4, which: int, rng: DeterministicStream) -> void:
	var c: Vector2 = Vector2(g.x, g.y)
	k.drum(Vector3(c.x, FOOT, c.y), g.z, g.z, g.w - FOOT, "moss_wall", "cobble", SIDES)
	for i: int in 7:
		var q: Vector2 = c + Vector2.from_angle(TAU * i / 7.0) * g.z * 0.62
		k.patch(q, g.z * 0.30, g.w + 0.015 + i * 0.001, "forest" if i % 2 == which else "mud", 900 + i, 1.15)
	_wall(k, c, g.z, g.w, 4.2, "moss_wall", "wall_top", "", 0.75)
	k.fine = 0.0
	plaza(k, c, g.z * 0.42, g.w + 0.03, "cobble", "wall_top", 0.72)
	for i: int in 9:
		var a: float = TAU * (i + 0.3) / 9.0
		var q: Vector2 = c + Vector2.from_angle(a) * g.z * 0.66
		if which == 0 or i % 3 == 0:
			k.autumn(Vector3(q.x, g.w, q.y), rng.range_f(2.4, 3.6))
			if which == 1:
				continue
		if which == 1:
			# Three walls and no roof
			k.at(Vector3(q.x, g.w, q.y), rad_to_deg(-a) - 90.0)
			k.box(Vector3(0, 0, -1.0), Vector3(2.8, rng.range_f(1.0, 2.0), 0.3), "moss_wall", "wall_top")
			k.box(Vector3(-1.3, 0, 0), Vector3(0.3, rng.range_f(0.6, 1.6), 2.0), "moss_wall", "wall_top")
			k.box(Vector3(1.3, 0, -0.3), Vector3(0.3, rng.range_f(0.4, 1.2), 1.4), "moss_wall", "wall_top")
			k.box(Vector3(0.2, 0, 0.3), Vector3(1.4, 0.16, 0.2), "dark_wood")
			k.at(Vector3.ZERO)
	# In the middle a ring like the one that brings people here. This one has gone out
	for i: int in 6:
		var q: Vector2 = c + Vector2.from_angle(TAU * i / 6.0) * 2.2
		k.box(Vector3(q.x, g.w, q.y), Vector3(0.5, [2.2, 0.7, 1.6, 0.4, 2.5, 1.1][i], 0.5), "moss_wall", "wall_top")
	k.drum(Vector3(c.x, g.w, c.y), 1.6, 1.5, 0.12, "wall", "dark", 16)


static func _shard(k: CitadelKit, p: Vector3, size: float, seed_value: int) -> void:
	k.at(p, seed_value * 37.0)
	k.drum(Vector3(0, -size * 1.7, 0), size * 0.08, size * 0.62, size * 0.95, "cliff", "", 7)
	k.drum(Vector3(0, -size * 0.75, 0), size * 0.62, size, size * 0.75, "cliff", "cobble", 7)
	if size > 2.0:
		k.pine(Vector3(size * 0.2, 0, 0), size * 1.25)
		k.box(Vector3(-size * 0.45, 0, 0.3), Vector3(0.5, size * 0.4, 0.5), "moss_wall", "wall_top")
	k.at(Vector3.ZERO)
