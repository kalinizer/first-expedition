class_name NightView extends Node3D
## What an infiltration shows that no other fight does: the ground each guard really sees, how sure he is, how far
## steps carry, and whoever is in the cage. It asks NightWatch for all of it, so the picture cannot say anything else.

const RAYS: int = 12
const STEP: float = 0.75
const CALM: Color = Color("e9dcb8")
const SURE: Color = Color("e0392f")

var sim: CombatSimulator
var _mesh: Dictionary = {}               # uid -> MeshInstance3D
var _seen: Dictionary = {}               # uid -> what it was drawn from
var _look: StandardMaterial3D = StandardMaterial3D.new()
var _was: Vector2
var _walks: float = 0.0


func _init(s: CombatSimulator) -> void:
	sim = s
	_was = sim.night["at"]
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.vertex_color_use_as_albedo = true
	_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_look.disable_fog = true
	_look.render_priority = -2


func draw(marks: GroundMarks, people: LiveFigures, delta: float) -> void:
	var on: Dictionary = {}
	for g: CombatUnit in NightWatch.guards(sim):
		on[g.uid] = true
		var sure: float = g.watch["sure"]
		if not _mesh.has(g.uid):
			var m: MeshInstance3D = MeshInstance3D.new()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position.y = 0.045
			add_child(m)
			_mesh[g.uid] = m
		var now: Array = [g.pos.snapped(Vector2(0.1, 0.1)), snappedf(g.facing.angle(), 0.06), snappedf(sure, 0.1), float(sim.night["light_left"]) > 0.0]
		if _seen.get(g.uid) != now:
			_seen[g.uid] = now
			(_mesh[g.uid] as MeshInstance3D).mesh = _field(g, CALM.lerp(SURE, sure))
		if sure > 0.02:
			marks.disc(ArenaView.to3(g.pos), 0.95, CALM.lerp(SURE, sure), 1, sure)
	for uid: int in _mesh:
		(_mesh[uid] as Node3D).visible = on.has(uid)
	if NightWatch.quiet(sim):
		for u: CombatUnit in sim.living(0):
			var far: float = NightWatch.loud(sim, u)
			if far > 1.8:
				marks.disc(ArenaView.to3(u.pos), far, Color(CALM, 0.35), 3)
	_captive(marks, people, delta)


## The ground he sees, cell by cell, stronger where he sees better. It reaches further where a fire helps him.
func _field(g: CombatUnit, color: Color) -> ArrayMesh:
	var points: PackedVector3Array = []
	var colors: PackedColorArray = []
	var half: float = acos(NightWatch.CONE)
	var from: float = g.facing.angle() - half
	var wide: float = half * 2.0 / RAYS
	for i: int in RAYS:
		var mid: Vector2 = Vector2.from_angle(from + wide * (i + 0.5))
		for k: int in ceili(NightWatch.UNDER_FLARE / STEP):
			var p: Vector2 = g.pos + mid * STEP * (k + 0.5)
			if not Rect2(Vector2.ZERO, sim.bp.size).has_point(p):
				break
			var s: float = NightWatch.sight(sim, g, p)
			if s <= 0.0:
				if NightWatch.walled(sim.bp, g.pos, p):
					break
				continue
			var c: Color = Color(color, 0.06 + 0.17 * s)
			var near: float = STEP * k
			var a: Vector3 = ArenaView.to3(g.pos + Vector2.from_angle(from + wide * i) * near)
			var b: Vector3 = ArenaView.to3(g.pos + Vector2.from_angle(from + wide * (i + 1)) * near)
			var d: Vector3 = ArenaView.to3(g.pos + Vector2.from_angle(from + wide * i) * (near + STEP))
			var e: Vector3 = ArenaView.to3(g.pos + Vector2.from_angle(from + wide * (i + 1)) * (near + STEP))
			points.append_array([a, b, e, a, e, d])
			colors.append_array([c, c, c, c, c, c])
	var out: ArrayMesh = ArrayMesh.new()
	if points.is_empty():
		return out
	var parts: Array = []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_COLOR] = colors
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	out.surface_set_material(0, _look)
	return out


func _captive(marks: GroundMarks, people: LiveFigures, delta: float) -> void:
	var n: Dictionary = sim.night
	if n["out"] or not n.has("who"):
		return
	var visual: Dictionary = n["who"]["visual"]
	var free: bool = float(n["opened"]) >= 1.0
	var at: Vector2 = n["at"]
	var moved: Vector2 = at - _was
	_was = at
	_walks = 0.15 if moved.length() > 0.001 else maxf(0.0, _walks - delta)
	var p: Vector3 = ArenaView.to3(at) if free else ArenaView.to3(sim.bp.cage_at, 1.08)
	if free:
		marks.shadow(p, 0.5)
		marks.disc(p, 0.62, Color(CALM, 0.8), 5)
	elif float(n["opened"]) > 0.0:
		marks.disc(ArenaView.to3(sim.bp.cage), 0.8, CALM, 1, float(n["opened"]))
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(visual, 1, false, true).filter(func(l: String) -> bool: return not l.begins_with("main_") and not l.begins_with("off_"))
	people.add("captive", layers, Palettes.hero_row(visual), p, "walk" if free and _walks > 0.0 else "idle", float(Time.get_ticks_msec()) / 1000.0,
		moved.normalized() if moved.length() > 0.001 else Vector2.LEFT, delta, 0.0, 0.0, 0.0, 1.0 if free else 0.8, {"mood": "worried", "cut": LiveFigures.cut_of(visual)})
