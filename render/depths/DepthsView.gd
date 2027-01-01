class_name DepthsView extends SubViewportContainer
## The dark in the Promotion Chamber. Black water, and on it the places somebody remembers, drawn in chalk. Only people are whole.
## It shows what core/hero/Depths.gd says is there. The light belongs to the Master: DepthsPlay moves it.

const APART: float = 9.0                    # metres from one room to the next
const WALKS: float = 3.6                    # metres a second
const SHADE: Color = Color(0.10, 0.10, 0.16)
const BODIES: Array = [["body_robe", "head_hood"], ["body_tunic", "head_bald"], ["body_leather", "head_beard"], ["body_tunic", "head_bandana"], ["body_robe", "head_topknot"]]

var rooms: Array = []
var visual: Dictionary = {}
var star: int = 1
var room: int = 0
var hurt: float = 0.0                       # 0 to 1, how badly it goes
var light_at: Vector3 = Vector3(-2.0, 0, 0)     # on the floor, where the Master holds it
var lit: float = 1.0                        # 0 when a shade has put it out
var shades: Array[Vector3] = []             # where they are, on the floor
var found: float = 0.0                      # 0 to 1: how much of what was real can be seen
var keepsake: Vector3 = Vector3.ZERO        # and where it is
var friend_fades: float = 0.0
var camera: Camera3D

var _view: SubViewport
var _below: SubViewport
var _from_below: Camera3D
var _people: LiveFigures
var _chalk: ShaderMaterial
var _floor: ShaderMaterial
var _sets: Array[MeshInstance3D] = []
var _lamp: OmniLight3D
var _own: OmniLight3D
var _glint: MeshInstance3D
var _came: PackedFloat32Array = []           # how much of each shade is there yet
var _went: Array[Vector3] = []              # where each was a moment ago
var _flame: MeshInstance3D
var _hero: Vector3 = Vector3(-6.0, 0, 0)
var _act: String = ""
var _act_t: float = 0.0
var _other_act: String = ""
var _other_t: float = 0.0
var _t: float = 0.0
var _rings: Array[Vector4] = [Vector4(0, 0, 9, 0), Vector4(0, 0, 9, 0), Vector4(0, 0, 9, 0), Vector4(0, 0, 9, 0)]
var _next_ring: int = 0


static func make(trial: Dictionary) -> DepthsView:
	var v: DepthsView = DepthsView.new()
	v.rooms = trial["rooms"]
	v.visual = trial["visual"]
	v.star = int(trial["star"]) - int(bool(trial["success"]))
	return v


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.007, 0.014)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a5a86")
	env.ambient_light_energy = 0.35
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	_view.add_child(we)
	camera = Camera3D.new()
	camera.fov = 34.0
	camera.cull_mask = 3
	_view.add_child(camera)
	_chalk = ShaderMaterial.new()
	_chalk.shader = preload("res://render/shaders/depths_line.gdshader")
	_floor = ShaderMaterial.new()
	_floor.shader = preload("res://render/shaders/depths_floor.gdshader")
	# The same place seen from under the water. The floor itself is not in it, or there would be nothing else
	_below = SubViewport.new()
	_below.size = Vector2i(480, 270)
	_below.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var aside: Node = Node.new()             # a container draws every picture that hangs right under it
	add_child(aside)
	aside.add_child(_below)
	_below.world_3d = _view.find_world_3d()
	_from_below = Camera3D.new()
	_from_below.fov = camera.fov
	_from_below.cull_mask = 1
	_below.add_child(_from_below)
	_floor.set_shader_parameter("below", _below.get_texture())
	var water: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(160, 60)
	water.mesh = plane
	water.position = Vector3(APART * 2.0, 0, -14)
	water.material_override = _floor
	water.layers = 2
	_view.add_child(water)
	for i: int in rooms.size():
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = _drawn(str(rooms[i]["props"]))
		m.material_override = _chalk
		m.position = Vector3(APART * i, 0, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_view.add_child(m)
		_sets.append(m)
	_people = LiveFigures.new()
	_view.add_child(_people)
	_people.fit_to_pitch(10.0)
	_lamp = _light(Color("d6e6ff"), 4.6)
	_own = _light(Color("b9b6ff"), 3.4)
	_glint = _glow_ball(Color(1.0, 0.78, 0.36), 0.42)
	_flame = _glow_ball(Color(0.80, 0.90, 1.0), 0.62)
	_place_camera(1000.0)


func _light(c: Color, reach: float) -> OmniLight3D:
	var l: OmniLight3D = OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.light_energy = 1.0
	_view.add_child(l)
	return l


## A soft round light that always faces the camera.
func _glow_ball(c: Color, size: float) -> MeshInstance3D:
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color(c, 1.0), Color(c, 0.35), Color(c, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = tex
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = quad
	m.material_override = mat
	m.visible = false
	_view.add_child(m)
	return m


# ------------------------------------------------------------------ what happens

func enter(i: int) -> void:
	room = i
	friend_fades = 0.0


## The middle of the room they are in or going to.
func middle() -> Vector3:
	return Vector3(APART * room, 0, 0)


func there() -> bool:
	return absf(_hero.x - _stand().x) < 0.1


## One heartbeat over the water.
func beat(strong: float) -> void:
	_rings[_next_ring] = Vector4(_hero.x, _hero.z, 0.0, strong)
	_next_ring = (_next_ring + 1) % _rings.size()


## One exchange with whatever is in there: well, or badly.
func blow(well: bool) -> void:
	var swing: String = "shoot" if visual["main"] in ["main_bow", "main_crossbow"] else "cast" if visual["main"] in ["main_staff", "main_wand"] else "weapon_swing"
	_act = swing if well else "hit"
	_act_t = 0.0 if well else -0.22
	_other_act = "hit" if well else swing
	_other_t = -0.22 if well else 0.0


## Where on the floor a point of the picture is.
func floor_at(screen: Vector2) -> Vector3:
	var p: Vector2 = screen * Vector2(_view.size) / size.max(Vector2.ONE)
	var from: Vector3 = camera.project_ray_origin(p)
	var way: Vector3 = camera.project_ray_normal(p)
	if way.y > -0.01:
		return from + way * 14.0
	return from + way * (-from.y / way.y)


func on_screen(at: Vector3) -> Vector2:
	return camera.unproject_position(at) * size / Vector2(_view.size).max(Vector2.ONE)


func _stand() -> Vector3:
	return middle() + Vector3(-1.5, 0, 0.5)


func _place_camera(delta: float) -> void:
	var k: float = 1.0 - exp(-delta * 2.2)
	var aim: Vector3 = Vector3(lerpf(_hero.x + 1.4, middle().x + 0.2, 0.7), 1.05, 0)
	var last: bool = room == rooms.size() - 1
	var at: Vector3 = aim + Vector3(0, 1.25 if not last else 0.7, 8.4 if not last else 6.0)
	camera.position = camera.position.lerp(at, k)
	var look: Vector3 = Vector3(camera.position.x, aim.y - (0.85 if last else 0.35), 0)          # room for what is written below
	camera.look_at(look)
	_from_below.position = camera.position * Vector3(1, -1, 1)
	_from_below.look_at(look * Vector3(1, -1, 1))


func _process(delta: float) -> void:
	_t += delta
	_act_t += delta
	_other_t += delta
	var to: Vector3 = _stand()
	var walking: bool = not there()
	_hero = _hero.move_toward(to, WALKS * delta)
	_place_camera(delta)
	_below.size = Vector2i((size * 0.5).max(Vector2(64, 36)))
	for i: int in 4:
		_rings[i].z += delta
	_chalk.set_shader_parameter("hurt", hurt)
	_chalk.set_shader_parameter("lamp", light_at.lerp(_hero, 1.0 - lit))
	_floor.set_shader_parameter("hurt", hurt)
	_floor.set_shader_parameter("lamp", light_at)
	_floor.set_shader_parameter("rings", _rings)
	_floor.set_shader_parameter("lit", lit)
	for i: int in _sets.size():
		var now: float = _sets[i].get_meta("here", 0.0)
		now = move_toward(now, 1.0 if i == room else 0.0, delta * (0.7 if i == room else 1.1))
		_sets[i].set_meta("here", now)
		_sets[i].visible = now > 0.0
		_sets[i].set_instance_shader_parameter("here", now)
	_lamp.position = light_at + Vector3(0, 1.3, 0.9)
	_lamp.light_energy = 2.4 * lit * (0.93 + 0.07 * sin(_t * 9.0))
	_own.position = _hero + Vector3(0.2, 2.2, 1.6)
	_own.light_energy = 1.5
	_flame.visible = lit > 0.02 and room < rooms.size() - 1
	_flame.position = light_at + Vector3(0, 0.42 + 0.04 * sin(_t * 3.1), 0.12)
	_flame.scale = Vector3.ONE * lit * (0.94 + 0.06 * sin(_t * 11.0))
	_glint.visible = found > 0.01
	_glint.position = keepsake + Vector3(0, 0.35 + 0.05 * sin(_t * 2.0), 0.1)
	_glint.scale = Vector3.ONE * (0.4 + found * 1.4)
	_people.begin()
	_draw_hero(walking, delta)
	_draw_others(delta)
	_draw_shades(delta)
	_people.finish(delta)


func _draw_hero(walking: bool, delta: float) -> void:
	var state: String = "limp_walk" if walking and hurt > 0.7 else "walk" if walking else "idle"
	var t: float = _t
	if not walking and _act != "" and _act_t >= 0.0 and _act_t < 0.6:
		state = _act
		t = _act_t
	elif not walking and hurt > 0.8:
		state = "kneel"
	elif not walking and room == rooms.size() - 1:
		state = "ready"
	_people.add("hero", ModularSpriteAssembler.hero_layers(visual, star, false), Palettes.hero_row(visual), _hero, state, t, Vector2(1.0, 0.25), delta,
		0.7 if state == "hit" and t < 0.08 else 0.0, 0.0, 0.0, 1.0, {"cut": LiveFigures.cut_of(visual, star), "mood": "worried" if hurt > 0.4 else ""})


func _draw_others(delta: float) -> void:
	for i: int in rooms.size():
		var here: float = _sets[i].get_meta("here", 0.0)
		if here < 0.05:
			continue
		var r: Dictionary = rooms[i]
		var mid: Vector3 = Vector3(APART * i, 0, 0)
		if r["props"] == "nothing":
			_draw_double(mid + Vector3(1.0, 0, 0.5), 1.0 - here, delta)
		elif not (r["who"] as Dictionary).is_empty():
			var v: Dictionary = r["who"]
			_people.add("friend%d" % i, ModularSpriteAssembler.hero_layers(v, 1, false), Palettes.hero_row(v), mid + Vector3(1.5, 0, 0.1), "idle", _t, Vector2(-1.0, 0.35), delta,
				0.0, maxf(1.0 - here, friend_fades), 0.0, 1.0, {"cut": LiveFigures.cut_of(v), "tint": Color(0.72, 0.74, 0.98), "mood": "worried"})
		elif str(r.get("foe", "")) != "":
			var kind: String = str(r["foe"])
			_people.add("foe%d" % i, ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(kind, 3)), Palettes.foe_row(kind, 3), mid + Vector3(1.9, 0, -0.2), "ready", _t, Vector2(-1.0, 0.3), delta,
				0.0, maxf(1.0 - here, friend_fades), 0.0, 1.45, {"tint": Color(0.5, 0.42, 0.6)})
		else:
			_draw_crowd(i, r, mid, 1.0 - here, delta)


## People without faces: how many there were is all that is left of them.
func _draw_crowd(i: int, r: Dictionary, mid: Vector3, gone: float, delta: float) -> void:
	for n: int in int(r["others"]):
		var at: Vector3 = mid + Vector3(0.4 + n * 0.85 - (n % 2) * 0.3, 0, -1.1 - (n % 3) * 0.75)
		var face: Vector2 = Vector2(-1.0, 0.5)
		var state: String = "idle"
		match str(r["pose"]):
			"away":
				face = Vector2(0.3 - n * 0.2, -1.0)
			"marching":
				state = "walk"
				face = Vector2(-1.0, 0.0)
				at.x = mid.x + 3.5 - fposmod(_t * 0.9 + n * 1.7, 7.0)
			"lying":
				state = "death"
		var body: Array = BODIES[(n + i) % BODIES.size()]
		_people.add("other%d_%d" % [i, n], [body[0], body[1]] as Array[String], n % 5, at, state, 9.0 if state == "death" else _t + n * 0.7, face, delta,
			0.0, gone, 0.0, 1.0, {"tint": SHADE, "outline": Color(0.42, 0.42, 0.62), "light": 0.0})


## What comes for the light: hooded, black, and there only at the edges.
func _draw_shades(delta: float) -> void:
	_came.resize(shades.size())
	_went.resize(shades.size())
	for i: int in shades.size():
		_came[i] = minf(1.0, _came[i] + delta * 1.4)
		var moved: Vector3 = shades[i] - _went[i]
		_went[i] = shades[i]
		_people.add("shade%d" % i, ["body_robe", "head_hood"] as Array[String], 0, shades[i], "walk", _t + i * 0.4, Vector2(moved.x, moved.z).normalized() if moved.length() > 0.0005 else Vector2(0, 1), delta,
			0.0, 1.0 - _came[i] * 0.85, 0.0, 1.08, {"tint": Color(0.015, 0.01, 0.03), "outline": Color(0.66, 0.34, 0.86), "light": 0.0})


## There is only one other in the last room.
func _draw_double(at: Vector3, gone: float, delta: float) -> void:
	var state: String = "ready"
	var t: float = _t
	if _other_act != "" and _other_t >= 0.0 and _other_t < 0.6:
		state = _other_act
		t = _other_t
	_people.add("double", ModularSpriteAssembler.hero_layers(visual, star, false), Palettes.hero_row(visual), at, state, t, Vector2(-1.0, 0.25), delta,
		0.0, clampf(maxf(gone, friend_fades), 0.0, 1.0), 0.0, 1.0, {"cut": LiveFigures.cut_of(visual, star), "tint": Color(0.07, 0.06, 0.10), "outline": Color(0.95, 0.30, 0.26), "light": 0.0, "mood": "angry"})


# ------------------------------------------------------------------ places, in chalk

var _st: SurfaceTool


func _drawn(what: String) -> ArrayMesh:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match what:
		"town":
			for h: Array in [[-3.6, -4.2, 2.4, 2.3], [-0.4, -5.2, 2.8, 2.9], [2.9, -4.4, 2.2, 2.1], [5.4, -5.6, 2.6, 2.7]]:
				_house(Vector3(h[0], 0, h[1]), h[2], h[3])
		"table":
			_box(Vector3(1.4, 0.74, -0.7), Vector3(2.0, 0.07, 0.9))
			for x: float in [0.5, 2.3]:
				for z: float in [-1.05, -0.35]:
					_box(Vector3(x, 0.35, z), Vector3(0.07, 0.7, 0.07))
			for x: float in [0.7, 1.4, 2.1]:
				_box(Vector3(x, 0.80, -0.6), Vector3(0.26, 0.04, 0.26))
				_box(Vector3(x, 0.22, 0.05), Vector3(0.34, 0.44, 0.34))
			_box(Vector3(1.4, 0.92, -0.85), Vector3(0.08, 0.24, 0.08), 1.0)
			_room(6.4, 2.7, -3.2)
		"benches":
			for z: float in [-1.0, -2.0, -3.0]:
				for x: float in [0.4, 2.6]:
					_box(Vector3(x, 0.62, z), Vector3(1.7, 0.06, 0.45))
					_box(Vector3(x, 0.3, z), Vector3(1.5, 0.6, 0.06))
			_box(Vector3(-2.7, 1.5, -2.6), Vector3(0.1, 1.2, 2.2))
			_room(8.6, 3.0, -4.0)
		"road":
			for i: int in 9:
				_box(Vector3(-5.0 + i * 1.35, 0.5, -2.7 - (i % 2) * 0.1), Vector3(0.12, 1.0 - (i % 3) * 0.2, 0.12))
				_box(Vector3(-5.0 + i * 1.35, 0.015, 1.7), Vector3(1.0, 0.03, 0.12))
			_house(Vector3(5.6, 0, -6.0), 1.6, 1.5)
		"stones":
			for i: int in 26:
				var a: float = i * 2.4
				var big: float = 0.5 + fposmod(i * 0.37, 0.8)
				_box(Vector3(0.6 + cos(a) * (1.8 + i * 0.12), big * 0.5 + maxf(0.0, i - 12) * 0.16, -1.8 + sin(a) * 1.3), Vector3(big, big * 0.8, big), 0.0, a)
			_box(Vector3(0.6, 3.1, -1.6), Vector3(6.4, 0.5, 2.8), 0.0, 0.06)
		"gate":
			for x: float in [0.0, 3.6]:
				_box(Vector3(x, 2.0, -2.6), Vector3(1.2, 4.0, 1.2))
				_box(Vector3(x, 4.15, -2.6), Vector3(1.45, 0.3, 1.45))
			_box(Vector3(1.8, 3.3, -2.6), Vector3(2.4, 0.9, 0.8))
			for x: float in [0.98, 1.4, 1.8, 2.2, 2.62]:
				_box(Vector3(x, 1.4, -2.6), Vector3(0.36, 2.8, 0.12))
			for x: float in [-2.4, 6.0]:
				_box(Vector3(x, 1.3, -2.8), Vector3(3.6, 2.6, 0.7))
		"beds":
			for z: float in [-1.2, -2.9, -4.6]:
				for i: int in 5:
					var at: Vector3 = Vector3(-3.4 + i * 1.75, 0, z)
					_box(at + Vector3(0, 0.38, 0), Vector3(1.0, 0.12, 1.3))
					_box(at + Vector3(0, 0.62, -0.62), Vector3(1.0, 0.7, 0.06))
		"field":
			for i: int in 9:
				_box(Vector3(-3.6 + i * 1.05, 0.55, -1.6 - fposmod(i * 1.7, 3.0)), Vector3(0.05, 1.1 + fposmod(i * 0.31, 0.7), 0.05), 0.0, 0.0, 0.25 * sin(i * 2.1))
			for i: int in 5:
				_box(Vector3(-2.0 + i * 1.3, 0.1, -1.0 - fposmod(i * 0.9, 1.6)), Vector3(0.5, 0.2, 0.35), 0.0, i * 1.1)
			_box(Vector3(3.6, 1.5, -4.0), Vector3(0.3, 3.0, 0.3))
			_box(Vector3(5.4, 1.5, -4.0), Vector3(0.3, 3.0, 0.3))
			_box(Vector3(4.5, 3.1, -4.0), Vector3(2.4, 0.3, 0.3))
		"door":
			_box(Vector3(1.0, 1.25, -1.6), Vector3(0.14, 2.5, 0.2))
			_box(Vector3(2.4, 1.25, -1.6), Vector3(0.14, 2.5, 0.2))
			_box(Vector3(1.7, 2.55, -1.6), Vector3(1.6, 0.14, 0.2))
			_box(Vector3(1.7, 1.2, -1.62), Vector3(1.2, 2.36, 0.05), 0.10)
			_box(Vector3(2.14, 1.15, -1.55), Vector3(0.08, 0.08, 0.08), 1.0)
	return _st.commit()


func _room(wide: float, tall: float, z: float) -> void:
	_box(Vector3(1.0, tall / 2.0, z), Vector3(wide, tall, 0.05))
	for x: float in [-0.9, 2.9]:
		_box(Vector3(x, tall * 0.55, z + 0.05), Vector3(0.9, 0.9, 0.04), 0.55)


## Its windows are lit.
func _house(at: Vector3, wide: float, tall: float) -> void:
	_box(at + Vector3(0, tall / 2.0, 0), Vector3(wide, tall, wide * 0.8))
	var y: float = tall
	var z: float = wide * 0.4 + 0.12
	var peak: Vector3 = at + Vector3(0, y + wide * 0.45, 0)
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = at + Vector3(side * (wide / 2.0 + 0.15), y - 0.05, 0)
		_quad([foot + Vector3(0, 0, z), peak + Vector3(0, 0, z), peak - Vector3(0, 0, z), foot - Vector3(0, 0, z)], Vector2(wide * 0.7, wide * 0.8), 0.0)
	for x: float in [-0.27, 0.27]:
		_box(at + Vector3(x * wide, tall * 0.58, wide * 0.4 + 0.02), Vector3(wide * 0.2, wide * 0.24, 0.03), 0.95)
	_box(at + Vector3(0, tall * 0.21, wide * 0.4 + 0.02), Vector3(wide * 0.2, tall * 0.42, 0.03))


func _box(mid: Vector3, big: Vector3, glow: float = 0.0, yaw: float = 0.0, lean: float = 0.0) -> void:
	var b: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lean)
	var h: Vector3 = big / 2.0
	for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.RIGHT, Vector3.UP, Vector3.FORWARD], [Vector3.BACK, Vector3.UP, Vector3.RIGHT],
			[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.RIGHT, Vector3.BACK, Vector3.UP]]:
		var u: Vector3 = b * ((f[0] as Vector3) * h)
		var v: Vector3 = b * ((f[1] as Vector3) * h)
		var n: Vector3 = mid + b * ((f[2] as Vector3) * h)
		_quad([n - u - v, n - u + v, n + u + v, n + u - v], Vector2(u.length() * 2.0, v.length() * 2.0), glow)


func _quad(p: Array, metres: Vector2, glow: float) -> void:
	var uv: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_st.set_color(Color(glow, 0, 0))
		_st.set_uv(uv[i])
		_st.set_uv2(metres)
		_st.add_vertex(p[i])
