class_name Weather extends Node3D
## Clear, overcast, rain or snow over a home. What the sky does is a matter of the world's seed and the hour alone: the same hour of the
## same account has the same weather, before and after saving. Worked out in Sky; here it is only drawn.

const DROPS: int = 1300

var _fall: MultiMeshInstance3D
var _look: ShaderMaterial


static func at(seed_value: int, hours: float, air: String, winter: float = 0.0) -> Dictionary:
	return SkyOver.at(seed_value, hours, air, winter)


func _ready() -> void:
	_look = ShaderMaterial.new()
	_look.shader = preload("res://render/shaders/world_fall.gdshader")
	var quad: QuadMesh = QuadMesh.new()
	quad.material = _look
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	mm.instance_count = DROPS
	for i: int in DROPS:                     # or every drop is folded up into one point
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	_fall = MultiMeshInstance3D.new()
	_fall.multimesh = mm
	_fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fall)
	_fall.visible = false


func show_fall(rain: float, snow: float, light: Color) -> void:
	var much: float = maxf(rain, snow) if Quality.effect("weather") else 0.0
	_fall.visible = much > 0.03
	if _fall.visible:
		_fall.multimesh.visible_instance_count = Quality.some(roundi(DROPS * much))
		_look.set_shader_parameter("snow", 1.0 if snow > rain else 0.0)
		_look.set_shader_parameter("light", light if snow > rain else light.lerp(Color("cfe0ee"), 0.35))
