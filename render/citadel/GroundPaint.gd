class_name GroundPaint extends SubViewport
## What living here does to the ground, painted once into one small picture that every floor reads from above:
## red is how worn a spot is, green how dark (soot, and the foot of walls), blue how much grows or stands wet there.
## The ways are the ones CitadelCrowd really walks, so the ground is worn where people go and green where they do not.

const SIZE: int = 512
## Who goes where, and how often. Ground that nobody has built on yet is left out.
const WAYS: Array[Array] = [["barracks", "mess", 3], ["barracks", "yard", 2], ["barracks", "plaza", 2], ["barracks", "memorial", 1], ["barracks", "smithy", 2],
	["barracks", "workshop", 1], ["plaza", "yard", 1], ["yard", "mess", 1], ["mess", "synthesis", 1], ["mess", "infirmary", 1], ["mess", "altar", 1],
	["mess", "smithy", 1], ["quarters", "mess", 2], ["quarters", "arena", 1], ["quarters", "tactics", 1], ["quarters", "promotion", 1], ["quarters", "gifts", 1]]

var _brush: Node2D
var _area: Rect2
var _levels: Dictionary = {}
var _lost: int = 0
var _root: int = 0


func _init() -> void:
	size = Vector2i(SIZE, SIZE)
	disable_3d = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_brush = Node2D.new()
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_brush.material = m
	_brush.draw.connect(_paint)
	add_child(_brush)


## Paints again for what stands now. seed only moves the ruts about.
func lay(levels: Dictionary, lost: int, seed_value: int) -> void:
	_levels = levels.duplicate()
	_lost = lost
	_root = seed_value
	_area = Rect2(ThreeTerraceCitadel.RING[0].x, ThreeTerraceCitadel.RING[0].y, 0, 0)
	for g: Vector3 in ThreeTerraceCitadel.RING:
		_area = _area.merge(Rect2(g.x - g.z, g.y - g.z, g.z * 2.0, g.z * 2.0))
	_area = _area.grow(1.0)
	_brush.scale = Vector2(SIZE, SIZE) / _area.size
	_brush.position = -_area.position * _brush.scale
	_brush.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var m: ShaderMaterial = CitadelKit.citadel_material()
	m.set_shader_parameter("ground", get_texture())
	m.set_shader_parameter("ground_area", Vector4(_area.position.x, _area.position.y, _area.size.x, _area.size.y))


## Every citadel shares one material, which must not keep a picture that is gone.
func _exit_tree() -> void:
	CitadelKit.citadel_material().set_shader_parameter("ground", null)
	CitadelKit.citadel_material().set_shader_parameter("ground_area", Vector4(0, 0, 0, 0))


func _built(id: String) -> bool:
	return not FacilityBuilder.DEFAULT.has(id) or int(_levels.get(id, FacilityBuilder.DEFAULT[id])) > 0


func _paint() -> void:
	var rng: DeterministicStream = DeterministicStream.derive(_root, "PLACE", 0)
	_edges(rng)
	for w: Array in WAYS:
		if _built(w[0]) and _built(w[1]):
			for i: int in int(w[2]) + 1:
				_way(ThreeTerraceCitadel.PADS[w[0]]["at"], ThreeTerraceCitadel.PADS[w[1]]["at"], rng)
	var fire: Vector3 = Vector3(-5.6, 0, 12.0) + ThreeTerraceCitadel.ward_offset(Vector3(-5.6, 0, 12.0))
	var lanterns: Vector3 = Vector3(ThreeTerraceCitadel.LANTERN_PLAZA.x, 0, ThreeTerraceCitadel.LANTERN_PLAZA.y - 5.0)
	for id: String in ["barracks", "plaza", "yard"]:
		_way(ThreeTerraceCitadel.PADS[id]["at"], fire, rng)
	for i: int in 1 + mini(_lost, 4):           # the more lanterns, the better trodden the way to them
		_way(ThreeTerraceCitadel.PADS["memorial"]["at"] + Vector3(0, 0, 2.0), lanterns, rng)
	for id: String in ThreeTerraceCitadel.PADS:
		var at: Vector3 = ThreeTerraceCitadel.PADS[id]["at"]
		if at.y >= 0.0 and _built(id):
			_blot(Vector2(at.x, at.z), float(ThreeTerraceCitadel.PADS[id]["radius"]) + 0.9, Color(0.16, 0, 0), rng)
	_blot(Vector2(fire.x, fire.z), 2.4, Color(0.3, 0, 0), rng)
	_blot(Vector2(fire.x, fire.z), 1.3, Color(0, 0.6, 0), rng)
	if _built("smithy"):
		var forge: Vector3 = ThreeTerraceCitadel.PADS["smithy"]["at"]
		_blot(Vector2(forge.x + 1.0, forge.z + 3.4), 2.2, Color(0, 0.35, 0), rng)


## The foot of every wall and building is dark, and what grows, grows along the edges.
func _edges(rng: DeterministicStream) -> void:
	for g: Vector3 in ThreeTerraceCitadel.RING:
		var c: Vector2 = Vector2(g.x, g.y)
		for i: int in 3:
			_brush.draw_arc(c, g.z - 0.3 - i * 0.35, 0, TAU, 64, Color(0, 0.22, 0), 0.8 + i * 0.7)
		for i: int in 34:
			var a: float = rng.range_f(0, TAU)
			_blot(c + Vector2.from_angle(a) * g.z * rng.range_f(0.72, 0.98), rng.range_f(0.6, 2.1), Color(0, 0, 0.34), rng)
		for i: int in 26:                       # and in between, wherever nobody has walked it flat yet
			_blot(c + Vector2.from_angle(rng.range_f(0, TAU)) * g.z * sqrt(rng.range_f(0.0, 0.7)), rng.range_f(0.5, 1.7), Color(0, 0, 0.26), rng)
	for room: Dictionary in ThreeTerraceCitadel.ROOMS:
		if not _built(str(room.get("of", "barracks"))):
			continue
		for i: int in 3:
			_brush.draw_rect((room["rect"] as Rect2).grow(0.25 + i * 0.35), Color(0, 0.2, 0))
	for o: Dictionary in ThreeTerraceCitadel.ROUND:
		if _built(str(o.get("of", "barracks"))):
			_brush.draw_circle(Vector2(o["at"].x, o["at"].z), float(o["r"]) + 0.35, Color(0, 0.3, 0))


## One trip from here to there, not quite where the last one went.
func _way(from: Vector3, to: Vector3, rng: DeterministicStream) -> void:
	var a: Vector3 = from + Vector3(rng.range_f(-0.7, 0.7), 0, rng.range_f(-0.5, 0.5))
	var points: PackedVector2Array = [Vector2(a.x, a.z)]
	for p: Vector3 in ThreeTerraceCitadel.path(a, to):
		points.append(Vector2(p.x, p.z) + Vector2(rng.range_f(-0.35, 0.35), rng.range_f(-0.35, 0.35)))
	for turn: int in 2:                         # nobody turns a corner on the spot
		var soft: PackedVector2Array = [points[0]]
		for i: int in points.size() - 1:
			soft.append(points[i].lerp(points[i + 1], 0.25))
			soft.append(points[i].lerp(points[i + 1], 0.75))
		soft.append(points[-1])
		points = soft
	for wide: float in [2.3, 1.5, 0.8]:
		_brush.draw_polyline(points, Color(0.075, 0, 0), wide, true)


## A ragged round spot, thinner toward its edge.
func _blot(at: Vector2, r: float, c: Color, rng: DeterministicStream) -> void:
	var ring: PackedVector2Array = []
	for i: int in 11:
		ring.append(Vector2.from_angle(TAU * i / 11.0) * r * rng.range_f(0.72, 1.12))
	for k: float in [1.0, 0.78, 0.55]:
		var p: PackedVector2Array = []
		for q: Vector2 in ring:
			p.append(at + q * k)
		_brush.draw_colored_polygon(p, Color(c.r * 0.5, c.g * 0.5, c.b * 0.5))
