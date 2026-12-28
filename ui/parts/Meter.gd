class_name Meter extends Control
## A name, a number, and a thin line that fills. The number is large enough to be read first.

var caption: String = ""
var value: float = 0.0
var top: float = 100.0
var color: Color = UiKit.MARK
var shown: String = ""


static func make(text: String, v: float, maximum: float, c: Color, number: String = "") -> Meter:
	var m: Meter = Meter.new()
	m.caption = text
	m.value = v
	m.top = maximum
	m.color = c
	m.shown = number if number != "" else str(roundi(v))
	m.custom_minimum_size = Vector2(90, 25)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


func _draw() -> void:
	draw_string(UiKit.font("label"), Vector2(0, 15), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.FAINT)
	draw_string(UiKit.font("mono"), Vector2(0, 15), shown, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 16, UiKit.TEXT)
	draw_rect(Rect2(0, 21, size.x, 3), Color(1, 1, 1, 0.09))
	draw_rect(Rect2(0, 21, size.x * clampf(value / maxf(top, 0.001), 0.0, 1.0), 3), color)
