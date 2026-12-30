class_name FloorRooms extends RefCounted
## A floor to explore: rooms on a crooked grid, two of them sometimes one hall, openings on every side, a loop or two and
## dead ends. The squad comes in somewhere at the edge and the goal is the room furthest from there. All of it from
## (seed, floor), so one account always finds the same floor and two accounts never do.

const WALL: float = 0.35                 # half of what a wall takes up, besides whoever leans on it
const CORNER: float = 1.3                # no opening closer to a corner than this
const TRIES: int = 40


static func table() -> Dictionary:
	return Tables.table("floor_maps")


## Lays the rooms, or tries again until there is a loop, a dead end and a way of some length. Every try is whole and
## connected, so the last one stands if none has it all.
static func lay(b: FloorBlueprint, root: int) -> void:
	var rng: DeterministicStream = DeterministicStream.derive(root, "MAP", b.floor_number)
	for i: int in TRIES:
		_once(b, rng)
		if dead_ends(b).size() > 0 and way(b).size() >= int(table()["way"]):
			return


static func _once(b: FloorBlueprint, rng: DeterministicStream) -> void:
	var t: Dictionary = table()
	var grid: Array = rng.pick(t["grids"][clampi((b.floor_number - 1) / 10, 0, (t["grids"] as Array).size() - 1)])
	var cols: int = int(grid[0])
	var rows: int = int(grid[1])
	b.walls.clear()
	b.sides.clear()
	b.rooms.clear()
	b.room_nav_graph.clear()
	b.lines_x = _lines(cols, float(t["wide"]), float(t["crooked"]), rng)
	b.lines_y = _lines(rows, float(t["deep"]), float(t["crooked"]), rng)
	b.size = Vector2(b.lines_x[-1], b.lines_y[-1])
	b.cells.clear()
	b.cells.resize(cols * rows)
	b.cells.fill(-1)
	for c: int in cols * rows:
		if b.cells[c] >= 0:
			continue
		b.cells[c] = b.rooms.size()
		var box: Rect2 = _cell(b, c % cols, c / cols)
		if rng.chance(float(t["halls"])):
			var beside: Array[int] = []
			if c % cols + 1 < cols and b.cells[c + 1] < 0:
				beside.append(c + 1)
			if c / cols + 1 < rows:
				beside.append(c + cols)
			if not beside.is_empty():
				var o: int = rng.pick(beside)
				b.cells[o] = b.rooms.size()
				box = box.merge(_cell(b, o % cols, o / cols))
		b.rooms.append(box)
	var shared: Array[Dictionary] = _borders(b, cols, rows)
	_open(b, shared, rng)
	for s: Dictionary in shared:
		b.sides.append(s)
	var edge: Array[int] = []
	for r: int in b.rooms.size():
		var box: Rect2 = b.rooms[r]
		if box.position.x <= 0.0 or box.position.y <= 0.0 or box.end.x >= b.size.x or box.end.y >= b.size.y:
			edge.append(r)
	b.start_room = rng.pick(edge)
	var far: Dictionary = steps(b, b.start_room)
	b.goal_room = b.start_room
	for r: int in b.rooms.size():
		if int(far[r]) > int(far[b.goal_room]):
			b.goal_room = r


static func _lines(n: int, apart: float, crooked: float, rng: DeterministicStream) -> Array[float]:
	var out: Array[float] = [0.0]
	for i: int in n:
		out.append(out[-1] + apart + rng.range_f(-crooked, crooked))
	return out


static func _cell(b: FloorBlueprint, x: int, y: int) -> Rect2:
	var from: Vector2 = Vector2(b.lines_x[x], b.lines_y[y])
	return Rect2(from, Vector2(b.lines_x[x + 1], b.lines_y[y + 1]) - from)


## Every stretch of wall between two cells that are not one room: {a, b, upright, at, from, to, gap_from, gap_to}. Upright
## stands at one x and runs along y, the others the other way round. Closed until _open says otherwise.
static func _borders(b: FloorBlueprint, cols: int, rows: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for y: int in rows:
		for x: int in cols:
			var c: int = y * cols + x
			if x + 1 < cols and b.cells[c] != b.cells[c + 1]:
				out.append({"a": b.cells[c], "b": b.cells[c + 1], "upright": true, "at": b.lines_x[x + 1], "from": b.lines_y[y], "to": b.lines_y[y + 1], "gap_from": 0.0, "gap_to": -1.0})
			if y + 1 < rows and b.cells[c] != b.cells[c + cols]:
				out.append({"a": b.cells[c], "b": b.cells[c + cols], "upright": false, "at": b.lines_y[y + 1], "from": b.lines_x[x], "to": b.lines_x[x + 1], "gap_from": 0.0, "gap_to": -1.0})
	return out


## As many openings as it takes to reach every room, in an order nobody could guess, and then a few more, which are the loops.
static func _open(b: FloorBlueprint, shared: Array[Dictionary], rng: DeterministicStream) -> void:
	var order: Array = rng.shuffled(range(shared.size()))
	var group: Array[int] = []
	for r: int in b.rooms.size():
		group.append(r)
	var spare: Array[int] = []
	for i: int in order:
		var one: int = group[shared[i]["a"]]
		var other: int = group[shared[i]["b"]]
		if one == other:
			spare.append(i)
			continue
		for r: int in group.size():
			if group[r] == other:
				group[r] = one
		_door(b, shared[i], rng)
	var loops: int = maxi(1, roundi(b.rooms.size() * float(table()["loops"])))
	for i: int in spare:
		# two openings between the same two rooms are no way round
		if loops > 0 and not (b.room_nav_graph[shared[i]["a"]] as Array).any(func(d: Dictionary) -> bool: return d["to"] == shared[i]["b"]):
			_door(b, shared[i], rng)
			loops -= 1


static func _door(b: FloorBlueprint, s: Dictionary, rng: DeterministicStream) -> void:
	var half: float = rng.range_f(float(table()["door"][0]), float(table()["door"][1])) / 2.0
	var mid: float = rng.range_f(float(s["from"]) + CORNER + half, float(s["to"]) - CORNER - half)
	s["gap_from"] = mid - half
	s["gap_to"] = mid + half
	var at: Vector2 = Vector2(s["at"], mid) if s["upright"] else Vector2(mid, s["at"])
	(b.room_nav_graph.get_or_add(s["a"], []) as Array).append({"to": s["b"], "at": at, "side": s})
	(b.room_nav_graph.get_or_add(s["b"], []) as Array).append({"to": s["a"], "at": at, "side": s})


## How many openings away every room is.
static func steps(b: FloorBlueprint, from: int) -> Dictionary:
	var out: Dictionary = {from: 0}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var r: int = queue.pop_front()
		for d: Dictionary in b.room_nav_graph.get(r, []):
			if not out.has(d["to"]):
				out[d["to"]] = int(out[r]) + 1
				queue.append(d["to"])
	return out


## The rooms from the entrance to the goal, both counted.
static func way(b: FloorBlueprint) -> Array[int]:
	var far: Dictionary = steps(b, b.goal_room)
	var out: Array[int] = [b.start_room]
	while out[-1] != b.goal_room:
		for d: Dictionary in b.room_nav_graph[out[-1]]:
			if int(far[d["to"]]) < int(far[out[-1]]):
				out.append(d["to"])
				break
	return out


static func dead_ends(b: FloorBlueprint) -> Array[int]:
	var out: Array[int] = []
	for r: int in b.rooms.size():
		if r != b.start_room and r != b.goal_room and (b.room_nav_graph[r] as Array).size() == 1:
			out.append(r)
	return out


## Where to walk next on the way to a place: the place itself in the same room, otherwise through the opening, wherever
## in it is nearest, and a little beyond.
static func next(b: FloorBlueprint, from: Vector2, to: Vector2) -> Vector2:
	var here: int = b.room_of(from)
	var there: int = b.room_of(to)
	if here == there:
		return to
	var far: Dictionary = steps(b, there)
	var best: Dictionary = {}
	for d: Dictionary in b.room_nav_graph[here]:
		if int(far[d["to"]]) < int(far[here]) and (best.is_empty() or from.distance_squared_to(d["at"]) < from.distance_squared_to(best["at"])):
			best = d
	var s: Dictionary = best["side"]
	var upright: bool = s["upright"]
	var along: float = clampf(lerpf(from.y if upright else from.x, to.y if upright else to.x, 0.3), float(s["gap_from"]) + 0.7, float(s["gap_to"]) - 0.7)
	var away: float = float(s["at"]) - (from.x if upright else from.y)
	var over: float = float(s["at"]) + (0.0 if absf(away) > 1.6 else 0.8 * (1.0 if here == int(s["a"]) else -1.0))
	return Vector2(over, along) if upright else Vector2(along, over)


## Nobody goes through a wall, whoever pushed them. Where they come from says which side they stay on.
static func keep_out(b: FloorBlueprint, at: Vector2, before: Vector2, radius: float) -> Vector2:
	var thick: float = WALL + radius * 0.5
	for twice: int in 2:                 # in a corner the second wall may only be in the way once the first has held
		for s: Dictionary in b.sides:
			var upright: bool = s["upright"]
			var line: float = s["at"]
			var across: float = at.x if upright else at.y
			var was: float = before.x if upright else before.y
			var crossed: bool = (across > line) != (was > line)
			if not crossed and absf(across - line) >= thick:
				continue
			var along: float = at.y if upright else at.x
			if crossed and not is_equal_approx(across, was):       # where they went over it, not where they ended up
				along = lerpf(before.y if upright else before.x, along, (line - was) / (across - was))
			if along < float(s["from"]) - 0.01 or along > float(s["to"]) + 0.01 or along > float(s["gap_from"]) + 0.2 and along < float(s["gap_to"]) - 0.2:
				continue
			across = line + (thick + 0.01) * (1.0 if was > line else -1.0)
			at = Vector2(across, at.y) if upright else Vector2(at.x, across)
	return at


# ------------------------------------------------------------------ who and what is in them

## Which floors are laid out like this: plain ones. Bosses, sieges, night visits, missions and side doors keep their ground.
static func fits(b: FloorBlueprint) -> bool:
	return b.mission_mode == "Annihilation" and b.mission == "" and b.floor_number >= int(table()["from_floor"]) and not SideDoors.is_door(b.floor_number) \
		and b.ward.is_empty() and b.guards.is_empty() and b.barricades.is_empty()


## The last thing done to a floor: everything the tables put on the strip finds its place in the rooms. The bands of the
## strip stand on the way to the goal, the last of them in it. Off the way are smaller ones, and what they sit on.
static func furnish(b: FloorBlueprint, root: int) -> void:
	lay(b, root)
	var t: Dictionary = table()
	var rng: DeterministicStream = DeterministicStream.derive(root, "MAP", -b.floor_number)
	b.time_limit_sec *= float(t["time"])
	var path: Array[int] = way(b)
	var off: Array[int] = []
	for r: int in b.rooms.size():
		b.lure.append(rng.randf01())
		if not path.has(r):
			off.append(r)
	var ends: Array[int] = dead_ends(b).filter(func(r: int) -> bool: return off.has(r))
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
		waves.push_front(w)
	for i: int in waves.size():
		waves[i]["no"] = i
	# What there is to find: dead ends first, then the other rooms off the way
	var spots: Array[int] = ends.duplicate()
	for r: int in rng.shuffled(off):
		if not spots.has(r):
			spots.append(r)
	var kinds: Array = rng.shuffled(t["finds"].keys())
	for i: int in mini(spots.size(), int(t["most_finds"])):
		b.finds.append({"kind": kinds[i % kinds.size()], "room": spots[i], "at": spot(b, spots[i], 1.0, rng)})
	for i: int in b.trace.size():
		b.trace[i] = spot(b, spots[i % spots.size()] if not spots.is_empty() else b.start_room, 1.2, rng)
	# Mud, dry ground, ice, fires: as many for the space as the strip had
	var more: int = maxi(1, roundi(b.rooms.size() / 3.0))
	b.mud = _strewn(b, b.mud, more, rng)
	b.dry = _strewn(b, b.dry, more, rng)
	b.ice = _strewn(b, b.ice, more, rng)
	for z: Dictionary in b.hazards:
		z["pos"] = spot(b, rng.range_i(0, b.rooms.size() - 1), float(z["radius"]) + 1.0, rng)
	if not b.hearths.is_empty():
		b.hearths.clear()                # one in every room but the smallest risk: whoever explores in the cold needs them
		for r: int in b.rooms.size():
			if r == b.start_room or r == b.goal_room or rng.chance(float(t["hearths"])):
				b.hearths.append(spot(b, r, 1.2, rng))


static func _strewn(b: FloorBlueprint, had: Array[Vector3], more: int, rng: DeterministicStream) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n: int in more:
		for m: Vector3 in had:
			var at: Vector2 = spot(b, rng.range_i(0, b.rooms.size() - 1), m.z + 0.8, rng)
			out.append(Vector3(at.x, at.y, m.z))
	return out


## Somewhere in a room, clear of its walls, its openings and of where people arrive.
static func spot(b: FloorBlueprint, room: int, wide: float, rng: DeterministicStream) -> Vector2:
	var box: Rect2 = b.rooms[room].grow(-minf(wide + 0.5, 4.0))
	var best: Vector2 = box.get_center()
	var most: float = -INF
	for i: int in 8:
		var at: Vector2 = box.position + box.size * Vector2(rng.randf01(), rng.randf01())
		var free: float = INF
		for d: Dictionary in b.room_nav_graph[room]:
			free = minf(free, at.distance_to(d["at"]))
		if room == b.start_room:
			free = minf(free, at.distance_to(box.get_center()))
		if free - wide > 1.5:
			return at
		if free > most:
			most = free
			best = at
	return best


## A band in its room, on the far side of whoever comes in by the way, archers behind.
static func _stand(b: FloorBlueprint, w: Dictionary, room: int, rng: DeterministicStream) -> void:
	w["room"] = room
	var box: Rect2 = b.rooms[room].grow(-1.4)
	var far: Dictionary = steps(b, b.start_room)
	var door: Vector2 = box.get_center()
	for d: Dictionary in b.room_nav_graph[room]:
		if int(far[d["to"]]) < int(far[room]):
			door = d["at"]
			break
	var into: Vector2 = (box.get_center() - door).normalized()
	for u: Dictionary in w["units"]:
		var at: Vector2 = box.get_center() + into * (0.8 + (2.2 if MonsterFactory.row(u["kind"])["style"] != "melee" else 0.0)) \
			+ Vector2(rng.range_f(-2.6, 2.6), rng.range_f(-2.6, 2.6))
		if w["ambush"]:                  # along the walls, all around
			at = box.get_center() + Vector2.from_angle(rng.range_f(0.0, TAU)) * 9.0
		u["at"] = at.clamp(box.position, box.end)


# ------------------------------------------------------------------ seeing and measuring

## Nothing but an opening between two places.
static func clear(b: FloorBlueprint, from: Vector2, to: Vector2) -> bool:
	if b.room_of(from) == b.room_of(to):
		return true
	for s: Dictionary in b.sides:
		var upright: bool = s["upright"]
		var a: float = from.x if upright else from.y
		var z: float = to.x if upright else to.y
		if (a > float(s["at"])) == (z > float(s["at"])):
			continue
		var along: float = lerpf(from.y if upright else from.x, to.y if upright else to.x, (float(s["at"]) - a) / (z - a))
		if along >= float(s["from"]) and along <= float(s["to"]) and (along < float(s["gap_from"]) or along > float(s["gap_to"])):
			return false
	return true


## Metres on foot.
static func metres(b: FloorBlueprint, from: Vector2, to: Vector2) -> float:
	var out: float = 0.0
	var at: Vector2 = from
	for p: Vector2 in b.route(from, to):
		out += at.distance_to(p)
		at = p
	return out


## A place moved into the room of somebody, clear of its walls.
static func beside(b: FloorBlueprint, at: Vector2, who: Vector2, room_for: float = 0.8) -> Vector2:
	var box: Rect2 = b.rooms[b.room_of(who)].grow(-room_for)
	return at.clamp(box.position, box.end)
