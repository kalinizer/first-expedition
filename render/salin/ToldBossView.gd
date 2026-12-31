class_name ToldBossView extends Node3D
## Draws a part of Salin over a fight. It only reads: arena.sim.
## The Told: a part they agree on is plain, nothing is drawn on it. A disputed one wears two pale outlines beside each other that never
## settle. In the seconds in which blows go through it they part and flare. One that somebody holds for a while has a single steady line.
## The boss is one mesh, so an outline stands at the bone the part hangs on and is not the part itself.

const PALE: Color = Color("dfe8ff")
const HELD: Color = Color("ffd98a")
const WARN: float = 0.5                  # seconds before a flicker in which it can be seen coming
const BONES: Dictionary = {              # the first the body has
	"shield": ["shield", "hand_l"], "helm": ["head"], "crown": ["head"], "antler": ["head"], "horn": ["pelvis", "hips"], "keys": ["hips", "pelvis"], "chain": ["spine_03", "chest", "spine"],
	"throat": ["neck", "head"], "arm": ["lowerarm_r", "fore_r"], "knee": ["calf_r", "shank_r"], "leg": ["shank_r", "thigh_r"], "wing": ["wing_r"]}

var arena: ArenaView
var _lines: ImmediateMesh = ImmediateMesh.new()
var _age: float = 0.0
var _said: float = -9.0


func _ready() -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _lines
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = 3
	node.material_override = m
	add_child(node)
	GameState.raid_ticked.connect(_on_tick)


func _exit_tree() -> void:
	if GameState.raid_ticked.is_connected(_on_tick):
		GameState.raid_ticked.disconnect(_on_tick)


## A word where a blow went through, not one for each.
func _on_tick(sim: CombatSimulator) -> void:
	if sim != arena.sim or ToldBoss.of(sim).is_empty():
		return
	for e: Dictionary in sim.events:
		if e["t"] == "told_miss" and _age - _said > 0.7:
			var boss: CombatUnit = sim.unit(e["uid"])
			_said = _age
			arena.overlay.number(boss.uid, ArenaView.to3(boss.pos, ArenaView.CHEST_BOSS), "through", PALE, 0.9, Vector2(0, -1))
		elif e["t"] == "told_solid" and str(e["part"]) != "":
			Sound.play("chime")


func _process(delta: float) -> void:
	_age += delta
	_lines.clear_surfaces()
	var sim: CombatSimulator = arena.sim
	if sim == null:
		return
	var told: Dictionary = ToldBoss.of(sim)
	if told.is_empty() or arena.camera == null:
		return
	var boss: CombatUnit = sim.unit(int(told["uid"]))
	if boss == null or not boss.active():
		return
	var gone: bool = ToldBoss.out(sim)
	var left: float = float(Tables.table("salin_boss")["cycle"]) - float(told["out"]) - fposmod(sim.time, float(Tables.table("salin_boss")["cycle"]))
	var soon: float = 0.0 if gone or float(told["out"]) <= 0.0 else clampf(1.0 - left / WARN, 0.0, 1.0)
	var quads: Array = []
	for p: Dictionary in told["parts"]:
		if p["solid"] or ToldBoss.broken(sim, p["id"]):
			continue
		var at: Vector3 = _place(boss, p["id"])
		if sim.time < float(p["until"]):
			_outline(quads, p, at, Vector2.ZERO, Color(HELD, 0.95), 0.07)
			continue
		var apart: float = 0.16 if not gone else 0.34
		apart += 0.12 * soon
		var step: int = int(_age * (7.0 if not gone else 16.0))          # it jumps, it does not float
		for side: int in 2:
			var way: float = -1.0 if side == 0 else 1.0
			var lit: bool = (step + side) % 2 == 0
			var shift: Vector2 = Vector2(way * apart, 0.05 * way * (1.0 if step % 3 == 0 else -1.0))
			_outline(quads, p, at, shift, Color(PALE, (0.95 if lit else 0.35) if gone else (0.62 if lit else 0.34) + 0.25 * soon), 0.075 if gone else 0.055)
	if quads.is_empty():
		return
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in quads:
		_lines.surface_set_color(q[4])
		for i: int in [0, 1, 2, 0, 2, 3]:
			_lines.surface_add_vertex(q[i])
	_lines.surface_end()


## Where a part is on the body just now.
func _place(boss: CombatUnit, id: String) -> Vector3:
	var b: LiveFigures.Body = arena.people._bodies.get(boss.uid)
	if b != null and id != ToldBoss.BODY:
		for bone: String in BONES.get(id, []):
			var n: int = b.bones.find_bone(bone)
			if n >= 0:
				return b.bones.global_transform * b.bones.get_bone_global_pose(n).origin
	return ArenaView.to3(boss.pos, 0.0 if id == ToldBoss.BODY else ArenaView.CHEST_BOSS)


## The shape of a part in metres, across and up, from its place.
static func shape(p: Dictionary) -> PackedVector2Array:
	var out: PackedVector2Array = []
	match str(p["hit"]):
		"guard":
			return [Vector2(-0.6, 0.75), Vector2(0.6, 0.75), Vector2(0.6, -0.35), Vector2(0.0, -0.9), Vector2(-0.6, -0.35)]
		"body":                          # shoulders and head, down to the feet
			for i: int in 13:             # a tall arch, open at the feet
				var a: float = PI - PI * i / 12.0
				out.append(Vector2(cos(a) * 1.0, 2.2 + sin(a) * 1.5))
			out.insert(0, Vector2(-0.95, 0.2))
			out.append(Vector2(0.95, 0.2))
			return out
		"flank":
			return [Vector2(0.0, 0.42), Vector2(0.34, 0.0), Vector2(0.0, -0.42), Vector2(-0.34, 0.0)]
	for i: int in 10:
		out.append(Vector2.from_angle(TAU * i / 10.0) * 0.38)
	return out


func _outline(quads: Array, p: Dictionary, at: Vector3, shift: Vector2, color: Color, wide: float) -> void:
	var eye: Basis = arena.camera.global_basis
	var pts: PackedVector2Array = shape(p)
	var open: bool = p["hit"] == ToldBoss.BODY
	if open:                             # it goes round everything else, so it stays behind it
		color.a *= 0.55
	for i: int in pts.size() - int(open):
		var a: Vector2 = pts[i] + shift
		var b: Vector2 = pts[(i + 1) % pts.size()] + shift
		var n: Vector2 = (b - a).normalized().orthogonal() * wide * 0.5
		var along: Vector2 = (b - a).normalized() * wide * 0.4
		quads.append([_at(eye, at, a - along + n), _at(eye, at, b + along + n), _at(eye, at, b + along - n), _at(eye, at, a - along - n), color])


static func _at(eye: Basis, at: Vector3, v: Vector2) -> Vector3:
	return at + eye.x * v.x + eye.y * v.y
