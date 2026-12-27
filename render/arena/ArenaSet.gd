class_name ArenaSet extends RefCounted
## Dresses the battlefield. Each floor gets its own ground plan, edge and light, so you can tell them
## apart at a glance. Anything taller than a boot stays outside the lines: nobody is ever hidden, and
## nothing looks solid that you can walk through.

var _k: BlockKit = BlockKit.new()
var _rng: DeterministicStream
var _bp: FloorBlueprint
var _w: float
var _d: float


static func build(host: Node3D, bp: FloorBlueprint) -> Environment:
	var s: ArenaSet = ArenaSet.new()
	s._bp = bp
	s._w = bp.size.x
	s._d = bp.size.y
	s._rng = DeterministicStream.new(bp.floor_number * 77)
	var boss: bool = bp.mission_mode == "Boss"
	host.add_child(s._ground(boss))
	if boss:
		s._pit()
	elif not bp.walls.is_empty():
		s._palisade_line()
	else:
		s._mud_road()
	s._mud()
	s._entrance()
	s._woods(boss)
	host.add_child(s._k.node())
	return s._light(host, boss)


# ------------------------------------------------------------------ ground

static func _hash(x: int, z: int) -> float:
	return float(DeterministicStream._shr(DeterministicStream.mix(x * 7919 + z * 104729), 40)) / 16777216.0


## Smooth 0 to 1 noise, for large light and dark areas that hide the tile repeat.
static func _noise(x: float, z: float) -> float:
	var xi: int = floori(x)
	var zi: int = floori(z)
	var fx: float = smoothstep(0.0, 1.0, x - xi)
	var fz: float = smoothstep(0.0, 1.0, z - zi)
	return lerpf(lerpf(_hash(xi, zi), _hash(xi + 1, zi), fx), lerpf(_hash(xi, zi + 1), _hash(xi + 1, zi + 1), fx), fz)


func _shade(p: Vector2, boss: bool) -> float:
	var s: float = 0.80 + 0.28 * _noise(p.x / 3.4, p.y / 3.4) + 0.12 * _noise(p.x / 1.1 + 40.0, p.y / 1.1)
	# Darker towards the edges, so the eye stays where the fight is
	var out: float = maxf(maxf(-p.x, p.x - _w), maxf(-p.y, p.y - _d))
	s *= lerpf(1.0, 0.62, clampf(out / 7.0, 0.0, 1.0))
	if boss:
		var r: float = ((p - Vector2(_w * 0.54, _d * 0.5)) / Vector2(_w * 0.5, _d * 0.62)).length()
		s *= lerpf(1.10, 0.68, smoothstep(0.35, 1.1, r))
	return s


func _tile_at(p: Vector2, boss: bool) -> String:
	var n: float = _noise(p.x / 2.3 + 9.0, p.y / 2.3 + 5.0) + 0.35 * _noise(p.x / 0.9, p.y / 0.9 + 30.0)
	var out: float = maxf(maxf(-p.x, p.x - _w), maxf(-p.y, p.y - _d))
	if boss:
		return "grass" if out > 2.6 + n else "dirt" if n < 0.86 or out > 0.0 else "mud"
	if not _bp.walls.is_empty():
		# Meadow before the wall, trampled camp behind it
		var x: float = _bp.walls[0]["x"]
		if p.x < x:
			var road: float = absf(p.y - _d * 0.5 - sin(p.x * 0.35) * 0.8)
			return "path" if road < 1.0 + n * 0.5 else "dirt" if road < 1.9 + n * 1.1 else "grass"
		return "grass" if out > 1.2 + n else "dirt"
	var bend: float = absf(p.y - _d * 0.5 - sin(p.x * 0.30) * 1.1)
	return "path" if bend < 0.9 + n * 0.7 else "dirt" if bend < 3.0 + n * 1.8 else "grass"


## Half-metre cells, so the borders between earth, road and grass come out ragged, not ruled.
func _ground(boss: bool) -> MeshInstance3D:
	const C: float = 0.64
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var x0: int = floori(-14.0 / C)
	var x1: int = ceili((_w + 14.0) / C)
	var z0: int = floori(-13.0 / C)
	var z1: int = ceili((_d + 9.0) / C)
	for zi: int in range(z0, z1):
		for xi: int in range(x0, x1):
			var a: Vector2 = Vector2(xi, zi) * C
			var id: float = float(BlockKit.TILE[_tile_at(a + Vector2(C, C) / 2.0, boss)]) / 255.0
			for o: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
				var p: Vector2 = a + o * C
				# The half-texel nudge keeps a corner that falls on a tile edge inside its own tile
				st.set_uv((p + (Vector2(0.5, 0.5) - o) * 0.004) / BlockKit.METERS_PER_TILE)
				st.set_color(Color(id, clampf(_shade(p, boss), 0.0, 1.0), 0.0))
				st.add_vertex(Vector3(p.x, 0.0, p.y))
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = BlockKit.material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _mud() -> void:
	for i: int in _bp.mud.size():
		var m: Vector3 = _bp.mud[i]
		_k.patch(Vector2(m.x, m.y), m.z * 1.05, 0.020, "mud", 90 + i, 1.0)
		_k.patch(Vector2(m.x + 0.25, m.y - 0.15), m.z * 0.55, 0.026, "water", 95 + i, 0.72)
		_k.patch(Vector2(m.x - m.z * 0.55, m.y + m.z * 0.35), m.z * 0.22, 0.026, "water", 97 + i, 0.72)


func _entrance() -> void:
	var z: float = _d / 2.0
	_k.drum(Vector3(0.9, 0, z), 1.5, 1.45, 0.05, "wall", "flag", 12)
	_k.seal(Vector3(0.9, 0.056, z), 1.0, "rune", 0.6)


# ------------------------------------------------------------------ small things on the floor

func _bones(at: Vector2, n: int, spread: float) -> void:
	for i: int in n:
		var p: Vector2 = at + Vector2.from_angle(_rng.range_f(0, TAU)) * _rng.range_f(0.0, spread)
		_k.at(Vector3(p.x, 0.0, p.y), _rng.range_f(0, 180)).box(Vector3(0, 0.01, 0), Vector3(_rng.range_f(0.26, 0.5), 0.07, 0.08), "bone")
	_k.at(Vector3(at.x, 0, at.y), _rng.range_f(0, 90)).box(Vector3(0, 0.01, 0), Vector3(0.24, 0.2, 0.26), "bone")
	_k.at(Vector3.ZERO)


func _planks_down(at: Vector2, n: int) -> void:
	for i: int in n:
		_k.at(Vector3(at.x + _rng.range_f(-0.7, 0.7), 0, at.y + _rng.range_f(-0.5, 0.5)), _rng.range_f(0, 180)).box(Vector3(0, 0.005, 0), Vector3(_rng.range_f(0.7, 1.3), 0.05, 0.2), "planks")
	_k.at(Vector3.ZERO)


func _tufts(n: int, x_from: float, x_to: float) -> void:
	for i: int in n:
		var p: Vector3 = Vector3(_rng.range_f(x_from, x_to), 0, _rng.pick([_rng.range_f(0.2, 2.4), _rng.range_f(_d - 2.4, _d - 0.1)]))
		for j: int in 3:
			_k.drum(p + Vector3(_rng.range_f(-0.16, 0.16), 0, _rng.range_f(-0.1, 0.1)), 0.09, 0.0, _rng.range_f(0.18, 0.34), "leaf", "", 4)


func _ruts(z: float, x_from: float, x_to: float) -> void:
	var x: float = x_from
	while x < x_to:
		for s: float in [-0.42, 0.42]:
			var c: float = z + sin(x * 0.30) * 1.1 + s
			if _rng.chance(0.82):
				_k.at(Vector3(x, 0, c), -rad_to_deg(atan(cos(x * 0.30) * 0.33))).floor_rect(Rect2(-0.5, -0.09, 1.0, 0.18), 0.008, "mud", 1.15)
		x += 0.95
	_k.at(Vector3.ZERO)


## Stakes leaning toward the visitor.
func _stakes(at: Vector3, n: int, step: float) -> void:
	for i: int in n:
		var p: Vector3 = at + Vector3(i * step, 0, _rng.range_f(-0.12, 0.12))
		_k.drum(p, 0.13, 0.11, _rng.range_f(0.7, 1.0), "logs", "", 5)
		_k.drum(p + Vector3(0, 0.75, 0), 0.12, 0.0, 0.42, "logs", "", 5)


func _torch(p: Vector3) -> void:
	_k.drum(p, 0.11, 0.09, 1.7, "logs", "planks", 6)
	_k.drum(p + Vector3(0, 1.66, 0), 0.16, 0.24, 0.24, "iron", "coal", 7)
	_k.drum(p + Vector3(0, 1.88, 0), 0.17, 0.0, 0.42, "gold", "", 5, 1.0)


func _skull_post(p: Vector3, h: float) -> void:
	_k.drum(p, 0.15, 0.12, h, "logs", "planks", 6)
	_k.box(p + Vector3(0, h, 0), Vector3(0.42, 0.36, 0.40), "bone")
	for s: float in [-1.0, 1.0]:
		_k.box(p + Vector3(s * 0.10, h + 0.15, 0.20), Vector3(0.09, 0.09, 0.02), "coal")
		_k.drum(p + Vector3(s * 0.26, h + 0.24, 0), 0.07, 0.0, 0.42, "bone", "", 5)


func _banner(p: Vector3, h: float) -> void:
	_k.drum(p, 0.12, 0.10, h, "logs", "planks", 6)
	_k.box(p + Vector3(0, h - 0.24, 0.08), Vector3(1.1, 0.09, 0.09), "logs")
	_k.box(p + Vector3(0, h - 1.55, 0.12), Vector3(0.86, 1.32, 0.04), "canvas_red")
	_k.box(p + Vector3(0, h - 1.12, 0.15), Vector3(0.30, 0.34, 0.02), "bone")


func _campfire(p: Vector3) -> void:
	for i: int in 7:
		var a: float = TAU * i / 7.0
		_k.rock(p + Vector3(cos(a), 0, sin(a)) * 0.62, 0.2, 700 + i)
	_k.at(p, 20).box(Vector3.ZERO, Vector3(0.95, 0.16, 0.18), "logs").at(p, 100).box(Vector3(0, 0.08, 0), Vector3(0.95, 0.16, 0.18), "logs").at(Vector3.ZERO)
	_k.drum(p + Vector3(0, 0.12, 0), 0.3, 0.0, 0.8, "gold", "", 6, 1.0)
	_k.drum(p + Vector3(0.12, 0.1, 0.1), 0.2, 0.0, 0.5, "coal", "", 5, 1.0)


func _camp(x_from: float, x_to: float, z: float) -> void:
	var x: float = x_from
	var i: int = 0
	while x < x_to:
		match i % 4:
			0:
				_k.tent(Vector3(x + 0.6, 0, z), 2.7, 2.2, 1.9, "canvas" if i % 8 == 0 else "canvas_red")
				x += 3.4
			1:
				_k.box(Vector3(x, 0, z + 0.3), Vector3(0.9, 0.8, 0.8), "planks")
				_k.box(Vector3(x + 0.8, 0, z + 0.5), Vector3(0.6, 0.5, 0.6), "planks")
				_k.drum(Vector3(x + 0.1, 0.8, z + 0.3), 0.24, 0.24, 0.45, "logs", "hay", 7)
				x += 2.1
			2:
				_torch(Vector3(x, 0, z + 0.8))
				x += 1.5
			_:
				_k.drum(Vector3(x, 0, z), 0.42, 0.42, 0.9, "logs", "planks", 8)
				_k.drum(Vector3(x + 0.85, 0, z + 0.2), 0.36, 0.36, 0.75, "logs", "water", 8)
				x += 2.4
		i += 1


# ------------------------------------------------------------------ the three floors

## Floor 1: a cart road through a wet meadow, with a fence nobody has mended.
func _mud_road() -> void:
	_ruts(_d * 0.5, 2.6, _w + 8.0)
	_tufts(34, 0.5, _w - 0.5)
	var x: float = -3.0
	var i: int = 0
	while x < _w + 6.0:
		if i % 6 != 3:
			_k.drum(Vector3(x, 0, -0.55), 0.13, 0.11, 1.0, "logs", "planks", 6)
			if i % 6 != 2:
				_k.box(Vector3(x + 0.8, 0.35, -0.55), Vector3(1.6, 0.13, 0.08), "planks")
				_k.box(Vector3(x + 0.8, 0.70, -0.55), Vector3(1.6, 0.13, 0.08), "planks")
		else:
			_planks_down(Vector2(x + 0.6, -0.1), 3)
		x += 1.6
		i += 1
	# A cart that did not make it
	_k.at(Vector3(8.2, 0, -1.9), 14).box(Vector3(0, 0.45, 0), Vector3(2.2, 0.14, 1.2), "planks").box(Vector3(0, 0.55, -0.6), Vector3(2.2, 0.4, 0.1), "planks")
	_k.drum(Vector3(-0.6, 0.55, 0.0), 0.36, 0.36, 0.7, "hay", "hay", 7)
	for s: float in [-0.7, 0.7]:
		_k.box(Vector3(s, 0.02, 0.66), Vector3(0.72, 0.72, 0.1), "logs", "logs")
	_k.at(Vector3.ZERO)
	_banner(Vector3(_w - 3.0, 0, -0.9), 3.0)
	_skull_post(Vector3(_w - 5.0, 0, -0.8), 1.5)
	_camp(_w - 9.0, _w + 5.0, -3.4)
	_stakes(Vector3(_w - 8.6, 0, -0.9), 5, 0.6)
	_bones(Vector2(_w - 4.0, 2.0), 5, 0.8)
	_bones(Vector2(14.0, _d - 1.2), 3, 0.5)
	for j: int in 7:
		_k.rock(Vector3(_rng.range_f(0, _w), 0, _d + _rng.range_f(0.6, 1.8)), _rng.range_f(0.25, 0.6), 20 + j)


## Floor 2: open grass, then a wall of logs from side to side with one way through.
func _palisade_line() -> void:
	var wall_x: float = _bp.walls[0]["x"]
	_tufts(26, 0.5, wall_x - 1.0)
	for i: int in 6:
		_k.rock(Vector3(_rng.range_f(-1, wall_x - 2.0), 0, _rng.pick([-0.9, _d + 0.9]) + _rng.range_f(-0.3, 0.3)), _rng.range_f(0.4, 0.9), 40 + i)
	for w: Dictionary in _bp.walls:
		var x: float = w["x"]
		var g0: float = w["gap_from"]
		var g1: float = w["gap_to"]
		_k.at(Vector3(x, 0, g0), 90).palisade(Vector3.ZERO, g0 + 3.0, 1.75)
		_k.at(Vector3(x, 0, _d + 1.2), 90).palisade(Vector3.ZERO, _d + 1.2 - g1, 1.45)
		_k.at(Vector3.ZERO)
		# Trodden bare where everyone has to pass
		_k.patch(Vector2(x, (g0 + g1) / 2.0), (g1 - g0) * 0.62, 0.012, "mud", 31, 1.25)
		for z: float in [g0, g1]:
			# The near post is short, or it would hide whoever walks through behind it
			var far: bool = z == g0
			_k.drum(Vector3(x, 0, z), 0.34, 0.30, 2.3 if far else 1.0, "logs", "planks", 8)
			_skull_post(Vector3(x, 1.4 if far else 0.4, z), 0.9)
		_banner(Vector3(x - 0.45, 0, g0 - 2.2), 2.9)
		# Stakes that make the point on the outside
		for i: int in 5:
			var z: float = 0.6 + i * 0.7
			if z < g0 - 0.6:
				_k.drum(Vector3(x - 0.75, 0, z), 0.11, 0.0, 0.85, "logs", "", 5)
			if _d - z > g1 + 0.6:
				_k.drum(Vector3(x - 0.75, 0, _d - z), 0.11, 0.0, 0.85, "logs", "", 5)
	_k.palisade(Vector3(wall_x, 0, -1.0), _w + 1.5 - wall_x, 1.9)
	_k.palisade(Vector3(_w + 1.4, 0, -1.0), 0.4, 2.2)
	_camp(wall_x + 1.8, _w + 3.0, -2.9)
	_campfire(Vector3(_w - 2.0, 0, 0.55))
	_torch(Vector3(wall_x + 0.8, 0, 0.1))
	_torch(Vector3(_w - 0.4, 0, _d * 0.5 - 2.6))
	_bones(Vector2(_w - 5.0, 1.0), 6, 0.9)
	_planks_down(Vector2(wall_x + 2.6, _d - 0.9), 4)
	# Where they sleep, and what is left of supper
	for m: Vector3 in [Vector3(5.2, 2.0, 0.8), Vector3(7.0, 1.6, 0.7), Vector3(9.4, _d - 2.4, 0.9), Vector3(6.6, _d - 2.0, 0.7)]:
		_k.patch(Vector2(wall_x + m.x, m.y), m.z, 0.018, "hay", int(m.x * 10.0), 0.85)
	_k.patch(Vector2(_w - 4.2, _d * 0.5 + 0.6), 1.25, 0.018, "mud", 77, 0.75)
	_k.patch(Vector2(_w - 4.2, _d * 0.5 + 0.6), 0.55, 0.024, "coal", 78, 0.9)
	_bones(Vector2(_w - 5.8, _d * 0.5 + 1.6), 4, 0.6)
	_k.box(Vector3(wall_x + 5.0, 0, _d + 0.9), Vector3(0.8, 0.55, 0.7), "planks")
	_k.box(Vector3(wall_x + 5.9, 0, _d + 1.0), Vector3(0.6, 0.4, 0.6), "planks")


## Floor 3: a sunken ring of rock, torches, bones, and a seat for one.
func _pit() -> void:
	var c: Vector2 = Vector2(_w * 0.54, _d * 0.5)
	_k.patch(c, 5.6, 0.010, "mud", 5, 1.35)
	_k.patch(c + Vector2(0.4, 0.2), 3.1, 0.016, "dirt", 6, 0.92)
	for i: int in 26:
		var x: float = -1.2 + i * (_w + 2.6) / 25.0
		var lift: float = 0.9 + 0.5 * _noise(x * 0.7, 3.0)
		_k.rock(Vector3(x, 0, -0.95 + 0.25 * sin(i * 2.1)), lift, 500 + i)
		if i % 3 == 0:
			_k.rock(Vector3(x, 0, _d + 1.1), 0.55, 560 + i)
	for i: int in 11:
		_k.rock(Vector3(_w + 1.0, 0, -0.6 + i * (_d + 1.2) / 10.0), 0.95, 600 + i)
	for x: float in [4.2, 9.4, 14.6, 19.8]:
		_torch(Vector3(x, 0, 0.05))
	for x: float in [6.8, 17.2]:
		_skull_post(Vector3(x, 0, -0.1), 1.9)
	for x: float in [12.0, _w - 1.6]:
		_banner(Vector3(x, 0, -0.5), 3.3)
	# The seat, made of doors
	var s: Vector3 = Vector3(_w - 0.6, 0, _d * 0.5)
	_k.drum(s, 1.7, 1.55, 0.3, "cliff", "cobble", 9)
	_k.box(s + Vector3(0.1, 0.3, 0), Vector3(1.0, 0.55, 1.3), "planks", "canvas_red")
	_k.box(s + Vector3(0.65, 0.3, 0), Vector3(0.24, 2.2, 1.5), "planks")
	for z: float in [-0.75, 0.75]:
		_k.drum(s + Vector3(0.65, 0.3, z), 0.12, 0.0, 2.7, "bone", "", 6)
	for i: int in 6:
		_bones(Vector2(_rng.range_f(4, _w - 3), _rng.pick([_rng.range_f(0.9, 2.4), _rng.range_f(_d - 2.4, _d - 0.8)])), 4, 0.8)
	_bones(Vector2(_w - 2.6, _d * 0.5 + 2.0), 8, 1.1)
	_planks_down(Vector2(5.4, _d - 1.6), 5)


# ------------------------------------------------------------------ around it

func _woods(boss: bool) -> void:
	for i: int in 46:
		var p: Vector2 = Vector2(_rng.range_f(-13, _w + 13), _rng.range_f(-12, _d + 8))
		var side: float = maxf(-p.x, p.x - _w)
		if p.y < -4.9 or (side > 2.6 and p.y < _d + 1.0):
			_k.pine(Vector3(p.x, 0, p.y), _rng.range_f(2.8, 4.8))
		elif side > 2.0 and boss:
			_k.rock(Vector3(p.x, 0, p.y), _rng.range_f(0.6, 1.3), 800 + i)


func _light(host: Node3D, boss: bool) -> Environment:
	var camp: bool = not _bp.walls.is_empty()
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -52, 0) if boss else Vector3(-42, 46, 0) if camp else Vector3(-50, -36, 0)
	sun.light_color = Color("ffc49c") if boss else Color("ffd9a6") if camp else Color("fff0d8")
	sun.light_energy = 1.0 if boss else 1.25
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	host.add_child(sun)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("33283a") if boss else Color("6d7a6c") if camp else Color("7d918b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9aa0c4") if boss else Color("a7aebf") if camp else Color("b4c4cc")
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = env.background_color
	env.fog_depth_begin = 29.0
	env.fog_depth_end = 46.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	host.add_child(we)
	if boss:
		for x: float in [6.8, 17.2]:
			var l: OmniLight3D = OmniLight3D.new()
			l.position = Vector3(x, 2.2, 1.0)
			l.light_color = Color("ff9a45")
			l.omni_range = 7.0
			l.light_energy = 1.7
			host.add_child(l)
	return env
