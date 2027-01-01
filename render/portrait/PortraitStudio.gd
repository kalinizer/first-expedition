class_name PortraitStudio extends Node
## Makes portraits, one at a time, and keeps the pictures. Nothing is stored on disk: the same person always comes out the same.
## Everybody is seen as they are in a fight: FigureStage has the same models. Without them people are put together from the parts in assets/people
## (PersonLook, PersonParts, PersonStage). If that library is missing too they are painted flat the old way, by FaceSketch:
## Four pictures are drawn in the same frame, each inside the next: flat colour, brush strokes over it, pencil lines, and the finish.

const SIZE: Vector2i = Vector2i(640, 576)
const WHOLE: Vector2i = Vector2i(640, 800)       # a whole figure
const EYES: Vector2 = Vector2(326, 262)         # between the eyes, in the finished picture
const SCALE: float = 0.86                       # picture pixels to one drawing unit
const KEEP: int = 72                            # pictures held at once, about 1.9 MB each
const KEEP_SMALL: int = 32                      # on a phone or tablet
const LAYERS: Array = [[12.0, 0.0], [6.2, 0.035], [3.1, 0.07]]          # radius of the brush, and how much must be going on

static var _one: PortraitStudio

var _made: Dictionary = {}                      # key -> ImageTexture, oldest first
var _asked: Dictionary = {}                     # key -> {sketch data, waiting: Array[Callable]}
var _busy: bool = false
var _stage: PersonStage                         # null when the parts are missing
var _figure: FigureStage                        # null when the models are missing
var _tall: SubViewport                          # whole figures, cut out
var _over: SubViewport
var _over_mat: ShaderMaterial
var _finish: SubViewport
var _paint: SubViewport
var _flat: SubViewport
var _pencil: SubViewport
var _flat_node: Node2D
var _ink_node: Node2D
var _mats: Array[ShaderMaterial] = []


## Null when there is nothing to draw on, as in the tests.
static func get_one() -> PortraitStudio:
	if DisplayServer.get_name() == "headless":
		return null
	if _one == null or not is_instance_valid(_one):
		_one = PortraitStudio.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_one)
	return _one


static func key_of(visual: Dictionary, star: int, face: String, paper: bool, worn: Dictionary, whole: Array = []) -> String:
	if not whole.is_empty():
		return "%s/%d/%s/%s/%s" % [visual.hash(), star, face, worn, whole]
	return "%d/%s/%s/%s/%s/%s/%s/%s/%d/%s/%s/%s/%s/%s" % [FaceGenes.seed_of(visual), visual.get("head", ""), visual.get("skin", 0), visual.get("hair", 0), visual.get("cloth", 0),
		visual.get("trim", 0), visual.get("body", ""), visual.get("mark", "?"), star, face, paper, worn, str(visual.get("dna", "")) + str(visual.get("wardrobe", "")), visual.get("main", "")]


## Whether it can show somebody from head to foot.
static func has_figures() -> bool:
	return FigureStage.here()


## Calls done with the picture: at once if it exists, otherwise in a moment.
## whole: [movement, whether their engraving is awake, whether their weapon is broken] for a picture from head to foot, only where has_figures().
func ask(visual: Dictionary, star: int, face: String, paper: bool, worn: Dictionary, done: Callable, whole: Array = []) -> void:
	var key: String = key_of(visual, star, face, paper, worn, whole)
	if _made.has(key):
		var held: ImageTexture = _made[key]
		_made.erase(key)
		_made[key] = held                       # used again, so it is the newest
		done.call(held)
		return
	if _asked.has(key):
		_asked[key]["waiting"].append(done)
	else:
		_asked[key] = {"visual": visual.duplicate(), "star": star, "face": face, "paper": paper, "worn": worn.duplicate(), "whole": whole, "waiting": [done]}
	if not _busy and is_inside_tree():
		_work()


func _ready() -> void:
	Tables.table("worlds")                        # read once here, so the worker never reads a file
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FigureStage.here():
		_over = _view(self)
		_over.transparent_bg = true
		_figure = FigureStage.new()
		_over.add_child(_figure)
		_rect(_over, "res://render/shaders/person_finish.gdshader")
		_over_mat = _mats.pop_back()
		_over_mat.set_shader_parameter("person", _figure.get_texture())
		_tall = _view(self)
		_tall.size = WHOLE
		_tall.transparent_bg = true
		_rect(_tall, "res://render/shaders/figure_finish.gdshader")
		(_tall.get_child(0) as Control).size = WHOLE
		_mats[-1].set_shader_parameter("size", Vector2(WHOLE))
		(_mats.pop_back() as ShaderMaterial).set_shader_parameter("person", _figure.get_texture())
		if not _asked.is_empty():
			_work()
		return
	if PersonParts.get_one() != null:
		_over = _view(self)
		_over.transparent_bg = true
		_stage = PersonStage.new()
		_over.add_child(_stage)
		_rect(_over, "res://render/shaders/person_finish.gdshader")
		_over_mat = _mats.pop_back()
		_over_mat.set_shader_parameter("person", _stage.get_texture())
		if not _asked.is_empty():
			_work()
		return
	_finish = _view(self)
	_paint = _view(_finish)
	_flat = _view(_paint)
	_pencil = _view(_finish)
	_flat.transparent_bg = true
	_finish.transparent_bg = true
	_flat.msaa_2d = Viewport.MSAA_4X
	_pencil.msaa_2d = Viewport.MSAA_4X
	_flat_node = Node2D.new()
	_flat.add_child(_flat_node)
	var black: ColorRect = ColorRect.new()
	black.color = Color.BLACK
	black.size = SIZE
	_pencil.add_child(black)
	_ink_node = Node2D.new()
	_pencil.add_child(_ink_node)
	for n: Node2D in [_flat_node, _ink_node]:
		n.scale = Vector2(SCALE, SCALE)
	_rect(_paint, "res://render/shaders/portrait_ground.gdshader")
	for l: Array in LAYERS:
		_strokes(l[0], l[1])
	_rect(_finish, "res://render/shaders/portrait_finish.gdshader")
	if not _asked.is_empty():
		_work()


func _view(under: Node) -> SubViewport:
	var v: SubViewport = SubViewport.new()
	v.size = SIZE
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	v.gui_disable_input = true
	under.add_child(v)
	return v


func _rect(where: SubViewport, shader: String) -> void:
	var r: ColorRect = ColorRect.new()
	r.size = SIZE
	r.material = _material(shader)
	where.add_child(r)


func _material(shader: String) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load(shader)
	if _flat != null:
		m.set_shader_parameter("flat_art", _flat.get_texture())
		m.set_shader_parameter("painted", _paint.get_texture())
		m.set_shader_parameter("lines", _pencil.get_texture())
	m.set_shader_parameter("size", Vector2(SIZE))
	_mats.append(m)
	return m


func _strokes(radius: float, need: float) -> void:
	var step: float = radius * 0.85
	var columns: int = ceili(SIZE.x / step) + 1
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_2D
	many.mesh = QuadMesh.new()
	many.instance_count = columns * (ceili(SIZE.y / step) + 1)
	var plain: PackedFloat32Array = []
	plain.resize(many.instance_count * 8)
	for i: int in many.instance_count:
		plain[i * 8] = 1.0
		plain[i * 8 + 5] = 1.0
	many.buffer = plain
	var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
	node.multimesh = many
	node.material = _material("res://render/shaders/portrait_strokes.gdshader")
	for k: Array in [["radius", radius], ["need", need], ["columns", columns]]:
		(node.material as ShaderMaterial).set_shader_parameter(k[0], k[1])
	_paint.add_child(node)


func _work() -> void:
	_busy = true
	while not _asked.is_empty():
		var key: String = _asked.keys()[0]
		var job: Dictionary = _asked[key]
		var image: Image = await _take(job) if _figure != null else await _put_together(job) if _stage != null else await _paint_flat(job)
		var done: ImageTexture = ImageTexture.create_from_image(image)
		_made[key] = done
		if _made.size() > (KEEP_SMALL if OS.has_feature("mobile") else KEEP):
			_made.erase(_made.keys()[0])
		_asked.erase(key)
		for call: Callable in job["waiting"]:
			if call.is_valid():
				call.call(done)
	_busy = false
	if _figure != null:
		_figure.rest()


## Seats the hero on the little stage and takes the picture.
func _take(job: Dictionary) -> Image:
	var whole: Array = job["whole"]
	_figure.size = SIZE if whole.is_empty() else WHOLE
	if whole.is_empty():
		await _figure.seat(job["visual"], job["star"], job["face"], job["worn"])
		_over_mat.set_shader_parameter("seed", float(FaceGenes.seed_of(job["visual"]) % 997))
		_over_mat.set_shader_parameter("paper", 1.0 if job["paper"] else 0.0)
	else:
		await _figure.seat(job["visual"], job["star"], job["face"], job["worn"], whole[0], whole[1], whole[2])
	var view: SubViewport = _over if whole.is_empty() else _tall
	await RenderingServer.frame_post_draw           # the person first, and then what is made of the picture
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return await _fetch(view)


## Which shapes, parts and colours is worked out off the main thread, so a fight does not hitch.
func _put_together(job: Dictionary) -> Image:
	var hand: Array = [null, null]
	var task: int = WorkerThreadPool.add_task(func() -> void:
		hand[0] = PersonLook.of(job["visual"], job["star"], job["face"], job["worn"])
		hand[1] = (hand[0] as PersonLook).made())
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	var look: PersonLook = hand[0]
	_stage.seat(look, hand[1])
	_over_mat.set_shader_parameter("seed", look.seed)
	_over_mat.set_shader_parameter("paper", 1.0 if job["paper"] else 0.0)
	_over.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return await _fetch(_over)


func _paint_flat(job: Dictionary) -> Image:
	var hand: Array = [null]                        # the drawing is worked out off the main thread, so a fight does not hitch
	var task: int = WorkerThreadPool.add_task(func() -> void: hand[0] = FaceSketch.make(job["visual"], job["star"], job["face"], job["worn"]))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	var s: FaceSketch = hand[0]
	_put(_flat_node, s.paint_points, s.paint_colors, s.paint_index)
	_put(_ink_node, s.ink_points, s.ink_colors, s.ink_index)
	var flip: bool = s.g["flip"]
	for n: Node2D in [_flat_node, _ink_node]:      # turned round before it is lit, so the light stays where it is
		n.scale.x = -SCALE if flip else SCALE
		n.position = Vector2(EYES.x + (8.0 if flip else -8.0) * SCALE, EYES.y - 4.0)
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("seed", float(int(s.g["seed"]) % 997))
		m.set_shader_parameter("paper", 1.0 if job["paper"] else 0.0)
	for v: SubViewport in [_flat, _pencil, _paint, _finish]:
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return await _fetch(_finish)


## The picture out of the graphics card, with its smaller copies. Asked for and waited for: get_image() stops the whole game until the card
## has finished everything it was given, which was 30 ms for every face on a tablet.
func _fetch(view: SubViewport) -> Image:
	var card: RenderingDevice = RenderingServer.get_rendering_device()
	var there: RID = RenderingServer.texture_get_rd_texture(view.get_texture().get_rid()) if card != null else RID()
	if there.is_valid() and card.texture_get_format(there).format == RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM:
		var got: Array[PackedByteArray] = []
		if card.texture_get_data_async(there, 0, func(bytes: PackedByteArray) -> void: got.append(bytes)) == OK:
			for _n: int in 30:
				if not got.is_empty():
					break
				await get_tree().process_frame
			if not got.is_empty() and got[0].size() == view.size.x * view.size.y * 4:
				var made: Image = Image.create_from_data(view.size.x, view.size.y, false, Image.FORMAT_RGBA8, got[0])
				var task: int = WorkerThreadPool.add_task(func() -> void: made.generate_mipmaps())
				while not WorkerThreadPool.is_task_completed(task):
					await get_tree().process_frame
				WorkerThreadPool.wait_for_task_completion(task)
				return made
	var image: Image = view.get_texture().get_image()
	image.generate_mipmaps()
	return image


static func _put(node: Node2D, points: PackedVector2Array, colors: PackedColorArray, index: PackedInt32Array) -> void:
	var item: RID = node.get_canvas_item()
	RenderingServer.canvas_item_clear(item)
	RenderingServer.canvas_item_add_triangle_array(item, index, points, colors)
