class_name FloorBlueprint extends RefCounted

var floor_number: int
var floor_name: String
var intro: String
var biome_type: String
var mission_mode: String             # "Annihilation", "Siege", "Escort", "Survival", "Infiltration", "Boss"
var hazard_tag: String
var time_limit_sec: float
var size: Vector2
var walls: Array[Dictionary] = []    # {x, gap_from, gap_to}: a wall across the field with one opening
var rooms: Array[Rect2] = []         # a floor to explore, see FloorRooms: its rooms, and none on the old strips
var sides: Array[Dictionary] = []    # the walls between them
var lines_x: Array[float] = []       # the grid they lie on
var lines_y: Array[float] = []
var cells: Array[int] = []           # which room a cell of it belongs to
var start_room: int = 0
var goal_room: int = 0
var lure: Array[float] = []          # how much each room makes people want to look, 0 to 1
var finds: Array[Dictionary] = []    # {kind, room, at}, see Explore
var water: float = 0.0              # how deep the whole place stands in it, 0 to 1
var dry: Array[Vector3] = []         # x, z, radius: where it does not
var winter: Dictionary = {}          # {bite, calm, blow}: how cold it is and how the snow comes, see Winter. {} where it is not
var hearths: Array[Vector2] = []     # fires to get warm by
var ice: Array[Vector3] = []         # x, z, radius
var mud: Array[Vector3] = []         # x, z, radius
var hazards: Array[Dictionary] = []  # {kind: "acid"|"magma"|"poison"|"frost", pos: Vector2, radius, all: monsters too}
var enemy_squad_definitions: Array[Dictionary] = []
var room_nav_graph: Dictionary = {}  # room index -> Array of {to, at: Vector2}
var boss_title: String = ""
var boss_weak_point: String = ""     # a weapon kind
var boss_weak_text: String = ""
var boss_affix: Dictionary = {}
var reward: Dictionary = {}
var might: float = 1.0               # how strong everyone on this floor is, on top of its number
var level: int = 6                   # below this the fairy says something
var patrol: bool = false
var mission: String = ""             # a row of "missions" when a cleared floor is visited for one of those
var ward: Dictionary = {}            # what has to last: {kind, name, at: [x, z], hp, radius, pace}
var barricades: Array[Vector2] = []  # standing when the squad arrives
var barricade_hp: float = 0.0
var stand: Vector2 = Vector2.ZERO     # Survival: the ground they hold
var trace: Array[Vector2] = []       # where the thing nobody mentions lies. See Trace.gd
var guards: Array[Dictionary] = []   # of an infiltration: {kind, stops: [{at, looks: [[degrees, seconds]]}], from, left}
var fires: Array[Vector3] = []       # x, z, how far it lights: the ones that burn there, see ArenaSet
var cage: Vector2                    # where somebody stands to open it
var cage_at: Vector2
var cage_time: float = 1.0
var lore: Dictionary = {}            # what this floor was, and what that does to it. See Remnants.gd
var air: Dictionary = {}             # what the dying world does to both sides here, a row of "rules" in tower_worlds.json


func room_of(p: Vector2) -> int:
	if not rooms.is_empty():
		var col: int = 0
		while col < lines_x.size() - 2 and p.x > lines_x[col + 1]:
			col += 1
		var row: int = 0
		while row < lines_y.size() - 2 and p.y > lines_y[row + 1]:
			row += 1
		return cells[row * (lines_x.size() - 1) + col]
	var r: int = 0
	for w: Dictionary in walls:
		if p.x > float(w["x"]):
			r += 1
	return r


## Whether a shot from one place reaches another. On the strips it always has, through any opening or none.
func sees(from: Vector2, to: Vector2) -> bool:
	return rooms.is_empty() or FloorRooms.clear(self, from, to)


func spawn_point() -> Vector2:
	return Vector2(2.6, size.y / 2.0) if rooms.is_empty() else rooms[start_room].get_center()


func objective_point() -> Vector2:
	return Vector2(size.x - 4.5, size.y / 2.0) if rooms.is_empty() else rooms[goal_room].get_center()


## Where a wagon is out of danger.
func ward_end() -> float:
	return size.x - 3.0


## Breadth-first through the openings. Empty when there is no way.
func route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var start: int = room_of(from)
	var goal: int = room_of(to)
	var came: Dictionary = {start: [-1, Vector2.ZERO]}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var r: int = queue.pop_front()
		if r == goal:
			var path: Array[Vector2] = [to]
			while r != start:
				path.push_front(came[r][1])
				r = came[r][0]
			return path
		for door: Dictionary in room_nav_graph.get(r, []):
			if not came.has(door["to"]):
				came[door["to"]] = [r, door["at"]]
				queue.append(door["to"])
	return []
