class_name LastBlow extends RefCounted
## The moment somebody fell, kept as a small picture beside the save and shown on their page as a pencil drawing. It is taken from
## the fight as it was, so it is their own last moment. Without it (an older death, a full disk) the page simply has none.

const WIDE: int = 420
const HIGH: int = 280
const MOST: int = 60                  # pictures in all: the oldest go first

static var folder: String = "user://lost"


static func path_of(root: int, id: String) -> String:
	return "%s/%d-%s.webp" % [folder, root, id.validate_filename()]


## Its own look at them, from near and without the words and buttons on the screen: one picture of the same world from a second camera.
## at: where in the world they lie. eye: the camera of the fight, whose direction it keeps.
static func take(eye: Camera3D, at: Vector3, root: int, id: String) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var v: SubViewport = SubViewport.new()
	v.size = Vector2i(WIDE, HIGH) * 2
	v.world_3d = eye.get_world_3d()
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	eye.get_parent().add_child(v)
	var near: Camera3D = Camera3D.new()
	near.cull_mask = eye.cull_mask
	near.environment = eye.environment
	near.fov = 34.0
	v.add_child(near)
	near.global_transform = Transform3D(eye.global_basis.orthonormalized(), at + Vector3(0, 0.75, 0) + eye.global_basis.z.normalized() * 6.2)
	near.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(v):
		return false
	var all: Image = v.get_texture().get_image()
	v.queue_free()
	return keep(all, Vector2(all.get_size()) / 2.0, all.get_height() / 2.1, root, id)


static func keep(all: Image, at: Vector2, tall: float, root: int, id: String) -> bool:
	if all == null or all.is_empty():
		return false
	var high: int = clampi(roundi(tall * 2.1), 120, all.get_height())
	var wide: int = mini(roundi(high * float(WIDE) / HIGH), all.get_width())
	var from: Vector2i = Vector2i(clampi(roundi(at.x) - wide / 2, 0, all.get_width() - wide), clampi(roundi(at.y) - high / 2, 0, all.get_height() - high))
	var cut: Image = all.get_region(Rect2i(from, Vector2i(wide, high)))
	cut.resize(WIDE, HIGH, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(folder)
	var there: Array = Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.ends_with(".webp"))
	there.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(folder + "/" + a) < FileAccess.get_modified_time(folder + "/" + b))
	for i: int in maxi(0, there.size() - MOST + 1):
		DirAccess.remove_absolute(folder + "/" + there[i])
	return cut.save_webp(path_of(root, id), true, 0.72) == OK


## The drawing, or null.
static func drawing(root: int, id: String) -> TextureRect:
	var path: String = path_of(root, id)
	if not FileAccess.file_exists(path):
		return null
	var image: Image = Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	var r: TextureRect = TextureRect.new()
	r.texture = ImageTexture.create_from_image(image)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(0, 170)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.accessibility_name = "A drawing of how it ended"
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/pencil.gdshader")
	r.material = m
	return r
