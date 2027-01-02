class_name Beams extends RefCounted
## Light that falls through what is left of a roof, and the dust in it. Only in great stone houses, only on a clear day, and never more
## than three: it is there to say how high the room was.

const HALLS: Array[String] = ["abbey", "palace", "university", "theatre", "tombs", "prison"]
const MOST: int = 3


static func fits(bp: FloorBlueprint, night: bool) -> bool:
	return not night and bp.weather in ["", "clear"] and HALLS.has(str(bp.place.get("kind", ""))) and not bp.rooms.is_empty()


## fall: the way the sun falls. Nothing of it casts or takes a shadow.
static func build(bp: FloorBlueprint, fall: Vector3, color: Color) -> Node3D:
	var all: Node3D = Node3D.new()
	var rooms: Array[Rect2] = bp.rooms.duplicate()
	var first: Vector2 = bp.rooms[clampi(bp.start_room, 0, bp.rooms.size() - 1)].get_center()      # from where they come in: the largest may never be seen
	rooms.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.get_center().distance_squared_to(first) < b.get_center().distance_squared_to(first))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var air: CitadelAir = CitadelAir.new()
	all.add_child(air)
	var dust: Array = []
	var warm: Color = color.lerp(Color("ffd9a0"), 0.6)
	var along: Vector3 = Vector3(fall.x, 0, fall.z).limit_length(0.8) / maxf(0.5, -fall.y)
	for i: int in mini(MOST, rooms.size()):
		var at: Vector2 = rooms[i].get_center() + Vector2(1.2 - i, -0.8)
		var foot: Vector3 = Vector3(at.x, 0.05, at.y)
		for n: int in 3:                           # one window in three parts, each a little weaker
			var side: Vector3 = Vector3(1.15 * (n - 1), 0, 0.12 * n)
			_shaft(tool, foot + side, foot + side - along * 4.4 + Vector3(0, 4.4, 0), 0.36, Color(warm, [0.14, 0.24, 0.12][n]))
		dust.append(foot - along * 1.6 + Vector3(0, 1.6, 0))
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var light: MeshInstance3D = MeshInstance3D.new()
	light.mesh = tool.commit()
	light.material_override = m
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.add_child(light)
	air.ready.connect(func() -> void: air.motes(dust, color))
	return all


## Strong in the middle and nothing at the edges; it comes out of nothing above, where one would see the roof, and is gone a hand above the ground.
static func _shaft(tool: SurfaceTool, low: Vector3, high: Vector3, half: float, color: Color) -> void:
	var w: Vector3 = Vector3(half, 0, 0)
	var steps: Array = [[0.0, 0.0], [0.16, 1.0], [0.6, 0.55], [1.0, 0.0]]                    # how far up, and how bright
	for i: int in steps.size() - 1:
		var a: Vector3 = low.lerp(high, steps[i][0])
		var b: Vector3 = low.lerp(high, steps[i + 1][0])
		var ca: Color = Color(color, color.a * steps[i][1])
		var cb: Color = Color(color, color.a * steps[i + 1][1])
		for side: float in [-1.0, 1.0]:
			for p: Array in [[a, ca], [b, cb], [b + w * side, Color(color, 0.0)], [a, ca], [b + w * side, Color(color, 0.0)], [a + w * side, Color(color, 0.0)]]:
				tool.set_color(p[1])
				tool.add_vertex(p[0])
