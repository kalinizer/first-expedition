class_name IslandBuilder extends RefCounted
## The outline of the floating island and what follows it: round floors, ring paving, rim walls, the rock
## underneath. The three wards bulge out of the old rectangles, so stations, stairs and paths stay put.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
const STEPS: int = 40

## Each ward is an oval of its own, cut where it meets the next, so the outline is pinched between them and
## the three read as separate rings from far away. Centre (z) and radii (x, z) of the lower ward and the keep.
const LOWER_Z: float = 12.0
const LOWER: Vector2 = Vector2(23.0, 11.0)
const KEEP_Z: float = -11.5
const KEEP: Vector2 = Vector2(20.5, 9.8)
## The middle ward ends in a round bastion on each side: distance of its centre from the middle line, and radii.
const BASTION_X: float = 15.0
const BASTION: Vector2 = Vector2(9.0, 5.5)


## A point on a ward's rim. t runs from 0 at the right end over 0.5 at the far point of the bulge to 1 at the left end.
static func rim_at(ward: int, t: float, size: float = 1.0) -> Vector2:
	var r: Vector2 = LOWER if ward == 0 else KEEP
	var past: float = asin((LOWER_Z - ThreeTerraceCitadel.Z_LOW_MID) / r.y) if ward == 0 else asin((ThreeTerraceCitadel.Z_MID_HIGH - KEEP_Z) / r.y)
	var a: float = lerpf(-past, PI + past, t)
	return Vector2(cos(a) * r.x * size, LOWER_Z + sin(a) * r.y * size if ward == 0 else KEEP_Z - sin(a) * r.y * size)


## The rim of a ward in the xz plane, from its right end to its left end. size 1 is the edge itself.
static func rim(ward: int, size: float = 1.0) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in STEPS + 1:
		out.append(rim_at(ward, float(i) / STEPS, size))
	return out


## One bastion's rim, front to back. side is 1 for the right one.
static func bastion(side: float, size: float = 1.0) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var reach: float = asin(ThreeTerraceCitadel.Z_LOW_MID / BASTION.y)
	for i: int in 13:
		var a: float = lerpf(reach, -reach, i / 12.0)
		out.append(Vector2(side * (BASTION_X + cos(a) * BASTION.x * size), sin(a) * BASTION.y * size))
	return out


## The whole island as one closed loop.
static func outline() -> PackedVector2Array:
	var out: PackedVector2Array = rim(0)
	out.append_array(bastion(-1.0))
	var back: PackedVector2Array = rim(2)
	back.reverse()
	out.append_array(back)
	var right: PackedVector2Array = bastion(1.0)
	right.reverse()
	out.append_array(right)
	return out


# ------------------------------------------------------------------ floors

## A face that looks the way it is told to, whatever order its corners come in. a and d are the lower corners.
static func _face(k: CitadelKit, p: Array[Vector3], out: Vector3, tile: String, uv: Array[Vector2], low: float, high: float, glow: float = 0.0) -> void:
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(out) < 0.0:
		p.reverse()
		uv.reverse()
	k.quad(p[0], p[1], p[2], p[3], tile, uv, low, high, glow)


## Fills a ward with one tile, in strips from the left edge to the right.
static func floor_of(k: CitadelKit, ward: int, y: float, tile: String, shade: float = 1.0) -> void:
	var edge: PackedVector2Array = bastion(1.0) if ward == 1 else rim(ward)
	var last: int = edge.size() - 1 if ward == 1 else STEPS / 2
	for i: int in last:
		var a: Vector2 = edge[i]
		var b: Vector2 = edge[i + 1]
		_face(k, [Vector3(-a.x, y, a.y), Vector3(-b.x, y, b.y), Vector3(b.x, y, b.y), Vector3(a.x, y, a.y)], Vector3.UP, tile,
			[Vector2(-a.x, a.y), Vector2(-b.x, b.y), b, a], shade, shade)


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


# ------------------------------------------------------------------ walls

## A wall of separate stones along a line. heights says how far each one stands above the floor; 0 leaves a gap.
static func wall(k: CitadelKit, line: PackedVector2Array, base: float, floor_y: float, heights: Callable, thick: float, tile: String, lip: String, merlons: bool = false) -> void:
	for i: int in line.size() - 1:
		var h: float = heights.call(i)
		if h <= 0.0:
			continue
		var d: Vector2 = line[i + 1] - line[i]
		var mid: Vector2 = (line[i] + line[i + 1]) / 2.0
		k.at(Vector3(mid.x, base, mid.y), rad_to_deg(atan2(-d.y, d.x)))
		k.box(Vector3.ZERO, Vector3(d.length() + 0.12, floor_y + h - base, thick), tile, lip, 0.0, 0.5)
		if merlons:
			k.box(Vector3(0, floor_y + h - base, 0), Vector3(d.length() * 0.5, 0.45, thick * 0.8), tile, lip)
	k.at(Vector3.ZERO)


static func tower(k: CitadelKit, at: Vector2, base: float, top: float, r: float, tile: String, lip: String, roof: String, banner: String = "") -> void:
	var p: Vector3 = Vector3(at.x, base, at.y)
	k.drum(p, r * 1.12, r, top - base, tile, lip, 12)
	k.drum(p + Vector3(0, top - base, 0), r * 1.18, r * 1.18, 0.35, tile, lip, 12)
	if roof != "":
		k.drum(p + Vector3(0, top - base + 0.35, 0), r * 1.1, 0.0, r * 1.35, roof, "", 12)
		k.drum(p + Vector3(0, top - base + 0.3 + r * 1.35, 0), 0.12, 0.0, 0.5, "gold", "", 5)
	if banner != "":
		k.hang(Vector3(at.x, top - 0.35, at.y + r * 1.13), r * 0.75, r * 1.3, banner, 0.35)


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


# ------------------------------------------------------------------ the rock

static func rock() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 0.0
	var rng: DeterministicStream = DeterministicStream.new(4812)
	var edge: PackedVector2Array = outline()
	var n: int = edge.size()
	var pivot: Vector2 = Vector2(0, 1)
	# depth, size, raggedness. Ledges stick out where a size is larger than the one above it
	var layers: Array[Array] = [[-0.02, 0.995, 0.0], [-0.45, 1.022, 0.008], [-2.6, 0.985, 0.012], [-3.0, 1.012, 0.02], [-6.0, 0.965, 0.02], [-6.6, 0.985, 0.03],
		[-10.5, 0.90, 0.035], [-14.0, 0.76, 0.05], [-18.5, 0.50, 0.08], [-24.0, 0.18, 0.08], [-28.0, 0.02, 0.0]]
	var rings: Array[PackedVector3Array] = []
	for l: Array in layers:
		var ring: PackedVector3Array = []
		for i: int in n:
			var q: Vector2 = pivot + (edge[i] - pivot) * (float(l[1]) + rng.range_f(-1.0, 1.0) * float(l[2]))
			ring.append(Vector3(q.x, float(l[0]) + rng.range_f(-1.0, 1.0) * float(l[2]) * 8.0, q.y))
		rings.append(ring)
	for j: int in rings.size() - 1:
		var dark: float = lerpf(1.12, 0.45, float(j) / rings.size())
		var run: float = 0.0
		for i: int in n:
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][(i + 1) % n]
			var c: Vector3 = rings[j + 1][(i + 1) % n]
			var d: Vector3 = rings[j + 1][i]
			var step: float = a.distance_to(b)
			var tall: float = a.distance_to(d)
			var out: Vector3 = Vector3(a.x - pivot.x, 0.0 if j > 0 else 40.0, a.z - pivot.y)
			_face(k, [d, a, b, c], out, "cobble" if j == 0 else "cliff", [Vector2(run, tall), Vector2(run, 0), Vector2(run + step, 0), Vector2(run + step, tall)], dark * 0.72, dark)
			run += step
	# Roots of rock hanging from the edge, with crystal between them: the light the island stands on
	for i: int in 46:
		var e: Vector2 = edge[(i * 7 + 2) % n]
		var deep: float = rng.range_f(0.0, 1.0)
		var q: Vector2 = pivot + (e - pivot) * lerpf(0.95, 0.78, deep)
		var top: float = lerpf(-6.5, -12.5, deep)
		if i % 4 == 0:
			var size: float = rng.range_f(0.5, 1.0)
			k.drum(Vector3(q.x, top - size * 2.4, q.y), 0.05, size * 0.6, size * 3.0, "crystal", "crystal", 5, 0.7)
		else:
			var long: float = rng.range_f(4.0, 9.0)
			k.drum(Vector3(q.x, top - long, q.y), 0.06, rng.range_f(1.0, 2.1), long, "cliff", "cliff", 6)
	# Pieces that broke off and never fell
	for s: Array in [[-32.0, -5.0, 13.0, 2.6], [32.5, -6.0, 7.0, 3.0], [-31.0, -1.0, -9.0, 2.3], [30.5, -9.0, 19.0, 1.7]]:
		_shard(k, Vector3(s[0], s[1], s[2]), s[3], int(absf(s[0]) * 7.0))
	return k


static func _shard(k: CitadelKit, p: Vector3, size: float, seed_value: int) -> void:
	k.at(p, seed_value * 37.0)
	k.drum(Vector3(0, -size * 1.7, 0), size * 0.08, size * 0.62, size * 0.95, "cliff", "", 7)
	k.drum(Vector3(0, -size * 0.75, 0), size * 0.62, size, size * 0.75, "cliff", "cobble", 7)
	if size > 2.0:
		k.pine(Vector3(size * 0.2, 0, 0), size * 1.25)
		k.box(Vector3(-size * 0.45, 0, 0.3), Vector3(0.5, size * 0.4, 0.5), "moss_wall", "wall_top")
	k.at(Vector3.ZERO)
