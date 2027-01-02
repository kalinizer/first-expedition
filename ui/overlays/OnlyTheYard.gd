class_name OnlyTheYard extends Control
## Nothing but the yard: time goes on, one can look around, and no word or button is there. A tap brings everything back, see Main._on_tap.

signal closed

var _hidden: Array[CanvasItem] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	for c: Node in get_parent().get_children():
		if c != self and c is CanvasItem and (c as CanvasItem).visible:
			_hidden.append(c)
			(c as CanvasItem).visible = false
	var say: Label = UiKit.label("Tap to come back", 15, UiKit.TEXT)
	say.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.9))
	say.add_theme_constant_override("outline_size", 6)
	add_child(say)
	say.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	say.grow_horizontal = Control.GROW_DIRECTION_BOTH
	say.grow_vertical = Control.GROW_DIRECTION_BEGIN
	say.offset_bottom = -14.0
	var t: Tween = create_tween()
	t.tween_interval(2.5)
	t.tween_property(say, "modulate:a", 0.0, 0.8)


## Something that cannot wait puts its page up: then the rest comes back as well.
func _process(_delta: float) -> void:
	for c: Node in get_parent().get_children():
		if c != self and c is CanvasItem and (c as CanvasItem).visible and not _hidden.has(c) and not (c is ColorRect):
			close()
			return


func close() -> void:
	if is_queued_for_deletion():
		return
	for c: CanvasItem in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()
	closed.emit()
	queue_free()
