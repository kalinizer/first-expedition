class_name CeArc extends Control
## Command Energy, with ticks where each order becomes affordable.

var ce: float = 100.0
var slow: bool = false


const SMALL: float = 0.77              # of the size it is drawn in below


func _ready() -> void:
	custom_minimum_size = Vector2(104, 104) * SMALL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * SMALL)
	var c: Vector2 = Vector2(52, 52)
	var a0: float = PI * 0.75
	var sweep: float = PI * 1.5
	draw_circle(c, 50, Color(UiKit.SLATE, 0.86))
	draw_arc(c, 42, a0, a0 + sweep, 60, UiKit.LINE, 7.0, true)
	if ce > 0.5:
		draw_arc(c, 42, a0, a0 + sweep * ce / 100.0, 60, UiKit.MARK if not slow else UiKit.TEXT, 7.0, true)
	for mark: float in [25.0, 40.0, 80.0]:
		var d: Vector2 = Vector2.from_angle(a0 + sweep * mark / 100.0)
		draw_line(c + d * 36, c + d * 48, UiKit.SLATE if ce >= mark else UiKit.FAINT, 2.0)
	draw_string(UiKit.font("mono"), Vector2(0, 63), str(int(ce)), HORIZONTAL_ALIGNMENT_CENTER, 104, 38, UiKit.TEXT)
	draw_string(UiKit.font("label"), Vector2(0, 82), "Command", HORIZONTAL_ALIGNMENT_CENTER, 104, 13, UiKit.FAINT)
