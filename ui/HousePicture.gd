class_name HousePicture extends RefCounted
## A picture of the whole house from above, to keep or to show somebody. It is taken by a camera of its own, so nothing of the
## interface is on it and the picture on the screen does not move. Written on it: the name, the day, how high, how many.

const SIZE: Vector2i = Vector2i(2000, 1500)
const SMALL: Vector2i = Vector2i(1600, 1200)     # a phone
const PITCH: float = 46.0
const AIR: float = 1.10                          # what is left round the house


## Where it was put, or "".
static func take(citadel: ThreeTerraceCitadel, ground: Rect2, s: GameSession, folders: Array = places()) -> String:
	var view: SubViewport = SubViewport.new()
	view.size = SMALL if OS.has_feature("mobile") else SIZE
	view.msaa_3d = Viewport.MSAA_4X
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	citadel.add_child(view)
	var eye: Camera3D = _eye(citadel, ground, float(view.size.x) / view.size.y)
	view.add_child(eye)
	eye.make_current()
	view.add_child(_words(s, view.size))
	var reach: float = citadel.sun.directional_shadow_max_distance
	citadel.sun.directional_shadow_max_distance = eye.position.distance_to(Vector3(eye.position.x, 0.0, ground.position.y))
	for i: int in 3:                             # the letters need one picture to find their place, shadows another
		await RenderingServer.frame_post_draw
	var picture: Image = view.get_texture().get_image()
	citadel.sun.directional_shadow_max_distance = reach
	view.queue_free()
	return keep(picture, file_name(s), folders)


const ALBUM: String = "user://album"
const ALBUM_EVERY: int = 10
const ALBUM_HOUR: int = 17


static func album_path(s: GameSession, day: int) -> String:
	return "%s/%d-%04d.jpg" % [ALBUM, s.root, day]


## Whether the one of this evening is still to be taken.
static func album_waits(s: GameSession) -> bool:
	return s.clock.day() % ALBUM_EVERY == 0 and s.clock.hour_of_day() == ALBUM_HOUR and not FileAccess.file_exists(album_path(s, s.clock.day()))


## [{day, path}], the newest first.
static func album(s: GameSession) -> Array:
	var out: Array = []
	for day: int in range(s.clock.day() - s.clock.day() % ALBUM_EVERY, 0, -ALBUM_EVERY):
		if FileAccess.file_exists(album_path(s, day)):
			out.append({"day": day, "path": album_path(s, day)})
	return out


## For the house book and for nobody else: small, without words, and only on this device.
static func for_the_album(citadel: ThreeTerraceCitadel, ground: Rect2, s: GameSession) -> void:
	var path: String = album_path(s, s.clock.day())
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(1000, 750)
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	citadel.add_child(view)
	var eye: Camera3D = _eye(citadel, ground, 4.0 / 3.0)
	view.add_child(eye)
	eye.make_current()
	for i: int in 2:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(view):                # the base was left in that moment
		return
	var picture: Image = view.get_texture().get_image()
	view.queue_free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ALBUM))
	picture.save_jpg(path, 0.82)


static func _eye(citadel: ThreeTerraceCitadel, ground: Rect2, wide: float) -> Camera3D:
	var eye: Camera3D = Camera3D.new()
	eye.fov = 30.0
	eye.near = 1.0
	eye.far = 520.0
	var tilt: float = deg_to_rad(PITCH)
	var tall: float = maxf(ground.size.x / wide, ground.size.y * sin(tilt)) * AIR
	var away: float = tall * 0.5 / tan(deg_to_rad(eye.fov * 0.5)) + ground.size.y * 0.5 * cos(tilt)      # the near edge is nearer
	var middle: Vector3 = Vector3(ground.get_center().x, 0.0, ground.get_center().y + tall * 0.06 / sin(tilt))      # the words lie over the lower edge
	eye.position = middle + Vector3(0.0, sin(tilt), cos(tilt)) * away
	eye.rotation.x = -tilt
	var air: Environment = citadel.env.duplicate()       # from so far off the mist would be all there is
	air.fog_enabled = false
	eye.environment = air
	return eye


static func _words(s: GameSession, size: Vector2i) -> Control:
	var k: float = size.y / 1080.0
	var strip: PanelContainer = PanelContainer.new()
	var ink: StyleBoxFlat = StyleBoxFlat.new()
	ink.bg_color = Color(UiKit.SLATE, 0.86)
	ink.content_margin_left = 34.0 * k
	ink.content_margin_right = 34.0 * k
	ink.content_margin_top = 14.0 * k
	ink.content_margin_bottom = 16.0 * k
	strip.add_theme_stylebox_override("panel", ink)
	var left: Label = UiKit.named(called(s), roundi(44 * k))
	var right: Label = UiKit.label(facts(s), roundi(25 * k), UiKit.SOFT)
	strip.add_child(UiKit.row([left, UiKit.spacer(), right], roundi(20 * k)))
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return strip


static func called(s: GameSession) -> String:
	return s.base_name if s.base_name != "" else str(ProjectSettings.get_setting("application/config/name")).get_slice(" - ", 0)


static func facts(s: GameSession) -> String:
	var out: PackedStringArray = ["Day %d" % s.clock.day()]
	if s.floors_cleared > 0:
		out.append("Floor %d" % s.floors_cleared)
	if not s.heroes.is_empty():
		out.append("1 person" if s.heroes.size() == 1 else "%d people" % s.heroes.size())
	return "     ".join(out)


## Only what every disk takes, whatever the place is called.
static func file_name(s: GameSession) -> String:
	var out: String = ""
	for c: String in called(s):
		out += c if c.to_lower() != c.to_upper() or c.is_valid_int() else "-"
	while out.contains("--"):
		out = out.replace("--", "-")
	return "%s-day-%d" % [out.trim_prefix("-").trim_suffix("-"), s.clock.day()]


## The folder for pictures where there is one and it may be written to, else the game's own.
static func places() -> Array:
	return [OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "user://pictures"]


## Never over an older one.
static func keep(picture: Image, called_file: String, folders: Array) -> String:
	for folder: String in folders:
		if folder == "":
			continue
		if folder.begins_with("user://"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		var path: String = folder.path_join(called_file + ".png")
		var n: int = 2
		while FileAccess.file_exists(path):
			path = folder.path_join("%s-%d.png" % [called_file, n])
			n += 1
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file != null and file.store_buffer(picture.save_png_to_buffer()):
			return path
	return ""
