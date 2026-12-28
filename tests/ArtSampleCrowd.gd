extends ModularSpriteAssembler
## Test only. Draws goblins and ONE hero from the art sample; everybody else is drawn by the normal crowd.
## The sample sprites face the camera squarely, so their pixels stay square (the crowd shader stretches
## sprites about 1.47 times in height, which would break pixel art).

const DIR: String = "res://docs/art/sample/"
const PIVOT: Dictionary = {"hero": Vector2(86, 138), "goblin": Vector2(82, 138)}
const LIFT: float = 1.4             # metres toward the eye, so that the floor does not cut feet and weapons
const STATE: Dictionary = {"walk": "walk", "hit": "hurt", "death": "death", "weapon_swing": "attack", "attack": "attack"}      # anything else: idle

var screen_px: float = 1.0
var seen: Dictionary = {}
var _art: Dictionary = {}
var _pool: Array[Sprite3D] = []
var _shadows: Array[Sprite3D] = []
var _count: int = 0
var _hero_row: int = -1
var _blob: ImageTexture


func _ready() -> void:
	super._ready()
	for who: String in ["hero", "goblin"]:
		var meta_: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + who + ".json"))
		var sheet_: Image = Image.load_from_file(ProjectSettings.globalize_path(DIR + str(meta_["sheet"])))
		var anims: Dictionary = {}
		for name_: String in meta_["anims"]:
			var a: Dictionary = meta_["anims"][name_]
			var frames: Array = []
			var white: Array = []
			for i: int in (a["ms"] as Array).size():
				var img: Image = sheet_.get_region(Rect2i(i * int(meta_["w"]), int(a["row"]) * int(meta_["h"]), int(meta_["w"]), int(meta_["h"])))
				frames.append(ImageTexture.create_from_image(img))
				var w: Image = img.duplicate()
				for y: int in w.get_height():
					for x: int in w.get_width():
						if w.get_pixel(x, y).a > 0.5:
							w.set_pixel(x, y, Color(1.0, 0.96, 0.9))
				white.append(ImageTexture.create_from_image(w))
			anims[name_] = {"ms": a["ms"], "loop": a["loop"], "frames": frames, "white": white}
		_art[who] = {"anims": anims, "w": int(meta_["w"]), "h": int(meta_["h"])}
	var blob: Image = Image.create_empty(48, 14, false, Image.FORMAT_RGBA8)
	for y: int in 14:
		for x: int in 48:
			if Vector2((x - 23.5) / 24.0, (y - 6.5) / 7.0).length() < 1.0:
				blob.set_pixel(x, y, Color(0.03, 0.02, 0.07, 0.45))
	_blob = ImageTexture.create_from_image(blob)


func begin() -> void:
	super.begin()
	_count = 0
	seen = {}


func finish() -> void:
	super.finish()
	for i: int in _pool.size():
		_pool[i].visible = i < _count
		_shadows[i].visible = i < _count


func add(layers: Array[String], palette_row: int, at: Vector3, state: String, t: float, face: Vector2,
		flash: float = 0.0, fade: float = 0.0, glow: float = 0.0, scale_by: float = 1.0, opts: Dictionary = {}) -> void:
	var goblin: bool = false
	for l: String in layers:
		goblin = goblin or l.contains("goblin") or l.ends_with("_gob")
	if not goblin and _hero_row < 0:
		_hero_row = palette_row
	if not goblin and palette_row != _hero_row:
		super.add(layers, palette_row, at, state, t, face, flash, fade, glow, scale_by, opts)
		return
	var who: String = "goblin" if goblin else "hero"
	var art: Dictionary = _art[who]
	var name_: String = STATE.get(state, "idle")
	var a: Dictionary = art["anims"][name_]
	var ms: Array = a["ms"]
	var total: float = 0.0
	for d: Variant in ms:
		total += float(d)
	var left: float = fmod(t * 1000.0, total) if a["loop"] else minf(t * 1000.0, total - 1.0)
	var frame: int = 0
	while left >= float(ms[frame]):
		left -= float(ms[frame])
		frame += 1
	seen["%s %s %d" % [who, name_, frame]] = true

	var cam: Camera3D = get_viewport().get_camera_3d()
	var spot: Vector3 = at + (cam.global_position - at).normalized() * LIFT
	var depth: float = -cam.global_transform.affine_inverse().basis.z.dot(Vector3.ZERO) - (cam.global_transform.affine_inverse() * spot).z
	var per_metre: float = float(get_viewport().size.y) / (2.0 * depth * tan(deg_to_rad(cam.fov / 2.0)))
	if _count == _pool.size():
		_grow()
	var s: Sprite3D = _pool[_count]
	var mirrored: bool = face.x < 0.0
	s.texture = a["white" if flash > 0.3 else "frames"][frame]
	s.pixel_size = screen_px / per_metre
	s.flip_h = mirrored
	var pivot: Vector2 = PIVOT[who]
	s.offset = Vector2(-(float(art["w"]) - pivot.x) if mirrored else -pivot.x, -(float(art["h"]) - pivot.y))
	s.modulate = Color(opts.get("tint", Color.WHITE), 1.0 - fade)
	s.global_position = spot
	var shade: Sprite3D = _shadows[_count]
	shade.pixel_size = screen_px / per_metre * (1.3 if who == "hero" else 1.1)
	shade.global_position = Vector3(at.x, 0.04, at.z)
	_count += 1


func _grow() -> void:
	var s: Sprite3D = Sprite3D.new()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.centered = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	add_child(s)
	_pool.append(s)
	var shade: Sprite3D = Sprite3D.new()
	shade.texture = _blob
	shade.axis = Vector3.AXIS_Y
	shade.shaded = false
	add_child(shade)
	_shadows.append(shade)
