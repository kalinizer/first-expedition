class_name LeanRow extends Container
## Panels of a page side by side. Each leans, so each may reach over the empty corner of the next: they stand edge to edge
## with one dark line between them, and read as one picture.

const GUTTER: float = 5.0

var least: Vector2 = Vector2(70, 86)       # of one panel


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	var n: int = _shown().size()
	return Vector2(least.x * 0.8 * n, least.y) if n > 0 else Vector2.ZERO


func _shown() -> Array[Control]:
	var out: Array[Control] = []
	for c: Node in get_children():
		if c is Control and (c as Control).visible and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var all: Array[Control] = _shown()
	var n: int = all.size()
	if n == 0:
		return
	# The lean depends on the width only where a panel is narrow, see PageGround.lean_of()
	var wide: float = (size.x + (n - 1) * (size.y * PageGround.LEAN - GUTTER)) / n
	if PageGround.lean_of(Vector2(wide, size.y)) < size.y * PageGround.LEAN:
		wide = (size.x - (n - 1) * GUTTER) / (n - (n - 1) * PageGround.NARROW)
	var step: float = wide - PageGround.lean_of(Vector2(wide, size.y)) + GUTTER
	for i: int in n:
		fit_child_in_rect(all[i], Rect2(step * i, 0, wide, size.y))
