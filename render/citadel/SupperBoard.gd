class_name SupperBoard extends Node3D
## The long tables where everybody sits down to supper, set out on whatever open ground the home has near the kitchen, and what lies
## on them. People walk round them: see ThreeTerraceCitadel.LAID. Only for show.

const APART: float = 0.95              # from one seat to the next
const BENCH: float = 0.78              # how far a bench stands from the middle of its table
const DEEP: float = 2.2                # a table with both its benches
const ROOM: float = 0.65               # clear ground round it, to walk in
const PITCH: float = 3.0               # from one table of a block to the next
const HIDDEN: float = 7.0              # this far behind a roof nothing is seen

var per_side: int = 8
var _sites: Array[Vector3] = []        # the middle of each table
var _laid_for: int = 0                 # how many tables were asked for, whether or not there was ground for them
var _ground: int = 0                   # what the home looked like when they were set out
var _boards: Node3D
var _things: Node3D
var _on_it: String = ""
var _stools: Node3D
var _stools_at: String = ""


func long() -> float:
	return per_side * APART + 0.3


## Sets out tables for this many places. They stay where they are until the home is laid out differently or more are needed.
func lay(places: int, per: int) -> void:
	var wanted: int = ceili(places / float(per * 2))
	var now: int = hash([_looks_like(), per])
	per_side = per
	if now == _ground and wanted <= _laid_for:
		return
	if now != _ground:
		_sites.clear()
	_ground = now
	_laid_for = wanted
	_on_it = ""
	# One behind the other, so that it is one company and not several. Where there is no ground for that, each where it can
	var rows: Array[Vector3] = _free_ground(wanted) if _sites.is_empty() else [] as Array[Vector3]
	_sites.append_array(rows)
	while _sites.size() < wanted:
		var more: Array[Vector3] = _free_ground(1)
		if more.is_empty():
			break
		_sites.append_array(more)
	_block()
	_build()


static func _looks_like() -> int:
	return hash([ThreeTerraceCitadel.PADS, ThreeTerraceCitadel.ROOMS, ThreeTerraceCitadel.ROUND, ThreeTerraceCitadel.garden, ThreeTerraceCitadel.dimension])


func _block() -> void:
	ThreeTerraceCitadel.LAID.clear()
	for at: Vector3 in _sites:
		var h: Vector2 = Vector2(long() / 2.0, DEEP / 2.0)
		var c: Vector2 = Vector2(at.x, at.z)
		ThreeTerraceCitadel.LAID.append({"y": at.y, "poly": PackedVector2Array([c - h, c + Vector2(h.x, -h.y), c + h, c + Vector2(-h.x, h.y)])})


func _exit_tree() -> void:
	ThreeTerraceCitadel.LAID.clear()


## How many there is room for.
func room_for() -> int:
	return _sites.size() * per_side * 2


## Seat i: {at, face}. Along one bench, then along the other, then the next table.
func seat(i: int) -> Dictionary:
	var at: Vector3 = _sites[i / (per_side * 2)]
	var n: int = i % (per_side * 2)
	var side: float = -1.0 if n < per_side else 1.0
	var x: int = n % per_side if side < 0.0 else per_side - 1 - n % per_side      # round the table, so that neighbours stay neighbours
	return {"at": at + Vector3((x - (per_side - 1) / 2.0) * APART, 0, side * BENCH), "face": Vector2(0.25 if x < per_side / 2 else -0.25, -side).normalized()}


## The open ground nearest the kitchen for so many tables in a block, on its ward first, then on the others. Empty if there is none.
func _free_ground(many: int) -> Array[Vector3]:
	var best: Array[Vector3] = _nearest_ground(many, kept_clear() + GroundBuilder.heaps)
	return best if not best.is_empty() else _nearest_ground(many, kept_clear())      # a table through a hand cart is better than no supper


func _nearest_ground(many: int, kept: Array[Vector3]) -> Array[Vector3]:
	var kitchen: Vector3 = ThreeTerraceCitadel.PADS["mess"]["at"]
	var first: int = ThreeTerraceCitadel.terrace_of(kitchen)
	for ward: int in [first, 0, 1, 2]:
		var ring: Vector3 = ThreeTerraceCitadel.RING[ward]
		var near: Vector2 = Vector2(kitchen.x, kitchen.z) if ward == first else Vector2(ring.x, ring.y)
		var best: Array[Vector3] = []
		var top: float = INF
		var x: float = -ring.z
		while x <= ring.z:
			var z: float = -ring.z
			while z <= ring.z:
				var at: Vector3 = Vector3(ring.x + x, ThreeTerraceCitadel.FLOOR[ward], ring.y + z)
				var block: Array[Vector3] = []
				for i: int in many:
					block.append(at + Vector3(0, 0, (i - (many - 1) / 2.0) * PITCH))
				var far: float = near.distance_to(Vector2(at.x, at.z))
				if far < top and block.all(func(p: Vector3) -> bool: return _open(p, ward, kept)):
					best = block
					top = far
				z += 0.75
			x += 0.75
		if not best.is_empty():
			return best
	return []


## Everywhere that somebody stands, lies or goes in.
static func kept_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for table: Dictionary in [CitadelCrowd.SPOTS, CitadelCrowd.KEEP_SPOTS]:
		for wish: String in table:
			if wish != "Dig":
				for s: Array in CitadelCrowd.moved(table, wish):
					out.append(s[0])
	for room: Dictionary in ThreeTerraceCitadel.ROOMS:
		out.append_array(room["door"])
	for f: Array in ThreeTerraceCitadel.FLIGHTS:
		for end: Vector3 in f:
			out.append(end)
			out.append(end + Vector3(1.4, 0, 0))
			out.append(end - Vector3(1.4, 0, 0))
	for bed: Vector3 in ThreeTerraceCitadel.EMPTY_BEDS:
		for i: int in ThreeTerraceCitadel.MOST_EMPTY:
			out.append(bed + Vector3(i * 1.9, 0, 0.7))
	for i: int in ThreeTerraceCitadel.LANTERNS:
		out.append(ThreeTerraceCitadel.lantern_at(i))
	return out


func _open(at: Vector3, ward: int, kept: Array[Vector3]) -> bool:
	var half: Vector2 = Vector2(long() / 2.0 + ROOM, DEEP / 2.0 + ROOM)
	for p: Vector3 in kept:
		if absf(p.y - at.y) < 2.5 and absf(p.x - at.x) < half.x + 0.3 and absf(p.z - at.z) < half.y + 0.3:
			return false
	for other: Vector3 in _sites:
		if absf(other.y - at.y) < 2.5 and absf(other.x - at.x) < long() + ROOM and absf(other.z - at.z) < PITCH - 0.05:
			return false
	for id: String in ThreeTerraceCitadel.PADS:
		var p: Vector3 = ThreeTerraceCitadel.PADS[id]["at"]
		var r: float = float(ThreeTerraceCitadel.PADS[id]["radius"]) + 0.6
		if absf(p.y - at.y) < 2.5 and absf(p.x - at.x) < half.x + r and absf(p.z - at.z) < half.y + r:
			return false
	for o: Dictionary in ThreeTerraceCitadel.ROUND:
		var p: Vector3 = o["at"]
		var r: float = float(o["r"])
		if absf(p.y - at.y) < 2.5 and absf(p.x - at.x) < half.x + r and absf(p.z - at.z) < half.y + r:
			return false
	var put_there: Array = Garden.standing(ThreeTerraceCitadel.garden)
	var x: float = -half.x
	while x <= half.x + 0.01:
		var z: float = -half.y
		while z <= half.y + 0.01:
			var p: Vector3 = at + Vector3(x, 0, z)
			if not ThreeTerraceCitadel.on_ward(p + Vector3(signf(x), 0, signf(z)) * 0.5, ward) or ThreeTerraceCitadel.terrace_of(p) != ward \
					or absf(ThreeTerraceCitadel.height_at(p.x, p.z) - at.y) > 0.01 or _roofed(p) \
					or Garden.lies(put_there, ward, Vector2(p.x, p.z), 0.3):
				return false
			z += half.y / 2.0
		x += half.x / 5.0
	return true


## Inside a house, or so close behind one that the roof is all one sees.
static func _roofed(p: Vector3) -> bool:
	var off: float = 0.0
	while off <= HIDDEN:
		if ThreeTerraceCitadel._room_of(p + Vector3(0, 0, off)) >= 0:
			return true
		off += 1.0
	return CitadelCrowd._behind_a_house(p)


func _build() -> void:
	if _boards != null:
		_boards.queue_free()
	_boards = Node3D.new()
	add_child(_boards)
	var k: CitadelKit = CitadelKit.new()
	for at: Vector3 in _sites:
		k.table(at, long() - 0.4, 0.7, "dark_wood")
		k.bench(at + Vector3(0, 0, -BENCH), long() - 0.4).bench(at + Vector3(0, 0, BENCH), long() - 0.4)
	_boards.add_child(k.node())


## What is on the tables this evening: a plate for the dead, a cup where a seat is being kept. places: [seat, "plate" or "cup"].
## served: whether it is supper, and there is something to eat on them.
func set_out(places: Array, served: bool = false) -> void:
	var now: String = "%s %s" % [places, served]
	if now == _on_it:
		return
	_on_it = now
	if _things != null:
		_things.queue_free()
		_things = null
	if places.is_empty() and not served:
		return
	var k: CitadelKit = CitadelKit.new()
	if served:
		for at: Vector3 in _sites:
			for i: int in per_side:
				k.piece("meal", at + Vector3((i - (per_side - 1) / 2.0) * APART, 0.67, 0.0), 180.0 * (i % 2), Vector3(0.9, 1.0, 0.8))
	for row: Array in places:
		var s: Dictionary = seat(row[0])
		var on: Vector3 = (s["at"] as Vector3) * Vector3(1, 1, 0) + Vector3(0, 0.67, _sites[int(row[0]) / (per_side * 2)].z + signf((s["at"] as Vector3).z - _sites[int(row[0]) / (per_side * 2)].z) * 0.2)
		if row[1] == "plate":
			k.drum(on, 0.2, 0.25, 0.04, "linen", "linen", 10)
			k.drum(on + Vector3(0, 0.04, 0), 0.11, 0.08, 0.07, "planks", "planks", 7)
		k.drum(on + Vector3(0.3, 0, 0), 0.06, 0.08, 0.17, "dark_wood", "linen", 7)
	_things = k.node(false)
	add_child(_things)


## Something low to sit on beside whoever has stopped for somebody.
func set_stools(at: Array) -> void:
	if str(at) == _stools_at:
		return
	_stools_at = str(at)
	if _stools != null:
		_stools.queue_free()
		_stools = null
	if at.is_empty():
		return
	var k: CitadelKit = CitadelKit.new()
	for p: Vector3 in at:
		k.bench(p, 0.9)
	_stools = k.node()
	add_child(_stools)


func plates() -> String:
	return _on_it
