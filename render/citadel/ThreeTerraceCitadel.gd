@tool
class_name ThreeTerraceCitadel extends Node3D
## The settlement: a floating island of three round wards climbing away from the camera, each lighter and better
## kept than the one below, so the pecking order is visible without a word. This file holds the layout, the paths
## and the light. IslandBuilder has the outline and the rock, TerraceBuilder and FacilityBuilder what stands on it.

const LOW: float = 0.0
const MID: float = 5.0
const HIGH: float = 10.0
## How high the floors lie in the settlement that stands now. The three above are the first settlement's, and everything
## that is placed by them is moved along: see moved().
static var FLOOR: Array[float] = [LOW, MID, HIGH]
## Where everything below stands in the first settlement. Another dimension moves whole wards (see apply_layout), so
## each of these has a copy without HOME that the rest of the game reads.
const RING_HOME: Array[Vector3] = [Vector3(0, 14, 22.0), Vector3(21, -21, 19.0), Vector3(-19, -24, 17.5)]
const FLIGHTS_HOME: Array[Array] = [[Vector3(8.0, LOW, 0.7), Vector3(12.0, MID, -6.0)], [Vector3(5.2, MID, -13.2), Vector3(-6.6, HIGH, -16.8)]]
## The wards are round, and each stands on its own drum of rock: middle (x, z) and radius.
static var RING: Array[Vector3] = RING_HOME.duplicate()
## Two more that nobody lives in any longer. Height of the floor is the last number.
const DEAD_RING: Array[Vector4] = [Vector4(-35, 6, 10.5, 1.5), Vector4(37, 9, 11.5, 1.0)]
## The way up: where each flight starts and where it ends. Lower ward to middle ward, middle ward to keep.
static var FLIGHTS: Array[Array] = FLIGHTS_HOME.duplicate(true)
static var LINKS: Array[Array] = LINKS_HOME.duplicate(true)         # the two wards each of them joins
static var WARDS: Array[String] = ["UNLOCKED", "UNLOCKED", "UNLOCKED"]      # see Wards
static var _taken_plots: Array = []                          # plots with a building on them
static var WARD_PADS: Dictionary = {}                       # "ward2", "ward3": where one presses to win it back
static var LINK_KIND: Array[String] = ["stairs", "stairs"]
const LINKS_HOME: Array[Array] = [[0, 1], [1, 2]]
## The wall of each ward, 48 corners, where it is not round. Then the last number of its RING is its farthest corner.
static var OUTLINE: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
## The same two as the seed made them, before any land was won. What grows, lies and stands about by chance follows these, so that
## nothing in the world jumps to another place when the wall moves out. See Outland
static var SEED_RING: Array[Vector3] = RING_HOME.duplicate()
static var SEED_OUTLINE: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
static var land: Array = []
const STAIR_WIDTH: float = 4.2
## The round plaza in front, where the lanterns stand.
const LANTERN_PLAZA_HOME: Vector2 = Vector2(0, 25.6)
static var LANTERN_PLAZA: Vector2 = LANTERN_PLAZA_HOME

## Where the camera starts and how far it may go. Main reads these.
static var CAMERA_LIMITS: Rect2 = Rect2(-46, -44, 92, 74)
const CAMERA_NEAR: float = 13.0
static var CAMERA_FAR: float = 160.0
static var ISLAND_FOCUS: Vector3 = Vector3(-3.0, 3.0, -5.0)
static var ISLAND_DISTANCE: float = 154.0
## Close enough to see every station of all three wards, for carrying somebody from one to another.
static var CARRY_FOCUS: Vector3 = Vector3(1.0, 3.0, -9.0)
static var CARRY_DISTANCE: float = 88.0
## Past this distance people are too small to touch, so a tap picks a ward instead.
const OVERVIEW_FROM: float = 70.0
const WARD_VIEW_HOME: Array[Vector3] = [Vector3(0, LOW, 11.5), Vector3(21, MID, -19.5), Vector3(-19, HIGH, -23.0)]
static var WARD_VIEW: Array[Vector3] = WARD_VIEW_HOME.duplicate()
static var WARD_DISTANCE: float = 46.0
static var WARD_FAR: Array[float] = [46.0, 46.0, 46.0]      # how far back each ward is looked at from

## Where each station is and how close a dropped hero must land. "dig" moves to the ruin being dug.
static var PADS: Dictionary = {
	"plaza": {"at": Vector3(-12.4, LOW, 10.8), "radius": 2.9},
	"memorial": {"at": Vector3(-7.0, LOW, 6.6), "radius": 1.9},
	"yard": {"at": Vector3(5.0, LOW, 11.6), "radius": 3.1},
	"barracks": {"at": Vector3(14.0, LOW, 10.8), "radius": 3.6},
	"dig": {"at": Vector3(-14.6, LOW, 6.6), "radius": 1.8},
	"mess": {"at": Vector3(8.6, MID, -22.0), "radius": 3.0},
	"infirmary": {"at": Vector3(14.8, MID, -23.6), "radius": 1.8},
	"altar": {"at": Vector3(14.8, MID, -18.5), "radius": 1.8},
	"synthesis": {"at": Vector3(21.0, MID, -19.3), "radius": 2.2},
	"workshop": {"at": Vector3(27.0, MID, -22.4), "radius": 2.3},
	"smithy": {"at": Vector3(33.4, MID, -22.0), "radius": 3.1},
	"promotion": {"at": Vector3(-19.0, HIGH, -24.1), "radius": 2.4},
	"quarters": {"at": Vector3(-29.4, HIGH, -24.7), "radius": 3.3},
	"tactics": {"at": Vector3(-23.7, HIGH, -21.8), "radius": 1.8},
	"gifts": {"at": Vector3(-14.1, HIGH, -22.0), "radius": 1.9},
	"arena": {"at": Vector3(-8.4, HIGH, -24.3), "radius": 3.2},
}

static var RUINS: Dictionary = RUINS_HOME.duplicate()
const RUINS_HOME: Dictionary = {
	"stasis_crypt": Vector3(-14.6, LOW, 6.6),
	"bloodline_altar": Vector3(6.0, LOW, 6.7),
	"lost_forge": Vector3(8.6, MID, -17.4),
}

## Where each piece of tradeable ground is, by the building that stands there by default.
static var GROUND: Dictionary = GROUND_HOME.duplicate()
const GROUND_HOME: Dictionary = {"altar": Vector3(14.8, MID, -18.5), "workshop": Vector3(27.0, MID, -22.4), "arena": Vector3(-8.4, HIGH, -24.3),
	"quarters": Vector3(-29.4, HIGH, -24.7), "gifts": Vector3(-14.1, HIGH, -22.0), "tactics": Vector3(-23.7, HIGH, -21.8)}

## Buildings people enter by the door: the floor inside, and the points to pass on the way in.
## "things": what stands in an open room and is walked round, from its corner. A table counts with its benches.
static var ROOMS: Array[Dictionary] = [
	{"rect": Rect2(10.5, 7.4, 7.2, 6.8), "door": [Vector3(9.4, LOW, 8.7), Vector3(9.4, LOW, 13.2)]},
	{"rect": Rect2(1.6, 9.0, 6.8, 5.2), "door": [Vector3(0.6, LOW, 11.6)],
		"things": [Rect2(1.1, 0.7, 0.6, 0.6), Rect2(3.1, 0.7, 0.6, 0.6), Rect2(5.1, 0.7, 0.6, 0.6), Rect2(0.1, 2.5, 0.6, 0.6), Rect2(0.5, 4.2, 1.6, 0.7), Rect2(5.4, 4.3, 0.9, 0.7), Rect2(5.95, 2.5, 0.4, 1.2)]},
	{"rect": Rect2(5.0, -24.9, 7.2, 5.6), "door": [Vector3(9.0, MID, -18.9)], "things": [Rect2(0.55, 2.93, 2.5, 1.84), Rect2(3.85, 2.93, 2.5, 1.84)]},
	{"rect": Rect2(29.8, -24.8, 7.2, 5.4), "door": [Vector3(33.2, MID, -18.8)],
		"things": [Rect2(2.85, 2.6, 0.9, 0.6), Rect2(5.25, 3.45, 0.9, 0.6), Rect2(1.5, 4.0, 0.8, 0.7), Rect2(0.25, 3.38, 1.2, 0.74)]},
	{"rect": Rect2(24.6, -24.6, 4.8, 4.4), "door": [Vector3(27.0, MID, -19.2)], "of": "workshop",
		"things": [Rect2(0.6, 1.9, 1.5, 0.8), Rect2(3.6, 2.5, 0.7, 0.7), Rect2(2.1, 2.95, 0.4, 0.4)]},
	{"rect": Rect2(-33.7, -28.2, 8.6, 7.2), "door": [Vector3(-28.6, HIGH, -20.5)], "of": "quarters"},
]

## What has been set out in the open and is walked round: {y, poly}, four corners each. See SupperBoard.
static var LAID: Array[Dictionary] = []

## Things to walk around: middle and radius.
static var ROUND: Array[Dictionary] = [
	{"at": Vector3(21.0, MID, -19.3), "r": 2.5}, {"at": Vector3(14.8, MID, -18.5), "r": 1.7, "of": "altar"}, {"at": Vector3(-5.6, LOW, 12.0), "r": 1.0},
	{"at": Vector3(-23.7, HIGH, -21.8), "r": 1.5, "of": "tactics"}, {"at": Vector3(-14.1, HIGH, -22.0), "r": 1.3, "of": "gifts"},
]

const DAY_SKY: Dictionary = {
	# sky at noon, light at noon, sky at dawn and dusk, light at dawn and dusk, night sky
	"pale_gold": ["a6c6cf", "ffe9c0", "dc9a5c", "ffc283", "141c30"],
	"dawn_rose": ["bcaed0", "ffeadf", "d98a86", "ffab8c", "1f1a34"],
	"storm_green": ["86aca2", "e9f3de", "8f9a6a", "f0cf86", "10212a"],
	"cold_blue": ["94bade", "eef4ff", "a58fa0", "ffc3a0", "0f1a36"],
	"ash_violet": ["a99cc4", "f5e8ee", "a8748c", "ffaf90", "1c1630"],
}

var sun: DirectionalLight3D
var env: Environment
var air: CitadelAir
var night: float = 0.0
var sun_tint: Color = Color.WHITE       # what daylight does to a sprite, for whoever draws people
var levels: Dictionary = {}
var _standing_lamps: Dictionary = {}
var burning_lamps: Dictionary = {}      # what the stone is lit with, for whoever draws people
var sky: String = "pale_gold"
var _spots: Dictionary = {}
var _ground: Array[CitadelKit] = []
var _made: Array[MeshInstance3D] = [null, null, null]
var _kits: Array[CitadelKit] = [null, null, null]
var _ruin_sites: Array[Dictionary] = []
var _relics: MeshInstance3D
var _relic_count: int = 0
var _hour: float = 9.0
var _mist: ShaderMaterial
var _weather: Weather
var _season: Vector3                      # how much it is spring, autumn and winter, see Year
var _now: Dictionary = {}                 # what the weather is, see Weather.at()
var _sky: ShaderMaterial
var mood: Dictionary = {}              # the light now, see Daylight
var dull: float = 0.0                  # 0 clear, 1 overcast
var _lattice: ShaderMaterial
var _lost: CitadelKit
var _homes: CitadelKit                  # what stands in front of the houses of the village
var _village_node: Node3D
var _village: Array[int] = []
var _far: CitadelKit                    # a light outside for every floor that was cleared, see FarLights
var _far_node: Node3D
var _far_count: int = 0
var _lost_node: MeshInstance3D
var _lost_count: int = 0
var _beds: Node3D
var _plates: NamePlates
var _bed_names: String = ""
var _lamps: Array[Dictionary] = []
var _laid: Array = ["", 0, false]              # dimension and seed of what stands


func _ready() -> void:
	if get_child_count() == 0:
		_laid = _wanted()
		apply_layout(_laid[0], _laid[1], _laid[2], _laid[5], _laid[6], _laid[7])
		apply_wards(_laid[3])
		_laid_by = get_instance_id()
		_stand_up()
	set_hour(_hour)


func _exit_tree() -> void:
	if _laid_by == get_instance_id() and dimension != "":
		apply_layout("", 0)
		dress = {}
		inside = {}


static func _wanted() -> Array:
	var s: GameSession = null if Engine.is_editor_hint() else GameState.session
	return ["", 0, false, [Wards.UNLOCKED, Wards.UNLOCKED], Quality.get_value("detail"), {}, [], []] if s == null or s.citadel.dimension == "" else [s.citadel.dimension, s.root, s.one_world,
		[Wards.state(s.citadel, 2), Wards.state(s.citadel, 3)], Quality.get_value("detail"), s.citadel.laid.duplicate(true), s.citadel.garden.duplicate(true), s.citadel.land.map(func(l: Dictionary) -> Dictionary: return {"way": l["way"], "done": l["done"], "use": l["use"]}.merged({"dead": mini(s.memorial.fallen.size(), 12)} if l["use"] == "graves" else {}))]


## What has been won back so far: from the session, so that a change of it builds the place again.
static func apply_wards(upper: Array) -> void:
	WARDS.assign([Wards.UNLOCKED] + upper)
	for w: int in [1, 2]:
		WARD_PADS.erase("ward%d" % (w + 1))
		if WARDS[w] == Wards.UNLOCKED:
			continue
		var best: float = INF
		for i: int in LINKS.size():                       # at the foot of the way up, on ground that is open
			for e: int in 2:
				var lower: int = LINKS[i][1 - e]
				if LINKS[i][e] != w or lower > w or (WARDS[lower] != Wards.UNLOCKED and w == 2 and lower != 1):
					continue
				var foot: Vector3 = FLIGHTS[i][1 - e]
				var off: Vector3 = ((foot - (FLIGHTS[i][e] as Vector3)) * Vector3(1, 0, 1)).normalized()
				if absf(lower - (w - 1)) < best:
					best = absf(lower - (w - 1))
					WARD_PADS["ward%d" % (w + 1)] = {"at": foot + off * 1.6, "radius": 2.4, "else": Vector3(WARD_VIEW[w].x, FLOOR[w], WARD_VIEW[w].z)}


## Every place that can be touched: the stations, and the broken stairs.
static func places() -> Dictionary:
	var out: Dictionary = PADS.merged(WARD_PADS)
	for id: String in _plan.get("plots", {}):
		var plot: Dictionary = _plan["plots"][id]
		if WARDS[plot["ward"]] == Wards.UNLOCKED and not _taken_plots.has(id):
			out["plot:" + id] = {"at": Vector3(plot["at"].x, FLOOR[plot["ward"]], plot["at"].y), "radius": 3.0}
	return out


## 0 for a ward people live in, 1 for a ruin, something between while it is being cleared.
static func ruined(ward: int) -> float:
	return 1.0 if WARDS[ward] == Wards.LOCKED_RUIN else 0.45 if WARDS[ward] == Wards.RESTORING else 0.0


## The state of a way: that of the worse ward it joins.
static func way_state(link: int) -> String:
	for state: String in [Wards.LOCKED_RUIN, Wards.RESTORING]:
		if WARDS[LINKS[link][0]] == state or WARDS[LINKS[link][1]] == state:
			return state
	return Wards.UNLOCKED


## Lays the island out for the account that is open, and builds it again if that is not what stands.
var _offers: Node3D


func fit_layout() -> void:
	var want: Array = _wanted()
	_laid_by = get_instance_id()
	if want == _laid:
		apply_layout(want[0], want[1], want[2], want[5], want[6], want[7])
		apply_wards(want[3])
		return
	_laid = want
	apply_layout(want[0], want[1], want[2], want[5], want[6], want[7])
	apply_wards(want[3])
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_made = [null, null, null]
	_kits = [null, null, null]
	_offers = null
	_relics = null
	_relic_count = 0
	_lost = null
	_lost_node = null
	_lost_count = 0
	_homes = null
	_village_node = null
	_village.clear()
	_far = null
	_far_node = null
	_far_count = 0
	_plates = null
	_beds = null
	_bed_names = ""
	_spots = {}
	levels = {}
	_ruin_sites.clear()
	_stand_up()
	set_hour(_hour)


func _stand_up() -> void:
	air = CitadelAir.new()
	add_child(air)
	_ground = TerraceBuilder.build(self) if dimension == "" else GroundBuilder.build(self) if dimension.begins_with(HomeDimension.OWN) else DimensionBuilder.build(self)
	_build_light()
	show_built({})


# ------------------------------------------------------------------ which layout

## The dimension laid out now, "" for the first settlement, and what the seed changed inside it.
static var dimension: String = ""
static var variant: Dictionary = {}
static var air_turn: Vector2 = Vector2(0.0, 1.0)      # how far this world's colours are turned, and how strong they are
static var _offset: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
static var _cells: Array[Dictionary] = []             # {rect, by}: what a made settlement moved on its own, see HomeMaker
static var _pads_home: Dictionary = {}
static var _rooms_home: Array[Dictionary] = []
static var _round_home: Array[Dictionary] = []
static var garden: Array = []            # what the Master laid out between the buildings, see Garden
static var _walks: Dictionary = {}       # per ward the ground one can walk on, once there are fences
var _garden_node: MeshInstance3D
static var inside: Dictionary = {}       # furniture that was moved, see Inside
var _furnished: Dictionary = {}          # the same, as this citadel stands now
static var dress: Dictionary = {}        # what each building was chosen to be made of, see Dress and FacilityBuilder
var _dressed: Dictionary = {}            # the same, as this citadel stands now
static var _laid_by: int = 0             # the citadel that moved things, so that it alone puts them back


static var _plan: Dictionary = {}                      # see HomePlan. {} where the buildings stand square
static var _moves: Dictionary = {}                     # in a plan: cell of the first settlement -> where it went. Not there: it stands nowhere
const NOWHERE: Vector3 = Vector3(0, -50, 0)


## How far a point of the first settlement has moved: with its building where those have places of their own, or else
## with its ward.
static func ward_offset(home: Vector3) -> Vector3:
	var best: int = _home_ward(home)
	if not _plan.is_empty():
		var cell: String = cell_of(home, best)
		if not inside.is_empty():
			return _moves[cell] * (within(home) * home) - home if _moves.has(cell) else NOWHERE - home
		return _moves[cell] * home - home if _moves.has(cell) else NOWHERE - home
	var by: Vector3 = _offset[best]
	var near: float = INF
	for c: Dictionary in _cells:
		if c["ward"] == best:
			var d: float = _off_rect(c["rect"], home)
			if d < near:
				near = d
				by = _offset[best] + c["by"]
	return by


## What moving the furniture does to a spot of the first settlement: a seat goes where its table went.
static func within(home: Vector3) -> Transform3D:
	for id: String in inside:
		var p: Vector3 = _pads_home[id]["at"]
		if absf(home.y - p.y) < 2.0 and absf(home.x - p.x) < 5.0 and absf(home.z - p.z) < 4.0:
			var thing: String = Inside.thing_at(id, Vector2(home.x - p.x, home.z - p.z))
			if thing != "":
				return Transform3D(Basis.IDENTITY, p) * Inside.move(inside, id, thing) * Transform3D(Basis.IDENTITY, -p)
	return Transform3D.IDENTITY


static func moved(home: Vector3) -> Vector3:
	return home + ward_offset(home)


## Which way somebody faces who faces this way in the first settlement.
static func turned(home: Vector3, way: Vector2) -> Vector2:
	if _plan.is_empty():
		return way
	var cell: String = cell_of(home, _home_ward(home))
	if not inside.is_empty():
		way = HomePlan.turned(way, within(home).basis.get_euler().y)
	return HomePlan.turned(way, (_moves[cell] as Transform3D).basis.get_euler().y) if _moves.has(cell) else way


static func _home_ward(home: Vector3) -> int:
	var best: int = 0
	var top: float = INF
	for i: int in RING_HOME.size():
		var d: float = Vector2(home.x - RING_HOME[i].x, home.z - RING_HOME[i].y).length() / RING_HOME[i].z
		if d < top:
			top = d
			best = i
	return best


static func _off_rect(r: Rect2, home: Vector3) -> float:
	var p: Vector2 = Vector2(home.x, home.z)
	return p.distance_to(p.clamp(r.position, r.end))


## The cell of the first settlement a point belongs to, "<ward>/<name>".
static func cell_of(home: Vector3, ward: int) -> String:
	var out: String = ""
	var near: float = INF
	for c: Array in Tables.table("home_ground")["wards"][ward]["cells"]:
		var d: float = _off_rect(Rect2(c[1], c[2], c[3] - c[1], c[4] - c[2]), home)
		if d < near:
			near = d
			out = "%d/%s" % [ward, c[0]]
	return out


## In a plan, where the building of this name was moved and how it was turned, or null when it stands nowhere.
static func move_of(id: String) -> Variant:
	var home: Vector3 = _pads_home[id]["at"] if _pads_home.has(id) else RUINS_HOME[id]
	return _moves.get(cell_of(home, _home_ward(home)))


static func planned() -> bool:
	return not _plan.is_empty()


static func _lay_cells(row: Dictionary) -> void:
	_cells.clear()
	var wards: Array = Tables.table("home_ground")["wards"]
	for t: int in (row.get("places", []) as Array).size():
		for c: Array in wards[t]["cells"]:
			if row["places"][t].has(c[0]):
				var by: Array = row["places"][t][c[0]]
				_cells.append({"ward": t, "rect": Rect2(c[1], c[2], c[3] - c[1], c[4] - c[2]), "by": Vector3(by[0], 0, by[1]), "id": c[0]})


## Moves the wards to where this dimension has them. Everything on a ward goes with it. "" puts it all back.
static func apply_layout(id: String, root: int, own_sky: bool = false, laid: Dictionary = {}, laid_out: Array = [], won: Array = []) -> void:
	if _pads_home.is_empty():
		_pads_home = PADS.duplicate(true)
		_rooms_home = ROOMS.duplicate(true)
		_round_home = ROUND.duplicate(true)
	var row: Dictionary = HomeDimension.row(id)
	dimension = id if not row.is_empty() else ""
	variant = HomeDimension.variant(root, dimension) if dimension != "" else {}
	air_turn = HomeDimension.air(root) if own_sky and dimension != "" and not dimension.begins_with(HomeDimension.OWN) else Vector2(0.0, 1.0)
	_offset.assign([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	RING.assign(RING_HOME)
	FLIGHTS.assign(FLIGHTS_HOME.duplicate(true))
	LINKS.assign(LINKS_HOME.duplicate(true))
	LINK_KIND.assign(["stairs", "stairs"])
	apply_wards([Wards.UNLOCKED, Wards.UNLOCKED])
	FLOOR.assign([LOW, MID, HIGH])
	OUTLINE.assign([PackedVector2Array(), PackedVector2Array(), PackedVector2Array()])
	WARD_DISTANCE = 46.0
	land = won
	_plan = Layout.over(Outland.over(row.get("plan", {}), won), laid)
	garden = laid_out if not _plan.is_empty() else []
	_walks = {}
	_moves = {}
	_lay_cells(row)
	if not _plan.is_empty():
		_lay_plan()
	elif dimension != "":
		for i: int in 3:
			var middle: Vector2 = Vector2(row["rings"][i][0], row["rings"][i][1]) + (variant["nudge"][i] as Vector2)
			_offset[i] = Vector3(middle.x - RING_HOME[i].x, 0, middle.y - RING_HOME[i].y)
			RING[i] = Vector3(middle.x, middle.y, RING_HOME[i].z)
		for f: int in 2:
			for e: int in 2:
				var at: Array = row["flights"][f][e]
				var ward: Vector3 = RING[f + e]
				FLIGHTS[f][e] = Vector3(ward.x + float(at[0]), [LOW, MID, HIGH][f + e], ward.y + float(at[1]))
	SEED_RING.assign(RING)
	SEED_OUTLINE.assign(OUTLINE)
	if not _plan.is_empty():
		for i: int in 3:
			SEED_RING[i].z = row["plan"]["radii"][i]
			SEED_OUTLINE[i] = row["plan"]["outlines"][i]
	_settle()
	LANTERN_PLAZA = LANTERN_PLAZA_HOME + Vector2(_offset[0].x, _offset[0].z) if _plan.is_empty() else _plan["lanterns"]
	for i: int in 3:
		WARD_VIEW[i] = WARD_VIEW_HOME[i] + _offset[i]
		EMPTY_BEDS[i] = moved(EMPTY_BEDS_HOME[i])
		WARD_FAR[i] = WARD_DISTANCE
		if not _plan.is_empty():
			_frame(i)
	var v: Dictionary = (_plan if not _plan.is_empty() and not won.is_empty() else row).get("island", {"focus": [-3, 3, -5], "distance": 154, "carry_focus": [1, 3, -9], "carry_distance": 88, "limits": [-46, -44, 92, 74]})
	ISLAND_FOCUS = Vector3(v["focus"][0], v["focus"][1], v["focus"][2])
	ISLAND_DISTANCE = v["distance"]
	CAMERA_FAR = maxf(160.0, ISLAND_DISTANCE + 4.0) if not _plan.is_empty() else 160.0
	CARRY_FOCUS = Vector3(v["carry_focus"][0], v["carry_focus"][1], v["carry_focus"][2])
	CARRY_DISTANCE = v["carry_distance"]
	CAMERA_LIMITS = Rect2(v["limits"][0], v["limits"][1], v["limits"][2], v["limits"][3])
	var wash: Array = row.get("wash", [1, 1, 1])
	var stone: Color = aired(Color(wash[0], wash[1], wash[2]) / 1.2) * 1.2 if air_turn.x != 0.0 else Color(wash[0], wash[1], wash[2])
	WorldSkin.tell("wash", Vector3(stone.r, stone.g, stone.b))
	WorldSkin.tell("saturation", float(row.get("saturation", 1.0)) * lerpf(1.0, air_turn.y, 0.5))


## Where to look from so that every place on a ward lies on the free part of the picture: not under the bar at the bottom, the
## resources on top or the faces on the right. The nearest such view, and if there is none, the one that hides least.
static func _frame(ward: int) -> void:
	var here: Array[Vector2] = []
	for id: String in PADS:
		var at: Vector3 = PADS[id]["at"]
		if absf(at.y - FLOOR[ward]) < 0.6 and id != "infirmary":
			here.append(Vector2(at.x, at.z))
	for id: String in _plan.get("plots", {}):
		if _plan["plots"][id]["ward"] == ward:
			here.append(_plan["plots"][id]["at"])
	if here.is_empty():
		return
	var box: Rect2 = Rect2(here[0], Vector2.ZERO)
	for p: Vector2 in here:
		box = box.expand(p)
	var pitch: float = deg_to_rad(MasterCamera.PITCH)
	var half: float = tan(deg_to_rad(15.0))
	var least: float = INF
	for back: int in range(0, 17, 2):         # past sixty only if a place would be lost. Further off the pins go, see PlacePins.FAR
		var far: float = WARD_DISTANCE + back
		for i: int in range(-6, 7):
			for j: int in range(-6, 13):
				var look: Vector2 = box.get_center() + Vector2(i, j)
				var out: float = 0.0
				for p: Vector2 in here:
					var d: Vector2 = p - look
					var deep: float = (far - d.y * cos(pitch)) * half
					var x: float = d.x / (deep * 16.0 / 9.0)
					var y: float = -d.y * sin(pitch) / deep
					out += maxf(0.0, maxf(x - 0.76, -0.84 - x)) + maxf(0.0, maxf(y - 0.60, -0.68 - y))
					if x > 0.90 or x < -0.94 or y > 0.96 or y < -0.96:
						out += 2.0               # outside the picture: its pin would be missing until somebody drags the ground
				var cost: float = out * 100.0 + back * 0.5 + maxf(0.0, back - 8.0) * 15.0 + (absf(i) + absf(j)) * 0.01
				if cost < least:
					least = cost
					WARD_VIEW[ward] = Vector3(look.x - 3.0, FLOOR[ward], look.y)      # Main looks three metres past it
					WARD_FAR[ward] = far


## The wards, their walls and the ways between them as the plan has them, and every building that has its place for good.
static func _lay_plan() -> void:
	FLIGHTS.clear()
	LINKS.clear()
	LINK_KIND.clear()
	for i: int in 3:
		var at: Vector2 = _plan["middles"][i]
		FLOOR[i] = _plan["heights"][i]
		RING[i] = Vector3(at.x, at.y, _plan["radii"][i])
		OUTLINE[i] = _plan["outlines"][i]
		_offset[i] = Vector3(at.x - RING_HOME[i].x, FLOOR[i] - [LOW, MID, HIGH][i], at.y - RING_HOME[i].y)
	for l: Dictionary in _plan["links"]:
		var a: int = l["wards"][0]
		var b: int = l["wards"][1]
		FLIGHTS.append([Vector3(l["from"].x, FLOOR[a], l["from"].y), Vector3(l["to"].x, FLOOR[b], l["to"].y)])
		LINKS.append([a, b])
		LINK_KIND.append(l["kind"])
	WARD_DISTANCE = 52.0
	for id: String in _plan["cells"]:
		if not HomePlan.home(id).has_area():
			continue                                 # it was not there in the first settlement: a field, the graves
		_moves[id] = _move(id, _plan["cells"][id])


## From where a cell is in the first settlement to this place, turned as the place is.
static func _move(cell: String, to: Dictionary) -> Transform3D:
	var from: Vector2 = HomePlan.home(cell).get_center()
	var at: Vector2 = to["at"]
	return Transform3D(Basis.IDENTITY, Vector3(at.x, FLOOR[to["ward"]], at.y)) * Transform3D(Basis(Vector3.UP, float(to["yaw"])), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, Vector3(-from.x, -[LOW, MID, HIGH][cell.get_slice("/", 0).to_int()], -from.y))


## Puts every station, ruin, door and thing in the way where its building is.
static func _settle() -> void:
	for k: String in _pads_home:
		PADS[k] = {"at": moved(_pads_home[k]["at"]), "radius": _pads_home[k]["radius"]}
	for k: String in RUINS_HOME:
		RUINS[k] = (RUINS_HOME[k] as Vector3) + ward_offset(RUINS_HOME[k])
	for k: String in GROUND_HOME:
		GROUND[k] = (GROUND_HOME[k] as Vector3) + ward_offset(GROUND_HOME[k])
	ROOMS.assign(_rooms_home.duplicate(true))
	if not _plan.is_empty():
		ROOMS.assign(ROOMS.filter(func(r: Dictionary) -> bool: return moved(r["door"][0]).y > -10.0))
	for room: Dictionary in ROOMS:
		if not _plan.is_empty():                 # turned with its building: corners, not a rectangle
			var r: Rect2 = room["rect"]
			var y: float = room["door"][0].y
			var move: Transform3D = _moves[cell_of(room["door"][0], _home_ward(room["door"][0]))]
			var poly: PackedVector2Array = []
			for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				var q: Vector3 = move * Vector3(c.x, y, c.y)
				poly.append(Vector2(q.x, q.z))
			room["poly"] = poly
			if room.has("things") and not inside.is_empty():
				room["things"] = (room["things"] as Array).map(func(t: Rect2) -> Rect2:
					var c: Vector2 = r.position + t.get_center()
					var by_it: Transform3D = within(Vector3(c.x, y, c.y))
					var to: Vector3 = by_it * Vector3(c.x, y, c.y)
					var size: Vector2 = t.size if absf(by_it.basis.x.x) > 0.5 else Vector2(t.size.y, t.size.x)
					return Rect2(Vector2(to.x, to.z) - r.position - size / 2.0, size))
			room["door"] = (room["door"] as Array).map(func(d: Vector3) -> Vector3: return move * d)
			continue
		var by: Vector3 = ward_offset(room["door"][0])
		room["rect"] = Rect2((room["rect"] as Rect2).position + Vector2(by.x, by.z), (room["rect"] as Rect2).size)
		room["door"] = (room["door"] as Array).map(func(d: Vector3) -> Vector3: return d + by)
	ROUND.assign(_round_home.duplicate(true))
	for thing: Dictionary in ROUND:
		thing["at"] = moved(thing["at"])


## A colour of the air as this world has it.
static func aired(c: Color) -> Color:
	return Color.from_hsv(fposmod(c.h + air_turn.x, 1.0), clampf(c.s * air_turn.y, 0.0, 1.0), c.v, c.a) if air_turn != Vector2(0.0, 1.0) else c


# ------------------------------------------------------------------ the shape of the place

## The ward a point belongs to: the ring it is deepest inside, or nearest to.
static func terrace_of(p: Vector3) -> int:
	var best: int = 0
	var top: float = INF
	for i: int in RING.size():
		var by: Vector2 = Vector2(p.x - RING[i].x, p.z - RING[i].y)
		var d: float = by.length() / edge(i, by)
		if d < top:
			top = d
			best = i
	return best


static func on_ward(p: Vector3, ward: int) -> bool:
	var by: Vector2 = Vector2(p.x - RING[ward].x, p.z - RING[ward].y)
	return by.length() <= edge(ward, by)


## How far a ward reaches from its middle in this direction.
static func edge(ward: int, way: Vector2) -> float:
	return RING[ward].z if OUTLINE[ward].is_empty() else HomePlan.edge(OUTLINE[ward], Vector2(RING[ward].x, RING[ward].y), way.angle())


## The same as the seed made it.
static func seed_edge(ward: int, way: Vector2) -> float:
	return SEED_RING[ward].z if SEED_OUTLINE[ward].is_empty() else HomePlan.edge(SEED_OUTLINE[ward], Vector2(SEED_RING[ward].x, SEED_RING[ward].y), way.angle())


## Whether this is ground that was won, or within so many metres of it.
static func on_land(p: Vector2, near: float = 0.0) -> bool:
	for l: Dictionary in land:
		if l["done"] and not SEED_OUTLINE[0].is_empty():
			var new: PackedVector2Array = Outland.piece(SEED_OUTLINE[0], Vector2(SEED_RING[0].x, SEED_RING[0].y), l["way"])
			if Geometry2D.is_point_in_polygon(p, new) or near > 0.0 and HomePlan._apart(new, p) < near:
				return true
	return false


## Ground height anywhere people walk, stairs included.
static func height_at(x: float, z: float) -> float:
	for f: Array in FLIGHTS:
		var from: Vector2 = Vector2(f[0].x, f[0].z)
		var run: Vector2 = Vector2(f[1].x, f[1].z) - from
		var t: float = (Vector2(x, z) - from).dot(run) / run.length_squared()
		if t > 0.0 and t < 1.0 and (from + run * t).distance_to(Vector2(x, z)) < STAIR_WIDTH / 2.0:
			return lerpf(f[0].y, f[1].y, t)
	return FLOOR[terrace_of(Vector3(x, 0, z))]


static func _room_of(p: Vector3) -> int:
	for i: int in ROOMS.size():
		if ROOMS[i].has("poly"):
			if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), ROOMS[i]["poly"]):
				return i
		elif (ROOMS[i]["rect"] as Rect2).has_point(Vector2(p.x, p.z)):
			return i
	return -1


## The corners of a room, in order.
static func walls_of(room: Dictionary) -> PackedVector2Array:
	if room.has("poly"):
		return room["poly"]
	var r: Rect2 = room["rect"]
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Corner points to walk through: doors, stairs, and round the things in the way.
static func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var stops: Array[Vector3] = []
	var a: int = _room_of(from)
	var b: int = _room_of(to)
	if a != b and a >= 0:
		var out_by: Array = (ROOMS[a]["door"] as Array).duplicate()
		out_by.reverse()
		stops.append_array(out_by)
	var enter: Array = ROOMS[b]["door"] if a != b and b >= 0 else []
	var lane: float = clampf((from.x + to.x) * 0.04, -1.3, 1.3)      # not everybody in the same rut
	var at: int = terrace_of(from)
	var goal: int = terrace_of(to)
	for step: Vector2i in _way(at, goal, from, to):
		var climb: Array[Vector3] = _flight(step.x, lane)
		if step.y < 0:
			climb.reverse()
		stops.append_array(climb)
	stops.append_array(enter)
	stops.append(to)
	var out: Array[Vector3] = []
	var p: Vector3 = from
	for s: Vector3 in stops:
		if terrace_of(p) == terrace_of(s):
			var legs: Array[Vector3] = _round_walls(p, s) if _cells.is_empty() and _plan.is_empty() else _between_walls(p, s)
			legs = _round_fences(p, s, legs)
			legs.append(s)
			for q: Vector3 in legs:
				for w: Vector3 in _round_tables(p, q):
					out.append_array(_round_things(p, w))
					out.append(w)
					p = w
				if q != s:
					out.append_array(_round_things(p, q))
					out.append(q)
					p = q
			out.append_array(_round_things(p, s))
		out.append(s)
		p = s
	return out if LAID.is_empty() else _round_laid(from, out)


## The same way again, round the supper tables: no leg of it crosses one, and whoever sits at one gets up behind their seat.
static func _round_laid(from: Vector3, way: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var p: Vector3 = from
	for s: Vector3 in way:
		var things: Array[PackedVector2Array] = []
		for t: Dictionary in LAID:
			if terrace_of(p) == terrace_of(s) and absf(float(t["y"]) - FLOOR[terrace_of(p)]) < 1.0:
				things.append(t["poly"])
		if not things.is_empty():
			var a: Vector2 = Vector2(p.x, p.z)
			var b: Vector2 = Vector2(s.x, s.z)
			var out_of: Vector2 = _out_of(things, a)
			var into: Vector2 = _out_of(things, b)
			if out_of != a:
				out.append(Vector3(out_of.x, s.y, out_of.y))
			var clear: Callable = func(x: Vector2, y: Vector2) -> bool: return not things.any(func(r: PackedVector2Array) -> bool: return _cuts(r, x, y))
			if not clear.call(out_of, into):
				var at: Array[Vector2] = [out_of, into]
				for r: PackedVector2Array in things:
					for q: Vector2 in [r[0] + Vector2(-0.35, -0.35), r[1] + Vector2(0.35, -0.35), r[2] + Vector2(0.35, 0.35), r[3] + Vector2(-0.35, 0.35)]:
						at.append(q)
				out.append_array(_shortest(at, clear, s.y))
			if into != b:
				out.append(Vector3(into.x, s.y, into.y))
		out.append(s)
		p = s
	return out


## The same way again when a fence stands across it, over the ground square by square.
static func _round_fences(p: Vector3, s: Vector3, legs: Array[Vector3]) -> Array[Vector3]:
	if garden.is_empty():
		return legs
	var ward: int = terrace_of(p)
	var at: Vector2 = Vector2(p.x, p.z)
	var bars: Array[PackedVector2Array] = Garden.bars(garden, ward)
	var clear: bool = true
	for q: Vector3 in legs + ([s] as Array[Vector3]):
		for bar: PackedVector2Array in bars:
			clear = clear and Geometry2D.segment_intersects_segment(at, Vector2(q.x, q.z), bar[0], bar[1]) == null
		at = Vector2(q.x, q.z)
	if clear:
		return legs
	if not _walks.has(ward):
		var plan: Dictionary = _plan.duplicate()
		plan["garden"] = garden
		_walks[ward] = Layout._ground(plan, ward)
	var g: AStarGrid2D = _walks[ward]
	var a: Vector2i = Layout._free_near(g, Vector2(p.x, p.z))
	var b: Vector2i = Layout._free_near(g, Vector2(s.x, s.z))
	if a == Vector2i.MAX or b == Vector2i.MAX:
		return legs
	var line: Array[Vector2] = Layout._straightened(g, g.get_id_path(a, b))
	var out: Array[Vector3] = []
	for q: Vector2 in line:
		out.append(Vector3(q.x, s.y, q.y))
	return out if not out.is_empty() else legs


## Hidden while it is being changed, because the one who changes it draws it.
func show_garden(on: bool) -> void:
	if _garden_node != null:
		_garden_node.visible = on


## Whether this spot is on one of them.
static func on_laid(at: Vector3) -> bool:
	return LAID.any(func(t: Dictionary) -> bool: return absf(float(t["y"]) - at.y) < 1.0 and Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), t["poly"]))


## The stairs to take from one ward to another: which, and 1 for the way they were built or -1 for the other. The shortest
## of all the ways there are, and there are never more than four stairs.
static func _way(at: int, goal: int, from: Vector3, to: Vector3) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var top: float = INF
	var open: Array[Dictionary] = [{"at": at, "p": from, "been": [at], "way": [] as Array[Vector2i], "l": 0.0}]
	while not open.is_empty():
		var o: Dictionary = open.pop_back()
		if o["at"] == goal:
			var l: float = float(o["l"]) + (o["p"] as Vector3).distance_to(to)
			if l < top:
				top = l
				best = o["way"]
			continue
		for i: int in LINKS.size():
			for turn: int in [1, -1]:
				var a: int = LINKS[i][0 if turn == 1 else 1]
				var b: int = LINKS[i][1 if turn == 1 else 0]
				if a == o["at"] and not (o["been"] as Array).has(b) and (WARDS[b] == Wards.UNLOCKED or b == goal):
					var way: Array[Vector2i] = (o["way"] as Array[Vector2i]).duplicate()
					way.append(Vector2i(i, turn))
					var foot: Vector3 = FLIGHTS[i][0 if turn == 1 else 1]
					var head: Vector3 = FLIGHTS[i][1 if turn == 1 else 0]
					open.append({"at": b, "p": head, "been": (o["been"] as Array) + [b], "way": way, "l": float(o["l"]) + (o["p"] as Vector3).distance_to(foot) + foot.distance_to(head)})
	return best


static func _flight(i: int, lane: float) -> Array[Vector3]:
	var a: Vector3 = FLIGHTS[i][0]
	var b: Vector3 = FLIGHTS[i][1]
	var along: Vector3 = Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var side: Vector3 = Vector3(-along.z, 0, along.x) * lane
	return [a + side - along * 0.4, b + side + along * 0.4]


## Corners to pass when a building stands between two points on the same level.
static func _round_walls(p: Vector3, s: Vector3) -> Array[Vector3]:
	var a: Vector2 = Vector2(p.x, p.z)
	var b: Vector2 = Vector2(s.x, s.z)
	for room: Dictionary in ROOMS:
		var r: Rect2 = room["rect"]
		if terrace_of(room["door"][0]) != terrace_of(p) or r.has_point(a) or r.has_point(b) or not _crosses(r, a, b):
			continue
		var g: Rect2 = r.grow(0.6)
		var c: Array[Vector2] = [g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]
		var best: Array[Vector2] = []
		var top: float = INF
		for i: int in 4:
			for step: int in [0, 1, 3]:
				var way: Array[Vector2] = [c[i]]
				if step > 0:
					way.append(c[(i + step) % 4])
				if _crosses(r, a, way[0]) or _crosses(r, way[-1], b):
					continue
				var l: float = a.distance_to(way[0]) + way[0].distance_to(way[-1]) + way[-1].distance_to(b)
				if l < top:
					top = l
					best = way
		var out: Array[Vector3] = []
		for q: Vector2 in best:
			out.append(Vector3(q.x, s.y, q.y))
		return out
	return []


## The same where buildings stand anywhere, and more than one can be in the way: the shortest way from corner to corner.
static func _between_walls(p: Vector3, s: Vector3, also: Array[PackedVector2Array] = []) -> Array[Vector3]:
	var a: Vector2 = Vector2(p.x, p.z)
	var b: Vector2 = Vector2(s.x, s.z)
	var walls: Array[PackedVector2Array] = []
	for room: Dictionary in ROOMS:
		var r: PackedVector2Array = walls_of(room)
		if terrace_of(room["door"][0]) == terrace_of(p) and not Geometry2D.is_point_in_polygon(a, r) and not Geometry2D.is_point_in_polygon(b, r):
			walls.append(r)
	walls.append_array(also)
	var ward: int = terrace_of(p)
	var clear: Callable = func(x: Vector2, y: Vector2) -> bool:
		return not walls.any(func(r: PackedVector2Array) -> bool: return _cuts(r, x, y)) and (_plan.is_empty() or _stays(ward, x, y))
	if clear.call(a, b):
		return []
	var at: Array[Vector2] = [a, b]
	for r: PackedVector2Array in walls:
		var u: Vector2 = (r[1] - r[0]).normalized() * 0.6
		var v: Vector2 = (r[3] - r[0]).normalized() * 0.6
		for q: Vector2 in [r[0] - u - v, r[1] + u - v, r[2] + u + v, r[3] - u + v]:
			if _plan.is_empty() or on_ward(Vector3(q.x, 0, q.y), ward):
				at.append(q)
	if not _plan.is_empty():
		at.append(Vector2(RING[ward].x, RING[ward].y))      # a ward that is not round can always be crossed by its middle
	return _shortest(at, clear, s.y)


## Round what stands in the room somebody walks in, and out from behind the table before anything else.
static func _round_tables(p: Vector3, s: Vector3) -> Array[Vector3]:
	var i: int = _room_of(p)
	i = i if i >= 0 else _room_of(s)
	if i < 0 or not ROOMS[i].has("things"):
		return []
	var room: PackedVector2Array = walls_of(ROOMS[i])
	var u: Vector2 = (room[1] - room[0]).normalized()
	var v: Vector2 = (room[3] - room[0]).normalized()
	var things: Array[PackedVector2Array] = []
	for r: Rect2 in ROOMS[i]["things"]:
		var c: Vector2 = room[0] + u * r.position.x + v * r.position.y
		things.append(PackedVector2Array([c, c + u * r.size.x, c + u * r.size.x + v * r.size.y, c + v * r.size.y]))
	var a: Vector2 = Vector2(p.x, p.z)
	var b: Vector2 = Vector2(s.x, s.z)
	var from: Vector2 = _out_of(things, a)
	var to: Vector2 = _out_of(things, b)
	var out: Array[Vector3] = []
	if from != a:
		out.append(Vector3(from.x, s.y, from.y))
	var clear: Callable = func(x: Vector2, y: Vector2) -> bool: return not things.any(func(r: PackedVector2Array) -> bool: return _cuts(r, x, y))
	if not clear.call(from, to):
		var at: Array[Vector2] = [from, to]
		for r: PackedVector2Array in things:
			for q: Vector2 in [r[0] - u * BESIDE - v * BESIDE, r[1] + u * BESIDE - v * BESIDE, r[2] + u * BESIDE + v * BESIDE, r[3] - u * BESIDE + v * BESIDE]:
				if Geometry2D.is_point_in_polygon(q, room):
					at.append(q)
		out.append_array(_shortest(at, clear, s.y))
	if to != b:
		out.append(Vector3(to.x, s.y, to.y))
	return out


const BESIDE: float = 0.3              # how near to a table somebody walks


## Where somebody at a table stands up to: behind their seat.
static func _out_of(things: Array[PackedVector2Array], a: Vector2) -> Vector2:
	for r: PackedVector2Array in things:
		if Geometry2D.is_point_in_polygon(a, r):
			var best: Vector2 = a
			var near: float = INF
			for i: int in 4:
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(a, r[i], r[(i + 1) % 4])
				if q.distance_to(a) < near:
					near = q.distance_to(a)
					best = q + (q - (r[0] + r[2]) * 0.5).project((r[(i + 1) % 4] - r[i]).orthogonal()).normalized() * BESIDE
			return best
	return a


## The corners of the shortest way from the first of these points to the second. Empty if there is none.
static func _shortest(at: Array[Vector2], clear: Callable, y: float) -> Array[Vector3]:
	var far: Array[float] = []
	var back: Array[int] = []
	far.resize(at.size())
	far.fill(INF)
	back.resize(at.size())
	far[0] = 0.0
	var open: Array = range(at.size())
	while not open.is_empty():
		var i: int = open.reduce(func(x: int, y: int) -> int: return y if far[y] < far[x] else x)
		open.erase(i)
		if i == 1 or far[i] == INF:
			break
		for j: int in open:
			var l: float = far[i] + at[i].distance_to(at[j])
			if l < far[j] and clear.call(at[i], at[j]):
				far[j] = l
				back[j] = i
	var out: Array[Vector3] = []
	var i: int = back[1]
	while i != 0 and far[1] < INF:
		out.push_front(Vector3(at[i].x, y, at[i].y))
		i = back[i]
	return out


## Is there ground the whole way? The last step on or off a stair may be over its edge.
static func _stays(ward: int, a: Vector2, b: Vector2) -> bool:
	var n: int = ceili(a.distance_to(b))
	for i: int in range(1, n):
		var p: Vector2 = a.lerp(b, float(i) / n)
		if not on_ward(Vector3(p.x, 0, p.y), ward) and minf(p.distance_to(a), p.distance_to(b)) > 1.2:
			return false
	return true


static func _cuts(r: PackedVector2Array, a: Vector2, b: Vector2) -> bool:
	for i: int in 4:
		if Geometry2D.segment_intersects_segment(a, b, r[i], r[(i + 1) % 4]) != null:
			return true
	return false


static func _crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	var c: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i: int in 4:
		if Geometry2D.segment_intersects_segment(a, b, c[i], c[(i + 1) % 4]) != null:
			return true
	return false


static func _round_things(p: Vector3, s: Vector3) -> Array[Vector3]:
	var a: Vector2 = Vector2(p.x, p.z)
	var b: Vector2 = Vector2(s.x, s.z)
	for o: Dictionary in ROUND:
		var c: Vector2 = Vector2(o["at"].x, o["at"].z)
		var r: float = float(o["r"])
		if terrace_of(o["at"]) != terrace_of(p) or a.distance_to(c) < r or b.distance_to(c) < r:
			continue
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(c, a, b)
		if near.distance_to(c) >= r:
			continue
		var side: Vector2 = (near - c).normalized() if near.distance_to(c) > 0.05 else (b - a).orthogonal().normalized()
		var q: Vector2 = c + side * (r + 0.45)
		if not on_ward(Vector3(q.x, 0, q.y), terrace_of(p)):
			q = c - side * (r + 0.45)
		return [Vector3(q.x, s.y, q.y)]
	return []


# ------------------------------------------------------------------ what stands

## How far a building stands from where it would by default.
static func shift(id: String) -> Vector3:
	return PADS[id]["at"] - GROUND[id] if GROUND.has(id) and _plan.is_empty() else Vector3.ZERO


## spots: building -> the ground it stands on, see CitadelState.spot_of(). Anything left out is at home.
## Everything that reads PADS, ROOMS or ROUND follows.
static func apply_plots(spots: Dictionary) -> void:
	_taken_plots = spots.values()
	if not _plan.is_empty():
		for id: String in GROUND_HOME:
			var cell: String = cell_of(GROUND_HOME[id], _home_ward(GROUND_HOME[id]))
			_moves.erase(cell)
			if (_plan["plots"] as Dictionary).has(spots.get(id, "")):
				_moves[cell] = _move(cell, _plan["plots"][spots[id]])
		var dig: Dictionary = PADS.get("dig", {"at": NOWHERE, "radius": 0.01})
		_settle()
		PADS["dig"] = dig
		return
	for id: String in GROUND:
		var spot: String = spots.get(id, id)
		var at: Vector3 = GROUND.get(spot, GROUND[id])      # the old ground may still stand for a moment when an account with a plan opens
		if id == "quarters" and spot == "arena":
			at.x += 0.5                    # a wider house than the sand it takes, and the pavilion is next door
		var by: Vector3 = at - (PADS[id]["at"] as Vector3)
		if by == Vector3.ZERO:
			continue
		for room: Dictionary in ROOMS:
			if room.get("of", "") == id:
				room["rect"] = Rect2((room["rect"] as Rect2).position + Vector2(by.x, by.z), (room["rect"] as Rect2).size)
				room["door"] = (room["door"] as Array).map(func(d: Vector3) -> Vector3: return d + by)
		for thing: Dictionary in ROUND:
			if thing.get("of", "") == id:
				thing["at"] += by
		PADS[id] = {"at": at, "radius": PADS[id]["radius"]}


## The buildings on a ward. Those that stand nowhere yet are on none.
static func on_terrace(t: int) -> Array:
	return FacilityBuilder.ON_TERRACE[t] if _plan.is_empty() else PADS.keys().filter(func(id: String) -> bool:
		return FacilityBuilder.DEFAULT.has(id) and PADS[id]["at"].y > -10.0 and terrace_of(PADS[id]["at"]) == t)


## levels: facility id -> level. 0 is a staked-out foundation. Rebuilds only the terraces that changed.
func show_built(now: Dictionary, spots: Dictionary = {}, chosen: Dictionary = {}, furniture: Dictionary = {}) -> void:
	var stood: Dictionary = _furnished
	_furnished = furniture.duplicate(true)
	inside = _furnished if not _plan.is_empty() else {}
	apply_plots(spots)
	var moved: bool = spots != _spots
	_spots = spots.duplicate()
	var was: Dictionary = _dressed
	_dressed = chosen.duplicate(true)
	dress = _dressed
	for t: int in 3:
		var changed: bool = _made[t] == null or (moved and t > 0)
		for id: String in on_terrace(t):
			changed = changed or int(now.get(id, FacilityBuilder.DEFAULT[id])) != int(levels.get(id, FacilityBuilder.DEFAULT[id])) or was.get(id, {}) != _dressed.get(id, {}) or stood.get(id, {}) != _furnished.get(id, {})
		if changed:
			_raise(t, now)
	levels = now.duplicate()
	_gather_light()


func _raise(t: int, now: Dictionary) -> void:
	if _made[t] != null:
		_made[t].queue_free()
	var k: CitadelKit = CitadelKit.new()
	k.swap = GroundBuilder.materials()
	k.ruin = ruined(t)
	for id: String in on_terrace(t):
		FacilityBuilder.build(k, id, int(now.get(id, FacilityBuilder.DEFAULT[id])))
	for id: String in RUINS:
		if terrace_of(RUINS[id]) == t:
			FacilityBuilder.ruin(k, id, _site(id))
	_kits[t] = k
	if not _plan.is_empty() and WARDS[t] == Wards.UNLOCKED:
		_stake(k, t)
	if k.ruin > 0.0:
		k.lamps.clear()
		k.fires.clear()
	_made[t] = k.node()
	add_child(_made[t])


## Ground nothing stands on yet, marked out for whatever it will be.
func _stake(k: CitadelKit, t: int) -> void:
	for id: String in _plan["plots"]:
		var plot: Dictionary = _plan["plots"][id]
		if plot["ward"] == t and not _spots.values().has(id):
			var size: Vector2 = plot["size"]
			k.carried(Transform3D(Basis(Vector3.UP, float(plot["yaw"])), Vector3(plot["at"].x, FLOOR[t], plot["at"].y)))
			k.foundation(Vector3.ZERO, size.x - 1.6, size.y - 1.6, 210 + t * 4 + id.unicode_at(1) - 97)
			k.carried(Transform3D.IDENTITY)


func _site(id: String) -> Dictionary:
	for s: Dictionary in _ruin_sites:
		if s["id"] == id:
			return s
	return {"id": id, "state": "buried", "progress": 0.0}


## Progress shows in four stages, so digging visibly moves earth without rebuilding every hour.
static func _dig_stage(s: Dictionary) -> int:
	return 9 if s["state"] == "open" else 0 if s["state"] == "buried" else 1 + int(float(s["progress"]) * 3.99)


func show_ruins(sites: Array) -> void:
	var touched: Array[int] = []
	var before: Dictionary = {}
	for id: String in RUINS:
		before[id] = _dig_stage(_site(id))
	_ruin_sites.assign(sites)
	var aim: String = ""
	for id: String in RUINS:
		var s: Dictionary = _site(id)
		if s["state"] == "digging" or (aim == "" and s["state"] == "buried"):
			aim = id
		if _dig_stage(s) != before[id] and not touched.has(terrace_of(RUINS[id])):
			touched.append(terrace_of(RUINS[id]))
	PADS["dig"] = {"at": RUINS[aim], "radius": 1.8} if aim != "" else {"at": Vector3(0, -50, 0), "radius": 0.01}
	if WARDS.has(Wards.RESTORING):
		PADS["dig"] = {"at": WARD_PADS["ward%d" % (WARDS.find(Wards.RESTORING) + 1)]["at"], "radius": 1.8}
	elif planned() and not sites.any(func(r: Dictionary) -> bool: return r["state"] == "digging"):
		var at: Array = land.filter(func(l: Dictionary) -> bool: return not l["done"])
		var marks: Array = garden.filter(func(i: Dictionary) -> bool: return i["kind"] == "mark")
		if not at.is_empty():
			PADS["dig"] = {"at": OutlandBuilder.dig_at(at[0]["way"]), "radius": 1.8}
		elif not marks.is_empty():
			var p: Vector2 = Garden.points(marks[0])[0]
			PADS["dig"] = {"at": Vector3(p.x, FLOOR[int(marks[0]["ward"])], p.y), "radius": 1.8}
	for t: int in touched:
		_raise(t, levels)
	if not touched.is_empty():
		_gather_light()


## Puts one weapon in a niche for each enshrined relic.
func show_relics(count: int) -> void:
	if count == _relic_count:
		return
	_relic_count = count
	if _relics != null:
		_relics.queue_free()
		_relics = null
	if count <= 0:
		return
	var k: CitadelKit = CitadelKit.new()
	for i: int in mini(count, 10):
		FacilityBuilder.relic(k, i)
	_relics = k.node()
	add_child(_relics)


## A light and a few things of a day in front of every small house somebody lives in. folk: how many live in each.
func show_village(folk: Array[int]) -> void:
	if folk == _village:
		return
	_village = folk.duplicate()
	if _village_node != null:
		_village_node.queue_free()
		_village_node = null
	_homes = null
	if not dimension.begins_with(HomeDimension.OWN) or folk.is_empty():
		_gather_light()
		return
	_homes = CitadelKit.new()
	for i: int in mini(folk.size(), GroundBuilder.homes.size()):
		var home: Array = GroundBuilder.homes[i]
		_homes.at(home[1], home[2])
		_homes.piece("lamp_post", Vector3(-1.7, 0, 1.5))
		_homes.lamp(Vector3(-1.2, 1.95, 1.5), 5.5, Color("ffb35c"), 1.35)
		if folk[i] >= 4:
			_homes.piece("bench", Vector3(0.4, 0, 1.9), 4.0, Vector3.ONE * 0.9)
		if folk[i] >= 8:
			_homes.piece("flower_pot", Vector3(-0.8, 0, 1.6), 0.0, Vector3.ONE * 0.9)
	_homes.at(Vector3.ZERO)
	_village_node = _homes.node()
	add_child(_village_node)
	_gather_light()


## How many floors are quiet, as lights out there.
func show_climb(floors: int) -> void:
	if floors == _far_count or not dimension.begins_with(HomeDimension.OWN):
		return
	_far_count = floors
	if _far_node != null:
		_far_node.queue_free()
		_far_node = null
	_far = null
	if floors > 0:
		_far = CitadelKit.new()
		FarLights.build(_far, floors)
		_far_node = _far.node(false)
		add_child(_far_node)
	_gather_light()


## One lantern for everybody who died, in the order they went, round the plaza at the front of the island. They are
## never taken away. It is the emptiest place there is on the first day, and the only one that fills by itself.
func show_lost(count: int) -> void:
	_show_empty_beds()               # these run out with the days, not with the count
	if count == _lost_count:
		return
	_lost_count = count
	if _lost_node != null:
		_lost_node.queue_free()
		_lost_node = null
	_lost = null
	if count > 0:
		_lost = CitadelKit.new()
		for i: int in mini(count, LANTERNS):
			_lantern(_lost, lantern_at(i))
		_lost_node = _lost.node()
		add_child(_lost_node)
	_gather_light()


## Where an empty bed is set out in the open on each ward, the first of a row.
const EMPTY_BEDS_HOME: Array[Vector3] = [Vector3(-3.6, LOW, 16.0), Vector3(17.0, MID, -10.0), Vector3(-22.0, HIGH, -14.0)]
static var EMPTY_BEDS: Array[Vector3] = EMPTY_BEDS_HOME.duplicate()
const MOST_EMPTY: int = 4


## Somebody's bed, carried out and left made, with their name over it, for a few days after they die.
func _show_empty_beds() -> void:
	var s: GameSession = GameState.session
	if s == null:
		return
	if _plates == null or not is_instance_valid(_plates):
		_plates = NamePlates.new()
		add_child(_plates)
	_plates.refresh(s)
	var names: String = ""
	var rows: Array[Array] = []
	for t: int in [1, 2, 3]:
		rows.append(Bearing.empty_beds(s, t).slice(-MOST_EMPTY))
		for f: Dictionary in rows[t - 1]:
			names += "%d%s;" % [t, f["id"]]
	if names == _bed_names:
		return
	_bed_names = names
	if _beds != null:
		_beds.queue_free()
		_beds = null
	if names == "":
		return
	_beds = Node3D.new()
	add_child(_beds)
	var k: CitadelKit = CitadelKit.new()
	for t: int in 3:
		for i: int in rows[t].size():
			var at: Vector3 = EMPTY_BEDS[t] + Vector3(i * 1.9, 0, 0)
			k.bed(at, "linen", "dark_wood")
			var tag: Label3D = Label3D.new()
			tag.text = str(rows[t][i]["name"]).get_slice(" ", 0)
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.font_size = 48
			tag.outline_size = 14
			tag.pixel_size = 0.011
			tag.modulate = Color("f2e9df")
			tag.outline_modulate = Color("120e10")
			tag.position = at + Vector3(0, 1.3 + 1.5 * (i % 2), 0)     # every other one well higher: seen from above, a small step does not part them
			_beds.add_child(tag)
	_beds.add_child(k.node())


## Open plots with what each would do for the building that is being chosen: {plot: text}. {} takes them away.
func show_offers(offers: Dictionary) -> void:
	if _offers != null:
		_offers.queue_free()
		_offers = null
	if offers.is_empty():
		return
	_offers = Node3D.new()
	add_child(_offers)
	for id: String in offers:
		var plot: Dictionary = _plan["plots"][id]
		var tag: Label3D = Label3D.new()
		tag.text = offers[id]
		tag.font = UiKit.font("strong")
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.font_size = 48
		tag.outline_size = 14
		tag.pixel_size = 0.021
		tag.modulate = Color("f2e9df")
		tag.outline_modulate = Color("120e10")
		tag.position = Vector3(plot["at"].x, FLOOR[plot["ward"]] + 2.0, plot["at"].y)
		_offers.add_child(tag)


const LANTERNS: int = 48

static func lantern_at(i: int) -> Vector3:
	var n: int = i % 24                         # a second ring outside the first when the first is full
	var side: float = 1.0 if n % 2 == 0 else -1.0
	var a: float = PI / 2.0 - side * (n + 1) / 2 * TAU / 24.0
	var p: Vector2 = LANTERN_PLAZA + Vector2.from_angle(a) * (5.4 if i < 24 else 6.9)
	return Vector3(p.x, FLOOR[0] + 0.05, p.y)


## The lantern under a finger, as its place in the list of the dead, or -1.
func lantern_near(camera: Camera3D, at: Vector2, reach: float) -> int:
	var best: int = -1
	for i: int in mini(_lost_count, LANTERNS):
		var d: float = camera.unproject_position(lantern_at(i) + Vector3(0, 0.8, 0)).distance_to(at)
		if d < reach:
			reach = d
			best = i
	return best


static func _lantern(k: CitadelKit, p: Vector3) -> void:
	# Open at the top: this camera looks down, and a roof would hide the only thing that matters about it
	k.box(p, Vector3(0.66, 0.2, 0.66), "wall", "wall_top")
	k.box(p + Vector3(0, 0.2, 0), Vector3(0.3, 0.5, 0.3), "ashlar", "marble")
	k.drum(p + Vector3(0, 0.7, 0), 0.2, 0.34, 0.2, "marble", "coal", 8)
	k.drum(p + Vector3(0, 0.86, 0), 0.19, 0.0, 0.52, "flame", "", 6, 1.0)
	k.lamp(p + Vector3(0, 1.05, 0), 3.0, Color("ffc27a"), 0.8)


# ------------------------------------------------------------------ light

func _build_light() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.8
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	Quality.follow(sun, "sun")
	env = Environment.new()
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://render/shaders/world_sky.gdshader")
	_sky.set_shader_parameter("noise", load("res://assets/noise.png"))
	var above: Sky = Sky.new()
	above.sky_material = _sky
	above.radiance_size = Sky.RADIANCE_SIZE_64
	above.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = above
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	we.set_meta("glows", false)          # the halos do it here
	Quality.follow(we, "sky")
	Quality.apply()
	_weather = Weather.new()
	add_child(_weather)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(260, 220)
	_mist = ShaderMaterial.new()
	_mist.shader = preload("res://render/shaders/citadel_mist.gdshader")
	plane.material = _mist
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = plane
	m.position = Vector3(0, -9.0, -14)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	if dimension == "" or float(Land.below()["level"]) < -9.0:     # it lies over the depths, and some lands have none
		Quality.follow(m, "mist")
	else:
		m.visible = false
	if dimension != "":
		_build_below()
		return
	var below: PlaneMesh = PlaneMesh.new()
	below.size = Vector2(900, 760)
	_lattice = ShaderMaterial.new()
	_lattice.shader = preload("res://render/shaders/citadel_lattice.gdshader")
	below.material = _lattice
	var g: MeshInstance3D = MeshInstance3D.new()
	g.mesh = below
	g.position = Vector3(0, -40.0, -140)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)


## The land a home in another dimension lies in, see Surroundings.
func _build_below() -> void:
	_lattice = Surroundings.build(self)


## Collects every flame and window from the parts that stand now.
func _gather_light() -> void:
	_lamps.clear()
	var fires: Array[Dictionary] = []
	for k: CitadelKit in _ground + _kits + ([_lost, _homes, _far] as Array[CitadelKit]):
		if k != null:
			_lamps.append_array(k.lamps)
			fires.append_array(k.fires)
	fires = fires.filter(func(f: Dictionary) -> bool: return not f["kind"] in ["chimney", "forge", "steam"] or not _idle_house(f["at"]))
	for i: int in _lamps.size():
		if _idle_house(_lamps[i]["at"]):
			_lamps[i] = _lamps[i].merged({"strength": float(_lamps[i]["strength"]) * 0.3}, true)
	var all: Array[Dictionary] = _lamps.duplicate()
	air.fill(fires, all, levels)
	# The shader takes 28. The strongest win; a window's glow is still drawn when it lights nothing.
	_lamps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _weight(a) > _weight(b))
	_lamps.resize(mini(_lamps.size(), 28))
	_send_lamps()


var _busy: Dictionary = {}


## Smoke and light show from afar which house is in use: the others have a cold chimney and one small lamp.
func set_busy(now: Dictionary) -> void:
	var keys: Array = now.keys()
	keys.sort()
	if keys == _busy.get("keys", []):
		return
	_busy = {"keys": keys}
	_gather_light()


func _idle_house(at: Vector3) -> bool:
	if _busy.is_empty():
		return false
	for id: String in ["mess", "smithy", "workshop", "infirmary", "altar", "tactics", "quarters"]:
		var p: Vector3 = PADS[id]["at"]
		if absf(p.y - at.y) < 8.0 and Vector2(p.x - at.x, p.z - at.z).length() < 4.6:
			return not (_busy["keys"] as Array).has(id)
	return false


static func _weight(l: Dictionary) -> float:
	return float(l["strength"]) * float(l["reach"]) + (100.0 if l["always"] else 0.0)


func _send_lamps() -> void:
	var where: Array[Vector4] = []
	var color: Array[Vector4] = []
	for l: Dictionary in _lamps:
		var at: Vector3 = l["at"]
		var c: Color = (l["color"] as Color).srgb_to_linear()
		var s: float = _strength(l)
		if s < 0.02:                     # by day most lamps are out, and every vertex would still ask them
			continue
		where.append(Vector4(at.x, at.y, at.z, l["reach"]))
		color.append(Vector4(c.r * s, c.g * s, c.b * s, 0))
	var burning: int = where.size()
	while where.size() < 28:
		where.append(Vector4.ZERO)
		color.append(Vector4.ZERO)
	_standing_lamps = {"lamp_at": where, "lamp_color": color, "lamp_count": burning}
	burning_lamps = _standing_lamps
	for key: String in burning_lamps:
		WorldSkin.tell(key, burning_lamps[key])


## A lamp in somebody's hand: one more among those that stand, where the hand is now. INF: nobody has one.
func carry_lamp(at: Vector3) -> void:
	if _standing_lamps.is_empty() or not at.is_finite() and burning_lamps == _standing_lamps:
		return
	var n: int = int(_standing_lamps["lamp_count"])
	if not at.is_finite() or n >= 28:
		burning_lamps = _standing_lamps
	else:
		var where: Array = (_standing_lamps["lamp_at"] as Array).duplicate()
		var color: Array = (_standing_lamps["lamp_color"] as Array).duplicate()
		where[n] = Vector4(at.x, at.y - 0.25, at.z, 5.5)
		var c: Color = Color("ffb45e").srgb_to_linear() * (1.5 + 0.08 * sin(Time.get_ticks_msec() * 0.011))
		color[n] = Vector4(c.r, c.g, c.b, 0)
		burning_lamps = {"lamp_at": where, "lamp_color": color, "lamp_count": n + 1}
	for key: String in burning_lamps:
		WorldSkin.tell(key, burning_lamps[key])


func _strength(l: Dictionary) -> float:
	return float(l["strength"]) * (lerpf(0.45, 1.3, night) if l["always"] else night * 1.35)


func set_sky(id: String) -> void:
	sky = id if DAY_SKY.has(id) else "pale_gold"
	set_hour(_hour)


## Moves the sun and the sky. hour is 0 to 24. Sunrise is at 5, sunset at 20.
## The weather at an hour counted from day 1. Call it before set_hour(), which wears it.
func show_weather(hours: float) -> void:
	_season = Year.at(int(_laid[1]), hours) * (1.0 if Land.turns() else 0.0) if planned() else Vector3.ZERO
	wear_weather(Weather.at(int(variant.get("scatter", 7)), hours, str(HomeDimension.row(dimension)["look"]["air"]) if planned() else "", _season.z))


## Cold enough for breath to be seen.
func freezing() -> bool:
	return float(_now.get("snowed", 0.0)) > 0.1 or float(_now.get("snow", 0.0)) > 0.1 or _season.z > 0.6


func snowing() -> float:
	return float(_now.get("snow", 0.0))


## How hard it rains, 0 to 1. Nothing when the weather is switched off.
func raining() -> float:
	return float(_now.get("rain", 0.0))


func wear_weather(w: Dictionary) -> void:
	_now = w if Quality.effect("weather") else {"dull": 0.0, "rain": 0.0, "snow": 0.0, "wet": 0.0, "snowed": 0.0, "wind": 1.0}
	dull = _now["dull"]


func set_hour(hour: float) -> void:
	_hour = hour
	if sun == null:
		return
	mood = Daylight.at(hour, dull)
	night = float(mood["night"])
	var bright: float = 1.0 - night
	var gold: float = clampf(night * 4.0, 0.0, 1.0) * bright
	var row: Dictionary = HomeDimension.row(dimension)
	var tint: Array = DAY_SKY[sky] if dimension == "" else (row["skies"][variant["sky"]] as Array).map(func(c: String) -> Color: return aired(Color(c)))
	# Every world has a sky of its own; it colours the mood of the hour and does not replace it
	for part: Array in [["zenith", 0, 0.45], ["horizon", 0, 0.35], ["haze", 0, 0.40], ["sun", 1, 0.35]]:
		mood[part[0]] = (mood[part[0]] as Color).lerp((mood[part[0]] as Color) * (Color(tint[part[1]]) / maxf(0.2, Color(tint[part[1]]).get_luminance())), float(part[2]) * bright)
	sun.rotation_degrees = Vector3(-float(mood["height"]), float(mood["turn"]), 0.0)
	sun.light_color = mood["sun"]
	sun.light_energy = float(mood["power"])
	env.ambient_light_color = mood["above"]
	env.ambient_light_energy = float(mood["sky"])
	env.ambient_light_sky_contribution = 0.35
	env.background_energy_multiplier = 1.0
	_sky.set_shader_parameter("zenith", mood["zenith"])
	_sky.set_shader_parameter("horizon", mood["horizon"])
	_sky.set_shader_parameter("ground", mood["below"])
	_sky.set_shader_parameter("clouds", lerpf(0.45, 1.0, dull))
	env.fog_light_color = mood["haze"]
	env.fog_density = clampf(float(mood["thick"]), 0.0, 1.0)
	env.adjustment_brightness = float(mood["bright"])
	env.adjustment_contrast = float(mood["contrast"])
	env.adjustment_saturation = float(mood["color"])
	var back: Color = mood["haze"]
	sun_tint = Color(0.50, 0.58, 0.92).lerp(Color.WHITE, bright).lerp(Color(1.08, 0.90, 0.78), gold * 0.7)
	if dimension == "":
		# The lattice belongs to the client, not to the weather: it takes a little of the hour and stays blue
		var cell: Color = Color("0a2036").lerp(Color("2a6f92"), bright).lerp(Color("4a5480"), gold * 0.7)
		_lattice.set_shader_parameter("deep", cell.lerp(back, 0.06))
		_lattice.set_shader_parameter("line", Color("43c4e2").lerp(Color("a5f3f7"), bright).lerp(Color("ffd9ae"), gold * 0.55))
		_lattice.set_shader_parameter("haze", cell.lerp(back, 0.55))
		_lattice.set_shader_parameter("power", lerpf(0.8, 0.95, bright))
		_mist.set_shader_parameter("mist", cell.lerp(back, 0.5).lightened(0.15 * bright))
		_mist.set_shader_parameter("amount", 0.26)
	else:
		var under: Dictionary = row["below"]
		# Cloud, snow, grass and ice have no light of their own: at night there is only the moon on them
		var unlit: bool = int(under["mode"]) in [2, 3, 5, 7]
		var dim: float = lerpf(0.34 if unlit else 0.45 if int(under["mode"]) == 1 else 0.9, 1.0, bright)
		var moonlit: Color = Color(0.72, 0.86, 1.3).lerp(Color.WHITE, bright) if unlit else Color.WHITE
		if bool(under.get("near", int(under["mode"]) == 0)):        # no fire underneath, and a black deck on black water cannot be read
			env.ambient_light_energy += 0.45 * night
		for part: String in ["deep", "haze"]:
			_lattice.set_shader_parameter(part, (aired(Color(under[part])) * moonlit * dim).lerp(back, 0.18 if part == "deep" else 0.6))
		_lattice.set_shader_parameter("line", Color(under["line"]) * moonlit * (dim if unlit or int(under["mode"]) == 0 else lerpf(1.0, 0.8, bright)))
		_lattice.set_shader_parameter("night", night)
		_mist.set_shader_parameter("mist", back.lightened(0.12 * bright))
		_mist.set_shader_parameter("amount", 0.20)
	WorldSkin.tell("night", night)
	WorldSkin.tell("floors", Vector3(FLOOR[0], FLOOR[1], FLOOR[2]))
	WorldSkin.tell("wet", float(_now.get("wet", 0.0)))
	WorldSkin.tell("snowed", float(_now.get("snowed", 0.0)))
	WorldSkin.tell("season", _season)
	air.set_season(_season)
	WorldSkin.tell("wind", float(_now.get("wind", 1.0)) if Quality.effect("wind") else 0.0)
	_weather.show_fall(float(_now.get("rain", 0.0)), float(_now.get("snow", 0.0)), (mood["haze"] as Color).lightened(0.25))
	air.set_light(night, sun_tint * lerpf(0.42, 1.0, bright))
	_send_lamps()


## Tells the stone who is standing behind something, and where the camera is.
func open_for(people: Array[Vector3], eye: Vector3) -> void:
	var where: Array[Vector4] = []
	for i: int in 8:
		where.append(Vector4(people[i].x, people[i].y + 0.9, people[i].z, 1) if i < people.size() else Vector4.ZERO)
	var m: ShaderMaterial = CitadelKit.citadel_material()
	m.set_shader_parameter("cut", where)
	m.set_shader_parameter("eye", eye)
	# Haze and shadows keep their distance when the camera backs off to show the whole island
	var away: float = maxf(30.0, eye.y / sin(deg_to_rad(MasterCamera.PITCH)))
	env.fog_depth_begin = away + 45.0
	env.fog_depth_end = away + 170.0
	sun.directional_shadow_max_distance = maxf(90.0, away + 55.0)
