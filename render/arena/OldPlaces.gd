class_name OldPlaces extends Node3D
## What a place and two people have to do with each other, without a word more than it takes. A stake with a strip of cloth stands where one
## of ours died on this floor, in the colour they wore. And now and then, while it is quiet enough, a thin line goes from one to another
## whose arc is not over (see core/mesh/Arcs.gd). It only reads the fight.

const MOST: int = 3                    # stakes on one floor: the latest
const SHOWS: float = 2.6
const NEAR: float = 9.0
const LINE: Color = Color("ffd99a")

var arena: ArenaView
var _ties: Array[Dictionary] = []
var _wait: float = 7.0                 # the first seconds belong to the fight
var _shown: int = 0
var _now: Dictionary = {}
var _t: float = 0.0
var _mesh: ImmediateMesh


func _ready() -> void:
	var s: GameSession = GameState.session
	if s == null:
		set_process(false)                   # nothing to draw without a run
		return
	for f: Dictionary in here(s, arena.sim.bp):
		_stake(arena.to3(Vector2(f["spot"][0], f["spot"][1])), Carriage.colour(f["visual"]))
	_ties = Arcs.in_fight(s, arena.sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.hero != null).map(func(u: CombatUnit) -> String: return u.hero.hero_id), arena.sim.bp.floor_number)
	set_process(not _ties.is_empty())
	_mesh = ImmediateMesh.new()
	var n: MeshInstance3D = MeshInstance3D.new()
	n.mesh = _mesh
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = _plain(true)
	add_child(n)


## The dead of this floor whose place is known and is still a place where somebody can stand.
static func here(s: GameSession, bp: FloorBlueprint) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(s.memorial.fallen.size() - 1, -1, -1):
		var f: Dictionary = s.memorial.fallen[i]
		if int(f.get("floor", 0)) == bp.floor_number and (f.get("spot", []) as Array).size() == 2 and out.size() < MOST \
				and Rect2(Vector2.ZERO, bp.size).has_point(Vector2(f["spot"][0], f["spot"][1])):
			out.append(f)
	return out


static func _plain(clear: bool) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if clear:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
	return m


func _stake(at: Vector3, color: Color) -> void:
	var m: ImmediateMesh = ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood: Color = Color("3a2a20")
	var ink: Color = Color("0d0a10")
	for part: Array in [[ink, 0.075, -0.02], [wood, 0.045, 0.0]]:            # the ink line is the same thing, a little wider, behind it
		_flat(m, [Vector3(-part[1], 0, part[2]), Vector3(part[1], 0, part[2]), Vector3(part[1] * 0.8 + 0.05, 1.18, part[2]), Vector3(-part[1] * 0.8 + 0.05, 1.18, part[2])], part[0])
		var w: float = float(part[1]) - 0.045
		_flat(m, [Vector3(0.02 - w, 0.90 + w, part[2] + 0.01), Vector3(0.40 + w, 0.80 + w, part[2] + 0.01), Vector3(0.34 + w, 0.52 - w, part[2] + 0.01), Vector3(0.03 - w, 0.72 - w, part[2] + 0.01)], part[0] if part[0] == ink else color)
		_flat(m, [Vector3(0.03 - w, 0.74 + w, part[2] + 0.02), Vector3(0.16 + w, 0.68 + w, part[2] + 0.02), Vector3(0.22 + w, 0.30 - w, part[2] + 0.02), Vector3(0.12 - w, 0.34 - w, part[2] + 0.02)], part[0] if part[0] == ink else color.darkened(0.28))
	m.surface_end()
	var n: MeshInstance3D = MeshInstance3D.new()
	n.mesh = m
	n.material_override = _plain(false)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.transform = Transform3D(arena.people._lean, at)
	add_child(n)


static func _flat(m: ImmediateMesh, c: Array, color: Color) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		m.surface_set_color(color)
		m.surface_add_vertex(c[i])


func _process(delta: float) -> void:
	_mesh.clear_surfaces()
	if GameState.paused or arena.sim.outcome != "":
		return
	if not _now.is_empty():
		_t += delta
		_draw_line()
		if _t > SHOWS:
			_now = {}
		return
	_wait -= delta
	if _wait > 0.0 or _shown >= int(Arcs.rules()["fight_most"]):
		return
	for i: int in _ties.size():
		var tie: Dictionary = _ties[i]
		var a: CombatUnit = _unit(tie["a"])
		var b: CombatUnit = _unit(tie["b"]) if tie["b"] != "" else null
		if a == null or tie["b"] != "" and (b == null or a.pos.distance_to(b.pos) > NEAR):
			continue
		_now = {"a": a, "b": b}
		_t = 0.0
		_shown += 1
		_wait = float(Arcs.rules()["fight_every"])
		_ties.append(_ties.pop_at(i))
		arena.overlay.say(a.uid, str(tie["words"]), LINE, 1)
		return


func _unit(id: String) -> CombatUnit:
	for u: CombatUnit in arena.sim.units:
		if u.team == 0 and u.hero != null and u.hero.hero_id == id and u.active():
			return u
	return null


## On the ground, so that it never lies on anybody.
func _draw_line() -> void:
	if _now["b"] == null or not (_now["a"] as CombatUnit).active() or not (_now["b"] as CombatUnit).active():
		return
	var a: Vector3 = arena.to3((_now["a"] as CombatUnit).pos, 0.06)
	var b: Vector3 = arena.to3((_now["b"] as CombatUnit).pos, 0.06)
	var way: Vector3 = (b - a).normalized()
	if a.distance_to(b) < 1.2:
		return
	var side: Vector3 = way.cross(Vector3.UP).normalized() * 0.035
	var there: float = smoothstep(0.0, 0.5, _t)
	var c: Color = Color(LINE, 0.75 * smoothstep(SHOWS, SHOWS - 0.7, _t))
	a += way * 0.5
	b = a.lerp(b - way * 0.5, there)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_flat(_mesh, [a - side, a + side, b + side, b - side], c)
	_mesh.surface_end()
