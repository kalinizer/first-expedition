class_name LiftedHouses extends Node3D
## The base while it is being laid out: every building is a piece of its own that can be carried, the ground under each is drawn,
## green or red under the one in hand, and the way on foot from it to where people sleep. Nothing of this is kept: when the
## Master is done, the citadel is built again from the layout. See Layout and LayoutOverlay.

const EASY: Color = Color("8fc06a")
const BAD: Color = Color("e04a32")
const STILL: Color = Color("f6e3b4")
const LINE: float = 0.14                  # metres
const WALKER: float = 7.0                 # metres a second the light goes along the way, about four times as fast as anybody

var citadel: ThreeTerraceCitadel
var c: CitadelState
var _pieces: Dictionary = {}              # key -> {node, from: where it was built}
var _rest: MeshInstance3D                 # the ruins, which stay
var _lines: MeshInstance3D
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _light: MeshInstance3D
var _way: Array[Vector3] = []             # in the world
var _gone: float = 0.0


## coming: a building that is not up yet and is about to be, with the plot it is offered: {id, key}, or {}.
static func make(of: ThreeTerraceCitadel, state: CitadelState, coming: Dictionary = {}) -> LiftedHouses:
	var out: LiftedHouses = LiftedHouses.new()
	out.citadel = of
	out.c = state
	if not coming.is_empty():
		var spots: Dictionary = state.plots.duplicate()
		spots[coming["id"]] = coming["key"]
		ThreeTerraceCitadel.apply_plots(spots)
	for key: String in Layout.movable(state):
		var id: String = coming["id"] if key == coming.get("key", "") else Layout.building(state, key)
		if not FacilityBuilder.DEFAULT.has(id):
			continue
		var k: CitadelKit = CitadelKit.new()
		k.swap = GroundBuilder.materials()
		FacilityBuilder.build(k, id, maxi(1, state.level(id)))
		var node: MeshInstance3D = k.node()
		out._pieces[key] = {"node": node, "from": ThreeTerraceCitadel.move_of(id)}
		out.add_child(node)
	var still: CitadelKit = CitadelKit.new()
	still.swap = GroundBuilder.materials()
	for id: String in ThreeTerraceCitadel.RUINS:
		FacilityBuilder.ruin(still, id, of._site(id))
	out._rest = still.node()
	out.add_child(out._rest)
	return out


func _ready() -> void:
	_lines = MeshInstance3D.new()
	_lines.mesh = _mesh
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.material_override = _paint(true)
	add_child(_lines)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.42
	ball.height = 0.84
	ball.radial_segments = 12
	ball.rings = 6
	_light = MeshInstance3D.new()
	_light.mesh = ball
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.material_override = _paint(false)
	(_light.material_override as StandardMaterial3D).albedo_color = STILL
	_light.visible = false
	add_child(_light)


static func _paint(see_through: bool) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 20
	if see_through:
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _process(delta: float) -> void:
	for node: Node3D in citadel._made:              # an hour may strike and build one of them again
		if node != null:
			node.visible = false
	_light.visible = _way.size() > 1
	if not _light.visible:
		return
	_gone += delta * WALKER
	var left: float = _gone
	for i: int in range(1, _way.size()):
		var far: float = _way[i].distance_to(_way[i - 1])
		if left < far:
			_light.position = _way[i - 1].lerp(_way[i], left / far) + Vector3(0, 0.7, 0)
			return
		left -= far
	_gone = 0.0


func let_go() -> void:
	for node: Node3D in citadel._made:
		if node != null:
			node.visible = true
	queue_free()


## Draws the base as this layout has it. held: the thing in hand and what is wrong with it there. picked: the one that is chosen.
func show_plan(plan: Dictionary, picked: String, bad: bool, lifted: bool) -> void:
	for key: String in _pieces:
		var it: Dictionary = Layout.spot(plan, key)
		var node: MeshInstance3D = _pieces[key]["node"]
		var id_cell: String = key if key.contains("/") else _cell(key)
		if it.is_empty() or id_cell == "":
			node.visible = false
			continue
		node.visible = true
		node.transform = ThreeTerraceCitadel._move(id_cell, it) * (_pieces[key]["from"] as Transform3D).affine_inverse()
		if lifted and key == picked:
			node.position.y += 0.9
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for shelf: String in ["cells", "plots"]:
		for key: String in plan[shelf]:
			var it: Dictionary = plan[shelf][key]
			if not Layout.may_move(c, key) or not Wards.open(c, int(it["ward"]) + 1):
				continue
			var mine: bool = key == picked
			_ground_of(it, (BAD if bad else EASY) if mine else STILL, 0.34 if mine and lifted else 0.16 if mine else 0.05, 0.95 if mine else 0.34 if _pieces.has(key) else 0.18, _pieces.has(key))
	for i: int in range(1, _way.size()):
		_stroke(_way[i - 1], _way[i], 0.20, Color(STILL, 0.75))
	_mesh.surface_end()


## The cell whose walls a building on a plot has, from the building it was made for.
func _cell(key: String) -> String:
	for id: String in ThreeTerraceCitadel.GROUND_HOME:
		if c.plots.get(id, "") == key or _coming_on(key) == id:
			return ThreeTerraceCitadel.cell_of(ThreeTerraceCitadel.GROUND_HOME[id], ThreeTerraceCitadel._home_ward(ThreeTerraceCitadel.GROUND_HOME[id]))
	return ""


func _coming_on(key: String) -> String:
	return str(get_meta("coming", "")) if str(get_meta("on", "")) == key else ""


func show_way(plan: Dictionary, line: Array[Vector3]) -> void:
	_way.clear()
	for p: Vector3 in line:
		_way.append(Vector3(p.x, float(plan["heights"][int(p.z)]) + 0.14, p.y))
	_gone = 0.0


func _ground_of(it: Dictionary, color: Color, fill: float, edge: float, door: bool) -> void:
	var y: float = ThreeTerraceCitadel.FLOOR[int(it["ward"])] + 0.12
	var q: Array = Array(Layout.corners(it)).map(func(p: Vector2) -> Vector3: return Vector3(p.x, y, p.y))
	for i: Vector3i in [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]:
		for k: int in [i.x, i.y, i.z]:
			_mesh.surface_set_color(Color(color, fill))
			_mesh.surface_add_vertex(q[k])
	for i: int in 4:
		_stroke(q[i], q[(i + 1) % 4], LINE, Color(color, edge))
	if door:                                       # which side people go in by
		var at: Vector2 = it["at"]
		var size: Vector2 = it["size"]
		for p: Vector2 in [Vector2(-0.7, size.y / 2.0 + 0.25), Vector2(0.7, size.y / 2.0 + 0.25), Vector2(0, size.y / 2.0 + 1.15)]:
			var w: Vector2 = at + HomePlan.turned(p, it["yaw"])
			_mesh.surface_set_color(Color(color, edge))
			_mesh.surface_add_vertex(Vector3(w.x, y, w.y))


func _stroke(a: Vector3, b: Vector3, wide: float, color: Color) -> void:
	var side: Vector3 = (b - a).cross(Vector3.UP).normalized() * wide / 2.0
	for p: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
		_mesh.surface_set_color(color)
		_mesh.surface_add_vertex(p)
