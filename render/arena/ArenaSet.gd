class_name ArenaSet extends RefCounted
## Builds the place a fight happens in: ground with banks and ditches, props, trees, torchlight and mist.
## What a floor looks like comes from data/arena_looks.json; each look names one of the _dress_ functions
## at the bottom. The field itself is always flat and clear, and anything taller than a boot stays outside
## its lines, so nobody is hidden and nothing looks solid that you can walk through.

const MARGIN: Vector4 = Vector4(25.0, 18.0, 25.0, 14.0)    # west, north, east, south, in metres beyond the field
const CELL: float = 0.64
const MAP_STEP: float = 0.36                               # metres per texel of the area map
const LIGHT_STEP: float = 0.5
const DOODAD: Dictionary = {"grass_a": 0, "grass_b": 1, "grass_c": 2, "dry_a": 3, "dry_b": 4, "flower_white": 5, "flower_red": 6, "reeds": 7,
	"fern": 8, "stones": 9, "skull": 10, "ribs": 11, "arrows": 12, "sword": 13, "shield": 14, "mushrooms": 15, "crow_up": 16, "crow_down": 17,
	"crow_stand": 18, "helmet": 19, "candles": 20, "twigs": 21, "stones_b": 22, "arrows_b": 23}

var look_name: String
var look: Dictionary
var world: Dictionary = {}                  # what the account's own world makes of this floor, see TowerWorld. {} in old accounts
var light: Dictionary
var env: Environment
var fires: Array[Dictionary] = []           # {at, size, kind: "torch" | "camp" | "brazier"}: the view animates the flames
var crows: Array[Vector3] = []              # where crows sit until something loud happens
var shadow_lean: Vector2                    # where the top of a one metre tall thing falls
var smoke_from: Array[Vector3] = []

var _small: MultiMesh
var _first_crow: int = 0

var _k: BlockKit = BlockKit.new()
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
var _materials: Array[ShaderMaterial] = []
var _light_map: ImageTexture
var _tiles: Texture2D


static func build(host: Node3D, bp: FloorBlueprint, hour: float, from: Dictionary = {}) -> ArenaSet:
	var s: ArenaSet = ArenaSet.new()
	s._bp = bp
	s.world = from
	s._w = bp.size.x
	s._d = bp.size.y
	s._area = Rect2(-MARGIN.x, -MARGIN.y, s._w + MARGIN.x + MARGIN.z, s._d + MARGIN.y + MARGIN.w)
	s._rng = DeterministicStream.new(bp.floor_number * 77 + bp.walls.size() + int(from.get("scatter", 0)))
	s._coarse.seed = bp.floor_number * 13 + int(from.get("scatter", 0)) % 9973
	s._coarse.frequency = 0.17
	s._fine.seed = bp.floor_number * 31
	s._fine.frequency = 0.62
	s.look_name = ArenaLooks.name_for(bp)
	s.look = ArenaLooks.look_for(bp)
	s.light = ArenaLooks.light_at(s.look, 1.0 if bool(from.get("night", false)) else hour, from)
	s._tiles = load("res://assets/arena_tiles.png")
	s.call("_dress_" + str(s.look["builder"]))
	s._beyond()
	s._mud()
	s._arrival()
	s._light_map = s._bake_lights()
	host.add_child(s._ground())
	host.add_child(s._props())
	host.add_child(s._small_things())
	host.add_child(s._mist())
	if not from.is_empty():
		host.add_child(TowerScenery.air(s))
	s._lights(host)
	return s


## 0.8 to 1.2 or so, from the view: every fire breathes together, which costs one uniform.
func set_flicker(v: float) -> void:
	for m: ShaderMaterial in _materials:
		m.set_shader_parameter("flicker", v)


## Where the fight is. The ground beyond it falls into shade, so the eye stays with the people.
func set_focus(at: Vector3, distance: float) -> void:
	_materials[0].set_shader_parameter("focus", Vector3(at.x, at.z, distance * 0.36))


## The average colour of a tile, for calming the ground under the fighters.
func _mean(tile: String) -> Color:
	var img: Image = _tiles.get_image()
	if img.is_compressed():
		img.decompress()
	var id: int = BlockKit.tile_id(tile)
	var sum: Color = Color(0, 0, 0)
	for y: int in range(0, 32, 2):
		for x: int in range(0, 32, 2):
			sum += img.get_pixel(id % 8 * 32 + x, floori(id / 8.0) * 32 + y).srgb_to_linear()
	return Color(sum.r / 256.0, sum.g / 256.0, sum.b / 256.0).linear_to_srgb()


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


func _ground() -> MeshInstance3D:
	var cols: int = ceili(_area.size.x / MAP_STEP)
	var rows: int = ceili(_area.size.y / MAP_STEP)
	var img: Image = Image.create(cols, rows, false, Image.FORMAT_RGBA8)
	for z: int in rows:
		for x: int in cols:
			var p: Vector2 = _area.position + Vector2(x + 0.5, z + 0.5) * MAP_STEP
			var c: Vector3 = _cover(p)
			var h: float = height(p)
			# Dark in the ditches and at the foot of a bank, and darker the farther from the fight
			var bank: float = maxf(0.0, maxf(height(p + Vector2(0, -1.1)), maxf(height(p + Vector2(1.1, 0)), height(p + Vector2(-1.1, 0)))) - h)
			var s: float = 0.90 + 0.13 * _coarse.get_noise_2d(p.x * 0.8 + 50.0, p.y * 0.8) - minf(bank * 0.26, 0.32) - clampf(-h * 0.20, 0.0, 0.32)
			s *= lerpf(1.0, 0.58, clampf((_outside(p) - 0.5) / 8.0, 0.0, 1.0))
			img.set_pixel(x, z, Color(c.x, c.y, c.z, clampf(s, 0.0, 1.0)))
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fine near the field, coarse where it is only background
	var xs: PackedFloat32Array = _rows(_area.position.x, _area.end.x, -9.0, _w + 9.0)
	var zs: PackedFloat32Array = _rows(_area.position.y, _area.end.y, -7.0, _d + 5.0)
	var nx: int = xs.size() - 1
	var nz: int = zs.size() - 1
	var points: Array[Vector3] = []
	for z: float in zs:
		for x: float in xs:
			points.append(_on(Vector2(x, z)))
	for z: int in nz:
		for x: int in nx:
			var a: Vector3 = points[z * (nx + 1) + x]
			var b: Vector3 = points[z * (nx + 1) + x + 1]
			var c: Vector3 = points[(z + 1) * (nx + 1) + x]
			var d: Vector3 = points[(z + 1) * (nx + 1) + x + 1]
			for tri: Array in ([[a, b, d], [a, d, c]] if absf(a.y - d.y) < absf(b.y - c.y) else [[a, b, c], [b, d, c]]):
				st.set_normal(((tri[2] as Vector3) - tri[0]).cross((tri[1] as Vector3) - tri[0]).normalized())
				for v: Vector3 in tri:
					st.add_vertex(v)
	var m: ShaderMaterial = _shader("arena_ground")
	m.set_shader_parameter("tiles", _tiles)
	m.set_shader_parameter("area_map", ImageTexture.create_from_image(img))
	m.set_shader_parameter("noise", load("res://assets/noise.png"))
	for part: String in ["earth", "path", "grass", "wet", "rock"]:
		m.set_shader_parameter("tile_" + part, float(BlockKit.tile_id(_t(part))))
	for part: String in ["earth", "path", "grass", "wet"]:
		m.set_shader_parameter("mean_" + part, _mean(_t(part)))
	m.set_shader_parameter("field", Vector2(_w, _d))
	m.set_shader_parameter("sky", light["sky"])
	m.set_shader_parameter("deep", world["water"] if not world.is_empty() else Color("1d3644").lerp((light["sky"] as Color).darkened(0.75), 0.4))
	if not world.is_empty():
		for part: String in ["grass", "soil", "rock"]:
			m.set_shader_parameter("dye_" + part, _dye(part))
		m.set_shader_parameter("cover", world["cover"])
	var node: MeshInstance3D = MeshInstance3D.new()
	st.index()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _rows(from: float, to: float, near_from: float, near_to: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = [from]
	while out[-1] < to:
		out.append(minf(to, out[-1] + (CELL if out[-1] > near_from - CELL and out[-1] < near_to else CELL * 2.0)))
	return out


## Indoors the walls are the enemy's own, and the world shows only at the edges.
func _dye(part: String) -> Color:
	var c: Color = world["ground"][part]
	c.a = 0.25 if look_name == "warlord_hall" else {"grass": 0.78, "soil": 0.62, "rock": 0.62, "leaf": 0.85}[part]
	return c


func _shader(file: String) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/%s.gdshader" % file)
	m.set_shader_parameter("light_map", _light_map)
	m.set_shader_parameter("area", Vector4(_area.position.x, _area.position.y, _area.size.x, _area.size.y))
	_materials.append(m)
	return m


func _props() -> MeshInstance3D:
	var node: MeshInstance3D = _k.node()
	var m: ShaderMaterial = _shader("arena_props")
	m.set_shader_parameter("tiles", _tiles)
	m.set_shader_parameter("rim", (light["sun_color"] as Color) * 0.10)
	if not world.is_empty():
		for part: Array in [["leaf", "tree"], ["rock", "rock"], ["grass", "grass"]]:
			m.set_shader_parameter("dye_" + str(part[0]), _dye(part[0]))
			m.set_shader_parameter("tile_" + str(part[0]), float(BlockKit.tile_id(_t(part[1]))))
		m.set_shader_parameter("cover", world["cover"])
	node.material_override = m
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
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Quality.follow(node, "mist")
	return node


# ------------------------------------------------------------------ small upright things

func _doodad(what: String, at: Vector2, size: float = 1.0, tint: Color = Color.WHITE) -> void:
	_doodads.append({"cell": DOODAD[what], "at": _on(at, -0.03), "size": size, "tint": tint,
		"bend": 1.0 if what.begins_with("grass") or what.begins_with("dry") or what.begins_with("flower") or what in ["reeds", "fern", "twigs"] else 0.0})


func _grow() -> void:
	var dry: bool = _t("grass") == "turf_dry"
	var night: Color = Color("7fb0b0") if _t("grass") == "turf_night" else Color.WHITE
	if not world.is_empty():
		var g: Color = (world["ground"]["grass"] as Color).lerp(world["cover"], (world["cover"] as Color).a * 0.8)
		night = Color.WHITE.lerp(g * 1.9, 0.62)          # the drawn blades are green, and this pulls them to the world's colour
		night.a = 1.0
	var sorts: Array = ["dry_a", "dry_b", "dry_a", "twigs"] if dry else ["grass_a", "grass_b", "grass_c", "grass_b", "flower_white", "fern", "flower_red"]
	for i: int in 1500:
		var p: Vector2 = Vector2(_rng.range_f(-9.0, _w + 9.0), _rng.range_f(-7.0, _d + 4.0)) if i < 900 \
			else Vector2(_rng.range_f(-20.0, _w + 20.0), _rng.range_f(-13.0, _d + 9.0))
		var c: Vector3 = _cover(p)
		var inside: bool = _outside(p) < 0.0
		if absf(height(p + Vector2(0, 0.5)) - height(p)) > 0.25:
			continue
		if c.z > 0.40:
			if c.z < 0.66 and _rng.chance(0.8 if not inside else 0.12):
				_doodad("reeds", p, _rng.range_f(0.75, 1.0) if not inside else 0.6, night)
			continue
		if c.y > 0.56:
			# Thick along the borders, thin where people stand
			if _rng.chance(0.30 if inside else 0.85):
				_doodad(_rng.pick(sorts), p, _rng.range_f(0.6, 0.85) if inside else _rng.range_f(0.85, 1.35), night * _rng.range_f(0.85, 1.1))
		elif _rng.chance(0.10):
			_doodad(_rng.pick(["stones", "stones_b", "stones"]), p, _rng.range_f(0.35, 0.6) if inside else _rng.range_f(0.5, 0.9), Color(0.9, 0.86, 0.82))


func _small_things() -> MultiMeshInstance3D:
	_grow()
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
	_k.drum(p, 1.55, 1.45, 0.06, _t("rock"), "flag", 12)
	for i: int in 6:
		var a: float = TAU * (i + 0.5) / 6.0
		_k.at(p + Vector3(cos(a), 0, sin(a)) * 1.42, -rad_to_deg(a)).box(Vector3.ZERO, Vector3(0.34, 0.16, 0.46), "wall", "wall_top")
	_k.at(Vector3.ZERO).seal(p + Vector3(0, 0.068, 0), 1.0, "rune", 0.55)


# ------------------------------------------------------------------ props

func _fire(at: Vector3, kind: String, size: float) -> void:
	fires.append({"at": at, "kind": kind, "size": size})


func _torch(p: Vector2, h: float = 1.7) -> void:
	var b: Vector3 = _on(p)
	_k.drum(b, 0.11, 0.09, h, _t("wood"), "planks", 6)
	_k.drum(b + Vector3(0, h - 0.04, 0), 0.15, 0.24, 0.24, "iron", "coal", 7, 0.4)
	_fire(b + Vector3(0, h + 0.14, 0), "torch", 0.62)


func _brazier(p: Vector2) -> void:
	var b: Vector3 = _on(p)
	for i: int in 3:
		var a: float = TAU * i / 3.0 + 0.5
		_k.drum(b + Vector3(cos(a), 0, sin(a)) * 0.34, 0.06, 0.05, 0.8, "iron", "", 4)
	_k.drum(b + Vector3(0, 0.62, 0), 0.32, 0.56, 0.34, "iron", "coal", 9, 0.9)
	_fire(b + Vector3(0, 0.92, 0), "brazier", 0.95)


func _campfire(p: Vector2) -> void:
	var b: Vector3 = _on(p)
	for i: int in 8:
		var a: float = TAU * i / 8.0
		_k.rock(b + Vector3(cos(a), 0, sin(a)) * 0.66, 0.2, 700 + i)
	for y: float in [20.0, 80.0, 140.0]:
		_k.at(b, y).box(Vector3(0, 0.06, 0), Vector3(1.05, 0.15, 0.17), _t("wood"), _t("wood"))
	_k.at(Vector3.ZERO).drum(b, 0.45, 0.2, 0.12, "coal", "coal", 7, 1.0)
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
	if p.y > -0.4 and p.y < _d + 0.4 and p.x > -1.0 and p.x < _w + 1.0:
		return
	var b: Vector3 = _on(p, -0.1)
	if not world.is_empty() and str(world["tree"]) != "pine":
		TowerScenery.tree(self, _k, b, h, str(world["tree"]))
		return
	var lean: Vector3 = Vector3(_rng.range_f(-0.06, 0.06), 0, _rng.range_f(-0.06, 0.06)) * h
	_k.drum(b, 0.20, 0.14, h * 0.32, "logs_old", "", 6)
	for i: int in 4:
		var k: float = i / 4.0
		var r: float = h * (0.29 - 0.17 * k) * _rng.range_f(0.9, 1.08)
		_k.sway = 0.10 * k
		_k.at(b + lean * k + Vector3(0, h * (0.20 + 0.20 * i), 0), _rng.range_f(0, 90)).drum(Vector3.ZERO, r, r * 0.30 if i < 3 else 0.0, h * 0.29, _t("tree"), _t("tree"), 8)
	_k.sway = 0.0
	_k.at(Vector3.ZERO)


func _dead_tree(p: Vector2, h: float) -> void:
	var b: Vector3 = _on(p, -0.1)
	_k.drum(b, 0.24, 0.13, h * 0.6, "logs_old", "logs_old", 6)
	_limb(b + Vector3(0, h * 0.55, 0), Vector3(0.35, 1, 0.1), h * 0.45, 0.12, 2)
	_limb(b + Vector3(0, h * 0.45, 0), Vector3(-0.8, 0.8, 0.0), h * 0.40, 0.10, 2)
	_limb(b + Vector3(0, h * 0.35, 0), Vector3(0.9, 0.5, 0.2), h * 0.26, 0.08, 1)
	if _rng.chance(0.7):
		crows.append(b + Vector3(-0.30 * h, h * 0.74, 0.1))


func _limb(from: Vector3, dir: Vector3, length: float, r: float, more: int) -> void:
	var d: Vector3 = dir.normalized()
	var x: Vector3 = d.cross(Vector3.FORWARD).normalized()
	var z: Vector3 = x.cross(d)
	_k._turn = Transform3D(Basis(x, d, z), from)
	_k.drum(Vector3.ZERO, r, r * 0.45, length, "logs_old", "", 5)
	_k.at(Vector3.ZERO)
	if more > 0:
		for s: float in [-0.55, 0.6]:
			_limb(from + d * length * 0.72, (d + x * s + Vector3(0, 0.25, 0)), length * 0.55, r * 0.55, more - 1)


func _bush(p: Vector2, s: float) -> void:
	_k.sway = 0.06
	for i: int in 3:
		var o: Vector2 = Vector2(_rng.range_f(-0.5, 0.5), _rng.range_f(-0.3, 0.3)) * s
		_k.at(_on(p + o, -0.05), _rng.range_f(0, 90)).drum(Vector3.ZERO, s * 0.52, s * 0.22, s * _rng.range_f(0.5, 0.75), _t("tree"), _t("tree"), 7)
	_k.sway = 0.0
	_k.at(Vector3.ZERO)


## Boulders of the place's own rock.
func _boulder(p: Vector2, s: float) -> void:
	var b: Vector3 = _on(p, -0.08)
	_k.at(b, _rng.range_f(0, 180)).drum(Vector3.ZERO, s, s * _rng.range_f(0.62, 0.8), s * 0.5, _t("rock"), _t("rock"), 6)
	_k.drum(Vector3(s * 0.05, s * 0.5, 0), s * 0.72, s * _rng.range_f(0.28, 0.45), s * _rng.range_f(0.25, 0.5), _t("rock"), _t("grass") if _rng.chance(0.5) else _t("rock"), 6)
	_k.at(Vector3.ZERO)


func _fence(from: float, to: float, z: float) -> void:
	var x: float = from
	var i: int = 0
	while x < to:
		var b: Vector3 = _on(Vector2(x, z))
		if i % 6 != 3:
			_k.at(b, _rng.range_f(-8, 8)).drum(Vector3.ZERO, 0.12, 0.10, _rng.range_f(0.85, 1.1), "logs_old", "planks_old", 6)
			if i % 6 != 2:
				var e: Vector3 = _on(Vector2(x + 1.6, z))
				var yaw: float = rad_to_deg(asin(clampf((e.y - b.y) / 1.7, -1, 1)))
				for y: float in [0.38, 0.72]:
					_k._turn = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(yaw + _rng.range_f(-3, 3))), b + Vector3(0, y, 0.10))
					_k.box(Vector3(0.8, 0, 0), Vector3(1.7, 0.13, 0.07), "planks_old")
		else:
			_planks_down(Vector2(x + 0.6, z + 0.3), 3)
		x += 1.6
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
	var b: Vector3 = _on(p)
	_k.at(b, _rng.range_f(-14, 14))
	_k.tent(Vector3.ZERO, 2.7 * s, 2.3 * s, 1.95 * s, tile)
	_k.quad(Vector3(-1.2 * s, 0, -0.9 * s), Vector3(0, 1.8 * s, -0.9 * s), Vector3(0, 1.8 * s, -0.9 * s), Vector3(1.2 * s, 0, -0.9 * s), "coal",
		[Vector2(0, 1), Vector2(0.5, 0), Vector2(0.5, 0), Vector2(1, 1)], 0.25, 0.10)
	for x: float in [-1.0, 1.0]:
		_k._turn = Transform3D(Basis(Vector3.UP, 0.0) * Basis(Vector3(0, 0, 1), x * 0.60), b + Vector3(x * 1.36 * s, 0, 1.16 * s))
		_k.drum(Vector3.ZERO, 0.07, 0.05, 2.75 * s, _t("wood"), "", 5)
	_k.at(Vector3.ZERO)
	_wear(p + Vector2(0, 1.4), 1.6, "earth")


func _crates(p: Vector2, n: int) -> void:
	for i: int in n:
		var s: float = _rng.range_f(0.5, 0.85)
		var o: Vector2 = Vector2(i * 0.82 - n * 0.4, _rng.range_f(-0.25, 0.25))
		_k.at(_on(p + o), _rng.range_f(-20, 20)).box(Vector3.ZERO, Vector3(s, s * 0.9, s), "planks", "planks_old")
		if i == 1:
			_k.box(Vector3(-0.1, s * 0.9, 0), Vector3(0.5, 0.42, 0.5), "planks_old", "planks")
	_k.at(Vector3.ZERO)


func _barrels(p: Vector2, n: int) -> void:
	for i: int in n:
		var b: Vector3 = _on(p + Vector2(i * 0.78, 0.22 * (i % 2)))
		_k.drum(b, 0.30, 0.38, 0.42, "planks", "", 9).drum(b + Vector3(0, 0.42, 0), 0.38, 0.30, 0.42, "planks", "water" if i == 1 else "planks_old", 9)
		_k.drum(b + Vector3(0, 0.36, 0), 0.40, 0.40, 0.09, "iron", "", 9)


func _cart(p: Vector2, yaw: float) -> void:
	_k.at(_on(p), yaw)
	_k.box(Vector3(0, 0.50, 0), Vector3(2.3, 0.12, 1.2), "planks_old").box(Vector3(0, 0.62, -0.58), Vector3(2.3, 0.42, 0.08), "planks")
	_k.box(Vector3(-1.12, 0.62, 0), Vector3(0.08, 0.42, 1.2), "planks").box(Vector3(1.75, 0.50, -0.3), Vector3(1.4, 0.10, 0.10), _t("wood")).box(Vector3(1.75, 0.50, 0.3), Vector3(1.4, 0.10, 0.10), _t("wood"))
	_k.drum(Vector3(-0.5, 0.62, -0.05), 0.42, 0.36, 0.55, "hay", "hay", 7)
	for x: float in [-0.7]:
		for z: float in [-0.70, 0.70]:
			_wheel(Vector3(x, 0.42, z), 0.46)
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
		_k.at(_on(o, -0.04), _rng.range_f(0, 90)).box(Vector3.ZERO, Vector3(s * 1.3, s * 0.8, s), "wall", "wall_top")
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
	for i: int in 24:
		_wear(Vector2(1.2 + i * (_w - 1.0) / 23.0, _d * 0.5), 1.7, "path", 1.0)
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


func _banner_on_wall(b: Vector3) -> void:
	_k.box(b, Vector3(1.6, 0.1, 0.1), _t("wood"))
	_k.quad(b + Vector3(-0.65, -1.2, 0.08), b + Vector3(-0.65, 0, 0.08), b + Vector3(0.65, 0, 0.08), b + Vector3(0.65, -1.2, 0.08), "carpet",
		[Vector2(0, 1.2), Vector2.ZERO, Vector2(1.3, 0), Vector2(1.3, 1.2)], 0.9, 1.0)
	_k.sway = 0.25
	_k.quad(b + Vector3(-0.5, -2.3, 0.08), b + Vector3(-0.65, -1.2, 0.08), b + Vector3(0.65, -1.2, 0.08), b + Vector3(0.2, -2.5, 0.08), "carpet",
		[Vector2(0, 2.3), Vector2(0, 1.2), Vector2(1.3, 1.2), Vector2(1.0, 2.5)], 0.75, 0.9)
	_k.sway = 0.0
	_k.box(b + Vector3(0, -1.1, 0.10), Vector3(0.42, 0.42, 0.03), "bone")
