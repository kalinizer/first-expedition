class_name PersonStage extends SubViewport
## A small lit room with one person in it, seen the way the portraits are framed. Give it a look, wait a frame, take the picture.

const FAR: float = 16.0                          # decimetres from the camera
const ONE: float = 164.0                         # picture pixels to a decimetre
const PEN: float = 0.0105                        # half the width of the line round things

## How the picture is framed. A portrait leaves these alone; a larger picture sets them before it enters the tree.
var frame: Vector2i = PortraitStudio.SIZE
var eyes_at: Vector2 = PortraitStudio.EYES
var one: float = ONE
var sun_way: float = 1.0          # 1: the light comes from the left of the picture, -1: from the right

var _turning: Node3D
var _facing: float = 0.0
var _between: Vector3 = Vector3.ZERO
var _camera: Camera3D
var _paint: Shader = preload("res://render/shaders/person.gdshader")
var _line: Shader = preload("res://render/shaders/person_ink.gdshader")
var _eye: Shader = preload("res://render/shaders/person_eye.gdshader")


func _init() -> void:
	size = PortraitStudio.SIZE
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	scaling_3d_scale = 2.0          # strands of hair are cut out by the shader, which MSAA does not smooth
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	positional_shadow_atlas_size = 0
	gui_disable_input = true


func _ready() -> void:
	size = frame
	_turning = Node3D.new()
	add_child(_turning)
	_camera = Camera3D.new()
	_camera.fov = rad_to_deg(2.0 * atan(size.y / one * 0.5 / FAR))
	_camera.near = FAR - 3.5          # close round the bust, so the shadow map is spent on it
	_camera.far = FAR + 4.0
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_camera.environment = e
	add_child(_camera)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, -0.72 * sun_way, 0.0)        # from above and the left of the picture
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.5
	sun.shadow_blur = 0.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = FAR + 4.0
	add_child(sun)


## made: from PersonLook.made(), worked out off the main thread.
func seat(look: PersonLook, made: Dictionary) -> void:
	for n: Node in _turning.get_children():
		n.free()
	var eyes: Array = made["eyes"]
	var between: Vector3 = ((eyes[0][0] as Vector3) + (eyes[1][0] as Vector3)) * 0.5
	var pose: Vector4 = Vector4(look.head_turn, look.nod, look.lean, 0.0)
	var skin: ArrayMesh = ArrayMesh.new()
	var rest: ArrayMesh = ArrayMesh.new()
	for p: Dictionary in made["pieces"]:
		var mesh: ArrayMesh = skin if p["slot"] == "skin" else rest
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p["arrays"])
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(look, p["slot"], p["line"], pose))
	for mesh: ArrayMesh in [skin, rest]:
		var body: MeshInstance3D = MeshInstance3D.new()
		body.mesh = mesh
		if mesh == skin:                             # a face throws no shadow on itself: the one under the jaw is painted
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_turning.add_child(body)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	for i: int in 2:
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = _eye
		for k: Array in [["iris", look.iris], ["line", look.ink], ["gaze", look.gaze], ["small", look.small_iris], ["middle", eyes[i][0]], ["radius", eyes[i][1]], ["pose", pose]]:
			m.set_shader_parameter(k[0], k[1])
		var e: MeshInstance3D = MeshInstance3D.new()
		e.mesh = ball
		e.material_override = m
		e.custom_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
		_turning.add_child(e)
	_facing = look.turn
	_between = between
	spin(0.0)


## Turns them further than they sit, with the eyes kept in the same place of the picture.
func spin(by: float) -> void:
	_turning.rotation.y = _facing + by
	var face: Vector3 = _between.rotated(Vector3.UP, _facing + by)
	var middle: Vector2 = Vector2(frame) * 0.5 - eyes_at
	_camera.position = Vector3(face.x + middle.x / one, face.y - middle.y / one, face.z + FAR)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _material(look: PersonLook, slot: String, line: float, pose: Vector4) -> ShaderMaterial:
	var c: Array = look.colors.get(slot, look.colors["cloth"])
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _paint
	var kind: int = {"skin": 1, "stubble": 1, "hair": 2, "brow": 2, "fur": 2, "steel": 3, "ink": 4, "crease": 4}.get(slot, 0)
	for k: Array in [["kind", 0 if slot == "stubble" else kind], ["lit", c[0]], ["dark", c[1]], ["glint", c[2]], ["line", look.ink], ["pose", pose], ["seed", look.seed]]:
		m.set_shader_parameter(k[0], k[1])
	if slot in ["ink", "crease", "brow"]:
		m.set_shader_parameter("ahead", 0.05)
	if slot == "skin":
		var lips: Array = PersonParts.get_one().meta["mouth"]
		m.set_shader_parameter("mouth", Vector3(lips[0], lips[1], lips[2]))
		for k: Array in [["age", look.age], ["stubble", look.stubble], ["beard", (look.colors["hair"][1] as Color).lerp(look.colors["hair"][0], 0.45)], ["mark", {"mark_scar": 1, "mark_freckles": 2, "mark_paint": 3, "mark_burn": 4, "mark_ink": 5}.get(look.mark, 0)],
				["mark_color", look.colors["accent"][0]], ["mark_side", look.mark_side], ["scars", look.scars], ["pale", look.pale], ["tired", look.tired], ["flush", look.flush], ["grown_beard", look.grown_beard],
				["roots", (look.colors["hair"][1] as Color).lerp(look.colors["hair"][0], 0.35)], ["scalp", look.scalp], ["scalp_up", look.scalp_up]]:
			m.set_shader_parameter(k[0], k[1])
	if line > 0.0:
		var o: ShaderMaterial = ShaderMaterial.new()
		o.shader = _line
		o.set_shader_parameter("pose", pose)
		o.set_shader_parameter("hair", kind == 2)
		o.set_shader_parameter("wide", PEN * line)
		o.set_shader_parameter("color", (c[1] as Color).lerp(look.ink, 0.72) if slot != "skin" else look.ink)
		m.next_pass = o
	return m
