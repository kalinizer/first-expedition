class_name CitadelCritters extends Node3D
## Sheep, dogs, a cat, hens, ducks, crows on the graves, and the sails of the mill. One draw call and a few
## lines of thought each: they pick a point in their patch, walk there, and stand about.

const PICTURES: Dictionary = {"sails": Rect2(336, 0, 176, 176), "sheep_stand": Rect2(0, 0, 48, 40), "sheep_graze": Rect2(50, 0, 48, 40),
	"sheep_a": Rect2(100, 0, 48, 40), "sheep_b": Rect2(150, 0, 48, 40), "dog_stand": Rect2(200, 0, 48, 40), "dog_a": Rect2(250, 0, 48, 40),
	"dog_b": Rect2(0, 42, 48, 40), "dog_sit": Rect2(50, 42, 48, 40), "cat_sit": Rect2(100, 42, 32, 28), "cat_a": Rect2(134, 42, 32, 28),
	"cat_b": Rect2(168, 42, 32, 28), "hen_stand": Rect2(202, 42, 32, 28), "hen_peck": Rect2(236, 42, 32, 28), "hen_a": Rect2(270, 42, 32, 28),
	"white_stand": Rect2(0, 84, 32, 28), "white_peck": Rect2(34, 84, 32, 28), "white_a": Rect2(68, 84, 32, 28), "crow_stand": Rect2(102, 84, 32, 28),
	"crow_peck": Rect2(136, 84, 32, 28), "duck_a": Rect2(170, 84, 32, 28), "duck_b": Rect2(204, 84, 32, 28)}
## kind -> rest pictures, walking pictures, metres a second, seconds of rest
const WAYS: Dictionary = {
	"sheep": [["sheep_graze", "sheep_graze", "sheep_stand"], ["sheep_a", "sheep_stand", "sheep_b", "sheep_stand"], 0.7, 9.0],
	"dog": [["dog_sit", "dog_stand", "dog_sit"], ["dog_a", "dog_stand", "dog_b", "dog_stand"], 2.6, 6.0],
	"cat": [["cat_sit"], ["cat_a", "cat_b"], 1.3, 14.0],
	"hen": [["hen_peck", "hen_stand"], ["hen_a", "hen_stand"], 0.9, 3.0],
	"white": [["white_peck", "white_stand"], ["white_a", "white_stand"], 0.9, 3.4],
	"crow": [["crow_stand", "crow_peck"], ["crow_stand"], 0.8, 7.0],
	"duck": [["duck_a", "duck_b"], ["duck_a", "duck_b"], 0.5, 4.0],
}
## Who lives where: kind, how many, the patch they keep to, and the height of the ground.
const HERDS: Array[Array] = [
	["sheep", 5, Rect2(6.8, 37.6, 7.0, 6.0), ThreeTerraceCitadel.LOW], ["hen", 4, Rect2(-10.0, 34.6, 5.4, 3.6), ThreeTerraceCitadel.LOW],
	["white", 2, Rect2(-15.0, 35.0, 6.0, 2.6), ThreeTerraceCitadel.LOW], ["duck", 4, Rect2(19.5, 37.2, 8.0, 3.2), ThreeTerraceCitadel.LOW + 0.02],
	["crow", 3, Rect2(-22.0, 11.4, 5.4, 2.8), ThreeTerraceCitadel.LOW], ["dog", 1, Rect2(-6.0, 24.6, 11.0, 2.4), ThreeTerraceCitadel.LOW],
	["dog", 1, Rect2(17.2, 41.0, 5.0, 3.0), ThreeTerraceCitadel.LOW], ["cat", 1, Rect2(12.0, 7.0, 10.0, 1.0), ThreeTerraceCitadel.MID],
	["cat", 1, Rect2(-13.0, -11.6, 5.0, 1.4), ThreeTerraceCitadel.HIGH], ["hen", 3, Rect2(16.5, 15.0, 6.0, 2.0), ThreeTerraceCitadel.LOW],
]
const MILL: Vector3 = Vector3(-6.8, 7.7, 34.35)       # the hub of the sails

var _mesh: MultiMesh
var _all: Array[Dictionary] = []
var _night: float = 0.0
var _sky: Color = Color.WHITE
var _lit_by: ThreeTerraceCitadel
var _clock: float = 0.0


func _ready() -> void:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/citadel_critters.gdshader")
	m.set_shader_parameter("sheet", load("res://assets/critters.png"))
	m.set_shader_parameter("height_stretch", lerpf(1.0, 1.0 / cos(deg_to_rad(MasterCamera.PITCH)), 0.85))
	var q: QuadMesh = QuadMesh.new()
	q.material = m
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.use_custom_data = true
	_mesh.mesh = q
	for h: Array in HERDS:
		for i: int in int(h[1]):
			var r: Rect2 = h[2]
			_all.append({"kind": h[0], "patch": r, "y": h[3], "at": r.position + Vector2(randf(), randf()) * r.size, "to": Vector2.INF, "rest": randf() * 8.0,
				"left": randf() < 0.5, "look": randi() % 3, "light": Color.WHITE})
	_mesh.instance_count = _all.size() + 1
	_mesh.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = _mesh
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func set_light(night: float, sky: Color, who: ThreeTerraceCitadel) -> void:
	_night = night
	_sky = sky * lerpf(1.0, 0.62, night)
	_lit_by = who


func _process(delta: float) -> void:
	_clock += delta
	for i: int in _all.size():
		var b: Dictionary = _all[i]
		var way: Array = WAYS[b["kind"]]
		var at: Vector2 = b["at"]
		var picture: String
		if b["to"] == Vector2.INF:
			b["rest"] = float(b["rest"]) - delta
			var looks: Array = way[0]
			picture = looks[(int(b["look"]) + int(_clock / 1.7 + i * 0.37)) % looks.size()]
			if float(b["rest"]) < 0.0 and _night < 0.6:            # at night they stay where they are
				var r: Rect2 = b["patch"]
				b["to"] = r.position + Vector2(randf(), randf()) * r.size
		else:
			var d: Vector2 = (b["to"] as Vector2) - at
			var step: float = float(way[2]) * delta
			var steps: Array = way[1]
			picture = steps[int(_clock * 5.0 * float(way[2]) / 1.4 + i) % steps.size()]
			b["left"] = d.x < 0.0
			if d.length() <= step:
				b["to"] = Vector2.INF
				b["rest"] = float(way[3]) * randf_range(0.5, 1.6)
				b["look"] = randi() % 3
			else:
				b["at"] = at + d.normalized() * step
		if (i + Engine.get_process_frames()) % 30 == 0 and _lit_by != null:
			b["light"] = _sky + _lit_by.lamplight(Vector3(at.x, float(b["y"]) + 0.5, at.y)) * 0.8
		_show(i, Vector3(at.x, b["y"], at.y), PICTURES[picture], b["light"], 1.0 if b["left"] else 0.0)
	_show(_all.size(), MILL, PICTURES["sails"], _sky, 2.0)


func _show(i: int, at: Vector3, r: Rect2, light: Color, turn: float) -> void:
	_mesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	_mesh.set_instance_color(i, Color(light.r, light.g, light.b, turn))
	_mesh.set_instance_custom_data(i, Color(r.position.x, r.position.y, r.size.x, r.size.y))
