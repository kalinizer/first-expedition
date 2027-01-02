class_name ArenaSet extends RefCounted
## Builds the place a fight happens in: ground with banks and ditches, props, trees, torchlight and mist.
## What a floor looks like comes from data/arena_looks.json; each look names one of the _dress_ functions
## at the bottom. The field itself is always flat and clear, and anything taller than a boot stays outside
## its lines, so nobody is hidden and nothing looks solid that you can walk through.

const MARGIN: Vector4 = Vector4(25.0, 18.0, 25.0, 14.0)    # west, north, east, south, in metres beyond the field
const CELL: float = 0.5
const LIGHT_STEP: float = 0.5
const HEARTH: float = 0.95                  # snow throws back more light than earth does
const DOODAD: Dictionary = {"grass_a": 0, "grass_b": 1, "grass_c": 2, "dry_a": 3, "dry_b": 4, "flower_white": 5, "flower_red": 6, "reeds": 7,
	"fern": 8, "stones": 9, "skull": 10, "ribs": 11, "arrows": 12, "sword": 13, "shield": 14, "mushrooms": 15, "crow_up": 16, "crow_down": 17,
	"crow_stand": 18, "helmet": 19, "candles": 20, "twigs": 21, "stones_b": 22, "arrows_b": 23}

var look_name: String
var look: Dictionary
const PLAIN: Dictionary = {"grass": Color("6f7a45"), "soil": Color("7d6548"), "rock": Color("7c7871"), "leaf": Color("5f7340")}      # for accounts from before floors had a world
var world: Dictionary = {}                  # what the account's own world makes of this floor, see TowerWorld. {} in old accounts
var light: Dictionary
var env: Environment
var water: MeshInstance3D = null          # the sheet of it, where there is any: on some floors it climbs, see TwistView
var fires: Array[Dictionary] = []           # {at, size, kind: "torch" | "camp" | "brazier"}: the view animates the flames
var crows: Array[Vector3] = []              # where crows sit until something loud happens
var shadow_lean: Vector2                    # where the top of a one metre tall thing falls
var smoke_from: Array[Vector3] = []
var scape: Scape = null                     # the lie of the land on a floor to explore
var unseen: Unseen = null

var _small: MultiMesh
var _first_crow: int = 0

var _k: ArenaKit = ArenaKit.new()
var _whole: ArenaKit
var _corners: Dictionary = {}               # corner of the land -> what is built there
var _woods: Dictionary = {}                 # and what grows there
var _rng: DeterministicStream
var _bp: FloorBlueprint
var _w: float
var _d: float
var _area: Rect2
var _ditches: Array[Dictionary] = []        # {a, b, wide, deep}
var _mounds: Array[Dictionary] = []         # {at, radius, high}
var _worn: Array[Dictionary] = []           # {at, radius, kind: "path" | "wet" | "grass" | "earth", amount}
var _spots: Array[Vector2] = []             # kept free of doodads
var _doodads: Array[Dictionary] = []        # {name, at, scale, bend, tint}
var _coarse: FastNoiseLite = FastNoiseLite.new()
var _fine: FastNoiseLite = FastNoiseLite.new()
var _materials: Array[ShaderMaterial] = []  # ground, everything built, small drawn things
var _light_map: ImageTexture
var _lamp_color: PackedVector4Array = []     # of the props and ground; the hearths come first
var _mist_look: ShaderMaterial


static func build(host: Node3D, bp: FloorBlueprint, hour: float, from: Dictionary = {}) -> ArenaSet:
	var s: ArenaSet = ArenaSet.new()
	s._bp = bp
	s.world = from
	s._w = bp.size.x
	s._d = bp.size.y
	s._area = Rect2(-MARGIN.x, -MARGIN.y, s._w + MARGIN.x + MARGIN.z, s._d + MARGIN.y + MARGIN.w)
	s._rng = DeterministicStream.new(bp.floor_number * 77 + bp.walls.size() + int(from.get("scatter", 0)))
	if not bp.place.is_empty():              # no two places are littered the same
		s._rng = DeterministicStream.new(bp.floor_number * 77 + str(bp.place["name"]).hash() % 99991)
	s._coarse.seed = bp.floor_number * 13 + int(from.get("scatter", 0)) % 9973
	s._coarse.frequency = 0.17
	s._fine.seed = bp.floor_number * 31
	s._fine.frequency = 0.62
	s.look_name = ArenaLooks.name_for(bp)
	s.look = ArenaLooks.look_for(bp)
	if bp.land != null:
		s.look["builder"] = "country"        # its tiles and its light, on another plan
		s.scape = Scape.new(s)
		s.unseen = Unseen.new(bp.land, s._area)
	s.light = ArenaLooks.light_at(s.look, 1.0 if bool(from.get("night", false)) else hour, from)
	s.light = FloorWeather.light(s.light, bp.weather)
	s.light = FloorWeather.land(s.light, str(bp.trodden.get("land", "")))
	s.call("_dress_" + str(s.look["builder"]))
	s._left_from_before(str(bp.lore.get("props", "")))
	s._beyond()
	s._mud()
	s._arrival()
	for p: Vector2 in bp.trace:              # clear ground round the thing no goal mentions
		s._wear(p, 2.4, "earth", 1.35)
	s._light_map = s._bake_lights()
	host.add_child(s._ground())
	host.add_child(s._props())
	for corner: Vector2i in s._corners:
		var node: MeshInstance3D = (s._corners[corner] as ArenaKit).node()
		if node.mesh != null and node.mesh.get_surface_count() > 0:
			node.material_override = s.prop_material()
			host.add_child(node)
	for corner: Vector2i in s._woods:
		var grown: Array[Node] = []
		grown.append_array((s._woods[corner] as Planter).nodes())
		var rest: MeshInstance3D = (s._woods[corner] as Planter).node()
		if rest.mesh != null and rest.mesh.get_surface_count() > 0:
			grown.append(rest)
		else:
			rest.free()
		for g: GeometryInstance3D in grown:
			g.material_override = s.prop_material()
			host.add_child(g)
	host.add_child(s._small_things())
	s._sow(host)
	host.add_child(s._mist())
	if bp.water > 0.0 or s.scape != null and bp.land.solid.has(Country.WATER):
		s.water = s._water()
		host.add_child(s.water)
	if not from.is_empty():
		host.add_child(TowerScenery.air(s))
	if bp.weather in ["rain", "fog"]:
		host.add_child(FloorWeather.sheet(s._w, s._d, bp.weather, s.light))
	if bp.weather == "rain":
		host.add_child(FloorWeather.rain(s._w, s._d))
	s._lights(host)
	return s


## 0.8 to 1.2 or so, from the view: every fire breathes together, which costs one uniform.
func set_flicker(v: float) -> void:
	for m: ShaderMaterial in _materials:
		m.set_shader_parameter("flicker", v)


## A hearth that burns, 1, or has gone out, 0. Its light on the ground goes with it.
func set_hearth(i: int, burns: float) -> void:
	var c: Color = Color("ff9140").srgb_to_linear() * HEARTH * burns
	var now: Vector4 = Vector4(c.r, c.g, c.b, 0.0)
	if i >= _lamp_color.size() or _lamp_color[i].is_equal_approx(now):
		return
	_lamp_color[i] = now
	for m: ShaderMaterial in _materials.slice(0, 2):
		m.set_shader_parameter("lamp_color", _lamp_color)


## 0 to 1: how much of the place a gust of snow has taken away.
func set_gust(v: float) -> void:
	_mist_look.set_shader_parameter("density", float(light["mist"]) * (1.6 + 1.6 * v))
	env.fog_light_color = (light["haze"] as Color).lerp(Color("cfdbe6"), v * 0.5)
	env.fog_depth_curve = lerpf(1.4, 0.8, v)
	env.adjustment_saturation = float(light["saturation"]) * lerpf(1.08, 0.92, v)


func mirror(who: Array, focus: Vector3) -> void:
	GroundMesh.mirror(_materials[0], who, focus)


## Where the fight is. The ground beyond it falls into shade, so the eye stays with the people.
func set_focus(at: Vector3, distance: float) -> void:
	_materials[0].set_shader_parameter("focus", Vector3(at.x, at.z, distance * 0.36))


## A material for things added during the fight, so barricades and crates share the light of the place.
func prop_material() -> ShaderMaterial:
	return _materials[1]


func _t(what: String) -> String:
	return look["tiles"][what]


# ------------------------------------------------------------------ the lie of the land

static func _climb(beyond: float, rule: Array) -> float:
	var t: float = clampf((beyond - float(rule[0])) / float(rule[3]), 0.0, 1.0) * float(rule[2])
	var step: float = floorf(t)
	return (step + smoothstep(0.30, 0.78, t - step)) / float(rule[2]) * float(rule[1])


func height(p: Vector2) -> float:
	if scape != null:
		return scape.height(p) + (_relief(p) if _outside(p) > 0.0 else 0.0)
	return _relief(p)


func _relief(p: Vector2) -> float:
	if p.x > -0.3 and p.x < _w + 0.3 and p.y > -0.3 and p.y < _d + 0.3:
		return 0.0
	var r: Dictionary = look["relief"]
	var sway: float = _coarse.get_noise_2d(p.x, p.y) * 0.9
	var up: float = maxf(_climb(-p.y + sway, r["north"]), maxf(_climb(-p.x + sway, r["west"]), _climb(p.x - _w + sway, r["east"])))
	if str(look["builder"]) == "road":            # the road goes on through the banks at both ends
		up *= smoothstep(1.6, 3.6, absf(p.y - _road(p.x))) if _outside(Vector2(_w * 0.5, p.y)) < 2.0 else 1.0
	var h: float = up + _climb(p.y - _d + sway * 0.5, r["south"])
	if up > 0.4:
		h += _coarse.get_noise_2d(p.x * 1.7 + 90.0, p.y * 1.7) * 0.5
	for m: Dictionary in _mounds:
		h += float(m["high"]) * (1.0 - smoothstep(0.35, 1.0, p.distance_to(m["at"]) / float(m["radius"])))
	for d: Dictionary in _ditches:
		var away: float = Geometry2D.get_closest_point_to_segment(p, d["a"], d["b"]).distance_to(p)
		h -= float(d["deep"]) * (1.0 - smoothstep(float(d["wide"]) * 0.35, float(d["wide"]) * 0.75, away))
	return h


func _on(p: Vector2, lift: float = 0.0) -> Vector3:
	return Vector3(p.x, height(p) + lift, p.y)


func _outside(p: Vector2) -> float:
	return maxf(maxf(-p.x, p.x - _w), maxf(-p.y, p.y - _d))


## r path, g grass, b wet; 0.5 is the border and the shader frays it.
func _cover(p: Vector2) -> Vector3:
	var n: float = _coarse.get_noise_2d(p.x, p.y)
	var f: float = _fine.get_noise_2d(p.x, p.y)
	var c: Vector3 = Vector3(0.0, 0.0, 0.0)
	match str(look["builder"]):
		"road":
			var bend: float = absf(p.y - _road(p.x))
			c.x = 1.0 - bend / 2.1 + f * 0.16
			c.y = (bend - 2.6) / 2.6 + n * 0.75 + f * 0.25
		"palisade":
			var x: float = _bp.walls[0]["x"] if not _bp.walls.is_empty() else _w * 0.5
			if p.x < x - 0.4:
				var road: float = absf(p.y - _d * 0.5 - sin(p.x * 0.35) * 0.8)
				c.x = 1.0 - road / 2.0 + f * 0.2
				c.y = (road - 1.6) / 2.0 + n * 0.8 + f * 0.25
			else:
				c.x = 0.30 + n * 0.5
				c.y = (_outside(p) - 0.8) / 1.6 + n * 0.8
		"pit", "warlord_hall":
			c.x = 0.35 + n * 0.55 if look["builder"] == "pit" else 0.0
			c.y = (_outside(p) - 2.2) / 2.0 + n * 0.7
		"drowned":                       # paving, and slime where it is deepest
			c.x = 0.62 + n * 0.4
			c.z = 0.30 + n * 0.5
			for d: Vector3 in _bp.dry:
				if p.distance_to(Vector2(d.x, d.y)) < d.z:
					c.z = 0.0
		"nest":
			c.x = 0.45 + n * 0.8 + f * 0.2
			c.y = (_outside(p) - 1.0) / 2.0 + n * 0.6
		"white":                         # a road that has been trodden a little, and tufts where the wind keeps it bare
			c.x = 0.9 - absf(p.y - _road(p.x)) / 2.4 + f * 0.3
			c.y = n * 1.5 - 0.35
		"bastion":
			c.x = 0.72 + n * 0.5
		"country":
			c = scape.cover(p, n, f)
		"trench":
			c.y = n * 0.9 + 0.22 + clampf(_outside(p), 0.0, 1.0) * 0.4
		"canyon":
			c.x = 1.0 - absf(p.y - _d * 0.5) / 3.6 + n * 0.5
			c.y = n * 1.1 - 0.05 + clampf(_outside(p) - 1.0, 0.0, 1.0) * 0.35
		_:
			c.x = 0.42 - absf(p.y - _d * 0.5) / 9.0 + n * 0.5
			c.y = 0.18 + n * 0.95 + clampf(_outside(p), 0.0, 1.6) * 0.35
	for w: Dictionary in _worn:
		var k: float = (1.0 - p.distance_to(w["at"]) / float(w["radius"])) * float(w["amount"]) + f * 0.10
		if k <= 0.0:
			continue
		match str(w["kind"]):
			"wet":
				c.z = maxf(c.z, k)
				c.y -= k * 2.2
			"path":
				c.x = maxf(c.x, k * 1.4)
				c.y -= k * 3.0
			"earth":
				c.x -= k * 3.0
				c.y -= k * 3.0
			"grass":
				c.y = maxf(c.y, k * 1.5)
	return c


func _road(x: float) -> float:
	return _d * 0.5 + sin(x * 0.30) * 1.1


func _wear(at: Vector2, radius: float, kind: String, amount: float = 1.0) -> void:
	_worn.append({"at": at, "radius": radius, "kind": kind, "amount": amount})


## The same for open country, which is six times as large: every height once, and the slopes from the ones beside it.
func _survey(xs: PackedFloat32Array, zs: PackedFloat32Array, points: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> void:
	var nx: int = xs.size()
	var nz: int = zs.size()
	var high: PackedFloat32Array = []
	high.resize(nx * nz)
	for z: int in nz:
		for x: int in nx:
			high[z * nx + x] = height(Vector2(xs[x], zs[z]))
	for z: int in nz:
		var north: int = maxi(z - 1, 0)
		var south: int = mini(z + 1, nz - 1)
		for x: int in nx:
			var west: int = maxi(x - 1, 0)
			var east: int = mini(x + 1, nx - 1)
			var p: Vector2 = Vector2(xs[x], zs[z])
			var h: float = high[z * nx + x]
			var bank: float = maxf(0.0, maxf(high[maxi(z - 2, 0) * nx + x], maxf(high[z * nx + mini(x + 2, nx - 1)], high[z * nx + maxi(x - 2, 0)])) - h)
			var shade: float = 1.0 + 0.1 * _coarse.get_noise_2d(p.x * 0.8 + 50.0, p.y * 0.8) - minf(bank * 0.18, 0.28) - clampf(-h * 0.20, 0.0, 0.32)
			var c: Vector3 = _cover(p) if _outside(p) < 12.0 else Vector3.ZERO
			if _outside(p) < 0.0:            # a slope is seen by its bare, darker side
				var l: Country = scape.land
				var steep: float = Vector2(l.rise(p + Vector2(0.5, 0)) - l.rise(p - Vector2(0.5, 0)), l.rise(p + Vector2(0, 0.5)) - l.rise(p - Vector2(0, 0.5))).length()
				shade += 0.12 * minf(l.rise(p), 1.0) - 0.12 - 0.42 * smoothstep(0.12, 1.0, steep)
				if l.trod[mini(floori(p.y / Country.CELL), l.deep - 1) * l.wide + mini(floori(p.x / Country.CELL), l.wide - 1)] == 0 and l.at(p) != Country.WATER:
					c.y -= 1.6 * smoothstep(0.2, 0.7, steep)
			points.append(Vector3(p.x, h, p.y))
			normals.append(Vector3((high[z * nx + west] - high[z * nx + east]) / (xs[east] - xs[west]), 1.0, (high[north * nx + x] - high[south * nx + x]) / (zs[south] - zs[north])).normalized())
			colors.append(Color(clampf(c.x, 0.0, 1.0), clampf(c.y, 0.0, 1.0), clampf(c.z, 0.0, 1.0), clampf(shade, 0.0, 1.0)))


func _ground() -> MeshInstance3D:
	# Fine near the field, coarse where it is only background
	var xs: PackedFloat32Array = _rows(_area.position.x, _area.end.x, -9.0, _w + 9.0)
	var zs: PackedFloat32Array = _rows(_area.position.y, _area.end.y, -7.0, _d + 5.0)
	var nx: int = xs.size()
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colors: PackedColorArray = []
	var index: PackedInt32Array = []
	if scape != null:
		_survey(xs, zs, points, normals, colors)
	for z: float in (zs if scape == null else PackedFloat32Array()):
		for x: float in xs:
			var p: Vector2 = Vector2(x, z)
			var c: Vector3 = _cover(p)
			var h: float = height(p)
			var north: float = height(p + Vector2(0, -0.3))
			var south: float = height(p + Vector2(0, 0.3))
			var west: float = height(p + Vector2(-0.3, 0))
			var east: float = height(p + Vector2(0.3, 0))
			# Dark in the ditches and at the foot of a bank, and darker the farther from the fight
			var bank: float = maxf(0.0, maxf(height(p + Vector2(0, -1.1)), maxf(height(p + Vector2(1.1, 0)), height(p + Vector2(-1.1, 0)))) - h)
			var shade: float = 1.0 + 0.1 * _coarse.get_noise_2d(p.x * 0.8 + 50.0, p.y * 0.8) - minf(bank * 0.18, 0.28) - clampf(-h * 0.20, 0.0, 0.32)
			points.append(Vector3(x, h, z))
			normals.append(Vector3(west - east, 0.6, north - south).normalized())
			colors.append(Color(clampf(c.x, 0.0, 1.0), clampf(c.y, 0.0, 1.0), clampf(c.z, 0.0, 1.0), clampf(shade, 0.0, 1.0)))
	for z: int in zs.size() - 1:
		for x: int in nx - 1:
			var i: int = z * nx + x
			index.append_array(PackedInt32Array([i, i + 1, i + nx, i + 1, i + nx + 1, i + nx]))
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_COLOR] = colors
	all[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	var m: ShaderMaterial = _skin(preload("res://render/shaders/world_ground.gdshader"))
	m.set_shader_parameter("kinds", Vector4i(_id("earth"), _id("path"), _id("grass"), _id("wet")))
	m.set_shader_parameter("rock", _id("rock"))
	m.set_shader_parameter("puddles", -1.0)
	m.set_shader_parameter("standing", 1.0)
	m.set_shader_parameter("field", Vector2(_w, _d))
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _id(part: String) -> int:
	return Surfaces.id(ArenaKit.surface(_t(part)))


## The world's own materials in the colours of this place, lit by its fires.
func _skin(shader: Shader) -> ShaderMaterial:
	var m: ShaderMaterial = Surfaces.dressed(shader)
	var tint: PackedVector4Array = m.get_shader_parameter("s_tint")
	for part: String in look["tiles"]:
		if ArenaKit.TINT.has(_t(part)):
			_dip(tint, ArenaKit.surface(_t(part)), Color(str(ArenaKit.TINT[_t(part)])), 1.0)
	if not world.is_empty():
		for pair: Array in [["grass", _t("grass")], ["soil", _t("earth")], ["soil", _t("path")], ["rock", _t("rock")], ["rock", "rock_face"], ["leaf", "leaf"], ["leaf", "leaf_deep"], ["leaf", "needles"], ["grass", "grass_blade"]]:
			var to: Color = _dye(pair[0])
			_dip(tint, "rock" if pair[1] == "rock_face" else ArenaKit.surface(pair[1]), to.lightened(0.10), to.a * 0.8)
		var cover: Color = world["cover"]
		m.set_shader_parameter("snowed", cover.a)
		var lies: Color = cover.srgb_to_linear()
		m.set_shader_parameter("snow_color", Vector3(lies.r, lies.g, lies.b))
	if look.has("cover"):                       # it always lies here, whatever the account's own world makes of the floor
		var snow: Color = Color(str(look["cover"][0])).srgb_to_linear()
		m.set_shader_parameter("snowed", float(look["cover"][1]))
		m.set_shader_parameter("snow_color", Vector3(snow.r, snow.g, snow.b))
	m.set_shader_parameter("s_tint", tint)
	m.set_shader_parameter("wet", float(look.get("wet", 0.0)))
	m.set_shader_parameter("saturation", 1.0)
	var near: Array[Dictionary] = fires.duplicate()
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _to_field(a["at"]) < _to_field(b["at"]))
	var at: PackedVector4Array = []
	var color: PackedVector4Array = []
	var dim: float = clampf(1.0 - float(light["sun_energy"]) * 0.38, 0.30, 0.8)
	for h: Vector2 in _bp.hearths:
		var c: Color = Color("ff9140").srgb_to_linear() * HEARTH
		at.append(Vector4(h.x, 0.6, h.y, 5.4))
		color.append(Vector4(c.r, c.g, c.b, 0.0))
	for f: Dictionary in near.slice(0, 28 - at.size()):
		var p: Vector3 = (f["at"] as Vector3) + Vector3(0, 0.5, 0)
		var c: Color = Color("ff9140").srgb_to_linear() * {"torch": 1.5, "camp": 2.1, "brazier": 1.9}[f["kind"]] * dim
		at.append(Vector4(p.x, p.y, p.z, {"torch": 4.8, "camp": 6.8, "brazier": 6.0}[f["kind"]]))
		color.append(Vector4(c.r, c.g, c.b, 0.0))
	m.set_shader_parameter("lamp_count", at.size())
	at.resize(28)
	color.resize(28)
	m.set_shader_parameter("lamp_at", at)
	m.set_shader_parameter("lamp_color", color)
	_lamp_color = color
	_materials.append(m)
	return m


static func _dip(tint: PackedVector4Array, surface: String, color: Color, much: float) -> void:
	var i: int = Surfaces.id(surface)
	var c: Color = color.srgb_to_linear()
	var to: Vector4 = tint[i].lerp(Vector4(c.r, c.g, c.b, 0.0), much)
	to.w = tint[i].w
	tint[i] = to


static func _rows(from: float, to: float, near_from: float, near_to: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = [from]
	while out[-1] < to:
		out.append(minf(to, out[-1] + (CELL if out[-1] > near_from - CELL and out[-1] < near_to else CELL * 2.0)))
	return out


## Indoors the walls are the enemy's own, and the world shows only at the edges.
## What comes up when somebody falls down here.
func dust() -> Color:
	return _dye("soil").darkened(0.45)


## How bright the ground is to the eye, 0 to 1, roughly: its colour times the light on it.
func ground_light() -> float:
	return _dye("soil").get_luminance() * (float(light["ambient_energy"]) + 0.8 * float(light["sun_energy"]))


func _dye(part: String) -> Color:
	var c: Color = (world.get("ground", PLAIN) as Dictionary)[part]
	c.a = 0.25 if look_name == "warlord_hall" else {"grass": 0.78, "soil": 0.62, "rock": 0.62, "leaf": 0.85}[part]
	return c


func _shader(file: String) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/%s.gdshader" % file)
	m.set_shader_parameter("light_map", _light_map)
	_veil(m)
	m.set_shader_parameter("area", Vector4(_area.position.x, _area.position.y, _area.size.x, _area.size.y))
	_materials.append(m)
	return m


func _veil(m: ShaderMaterial) -> void:
	if unseen != null:
		m.set_shader_parameter("seen_map", unseen.picture)
		m.set_shader_parameter("seen_area", Vector4(unseen.area.position.x, unseen.area.position.y, unseen.area.size.x, unseen.area.size.y))


func _props() -> MeshInstance3D:
	var node: MeshInstance3D = _k.node()
	node.material_override = _skin(preload("res://render/shaders/world.gdshader"))
	return node


# ------------------------------------------------------------------ light

## Fires that stand still are painted into a texture once. Ground, props and grass read it, so a floor can
## have twenty torches for the price of none.
func _bake_lights() -> ImageTexture:
	var cols: int = ceili(_area.size.x / LIGHT_STEP)
	var rows: int = ceili(_area.size.y / LIGHT_STEP)
	var img: Image = Image.create(cols, rows, false, Image.FORMAT_RGBF)
	for f: Dictionary in fires:
		var at: Vector2 = Vector2((f["at"] as Vector3).x, (f["at"] as Vector3).z)
		var reach: float = {"torch": 4.4, "camp": 6.4, "brazier": 5.4}[f["kind"]]
		var power: float = {"torch": 0.95, "camp": 1.35, "brazier": 1.15}[f["kind"]]
		var from: Vector2i = Vector2i(((at - Vector2(reach, reach) - _area.position) / LIGHT_STEP).floor())
		for z: int in range(maxi(0, from.y), mini(rows, from.y + ceili(reach * 2.0 / LIGHT_STEP) + 1)):
			for x: int in range(maxi(0, from.x), mini(cols, from.x + ceili(reach * 2.0 / LIGHT_STEP) + 1)):
				var d: float = (_area.position + Vector2(x + 0.5, z + 0.5) * LIGHT_STEP).distance_to(at) / reach
				if d < 1.0:
					var k: float = power * pow(1.0 - d, 1.8)
					img.set_pixel(x, z, img.get_pixel(x, z) + Color(1.0 * k, 0.50 * k, 0.16 * k))
	return ImageTexture.create_from_image(img)


func _lights(host: Node3D) -> void:
	var tilt: Array = look["light"]["sun"]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(float(tilt[0]), float(tilt[1]), 0)
	sun.light_color = light["sun_color"]
	sun.light_energy = light["sun_energy"]
	sun.light_cull_mask = 1
	sun.light_specular = 0.0          # from behind, it would turn every puddle into a mirror
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.85
	sun.directional_shadow_max_distance = 52.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	host.add_child(sun)
	Quality.follow(sun, "sun")
	var fall: Vector3 = -sun.basis.z
	if Beams.fits(_bp, bool(world.get("night", false))):
		host.add_child(Beams.build(_bp, fall, light["sun_color"]))
	shadow_lean = (Vector2(fall.x, fall.z) / maxf(0.35, -fall.y)).limit_length(1.05)
	# The sun stands behind the scene for the sake of long shadows. People are lit from the front of the same
	# side by a light only they see, or their faces would be dark.
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 48.0 * signf(sin(deg_to_rad(float(tilt[1])))), 0)
	key.light_color = (light["sun_color"] as Color).lerp(Color.WHITE, 0.25)
	key.light_energy = 0.55 + 0.42 * float(light["sun_energy"])
	key.light_cull_mask = 2
	host.add_child(key)
	# The cool half of a warm and cool split: a thin blue edge from behind, on the side the sun is not
	var back: DirectionalLight3D = DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-24, 180.0 - 52.0 * signf(sin(deg_to_rad(float(tilt[1])))), 0)
	back.light_color = Color("8fb8ff")
	back.light_energy = 0.55
	back.light_cull_mask = 2
	host.add_child(back)
	Quality.follow(back, "rim")
	# People need real lights. The mobile renderer gives one mesh eight, so the nearest six fires get one
	var near: Array[Dictionary] = fires.duplicate()
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _to_field(a["at"]) < _to_field(b["at"]))
	var rank: int = 0
	for f: Dictionary in near.slice(0, 5):
		var l: OmniLight3D = OmniLight3D.new()
		l.position = (f["at"] as Vector3) + Vector3(0, 0.9, 0.7)
		l.light_color = Color("ff9a45")
		l.omni_range = 5.5 if f["kind"] == "torch" else 7.0
		l.light_energy = 1.5
		l.light_cull_mask = 2
		host.add_child(l)
		Quality.follow(l, "lamp", rank)
		rank += 1
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = light["haze"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = light["ambient"]
	env.ambient_light_energy = light["ambient_energy"]
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = light["haze"]
	env.fog_density = 0.92
	env.fog_depth_curve = 1.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.7
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	Ink.dress(env)
	env.adjustment_saturation = float(light["saturation"]) * 1.08
	env.adjustment_contrast = 1.06
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	host.add_child(we)
	Quality.follow(we, "sky")
	Quality.apply()


func _to_field(p: Vector3) -> float:
	return maxf(0.0, _outside(Vector2(p.x, p.z)))


func _mist() -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [corners from the thin side to the thick side], each a strip that thins toward the field
	var x0: float = _area.position.x
	var x1: float = _area.end.x
	var z0: float = _area.position.y
	var z1: float = _area.end.y
	for strip: Array in [
			[Vector3(x0, 0.9, 1.2), Vector3(x1, 0.9, 1.2), Vector3(x1, 1.9, -5.0), Vector3(x0, 1.9, -5.0), 0.0, 0.8],
			[Vector3(x0, 1.9, -5.0), Vector3(x1, 1.9, -5.0), Vector3(x1, 3.6, z0), Vector3(x0, 3.6, z0), 0.8, 1.3],
			[Vector3(x1, 0.2, _d + 1.0), Vector3(x0, 0.2, _d + 1.0), Vector3(x0, 0.4, z1), Vector3(x1, 0.4, z1), 0.0, 1.0],
			[Vector3(-1.5, 0.4, z1), Vector3(-1.5, 0.4, z0), Vector3(x0, 2.2, z0), Vector3(x0, 2.2, z1), 0.0, 1.2],
			[Vector3(_w + 1.5, 0.4, z0), Vector3(_w + 1.5, 0.4, z1), Vector3(x1, 2.2, z1), Vector3(x1, 2.2, z0), 0.0, 1.2]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(1, 1, 1, clampf(float(strip[4] if i < 2 else strip[5]) * 0.75, 0.0, 1.0)))
			st.add_vertex(strip[i])
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/mist.gdshader")
	m.set_shader_parameter("noise", load("res://assets/noise.png"))
	m.set_shader_parameter("tint", (light["haze"] as Color).lightened(0.18))
	m.set_shader_parameter("density", float(light["mist"]) * 1.6)
	_mist_look = m
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Quality.follow(node, "mist")
	return node


# ------------------------------------------------------------------ small upright things

func _doodad(what: String, at: Vector2, size: float = 1.0, tint: Color = Color.WHITE) -> void:
	if _left_lying(what, at, size):
		return
	_doodads.append({"cell": DOODAD[what], "at": _on(at, -0.03), "size": size, "tint": tint,
		"bend": 1.0 if what.begins_with("grass") or what.begins_with("dry") or what.begins_with("flower") or what in ["reeds", "fern", "twigs"] else 0.0})


## Weapons and helmets that somebody left are things of wood and iron like the chests beside them, not pictures.
func _left_lying(what: String, at: Vector2, size: float) -> bool:
	if _k == null or not what in ["arrows", "arrows_b", "sword", "shield", "helmet", "skull", "ribs"]:
		return false
	var was: Transform3D = _k._turn
	var here: Vector3 = _on(at, 0.0)
	var turn: float = fposmod(at.x * 73.0 + at.y * 41.0, 360.0)
	var put: Callable = func(tilt: float, yaw: float, off: Vector3 = Vector3.ZERO) -> void:
		_k._turn = Transform3D((Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(tilt))).scaled(Vector3.ONE * size * 1.25), here + off)
	match what:
		"arrows", "arrows_b":                    # shot into the ground, each at its own slant
			for i: int in 3 if what == "arrows" else 4:
				put.call(16.0 + 9.0 * i, turn * 0.2 - 30.0 + 27.0 * i, Vector3(-0.30 + 0.24 * i, -0.04, 0.10 * (i % 2)))
				_k.drum(Vector3.ZERO, 0.018, 0.018, 0.86, "logs", "", 5)
				_k.box(Vector3(0, 0.62, 0), Vector3(0.12, 0.20, 0.010), "linen", "", 0.12).box(Vector3(0, 0.62, 0), Vector3(0.010, 0.20, 0.12), "canvas_red", "", 0.12)
		"sword":                                 # stuck in the earth
			put.call(-14.0, turn * 0.15)
			_k.box(Vector3(0, -0.05, 0), Vector3(0.062, 0.86, 0.016), "iron").box(Vector3(0, -0.05, 0), Vector3(0.022, 0.80, 0.026), "iron")
			_k.box(Vector3(0, 0.81, 0), Vector3(0.27, 0.045, 0.045), "gold").drum(Vector3(0, 0.855, 0), 0.020, 0.018, 0.17, "logs_old", "", 6).drum(Vector3(0, 1.02, 0), 0.034, 0.024, 0.05, "gold", "", 7)
		"shield":                                # on its back, a little sunk on one side
			put.call(9.0, turn)
			_k.drum(Vector3(0, 0.0, 0), 0.36, 0.34, 0.045, "iron", "planks", 16).drum(Vector3(0, 0.045, 0), 0.10, 0.03, 0.055, "iron", "", 10).box(Vector3(0, 0.043, 0), Vector3(0.62, 0.012, 0.06), "iron")
		"helmet":
			put.call(24.0, turn)
			_k.drum(Vector3(0, 0.0, 0), 0.160, 0.158, 0.10, "iron", "", 12).drum(Vector3(0, 0.10, 0), 0.158, 0.118, 0.08, "iron", "", 12).drum(Vector3(0, 0.18, 0), 0.118, 0.035, 0.06, "iron", "", 12)
			_k.drum(Vector3(0, 0.085, 0), 0.168, 0.168, 0.028, "gold", "", 12).box(Vector3(0, -0.02, 0.158), Vector3(0.034, 0.12, 0.018), "gold")
		"skull":
			put.call(14.0, turn * 0.3 - 50.0)
			_k.drum(Vector3(0, 0.055, 0), 0.105, 0.150, 0.075, "bone", "", 10).drum(Vector3(0, 0.13, 0), 0.150, 0.135, 0.08, "bone", "", 10).drum(Vector3(0, 0.21, 0), 0.135, 0.055, 0.065, "bone", "", 10)
			_k.box(Vector3(0, -0.01, 0.055), Vector3(0.150, 0.09, 0.15), "bone").box(Vector3(0, 0.012, 0.133), Vector3(0.11, 0.010, 0.004), "coal")
			_k.box(Vector3(-0.055, 0.105, 0.122), Vector3(0.062, 0.058, 0.03), "coal").box(Vector3(0.055, 0.105, 0.122), Vector3(0.062, 0.058, 0.03), "coal").box(Vector3(0, 0.070, 0.128), Vector3(0.026, 0.036, 0.012), "coal")
		"ribs":                                  # half in the ground, open to the sky
			put.call(0.0, turn * 0.25 - 45.0)
			_k.box(Vector3(0, 0.0, 0), Vector3(1.05, 0.07, 0.09), "bone")
			for i: int in 6:
				for side: float in [-1.0, 1.0]:
					var x: float = -0.44 + 0.175 * i
					var tall: float = 0.30 + 0.10 * sin(PI * (i + 0.5) / 6.0)
					for j: int in 3:
						var a: float = 0.35 + 0.75 * j
						_k._turn = Transform3D((Basis(Vector3.UP, deg_to_rad(turn * 0.25 - 45.0)) * Basis(Vector3.RIGHT, side * (1.25 - a))).scaled(Vector3.ONE * size * 1.25),
							here + Basis(Vector3.UP, deg_to_rad(turn * 0.25 - 45.0)) * Vector3(x, tall * (1.0 - cos(a * 0.9)) * 0.9, side * tall * sin(a * 0.95) * 0.85) * size * 1.25)
						_k.box(Vector3.ZERO, Vector3(0.045 - 0.008 * j, tall * 0.62, 0.030), "bone")
	_k._turn = was
	return true


## Grass, flowers, fern and reeds, thick along the borders and thin where people stand.
func _sow(host: Node3D) -> void:
	var dry: bool = ArenaKit.surface(_t("grass")) == "field_gold"
	var sown: Dictionary = {}
	for i: int in 4200:
		var p: Vector2 = Vector2(_rng.range_f(-9.0, _w + 9.0), _rng.range_f(-7.0, _d + 4.0)) if i < 2800 \
			else Vector2(_rng.range_f(-20.0, _w + 20.0), _rng.range_f(-13.0, _d + 9.0))
		var keep: float = _rng.randf01()
		var big: float = _rng.range_f(0.8, 1.35)
		var turn: float = _rng.range_f(0, TAU)
		var c: Vector3 = _cover(p)
		var inside: bool = _outside(p) < 0.0
		if absf(height(p + Vector2(0, 0.5)) - height(p)) > 0.3:
			continue
		if _bp.trace.any(func(t: Vector2) -> bool: return p.distance_to(t) < 2.3):
			continue
		var sort: String = ""
		if c.z > 0.40:
			sort = "reeds" if c.z < 0.62 and keep < 0.18 and not inside else ""
		elif c.y > 0.50:
			if keep < (0.38 if inside else 0.9):
				sort = "grass_tuft" if keep > 0.05 or dry else "flowers" if keep > 0.02 else "fern"
		elif keep < 0.03:
			sort = "rock_a"
		if sort == "":
			continue
		big *= 0.16 if sort == "rock_a" else 0.7 if sort == "reeds" else 0.72 if inside else 1.15
		if not sown.has(sort):
			sown[sort] = [] as Array[Transform3D]
		(sown[sort] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * big), _on(p, -0.02)))
	for sort: String in ["grass_tuft", "flowers", "fern", "reeds", "rock_a"]:
		if sown.has(sort):
			Undergrowth.many(host, sort, sown[sort], {"grass_blade": "field_gold"} if dry else {}, _rng, false, _materials[1])


func _small_things() -> MultiMeshInstance3D:
	_first_crow = _doodads.size()
	for c: Vector3 in crows:
		_doodads.append({"cell": DOODAD["crow_stand"], "at": c, "size": 0.55, "tint": Color.WHITE, "bend": 0.0})
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.28, 1.28)
	quad.center_offset = Vector3(0, 0.64, 0)
	var m: ShaderMaterial = _shader("doodads")
	m.set_shader_parameter("sheet", load("res://assets/doodads.png"))
	quad.material = m
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = _doodads.size()
	for i: int in _doodads.size():
		var d: Dictionary = _doodads[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(d["size"])), d["at"]))
		mm.set_instance_color(i, d["tint"])
		mm.set_instance_custom_data(i, Color(float(d["cell"]), d["bend"], float(_rng.chance(0.5)), _rng.range_f(0, 1)))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_small = mm
	return node


## away is seconds since something scared them; below 0 they sit.
func move_crows(away: float) -> void:
	for i: int in crows.size():
		var t: float = away - i * 0.13
		if t <= 0.0:
			continue
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var at: Vector3 = crows[i] + Vector3(side * t * (3.0 + i % 3), 0.6 * t + 1.1 * sqrt(t), -0.5 * t)
		_small.set_instance_transform(_first_crow + i, Transform3D(Basis.from_scale(Vector3.ONE * (0.6 if t < 6.0 else 0.0001)), at))
		_small.set_instance_custom_data(_first_crow + i, Color(float(DOODAD["crow_up"] if fmod(t * 7.0 + i, 2.0) < 1.0 else DOODAD["crow_down"]), 0.0, float(side < 0.0), 0.0))


func _mud() -> void:
	for m: Vector3 in _bp.mud:
		_wear(Vector2(m.x, m.y), m.z * 1.75, "wet", 1.25)


func _arrival() -> void:
	var p: Vector3 = Vector3(0.9, 0, _d / 2.0)
	if _bp.land != null:
		p = Vector3(_bp.spawn_point().x, 0, _bp.spawn_point().y)
	_k.piece("dais", p - Vector3(0, 0.16, 0), 0.0, Vector3(1.5, 0.9, 1.5))
	for i: int in 6:
		var a: float = TAU * (i + 0.5) / 6.0
		_k.at(p + Vector3(cos(a), 0, sin(a)) * 1.42, -rad_to_deg(a)).box(Vector3.ZERO, Vector3(0.34, 0.16, 0.46), "wall", "wall_top")
	_k.at(Vector3.ZERO).seal(p + Vector3(0, 0.09, 0), 1.0, "rune", 0.55)


# ------------------------------------------------------------------ props

func _fire(at: Vector3, kind: String, size: float) -> void:
	fires.append({"at": at, "kind": kind, "size": size})


func _torch(p: Vector2, h: float = 1.7) -> void:
	var b: Vector3 = _on(p)
	_k.piece("torch", b, 0.0, Vector3(1.25, h / 1.35, 1.25))
	_fire(b + Vector3(0, h + 0.14, 0), "torch", 0.62)


func _brazier(p: Vector2) -> void:
	var b: Vector3 = _on(p)
	_k.piece("brazier", b, 0.0, Vector3.ONE * 1.2)
	_fire(b + Vector3(0, 0.92, 0), "brazier", 0.95)


func _campfire(p: Vector2) -> void:
	var b: Vector3 = _on(p)
	_k.piece("campfire", b, _rng.range_f(0, 360), Vector3.ONE * 1.1)
	_fire(b + Vector3(0, 0.14, 0), "camp", 1.05)
	smoke_from.append(b + Vector3(0, 1.2, 0))
	_wear(p, 2.1, "earth")


func _pole_flag(p: Vector2, h: float, tile: String = "canvas_red", size: Vector2 = Vector2(0.9, 1.35)) -> void:
	var b: Vector3 = _on(p)
	_k.drum(b, 0.12, 0.09, h, _t("wood"), "planks", 6)
	_k.box(b + Vector3(0, h - 0.24, 0.06), Vector3(size.x + 0.24, 0.09, 0.09), _t("wood"))
	var top: float = h - 0.2
	var x: float = size.x / 2.0
	var z: float = 0.13
	# Two panels, so the cloth hangs from the bar and only its lower half swings
	_k.quad(b + Vector3(-x, top - size.y * 0.5, z), b + Vector3(-x, top, z), b + Vector3(x, top, z), b + Vector3(x, top - size.y * 0.5, z), tile,
		[Vector2(0, size.y * 0.5), Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y * 0.5)], 0.88, 1.0)
	_k.sway = 0.55
	_k.quad(b + Vector3(-x * 0.9, top - size.y, z), b + Vector3(-x, top - size.y * 0.5, z), b + Vector3(x, top - size.y * 0.5, z), b + Vector3(x * 0.8, top - size.y * 1.08, z), tile,
		[Vector2(0.05, size.y), Vector2(0, size.y * 0.5), Vector2(size.x, size.y * 0.5), Vector2(size.x * 0.95, size.y)], 0.74, 0.88)
	_k.sway = 0.0
	_k.box(b + Vector3(0, top - size.y * 0.42, z + 0.02), Vector3(0.28, 0.30, 0.02), "bone")
	_k.drum(b + Vector3(0, h, 0), 0.1, 0.0, 0.3, "bone", "", 5)


func _skull_post(p: Vector2, h: float) -> void:
	var b: Vector3 = _on(p)
	_k.drum(b, 0.15, 0.12, h, _t("wood"), "planks", 6)
	_skull(b + Vector3(0, h, 0), 1.0)


func _skull(b: Vector3, s: float) -> void:
	_k.box(b, Vector3(0.42, 0.36, 0.40) * s, "bone")
	for i: float in [-1.0, 1.0]:
		_k.box(b + Vector3(i * 0.10, 0.15, 0.20) * s, Vector3(0.09, 0.09, 0.02) * s, "coal")
		_k.drum(b + Vector3(i * 0.26, 0.24, 0) * s, 0.07 * s, 0.0, 0.42 * s, "bone", "", 5)


func _tree(p: Vector2, h: float) -> void:
	if scape == null and p.y > -0.4 and p.y < _d + 0.4 and p.x > -1.0 and p.x < _w + 1.0:
		return
	TowerScenery.tree(self, _k, _on(p, -0.1), h, str(world["tree"]) if not world.is_empty() else "pine")


func _dead_tree(p: Vector2, h: float) -> void:
	var b: Vector3 = _on(p, -0.1)
	_k.piece("tree_bare", b, _rng.range_f(0, 360), Vector3.ONE * h / 4.4)
	if _rng.chance(0.7):
		crows.append(b + Vector3(0.02 * h, h * 0.86, 0.1))


func _bush(p: Vector2, s: float) -> void:
	_k.piece("bush", _on(p, -0.05), _rng.range_f(0, 360), Vector3.ONE * s * 1.25)


## Boulders of the place's own rock.
func _boulder(p: Vector2, s: float) -> void:
	_k.piece(_rng.pick(["rock_b", "rock_c", "rock_b"]) if s > 0.7 else _rng.pick(["rock_a", "rock_b", "rock_c"]), _on(p, -0.08), _rng.range_f(0, 360), Vector3.ONE * s * 1.25)


func _fence(from: float, to: float, z: float) -> void:
	var x: float = from
	var i: int = 0
	while x < to:
		if i % 6 == 3:
			_planks_down(Vector2(x + 0.6, z + 0.3), 3)
		else:
			var b: Vector3 = _on(Vector2(x, z))
			var e: Vector3 = _on(Vector2(x + 2.0, z))
			_k._turn = Transform3D(Basis(Vector3.UP, _rng.range_f(-0.05, 0.05)) * Basis(Vector3(0, 0, 1), asin(clampf((e.y - b.y) / 2.0, -0.9, 0.9)) + _rng.range_f(-0.03, 0.03)), (b + e) / 2.0)
			_k.piece("fence")
		x += 2.0
		i += 1
	_k.at(Vector3.ZERO)


func _planks_down(at: Vector2, n: int) -> void:
	for i: int in n:
		var p: Vector2 = at + Vector2(_rng.range_f(-0.7, 0.7), _rng.range_f(-0.5, 0.5))
		_k.at(_on(p), _rng.range_f(0, 180)).box(Vector3(0, 0.005, 0), Vector3(_rng.range_f(0.6, 1.2), 0.05, 0.18), "planks_old")
	_k.at(Vector3.ZERO)


func _stakes(at: Vector2, n: int, step: Vector2, toward: float) -> void:
	for i: int in n:
		var b: Vector3 = _on(at + step * i + Vector2(0, _rng.range_f(-0.1, 0.1)))
		_k._turn = Transform3D(Basis(Vector3(0, 0, 1), toward), b)
		_k.drum(Vector3.ZERO, 0.11, 0.10, 0.85, _t("wood"), "", 5)
		_k.drum(Vector3(0, 0.85, 0), 0.10, 0.0, 0.40, "planks", "", 5)
	_k.at(Vector3.ZERO)


## A hide tent on crossed poles, its mouth toward the camera.
func _tent(p: Vector2, s: float, tile: String = "hide") -> void:
	_k.at(_on(p), _rng.range_f(-14, 14)).tent(Vector3.ZERO, 2.7 * s, 2.5 * s, 1.95 * s, ArenaKit.surface(tile))
	_k.at(Vector3.ZERO)
	_wear(p + Vector2(0, 1.4), 1.6, "earth")


func _crates(p: Vector2, n: int) -> void:
	for i: int in n:
		var s: float = _rng.range_f(0.6, 0.85)
		_k.at(_on(p + Vector2(i * 0.85 - n * 0.4, _rng.range_f(-0.25, 0.25))), _rng.range_f(-20, 20))
		_k.crate(Vector3.ZERO, s)
		if i == 1:
			_k.crate(Vector3(-0.1, s * 0.97, 0), 0.5, 20.0)
	_k.at(Vector3.ZERO)


func _barrels(p: Vector2, n: int) -> void:
	for i: int in n:
		_k.barrel(_on(p + Vector2(i * 0.78, 0.22 * (i % 2))), 1.05, "water" if i == 1 else "planks")


func _cart(p: Vector2, yaw: float) -> void:
	_k.at(_on(p), yaw)
	_k.piece("cart", Vector3.ZERO, 180.0, Vector3.ONE * 1.35)
	_k.piece("hay_bale", Vector3(0, 0.78, 0), 8.0, Vector3.ONE * 0.9)
	_k.at(Vector3.ZERO)


func _wheel(p: Vector3, r: float) -> void:
	for i: int in 9:
		var a: float = TAU * i / 9.0
		var m: Vector3 = p + Vector3(cos(a), sin(a), 0) * r
		_k.box(m - Vector3(0, 0.08, 0), Vector3(0.24, 0.17, 0.10), "logs_old", "planks_old")
	_k.box(p - Vector3(0, r, 0), Vector3(0.09, r * 2.0, 0.06), "planks_old").box(p - Vector3(0, 0.05, 0), Vector3(r * 2.0, 0.09, 0.06), "planks_old")


func _watchtower(p: Vector2, h: float) -> void:
	var b: Vector3 = _on(p)
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.7, 0.7]:
			_k.drum(b + Vector3(x, 0, z), 0.14, 0.12, h + 1.5, _t("wood"), "", 6)
	_k.box(b + Vector3(0, h, 0), Vector3(2.2, 0.14, 1.9), "planks_old")
	for z: float in [-0.9, 0.9]:
		_k.box(b + Vector3(0, h + 0.14, z), Vector3(2.2, 0.55, 0.08), "planks")
	for x: float in [-1.05, 1.05]:
		_k.box(b + Vector3(x, h + 0.14, 0), Vector3(0.08, 0.55, 1.8), "planks")
	_k.at(b + Vector3(0, h + 1.45, 0)).tent(Vector3.ZERO, 2.7, 2.3, 0.9, "hide").at(Vector3.ZERO)
	for y: float in [0.8, 1.7]:
		_k._turn = Transform3D(Basis(Vector3(0, 0, 1), 0.7), b + Vector3(-0.8, y, 0.72))
		_k.box(Vector3(1.1, 0, 0), Vector3(2.2, 0.1, 0.07), "planks_old")
	_k.at(Vector3.ZERO)
	_pole_flag(p + Vector2(1.7, 0.4), h + 1.6)


func _cage(p: Vector2) -> void:
	var b: Vector3 = _on(p)
	_k.drum(b, 0.14, 0.11, 2.9, _t("wood"), "", 6).box(b + Vector3(0.6, 2.75, 0), Vector3(1.4, 0.12, 0.12), _t("wood"))
	_k.box(b + Vector3(1.1, 2.1, 0), Vector3(0.05, 0.65, 0.05), "rope")
	_k.drum(b + Vector3(1.1, 1.05, 0), 0.42, 0.42, 0.08, "iron", "planks_old", 8).drum(b + Vector3(1.1, 2.02, 0), 0.42, 0.1, 0.20, "iron", "", 8)
	for i: int in 8:
		var a: float = TAU * i / 8.0
		_k.box(b + Vector3(1.1 + cos(a) * 0.38, 1.1, sin(a) * 0.38), Vector3(0.05, 0.95, 0.05), "iron")
	_k.box(b + Vector3(1.05, 1.12, 0), Vector3(0.2, 0.18, 0.2), "bone")


func _drums_of_war(p: Vector2) -> void:
	for i: int in 2:
		var b: Vector3 = _on(p + Vector2(i * 1.15, 0.2 * i))
		_k.drum(b, 0.42, 0.52, 0.8 - 0.2 * i, "hide", "canvas", 9)
		_k.drum(b + Vector3(0, 0.62 - 0.2 * i, 0), 0.55, 0.55, 0.10, "bone", "", 9)


func _bones(at: Vector2, n: int) -> void:
	_doodad("skull", at, 0.62)
	for i: int in n:
		var p: Vector2 = at + Vector2.from_angle(_rng.range_f(0, TAU)) * _rng.range_f(0.4, 1.1)
		if i % 3 == 1:
			_doodad("ribs", p, _rng.range_f(0.6, 0.8))
		else:
			_k.at(_on(p), _rng.range_f(0, 180)).box(Vector3(0, 0.005, 0), Vector3(_rng.range_f(0.24, 0.42), 0.06, 0.08), "bone")
	_k.at(Vector3.ZERO)


## What this floor was when it was still a place in the world: along the far edge, where nobody fights. See Remnants.gd.
func _left_from_before(what: String) -> void:
	if what == "":
		return
	var own: DeterministicStream = _rng          # the rest of the set must not change with it
	_rng = DeterministicStream.new(_bp.floor_number * 131 + 7)
	for x: float in [_w * 0.3, _w * 0.68]:
		var p: Vector2 = Vector2(x + _rng.range_f(-1.0, 1.0), -1.7)
		match what:
			"store":
				_crates(p, 3)
				_barrels(p + Vector2(2.2, 0.2), 2)
			"camp":
				_tent(p + Vector2(0, -0.8), 0.8)
				_campfire(p + Vector2(1.9, 0.3))
			"siege":
				_stakes(p, 4, Vector2(0.7, 0.0), 0.4)
				_cart(p + Vector2(3.4, -0.5), 24.0)
			"graves":
				for i: int in 5:
					var at: Vector2 = p + Vector2(i * 0.85, _rng.range_f(-0.3, 0.3))
					_wear(at, 0.5, "earth")
					_k.at(_on(at), _rng.range_f(-9, 9)).box(Vector3(0, 0, 0), Vector3(0.09, 0.95, 0.09), "planks_old").box(Vector3(0, 0.58, 0), Vector3(0.5, 0.09, 0.07), "planks_old")
				_k.at(Vector3.ZERO)
			"cage":
				_cage(p)
				_bones(p + Vector2(2.0, 0.4), 3)
			"burnt":
				_wear(p + Vector2(0.5, 0.4), 2.2, "earth", 1.6)
				_dead_tree(p + Vector2(-0.6, -0.4), 2.6)
				for i: int in 4:
					_k.at(_on(p + Vector2(0.4 + i * 0.6, _rng.range_f(-0.3, 0.3))), _rng.range_f(-30, 30)).box(Vector3.ZERO, Vector3(0.16, _rng.range_f(0.5, 1.5), 0.16), "logs_old")
				_k.at(Vector3.ZERO)
	_rng = own


## Leftovers of the last squad that came through.
func _remains(n: int) -> void:
	for i: int in n:
		var p: Vector2 = Vector2(_rng.range_f(3.0, _w - 1.5), _rng.pick([_rng.range_f(0.4, 2.2), _rng.range_f(_d - 2.0, _d - 0.3)]))
		_doodad(_rng.pick(["arrows", "arrows_b", "sword", "shield", "helmet", "arrows"]), p, _rng.range_f(0.55, 0.75))


func _rail_of_trees(n: int, tall: Vector2, from_north: float) -> void:
	for i: int in n:
		var p: Vector2 = Vector2(_rng.range_f(-12, _w + 12), _rng.range_f(-11.0, -from_north))
		_tree(p, _rng.range_f(tall.x, tall.y))
	for i: int in n / 2:
		for side: int in 2:
			var away: float = _rng.range_f(3.4, 11.0)
			_tree(Vector2(-away if side == 0 else _w + away, _rng.range_f(-4.0, _d + 1.5)), _rng.range_f(tall.x, tall.y))


## Low growth along the near edge: the closest layer, small enough to look over.
func _foreground() -> void:
	var x: float = -4.0
	while x < _w + 4.0:
		var p: Vector2 = Vector2(x, _d + _rng.range_f(1.0, 2.4))
		if _rng.chance(0.55):
			_bush(p, _rng.range_f(0.6, 1.0))
		elif _rng.chance(0.6):
			_boulder(p, _rng.range_f(0.4, 0.75))
		x += _rng.range_f(1.0, 2.4)


func _rocks_along_north(step: float, big: float) -> void:
	var x: float = -5.0
	while x < _w + 5.0:
		_boulder(Vector2(x, -1.2 + _rng.range_f(-0.5, 0.2)), _rng.range_f(big * 0.5, big))
		x += _rng.range_f(step * 0.6, step * 1.4)


# ------------------------------------------------------------------ one function for each kind of place

## A cart road through a wet meadow, with a fence nobody has mended.
func _dress_road() -> void:
	for s: float in [-0.45, 0.45]:
		var x: float = 1.0
		while x < _w + 9.0:
			if _rng.chance(0.75):
				_wear(Vector2(x, _road(x) + s), 0.42, "wet", 0.92)
			x += 0.55
	for i: int in 5:
		var x: float = _rng.range_f(4.0, _w - 2.0)
		_wear(Vector2(x, _road(x) + _rng.pick([-0.5, 0.5])), _rng.range_f(0.6, 0.9), "wet", 1.5)
	_ditches.append({"a": Vector2(-14, _d + 3.0), "b": Vector2(_w + 14, _d + 2.2), "wide": 1.6, "deep": 0.6})
	_fence(-6.0, _w + 7.0, -0.75)
	_cart(Vector2(8.2, -2.3), 12)
	_boulder(Vector2(13.6, -1.6), 0.8)
	_dead_tree(Vector2(4.2, -2.6), 4.2)
	_dead_tree(Vector2(_w - 9.0, -3.4), 4.8)
	_watchtower(Vector2(_w - 2.6, -3.2), 1.7)
	_tent(Vector2(_w - 6.4, -2.6), 0.9)
	_tent(Vector2(_w + 3.4, 1.5), 1.0, "canvas_red")
	_campfire(Vector2(_w - 4.6, -1.3))
	_torch(Vector2(_w - 8.4, -0.9))
	_crates(Vector2(_w + 1.6, _d - 3.4), 3)
	_barrels(Vector2(_w + 1.4, 4.0), 3)
	_skull_post(Vector2(_w - 0.6, -0.6), 1.5)
	_stakes(Vector2(_w + 0.9, 5.4), 3, Vector2(0.1, 0.8), 0.45)
	_bones(Vector2(_w - 4.0, 1.6), 4)
	_remains(4)
	_rail_of_trees(26, Vector2(3.2, 5.2), 4.6)
	_foreground()


## Open grass, then a wall of logs from side to side with one way through.
func _dress_palisade() -> void:
	var first: float = _bp.walls[0]["x"] if not _bp.walls.is_empty() else _w * 0.5
	for w: Dictionary in _bp.walls:
		_log_wall(w)
	_k.palisade(Vector3(first, 0, -1.2), _w + 1.8 - first, 1.9)
	_k.at(Vector3(_w + 1.7, 0, -1.2), -90).palisade(Vector3.ZERO, _d + 2.0, 1.8).at(Vector3.ZERO)
	_watchtower(Vector2(first + 3.0, -2.9), 2.0)
	_tent(Vector2(first + 7.4, -2.6), 1.0)
	_tent(Vector2(first + 11.4, -2.8), 1.05, "canvas_red")
	_campfire(Vector2(_w - 2.0, 0.55))
	_torch(Vector2(first + 0.9, 0.1))
	_torch(Vector2(_w + 0.6, _d * 0.5 - 2.6))
	_torch(Vector2(first - 0.8, -0.4))
	_cage(Vector2(first + 9.0, -0.6))
	_drums_of_war(Vector2(_w - 5.4, -0.45))
	_barrels(Vector2(first + 5.2, -0.6), 3)
	_crates(Vector2(first + 5.0, _d + 0.9), 3)
	_planks_down(Vector2(first + 2.6, _d - 0.9), 4)
	for m: Vector3 in [Vector3(5.2, 1.6, 0.8), Vector3(7.0, 1.3, 0.7), Vector3(9.4, _d - 1.6, 0.9), Vector3(6.6, _d - 1.4, 0.7)]:
		_k.patch(Vector2(first + m.x, m.y), m.z, 0.02, "hay", int(m.x * 10.0), 0.9)
	_wear(Vector2(_w - 4.2, _d * 0.5 + 0.6), 1.9, "wet", 0.8)
	_bones(Vector2(_w - 5.8, _d * 0.5 + 2.6), 4)
	_bones(Vector2(_w - 5.0, 1.0), 6)
	_dead_tree(Vector2(6.0, -1.8), 4.2)
	_boulder(Vector2(2.6, -1.2), 0.9)
	_boulder(Vector2(10.4, -1.6), 0.7)
	_ditches.append({"a": Vector2(first - 1.6, -9), "b": Vector2(first - 1.6, -0.9), "wide": 1.5, "deep": 0.7})
	_ditches.append({"a": Vector2(first - 1.6, _d + 0.9), "b": Vector2(first - 1.6, _d + 8), "wide": 1.5, "deep": 0.7})
	_remains(5)
	_rail_of_trees(26, Vector2(3.2, 5.4), 5.2)
	_foreground()


## A floor to explore, drawn by Scape.
func _dress_country() -> void:
	_whole = _k
	scape.dress()
	_over_the_weeks(str(_bp.trodden.get("land", "")))


## What the land has become, see Trodden: knee-high where nobody goes, bones where too much was killed, flowers where there is peace.
func _over_the_weeks(stage: String) -> void:
	var what: Array = {"grown": [0.30, ["grass_tuft", "fern", "grass_tuft", "grass_tuft", "fern", "bush"], 0.55, 1.15], "emptied": [0.006, ["fallen_wall", "grave"], 0.5, 0.7],
		"trusted": [0.07, ["flowers", "flowers", "grass_tuft"], 0.5, 0.8]}.get(stage, [])
	if what.is_empty():
		return
	var own: RandomNumberGenerator = RandomNumberGenerator.new()
	own.seed = _bp.floor_number * 7919
	for y: int in int(_bp.size.y):
		for x: int in int(_bp.size.x):
			var p: Vector2 = Vector2(x + own.randf(), y + own.randf())
			var kind: String = (what[1] as Array)[own.randi() % (what[1] as Array).size()]
			var big: float = own.randf_range(what[2], what[3]) * (0.6 if kind == "bush" else 1.0)
			if own.randf() > float(what[0]) or _bp.land.at(p) != Country.OPEN or stage == "grown" and _bp.land.trod[_bp.land._cell(p)] > 1:
				continue
			_wood(Vector2i((p / 19.0).floor()))
			_k.piece(kind, _on(p, 0.0), own.randf_range(0.0, 360.0), Vector3.ONE * big)


## What is built from here on belongs to this corner of the land.
func _part(corner: Vector2i) -> void:
	if not _corners.has(corner):
		_corners[corner] = ArenaKit.new()
	_k = _corners[corner]


func _wood(corner: Vector2i) -> void:
	if not _woods.has(corner):
		_woods[corner] = Planter.new()
	_k = _woods[corner]


func _log_wall(w: Dictionary) -> void:
	var x: float = w["x"]
	var g0: float = w["gap_from"]
	var g1: float = w["gap_to"]
	_k.at(Vector3(x, 0, g0), 90).palisade(Vector3.ZERO, g0 + 3.4, 1.75)
	_k.at(Vector3(x, 0, _d + 1.2), 90).palisade(Vector3.ZERO, _d + 1.2 - g1, 1.35)
	_k.at(Vector3.ZERO)
	_wear(Vector2(x, (g0 + g1) / 2.0), (g1 - g0) * 0.95, "wet", 0.85)
	for z: float in [g0, g1]:
		var far: bool = z == g0        # the near post is short, or it would hide whoever walks through behind it
		_k.drum(Vector3(x, 0, z), 0.34, 0.30, 2.5 if far else 1.0, _t("wood"), "planks", 8)
		_skull(Vector3(x, 2.5 if far else 1.0, z), 1.05)
	_pole_flag(Vector2(x - 0.55, g0 - 2.2), 3.0)
	for i: int in 6:
		for z: float in [0.4 + i * 0.7, _d - 0.4 - i * 0.7]:
			if z < g0 - 0.6 or z > g1 + 0.6:
				_stakes(Vector2(x - 0.55, z), 1, Vector2.ZERO, 0.62)


## Everything past the near scenery, so that a camera that stands farther back never shows bare ground. What grows there
## is in data/arena_looks.json under "beyond": how many of each, and how tall the trees. Growth comes in stands and
## clearings, not evenly. Nothing here is near enough to hide anybody: what stands on the camera's side stays low.
func _beyond() -> void:
	var b: Dictionary = look.get("beyond", {})
	var tall: Array = b.get("tall", [3.2, 5.4])
	if not world.is_empty() and not b.is_empty():
		TowerScenery.things(self, _k)
	for sort: String in ["tree", "dead", "boulder", "bush", "tent", "torch"]:
		var left: int = roundi(int(b.get(sort, 0)) * float(world.get({"tree": "wood", "boulder": "stone", "bush": "bush"}.get(sort, ""), 1.0)))
		var tries: int = 0
		while left > 0 and tries < 900:
			tries += 1
			var p: Vector2 = Vector2(_rng.range_f(_area.position.x + 2.0, _area.end.x - 2.0), _rng.range_f(_area.position.y + 3.0, _area.end.y - 1.0))
			var north: float = -p.y
			var south: float = p.y - _d
			var side: float = maxf(-p.x, p.x - _w)
			if south > 0.0 and south < 3.2 or maxf(north, side) < 5.0 and south < 0.0:
				continue
			if sort in ["tree", "bush"] and _coarse.get_noise_2d(p.x * 0.6 + 300.0, p.y * 0.6) < -0.06 or _cover(p).x > 0.5 and str(look["builder"]) in ["road", "palisade"]:
				continue
			var h: float = _rng.range_f(float(tall[0]), float(tall[1]))
			if south > 0.0:
				h = minf(h, (south - 1.0) * 0.8)
				if h < 1.6 and sort in ["tree", "dead", "tent", "torch"]:
					continue
			left -= 1
			match sort:
				"tree": _tree(p, h)
				"dead": _dead_tree(p, h)
				"boulder": _boulder(p, _rng.range_f(0.6, 1.7) if south < 0.0 else _rng.range_f(0.5, 1.0))
				"bush": _bush(p, _rng.range_f(0.7, 1.3))
				"tent": _tent(p, _rng.range_f(0.9, 1.15), _rng.pick(["hide", "hide", "canvas_red"]))
				"torch": _torch(p, 1.8)


## A sunken ring of rock, torches, bones, and a seat for one.
func _dress_pit() -> void:
	var c: Vector2 = Vector2(_w * 0.54, _d * 0.5)
	_wear(c, 6.4, "path", 0.9)
	_wear(c + Vector2(3.0, 2.0), 1.6, "wet", 0.7)
	_wear(c + Vector2(-4.4, -2.6), 1.3, "wet", 1.3)
	_rocks_along_north(1.7, 1.1)
	for i: int in 9:
		_boulder(Vector2(_w + 1.5, i * _d / 8.0), _rng.range_f(0.6, 1.2))
		_boulder(Vector2(-1.6, i * _d / 8.0), _rng.range_f(0.5, 1.0))
	for x: float in [4.2, 9.6, 15.4, 21.2]:
		_torch(Vector2(x, -0.35), 1.9)
	for x: float in [6.9, 18.3]:
		_skull_post(Vector2(x, -0.5), 1.9)
		_brazier(Vector2(x + 5.4, -0.55))
	for x: float in [2.4, 12.6, _w - 2.0]:
		_pole_flag(Vector2(x, -1.0), 3.6, "canvas_red", Vector2(1.15, 1.9))
	_cage(Vector2(7.6, -1.0))
	_cage(Vector2(16.0, -1.0))
	_drums_of_war(Vector2(19.4, -0.7))
	var s: Vector3 = Vector3(_w - 0.4, 0, _d * 0.5)
	_k.drum(s, 1.9, 1.7, 0.32, _t("rock"), "cobble", 10)
	_k.box(s + Vector3(0.1, 0.32, 0), Vector3(1.0, 0.55, 1.3), "planks", "carpet")
	_k.box(s + Vector3(0.65, 0.32, 0), Vector3(0.24, 2.4, 1.6), "planks_old")
	for z: float in [-0.85, 0.85]:
		_k.drum(s + Vector3(0.65, 0.3, z), 0.14, 0.0, 3.0, "bone", "", 6)
	_skull(s + Vector3(0.6, 2.7, 0), 1.3)
	_torch(Vector2(_w + 0.2, _d * 0.5 - 2.4), 1.8)
	_torch(Vector2(_w + 0.2, _d * 0.5 + 2.4), 1.8)
	for i: int in 7:
		_bones(Vector2(_rng.range_f(3, _w - 3), _rng.pick([_rng.range_f(0.5, 2.0), _rng.range_f(_d - 2.0, _d - 0.4)])), 4)
	_bones(Vector2(_w - 2.8, _d * 0.5 + 2.4), 8)
	_planks_down(Vector2(5.4, _d - 1.2), 5)
	_remains(9)
	for i: int in 7:
		_dead_tree(Vector2(_rng.range_f(-2, _w + 2), _rng.range_f(-6.5, -3.2)), _rng.range_f(3.0, 4.6))
	_tent(Vector2(9.8, -3.6), 0.9)
	_tent(Vector2(21.0, -3.6), 1.0)
	_foreground()


## A town gate that has been fought over for weeks: rubble walls, siege engines, smoke.
func _dress_siege_gate() -> void:
	for w: Dictionary in _bp.walls:
		_stone_wall(w["x"], w["gap_from"], w["gap_to"])
	_town_wall_behind(-1.9)
	_ram(Vector2(5.4, -1.9))
	_catapult(Vector2(_w - 5.0, -2.6))
	_catapult(Vector2(-3.0, 3.0))
	for i: int in 4:
		_rubble(Vector2(_rng.range_f(2, _w - 2), _rng.pick([-0.5, _d + 0.3])), 7)
	_campfire(Vector2(_w - 1.0, -0.8))
	_brazier(Vector2(3.0, -0.6))
	_torch(Vector2(_w * 0.5 - 2.6, -0.5))
	_torch(Vector2(_w * 0.5 + 2.6, -0.5))
	_pole_flag(Vector2(9.0, -0.8), 3.2, "canvas")
	_pole_flag(Vector2(_w - 8.0, -0.9), 3.2)
	_stakes(Vector2(_w + 1.0, 2.0), 5, Vector2(0.0, 1.6), 0.5)
	for i: int in 4:
		_wear(Vector2(_rng.range_f(3, _w - 3), _rng.range_f(2, _d - 2)), _rng.range_f(0.9, 1.5), "wet", 1.3)
	_remains(14)
	_bones(Vector2(_w * 0.7, 1.0), 4)
	_dead_tree(Vector2(_w - 1.0, -4.4), 4.6)
	_dead_tree(Vector2(1.0, -4.4), 4.0)
	_rail_of_trees(14, Vector2(3.0, 4.8), 7.5)
	_foreground()


func _stone_wall(x: float, g0: float, g1: float) -> void:
	for part: Array in [[-3.4, g0, 2.0], [g1, _d + 1.6, 1.15]]:
		var z: float = part[0]
		while z < float(part[1]) - 0.1:
			var len: float = minf(1.28, float(part[1]) - z)
			var h: float = float(part[2]) * _rng.range_f(0.72, 1.08)
			_k.box(Vector3(x, 0, z + len / 2.0), Vector3(0.95, h, len), "wall", "wall_top")
			if _rng.chance(0.5):
				_k.box(Vector3(x - 0.2, h, z + len * 0.3), Vector3(0.5, 0.34, 0.5), "wall", "wall_top")
			z += len
	for z: float in [g0 - 0.35, g1 + 0.35]:
		var h: float = 2.6 if z < g0 else 1.3
		_k.box(Vector3(x, 0, z), Vector3(1.35, h, 0.9), "wall", "wall_top")
		_k.box(Vector3(x, h, z), Vector3(1.55, 0.22, 1.1), "wall_top")
	_rubble(Vector2(x + 1.0, g0 - 0.9), 5)
	_rubble(Vector2(x - 1.0, g1 + 0.9), 5)
	_wear(Vector2(x, (g0 + g1) / 2.0), (g1 - g0) * 0.9, "path", 0.8)


## The town the gate belongs to, seen from outside, with a hole in it.
func _town_wall_behind(z: float) -> void:
	var mid: float = _w * 0.5
	var x: float = -6.0
	while x < _w + 6.0:
		var h: float = 2.7 + 0.5 * _coarse.get_noise_2d(x * 2.0, 4.0)
		if absf(x - mid) < 1.6:
			x += 1.28
			continue
		if x > _w * 0.70 and x < _w * 0.70 + 3.0:
			h = _rng.range_f(0.4, 1.3)
			_rubble(Vector2(x + 0.5, z + 1.1), 5)
		_k.box(Vector3(x + 0.64, 0, z), Vector3(1.28, h, 1.0), "wall", "wall_top")
		if h > 2.0 and int(x) % 2 == 0:
			_k.box(Vector3(x + 0.64, h, z + 0.2), Vector3(0.66, 0.42, 0.5), "wall", "wall_top")
		x += 1.28
	for s: float in [-1.0, 1.0]:
		_k.drum(Vector3(mid + s * 2.3, 0, z + 0.1), 1.05, 0.95, 3.9, "wall", "wall_top", 10)
		_k.drum(Vector3(mid + s * 2.3, 3.9, z + 0.1), 1.2, 0.0, 1.5, "roof", "", 10)
	_k.box(Vector3(mid, 2.5, z), Vector3(3.0, 0.8, 1.0), "wall", "wall_top")
	for i: int in 5:
		_k.box(Vector3(mid - 1.0 + i * 0.5, 0, z + 0.2), Vector3(0.40, 2.5 if i != 3 else 1.5, 0.14), "planks")
	for y: float in [0.5, 1.7]:
		_k.box(Vector3(mid, y, z + 0.31), Vector3(2.4, 0.16, 0.06), "iron")


func _rubble(p: Vector2, n: int) -> void:
	for i: int in n:
		var o: Vector2 = p + Vector2.from_angle(_rng.range_f(0, TAU)) * _rng.range_f(0.1, 1.0)
		var s: float = _rng.range_f(0.18, 0.5)
		_k.at(_on(o, -0.04), _rng.range_f(0, 90))
		if i % 2 == 0:
			_k.piece("rock_a", Vector3.ZERO, 0.0, Vector3.ONE * s, {"rock": "castle"})
		else:
			_k.box(Vector3.ZERO, Vector3(s * 1.3, s * 0.8, s), "ashlar", "wall_top")
	_k.at(Vector3.ZERO)


func _ram(p: Vector2) -> void:
	_k.at(_on(p), 6)
	for x: float in [-1.2, 1.2]:
		for z: float in [-0.6, 0.6]:
			_wheel(Vector3(x, 0.36, z), 0.38)
			_k.box(Vector3(x, 0.3, z * 0.8), Vector3(0.14, 1.7, 0.14), _t("wood"))
	_k.box(Vector3(0, 0.4, 0), Vector3(3.0, 0.12, 1.1), "planks_old")
	_k.tent(Vector3(0, 1.8, 0), 1.7, 1.0, 0.7, "hide")
	_k._turn = _k._turn * Transform3D(Basis(Vector3(0, 0, 1), -PI / 2.0), Vector3(-1.9, 1.1, 0))
	_k.drum(Vector3.ZERO, 0.24, 0.24, 3.7, _t("wood"), "", 8).drum(Vector3(0, 3.7, 0), 0.34, 0.12, 0.6, "iron", "iron", 8)
	_k.at(Vector3.ZERO)


func _catapult(p: Vector2) -> void:
	_k.at(_on(p), -12)
	_k.box(Vector3(0, 0.3, 0.5), Vector3(2.6, 0.2, 0.2), _t("wood")).box(Vector3(0, 0.3, -0.5), Vector3(2.6, 0.2, 0.2), _t("wood"))
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.62, 0.62]:
			_wheel(Vector3(x, 0.34, z), 0.34)
	for z: float in [-0.5, 0.5]:
		_k.box(Vector3(0.1, 0.5, z), Vector3(0.18, 1.5, 0.18), _t("wood"))
	_k.box(Vector3(0.1, 1.9, 0), Vector3(0.24, 0.2, 1.3), "planks")
	var base: Transform3D = _k._turn
	_k._turn = base * Transform3D(Basis(Vector3(0, 0, 1), 0.95), Vector3(0.5, 0.5, 0))
	_k.box(Vector3.ZERO, Vector3(0.16, 2.7, 0.16), _t("wood")).box(Vector3(0, 2.7, 0), Vector3(0.6, 0.2, 0.55), "planks_old").drum(Vector3(0, 2.86, 0), 0.24, 0.12, 0.3, _t("rock"), _t("rock"), 6)
	_k.at(Vector3.ZERO)


## Tents around small fires, under stars nobody recognises.
func _dress_night_camp() -> void:
	var x: float = 1.6
	var i: int = 0
	while x < _w + 2.0:
		match i % 4:
			0: _tent(Vector2(x, -2.1), _rng.range_f(0.9, 1.1))
			1: _campfire(Vector2(x, -1.2))
			2: _tent(Vector2(x, -2.5), 1.0, "canvas_red")
			_:
				_drums_of_war(Vector2(x - 0.5, -1.2))
				_torch(Vector2(x + 1.3, -0.9))
		x += [2.6, 2.6, 3.0, 2.6][i % 4]
		i += 1
	for w: Dictionary in _bp.walls:
		_log_wall(w)
	_campfire(Vector2(_w + 1.4, _d * 0.5 - 2.0))
	_campfire(Vector2(-1.8, _d - 2.0))
	_torch(Vector2(_w * 0.35, _d + 0.7), 0.9)
	_torch(Vector2(_w * 0.7, _d + 0.7), 0.9)
	_cage(Vector2(_w * 0.62, -0.7))
	_watchtower(Vector2(_w - 1.0, -3.6), 2.0)
	_pole_flag(Vector2(_w * 0.45, -0.8), 3.2)
	_skull_post(Vector2(4.4, -0.6), 1.6)
	_barrels(Vector2(_w + 1.0, 1.6), 3)
	_crates(Vector2(-1.6, 2.6), 3)
	for j: int in 5:
		_k.patch(Vector2(_rng.range_f(2, _w - 2), _rng.pick([0.8, _d - 0.8])), 0.7, 0.02, "hay", j, 0.8)
	_wear(Vector2(_w * 0.4, _d * 0.7), 2.0, "wet", 1.3)
	_bones(Vector2(_w * 0.7, 1.2), 5)
	_remains(6)
	_rail_of_trees(30, Vector2(3.6, 6.0), 4.8)
	_foreground()


## A dry gorge with one road through it and too many places to stand above it.
func _dress_canyon() -> void:
	for i: int in 3:
		var x: float = _w * (0.18 + 0.32 * i)
		_mounds.append({"at": Vector2(x, -3.6), "radius": 2.6, "high": _rng.range_f(0.8, 1.6)})
	_rocks_along_north(1.5, 1.3)
	# A rope bridge across the top
	var a: Vector3 = Vector3(_w * 0.56, 4.4, -4.6)
	for i: int in 9:
		var sag: float = 0.6 * sin(PI * i / 8.0)
		_k.at(a + Vector3(i * 0.62, -sag, 0), 4).box(Vector3.ZERO, Vector3(0.44, 0.07, 1.2), "planks_old")
		_k.box(Vector3(0, 0.07, 0.6), Vector3(0.06, 0.7, 0.06), "rope").box(Vector3(0, 0.7, 0.6), Vector3(0.66, 0.06, 0.06), "rope")
	_k.at(Vector3.ZERO)
	_cart(Vector2(_w * 0.42, -0.9), -8)
	_planks_down(Vector2(_w * 0.42 + 2.0, 0.4), 4)
	_skull_post(Vector2(_w * 0.2, -0.5), 1.5)
	_skull_post(Vector2(_w * 0.8, -0.5), 1.8)
	_pole_flag(Vector2(_w * 0.86, -0.7), 3.0)
	_torch(Vector2(_w * 0.7, -0.5))
	_torch(Vector2(_w * 0.3, -0.5))
	_brazier(Vector2(_w + 1.3, _d * 0.5 - 2.6))
	_crates(Vector2(_w + 1.4, _d - 3.0), 3)
	_stakes(Vector2(_w * 0.62, -0.4), 5, Vector2(0.7, 0.0), 0.3)
	for w: Dictionary in _bp.walls:
		_stone_wall(w["x"], w["gap_from"], w["gap_to"])
	for i: int in 8:
		_dead_tree(Vector2(_rng.range_f(-3, _w + 3), _rng.range_f(-7.5, -4.4)), _rng.range_f(2.2, 3.6))
	_bones(Vector2(_w * 0.25, 1.0), 6)
	_bones(Vector2(_w * 0.66, _d - 1.0), 6)
	_remains(7)
	_foreground()


## Two weeks of rain and a war: planks over mud, sandbags, wire and mist.
func _dress_trench() -> void:
	_ditches.append({"a": Vector2(-14, -2.6), "b": Vector2(_w + 14, -2.2), "wide": 2.0, "deep": 1.5})
	_ditches.append({"a": Vector2(-14, _d + 1.9), "b": Vector2(_w + 14, _d + 2.4), "wide": 1.8, "deep": 1.0})
	for i: int in 9:
		_wear(Vector2(_rng.range_f(2, _w), _rng.range_f(1, _d - 1)), _rng.range_f(0.8, 2.0), "wet", _rng.range_f(0.8, 1.6))
	var x: float = 1.2
	while x < _w + 1.0:
		if _rng.chance(0.8):
			_k.at(Vector3(x, 0, _d * 0.5 + sin(x * 0.5) * 0.7), _rng.range_f(80, 100)).box(Vector3(0, 0.0, 0), Vector3(1.5, 0.05, 0.42), "planks_old")
		x += 0.52
	_k.at(Vector3.ZERO)
	x = -2.0
	while x < _w + 3.0:
		for row: int in 2:
			if _rng.chance(0.86 - 0.4 * row):
				_k.at(Vector3(x + row * 0.36, 0.26 * row, -0.62), _rng.range_f(-9, 9)).box(Vector3.ZERO, Vector3(0.68, 0.28, 0.42), "canvas", "linen")
		x += 0.72
	_k.at(Vector3.ZERO)
	for i: int in 5:
		_stakes(Vector2(2.0 + i * _w / 5.0, _d + 0.8), 3, Vector2(0.55, 0.0), 0.4)
		_stakes(Vector2(3.4 + i * _w / 5.0, -1.3), 3, Vector2(0.55, 0.0), -0.4)
	for w: Dictionary in _bp.walls:
		_log_wall(w)
	_campfire(Vector2(_w + 1.2, 3.0))
	_torch(Vector2(_w * 0.3, -0.95))
	_torch(Vector2(_w * 0.72, -0.95))
	_barrels(Vector2(_w * 0.5, -1.1), 2)
	_crates(Vector2(3.4, -1.2), 2)
	_ram(Vector2(_w - 3.0, -4.4))
	_pole_flag(Vector2(_w * 0.6, -1.2), 2.9)
	_pole_flag(Vector2(_w * 0.12, -1.2), 2.6, "canvas")
	_remains(14)
	_bones(Vector2(_w * 0.4, 1.0), 5)
	for i: int in 6:
		_dead_tree(Vector2(_rng.range_f(-3, _w + 3), _rng.range_f(-7.5, -4.6)), _rng.range_f(2.6, 4.4))
	_rail_of_trees(8, Vector2(3.0, 4.6), 8.0)
	_foreground()


## A stolen throne room: red carpet, pillars, braziers, and everything that was ever taken from a town.
func _dress_warlord_hall() -> void:
	var long: float = (_w - 3.6) / 6.0                 # six lengths of carpet, laid end to end by somebody in a hurry
	for i: int in 6:
		_k.at(Vector3(2.8 + (i + 0.5) * long, 0.0, _d * 0.5 + _rng.range_f(-0.08, 0.08)), _rng.range_f(-1.2, 1.2))
		_k.box(Vector3.ZERO, Vector3(long + 0.1, 0.02, 2.5), "gold").box(Vector3.ZERO, Vector3(long + 0.1, 0.026, 2.3), "canvas_red")
	_k.at(Vector3.ZERO)
	var x: float = -4.0
	while x < _w + 5.0:
		var h: float = 3.6
		_k.box(Vector3(x + 1.28, 0, -1.9), Vector3(2.56, h, 0.9), "stone_dark", "wall_top")
		_k.box(Vector3(x + 1.28, h, -1.9), Vector3(2.56, 0.3, 1.2), "wall_top")
		x += 2.56
	x = 2.0
	var n: int = 0
	while x < _w + 1.0:
		_k.box(Vector3(x, 0, -1.0), Vector3(1.15, 0.35, 1.0), "wall", "wall_top").drum(Vector3(x, 0.35, -1.0), 0.40, 0.36, 3.2, "wall", "", 10).box(Vector3(x, 3.5, -1.0), Vector3(1.1, 0.35, 1.0), "wall", "wall_top")
		if n % 2 == 0:
			_brazier(Vector2(x + 2.0, -0.6))
		else:
			_banner_on_wall(Vector3(x + 2.0, 3.2, -1.4))
		_k.box(Vector3(x, 0, _d + 1.0), Vector3(1.0, 0.5, 0.9), "wall", "wall_top")
		if n % 2 == 1:
			_doodad("candles", Vector2(x - 0.6, _d + 0.4), 0.8)
		x += 4.0
		n += 1
	var s: Vector3 = Vector3(_w - 0.2, 0, _d * 0.5)
	_k.drum(s, 2.7, 2.5, 0.26, "stone_dark", "wall_top", 12).drum(s + Vector3(0, 0.26, 0), 2.0, 1.85, 0.26, "stone_dark", "carpet", 12)
	_k.box(s + Vector3(0.3, 0.52, 0), Vector3(1.1, 0.6, 1.5), "planks", "carpet").box(s + Vector3(0.95, 0.52, 0), Vector3(0.3, 2.9, 1.9), "iron")
	for z: float in [-1.0, 1.0]:
		_k.drum(s + Vector3(0.95, 0.5, z), 0.16, 0.0, 3.5, "bone", "", 6)
	_skull(s + Vector3(0.95, 3.4, 0), 1.7)
	_brazier(Vector2(_w - 0.6, _d * 0.5 - 3.0))
	_brazier(Vector2(_w - 0.6, _d * 0.5 + 3.0))
	for i: int in 5:
		var p: Vector2 = Vector2(_w - 4.0 + _rng.range_f(-1, 3), _rng.pick([0.2, _d - 0.2]))
		_k.drum(_on(p), 0.6, 0.0, 0.34, "gold", "", 8, 0.12)
	_crates(Vector2(_w - 7.0, -0.4), 3)
	_barrels(Vector2(5.0, -0.5), 3)
	_cage(Vector2(9.0, -0.4))
	for i: int in 5:
		_bones(Vector2(_rng.range_f(3, _w - 4), _rng.pick([_rng.range_f(0.4, 1.8), _rng.range_f(_d - 1.8, _d - 0.4)])), 4)
	_remains(8)


## Water over everything but the places that stand out of it.
func _water() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = _area.size
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/arena_water.gdshader")
	m.render_priority = -3               # before the marks on the ground (GroundMarks, -1): drawn after them it would paint over rings and warnings
	var dry: PackedVector3Array = PackedVector3Array()
	for d: Vector3 in _bp.dry:
		dry.append(d)
	m.set_shader_parameter("many", dry.size())
	dry.resize(6)
	m.set_shader_parameter("dry", dry)
	_veil(m)
	if scape != null:
		m.set_shader_parameter("depth_map", scape.depth)
		m.set_shader_parameter("depth_size", _bp.size)
	m.set_shader_parameter("deep", (light["ambient"] as Color).darkened(0.55).lerp(Color("0f4450"), 0.6))
	m.set_shader_parameter("sky", (light["sky"] as Color).lerp(light["sun_color"], 0.25))
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = plane
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(_area.get_center().x, 0.10 + _bp.water * 0.22 if _bp.water > 0.0 else -0.16, _area.get_center().y)
	return node


## A house front with its feet in the water. tall: metres of it still standing.
func _drowned_front(x: float, wide: float, tall: float) -> void:
	_k.box(Vector3(x + wide / 2.0, -0.2, -2.1), Vector3(wide - 0.1, tall, 1.0), "wall", "wall_top")
	var n: int = maxi(1, int(wide / 1.7))
	for i: int in n:
		var c: float = x + wide * (i + 0.5) / n
		if tall > 1.8:
			_k.box(Vector3(c, 0.0, -1.62), Vector3(0.75, 1.35, 0.12), "stone_dark")
			_k.box(Vector3(c, 1.35, -1.58), Vector3(1.0, 0.16, 0.2), "wall_top")
		if tall > 3.0:
			_k.box(Vector3(c, 2.05, -1.62), Vector3(0.6, 0.75, 0.12), "stone_dark")
			_k.box(Vector3(c, 1.92, -1.56), Vector3(0.85, 0.12, 0.24), "wall_top")
	if tall > 3.0 and _rng.chance(0.6):
		_k.box(Vector3(x + wide / 2.0, tall - 0.2, -2.1), Vector3(wide + 0.1, 0.5, 1.4), "roof")


func _dress_drowned() -> void:
	var hall: bool = _bp.mission_mode == "Siege" or look_name == "drowned_hall"
	var quay: bool = _bp.mission_mode == "Boss"
	for d: Vector3 in _bp.dry:                       # slabs and fallen roofs: somewhere to stand
		_k.drum(Vector3(d.x, -0.06, d.y), d.z + 0.12, d.z - 0.10, 0.10, "wall", "wall_top", 9)
		_rubble(Vector2(d.x - d.z * 0.8, d.y - d.z * 0.75), 3)
	var x: float = -5.0
	while x < _w + 5.0:
		var wide: float = _rng.range_f(3.2, 5.2)
		if quay and _rng.chance(0.45):               # an open gap, with a mast behind it
			_k.drum(Vector3(x + 1.6, -0.3, -3.2), 0.16, 0.08, 5.2, "planks", "", 6)
			_k.box(Vector3(x + 1.6, 3.4, -3.2), Vector3(2.4, 0.12, 0.12), "planks")
			_k.box(Vector3(x + 1.7, 1.5, -3.1), Vector3(1.9, 1.9, 0.05), "canvas_red")
		else:
			_drowned_front(x, wide, 3.6 if hall else _rng.pick([1.2, 2.2, 3.4, 4.0]))
		x += wide + _rng.range_f(0.0, 0.5)
	x = 2.5
	var n: int = 0
	while x < _w:
		if hall:
			_k.box(Vector3(x, -0.1, -0.9), Vector3(1.1, 0.4, 1.0), "wall", "wall_top").drum(Vector3(x, 0.3, -0.9), 0.38, 0.34, 3.1, "wall", "", 10)
			if n % 2 == 0:
				_brazier(Vector2(x + 1.9, -0.6))
		elif n % 2 == 0:
			_torch(Vector2(x, -0.8), 2.0)
		elif _rng.chance(0.5):
			_barrels(Vector2(x, -0.7), 2)
		else:
			_crates(Vector2(x, -0.7), 2)
		if n % 3 == 1:
			_k.box(Vector3(x, -0.2, _d + 1.2), Vector3(_rng.range_f(1.4, 2.8), 0.55, 0.7), "wall", "wall_top")
		x += 4.2
		n += 1
	for w: Dictionary in _bp.walls:
		_stone_wall(w["x"], w["gap_from"], w["gap_to"])
	if hall:                                         # the bell, over the way they come in
		var b: Vector3 = Vector3(_w - 1.0, 0, 1.0)
		for z: float in [-0.9, 0.9]:
			_k.box(b + Vector3(0, 0, z), Vector3(0.3, 3.4, 0.3), "planks")
		_k.box(b + Vector3(0, 3.3, 0), Vector3(0.36, 0.3, 2.4), "planks").drum(b + Vector3(0, 2.2, 0), 0.62, 0.30, 0.95, "gold", "", 10)
	if quay:
		for i: int in 4:                             # bollards, and a boat nobody was in
			_k.drum(Vector3(3.0 + i * _w / 4.0, -0.1, _d + 0.7), 0.26, 0.22, 0.8, "stone_dark", "wall_top", 8)
		_k.at(Vector3(_w * 0.62, 0.05, -0.5), 8.0)
		_k.box(Vector3.ZERO, Vector3(3.6, 0.5, 1.1), "planks").box(Vector3(0, 0.42, 0), Vector3(3.2, 0.12, 0.8), "stone_dark")
		_k.at(Vector3.ZERO)
	_remains(6)


func _dress_nest() -> void:
	var choir: bool = look_name == "nest_choir"
	var shelf: bool = _bp.mission_mode == "Boss"
	_rocks_along_north(2.6, 1.25)
	var x: float = 1.5
	var n: int = 0
	while x < _w + 1.0:
		if choir:                                    # what is left of the choir: arches, blackened
			_k.box(Vector3(x, 0, -1.0), Vector3(1.0, 0.4, 0.9), "stone_dark", "wall_top").drum(Vector3(x, 0.4, -1.0), 0.34, 0.28, _rng.pick([1.4, 2.6, 3.2]), "stone_dark", "ash", 9)
			_doodad("candles", Vector2(x + 1.4, -0.3), 0.9)
		else:                                        # ribs, standing out of the ground in pairs
			var h: float = _rng.range_f(1.5, 2.7)
			for i: int in 3:
				_k.drum(Vector3(x + i * 0.75, 0, -0.9), 0.15, 0.03, h * (1.0 - 0.14 * i), "bone", "", 6, 0.16)
		if n % 2 == 0:
			_brazier(Vector2(x + 2.6, -0.7))
		else:
			_skull_post(Vector2(x + 2.4, -0.5), 1.5)
		x += 5.0
		n += 1
	for w: Dictionary in _bp.walls:
		_stone_wall(w["x"], w["gap_from"], w["gap_to"])
	for i: int in 7:                                 # shells, broken from the inside
		var p: Vector2 = Vector2(_rng.range_f(1.0, _w - 1.0), _rng.pick([_rng.range_f(0.2, 1.2), _rng.range_f(_d - 1.0, _d + 0.4)]))
		_k.drum(_on(p), 0.34, 0.42, 0.30, "bone", "stone_dark", 7, 0.10)
	if shelf:
		var s: Vector3 = Vector3(_w - 2.0, 0, _d * 0.5)
		_k.drum(s, 3.4, 3.1, 0.16, "ash", "stone_dark", 13)
		for i: int in 11:                            # what she lies on: branches, spears, a town's worth of buttons
			var a: float = TAU * i / 11.0
			_k.drum(s + Vector3(cos(a) * 3.2, 0.05, sin(a) * 3.2), 0.5, 0.12, 0.6, "logs" if i % 3 else "gold", "", 7)
	for i: int in 6:
		_bones(Vector2(_rng.range_f(2, _w - 2), _rng.pick([_rng.range_f(0.4, 1.6), _rng.range_f(_d - 1.6, _d - 0.4)])), 4)
	_remains(10)


func _banner_on_wall(b: Vector3) -> void:
	_k.box(b, Vector3(1.6, 0.1, 0.1), _t("wood"))
	_k.quad(b + Vector3(-0.65, -1.2, 0.08), b + Vector3(-0.65, 0, 0.08), b + Vector3(0.65, 0, 0.08), b + Vector3(0.65, -1.2, 0.08), "carpet",
		[Vector2(0, 1.2), Vector2.ZERO, Vector2(1.3, 0), Vector2(1.3, 1.2)], 0.9, 1.0)
	_k.sway = 0.25
	_k.quad(b + Vector3(-0.5, -2.3, 0.08), b + Vector3(-0.65, -1.2, 0.08), b + Vector3(0.65, -1.2, 0.08), b + Vector3(0.2, -2.5, 0.08), "carpet",
		[Vector2(0, 2.3), Vector2(0, 1.2), Vector2(1.3, 1.2), Vector2(1.0, 2.5)], 0.75, 0.9)
	_k.sway = 0.0
	_k.box(b + Vector3(0, -1.1, 0.10), Vector3(0.42, 0.42, 0.03), "bone")


## The fires of the cold floors stand where the rules have them, among the people. Low, so nobody is hidden. WinterView burns them.
func _hearths() -> void:
	for h: Vector2 in _bp.hearths:
		var b: Vector3 = _on(h)
		if str(look["builder"]) == "white":
			_k.piece("campfire", b, _rng.range_f(0, 360), Vector3.ONE * 1.35)
		else:                                        # an iron basin on the flagstones
			_k.drum(b, 0.62, 0.70, 0.16, "stone_dark", "wall_top", 10).drum(b + Vector3(0, 0.16, 0), 0.42, 0.56, 0.24, "iron", "coal", 10)
			_k.piece("firewood", b + Vector3(0, 0.30, 0), 20.0, Vector3.ONE * 0.55)
		_wear(h, 1.9, "path", 1.1)


## Heaps the wind has left along the north side, and a few on the near edge.
func _drifts(step: float, high: float) -> void:
	var x: float = -6.0
	while x < _w + 6.0:
		_mounds.append({"at": Vector2(x, -_rng.range_f(2.2, 3.6)), "radius": _rng.range_f(2.2, 3.8), "high": _rng.range_f(high * 0.5, high)})
		if _rng.chance(0.5):
			_mounds.append({"at": Vector2(x, _d + _rng.range_f(2.4, 3.6)), "radius": _rng.range_f(1.4, 2.2), "high": high * 0.3})
		x += _rng.range_f(step * 0.7, step * 1.3)


## Ice that has hung there long enough to be part of the wall.
func _icicles(from: Vector3, wide: float, n: int, long: float) -> void:
	for i: int in n:
		var l: float = _rng.range_f(long * 0.35, long)
		_k.drum(from + Vector3(wide * (i + 0.5) / n, -l, 0), 0.0, _rng.range_f(0.05, 0.11), l, "crystal", "", 5)


## The white road: poles and stones that say how far, and later what the snow has not quite covered.
func _dress_white() -> void:
	_drifts(4.0, 1.5)
	_hearths()
	var x: float = 1.5
	var n: int = 0
	match look_name:
		"white_poles":
			while x < _w + 1.0:
				_k.piece("lamp_post", _on(Vector2(x, -0.8)), _rng.range_f(-8, 8), Vector3.ONE * 1.15)
				if n % 3 != 1:                       # and every third one has gone out
					_fire(_on(Vector2(x, -0.8), 2.45), "torch", 0.42)
				x += 5.0
				n += 1
		"white_roofs":
			while x < _w + 2.0:                     # roofs with the houses still under them
				var b: Vector3 = _on(Vector2(x + 1.5, -2.7))
				_k.at(b, _rng.range_f(-12, 12)).box(Vector3(0, -0.5, 0), Vector3(3.4, 0.7, 2.4), "planks_old")
				_k.tent(Vector3(0, 0.2, 0), 4.0, 3.0, 1.7, "shingle")
				_k.at(Vector3.ZERO)
				_k.piece("chimney", b + Vector3(0.9, 0.7, 0.2), 0.0, Vector3.ONE * 1.25)
				if n % 2 == 0:
					smoke_from.append(b + Vector3(0.9, 2.4, 0.2))
				x += _rng.range_f(5.4, 7.0)
				n += 1
			for p: Vector2 in [Vector2(_w * 0.3, _d + 1.4), Vector2(_w * 0.74, _d + 1.6)]:
				_k.piece("chimney", _on(p, -0.3), 14.0, Vector3.ONE * 0.9)
		"white_ring":
			for w: Dictionary in _bp.walls:         # the wagons, drawn across the road, tail to shaft
				var at: float = w["x"]
				for z: float in [-1.4, 0.9, 2.9, float(w["gap_to"]) + 1.0, float(w["gap_to"]) + 3.1]:
					if z < _d + 1.5 and (z < float(w["gap_from"]) - 0.5 or z > float(w["gap_to"]) + 0.3):
						_cart(Vector2(at + _rng.range_f(-0.2, 0.2), z), 90.0 + _rng.range_f(-7, 7))
			while x < _w * 0.6:
				_cart(Vector2(x, -1.2), _rng.range_f(-10, 10))
				_crates(Vector2(x + 2.4, -0.8), 2)
				x += 4.6
			_tent(Vector2(3.0, -3.6), 1.1, "canvas")
			_tent(Vector2(9.5, -3.8), 1.1, "hide")
			_barrels(Vector2(1.8, _d + 0.7), 3)
		"white_hill":
			_mounds.append({"at": Vector2(_w * 0.62, -7.5), "radius": 11.0, "high": 5.5})
			_k.at(_on(Vector2(_w * 0.62, -2.6), -0.1))   # the way into it
			for s: float in [-1.0, 1.0]:
				_k.box(Vector3(s * 1.15, 0, 0), Vector3(0.7, 2.3, 0.9), "stone_dark", "wall_top")
			_k.box(Vector3(0, 2.2, 0), Vector3(3.4, 0.6, 1.1), "stone_dark", "wall_top").box(Vector3(0, 0, -0.2), Vector3(1.7, 2.3, 0.3), "coal")
			_k.at(Vector3.ZERO)
			while x < _w:                            # what he shot, all of it, and kept
				var b: Vector3 = _on(Vector2(x, -0.7))
				_k.drum(b, 0.12, 0.09, 1.7, _t("wood"), "", 6)
				_skull(b + Vector3(0, 1.6, 0), 0.8)
				for s: float in [-1.0, 1.0]:
					_k.box_between(b + Vector3(s * 0.15, 1.9, 0), b + Vector3(s * 0.75, 2.45, 0), 0.07, 0.07, "bone")
					_k.box_between(b + Vector3(s * 0.75, 2.45, 0), b + Vector3(s * 0.62, 3.0, 0), 0.06, 0.06, "bone")
					_k.box_between(b + Vector3(s * 0.45, 2.17, 0), b + Vector3(s * 0.38, 2.65, 0), 0.05, 0.05, "bone")
				x += 3.4
		_:
			while x < _w + 1.0:
				if n % 3 == 1:                       # milestones, each a little lower in the snow than the last
					_k.at(_on(Vector2(x, -0.8), -0.15 - 0.05 * n), _rng.range_f(-12, 12))
					_k.piece("stele", Vector3.ZERO, 0.0, Vector3.ONE * 1.1)
					_k.at(Vector3.ZERO)
				else:
					_k.drum(_on(Vector2(x, -0.7)), 0.09, 0.07, _rng.range_f(1.8, 2.4), _t("wood"), "", 6)
					_k.box(_on(Vector2(x, -0.62), 1.6), Vector3(0.5, 0.12, 0.05), "canvas_red")
				x += 3.6
				n += 1
	if look_name != "white_ring":
		_rocks_along_north(5.0, 1.1)
	for i: int in 3:
		_bones(Vector2(_rng.range_f(3, _w - 3), _rng.pick([0.5, _d - 0.5])), 3)
	_remains(6)


## The Bastion, from its back door to the room at the top. Dressed stone, with the winter shut in.
func _dress_bastion() -> void:
	var high: float = 4.2 if look_name != "bastion_postern" else 3.4
	var x: float = -5.0
	while x < _w + 6.0:
		_k.box(Vector3(x + 1.28, 0, -2.2), Vector3(2.56, high, 0.9), "wall", "wall_top")
		if look_name in ["bastion_postern", "bastion_yard"]:
			_k.box(Vector3(x + 0.7, high, -2.1), Vector3(1.1, 0.6, 0.6), "wall", "wall_top")
		_icicles(Vector3(x, high - 0.1, -1.72), 2.5, 5, 1.3)
		if _rng.chance(0.35):                         # where water came down once
			_k.piece("shard_cluster", Vector3(x + 1.2, -0.1, -1.6), _rng.range_f(0, 360), Vector3.ONE * _rng.range_f(0.6, 1.0))
		x += 2.56
	_hearths()
	x = 2.0
	var n: int = 0
	while x < _w + 1.0:
		match look_name:
			"bastion_postern":
				if n % 3 == 0:
					_torch(Vector2(x, -0.8), 1.9)
				elif n % 3 == 1:
					_crates(Vector2(x, -0.9), 3)
				else:
					_k.piece("sack", _on(Vector2(x, -0.8)), 20.0, Vector3.ONE * 1.3)
					_barrels(Vector2(x + 0.7, -0.9), 2)
			"bastion_yard":
				_k.piece(["weapon_rack", "target", "banner_pole"][n % 3], _on(Vector2(x, -0.9)), 0.0, Vector3.ONE * 1.35)
				if n % 3 == 2:
					_torch(Vector2(x + 1.6, -0.9), 1.9)
			"bastion_gallery":
				_k.piece("plinth", Vector3(x, 0, -1.0), 0.0, Vector3.ONE * 1.15)
				if n % 4 != 2:                       # one of them has already gone
					_k.piece("figure", Vector3(x, 0.95, -1.0), 0.0, Vector3.ONE * 1.25, {"marble": "crystal", "bronze": "crystal", "wall": "crystal"})
				if n % 2 == 0:
					_brazier(Vector2(x + 2.0, -0.8))
			"bastion_kitchen":                       # ovens, all but one of them black
				_k.box(Vector3(x, 0, -1.3), Vector3(2.4, 1.7, 1.2), "brick", "wall_top").box(Vector3(x, 0.55, -0.72), Vector3(1.0, 0.75, 0.1), "coal")
				_k.box(Vector3(x, 1.7, -1.5), Vector3(0.9, 2.2, 0.7), "brick", "coal")
				if n == 1:
					_fire(Vector3(x, 0.75, -0.62), "torch", 0.5)
				elif n % 3 == 0:
					_k.piece("firewood", _on(Vector2(x + 1.9, -0.6)), 0.0, Vector3.ONE * 1.1)
				else:
					_k.piece("table", _on(Vector2(x + 2.0, -0.7)), 0.0, Vector3.ONE * 1.1)
			_:
				_k.box(Vector3(x, 0, -1.1), Vector3(1.15, 0.35, 1.0), "wall", "wall_top").drum(Vector3(x, 0.35, -1.1), 0.42, 0.38, 3.5, "wall", "", 10).box(Vector3(x, 3.85, -1.1), Vector3(1.1, 0.35, 1.0), "wall", "wall_top")
				_icicles(Vector3(x - 0.5, 3.8, -0.65), 1.0, 4, 0.9)
				if n % 2 == 1:
					_banner_on_wall(Vector3(x + 2.0, 3.4, -1.7))
				else:
					_brazier(Vector2(x + 2.0, -0.8))
		if n % 2 == 0:
			_k.box(Vector3(x + 1.0, 0, _d + 1.1), Vector3(_rng.range_f(1.2, 2.6), 0.5, 0.8), "wall", "wall_top")
		x += 4.2
		n += 1
	for w: Dictionary in _bp.walls:
		_stone_wall(w["x"], w["gap_from"], w["gap_to"])
	if look_name == "bastion_keep":                  # the door he had walled up, and his chair turned to it
		var s: Vector3 = Vector3(_w + 0.9, 0, _d * 0.5)
		_k.box(s + Vector3(0, 0, 0), Vector3(1.0, 3.6, 5.2), "wall", "wall_top")
		for i: int in 14:
			_k.box(s + Vector3(-0.56, 0.42 * (i / 2), -0.62 + 1.24 * (i % 2)), Vector3(0.16, 0.40, 1.18), "ashlar" if i % 3 else "stone_dark")
		_k.box(s + Vector3(-2.2, 0, 2.6), Vector3(1.0, 0.6, 1.1), "planks").box(s + Vector3(-2.65, 0.6, 2.6), Vector3(0.16, 1.5, 1.1), "planks")
		for z: float in [-3.4, 3.4]:
			_k.piece("shard_cluster", s + Vector3(-0.6, -0.1, z), 40.0, Vector3.ONE * 1.5)
	for i: int in 4:
		_rubble(Vector2(_rng.range_f(2, _w - 2), _d + 0.5), 4)
	_remains(9)
