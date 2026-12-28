@tool
class_name ThreeTerraceCitadel extends Node3D
## The settlement: a floating island of three round wards climbing away from the camera, each lighter and better
## kept than the one below, so the pecking order is visible without a word. This file holds the layout, the paths
## and the light. IslandBuilder has the outline and the rock, TerraceBuilder and FacilityBuilder what stands on it.

const LOW: float = 0.0
const MID: float = 2.2
const HIGH: float = 4.6
const HALF: Array[float] = [17.6, 18.6, 15.2]     # half width of each retaining wall
const Z_LOW_MID: float = 5.0        # the retaining wall between lower and middle
const Z_MID_HIGH: float = -5.0
const STAIR_LOW_X: float = 0.0      # both stairs are on the middle line, so the way up leads past the Synthesis Pad
const STAIR_HIGH_X: float = 0.0
const STAIR_RUN: float = 3.2
const STAIR_WIDTH: float = 4.2

## Where the camera starts and how far it may go. Main reads these.
const HOME_FOCUS: Vector3 = Vector3(0, 0, 1.3)
const HOME_DISTANCE: float = 50.0
const CAMERA_LIMITS: Rect2 = Rect2(-16, -16, 32, 34)
const CAMERA_NEAR: float = 13.0
const CAMERA_FAR: float = 88.0
## Past this distance people are too small to touch, so a tap picks a ward instead. Main reads these too.
const OVERVIEW_FROM: float = 60.0
const WARD_VIEW: Array[Vector3] = [Vector3(0, LOW, 11.5), Vector3(0, MID, 0.2), Vector3(0, HIGH, -9.0)]
const WARD_DISTANCE: float = 30.0

## Where each station is and how close a dropped hero must land. "dig" moves to the ruin being dug.
static var PADS: Dictionary = {
	"plaza": {"at": Vector3(-12.4, LOW, 10.8), "radius": 2.9},
	"memorial": {"at": Vector3(-7.0, LOW, 6.6), "radius": 1.9},
	"yard": {"at": Vector3(5.0, LOW, 11.6), "radius": 3.1},
	"barracks": {"at": Vector3(14.0, LOW, 10.8), "radius": 3.6},
	"dig": {"at": Vector3(-14.6, LOW, 6.6), "radius": 1.8},
	"mess": {"at": Vector3(-12.4, MID, -1.0), "radius": 3.0},
	"infirmary": {"at": Vector3(-6.2, MID, -2.6), "radius": 1.8},
	"altar": {"at": Vector3(-6.2, MID, 2.5), "radius": 1.8},
	"synthesis": {"at": Vector3(0.0, MID, 1.7), "radius": 2.2},
	"workshop": {"at": Vector3(6.0, MID, -1.4), "radius": 2.3},
	"smithy": {"at": Vector3(12.4, MID, -1.0), "radius": 3.1},
	"promotion": {"at": Vector3(0.0, HIGH, -9.6), "radius": 2.4},
	"quarters": {"at": Vector3(-10.4, HIGH, -10.2), "radius": 3.3},
	"tactics": {"at": Vector3(-4.7, HIGH, -7.3), "radius": 1.8},
	"gifts": {"at": Vector3(4.9, HIGH, -7.5), "radius": 1.9},
	"arena": {"at": Vector3(10.6, HIGH, -9.8), "radius": 3.2},
}

const RUINS: Dictionary = {
	"stasis_crypt": Vector3(-14.6, LOW, 6.6),
	"bloodline_altar": Vector3(6.0, LOW, 6.7),
	"lost_forge": Vector3(-12.4, MID, 3.6),
}

## Buildings people enter by the door: the floor inside, and the points to pass on the way in.
const ROOMS: Array[Dictionary] = [
	{"rect": Rect2(10.5, 7.4, 7.2, 6.8), "door": [Vector3(9.4, LOW, 8.7), Vector3(9.4, LOW, 13.2)]},
	{"rect": Rect2(1.6, 9.0, 6.8, 5.2), "door": [Vector3(0.6, LOW, 11.6)]},
	{"rect": Rect2(-16.0, -3.9, 7.2, 5.6), "door": [Vector3(-12.0, MID, 2.1)]},
	{"rect": Rect2(8.8, -3.8, 7.2, 5.4), "door": [Vector3(12.2, MID, 2.2)]},
	{"rect": Rect2(3.6, -3.6, 4.8, 4.4), "door": [Vector3(6.0, MID, 1.8)]},
	{"rect": Rect2(-14.7, -13.7, 8.6, 7.2), "door": [Vector3(-9.6, HIGH, -6.0)]},
]

## Things to walk around: middle and radius.
const ROUND: Array[Dictionary] = [
	{"at": Vector3(0.0, MID, 1.7), "r": 2.5}, {"at": Vector3(-6.2, MID, 2.5), "r": 1.7}, {"at": Vector3(-5.6, LOW, 12.0), "r": 1.0},
	{"at": Vector3(-4.7, HIGH, -7.3), "r": 1.5}, {"at": Vector3(4.9, HIGH, -7.5), "r": 1.3},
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
var sky: String = "pale_gold"
var _ground: Array[CitadelKit] = []
var _made: Array[MeshInstance3D] = [null, null, null]
var _kits: Array[CitadelKit] = [null, null, null]
var _ruin_sites: Array[Dictionary] = []
var _relics: MeshInstance3D
var _relic_count: int = 0
var _hour: float = 9.0
var _mist: ShaderMaterial
var _lattice: ShaderMaterial
var _lost: CitadelKit
var _lost_node: MeshInstance3D
var _lost_count: int = 0
var _lamps: Array[Dictionary] = []


func _ready() -> void:
	if get_child_count() == 0:
		air = CitadelAir.new()
		add_child(air)
		_ground = TerraceBuilder.build(self)
		_build_light()
		show_built({})
	set_hour(_hour)


# ------------------------------------------------------------------ the shape of the place

static func terrace_of(p: Vector3) -> int:
	return 0 if p.z > Z_LOW_MID else 1 if p.z > Z_MID_HIGH else 2


## Ground height anywhere, stairs included.
static func height_at(x: float, z: float) -> float:
	if absf(x - STAIR_LOW_X) < STAIR_WIDTH / 2.0 and z > Z_LOW_MID and z < Z_LOW_MID + STAIR_RUN:
		return lerpf(MID, LOW, (z - Z_LOW_MID) / STAIR_RUN)
	if absf(x - STAIR_HIGH_X) < STAIR_WIDTH / 2.0 and z > Z_MID_HIGH and z < Z_MID_HIGH + STAIR_RUN:
		return lerpf(HIGH, MID, (z - Z_MID_HIGH) / STAIR_RUN)
	return [LOW, MID, HIGH][terrace_of(Vector3(x, 0, z))]


static func _room_of(p: Vector3) -> int:
	for i: int in ROOMS.size():
		if (ROOMS[i]["rect"] as Rect2).has_point(Vector2(p.x, p.z)):
			return i
	return -1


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
	var gates: Array = [
		[Vector3(STAIR_LOW_X, LOW, Z_LOW_MID + STAIR_RUN + 0.4), Vector3(STAIR_LOW_X, MID, Z_LOW_MID - 0.35)],
		[Vector3(STAIR_HIGH_X, MID, Z_MID_HIGH + STAIR_RUN + 0.4), Vector3(STAIR_HIGH_X, HIGH, Z_MID_HIGH - 0.4)],
	]
	var lane: float = clampf((from.x + to.x) * 0.06, -1.3, 1.3)      # not everybody in the same rut
	var at: int = terrace_of(from)
	var goal: int = terrace_of(to)
	while at < goal:
		stops.append_array([gates[at][0] + Vector3(lane, 0, 0), gates[at][1] + Vector3(lane, 0, 0)])
		at += 1
	while at > goal:
		at -= 1
		stops.append_array([gates[at][1] + Vector3(lane, 0, 0), gates[at][0] + Vector3(lane, 0, 0)])
	stops.append_array(enter)
	stops.append(to)
	var out: Array[Vector3] = []
	var p: Vector3 = from
	for s: Vector3 in stops:
		if terrace_of(p) == terrace_of(s):
			for q: Vector3 in _round_walls(p, s):
				out.append_array(_round_things(p, q))
				out.append(q)
				p = q
			out.append_array(_round_things(p, s))
		out.append(s)
		p = s
	return out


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
				var way: Array[Vector2] = [c[i]] if step == 0 else [c[i], c[(i + step) % 4]]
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
		return [Vector3(q.x, s.y, q.y)]
	return []


# ------------------------------------------------------------------ what stands

## levels: facility id -> level. 0 is a staked-out foundation. Rebuilds only the terraces that changed.
func show_built(now: Dictionary) -> void:
	for t: int in 3:
		var changed: bool = _made[t] == null
		for id: String in FacilityBuilder.ON_TERRACE[t]:
			changed = changed or int(now.get(id, FacilityBuilder.DEFAULT[id])) != int(levels.get(id, FacilityBuilder.DEFAULT[id]))
		if changed:
			_raise(t, now)
	levels = now.duplicate()
	_gather_light()


func _raise(t: int, now: Dictionary) -> void:
	if _made[t] != null:
		_made[t].queue_free()
	var k: CitadelKit = CitadelKit.new()
	for id: String in FacilityBuilder.ON_TERRACE[t]:
		FacilityBuilder.build(k, id, int(now.get(id, FacilityBuilder.DEFAULT[id])))
	for id: String in RUINS:
		if terrace_of(RUINS[id]) == t:
			FacilityBuilder.ruin(k, id, _site(id))
	_kits[t] = k
	_made[t] = k.node()
	add_child(_made[t])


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


## One lantern on the rim for everybody who died, in the order they went, from the middle outward. They are never
## taken away. The rim is the first thing the camera sees, and the only thing down here that grows by itself.
func show_lost(count: int) -> void:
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


const LANTERNS: int = 48

static func lantern_at(i: int) -> Vector3:
	var row: int = i / 24                       # a second row behind the first when the first is full
	var n: int = i % 24
	var side: float = 1.0 if n % 2 == 0 else -1.0
	var t: float = 0.5 - side * (0.030 + (n / 2) * 0.026 + (0.030 if side < 0.0 else 0.0))     # wider on the gutter's side
	var at: Vector2 = IslandBuilder.rim_at(0, t, 0.945 - row * 0.045)
	return Vector3(at.x, LOW + 0.03, at.y)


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
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.7
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.04
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	we.set_meta("glows", false)          # the halos do it here
	Quality.follow(we, "sky")
	Quality.apply()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(150, 120)
	_mist = ShaderMaterial.new()
	_mist.shader = preload("res://render/shaders/citadel_mist.gdshader")
	plane.material = _mist
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = plane
	m.position = Vector3(0, -9.0, -14)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	Quality.follow(m, "mist")
	var below: PlaneMesh = PlaneMesh.new()
	below.size = Vector2(460, 380)
	_lattice = ShaderMaterial.new()
	_lattice.shader = preload("res://render/shaders/citadel_lattice.gdshader")
	below.material = _lattice
	var g: MeshInstance3D = MeshInstance3D.new()
	g.mesh = below
	g.position = Vector3(0, -34.0, -70)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)


## Collects every flame and window from the parts that stand now.
func _gather_light() -> void:
	_lamps.clear()
	var fires: Array[Dictionary] = []
	for k: CitadelKit in _ground + _kits + ([_lost] as Array[CitadelKit]):
		if k != null:
			_lamps.append_array(k.lamps)
			fires.append_array(k.fires)
	var all: Array[Dictionary] = _lamps.duplicate()
	air.fill(fires, all, levels)
	# The shader takes 28. The strongest win; a window's glow is still drawn when it lights nothing.
	_lamps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _weight(a) > _weight(b))
	_lamps.resize(mini(_lamps.size(), 28))
	_send_lamps()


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
	var m: ShaderMaterial = CitadelKit.citadel_material()
	m.set_shader_parameter("lamp_at", where)
	m.set_shader_parameter("lamp_color", color)
	m.set_shader_parameter("lamp_count", burning)


func _strength(l: Dictionary) -> float:
	return float(l["strength"]) * (lerpf(0.45, 1.3, night) if l["always"] else night * 1.35)


## Lamplight at a point, for the people standing in it.
func lamplight(p: Vector3) -> Color:
	var out: Color = Color(0, 0, 0)
	for l: Dictionary in _lamps:
		var d: float = (l["at"] as Vector3).distance_squared_to(p) / (float(l["reach"]) * float(l["reach"]))
		if d < 1.0:
			out += (l["color"] as Color) * (_strength(l) * (1.0 - d) * (1.0 - d))
	return out


func set_sky(id: String) -> void:
	sky = id if DAY_SKY.has(id) else "pale_gold"
	set_hour(_hour)


## Moves the sun and the sky. hour is 0 to 24. Sunrise is at 5, sunset at 20.
func set_hour(hour: float) -> void:
	_hour = hour
	if sun == null:
		return
	var up: float = (hour - 5.0) / 15.0
	var day: float = clampf(sin(up * PI), 0.0, 1.0) if up > 0.0 and up < 1.0 else 0.0
	var bright: float = smoothstep(0.02, 0.45, day)
	var gold: float = smoothstep(0.0, 0.10, day) * (1.0 - smoothstep(0.36, 0.80, day))      # the low sun
	night = 1.0 - smoothstep(0.02, 0.38, day)
	var tint: Array = DAY_SKY[sky]
	var moon: Color = Color("8aa6e8")
	if day > 0.0:
		sun.rotation_degrees = Vector3(-lerpf(22.0, 56.0, smoothstep(0.0, 0.8, day)), lerpf(lerpf(-84.0, -52.0, clampf(up * 2.0, 0.0, 1.0)), lerpf(52.0, 84.0, clampf(up * 2.0 - 1.0, 0.0, 1.0)), smoothstep(0.40, 0.60, up)), 0.0)
	else:
		sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.light_color = moon.lerp(Color(tint[3]), smoothstep(0.0, 0.12, day)).lerp(Color(tint[1]), 1.0 - clampf(gold + night, 0.0, 1.0))
	sun.light_energy = lerpf(0.40, 1.46, smoothstep(0.0, 0.40, day))
	env.ambient_light_color = Color("48589a").lerp(Color("8496dc"), bright).lerp(Color("8078c8"), gold * 0.7)
	env.ambient_light_energy = lerpf(0.42, 0.48, bright)
	var back: Color = Color(tint[4]).lerp(Color(tint[2]), smoothstep(0.0, 0.16, day)).lerp(Color(tint[0]), smoothstep(0.38, 0.80, day))
	env.background_color = back
	env.fog_light_color = back
	sun_tint = Color(0.50, 0.58, 0.92).lerp(Color.WHITE, bright).lerp(Color(1.08, 0.90, 0.78), gold * 0.7)
	# The lattice belongs to the client, not to the weather: it takes a little of the hour and stays blue
	var cell: Color = Color("0a2036").lerp(Color("2a6f92"), bright).lerp(Color("4a5480"), gold * 0.7)
	_lattice.set_shader_parameter("deep", cell.lerp(back, 0.06))
	_lattice.set_shader_parameter("line", Color("43c4e2").lerp(Color("a5f3f7"), bright).lerp(Color("ffd9ae"), gold * 0.55))
	_lattice.set_shader_parameter("haze", cell.lerp(back, 0.55))
	_lattice.set_shader_parameter("power", lerpf(0.8, 0.95, bright))
	_mist.set_shader_parameter("mist", cell.lerp(back, 0.5).lightened(0.15 * bright))
	_mist.set_shader_parameter("amount", 0.26)
	CitadelKit.citadel_material().set_shader_parameter("night", night)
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
	env.fog_depth_begin = away + 24.0
	env.fog_depth_end = away + 100.0
	sun.directional_shadow_max_distance = maxf(90.0, away + 34.0)
