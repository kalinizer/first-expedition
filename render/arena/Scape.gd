class_name Scape extends RefCounted
## Draws the ground of a floor to explore as Country says it lies: woods, crags, lakes and rivers, trodden tracks, and the
## houses that are left. What stands towards the camera from open ground stays low, so it never hides anybody.

var set_: ArenaSet
var land: Country
var into: PackedFloat32Array             # metres from every cell to the nearest open one
var south: PackedFloat32Array            # metres of cover to the north of a cell before the ground is open again
var lie: PackedFloat32Array              # height of every corner
var depth: ImageTexture                  # how much of the ground round a cell is under water, for its colour and its shore
var _wet: PackedFloat32Array


func _init(s: ArenaSet) -> void:
	set_ = s
	land = s._bp.land
	var n: int = land.wide * land.deep
	into.resize(n)
	south.resize(n)
	for i: int in n:
		into[i] = 0.0 if land.solid[i] == Country.OPEN else 99.0
	for turn: int in 2:
		for a: int in n:
			var i: int = a if turn == 0 else n - 1 - a
			var x: int = i % land.wide
			var y: int = i / land.wide
			var d: int = -1 if turn == 0 else 1
			if x + d >= 0 and x + d < land.wide:
				into[i] = minf(into[i], into[i + d] + Country.CELL)
			if y + d >= 0 and y + d < land.deep:
				into[i] = minf(into[i], into[i + d * land.wide] + Country.CELL)
	for i: int in n:
		south[i] = 0.0 if land.solid[i] == Country.OPEN else 8.0 if i < land.wide else south[i - land.wide] + Country.CELL
	_soak()
	lie.resize((land.wide + 1) * (land.deep + 1))
	for y: int in land.deep + 1:
		for x: int in land.wide + 1:
			var p: Vector2 = Vector2(x, y) * Country.CELL
			var h: float = 0.0
			var kind: int = kind_at(p)
			var d: float = minf(minf(_of(into, x, y), _of(into, x - 1, y)), minf(_of(into, x, y - 1), _of(into, x - 1, y - 1)))
			if kind == Country.ROCK and d > 0.0:
				var bump: float = 0.5 + 0.5 * s._coarse.get_noise_2d(p.x * 2.2 + 40.0, p.y * 2.2)
				h = minf(smoothstep(0.0, 1.7, d) * (1.0 + 2.2 * bump), 0.15 + 0.62 * _of(south, x, y))
			elif kind == Country.WOOD:
				h = 0.22 * smoothstep(0.0, 1.5, d) * (1.0 + s._coarse.get_noise_2d(p.x * 3.0, p.y * 3.0))
			var wet: float = (_of(_wet, x, y) + _of(_wet, x - 1, y) + _of(_wet, x, y - 1) + _of(_wet, x - 1, y - 1)) * 0.25
			if wet > 0.0:                 # a shore that runs on, whatever the cells it is made of
				h = lerpf(h, -0.85, smoothstep(0.28, 0.9, wet))
			lie[y * (land.wide + 1) + x] = h


func _soak() -> void:
	var n: int = land.wide * land.deep
	_wet.resize(n)
	for i: int in n:
		_wet[i] = 1.0 if land.solid[i] == Country.WATER else 0.0
	for pass_by: int in 4:                   # along, across, and once more
		var from: PackedFloat32Array = _wet.duplicate()
		var step: Vector2i = Vector2i(1, 0) if pass_by % 2 == 0 else Vector2i(0, 1)
		for y: int in land.deep:
			for x: int in land.wide:
				_wet[y * land.wide + x] = (_of(from, x - step.x, y - step.y) + _of(from, x, y) * 2.0 + _of(from, x + step.x, y + step.y)) * 0.25
	var img: Image = Image.create(land.wide, land.deep, false, Image.FORMAT_L8)
	for i: int in n:
		img.set_pixel(i % land.wide, i / land.wide, Color(_wet[i], _wet[i], _wet[i]))
	depth = ImageTexture.create_from_image(img)


func _of(what: PackedFloat32Array, x: int, y: int) -> float:
	return what[clampi(y, 0, land.deep - 1) * land.wide + clampi(x, 0, land.wide - 1)]


## What lies somewhere, and beyond the edge whatever lies at it.
func kind_at(p: Vector2) -> int:
	return land.solid[clampi(floori(p.y / Country.CELL), 0, land.deep - 1) * land.wide + clampi(floori(p.x / Country.CELL), 0, land.wide - 1)]


func deep_in(p: Vector2) -> float:
	return _of(into, floori(p.x / Country.CELL), floori(p.y / Country.CELL)) + maxf(0.0, set_._outside(p))


func cover_north(p: Vector2) -> float:
	return _of(south, floori(p.x / Country.CELL), floori(p.y / Country.CELL)) + maxf(0.0, p.y - set_._d)


func height(p: Vector2) -> float:
	var q: Vector2 = p / Country.CELL
	var x: int = clampi(floori(q.x), 0, land.wide - 1)
	var y: int = clampi(floori(q.y), 0, land.deep - 1)
	var u: float = clampf(q.x - x, 0.0, 1.0)
	var v: float = clampf(q.y - y, 0.0, 1.0)
	var i: int = y * (land.wide + 1) + x
	return land.rise(p) + lerpf(lerpf(lie[i], lie[i + 1], u), lerpf(lie[i + land.wide + 1], lie[i + land.wide + 2], u), v)


## r path, g grass, b wet, as in ArenaSet._cover.
func cover(p: Vector2, n: float, f: float) -> Vector3:
	var c: Vector3 = Vector3(0.12 + n * 0.55, n * 0.95 + 0.20, 0.0)
	var i: int = clampi(floori(p.y / Country.CELL), 0, land.deep - 1) * land.wide + clampi(floori(p.x / Country.CELL), 0, land.wide - 1)
	match land.solid[i]:
		Country.WOOD:
			c = Vector3(0.0, 0.85 + n * 0.3, 0.0)
		Country.ROCK:
			c = Vector3(0.15, 0.25 + n * 0.9, 0.0)
		Country.WATER:
			c = Vector3(0.0, 0.0, 0.7)
	if land.solid[i] == Country.OPEN and land.trod[i] > 0:
		c.x = maxf(c.x, 0.35 + 0.18 * land.trod[i] + f * 0.25)
		c.y -= 0.5
	return c


# ------------------------------------------------------------------ what stands on it

func dress() -> void:
	var s: ArenaSet = set_
	for w: Dictionary in land.walls:
		_part(((w["a"] as Vector2) + (w["b"] as Vector2)) * 0.5)
		_wall(w)
	for h: Dictionary in land.houses:
		_part(h["at"])
		if int(h["part"]) >= 0:
			Ruins.live_in(s, h, int(h["part"]))
	for r: int in land.sites.size():
		_part(land.sites[r])
		Ruins.furnish(s, r)
	_high = Places.landmark(s._bp).get("at", Vector2.INF)
	if _high.is_finite():
		_part(_high)
		Landmark.raise(s)
	_grow()
	s._k = s._whole


## What is built from here on goes with everything else in this corner of the land, so that what is out of the picture is not drawn.
var _high: Vector2 = Vector2.INF         # where the tall thing of this floor stands: nothing grows there


func _part(p: Vector2) -> void:
	set_._part(Vector2i((p / 13.0).floor()))


func _wall(w: Dictionary) -> void:
	var s: ArenaSet = set_
	var a: Vector2 = w["a"]
	var b: Vector2 = w["b"]
	var home: Dictionary = land.houses[w["of"]]
	var out: Vector2 = ((a + b) * 0.5 - (home["at"] as Vector2)).normalized()
	# The side towards the camera has come down further than the others
	var tall: float = lerpf(1.55, 0.62, smoothstep(-0.2, 0.75, out.y))
	Ruins.wall(s, a, b, tall)


## Trees, bushes, crags and reeds over everything nobody can walk on, and a little way beyond the edge.
func _grow() -> void:
	var s: ArenaSet = set_
	var step: float = 1.55
	var y: float = -4.0
	while y < s._d + 4.0:
		var x: float = -5.0
		while x < s._w + 5.0:
			var p: Vector2 = Vector2(x, y) + Vector2(s._rng.range_f(-0.62, 0.62), s._rng.range_f(-0.62, 0.62))
			x += step
			var d: float = deep_in(p)
			if d < 0.35 or _high.distance_to(p) < 2.6:
				continue
			var room: float = cover_north(p)
			s._wood(Vector2i((p / 19.0).floor()))
			match kind_at(p):
				Country.WOOD:
					if d < 1.1 and s._rng.chance(0.45):
						s._bush(p, s._rng.range_f(0.6, 1.0))
					elif room > 2.3 and s._rng.chance(0.72):
						s._tree(p, minf(s._rng.range_f(2.9, 4.7), room * 1.25))
					elif s._rng.chance(0.7):
						s._bush(p, s._rng.range_f(0.5, 0.95) if room < 1.4 else s._rng.range_f(0.8, 1.3))
				Country.ROCK:
					if s._rng.chance(0.42 if d < 1.6 else 0.16):
						s._boulder(p, minf(s._rng.range_f(0.45, 1.25), 0.4 + room * 0.3))
					elif d > 1.2 and room > 2.6 and s._rng.chance(0.10):
						s._tree(p, s._rng.range_f(2.2, 3.2))
				Country.WATER:
					if d < 0.8 and s._rng.chance(0.22):
						s._k.piece("reeds", s._on(p, 0.0), s._rng.range_f(0, 360), Vector3.ONE * s._rng.range_f(0.5, 0.9))
		y += step
