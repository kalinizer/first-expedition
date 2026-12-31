class_name EndingOverlay extends Control
## The page at the end, a line at a time. A tap shows all of it, and the button goes back to the yard. See core/endgame/LastDoor.gd.

const EACH: float = 1.5

var _lines: Array[Control] = []
var _on: Button
var _t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dark: ColorRect = ColorRect.new()
	dark.color = Color("0b0908")
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	var page: VBoxContainer = UiKit.col([], 12)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.anchor_left = 0.18
	page.anchor_right = 0.82
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	for text: String in GameState.session.ending.get("page", []):
		var l: Control = UiKit.para(text, 20, UiKit.TEXT)
		l.modulate.a = 0.0
		page.add_child(l)
		_lines.append(l)
	_on = UiKit.button("Go on", "on", queue_free)
	_on.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_on.custom_minimum_size = Vector2(200, 52)
	_on.modulate.a = 0.0
	_on.disabled = true
	page.add_child(_on)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		_t = EACH * (_lines.size() + 1)


func _process(delta: float) -> void:
	_t += delta
	for i: int in _lines.size():
		_lines[i].modulate.a = clampf(_t - EACH * i, 0.0, 1.0)
	_on.modulate.a = clampf(_t - EACH * _lines.size(), 0.0, 1.0)
	_on.disabled = _on.modulate.a < 0.5
