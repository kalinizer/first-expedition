@tool
class_name ThreeTerraceCitadel extends Node3D
## The settlement: three terraces climbing away from the camera, each narrower, lighter and better kept
## than the one below, so the pecking order is visible without a word. This file holds the layout, the
## paths and the light. TerraceBuilder and FacilityBuilder hold the stone.

const LOW: float = 0.0
const MID: float = 3.2
const HIGH: float = 6.8
const HALF: Array[float] = [30.0, 27.0, 23.0]     # half width of each terrace
const HALF_W: float = 30.0
const Z_FRONT: float = 28.0         # the outer wall, with the gate in the middle
const Z_LOW_MID: float = 9.0        # the retaining wall between lower and middle
const Z_MID_HIGH: float = -9.0
const Z_BACK: float = -25.0
const Z_OUT: float = 46.0           # where the outskirts end at a cliff
const OUT_HALF: float = 34.0
const GATE: float = 7.0
const STAIR_LOW_X: float = 0.0      # both stairs are on the middle line, so the way up leads past the Synthesis Pad
const STAIR_HIGH_X: float = 0.0
const STAIR_RUN: float = 5.0
const STAIR_WIDTH: float = 7.6

## Where the camera starts and how far it may go. Main reads these. CitadelView narrows them as the camera backs away.
const HOME_FOCUS: Vector3 = Vector3(0, 0, 6.5)
const HOME_DISTANCE: float = 64.0
const CAMERA_LIMITS: Rect2 = Rect2(-29, -24, 58, 66)
const CAMERA_NEAR: float = 13.0
const CAMERA_FAR: float = 96.0

## Where each station is and how close a dropped hero must land. "dig" moves to the ruin being dug.
static var PADS: Dictionary = {
	"plaza": {"at": Vector3(-14.0, LOW, 22.4), "radius": 4.0},
	"memorial": {"at": Vector3(-9.6, LOW, 11.7), "radius": 3.0},
	"yard": {"at": Vector3(12.0, LOW, 22.4), "radius": 4.6},
	"barracks": {"at": Vector3(23.6, LOW, 21.8), "radius": 5.0},
	"dig": {"at": Vector3(-25.2, LOW, 12.4), "radius": 2.5},
	"mess": {"at": Vector3(-18.6, MID, -3.6), "radius": 4.2},
	"infirmary": {"at": Vector3(-9.2, MID, -4.6), "radius": 2.6},
	"altar": {"at": Vector3(-9.4, MID, 3.9), "radius": 2.5},
	"synthesis": {"at": Vector3(0.0, MID, 2.2), "radius": 3.0},
	"workshop": {"at": Vector3(9.4, MID, -4.4), "radius": 3.2},
	"smithy": {"at": Vector3(18.8, MID, -3.7), "radius": 4.2},
	"promotion": {"at": Vector3(0.0, HIGH, -17.6), "radius": 3.4},
	"quarters": {"at": Vector3(-15.4, HIGH, -18.2), "radius": 4.8},
	"tactics": {"at": Vector3(-6.9, HIGH, -12.6), "radius": 2.6},
	"gifts": {"at": Vector3(6.9, HIGH, -12.8), "radius": 2.6},
	"arena": {"at": Vector3(15.6, HIGH, -16.4), "radius": 4.6},
}

const RUINS: Dictionary = {
	"stasis_crypt": Vector3(-25.2, LOW, 12.4),
	"bloodline_altar": Vector3(10.2, LOW, 12.4),
	"lost_forge": Vector3(-18.6, MID, 5.2),
}

## Buildings with walls on three sides: width and depth before growing, and what to walk around inside {x, z, w, d}.
const HALLS: Dictionary = {
	"mess": [7.0, 5.4, [[-3.2, -2.6, 6.0, 1.0], [-3.15, 0.0, 2.8, 0.75], [0.35, 0.0, 2.8, 0.75], [-3.15, 1.65, 2.8, 0.75], [0.35, 1.65, 2.8, 0.75]]],
	"smithy": [7.0, 5.2, [[0.5, -2.4, 2.5, 1.5], [-0.8, -0.1, 1.0, 0.4], [1.6, 0.7, 1.0, 0.4], [-3.2, 0.5, 1.1, 0.8]]],
	"workshop": [4.4, 4.2, [[-1.8, -0.3, 1.6, 0.8], [0.3, -1.0, 1.5, 0.6], [1.1, 0.2, 0.8, 0.8]]],
	"quarters": [8.4, 6.8, [[-4.0, -3.2, 8.0, 2.1], [-2.3, 0.9, 1.8, 1.0], [2.1, 1.0, 1.1, 1.0]]],
	"barracks": [7.3, 6.6, [[-3.2, -3.1, 6.4, 2.0], [-3.2, 0.5, 6.4, 2.0]]],
}
## Straight things to walk around: x, z, width, depth.
const WALLS: Array[Array] = [
	[8.0, 18.9, 8.6, 0.4], [16.3, 18.9, 0.4, 5.2],                         # the rails of the training yard
	[15.6, 9.6, 13.6, 1.6],                                               # stores and the lean-to
	[-22.6, 14.7, 3.4, 0.4], [-17.6, 14.7, 1.8, 0.4], [-16.0, 10.0, 0.4, 4.8],   # the graveyard fence
	[10.0, 5.3, 3.4, 0.9], [15.3, 5.3, 3.4, 0.9], [20.6, 5.3, 3.4, 0.9],     # market stalls
	[-21.0, -11.9, 9.4, 1.4], [11.0, -10.8, 9.6, 1.0],                       # gardens of the keep
	[-31.6, 31.0, 11.2, 5.8], [-31.6, 39.4, 11.2, 5.0], [-14.0, 40.0, 8.2, 4.6],   # fields
	[-16.0, 30.2, 5.4, 4.0], [-8.6, 30.4, 3.6, 3.4],                       # the farm
	[5.6, 36.4, 9.4, 0.3], [5.6, 44.2, 9.4, 0.3], [5.6, 36.4, 0.3, 8.0], [14.8, 36.4, 0.3, 8.0],     # the paddock
	[21.4, 30.2, 0.8, 2.6], [23.6, 29.6, 8.4, 3.2],                          # archery butts and the cottages
]
## Round things to walk around: x, z, radius.
const ROUND: Array[Array] = [
	[0.0, 21.2, 2.7], [-24.2, 22.8, 1.1], [-28.0, 25.4, 1.5], [-28.2, 19.8, 1.5], [-20.4, 26.0, 1.2], [5.6, 10.9, 1.2],
	[-25.2, 11.8, 2.0], [10.2, 11.9, 2.0], [-18.6, 4.8, 2.0], [0.0, 2.2, 3.1], [-9.4, 3.9, 1.4], [25.0, 1.6, 1.1], [-24.6, 3.2, 1.0],
	[-6.9, -12.6, 1.6], [6.9, -13.4, 1.4], [3.9, -10.6, 0.6], [-3.9, -10.6, 0.6], [23.4, 38.8, 5.4], [18.9, 38.6, 3.9], [28.0, 39.0, 3.9],
]
## Floors that stand above their terrace: x, z, radius, height, and the building that must be there.
const RAISED: Array[Array] = [
	["plaza", 3.9, 0.24], ["plaza", 3.1, 0.45], ["arena", 4.4, 0.21], ["arena", 3.7, 0.26], ["altar", 2.2, 0.28], ["gifts", 2.3, 0.24],
]

## From where to where each part of the map reaches along z, in the order of CitadelKit.Zone.
const ZONE_SPAN: Array[Vector2] = [Vector2(9.0, 28.5), Vector2(-9.0, 14.5), Vector2(-26.0, -4.0), Vector2(27.0, 47.0), Vector2(-120.0, 90.0)]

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
var view: CitadelView
var beasts: CitadelCritters
var night: float = 0.0
var sun_tint: Color = Color.WHITE       # what daylight does to a sprite, for whoever draws people
var levels: Dictionary = {}
static var standing: Dictionary = {}    # the same, for whoever asks how high the ground is
var sky: String = "pale_gold"
var _ground: Array[CitadelKit] = []
var _made: Array[MeshInstance3D] = [null, null, null]
var _kits: Array[CitadelKit] = [null, null, null]
var _ruin_sites: Array[Dictionary] = []
var _relics: MeshInstance3D
var _relic_count: int = 0
var _hour: float = 9.0
var _mist: ShaderMaterial
var _lamps: Array[Dictionary] = []
var _by_zone: Array[Array] = []


func _ready() -> void:
	if get_child_count() == 0:
		air = CitadelAir.new()
		add_child(air)
		view = CitadelView.new()
		add_child(view)
		beasts = CitadelCritters.new()
		add_child(beasts)
		_ground = TerraceBuilder.build(self)
		_build_light()
		show_built({})
	set_hour(_hour)


# ------------------------------------------------------------------ the shape of the place

static func terrace_of(p: Vector3) -> int:
	return 0 if p.z > Z_LOW_MID else 1 if p.z > Z_MID_HIGH else 2


## Ground height anywhere, stairs, platforms and wooden floors included.
static func height_at(x: float, z: float) -> float:
	if absf(x - STAIR_LOW_X) < STAIR_WIDTH / 2.0 and z > Z_LOW_MID and z < Z_LOW_MID + STAIR_RUN:
		return lerpf(MID, LOW, (z - Z_LOW_MID) / STAIR_RUN)
	if absf(x - STAIR_HIGH_X) < STAIR_WIDTH / 2.0 and z > Z_MID_HIGH and z < Z_MID_HIGH + STAIR_RUN:
		return lerpf(HIGH, MID, (z - Z_MID_HIGH) / STAIR_RUN)
	var y: float = [LOW, MID, HIGH][terrace_of(Vector3(x, 0, z))]
	var up: float = 0.0
	for r: Array in RAISED:
		var c: Vector3 = PADS[r[0]]["at"]
		if int(standing.get(r[0], 1)) > 0 and Vector2(x - c.x, z - c.z).length() < float(r[1]):
			up = float(r[2])
	for id: String in HALLS:
		var c: Vector3 = PADS[id]["at"]
		if int(standing.get(id, 1)) > 0 and absf(x - c.x) < float(HALLS[id][0]) * 0.675 and absf(z - c.z) < float(HALLS[id][1]) * 0.675:
			up = 0.10
	return y + up


## Corner points to walk through: gate, stairs, and round the things in the way.
static func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	return CitadelPaths.path(from, to)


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
	standing = levels
	CitadelPlaces.forget()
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
	k.zone = t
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
	PADS["dig"] = {"at": RUINS[aim], "radius": 2.5} if aim != "" else {"at": Vector3(0, -50, 0), "radius": 0.01}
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
	plane.size = Vector2(300, 230)
	_mist = ShaderMaterial.new()
	_mist.shader = preload("res://render/shaders/citadel_mist.gdshader")
	plane.material = _mist
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = plane
	m.position = Vector3(0, -2.6, -20)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	Quality.follow(m, "mist")


## Collects every flame and window from the parts that stand now. Each part of the map has its own material and
## its own list, because the shader takes 28 at a time. The strongest win; a lamp left out still glows.
func _gather_light() -> void:
	_lamps.clear()
	var fires: Array[Dictionary] = []
	_by_zone = []
	for z: int in CitadelKit.ZONES:
		_by_zone.append([])
	for k: CitadelKit in _ground + _kits:
		if k != null:
			_lamps.append_array(k.lamps)
			fires.append_array(k.fires)
	for l: Dictionary in _lamps:
		for z: int in CitadelKit.ZONES:
			var p: Vector3 = l["at"]
			var reach: float = l["reach"]
			if p.z + reach > ZONE_SPAN[z].x and p.z - reach < ZONE_SPAN[z].y and (z != CitadelKit.Zone.FAR or p.y < -2.0) and (z == CitadelKit.Zone.FAR or p.y > -2.0):
				_by_zone[z].append(l)
	for z: int in CitadelKit.ZONES:
		_by_zone[z].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _weight(a) > _weight(b))
		_by_zone[z].resize(mini(_by_zone[z].size(), 28))
	air.fill(fires, _lamps.duplicate(), levels)
	_send_lamps()


static func _weight(l: Dictionary) -> float:
	return float(l["strength"]) * float(l["reach"]) + (100.0 if l["always"] else 0.0)


func _send_lamps() -> void:
	for z: int in _by_zone.size():
		var where: Array[Vector4] = []
		var color: Array[Vector4] = []
		for l: Dictionary in _by_zone[z]:
			var at: Vector3 = l["at"]
			var c: Color = (l["color"] as Color).srgb_to_linear()
			var s: float = _strength(l)
			if s < 0.02:                 # by day most lamps are out, and every vertex would still ask them
				continue
			where.append(Vector4(at.x, at.y, at.z, l["reach"]))
			color.append(Vector4(c.r * s, c.g * s, c.b * s, 0))
		var burning: int = where.size()
		where.resize(28)
		color.resize(28)
		var m: ShaderMaterial = CitadelKit.citadel_material(z)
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
	_mist.set_shader_parameter("mist", back.lightened(0.22 * bright + 0.05))
	_mist.set_shader_parameter("amount", lerpf(0.55, 0.62, bright) + gold * 0.22)
	for z: int in CitadelKit.ZONES:
		CitadelKit.citadel_material(z).set_shader_parameter("night", night)
	beasts.set_light(night, sun_tint * lerpf(0.42, 1.0, bright), self)
	air.set_light(night, sun_tint * lerpf(0.42, 1.0, bright))
	_send_lamps()


## Tells the stone who is standing behind something, and where the camera is.
func open_for(people: Array[Vector3], eye: Vector3) -> void:
	var where: Array[Vector4] = []
	for i: int in 8:
		where.append(Vector4(people[i].x, people[i].y + 1.7, people[i].z, 1) if i < people.size() else Vector4.ZERO)
	for z: int in 4:
		var m: ShaderMaterial = CitadelKit.citadel_material(z)
		m.set_shader_parameter("cut", where)
		m.set_shader_parameter("eye", eye)
