class_name GroundMarks extends Node3D
## Flat shapes on the floor in one draw call: shadows, warnings, rings and the portal.

const CAPACITY: int = 160

var _mesh: MultiMesh
var _used: int = 0
var _skin: ShaderMaterial


func _ready() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2, 2)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/ground_mark.gdshader")
	m.render_priority = -1
	plane.material = m
	_skin = m
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.use_custom_data = true
	_mesh.mesh = plane
	_mesh.instance_count = CAPACITY
	_mesh.visible_instance_count = 0
	_mesh.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Ground that is not level: every mark follows it from now on.
func lie_on(land: Country) -> void:
	if land == null or land.high.is_empty():
		return
	var nx: int = (land.wide >> 1) + 1
	var ny: int = (land.deep >> 1) + 1
	_skin.set_shader_parameter("hills", ImageTexture.create_from_image(Image.create_from_data(nx, ny, false, Image.FORMAT_RF, land.high.to_byte_array())))
	_skin.set_shader_parameter("field", Vector2(nx, ny))
	(_mesh.mesh as PlaneMesh).subdivide_width = 7
	(_mesh.mesh as PlaneMesh).subdivide_depth = 7


func begin() -> void:
	_used = 0


func finish() -> void:
	_mesh.visible_instance_count = _used


func _put(t: Transform3D, c: Color, info: Color) -> void:
	if _used < CAPACITY:
		_mesh.set_instance_transform(_used, t)
		_mesh.set_instance_color(_used, c)
		_mesh.set_instance_custom_data(_used, info)
		_used += 1


func shadow(at: Vector3, radius: float) -> void:
	_put(Transform3D(Basis.from_scale(Vector3(radius, 1, radius * 0.62)), at + Vector3(0, 0.03, 0)), Color(0.03, 0.02, 0.06), Color(0, 0, 0))


## kind: 1 disc warning, 3 ring, 4 portal, 5 footing (the thin ring under someone's feet)
func disc(at: Vector3, radius: float, color: Color, kind: int, fill: float = 0.0) -> void:
	_put(Transform3D(Basis.from_scale(Vector3(radius, 1, radius * (0.62 if kind == 5 else 1.0))), at + Vector3(0, 0.05, 0)), color,
		Color(float(kind), 1.0 - 0.08 / radius if kind == 3 else fill, 1, radius))


## An inked stroke round a place that is about to be hit, opening from the side the blow comes from. open: 0 to 1.
func ink(at: Vector3, radius: float, angle: float, color: Color, open: float) -> void:
	_put(Transform3D(Basis(Vector3.UP, -angle) * Basis.from_scale(Vector3(radius, 1, radius)), at + Vector3(0, 0.07, 0)), color, Color(6, open, 1, 0))


func bar(from: Vector3, dir: Vector2, length: float, width: float, color: Color, fill: float) -> void:
	var x: Vector3 = Vector3(dir.x, 0, dir.y)
	var b: Basis = Basis(x * length / 2.0, Vector3.UP, x.cross(Vector3.UP) * width / 2.0)
	_put(Transform3D(b, from + x * length / 2.0 + Vector3(0, 0.05, 0)), color, Color(2, fill, length / width, 0))
