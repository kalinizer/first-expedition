class_name WinterView extends Node3D
## What Floors 21 to 30 show that no other floor does: hearths that burn or have gone out, ice on the floor, snow that comes in
## gusts, and what moves under it. It asks CombatSimulator.winter and Winter for all of it. The rules are in core/combat/Winter.gd.

const SNOW: Color = Color("eef4fb")
const WARM: Color = Color("ff9a45")
const FLAKES: int = 260

var sim: CombatSimulator
var place: ArenaSet
var _lamps: Array[OmniLight3D] = []
var _burn: Array[float] = []             # how high each hearth burns, 0 to 1
var _ice: Array[MeshInstance3D] = []
var _air: ShaderMaterial
var _blow: float = 0.0
var _gone: float = 0.0
var _age: float = 0.0
var _furrow: Dictionary = {}             # uid -> where the last heap of snow over a worm was thrown up


func _init(s: CombatSimulator, p: ArenaSet) -> void:
	sim = s
	place = p
	for f: Dictionary in sim.winter["fires"]:
		var l: OmniLight3D = OmniLight3D.new()       # for people: the ground has its own, see ArenaSet.set_hearth
		l.position = ArenaView.to3(f["at"], 1.1) + Vector3(0, 0, 0.6)
		l.light_color = WARM
		l.omni_range = 6.0
		l.light_cull_mask = 2
		add_child(l)
		_lamps.append(l)
		_burn.append(1.0 if bool(f["lit"]) else 0.0)
	if float(sim.bp.winter.get("blow", 0.0)) > 0.0:
		_snow()


func _snow() -> void:
	var r: DeterministicStream = DeterministicStream.new(sim.bp.floor_number)
	_air = ShaderMaterial.new()
	_air.shader = preload("res://render/shaders/arena_gust.gdshader")
	_air.set_shader_parameter("room", Vector2(sim.bp.size.x + 28.0, 0.0))
	_air.set_shader_parameter("sky_light", (place.light["ambient"] as Color).lerp(Color.WHITE, 0.75))
	_air.render_priority = 1
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	q.material = _air
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.custom_aabb = AABB(Vector3(-16, -1, -14), Vector3(sim.bp.size.x + 32, 14, sim.bp.size.y + 24))
	mm.instance_count = FLAKES
	for i: int in FLAKES:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(r.range_f(0.0, sim.bp.size.x + 28.0), 0.0, r.range_f(-10.0, sim.bp.size.y + 6.0))))
		mm.set_instance_custom_data(i, Color(r.randf01(), r.range_f(0.6, 1.4), r.range_f(0.05, 0.12), r.randf01()))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	Quality.follow(node, "mist")


func draw(marks: GroundMarks, fx: Fx, delta: float) -> void:
	_age += delta
	_blow = move_toward(_blow, 1.0 if Winter.blowing(sim) else 0.0, delta * 1.6)
	if _air != null:
		_gone += delta * lerpf(1.0, 17.0, _blow)
		_air.set_shader_parameter("blow", _blow)
		_air.set_shader_parameter("gone", _gone)
		place.set_gust(_blow)
	_hearths(marks, fx, delta)
	_floor()
	for u: CombatUnit in sim.units:
		if u.team == 0 or not u.active():
			continue
		if u.hidden:
			_under(u, fx)
		elif MonsterFactory.row(u.kind).get("does", "") == "lure":
			var beat: float = 1.0 + 0.10 * sin(_age * 7.0 + u.uid)
			fx.hold(Fx.GLOW, ArenaView.to3(u.pos, 1.7) + Vector3(0, 0, 0.2), Vector2.ONE * 3.4 * beat, Color("ffb04a", 0.55), 0.0)


func _hearths(marks: GroundMarks, fx: Fx, delta: float) -> void:
	var fires: Array = sim.winter["fires"]
	for i: int in fires.size():
		var f: Dictionary = fires[i]
		_burn[i] = move_toward(_burn[i], 1.0 if bool(f["lit"]) else 0.0, delta * 2.2)
		var b: float = _burn[i]
		var beat: float = 1.0 + 0.08 * sin(_age * 11.0 + i * 2.0)
		place.set_hearth(i, b)
		_lamps[i].light_energy = 1.7 * b * beat
		var at: Vector3 = ArenaView.to3(f["at"])
		var warm: float = Winter.table()["warm"]
		if b > 0.02:
			var lean: Vector3 = Vector3(-0.35 * _blow, 0, 0)
			marks.disc(at, warm, Color(WARM, 0.55 * b), 5)
			fx.hold(Fx.GLOW, at + Vector3(0, 0.10, 0), Vector2.ONE * warm * 2.0, Color("ff7a28", 0.12 * b * beat), 0.0, 0.0, "flat")
			fx.hold(Fx.GLOW, at + Vector3(0, 0.7, 0.05), Vector2.ONE * 3.6 * beat * b, Color("ff7a28", 0.26), 0.0)
			fx.hold(Fx.FLAME, at + lean + Vector3(0, 0.85, 0.1), Vector2(1.2, 1.9 * beat) * b, Color("ff7416"), 0.0, 1.0, "up", -0.5 * _blow, fmod(i * 0.37, 1.0))
		else:
			marks.disc(at, warm, Color("8fa8c0", 0.35), 5)
			var work: float = float(f["work"]) / float(Winter.table()["relight"])
			if work > 0.0:
				fx.hold(Fx.SPARKLE, at + Vector3(0, 0.5, 0.1), Vector2(1.0, 1.4), Color(WARM, 0.4 + 0.6 * work), fmod(_age, 1.0), 0.0, "up")
			if fmod(_age + i * 0.6, 1.4) < delta:
				fx.play(Fx.SMOKE, at + Vector3(0, 0.5, 0), Vector2.ONE * 0.7, Color("6c7480", 0.6), 2.0, 0.9, "face", 0.0, Vector3(0.2, 0.9, 0), 1.2)


func _floor() -> void:
	var all: Array = sim.winter["ice"]
	while _ice.size() < all.size():
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = preload("res://render/shaders/arena_frost.gdshader")
		m.set_shader_parameter("noise", preload("res://assets/noise.png"))
		m.set_shader_parameter("deep", (place.light["ambient"] as Color).lerp(Color("2c6c98"), 0.8))
		m.render_priority = -2
		var q: PlaneMesh = PlaneMesh.new()
		q.size = Vector2.ONE * 2.0
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = q
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_ice.append(node)
	for i: int in _ice.size():
		_ice[i].visible = i < all.size()
		if i < all.size():
			var r: float = all[i]["radius"]
			_ice[i].position = ArenaView.to3(all[i]["at"], 0.03)
			_ice[i].scale = Vector3(r, 1.0, r) * 1.08


## Somebody nobody can see: a worm lifts the snow it goes through, and the hart leaves only breath.
func _under(u: CombatUnit, fx: Fx) -> void:
	var last: Vector2 = _furrow.get(u.uid, Vector2.INF)
	if last.distance_to(u.pos) < 0.45:
		return
	_furrow[u.uid] = u.pos
	if MonsterFactory.row(u.kind).get("does", "") == "burrow":
		fx.play(Fx.SMOKE, ArenaView.to3(u.pos, 0.18), Vector2.ONE * 1.5, SNOW, 1.6, 1.0, "face", 0.0, Vector3(0, 0.12, 0), -0.25)
		fx.play(Fx.SMOKE, ArenaView.to3(u.pos + Vector2(0.3, 0.2), 0.1), Vector2.ONE * 0.9, SNOW.darkened(0.12), 2.2, 1.0, "face", 0.0, Vector3(0, 0.05, 0), -0.1)
	else:
		fx.play(Fx.SMOKE, ArenaView.to3(u.pos, 1.5), Vector2.ONE * 1.3, Color(SNOW, 0.5), 0.9, 0.7, "face", 0.0, Vector3(0.3, 0.4, 0), 0.8)
