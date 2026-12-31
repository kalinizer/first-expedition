class_name EmptyPlaceView extends Node3D
## The place of somebody who died, see EmptyPlace: a thin chalk line round nobody, standing in the gap the others leave, and over an enemy
## who is taken in by it an eye, with a dotted line to where it looks. It only reads: arena.sim.

const CHALK: Color = Color("f4ead6")
const SIGHT: Color = Color("ffb45e")
const LINE: float = 0.065
const TALL: float = 3.0
const NAMED: float = 7.0                 # seconds the name stands there, the first time
## Half of an upright person from the feet to the top of the head. Nobody in particular: no hair, no clothes, no weapon.
const HALF: Array[Vector2] = [Vector2(0.05, 0.42), Vector2(0.09, 0.02), Vector2(0.24, 0.0), Vector2(0.24, 0.40), Vector2(0.22, 0.50), Vector2(0.27, 0.40), Vector2(0.34, 0.42),
	Vector2(0.34, 0.62), Vector2(0.29, 0.74), Vector2(0.17, 0.79), Vector2(0.08, 0.81), Vector2(0.09, 0.84), Vector2(0.14, 0.89), Vector2(0.13, 0.96), Vector2(0.07, 1.0), Vector2(0.0, 1.01)]

var arena: ArenaView
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _name: Label3D = Label3D.new()
var _age: float = 0.0
var _shown: float = 0.0                  # how clearly it stands there, 0 to 1
var _name_left: float = NAMED
var _id: String = ""
var _at: Vector2 = Vector2.INF


func _ready() -> void:
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.vertex_color_use_as_albedo = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.disable_fog = true
	skin.render_priority = 2
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _mesh
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 200.0
	add_child(node)
	_name.font = UiKit.font("strong")
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.no_depth_test = true
	_name.font_size = 48
	_name.outline_size = 14
	_name.pixel_size = 0.0105
	_name.outline_modulate = Color("120e10")
	add_child(_name)


func _process(delta: float) -> void:
	_mesh.clear_surfaces()
	_name.visible = false
	if arena == null or arena.sim == null or arena.camera == null or not EmptyPlace.here(arena.sim):
		return
	var sim: CombatSimulator = arena.sim
	var d: Dictionary = sim.mind["salin"]["empty"]
	_age += delta
	if _id != d["id"]:
		_id = d["id"]
		_at = d["at"]
		_shown = 0.0
		_name_left = NAMED if bool(d["first"]) else 0.0
	_at = _at.lerp(d["at"], 1.0 - exp(-delta * 9.0))
	_shown = move_toward(_shown, _clear(sim, d), delta * 1.4)
	if _shown <= 0.01:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_figure(_shown)
	for uid: int in d["look"]:
		var m: CombatUnit = sim.unit(uid)
		if m != null and m.active():
			_gaze(m)
	_mesh.surface_end()
	if _name_left > 0.0:
		_name_left -= delta
		_name.visible = true
		_name.text = str(d["name"])
		_name.position = ArenaView.to3(_at, 0.05) + Vector3(0, 0, 0.55)
		_name.modulate = Color(CHALK, _shown * minf(1.0, _name_left))
		_name.outline_modulate.a = _name.modulate.a


## Strong while somebody believes in it, plain while the squad is among itself, hardly there in the middle of a brawl or once they all know.
func _clear(sim: CombatSimulator, d: Dictionary) -> float:
	if not EmptyPlace._free(sim):
		return 0.0
	if not (d["look"] as Dictionary).is_empty() or _name_left > 0.0:
		return 1.0
	for u: CombatUnit in sim.units:
		if u.active() and not u.hidden and u.pos.distance_to(d["at"]) < (1.8 if u.team == 1 else 0.5):
			return 0.2
	return 0.35 if bool(d["out"]) and not sim.in_it(1).is_empty() else 0.75


func _figure(alpha: float) -> void:
	var breath: float = sin(_age * 1.5)
	var foot: Vector3 = ArenaView.to3(_at, 0.06)
	var c: Color = Color(CHALK, alpha * (0.82 + 0.18 * breath))
	var line: Array[Vector3] = []
	for side: float in [1.0, -1.0]:
		for i: int in HALF.size():
			var p: Vector2 = HALF[i if side > 0.0 else HALF.size() - 1 - i]
			var chest: float = 1.0 + 0.035 * breath * smoothstep(0.4, 0.7, p.y) * (1.0 - smoothstep(0.8, 0.9, p.y))
			line.append(foot + Vector3(p.x * side * TALL * 0.62 * chest, p.y * TALL, 0.0))
	for i: int in line.size() - 1:
		_stroke(line[i], line[i + 1], LINE, c)
	for i: int in 20:                    # and where they would have stood
		if i % 2 == 0:
			_stroke(foot + _round(i / 20.0), foot + _round((i + 1) / 20.0), LINE * 0.8, Color(c, c.a * 0.6))


static func _round(part: float) -> Vector3:
	return Vector3(cos(part * TAU) * 0.72, 0.0, sin(part * TAU) * 0.5)


## An open eye over its head and dots from there to the one who is not there.
func _gaze(m: CombatUnit) -> void:
	var top: Vector3 = arena.shown_position(m.uid) + Vector3(0, float(MonsterFactory.row(m.kind).get("tall", ArenaView.HEAD_TOP_FOE)) + 0.55, 0)
	var x: Vector3 = arena.camera.global_basis.x
	var y: Vector3 = arena.camera.global_basis.y
	for lid: float in [1.0, -1.0]:
		for i: int in 8:
			var a: float = i / 8.0
			var b: float = (i + 1) / 8.0
			_stroke(top + x * (a - 0.5) * 1.1 + y * sin(a * PI) * 0.3 * lid, top + x * (b - 0.5) * 1.1 + y * sin(b * PI) * 0.3 * lid, 0.08, SIGHT)
	_stroke(top - x * 0.12, top + x * 0.12, 0.24, SIGHT)
	var from: Vector3 = arena.shown_position(m.uid) + Vector3(0, ArenaView.CHEST_FOE + 0.6, 0)
	var to: Vector3 = ArenaView.to3(_at, TALL * 0.7)
	var far: float = from.distance_to(to)
	var n: int = maxi(1, floori(far / 0.45))
	for i: int in n:
		var k: float = (i + fmod(_age * 1.6, 1.0)) / n
		if k < 0.96:
			_stroke(from.lerp(to, k), from.lerp(to, minf(1.0, k + 0.22 / far)), 0.06, Color(SIGHT, 0.85))


func _stroke(a: Vector3, b: Vector3, wide: float, c: Color) -> void:
	var along: Vector3 = b - a
	var side: Vector3 = along.cross(arena.camera.global_basis.z).normalized() * wide * 0.5
	var over: Vector3 = along.normalized() * wide * 0.25      # so that corners close
	for p: Vector3 in [a - over - side, a - over + side, b + over + side, a - over - side, b + over + side, b + over - side]:
		_mesh.surface_set_color(c)
		_mesh.surface_add_vertex(p)
