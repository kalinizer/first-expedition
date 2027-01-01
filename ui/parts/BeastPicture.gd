class_name BeastPicture extends TextureRect
## An enemy as somebody of the house has drawn it: the body from the fight, seen once from the side it was met from, and turned into charcoal.
## One small room takes all the pictures, one after the other, and is gone again when nobody is waiting for it.

const SIDE: int = 320

static var _taken: Dictionary = {}              # kind -> ImageTexture
static var _room: BeastRoom

var kind: String = ""


static func make(of: String, hand: float, side: float = 150.0) -> BeastPicture:
	var p: BeastPicture = BeastPicture.new()
	p.kind = of
	p.custom_minimum_size = Vector2(side, side)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_SCALE
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p.accessibility_name = "A drawing of %s" % MonsterFactory.row(of)["name"]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/field_sketch.gdshader")
	m.set_shader_parameter("hand", hand)
	p.material = m
	return p


func _ready() -> void:
	if _taken.has(kind):
		texture = _taken[kind]
		return
	if DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(_room):
		_room = BeastRoom.new()
		get_tree().root.add_child.call_deferred(_room)
	_room.ask(kind, _hang)


func _hang(picture: Texture2D) -> void:
	texture = picture


class BeastRoom extends SubViewport:
	var _people: LiveFigures = LiveFigures.new()
	var _camera: Camera3D = Camera3D.new()
	var _due: Array = []                     # [kind, whom to tell]
	var _busy: bool = false

	func _init() -> void:
		size = Vector2i(SIDE, SIDE) * 2
		own_world_3d = true
		transparent_bg = true
		msaa_3d = Viewport.MSAA_4X
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		positional_shadow_atlas_size = 0
		gui_disable_input = true

	func _ready() -> void:
		add_child(_people)
		_people.stand_straight()
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.near = 0.5
		_camera.far = 30.0
		var e: Environment = Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0, 0, 0, 0)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color.WHITE
		e.ambient_light_energy = 0.5
		_camera.environment = e
		add_child(_camera)
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-42, -40, 0)
		add_child(sun)
		_next()

	func ask(kind: String, tell: Callable) -> void:
		_due.append([kind, tell])
		if is_inside_tree() and not _busy:
			_next()

	func _next() -> void:
		_busy = true
		while not _due.is_empty():
			var one: Array = _due.pop_front()
			if not BeastPicture._taken.has(one[0]):
				await _take(one[0])
			if (one[1] as Callable).is_valid():
				(one[1] as Callable).call(BeastPicture._taken[one[0]])
		_busy = false
		BeastPicture._room = null
		queue_free()

	func _take(kind: String) -> void:
		var row: Dictionary = MonsterFactory.row(kind)
		var layers: Array[String] = ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(kind, 0)) if row.has("layers") else ModularSpriteAssembler.chief_layers()
		while not LiveFigures.is_ready(LiveFigures.kind_of(layers), layers):
			await get_tree().process_frame
		var tone: int = Palettes.foe_row(kind, 0) if row.has("layers") else Palettes.row_for("chief")
		for i: int in 10:
			_people.begin()
			_people.add("it", layers, tone, Vector3.ZERO, "ready", 0.3 + i / 30.0, Vector2(-0.72, 0.7), 1.0 / 30.0)
			_people.finish(0.0)
		_camera.size = 4.6
		_camera.position = Vector3(0.0, 1.9, 12.0)
		render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		BeastPicture._taken[kind] = ImageTexture.create_from_image(_cut(get_texture().get_image()))

	## Only what is seen, in the middle of a square, with air round it.
	static func _cut(whole: Image) -> Image:
		var used: Rect2i = whole.get_used_rect()
		if used.size.x < 8 or used.size.y < 8:
			return whole
		var wide: int = int(maxi(used.size.x, used.size.y) * 1.16)
		var out: Image = Image.create_empty(wide, wide, false, whole.get_format())
		out.blit_rect(whole, used, (Vector2i(wide, wide) - used.size) / 2)
		out.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		return out
