class_name MotionView extends MeshInstance3D
## Shows why bodies move as they do, over the fight. Start the game with -- --motion, or: MotionView.over(arena.people)
##   green dot   a foot that carries weight and does not move       red dot   a foot in the air
##   blue        where they are going, and how fast                 yellow    where they look
##   white       a blow going through them                          number    what the clip is called, how long the strides are

var people: LiveFigures
var _lines: ImmediateMesh = ImmediateMesh.new()
var _names: Dictionary = {}


static func over(figures: LiveFigures) -> MotionView:
	var v: MotionView = MotionView.new()
	v.people = figures
	figures.add_child(v)
	return v


func _ready() -> void:
	mesh = _lines
	top_level = true
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.no_depth_test = true
	material_override = m


func _process(_delta: float) -> void:
	_lines.clear_surfaces()
	var drawn: Dictionary = {}
	for who: Variant in people._bodies:
		var b: LiveFigures.Body = people._bodies[who]
		if b.motion.stands.is_finite():
			drawn[who] = b
	for who: Variant in _names.keys():
		if not drawn.has(who):
			_names[who].queue_free()
			_names.erase(who)
	if drawn.is_empty():
		return
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for who: Variant in drawn:
		var b: LiveFigures.Body = drawn[who]
		var m: Motion.State = b.motion
		var at: Vector3 = b.node.position
		var chest: Vector3 = at + Vector3(0, 1.2, 0)
		_line(at, at + m.going * 0.4, Color("38bdf8"))
		_line(chest, chest + Vector3(sin(b.yaw + m.gaze), 0, cos(b.yaw + m.gaze)) * 0.9, Color("fbbf24"))
		_line(chest, chest + Basis(Vector3.UP, b.yaw) * Vector3(m.knock.y, 0, m.knock.x) * 3.0, Color.WHITE)
		for f: Array in m.foot:
			var where: Vector3 = b.node.transform * people._between(b) * b.bones.get_bone_global_pose(f[2]).origin
			var c: Color = Color("ef4444").lerp(Color("22c55e"), f[6])
			_line(where - Vector3(0.09, 0, 0), where + Vector3(0.09, 0, 0), c)
			_line(where - Vector3(0, 0.09, 0), where + Vector3(0, 0.09, 0), c)
		var name_of: Label3D = _names.get(who)
		if name_of == null:
			name_of = Label3D.new()
			name_of.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			name_of.no_depth_test = true
			name_of.pixel_size = 0.003
			add_child(name_of)
			_names[who] = name_of
		name_of.text = "%s %.2f" % [b.act, m.big]
		name_of.position = at + Vector3(0, 2.3, 0)
	_lines.surface_end()


func _line(from: Vector3, to: Vector3, c: Color) -> void:
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(from)
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(to)
