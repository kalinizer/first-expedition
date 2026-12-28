class_name SkillRing extends Control
## A ring that fills towards the next level, with the level in the middle.

var level: int = 0
var part: float = 0.0
var color: Color = UiKit.MARK


static func make(l: int, p: float, c: Color = UiKit.MARK) -> SkillRing:
	var r: SkillRing = SkillRing.new()
	r.level = l
	r.part = p
	r.color = c
	r.custom_minimum_size = Vector2(34, 34)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _draw() -> void:
	var c: Vector2 = Vector2(17, 17)
	draw_arc(c, 14, 0, TAU, 40, UiKit.LINE, 3.0, true)
	if part > 0.0:
		draw_arc(c, 14, -PI / 2.0, -PI / 2.0 + TAU * part, 40, color, 3.0, true)
	draw_string(UiKit.font("mono"), Vector2(0, 22.5), str(level), HORIZONTAL_ALIGNMENT_CENTER, 34, 16, UiKit.TEXT)
