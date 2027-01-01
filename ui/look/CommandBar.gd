class_name CommandBar extends Control
## Command Energy as one line over the thumb row: the number, and twenty slanted cells of five. A taller cell stands where an
## order becomes affordable.

const TALL: float = 20.0
const CELLS: int = 20
const PRICES: Array[float] = [InterferenceController.ARROW_COST, InterferenceController.FLARE_COST, InterferenceController.EVAC_COST]
const FROM: float = 88.0               # where the cells begin, after the number and its word

var ce: float = 100.0:
	set(v):
		if int(v) != int(ce):
			queue_redraw()
		ce = v
var slow: bool = false:
	set(v):
		if v != slow:
			queue_redraw()
		slow = v


func _ready() -> void:
	custom_minimum_size = Vector2(200, TALL)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.SLATE, 0.82))
	draw_string(UiKit.font("mono"), Vector2(6, 16.5), str(int(ce)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.TEXT if ce >= PRICES[0] else UiKit.RED)
	var after: float = 10.0 + UiKit.font("mono").get_string_size(str(int(ce)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(UiKit.font("label"), Vector2(after, 15), "Command", HORIZONTAL_ALIGNMENT_LEFT, FROM - after, 13, UiKit.SOFT)
	var by: float = (size.x - FROM - 7.0) / CELLS
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-0.30, 1.0), Vector2(FROM + 4.0, 0)))
	for i: int in CELLS:
		var mark: bool = PRICES.has(5.0 * (i + 1))
		var share: float = clampf(ce / 5.0 - i, 0.0, 1.0)
		var box: Rect2 = Rect2(i * by, 4.0 if mark else 7.0, by - 1.3, 12.0 if mark else 7.0)
		draw_rect(box, Color("3a3033"))
		if share > 0.0:
			draw_rect(Rect2(box.position, Vector2(box.size.x * share, box.size.y)), UiKit.BLUE if slow else UiKit.MARK)
	draw_set_transform_matrix(Transform2D.IDENTITY)
