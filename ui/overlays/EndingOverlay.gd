class_name EndingOverlay extends Control
## The page at the end, a line at a time. A tap shows all of it, and the button goes back to the yard. See core/endgame/LastDoor.gd.

const EACH: float = 1.5

var lines: Array = []                        # what is on it, else the page of the door
var _lines: Array[Control] = []
var _over: ScrollContainer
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
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over = ScrollContainer.new()               # a house full of people has more lines than a screen
	_over.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_over.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.anchor_left = 0.18
	_over.anchor_right = 0.82
	_over.offset_top = 24.0
	_over.offset_bottom = -24.0
	_over.add_child(page)
	_over.gui_input.connect(_gui_input)
	add_child(_over)
	for text: String in lines if not lines.is_empty() else GameState.session.ending.get("page", []):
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
		_t = maxf(_t, EACH * (_lines.size() + 1))


func _process(delta: float) -> void:
	_t += delta
	for i: int in _lines.size():
		_lines[i].modulate.a = clampf(_t - EACH * i, 0.0, 1.0)
	if _t < EACH * (_lines.size() + 2):           # the newest line stays in the picture, and afterwards one can look back
		var newest: Control = _lines[mini(int(_t / EACH), _lines.size() - 1)] if _t < EACH * _lines.size() else _on
		_over.scroll_vertical = roundi(lerpf(_over.scroll_vertical, maxf(0.0, newest.position.y + newest.size.y + 40.0 - _over.size.y), 1.0 - exp(-delta * 6.0)) + 0.4)
	_on.modulate.a = clampf(_t - EACH * _lines.size(), 0.0, 1.0)
	_on.disabled = _on.modulate.a < 0.5
