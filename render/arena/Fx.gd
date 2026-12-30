class_name Fx extends Node3D
## Flat, animated cards for everything that flashes, burns or smokes in a fight. One pool, one draw call, and a
## few real lights that travel with the brightest of them.

enum { GLOW, ARC, SPARK, SMOKE, FLAME, BEAM, RING, STREAK, CRACK, SPARKLE, DOOR, LINES, CUT, BLAST, SIGIL, SPIKES }

const CAPACITY: int = 260
const LIGHTS: int = 3

var _mesh: MultiMesh
var _live: Array[Dictionary] = []
var _used: int = 0
var _lamps: Array[Dictionary] = []          # {node, left, total, energy}
var _face: Basis                            # turned to the camera
var _upright: Basis


func _ready() -> void:
	var a: float = deg_to_rad(MasterCamera.PITCH)
	_face = Basis(Vector3.RIGHT, -a)
	_upright = Basis.IDENTITY
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/fx.gdshader")
	m.set_shader_parameter("noise", load("res://assets/noise.png"))
	m.render_priority = 2
	quad.material = m
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.use_custom_data = true
	_mesh.mesh = quad
	_mesh.instance_count = CAPACITY
	_mesh.visible_instance_count = 0
	_mesh.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	for i: int in LIGHTS:
		var l: OmniLight3D = OmniLight3D.new()
		l.visible = false
		add_child(l)
		_lamps.append({"node": l, "left": 0.0, "total": 1.0, "energy": 0.0})


## solid 0 adds light, solid 1 covers what is behind it. turn is in the plane of the card, in radians.
## lie "face" turns the card to the camera, "up" stands it upright, "flat" lays it on the ground.
func play(shape: int, at: Vector3, size: Vector2, color: Color, life: float, solid: float = 0.0, lie: String = "face",
		turn: float = 0.0, velocity: Vector3 = Vector3.ZERO, grow: float = 0.0, wait: float = 0.0) -> void:
	if _live.size() >= CAPACITY - 60 or (shape >= BLAST and not Quality.effect("flourish")):
		return
	_live.append({"shape": shape, "at": at, "size": size, "color": color, "life": life, "t": -wait, "solid": solid, "lie": lie, "turn": turn,
		"v": velocity, "grow": grow, "seed": randf(), "flip": 1.0})


## Mirrors the last card, so an arc can run the other way.
func flip_last() -> void:
	if not _live.is_empty():
		_live[-1]["flip"] = -1.0


## A real light for a moment. The dimmest one makes room.
func light(at: Vector3, color: Color, reach: float, energy: float, life: float) -> void:
	var pick: Dictionary = _lamps[0]
	for l: Dictionary in _lamps:
		if float(l["left"]) / float(l["total"]) * float(l["energy"]) < float(pick["left"]) / float(pick["total"]) * float(pick["energy"]):
			pick = l
	var n: OmniLight3D = pick["node"]
	n.position = at
	n.light_color = color
	n.omni_range = reach
	n.visible = true
	pick.merge({"left": life, "total": life, "energy": energy}, true)


func begin(delta: float) -> void:
	_used = 0
	for l: Dictionary in _lamps:
		if float(l["left"]) > 0.0:
			l["left"] = maxf(0.0, float(l["left"]) - delta)
			(l["node"] as OmniLight3D).light_energy = float(l["energy"]) * float(l["left"]) / float(l["total"])
			(l["node"] as OmniLight3D).visible = float(l["left"]) > 0.0


## For this frame only: flames, trails, the open gate.
func hold(shape: int, at: Vector3, size: Vector2, color: Color, progress: float, solid: float = 0.0, lie: String = "face", turn: float = 0.0,
		seed_value: float = 0.0, flip: float = 1.0) -> void:
	if _used >= CAPACITY:
		return
	var b: Basis = _face
	if lie == "up":
		b = _upright
	elif lie == "flat":
		b = Basis(Vector3.RIGHT, -PI / 2.0)
	if turn != 0.0:
		b = b * Basis(Vector3(0, 0, 1), turn)
	b = b * Basis.from_scale(Vector3(size.x, size.y * flip, 1.0))
	_mesh.set_instance_transform(_used, Transform3D(b, at))
	_mesh.set_instance_color(_used, color)
	_mesh.set_instance_custom_data(_used, Color(float(shape), clampf(progress, 0.0, 1.0), seed_value, solid))
	_used += 1


func finish(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for e: Dictionary in _live:
		e["t"] = float(e["t"]) + delta
		if float(e["t"]) >= float(e["life"]):
			continue
		keep.append(e)
		if float(e["t"]) < 0.0:
			continue
		var k: float = float(e["t"]) / float(e["life"])
		e["at"] = (e["at"] as Vector3) + (e["v"] as Vector3) * delta
		hold(e["shape"], e["at"], (e["size"] as Vector2) * (1.0 + float(e["grow"]) * k), e["color"], k, e["solid"], e["lie"], e["turn"], e["seed"], e["flip"])
	_live = keep
	_mesh.visible_instance_count = _used
