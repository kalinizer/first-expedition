class_name CitadelPaths extends RefCounted
## Where people can walk, on a half metre grid over the whole map, and the shortest way through it.
## The grid is made once from what stands there. Only for looks: the rules know nothing of it.

const CELL: float = 0.5
const AREA: Rect2 = Rect2(-34, -25, 68, 71)
const BODY: float = 0.45                 # how far a person keeps from a wall

static var _grid: AStarGrid2D


## Walls and furniture that stand no matter what is built: {rect} or {at, r}. Everything in metres on the map.
static func solids() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Array in ThreeTerraceCitadel.WALLS:
		out.append({"rect": Rect2(r[0], r[1], r[2], r[3])})
	for o: Array in ThreeTerraceCitadel.ROUND:
		out.append({"at": Vector2(o[0], o[1]), "r": float(o[2])})
	for id: String in ThreeTerraceCitadel.HALLS:       # three walls, open toward the camera
		var h: Array = ThreeTerraceCitadel.HALLS[id]
		var g: Vector3 = CitadelKit.GROW
		var p: Vector3 = ThreeTerraceCitadel.PADS[id]["at"]
		var w: float = float(h[0]) * g.x
		var d: float = float(h[1]) * g.z
		out.append({"rect": Rect2(p.x - w / 2.0 - 0.3, p.z - d / 2.0 - 0.5, w + 0.6, 0.9)})
		for s: float in [-1.0, 1.0]:
			out.append({"rect": Rect2(p.x + s * w / 2.0 - 0.2, p.z - d / 2.0, 0.4, d * 0.76)})
		for f: Array in h[2]:                          # tables and hearths, in the building's own metres
			out.append({"rect": Rect2(p.x + float(f[0]) * g.x, p.z + float(f[1]) * g.z, float(f[2]) * g.x, float(f[3]) * g.z)})
	return out


static func _build() -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, roundi(AREA.size.x / CELL), roundi(AREA.size.y / CELL))
	_grid.cell_size = Vector2.ONE
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for x: int in _grid.region.size.x:
		for y: int in _grid.region.size.y:
			var p: Vector2 = _middle(Vector2i(x, y))
			if not _on_land(p):
				_grid.set_point_solid(Vector2i(x, y))
	for s: Dictionary in solids():
		var r: Rect2 = (s["rect"] as Rect2).grow(BODY) if s.has("rect") else Rect2((s["at"] as Vector2) - Vector2.ONE * (float(s["r"]) + BODY), Vector2.ONE * 2.0 * (float(s["r"]) + BODY))
		var from: Vector2i = _cell(r.position)
		var to: Vector2i = _cell(r.end)
		for x: int in range(from.x, to.x + 1):
			for y: int in range(from.y, to.y + 1):
				var p: Vector2 = _middle(Vector2i(x, y))
				if r.has_point(p) if s.has("rect") else p.distance_to(s["at"]) < float(s["r"]) + BODY:
					_grid.set_point_solid(Vector2i(x, y))


## The terraces, the outskirts, the two stairs and the gate. Everything else is a wall or a drop.
static func _on_land(p: Vector2) -> bool:
	var c: GDScript = ThreeTerraceCitadel
	var half_stair: float = c.STAIR_WIDTH / 2.0 - 0.4
	for z: float in [c.Z_LOW_MID, c.Z_MID_HIGH]:
		if absf(p.y - z) < 0.9:                                        # the retaining walls
			return absf(p.x) < half_stair
		if p.y > z and p.y < z + c.STAIR_RUN + 0.3 and absf(p.x) < half_stair + 1.7:
			return absf(p.x) < half_stair                              # the cheeks of the stairs
	if absf(p.y - c.Z_FRONT) < 1.0:
		return absf(p.x) < c.GATE / 2.0 - 0.5
	if p.y > c.Z_FRONT:
		return absf(p.x) < c.OUT_HALF - 1.2 and p.y < c.Z_OUT - 1.0
	return absf(p.x) < c.HALF[c.terrace_of(Vector3(p.x, 0, p.y))] - 0.9 and p.y > c.Z_BACK + 0.8


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - AREA.position) / CELL).floor()).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


static func _middle(c: Vector2i) -> Vector2:
	return AREA.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


static func walkable(p: Vector2) -> bool:
	if _grid == null:
		_build()
	return AREA.has_point(p) and not _grid.is_point_solid(_cell(p))


## The free cell nearest to a point: people sit behind tables and lie on beds, where nobody can walk.
static func _near(p: Vector2) -> Vector2i:
	var c: Vector2i = _cell(p)
	if not _grid.is_point_solid(c):
		return c
	var best: Vector2i = c
	var top: float = INF
	for ring: int in range(1, 9):
		for x: int in range(-ring, ring + 1):
			for y: int in range(-ring, ring + 1):
				var q: Vector2i = c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != ring or not _grid.region.has_point(q) or _grid.is_point_solid(q):
					continue
				var d: float = _middle(q).distance_squared_to(p)
				if d < top and ThreeTerraceCitadel.terrace_of(Vector3(0, 0, _middle(q).y)) == ThreeTerraceCitadel.terrace_of(Vector3(0, 0, p.y)):
					top = d
					best = q
		if top < INF:
			break
	return best


static func clear(a: Vector2, b: Vector2) -> bool:
	var n: int = maxi(1, ceili(a.distance_to(b) / (CELL * 0.5)))
	for i: int in n + 1:
		if _grid.is_point_solid(_cell(a.lerp(b, float(i) / n))):
			return false
	return true


static func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	if _grid == null:
		_build()
	var out: Array[Vector3] = []
	var a: Vector2 = Vector2(from.x, from.z)
	var b: Vector2 = Vector2(to.x, to.z)
	if not (walkable(a) and walkable(b) and clear(a, b)):
		var cells: Array[Vector2i] = _grid.get_id_path(_near(a), _near(b), true)
		# Pull the string tight: keep only the corners
		var here: int = 0
		if not cells.is_empty() and not walkable(a):
			out.append(_flat(_middle(cells[0])))
		while here < cells.size() - 1:
			var next: int = cells.size() - 1
			while next > here + 1 and not clear(_middle(cells[here]), _middle(cells[next])):
				next -= maxi(1, (next - here) / 6)
			here = maxi(here + 1, next)
			out.append(_flat(_middle(cells[here])))
	out.append(to)
	return out


static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, ThreeTerraceCitadel.height_at(p.x, p.y), p.y)
