class_name Slab extends StyleBox
## The torn red slab under the one main action of a screen. Its edges are uneven, and the same slab is always uneven
## in the same way, so it does not shiver when it is drawn again.

const TOP: Array[float] = [0.5, 0.0, 0.7, 0.2, 1.0, 0.35, 0.8, 0.1]      # how far each point of an edge is pulled in
const BOTTOM: Array[float] = [0.1, 0.8, 0.3, 1.0, 0.0, 0.6, 0.25, 0.9]
const DEEP: float = 3.5

var fill: Color = UiKit.EMBER


static func of(color: Color) -> Slab:
	var s: Slab = Slab.new()
	s.fill = color
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _draw(to: RID, r: Rect2) -> void:
	var p: PackedVector2Array = []
	var n: int = TOP.size() - 1
	for i: int in n + 1:
		p.append(r.position + Vector2(r.size.x * i / n + (2.5 if i == 0 else 0.0), TOP[i] * DEEP))
	for i: int in n + 1:
		p.append(r.end - Vector2(r.size.x * i / n + (1.5 if i == n else 0.0), BOTTOM[i] * DEEP))
	RenderingServer.canvas_item_add_polygon(to, p, PackedColorArray([fill]))
