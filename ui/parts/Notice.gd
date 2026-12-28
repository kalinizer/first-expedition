class_name Notice extends Control
## One sentence about something that cannot be undone, in the middle of the screen. Touch it, or wait, and it goes.

const STAY: float = 3.6

var _text: String = ""
var _color: Color = UiKit.SOFT


static func tell(parent: Node, text: String, color: Color = UiKit.SOFT) -> Notice:
	var n: Notice = Notice.new()
	n._text = text
	n._color = color
	parent.add_child(n)
	return n


func _ready() -> void:
	var words: Label = UiKit.label(_text, 22, UiKit.TEXT, "title")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var most: float = minf(get_viewport_rect().size.x - 80.0, 400.0)
	var wide: float = clampf(UiKit.font("title").get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 72.0, 230.0, most)
	custom_minimum_size = Vector2(wide, 0)
	words.custom_minimum_size.x = wide - 56.0
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(words)
	set_anchors_preset(Control.PRESET_CENTER)
	var tall: float = maxf(74.0, UiKit.font("title").get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_CENTER, wide - 56.0, 22).y + 44.0)
	offset_left = -wide / 2.0
	offset_right = wide / 2.0
	offset_top = -tall / 2.0
	offset_bottom = tall / 2.0
	draw.connect(func() -> void: Frame.plate(self, Rect2(Vector2.ZERO, size), _color))
	UiKit.fade_in(self, 0.16)
	var t: Tween = create_tween()
	t.tween_interval(STAY)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		queue_free()
