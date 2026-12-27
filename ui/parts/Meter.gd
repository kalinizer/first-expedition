class_name Meter extends Control
## A thin labelled bar with the number at the end.

var caption: String = ""
var value: float = 0.0
var top: float = 100.0
var color: Color = UiKit.CYAN
var shown: String = ""


static func make(text: String, v: float, maximum: float, c: Color, number: String = "") -> Meter:
	var m: Meter = Meter.new()
	m.caption = text
	m.value = v
	m.top = maximum
	m.color = c
	m.shown = number if number != "" else str(roundi(v))
	m.custom_minimum_size = Vector2(110, 22)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


func _draw() -> void:
	var f: Font = UiKit.font("label")
	draw_string(f, Vector2(0, 13), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.SOFT)
	draw_string(UiKit.font("mono"), Vector2(0, 13), shown, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 12, UiKit.TEXT)
	draw_rect(Rect2(0, 17, size.x, 4), UiKit.SLATE)
	draw_rect(Rect2(0, 17, size.x * clampf(value / maxf(top, 0.001), 0.0, 1.0), 4), color)
