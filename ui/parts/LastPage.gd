class_name LastPage extends Control
## A floor was lost: a drawn page comes over the last second of it, from the corner, and what follows is read on top of it.

const TAKES: float = 1.1

var _t: float = 0.0
var leaving: bool = false


static func over(parent: Node) -> LastPage:
	var p: LastPage = LastPage.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 50
	parent.add_child(p)
	return p


func _process(delta: float) -> void:
	_t += delta
	if leaving:
		modulate.a -= delta * 2.5
		if modulate.a <= 0.0:
			queue_free()
	queue_redraw()


## How much of the screen is under it, 0 to 1.
func covers() -> float:
	return ease(clampf(_t / TAKES, 0.0, 1.0), 0.35) if UiKit.motion else 1.0


func _draw() -> void:
	var far: float = covers() * (size.x + size.y * 0.7)
	var edge: PackedVector2Array = []
	for i: int in 25:                            # the edge of the paper, torn from a book
		var down: float = i / 24.0
		edge.append(Vector2(size.x - far + size.y * 0.7 * (1.0 - down) + 7.0 * sin(i * 2.7) + 4.0 * sin(i * 6.1), size.y * down))
	var page: PackedVector2Array = edge.duplicate()
	page.append(Vector2(size.x + size.y, size.y))
	page.append(Vector2(size.x + size.y, 0))
	draw_set_transform(Vector2(-14, 6))
	draw_colored_polygon(page, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(page, UiKit.PAPER.darkened(0.12))
	for i: int in 30:                            # hatched from the edge, as a shadow is drawn
		var at: Vector2 = edge[int(i * 24.0 / 30.0)]
		draw_line(at + Vector2(10, 0), at + Vector2(46 + 26.0 * absf(sin(i * 3.3)), -30), Color(UiKit.SEPIA, 0.34), 1.3, true)
	draw_polyline(edge, Color(UiKit.SEPIA, 0.85), 2.2, true)
