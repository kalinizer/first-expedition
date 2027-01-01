class_name Weather extends Node3D
## Clear, overcast, rain or snow over a home. What the sky does is a matter of the world's seed and the hour alone: the same hour of the
## same account has the same weather, before and after saving. It is only looks; nothing in core/ knows of it.

const SPELL: float = 6.0                     # hours one kind of weather lasts
const DROPS: int = 1300

var _fall: MultiMeshInstance3D
var _look: ShaderMaterial


## One spell: how grey, how much rain, how much snow, each 0 to 1.
static func spell(seed_value: int, number: int, air: String) -> Vector3:
	var rng: DeterministicStream = DeterministicStream.new(absi(hash([seed_value, number, "weather"])))
	var roll: float = rng.randf01()
	var much: float = rng.range_f(0.45, 1.0)
	if roll < 0.52:
		return Vector3(rng.range_f(0.0, 0.15), 0.0, 0.0)
	if roll < 0.74:
		return Vector3(rng.range_f(0.4, 0.8), 0.0, 0.0)
	match air:
		"snow":
			return Vector3(0.75, 0.0, much)
		"ash", "embers", "dust":                 # dry worlds get their clouds and no more
			return Vector3(0.7, 0.0, 0.0)
	return Vector3(0.55 + 0.4 * much, much, 0.0)


## winter: how much of it there is, see Year.
## {dull, rain, snow, wet, snowed, wind} at an hour counted from day 1.
static func at(seed_value: int, hours: float, air: String, winter: float = 0.0) -> Dictionary:
	var number: int = floori(hours / SPELL)
	var into: float = hours - number * SPELL
	var now: Vector3 = spell(seed_value, number, air)
	var before: Vector3 = spell(seed_value, number - 1, air)
	var sky: Vector3 = before.lerp(now, smoothstep(0.0, 1.2, into))
	var dries: float = 1.0 - smoothstep(0.5, 3.5, into)                # stone stays dark for a while after the rain
	if winter > 0.0 and air != "snow":              # what would have been rain
		sky = Vector3(sky.x, sky.y * (1.0 - winter), sky.y * winter)
		before = Vector3(before.x, before.y * (1.0 - winter), before.y * winter)
		air = "winter"
	return {"dull": sky.x, "rain": sky.y, "snow": sky.z, "wet": maxf(sky.y, before.y * dries), "snowed": (0.32 if air == "snow" else 0.30 * winter if air == "winter" else 0.0) + 0.45 * maxf(sky.z, before.z * dries),
		"wind": 0.7 + 0.9 * sky.x}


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
