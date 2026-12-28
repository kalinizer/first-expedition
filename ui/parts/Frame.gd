class_name Frame extends RefCounted
## The metalwork round people, and round words that cannot be taken back. Only those two get it; everything that is
## pressed all day stays plain slate. It is built from what the wards are built from: a round wall in blocks, a cap
## on every corner, and one lit stone for each star.

const BLOCKS: int = 20                 # stones in the round wall behind a person
const METAL: Array[Color] = [Color("5e5450"), Color("7a6f66"), Color("7f97a3"), Color("9688bd"), Color("cda14c"), Color("cc7f58"), Color("c4687c"), Color("ebe1cf")]


static func metal(star: int, dark: bool = false) -> Color:
	return Color("463b3d") if dark else METAL[clampi(star, 0, 7)]


## Two lines and a cap on every corner. cap: how large the corners are.
static func edge(c: CanvasItem, r: Rect2, color: Color, cap: float = 7.0) -> void:
	if minf(r.size.x, r.size.y) < cap * 4.0 or cap <= 0.0:
		return
	var dim: Color = Color(color.darkened(0.35), 0.85)
	c.draw_rect(r.grow(-0.5), Color(UiKit.SLATE, 0.9), false, 3.0)
	c.draw_rect(r.grow(-0.5), color, false, 1.0)
	c.draw_rect(r.grow(-3.5), dim, false, 1.0)
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var at: Vector2 = r.position + Vector2(x, y) * r.size
			var into: Vector2 = Vector2(1.0 - 2.0 * x, 1.0 - 2.0 * y)
			# An L of plate with its inner corner cut, and a stud
			c.draw_colored_polygon(PackedVector2Array([at, at + Vector2(into.x * cap * 1.9, 0), at + Vector2(into.x * cap * 1.4, into.y * cap * 0.5), at + Vector2(into.x * cap * 0.5, into.y * cap * 0.5),
				at + Vector2(into.x * cap * 0.5, into.y * cap * 1.4), at + Vector2(0, into.y * cap * 1.9)]), color)
			_stone(c, at + into * cap * 0.98, cap * 0.30, color.lightened(0.25))


static func _stone(c: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), color)


## The round wall behind somebody. As many of its upper stones are lit as they have stars.
static func ward(c: CanvasItem, mid: Vector2, r: float, star: int, color: Color, light: Color) -> void:
	if r < 16.0:                       # not laid out yet, or too small to be stones
		return
	c.draw_circle(mid, r, Color(light, 0.10))
	c.draw_circle(mid, r * 0.72, Color(light, 0.10))
	var thick: float = clampf(r * 0.13, 5.0, 13.0)
	var step: float = TAU / BLOCKS
	for i: int in BLOCKS:
		var a: float = -PI / 2.0 + (i - 0.5) * step + 0.018
		var b: float = a + step - 0.036
		var lit: bool = _from_top(i, star)
		var stone: Color = light.lerp(Color.WHITE, 0.15) if lit else Color(color.darkened(0.45), 0.75)
		var p: PackedVector2Array = []
		for k: int in 3:
			p.append(mid + Vector2.from_angle(lerpf(a, b, k / 2.0)) * r)
		for k: int in 3:
			p.append(mid + Vector2.from_angle(lerpf(b, a, k / 2.0)) * (r - thick))
		c.draw_colored_polygon(p, stone)
	c.draw_arc(mid, r + 2.0, 0, TAU, 56, Color(color, 0.7), 1.0, true)
	c.draw_arc(mid, r - thick - 2.0, 0, TAU, 56, Color(color, 0.45), 1.0, true)


## Stones light from the top outward, evenly to both sides.
static func _from_top(i: int, star: int) -> bool:
	var off: int = i if i <= BLOCKS / 2 else i - BLOCKS
	if star % 2 == 1:
		return absi(off) <= star / 2
	return off != 0 and absi(off) <= star / 2


## A rule with a cut stone in the middle, over a name.
static func rule(c: CanvasItem, y: float, from: float, to: float, color: Color) -> void:
	var mid: float = (from + to) / 2.0
	c.draw_line(Vector2(from, y), Vector2(mid - 8, y), Color(color, 0.8), 1.0)
	c.draw_line(Vector2(mid + 8, y), Vector2(to, y), Color(color, 0.8), 1.0)
	_stone(c, Vector2(mid, y), 3.5, color)


## A dark plate with metalwork round it, for one sentence.
static func plate(c: CanvasItem, r: Rect2, color: Color, alpha: float = 1.0) -> void:
	c.draw_rect(r, Color(0.035, 0.045, 0.065, 0.94 * alpha))
	edge(c, r, Color(color, alpha), 9.0)
