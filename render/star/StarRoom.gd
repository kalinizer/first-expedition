class_name StarRoom extends SubViewport
## The room in which somebody finely made is looked at from close by: a key light that throws shadows, a lit edge from behind, a ring in the floor
## with the sign of the expedition, and dust in the air. It turns with a finger and comes closer with two.

const VIEWS: Dictionary = {"whole": [Vector3(0.0, 0.88, 0.0), 5.45, 26.0], "bust": [Vector3(0.0, 1.49, 0.0), 2.55, 20.0], "face": [Vector3(0.0, 1.66, 0.0), 1.95, 17.0], "legs": [Vector3(0.0, 0.55, 0.0), 3.0, 22.0]}

const STANCES: Dictionary = {"vigil": "ease", "ember": "shoulder", "reed": "plant"}          # every sword has a way to be held when nobody is near

var people: LiveFigures
var figure: StarFigure
var state: String = "idle"                 # the movement they make
var layers: Array[String] = ["star", "body_coat", "main_sword"]
var turn: float = 0.35                     # which way they face, radians
var off_side: float = 0.0                  # how far to the side they stand in the picture, in shares of its width
var _t: float = 0.0
var _once: String = ""
var _view: Array = VIEWS["whole"]
var _now: Array = [Vector3(0.0, 0.93, 0.0), 4.35, 26.0]
var _camera: Camera3D
var _ring: ShaderMaterial
var _back: ShaderMaterial
var _sun: DirectionalLight3D
var near: float = 1.0                      # closer or farther than the view says
var cut: String = ";;0!"                    # the haircut and look of the copy, which shows only in what it holds
var bare: bool = false                     # nothing but the person, for a picture that lies over something else
var held: Array[String] = []               # what the detailed person cannot hold: it is drawn from the copy that fights, see FigureStage.in_hand


func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	positional_shadow_atlas_size = 0
	gui_disable_input = true


func _ready() -> void:
	people = LiveFigures.new()
	people.patient = true
	add_child(people)
	people.stand_straight()
	figure = StarFigure.new()
	add_child(figure)
	_camera = Camera3D.new()
	_camera.near = 0.2
	_camera.far = 30.0
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("07080c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.BLACK
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = Quality.level != "low"
	e.glow_intensity = 0.55
	e.glow_strength = 0.9
	e.glow_hdr_threshold = 0.95
	_camera.environment = e
	add_child(_camera)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-34, -34, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 9.0
	_sun.shadow_bias = 0.02
	_sun.shadow_blur = 0.6
	_sun.shadow_normal_bias = 0.7
	add_child(_sun)
	_ring = _plane(Vector2(5.0, 5.0), "star_floor", Vector3(0, 0.0, 0), Vector3.ZERO)
	_back = _plane(Vector2(22.0, 12.0), "star_back", Vector3(0, 2.2, -5.0), Vector3(90, 0, 0))
	if bare:
		transparent_bg = true
		e.background_color = Color(0, 0, 0, 0)
		e.glow_enabled = false                  # it would be lost on the way to a see-through picture
		for m: Node in get_children():
			if m is MeshInstance3D:
				(m as MeshInstance3D).visible = false
	look_at_them("whole", true)


func _plane(size_of: Vector2, shader: String, at: Vector3, tipped: Vector3) -> ShaderMaterial:
	var m: MeshInstance3D = MeshInstance3D.new()
	var p: PlaneMesh = PlaneMesh.new()
	p.size = size_of
	m.mesh = p
	m.position = at
	m.rotation_degrees = tipped
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s: ShaderMaterial = ShaderMaterial.new()
	s.shader = load("res://render/star/%s.gdshader" % shader)
	m.material_override = s
	add_child(m)
	return s


func wear(d: PackedByteArray) -> void:
	figure.wear(d)
	layers[0] = "star_her" if StarLook.hers(d) else "star"
	var glow: Color = StarLook.color(d, "glow")
	_ring.set_shader_parameter("glow", glow)
	_back.set_shader_parameter("glow", glow)
	_back.set_shader_parameter("cloth", StarLook.color(d, "main"))


func look_at_them(view: String, at_once: bool = false) -> void:
	_view = VIEWS[view]
	var close: bool = view in ["bust", "face"]
	if figure.armed == close:                  # nobody holds a blade before the face they are having made
		figure.armed = not close
		figure.wear(figure.look)
	near = 1.0
	if at_once:
		_now = _view.duplicate()


## One movement, and then back to how they stood.
func play(once: String) -> void:
	_once = once
	_t = 0.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	var act: String = _once if _once != "" else state
	if _once != "" and _t > 1.1:
		_once = ""
		_t = 0.0
	people.begin()
	people.add("star", layers, 0, Vector3.ZERO, act, _t, Vector2(sin(turn), cos(turn)), delta, 0.0, 0.0, 0.0, 1.0, {"cut": cut, "awake": true, "eyes": 0.0})
	if not held.is_empty():
		people.add("held", held, 0, Vector3.ZERO, act, _t, Vector2(sin(turn), cos(turn)), delta, 0.0, 0.0, 0.0, 1.0, {"cut": cut, "awake": true, "eyes": 0.0})
	people.finish(delta)
	var b: LiveFigures.Body = people._bodies["star"]
	b.mesh.visible = false
	figure.stance = STANCES[StarLook.pick(figure.look, "sword")] if figure.armed else "ease"
	figure.posed = move_toward(figure.posed, 1.0 if act == "idle" else 0.0, delta * 4.0)
	figure.follow(b)
	var k: float = 1.0 - exp(-delta * 7.0)
	for i: int in 3:
		_now[i] = lerp(_now[i], _view[i], k)
	var far: float = float(_now[1]) * near
	var aside: float = off_side * 2.0 * far * tan(deg_to_rad(float(_now[2])) * 0.5) * (float(size.x) / maxf(1.0, size.y))
	_sun.directional_shadow_max_distance = far + 1.4          # the closer one looks, the finer the shadows
	_camera.fov = _now[2]
	_camera.position = (_now[0] as Vector3) + Vector3(aside, 0.10 * far, far)
	_camera.look_at((_now[0] as Vector3) + Vector3(aside, 0, 0))
