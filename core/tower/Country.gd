class_name Country extends RefCounted
## The ground of a floor to explore, as it lies: open, or woods, rock, water, or what still stands of a wall. Wilds grows it.
## It answers who can get where, what is in the way of an eye, and which way leads round. Nothing in here changes during a
## fight, and what it remembers is only what it would work out again, so none of it is ever saved.

enum {OPEN, WOOD, ROCK, WATER, WALL}

const CELL: float = 0.5                  # how fine the ground is
const STEP: float = 0.3                  # how fine a line across it is walked
const FAR: float = 16.0                  # nobody has anything to do with each other over this distance

var wide: int                            # in cells
var deep: int
var solid: PackedByteArray
var under: PackedByteArray               # what would be there if nobody had ever cleared it
var trod: PackedByteArray                # 0 to 3: how much a cell was walked on when somebody lived here
var owner: PackedInt32Array              # which part of the floor a cell belongs to
var sites: Array[Vector2] = []           # the middle of each part
var room_for: Array[float] = []          # and how much free ground is round it
var walls: Array[Dictionary] = []        # {a, b, of}: every stretch of wall that still stands, of which house
var houses: Array[Dictionary] = []       # {at, turn, size, part}: part is -1 for those nobody has a use for
var high: PackedFloat32Array              # metres above the lowest ground, for every corner of a whole metre
var river: Array[Vector3] = []           # x, z, half its width: where water runs through, fords and all
var graph: Dictionary = {}               # part -> [{to, at}]: where one leads into the other
var start: int = 0
var goal: int = 0
var _nav: AStarGrid2D
var _legs: Dictionary = {}
var _lines: Dictionary = {}
var _near: Dictionary = {}
var _onto_it: Dictionary = {}


func size() -> Vector2:
	return Vector2(wide, deep) * CELL


func at(p: Vector2) -> int:
	var x: int = floori(p.x / CELL)
	var y: int = floori(p.y / CELL)
	return solid[y * wide + x] if x >= 0 and y >= 0 and x < wide and y < deep else ROCK


## How high the ground is there, in metres.
func rise(p: Vector2) -> float:
	if high.is_empty():
		return 0.0
	var nx: int = wide >> 1
	var ny: int = deep >> 1
	var x: int = clampi(floori(p.x), 0, nx - 1)
	var y: int = clampi(floori(p.y), 0, ny - 1)
	var u: float = clampf(p.x - x, 0.0, 1.0)
	var v: float = clampf(p.y - y, 0.0, 1.0)
	var i: int = y * (nx + 1) + x
	return lerpf(lerpf(high[i], high[i + 1], u), lerpf(high[i + nx + 1], high[i + nx + 2], u), v)


func part_of(p: Vector2) -> int:
	return owner[clampi(floori(p.y / CELL), 0, deep - 1) * wide + clampi(floori(p.x / CELL), 0, wide - 1)]


## Nothing underfoot all the way. Whoever stands half in a bush is not held against them.
func open_line(from: Vector2, to: Vector2, past_water: bool = false) -> bool:
	var n: int = ceili(from.distance_to(to) / STEP)
	for i: int in range(1, n):
		var k: int = at(from.lerp(to, float(i) / n))
		if k != OPEN and not (past_water and k == WATER):
			return false
	return true


## Whether somebody who walks straight there arrives: every cell the line touches is open. Finer than open_line, which can miss a corner
## that keep_out then stops them at, for good.
func passes(from: Vector2, to: Vector2) -> bool:
	var x: int = floori(from.x / CELL)
	var y: int = floori(from.y / CELL)
	var tx: int = floori(to.x / CELL)
	var ty: int = floori(to.y / CELL)
	if tx < 0 or ty < 0 or tx >= wide or ty >= deep or x < 0 or y < 0 or x >= wide or y >= deep:
		return false
	var d: Vector2 = to - from
	var sx: int = 1 if d.x > 0.0 else -1
	var sy: int = 1 if d.y > 0.0 else -1
	var by_x: float = CELL / absf(d.x) if d.x != 0.0 else INF
	var by_y: float = CELL / absf(d.y) if d.y != 0.0 else INF
	var next_x: float = ((x + (1 if sx > 0 else 0)) * CELL - from.x) / d.x if d.x != 0.0 else INF
	var next_y: float = ((y + (1 if sy > 0 else 0)) * CELL - from.y) / d.y if d.y != 0.0 else INF
	for i: int in absi(tx - x) + absi(ty - y):
		if y == ty or x != tx and next_x < next_y:
			x += sx
			next_x += by_x
		else:
			y += sy
			next_y += by_y
		if solid[y * wide + x] != OPEN:
			return false
	return true


## Whether two have open ground between them.
func together(a: Vector2, b: Vector2) -> bool:
	var d: float = a.distance_squared_to(b)
	if d < 6.25:
		return open_line(a, b)
	return d < FAR * FAR and _remembered(a, b, false)


## Whether an eye or an arrow gets there. Water stops neither.
func sees(a: Vector2, b: Vector2) -> bool:
	return open_line(a, b, true) if a.distance_squared_to(b) < 6.25 else _remembered(a, b, true)


func _remembered(a: Vector2, b: Vector2, past_water: bool) -> bool:
	var i: int = _cell(a)
	var j: int = _cell(b)
	var key: int = ((mini(i, j) << 16) | maxi(i, j)) * 2 + int(past_water)
	if not _lines.has(key):
		_lines[key] = open_line(_middle(mini(i, j)), _middle(maxi(i, j)), past_water)
	return _lines[key]


# ------------------------------------------------------------------ the way round, over squares of a metre

func _cell(p: Vector2) -> int:
	return clampi(floori(p.y), 0, deep / 2 - 1) * (wide / 2) + clampi(floori(p.x), 0, wide / 2 - 1)


func _middle(i: int) -> Vector2:
	return Vector2(i % (wide / 2) + 0.5, i / (wide / 2) + 0.5)


func walkable(i: Vector2i) -> bool:
	return i.x >= 0 and i.y >= 0 and i.x < wide / 2 and i.y < deep / 2 and not _nav.is_point_solid(i)


func chart() -> void:
	_nav = AStarGrid2D.new()
	_nav.region = Rect2i(0, 0, wide / 2, deep / 2)
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_nav.update()
	for y: int in deep / 2:
		for x: int in wide / 2:
			var i: int = y * 2 * wide + x * 2
			if solid[i] | solid[i + 1] | solid[i + wide] | solid[i + wide + 1]:
				_nav.set_point_solid(Vector2i(x, y))
	_legs.clear()
	_lines.clear()
	_near.clear()
	_onto_it.clear()


## The nearest square somebody can walk on from where they are, not one behind the wall they lean on.
func nearest(p: Vector2) -> Vector2i:
	var i: int = _cell(p)
	var c: Vector2i = Vector2i(i % (wide / 2), i / (wide / 2))
	if walkable(c):
		return c
	var here: Vector2 = (p / CELL).floor()
	var key: int = int(here.y) * 4096 + int(here.x)
	if not _near.has(key):
		_near[key] = _search(c, (here + Vector2(0.5, 0.5)) * CELL)
	return _near[key]


func _search(c: Vector2i, from: Vector2) -> Vector2i:
	for step_there: bool in [true, false]:
		var best: Vector2i = c
		var top: float = INF
		for r: int in range(1, 4 if step_there else maxi(wide, deep)):
			for y: int in range(-r, r + 1):
				for x: int in (range(-r, r + 1) if absi(y) == r else [-r, r]):
					var o: Vector2i = c + Vector2i(x, y)
					var d: float = (Vector2(o) + Vector2(0.5, 0.5)).distance_squared_to(from)
					if d < top and walkable(o) and (not step_there or passes(from, Vector2(o) + Vector2(0.5, 0.5))):
						top = d
						best = o
			if top < r * r:
				break
		if top < INF:
			return best
	return c


## {far, near, metres}: how far along the way they can walk straight, the first step of it, and how long it is.
func _leg(from: Vector2, to: Vector2) -> Dictionary:
	return _path(_onto(from, nearest(to)), nearest(to))


## The square to begin from. Beside a rock the nearest one may lie behind it, and whoever goes by that walks round it for ever.
func _onto(from: Vector2, z: Vector2i) -> Vector2i:
	var i: int = _cell(from)
	var c: Vector2i = Vector2i(i % (wide / 2), i / (wide / 2))
	if walkable(c):
		return c
	var here: Vector2i = Vector2i((from / CELL).floor())
	var key: int = ((here.y * wide + here.x) << 20) | (z.y * wide + z.x)
	if not _onto_it.has(key):
		var best: Vector2i = nearest(from)
		var top: float = INF
		var p: Vector2 = (Vector2(here) + Vector2(0.5, 0.5)) * CELL
		for y: int in [-1, 0, 1]:
			for x: int in [-1, 0, 1]:
				var o: Vector2i = c + Vector2i(x, y)
				var q: Vector2 = Vector2(o) + Vector2(0.5, 0.5)
				if walkable(o) and passes(p, q) and p.distance_to(q) + float(_path(o, z)["metres"]) < top:
					top = p.distance_to(q) + float(_path(o, z)["metres"])
					best = o
		_onto_it[key] = best
	return _onto_it[key]


func _path(a: Vector2i, z: Vector2i) -> Dictionary:
	var key: int = ((a.y * wide + a.x) << 20) | (z.y * wide + z.x)
	if not _legs.has(key):
		var way: Array[Vector2i] = _nav.get_id_path(a, z)
		var here: Vector2 = Vector2(a) + Vector2(0.5, 0.5)
		var out: Dictionary = {"far": here, "near": here, "metres": 0.0}
		var held: bool = false
		for i: int in range(1, way.size()):
			var p: Vector2 = Vector2(way[i]) + Vector2(0.5, 0.5)
			out["metres"] = float(out["metres"]) + (1.0 if way[i].x == way[i - 1].x or way[i].y == way[i - 1].y else 1.4142)
			if i == 1:
				out["near"] = p
				out["far"] = p
			elif not held:
				held = not passes(here, p)
				if not held:
					out["far"] = p
		_legs[key] = out
	return _legs[key]


func next(from: Vector2, to: Vector2) -> Vector2:
	if passes(from, to):
		return to
	var leg: Dictionary = _leg(from, to)
	if from.distance_squared_to(leg["far"]) > 0.09 and passes(from, leg["far"]):
		return leg["far"]
	if from.distance_squared_to(leg["near"]) > 0.02 and passes(from, leg["near"]):
		return leg["near"]
	return Vector2(_onto(from, nearest(to))) + Vector2(0.5, 0.5)


## Every step of the way between two places, a metre or so apart, without the first.
func walk(from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: Vector2i in _nav.get_id_path(nearest(from), nearest(to)).slice(1):
		out.append(Vector2(i) + Vector2(0.5, 0.5))
	return out


func metres(from: Vector2, to: Vector2) -> float:
	return from.distance_to(to) if from.distance_squared_to(to) < 4.0 else maxf(from.distance_to(to), float(_leg(from, to)["metres"]))


# ------------------------------------------------------------------ staying on it

## Nobody goes through anything, whoever pushed them. Along it is fine.
func keep_out(to: Vector2, before: Vector2) -> Vector2:
	var p: Vector2 = before
	if at(p) != OPEN:
		p = Vector2(nearest(p)) + Vector2(0.5, 0.5)
	var n: int = maxi(1, ceili(p.distance_to(to) / 0.24))
	var d: Vector2 = (to - p) / n
	for i: int in n:
		var q: Vector2 = p + d
		if at(q) == OPEN and (at(Vector2(q.x, p.y)) == OPEN or at(Vector2(p.x, q.y)) == OPEN):      # never between two corners that touch
			p = q
		elif at(Vector2(q.x, p.y)) == OPEN:
			p.x = q.x
		elif at(Vector2(p.x, q.y)) == OPEN:
			p.y = q.y
		else:
			break
	return p


## As far towards a place as open ground goes from somebody.
func beside(to: Vector2, who: Vector2) -> Vector2:
	var p: Vector2 = who
	var n: int = maxi(1, ceili(who.distance_to(to) / STEP))
	for i: int in range(1, n + 1):
		var q: Vector2 = who.lerp(to, float(i) / n)
		if at(q) != OPEN:
			break
		p = q
	return p


## No room to stand beside somebody.
func narrow(p: Vector2) -> bool:
	return at(p + Vector2(1.2, 0)) != OPEN and at(p - Vector2(1.2, 0)) != OPEN or at(p + Vector2(0, 1.2)) != OPEN and at(p - Vector2(0, 1.2)) != OPEN


## Open all around, this far.
func airy(p: Vector2, radius: float) -> bool:
	for i: int in 8:
		if at(p + Vector2.from_angle(TAU * i / 8.0) * radius) != OPEN:
			return false
	return at(p) == OPEN
