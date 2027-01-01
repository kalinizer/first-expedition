class_name PhotoMode extends Control
## Everybody holds still, and everything of the interface is gone but one strip at the bottom. Looking around and coming closer go on as
## always, closer than in the game, and in the base one can also look from lower or from higher. "Take it" puts the picture where
## HousePicture puts its own. Nothing is played on while this is open.

signal closed

const LOW: float = 16.0
const HIGH: float = 74.0

var main: Node3D                        # whose camera, base and fight it is
var _hidden: Array[CanvasItem] = []
var _stopped: Array[Node] = []
var _was: Dictionary = {}
var _strip: PanelContainer
var _said: Label
var _at_work: bool = false


static func open_on(of: Node3D) -> PhotoMode:
	var p: PhotoMode = PhotoMode.new()
	p.main = of
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	for c: Node in get_parent().get_children():
		if c != self and c is CanvasItem and (c as CanvasItem).visible:
			_hidden.append(c)
			(c as CanvasItem).visible = false
	for n: Node in [main.citadel, main.crowd, main.arena]:
		if n != null and is_instance_valid(n):
			_stopped.append(n)
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var eye: MasterCamera = main.camera
	_was = {"paused": GameState.paused, "near": eye.min_distance, "focus": eye.goal_focus, "distance": eye.goal_distance, "side": eye.side_shift}
	GameState.paused = true
	eye.min_distance = 5.0
	eye.side_shift = 0.0
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.86), Color(UiKit.LINE, 0.0), 3, 8.0))
	_said = UiKit.label("Everybody holds still", 14, UiKit.SOFT)
	var line: Array = [UiKit.button("Take it", "main", take, "eye")]
	if main.crowd != null and is_instance_valid(main.crowd):
		var how: HSlider = SettingsOverlay.slide(LOW, HIGH, 1.0, eye.pitch)
		how.custom_minimum_size.x = 150
		how.value_changed.connect(tilt)
		line.append_array([UiKit.label("Lower", 14, UiKit.SOFT), how, UiKit.label("Higher", 14, UiKit.SOFT)])
	line.append_array([_said, UiKit.button("Done", "", close)])
	_strip.add_child(UiKit.row(line, 10))
	add_child(_strip)
	_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.offset_bottom = -12.0


## People are drawn leaning toward the camera, so they have to be drawn again when it goes up or down. No time passes for them.
func tilt(to: float) -> void:
	main.camera.pitch = to
	if main.crowd != null and is_instance_valid(main.crowd):
		main.crowd.figures.fit_to_pitch(to)
		main.crowd._process(0.0)


func take() -> void:
	if _at_work:
		return
	_at_work = true
	_strip.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	_strip.visible = true
	var path: String = HousePicture.keep(picture, HousePicture.file_name(GameState.session), main.picture_folders)
	_said.text = "It could not be written. Is the disk full?" if path == "" else "Kept as %s" % path.get_file()
	_at_work = false


func close() -> void:
	queue_free()


func _exit_tree() -> void:
	if main == null or not is_instance_valid(main):
		return
	if main.camera != null and is_instance_valid(main.camera):
		tilt(MasterCamera.PITCH)
		main.camera.min_distance = _was["near"]
		main.camera.goal_focus = _was["focus"]
		main.camera.goal_distance = _was["distance"]
		main.camera.side_shift = _was["side"]
	for n: Node in _stopped:
		if is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_INHERIT
	for c: CanvasItem in _hidden:
		if is_instance_valid(c):
			c.visible = true
	GameState.paused = _was["paused"]
	closed.emit()
