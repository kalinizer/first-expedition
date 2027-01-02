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
var land: Country = null                # a floor to explore, see Wilds: its ground. None on the old strips
var rooms: Array[Rect2] = []         # and its parts: each round the middle of one, as far as there is free ground
var start_room: int = 0
var goal_room: int = 0
var place: Dictionary = {}           # what it used to be, see Places: {kind, fate, age, walls, name, text}
var uses: Array[String] = []         # and what each room was for
var lure: Array[float] = []          # how much each room makes people want to look, 0 to 1
var finds: Array[Dictionary] = []    # {kind, room, at}, see Explore
var arms: Array[Dictionary] = []     # {look, pos}: weapons and flasks that lie about on a floor to explore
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
var weather: String = ""                 # today's, see Wild
var trodden: Dictionary = {}             # what earlier visits left here, see Trodden


func room_of(p: Vector2) -> int:
	if land != null:
		return land.part_of(p)
	var r: int = 0
	for w: Dictionary in walls:
		if p.x > float(w["x"]):
			r += 1
	return r


## Whether a shot from one place reaches another. On the strips it always has, through any opening or none.
func sees(from: Vector2, to: Vector2) -> bool:
	return land == null or land.sees(from, to)


## Whether two can get at each other without going round anything: on one side of every wall, or with open ground between them.
func together(a: Vector2, b: Vector2) -> bool:
	return room_of(a) == room_of(b) if land == null else land.together(a, b)


func spawn_point() -> Vector2:
	return Vector2(2.6, size.y / 2.0) if rooms.is_empty() else rooms[start_room].get_center()


func objective_point() -> Vector2:
	return Vector2(size.x - 4.5, size.y / 2.0) if rooms.is_empty() else rooms[goal_room].get_center()


## Where a wagon is out of danger.
func ward_end() -> float:
	return size.x - 3.0


## Breadth-first through the openings. Empty when there is no way.
func route(from: Vector2, to: Vector2) -> Array[Vector2]:
	if land != null:
		return [to] if land.open_line(from, to) else [land.next(from, to), to]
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
