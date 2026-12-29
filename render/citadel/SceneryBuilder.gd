class_name SceneryBuilder extends RefCounted
## What holds the wards of a made settlement up, what stands about in what lies underneath, and the one big thing that
## can be seen from everywhere. Nobody walks here.

const NEAR: float = -3.0
## Floors that can also be open ground, and how light they are there. Anything else gets the wood that takes everything over.
const WILD: Dictionary = {"grass": 0.80, "forest": 0.95, "field_gold": 0.60, "field_green": 0.75, "dirt": 1.15, "path": 0.95, "leaf_gold": 0.62, "leaf": 0.9, "cliff": 1.05, "bone": 0.72}
const FAR: float = -30.0


static func _wild(look: Dictionary) -> String:
	for tile: String in look["floor"]:
		if WILD.has(tile):
			return tile
	return "forest"


static func _down(look: Dictionary) -> float:
	return NEAR if look["near"] else FAR


## How far a spot is from the nearest ward's edge, and whether it lies between a ward and the camera.
static func _off(p: Vector2) -> float:
	var best: float = INF
	for t: int in 3:
		var by: Vector2 = p - Vector2(ThreeTerraceCitadel.RING[t].x, ThreeTerraceCitadel.RING[t].y)
		best = minf(best, by.length() - ThreeTerraceCitadel.edge(t, by))
	for f: Array in ThreeTerraceCitadel.FLIGHTS:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, Vector2(f[0].x, f[0].z), Vector2(f[1].x, f[1].z)).distance_to(p) - 2.6)
	return best


static func _in_front(p: Vector2, wide: float) -> bool:
	return ThreeTerraceCitadel.RING.any(func(g: Vector3) -> bool: return p.y > g.y and p.y < g.y + g.z + 26.0 and absf(p.x - g.x) < g.z + wide)


# ------------------------------------------------------------------ what holds it up

static func hold(k: CitadelKit, look: Dictionary, rng: DeterministicStream) -> void:
	var down: float = _down(look) - 0.5
	for t: int in 3:
		var g: Vector3 = ThreeTerraceCitadel.RING[t]
		var c: Vector2 = Vector2(g.x, g.y)
		var top: float = ThreeTerraceCitadel.FLOOR[t] - 1.05
		var r: float = g.z * float({6: 1.1, 8: 1.05, -1: 1.06}.get(int(look["sides"][t]), 1.02))
		var tall: float = top - down
		if ThreeTerraceCitadel.planned():
			_hold_plan(k, t, look, top, down, rng)
			continue
		if look["hold"] != "rock":                       # the underside, or the light would come up through it
			k.drum(Vector3(c.x, top - 0.3, c.y), r * 0.96, r, 0.3, look["wall"], "", 24)
		match look["hold"]:
			"piles":
				for ring: Array in [[0.97, 18], [0.7, 10], [0.4, 6]]:
					for i: int in int(ring[1]):
						var p: Vector2 = c + Vector2.from_angle(TAU * (i + 0.5) / int(ring[1])) * g.z * float(ring[0])
						k.drum(Vector3(p.x, down, p.y), 0.44, 0.34, tall, "dark_wood", "", 7)
			"rock":
				IslandBuilder._drum_of_rock(k, c, r, top + 0.02, 1.15 if not look["near"] else 0.8, rng)
			"legs":
				for i: int in 9:
					var a: float = TAU * (i + 0.5) / 9.0
					var p: Vector2 = c + Vector2.from_angle(a) * g.z * 0.82
					k.at(Vector3(p.x, down, p.y), rad_to_deg(-a)).box(Vector3.ZERO, Vector3(2.6, tall, 2.2), look["wall"], "", 0.0, 0.5)
					k.box(Vector3(0, maxf(0.0, tall - 1.4), 0), Vector3(3.6, minf(1.4, tall), 4.6), look["wall"], look["lip"]).at(Vector3.ZERO)
			"stack":
				var y: float = top - 0.3
				var i: int = 0
				while y > down and i < 14:
					var thick: float = rng.range_f(1.2, 2.6)
					var wide: float = r * (0.93 if i % 2 == 0 else 0.78) * rng.range_f(0.92, 1.02) * (1.0 - i * 0.025)
					k.drum(Vector3(c.x + rng.range_f(-0.8, 0.8), y - thick, c.y + rng.range_f(-0.8, 0.8)), wide * 0.98, wide, thick, look["wall"] if i % 2 == 0 else "cliff", look["lip"], 20)
					y -= thick
					i += 1
			"column":
				k.drum(Vector3(c.x, top - 6.0, c.y), r * 0.5, r * 0.94, 5.8, look["wall"], "", 20)
				k.drum(Vector3(c.x, down, c.y), r * 0.56, r * 0.5, tall - 6.0, look["wall"], "", 20)
				for i: int in 10:
					var p: Vector2 = c + Vector2.from_angle(TAU * i / 10.0) * r * 0.54
					k.box(Vector3(p.x, down, p.y), Vector3(1.3, tall - 6.5, 1.3), look["lip"])
			"trunk":
				k.drum(Vector3(c.x, top - 5.0, c.y), r * 0.52, r * 0.9, 4.8, "logs", "", 16)
				k.drum(Vector3(c.x, down, c.y), r * 0.74, r * 0.52, tall - 5.0, "logs", "", 16)
				for i: int in 9:                            # roots, and boughs that end in leaves
					var a: float = TAU * (i + rng.range_f(0.0, 0.6)) / 9.0
					var p: Vector2 = c + Vector2.from_angle(a) * r * 0.98
					k.drum(Vector3(p.x, top - rng.range_f(4.0, 7.0), p.y), 1.6, 2.4, 2.2, "leaf", "leaf", 8)
					k.drum(Vector3(p.x, top - 5.6, p.y), 0.3, 0.6, 2.0, "logs", "", 6)


## The outline of a ward as a block of something: wide at the foot and at the top by these, from its middle.
static func _block(k: CitadelKit, t: int, foot: float, top: float, wide_foot: float, wide_top: float, tile: String, lid: String, off: Vector2 = Vector2.ZERO) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var c: Vector2 = Vector2(g.x, g.y) + off
	var line: PackedVector2Array = ThreeTerraceCitadel.OUTLINE[t]
	var run: float = 0.0
	for i: int in line.size():
		var p: Vector2 = line[i] - Vector2(g.x, g.y)
		var q: Vector2 = line[(i + 1) % line.size()] - Vector2(g.x, g.y)
		var step: float = p.distance_to(q)
		var a: Vector2 = c + p * wide_foot
		var b: Vector2 = c + p * wide_top
		var d: Vector2 = c + q * wide_top
		var e: Vector2 = c + q * wide_foot
		IslandBuilder._face(k, [Vector3(a.x, foot, a.y), Vector3(b.x, top, b.y), Vector3(d.x, top, d.y), Vector3(e.x, foot, e.y)], Vector3(p.x + q.x, 0, p.y + q.y), tile,
			[Vector2(run, top - foot), Vector2(run, 0), Vector2(run + step, 0), Vector2(run + step, top - foot)], 0.6, 1.0)
		if lid != "":
			IslandBuilder._face(k, [Vector3(c.x, top, c.y), Vector3(b.x, top, b.y), Vector3((b.x + d.x) / 2.0, top, (b.y + d.y) / 2.0), Vector3(d.x, top, d.y)], Vector3.UP, lid, [c, b, (b + d) / 2.0, d], 0.9, 0.9)
		run += step


## hold(), for a ward that is not round.
static func _hold_plan(k: CitadelKit, t: int, look: Dictionary, top: float, down: float, rng: DeterministicStream) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var c: Vector2 = Vector2(g.x, g.y)
	var tall: float = top - down
	var at: Callable = func(a: float, part: float) -> Vector2: return c + Vector2.from_angle(a) * ThreeTerraceCitadel.edge(t, Vector2.from_angle(a)) * part
	if look["hold"] != "rock":
		_block(k, t, top - 0.3, top, 0.97, 1.0, look["wall"], look["wall"])
	match look["hold"]:
		"piles":
			for ring: Array in [[0.96, 22], [0.7, 12], [0.4, 6]]:
				for i: int in int(ring[1]):
					var p: Vector2 = at.call(TAU * (i + 0.5) / int(ring[1]), float(ring[0]))
					k.drum(Vector3(p.x, down, p.y), 0.44, 0.34, tall, "dark_wood", "", 7)
		"rock":
			IslandBuilder._drum_of_rock(k, c, g.z, top + 0.02, 1.15 if not look["near"] else 0.8, rng, ThreeTerraceCitadel.OUTLINE[t])
		"legs":
			for i: int in 10:
				var a: float = TAU * (i + 0.5) / 10.0
				var p: Vector2 = at.call(a, 0.84)
				k.at(Vector3(p.x, down, p.y), rad_to_deg(-a)).box(Vector3.ZERO, Vector3(2.6, tall, 2.2), look["wall"], "", 0.0, 0.5)
				k.box(Vector3(0, maxf(0.0, tall - 1.4), 0), Vector3(3.6, minf(1.4, tall), 4.6), look["wall"], look["lip"]).at(Vector3.ZERO)
		"stack":
			var y: float = top - 0.3
			var i: int = 0
			while y > down and i < 14:
				var thick: float = rng.range_f(1.2, 2.6)
				var wide: float = (0.94 if i % 2 == 0 else 0.8) * rng.range_f(0.94, 1.02) * (1.0 - i * 0.025)
				_block(k, t, y - thick, y, wide * 0.98, wide, look["wall"] if i % 2 == 0 else "cliff", look["lip"], Vector2(rng.range_f(-0.7, 0.7), rng.range_f(-0.7, 0.7)))
				y -= thick
				i += 1
		"column":
			_block(k, t, top - 6.0, top - 0.2, 0.52, 0.95, look["wall"], "")
			_block(k, t, down, top - 6.0, 0.58, 0.52, look["wall"], "")
		"trunk":
			_block(k, t, top - 5.0, top - 0.2, 0.52, 0.92, "logs", "")
			_block(k, t, down, top - 5.0, 0.74, 0.52, "logs", "")
			for i: int in 10:
				var p: Vector2 = at.call(TAU * (i + rng.range_f(0.0, 0.6)) / 10.0, 0.98)
				k.drum(Vector3(p.x, top - rng.range_f(4.0, 7.0), p.y), 1.6, 2.4, 2.2, "leaf", "leaf", 8)
				k.drum(Vector3(p.x, top - 5.6, p.y), 0.3, 0.6, 2.0, "logs", "", 6)


## A way between two wards that is not a flight of steps: planks on trestles, a stone causeway on piers, or a ramp between
## two walls. It rises evenly, because that is how ThreeTerraceCitadel.height_at() has people walk it.
static func crossing(k: CitadelKit, i: int, look: Dictionary) -> void:
	var a: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][0]
	var b: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][1]
	var run: float = Vector2(b.x - a.x, b.z - a.z).length()
	var yaw: float = rad_to_deg(atan2(-(b.x - a.x), -(b.z - a.z)))
	var w: float = ThreeTerraceCitadel.STAIR_WIDTH
	var down: float = _down(look) - 0.5
	var kind: String = ThreeTerraceCitadel.LINK_KIND[i]
	var n: int = maxi(6, roundi(run / (0.62 if kind == "bridge" else 1.3)))
	k.at(Vector3(a.x, 0, a.z), yaw)
	for j: int in n:
		var z: float = -run * (j + 0.5) / n
		var y: float = lerpf(a.y, b.y, (j + 0.5) / n)
		var long: float = run / n
		match kind:
			"bridge":
				k.box(Vector3(0.05 * ((j * 7) % 3 - 1), y - 0.18, z), Vector3(w - 0.2 * ((j * 5) % 3), 0.2, long * 0.9), "planks", "planks", 0.0, 0.85)
				for s: float in [-1.0, 1.0]:
					k.box(Vector3(s * (w / 2.0 - 0.35), y - 0.42, z), Vector3(0.26, 0.26, long + 0.05), "dark_wood")
					k.box(Vector3(s * w / 2.0, y + 0.78 - 0.12 * absf(sin(j * PI / 4.0)), z), Vector3(0.09, 0.09, long + 0.04), "rope")
					if j % 4 == 0:
						k.drum(Vector3(s * w / 2.0, y - 0.3, z), 0.13, 0.11, 1.25, "dark_wood", "logs", 6)
				if j % 8 == 4:
					for s: float in [-1.0, 1.0]:
						k.drum(Vector3(s * (w / 2.0 - 0.3), down, z), 0.36, 0.26, y - 0.4 - down, "dark_wood", "", 7)
			"causeway":
				k.box(Vector3(0, y - 0.7, z), Vector3(w + 0.5, 0.72, long + 0.02), look["wall"], look["path"], 0.0, 0.7)
				for s: float in [-1.0, 1.0]:
					k.box(Vector3(s * (w / 2.0 + 0.1), y, z), Vector3(0.4, 0.62 if j % 3 != 1 else 0.34, long + 0.02), look["wall"], look["lip"])
				if j % 4 == 2:
					k.box(Vector3(0, down, z), Vector3(w - 0.6, y - 0.7 - down, 1.5), look["wall"], "", 0.0, 0.5)
					k.box(Vector3(0, y - 1.5, z), Vector3(w, 0.8, 2.6), look["wall"], "", 0.0, 0.6)
			"rampart":
				var foot: float = maxf(down, minf(a.y, 0.0) - 2.2)
				k.box(Vector3(0, foot, z), Vector3(w + 0.6, y - foot, long + 0.02), look["wall"], look["path"], 0.0, 0.5)
				for s: float in [-1.0, 1.0]:
					k.box(Vector3(s * (w / 2.0 + 0.25), y, z), Vector3(0.5, 0.95 if j % 2 == 0 else 0.6, long + 0.02), look["wall"], look["lip"])
	k.at(Vector3.ZERO)
	var along: Vector2 = Vector2(b.x - a.x, b.z - a.z).normalized()
	for end: Vector3 in [a, b]:
		for s: float in [-1.0, 1.0]:
			var p: Vector2 = Vector2(end.x, end.z) + along.orthogonal() * s * (w / 2.0 + 0.35)
			k.box(Vector3(p.x, end.y, p.y), Vector3(0.7, 0.9, 0.7), look["wall"], look["lip"])
			k.brazier(Vector3(p.x, end.y + 0.9, p.y), 0.75)


# ------------------------------------------------------------------ the land it lies in

## Beyond the wards: one rock under all of them, a cliff at their back, a rim all round, or small ground of its own.
static func land(k: CitadelKit, look: Dictionary, rng: DeterministicStream) -> void:
	var down: float = _down(look) - 0.5
	match look["lie"]:
		"joined":
			_mass(k, look, down, rng)
		"cliff":
			_heights(k, look, down, rng, false)
		"basin":
			_heights(k, look, down, rng, true)
	var many: int = int(look["outer"]) + (3 if look["lie"] == "outworks" else 0)
	var box: Rect2 = ThreeTerraceCitadel.CAMERA_LIMITS.grow(6.0)
	var placed: Array[Vector3] = []
	for i: int in 160:
		if placed.size() >= many:
			break
		var r: float = rng.range_f(4.5, 9.5)
		var p: Vector2 = Vector2(rng.range_f(box.position.x, box.end.x), rng.range_f(box.position.y, box.end.y))
		if _off(p) < r + 2.5 or placed.any(func(o: Vector3) -> bool: return p.distance_to(Vector2(o.x, o.y)) < r + o.z + 2.0):
			continue
		placed.append(Vector3(p.x, p.y, r))
		_outwork(k, look, p, r, rng.range_f(-1.5, 0.5) if _in_front(p, r) else rng.range_f(-1.0, 8.0), down, i, rng)


## One rock under all three wards, wooded where nothing was built.
static func _mass(k: CitadelKit, look: Dictionary, down: float, rng: DeterministicStream) -> void:
	var points: PackedVector2Array = []
	for g: Vector3 in ThreeTerraceCitadel.RING:
		points.append_array(IslandBuilder.circle(Vector2(g.x, g.y), g.z + 4.0, 24))
	var hull: PackedVector2Array = Geometry2D.convex_hull(points)
	var middle: Vector2 = Vector2.ZERO
	for g: Vector3 in ThreeTerraceCitadel.RING:
		middle += Vector2(g.x, g.y) / 3.0
	var top: float = -1.15
	var ground: String = _wild(look)
	var n: int = 56
	var rings: Array[PackedVector3Array] = []
	var edge: PackedVector2Array = []
	for i: int in n:
		var d: Vector2 = Vector2.from_angle(TAU * i / n)
		var far: float = 30.0
		for j: int in hull.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(middle, middle + d * 200.0, hull[j], hull[j + 1])
			if hit != null:
				far = middle.distance_to(hit)
		edge.append(middle + d * (far + 1.5 * sin(i * 1.7) + rng.range_f(0.0, 4.0)))
	for l: Array in [[0.0, 1.0], [0.12, 1.02], [0.3, 0.96], [0.34, 0.98], [0.62, 0.84], [1.0, 0.8 if look["near"] else 0.5]]:
		var ring: PackedVector3Array = []
		for p: Vector2 in edge:
			var q: Vector2 = middle + (p - middle) * (float(l[1]) + rng.range_f(-0.015, 0.015))
			ring.append(Vector3(q.x, lerpf(top, down, float(l[0])), q.y))
		rings.append(ring)
	for i: int in n:
		var m: Vector3 = Vector3(middle.x, top, middle.y)
		k.quad(m, rings[0][i], rings[0][i].lerp(rings[0][(i + 1) % n], 0.5), rings[0][(i + 1) % n], ground, [middle, edge[i], edge[i].lerp(edge[(i + 1) % n], 0.5), edge[(i + 1) % n]], WILD[ground], WILD[ground])
		for j: int in rings.size() - 1:
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][(i + 1) % n]
			var dark: float = lerpf(1.0, 0.5, float(j) / rings.size())
			var long: float = a.distance_to(b)
			var tall: float = a.distance_to(rings[j + 1][i])
			IslandBuilder._face(k, [rings[j + 1][i], a, b, rings[j + 1][(i + 1) % n]], Vector3(a.x - middle.x, 0.0, a.z - middle.y), "cliff",
				[Vector2(i * long, tall), Vector2(i * long, 0), Vector2((i + 1) * long, 0), Vector2((i + 1) * long, tall)], dark * 0.8, dark)
	for i: int in 170:
		var p: Vector2 = middle + (edge[rng.range_i(0, n - 1)] - middle) * sqrt(rng.range_f(0.02, 0.92))
		if _off(p) > 1.2:
			GroundBuilder._plant(k, Vector3(p.x, top, p.y), look["plant"][i % 2], rng.range_f(1.2, 2.2) if _in_front(p, 0.0) else rng.range_f(2.4, 4.6), rng)


## Great rocks at the back, or all the way round and lower toward the camera.
static func _heights(k: CitadelKit, look: Dictionary, down: float, rng: DeterministicStream, round: bool) -> void:
	var box: Rect2 = ThreeTerraceCitadel.CAMERA_LIMITS
	var middle: Vector2 = box.get_center()
	for i: int in 64 if round else 44:
		var a: float = TAU * i / 64.0 if round else PI * 1.02 + PI * 0.96 * i / 43.0
		var d: Vector2 = Vector2.from_angle(a)
		var p: Vector2 = middle + d * box.size * 0.5
		while _off(p) > 7.5 and p.distance_to(middle) > 8.0:      # as near as the wards let it come
			p -= d * 1.5
		p += d * rng.range_f(0.0, 5.0)
		var swell: float = 0.5 + 0.5 * sin(a * 5.0 + look["many"] * 30.0)      # shoulders and gaps, not a fence
		var s: float = rng.range_f(2.4, 4.2) + 3.0 * swell
		if _off(p) < s + 1.0:
			continue
		var high: float = rng.range_f(-2.4, -1.0) if _in_front(p, 5.0) else rng.range_f(4.0, 8.0) + 11.0 * swell if not round else rng.range_f(1.0, 4.0) + 7.0 * swell
		var tall: float = high - down
		k.at(Vector3(p.x, down, p.y), rng.range_f(0, 90))
		k.drum(Vector3.ZERO, s * 1.6, s * 1.05, tall * 0.62, "cliff", "forest", 6)
		k.drum(Vector3(rng.range_f(-0.9, 0.9), tall * 0.62, rng.range_f(-0.9, 0.9)), s * 0.9, s * 0.62, tall * 0.24, "cliff", "forest", 5)
		k.drum(Vector3(rng.range_f(-1.2, 1.2), tall * 0.86, rng.range_f(-1.2, 1.2)), s * 0.5, s * 0.12, tall * 0.14 + 0.6, "cliff", "cliff", 5)
		k.at(Vector3.ZERO)
		if i % 3 == 0:
			GroundBuilder._plant(k, Vector3(p.x, high, p.y), look["plant"][0], rng.range_f(2.0, 3.6), rng)


## Ground nobody lives on any more, or not yet: a field, a ruin, a wood or a yard of graves, each on its own footing.
static func _outwork(k: CitadelKit, look: Dictionary, p: Vector2, r: float, y: float, down: float, i: int, rng: DeterministicStream) -> void:
	var sides: int = maxi(0, int(look["sides"][i % 3]))
	k.drum(Vector3(p.x, y - 1.4, p.y), r * 0.97, r, 1.4, look["wall"], look["floor"][i % 3], sides if sides > 3 and sides < 20 else 18)
	k.drum(Vector3(p.x, down, p.y), r * (0.8 if look["near"] else 0.35), r * 0.86, y - 1.4 - down, "logs" if look["hold"] == "trunk" else "cliff" if look["hold"] == "rock" else look["wall"], "", 11)
	match rng.range_i(0, 3):
		0:                                              # rows of something, still in the ground
			for x: int in range(-3, 4):
				var half: float = sqrt(maxf(0.0, 0.64 - pow(x / 4.0, 2.0))) * r
				if half > 0.8:
					k.box(Vector3(p.x + x * r / 4.0, y, p.y), Vector3(r * 0.15, 0.3, half * 2.0), "fresh_earth", "field_green" if x % 2 == 0 else "field_gold")
		1:                                              # walls without a roof
			for j: int in 6:
				var a: float = TAU * j / 6.0
				k.at(Vector3(p.x + cos(a) * r * 0.62, y, p.y + sin(a) * r * 0.62), rad_to_deg(-a) + 90.0).box(Vector3.ZERO, Vector3(r * 0.42, rng.range_f(0.5, 3.2 if sin(a) < 0.0 else 1.2), 0.5), look["wall"], look["lip"])
			k.at(Vector3.ZERO)
		2:
			for j: int in 9:
				var q: Vector2 = p + Vector2.from_angle(rng.range_f(0, TAU)) * r * sqrt(rng.range_f(0.0, 0.7))
				GroundBuilder._plant(k, Vector3(q.x, y, q.y), look["plant"][j % 2], rng.range_f(1.6, 3.6), rng)
		3:
			for j: int in 12:
				var q: Vector2 = p + Vector2((j % 4 - 1.5) * r * 0.32, (j / 4 - 1) * r * 0.42)
				k.box(Vector3(q.x, y, q.y), Vector3(0.6, rng.range_f(0.5, 1.2), 0.22), "wall", "wall_top")
	# What is left of the bridge that led here
	var near: Vector3 = ThreeTerraceCitadel.RING[0]
	for g: Vector3 in ThreeTerraceCitadel.RING:
		if p.distance_to(Vector2(g.x, g.y)) - g.z < p.distance_to(Vector2(near.x, near.y)) - near.z:
			near = g
	var d: Vector2 = (Vector2(near.x, near.y) - p).normalized()
	for j: int in 3:
		var q: Vector2 = p + d * (r + 0.4 + j * 0.8)
		k.at(Vector3(q.x, y - 0.3 - j * 0.12, q.y), rad_to_deg(-d.angle()) + 90.0).box(Vector3.ZERO, Vector3(2.0 - j * 0.4, 0.25, 0.7), "planks")
	k.at(Vector3.ZERO)


# ------------------------------------------------------------------ what stands about

static func scatter(k: CitadelKit, look: Dictionary, rng: DeterministicStream) -> void:
	var down: float = _down(look)
	var near: bool = look["near"]
	var box: Rect2 = ThreeTerraceCitadel.CAMERA_LIMITS.grow(16.0)
	for i: int in int((70.0 if near else 54.0) * float(look["many"])):
		var p: Vector2 = Vector2(rng.range_f(box.position.x, box.end.x), rng.range_f(box.position.y, box.end.y))
		var size: float = rng.range_f(0.7, 1.35)
		if _off(p) < 4.5:
			continue
		var h: float = (rng.range_f(2.5, 7.0) if near else rng.range_f(9.0, 26.0)) * size
		if _in_front(p, 3.0):
			h *= 0.4
		_thing(k, look["around"], Vector3(p.x, down, p.y), h, size * (1.0 if near else 2.0), i, rng)


static func _thing(k: CitadelKit, kind: String, p: Vector3, h: float, s: float, i: int, rng: DeterministicStream) -> void:
	match kind:
		"spires":
			k.drum(p, s * 1.7, s, h, "cliff", "fresh_earth", 7)
			k.drum(p + Vector3(0, h, 0), s * 0.7, s * 0.2, h * 0.2, "cliff", "cliff", 6)
		"shards":
			IslandBuilder._shard(k, Vector3(p.x, minf(-2.0, p.y + h * 1.3), p.z), s * 1.3, i * 7)
		"towers":
			k.at(p, rng.range_f(0, 90)).box(Vector3.ZERO, Vector3(s * 2.4, h, s * 2.4), "moss_wall", "dark")
			k.box(Vector3(s * 0.8, h, 0), Vector3(s * 0.7, h * 0.16, s * 2.2), "moss_wall", "wall_top")
			k.box(Vector3(0, h * 0.7, s * 1.2), Vector3(s * 0.5, s * 0.8, 0.08), "window" if i % 4 == 0 else "dark").at(Vector3.ZERO)
		"ribs":
			var lean: float = rng.range_f(0, 180)
			for j: int in 5:
				var tall: float = h * (0.6 + 0.35 * sin((j + 0.5) / 5.0 * PI))
				k.at(p, lean)
				for side: float in [-1.0, 1.0]:
					k.box(Vector3(side * s * 1.8, 0, j * s * 1.2), Vector3(s * 0.4, tall * 0.7, s * 0.4), "bone")
					k.box(Vector3(side * s * 1.25, tall * 0.7, j * s * 1.2), Vector3(s * 1.3, s * 0.4, s * 0.4), "bone")
			k.at(Vector3.ZERO)
		"pines":
			k.pine(p, h * 1.15)
		"trees":
			k.drum(p, s * 0.8, s * 0.4, h * 0.7, "logs", "", 7)
			k.drum(p + Vector3(0, h * 0.55, 0), s * 2.6, s * 3.2, h * 0.18, "leaf", "leaf", 9)
			k.drum(p + Vector3(0, h * 0.73, 0), s * 3.0, s * 1.2, h * 0.24, "leaf", "forest", 9)
		"crystals":
			for j: int in 4:
				var a: float = TAU * j / 4.0 + i
				k.drum(p + Vector3(cos(a), 0, sin(a)) * s * 1.0, s * 0.7, 0.0, h * (0.45 + 0.18 * j), "crystal", "", 5, 0.25)
		"roofs":
			k.at(p, rng.range_f(0, 180)).box(Vector3.ZERO, Vector3(s * 3.6, h * 0.28, s * 2.6), "moss_wall")
			k.at(p + Vector3(0, h * 0.28, 0), rng.range_f(0, 180)).tent(Vector3.ZERO, s * 3.2, s * 4.0, h * 0.35 + 0.6, "slate" if i % 3 != 0 else "thatch").at(Vector3.ZERO)
		"stacks":
			k.drum(p, s * 1.1, s * 0.75, h * 1.1, "roof", "dark", 9)
			k.drum(p + Vector3(0, h * 1.1, 0), s * 0.95, s * 0.95, 0.4, "iron", "coal", 9)
			if i % 6 == 0:
				k.fires.append({"at": p + Vector3(0, h * 1.1 + 0.5, 0), "kind": "chimney"})
		"reeds":
			for j: int in 7:
				k.drum(p + Vector3(rng.range_f(-1.0, 1.0), 0, rng.range_f(-1.0, 1.0)), 0.08, 0.0, h * rng.range_f(0.3, 0.6), "hay" if j % 3 == 0 else "leaf", "", 4)
		"graves":
			for j: int in 5:
				k.at(p + Vector3((j - 2) * s * 1.2, 0, rng.range_f(-1.0, 1.0)), rng.range_f(-14, 14)).box(Vector3.ZERO, Vector3(s * 0.7, h * rng.range_f(0.2, 0.45), s * 0.25), "wall", "wall_top")
			k.at(Vector3.ZERO)
		"caps":
			k.drum(p, s * 0.6, s * 0.4, h * 0.75, "bone", "", 8)
			k.drum(p + Vector3(0, h * 0.7, 0), s * 2.4, s * 1.5, h * 0.1 + 0.3, "banner_red" if i % 3 != 0 else "rune_violet", "", 11)
			k.drum(p + Vector3(0, h * 0.8 + 0.3, 0), s * 1.5, s * 0.2, h * 0.08 + 0.2, "banner_red" if i % 3 != 0 else "rune_violet", "bone", 11)


# ------------------------------------------------------------------ the one big thing

## The nearest place to the middle of the island that is clear of every ward and hides none of them.
static func _mark_at() -> Vector2:
	var box: Rect2 = ThreeTerraceCitadel.CAMERA_LIMITS
	var best: Vector2 = Vector2(box.get_center().x, box.position.y - 8.0)
	var score: float = INF
	for i: int in 24:
		for j: int in 24:
			var p: Vector2 = box.position + box.size * Vector2(i / 23.0, j / 23.0)
			if _off(p) < 7.0:
				continue
			var s: float = p.distance_to(box.get_center()) + (34.0 if _in_front(p, 6.0) else 0.0)
			if s < score:
				score = s
				best = p
	return best


static func mark(k: CitadelKit, look: Dictionary, lamp: Color, rng: DeterministicStream) -> void:
	var at: Vector2 = _mark_at()
	var p: Vector3 = Vector3(at.x, NEAR, at.y)
	if not look["near"]:                                   # it needs something to stand on
		k.drum(Vector3(p.x, FAR, p.z), 3.4, 5.6, NEAR - FAR, "cliff", "cobble", 9)
	match look["mark"]:
		"bell":
			DimensionBuilder._bell_tower(k, p, lamp)
		"hands":
			DimensionBuilder._drowned_hands(k, p, lamp)
		"tree":
			DimensionBuilder._dead_tree(k, p, rng)
		"arch":
			DimensionBuilder._broken_arch(k, p)
		"statue":
			figure(k, p, 14.0, look["lip"])
			k.lamp(p + Vector3(0, 9.0, 3.0), 9.0, lamp, 1.4, true)
		"door":                                            # nothing behind it, and light under it
			for s: float in [-1.0, 1.0]:
				k.box(p + Vector3(s * 3.2, 0, 0), Vector3(1.4, 11.0, 1.6), "ashlar", "marble")
				k.box(p + Vector3(s * 1.25, 0.4, 0), Vector3(2.4, 10.2, 0.5), "dark_wood", "", 0.0)
				k.box(p + Vector3(s * 0.4, 5.0, 0.35), Vector3(0.3, 0.9, 0.2), "gold")
			k.box(p + Vector3(0, 11.0, 0), Vector3(8.6, 1.3, 2.0), "ashlar", "marble")
			k.box(p + Vector3(0, 0, 0), Vector3(5.0, 0.4, 0.7), "flame", "", 1.0)
			k.lamp(p + Vector3(0, 1.0, 2.0), 9.0, lamp, 1.8, true)
		"ship":
			k.at(p, 24.0)
			for i: int in 7:
				var wide: float = [1.2, 3.0, 4.0, 4.4, 4.2, 3.4, 2.4][i]
				k.box(Vector3(0, 0, (i - 3) * 2.2), Vector3(wide, 3.0 + absf(i - 3.0) * 0.5, 2.25), "logs", "planks")
			k.drum(Vector3(0, 3.0, 1.0), 0.32, 0.2, 10.0, "dark_wood", "", 7)
			k.box(Vector3(0, 9.6, 1.0), Vector3(6.4, 0.25, 0.25), "dark_wood")
			k.hang(Vector3(-0.6, 9.6, 1.2), 4.6, 4.4, "tatter", 0.6)
			k.at(Vector3.ZERO)
			k.lamp(p + Vector3(0, 5.0, 3.0), 7.0, lamp, 1.4, true)
		"lighthouse":
			for i: int in 5:
				k.drum(p + Vector3(0, i * 2.6, 0), 2.6 - i * 0.28, 2.32 - i * 0.28, 2.6, "marble" if i % 2 == 0 else "roof", "", 14)
			k.drum(p + Vector3(0, 13.0, 0), 1.9, 1.9, 0.3, "iron", "iron", 14)
			k.drum(p + Vector3(0, 13.3, 0), 0.9, 0.9, 1.5, "flame", "", 8, 1.0)
			k.drum(p + Vector3(0, 14.8, 0), 1.6, 0.0, 1.5, "slate", "", 10)
			k.lamp(p + Vector3(0, 14.0, 1.4), 14.0, lamp, 2.0, true)
		"moon":                                            # it came down, and is still lit
			for i: int in 6:
				var a: float = -PI / 2.0 + PI * i / 6.0
				var b: float = -PI / 2.0 + PI * (i + 1) / 6.0
				k.drum(p + Vector3(0, 4.4 + sin(a) * 5.4, 0), maxf(0.05, cos(a) * 5.4), maxf(0.05, cos(b) * 5.4), (sin(b) - sin(a)) * 5.4, "ashlar" if i % 2 == 0 else "wall_top", "", 14, 0.10)
			k.lamp(p + Vector3(0, 5.0, 5.4), 14.0, lamp, 1.6, true)
		"obelisk":
			k.box(p, Vector3(5.0, 1.2, 5.0), look["wall"], look["lip"])
			k.drum(p + Vector3(0, 1.2, 0), 2.2, 1.3, 13.0, "slate", "", 4)
			k.drum(p + Vector3(0, 14.2, 0), 1.3, 0.0, 2.0, "gold", "", 4)
			k.box(p + Vector3(0, 6.0, 1.1), Vector3(1.1, 3.4, 1.0), "rune", "", 0.6)
			k.lamp(p + Vector3(0, 7.5, 2.4), 9.0, lamp, 1.6, true)
		"ribcage":
			for i: int in 7:
				var tall: float = 5.0 + 6.0 * sin((i + 0.6) / 7.4 * PI)
				for s: float in [-1.0, 1.0]:
					k.box(p + Vector3((i - 3) * 2.2, 0, s * 3.0), Vector3(0.7, tall * 0.7, 0.7), "bone")
					k.box(p + Vector3((i - 3) * 2.2, tall * 0.7, s * 2.2), Vector3(0.6, tall * 0.22, 1.8), "bone")
					k.box(p + Vector3((i - 3) * 2.2, tall * 0.88, s * 0.9), Vector3(0.6, tall * 0.08 + 0.3, 1.8), "bone")
			k.drum(p + Vector3(9.8, 0, 0), 2.0, 1.4, 3.0, "bone", "bone", 8)
			k.lamp(p + Vector3(0, 3.0, 0), 9.0, lamp, 1.4, true)
		"wheel":
			for i: int in 20:
				var a: float = TAU * i / 20.0
				k.box(p + Vector3(cos(a) * 6.0, 6.0 + sin(a) * 6.0, 0), Vector3(1.7, 1.0, 1.1), "iron", "coal")
				if i % 2 == 0:
					k.box(p + Vector3(cos(a) * 7.0, 6.1 + sin(a) * 7.0, 0), Vector3(1.0, 1.0, 0.9), "gold")
				if i % 5 == 0:
					for j: int in 4:
						k.box(p + Vector3(cos(a) * (1.2 + j * 1.2), 6.2 + sin(a) * (1.2 + j * 1.2), 0), Vector3(1.0, 0.8, 0.6), "iron")
			k.drum(p + Vector3(0, 5.5, 0.2), 1.3, 1.3, 1.6, "gold", "gold", 10)
			k.lamp(p + Vector3(0, 6.5, 2.0), 9.0, lamp, 1.4, true)


## Somebody in a long coat with their head bowed. Nobody knows who.
static func figure(k: CitadelKit, p: Vector3, h: float, tile: String) -> void:
	k.box(p, Vector3(h * 0.42, h * 0.14, h * 0.42), "wall", "wall_top")
	var y: Vector3 = p + Vector3(0, h * 0.14, 0)
	k.drum(y, h * 0.17, h * 0.09, h * 0.42, tile, "", 9)
	k.drum(y + Vector3(0, h * 0.40, 0), h * 0.09, h * 0.13, h * 0.20, tile, tile, 9)
	k.drum(y + Vector3(0, h * 0.60, h * 0.02), h * 0.05, h * 0.075, h * 0.07, tile, "", 8)
	k.drum(y + Vector3(0, h * 0.67, h * 0.02), h * 0.075, h * 0.03, h * 0.08, tile, tile, 8)
	for s: float in [-1.0, 1.0]:
		k.box(y + Vector3(s * h * 0.14, h * 0.26, h * 0.02), Vector3(h * 0.05, h * 0.32, h * 0.07), tile)
	k.box(y + Vector3(0, h * 0.24, h * 0.12), Vector3(h * 0.26, h * 0.05, h * 0.06), tile)
