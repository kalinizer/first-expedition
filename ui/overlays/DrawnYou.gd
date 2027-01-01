class_name DrawnYou extends Control
## How one of them has drawn the Master: charcoal on a torn sheet, every line gone over twice by a hand that does not draw often. Under it
## a stroke for everybody who is here, and a crossed one for everybody who is not. What is drawn comes from Regard.shape.

const PAPER: Color = Color("d8ccb4")
const COAL: Color = Color("2a2320")

var picture: Dictionary = {}
var _hand: RandomNumberGenerator = RandomNumberGenerator.new()


static func make(of: Dictionary) -> DrawnYou:
	var d: DrawnYou = DrawnYou.new()
	d.picture = of
	d.custom_minimum_size = Vector2(0, 236)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.accessibility_name = "A drawing: %s" % {"hand": "a hand from above", "eye": "an eye", "lantern": "a lantern with somebody behind it", "teeth": "teeth", "chair": "an empty chair"}[of["shape"]]
	return d


func _draw() -> void:
	_hand.seed = hash([picture["day"], picture["by"]])
	var wide: float = minf(size.x, 250.0)
	var left: float = (size.x - wide) / 2.0
	var edge: PackedVector2Array = []
	for i: int in 24:                      # a torn edge
		var t: float = i / 24.0 * 4.0
		var at: Vector2 = [Vector2(t, 0), Vector2(1, t - 1), Vector2(3 - t, 1), Vector2(0, 4 - t)][int(t)]
		edge.append(Vector2(left, 4) + at * Vector2(wide, size.y - 8) + Vector2(_off(2.5), _off(2.5)))
	draw_colored_polygon(edge, PAPER)
	var middle: Vector2 = Vector2(size.x / 2.0, 98.0)
	match str(picture["shape"]):
		"hand":
			_a_hand(middle)
		"eye":
			_an_eye(middle)
		"lantern":
			_a_lantern(middle)
		"teeth":
			_teeth(middle)
		"chair":
			_a_chair(middle)
	_count(Vector2(left + 20, size.y - 42), wide - 40)


func _off(most: float) -> float:
	return _hand.randf_range(-most, most)


## One line, gone over twice. Points are relative to m.
func _line(m: Vector2, points: Array, thick: float = 2.6, shaky: float = 1.6) -> void:
	for pass_no: int in 2:
		var out: PackedVector2Array = []
		for i: int in points.size() - 1:
			var steps: int = maxi(1, int((points[i] as Vector2).distance_to(points[i + 1]) / 9.0))
			for k: int in steps:
				out.append(m + (points[i] as Vector2).lerp(points[i + 1], k / float(steps)) + Vector2(_off(shaky), _off(shaky)))
		out.append(m + points[-1] + Vector2(_off(shaky), _off(shaky)))
		if out.size() > 1:
			draw_polyline(out, Color(COAL, 0.85 if pass_no == 0 else 0.45), thick * (1.0 if pass_no == 0 else 0.6), true)


## Shading: short strokes side by side.
func _shade(m: Vector2, from: Vector2, to: Vector2, long: Vector2, n: int) -> void:
	for i: int in n:
		var at: Vector2 = from.lerp(to, i / float(maxi(1, n - 1)))
		draw_line(m + at + Vector2(_off(2), _off(2)), m + at + long * _hand.randf_range(0.7, 1.1), Color(COAL, 0.34), 1.6, true)


func _small_people(m: Vector2, n: int) -> void:
	for i: int in n:
		var at: Vector2 = m + Vector2((i - (n - 1) / 2.0) * 19.0, _off(3))
		draw_arc(at, 3.2, 0, TAU, 9, COAL, 1.6, true)
		_line(at, [Vector2(0, 4), Vector2(0, 14)], 1.6, 0.5)
		_line(at, [Vector2(-4, 21), Vector2(0, 14), Vector2(4, 21)], 1.5, 0.5)


func _a_hand(m: Vector2) -> void:
	m.y -= 92.0                             # it comes down out of the top of the sheet
	_line(m, [Vector2(-25, 4), Vector2(-23, 40), Vector2(-33, 66), Vector2(-37, 104), Vector2(-29, 106), Vector2(-20, 76)])
	_line(m, [Vector2(-20, 76), Vector2(-19, 122), Vector2(-9, 124), Vector2(-5, 80), Vector2(-3, 128), Vector2(7, 127), Vector2(9, 79), Vector2(15, 117), Vector2(24, 114), Vector2(21, 70)])
	_line(m, [Vector2(21, 70), Vector2(41, 84), Vector2(46, 76), Vector2(27, 42), Vector2(24, 4)])
	_shade(m, Vector2(-20, 12), Vector2(-16, 62), Vector2(16, 7), 10)
	_small_people(m + Vector2(0, 140), 5)


func _an_eye(m: Vector2) -> void:
	_line(m, [Vector2(-72, -4), Vector2(-40, -34), Vector2(0, -44), Vector2(40, -34), Vector2(72, -4), Vector2(40, 18), Vector2(0, 26), Vector2(-40, 18), Vector2(-72, -4)], 3.0)
	for r: float in [23.0, 21.5, 9.0]:
		draw_arc(m + Vector2(_off(1.5), -9 + _off(1.5)), r, 0, TAU, 28, Color(COAL, 0.8), 2.2, true)
	draw_circle(m + Vector2(0, -9), 9.0, COAL)
	for i: int in 9:
		var a: float = lerpf(-2.7, -0.44, i / 8.0)
		_line(m + Vector2(0, -6), [Vector2(cos(a) * 62, sin(a) * 40), Vector2(cos(a) * 80, sin(a) * 58)], 1.8, 1.0)
	_small_people(m + Vector2(0, 46), 6)


func _a_lantern(m: Vector2) -> void:
	for i: int in 16:
		var a: float = i / 16.0 * TAU
		var way: Vector2 = Vector2.from_angle(a)
		_line(m + Vector2(0, -12), [way * 54, way * _hand.randf_range(66, 84)], 1.6, 1.0)
	_line(m, [Vector2(-22, -40), Vector2(22, -40), Vector2(28, 26), Vector2(-28, 26), Vector2(-22, -40)], 3.0)
	_line(m, [Vector2(-14, -40), Vector2(0, -58), Vector2(14, -40)], 2.6)
	_line(m, [Vector2(0, 20), Vector2(-10, 2), Vector2(0, -24), Vector2(9, 2), Vector2(0, 20)], 2.4, 1.0)
	_line(m, [Vector2(30, -32), Vector2(48, -44), Vector2(62, -30), Vector2(64, 8), Vector2(78, 42)], 2.2, 2.2)       # a shoulder, and no face
	_shade(m, Vector2(40, -26), Vector2(62, 34), Vector2(14, 10), 12)
	_small_people(m + Vector2(-46, 42), 4)


func _teeth(m: Vector2) -> void:
	for row: int in 2:
		var line: Array = []
		for i: int in 15:
			var x: float = (i - 7) * 11.0
			var bow: float = (1.0 - absf(i - 7) / 7.0) * 26.0 * (-1 if row == 0 else 1)
			line.append(Vector2(x, bow + (11.0 if i % 2 == 0 else -5.0) * (1 if row == 0 else -1)))
		_line(m, line, 3.2, 1.4)
	_line(m, [Vector2(-84, 2), Vector2(-50, -40), Vector2(0, -58), Vector2(50, -40), Vector2(84, 2), Vector2(50, 40), Vector2(0, 56), Vector2(-50, 40), Vector2(-84, 2)], 3.4, 2.6)
	_shade(m, Vector2(-44, -2), Vector2(44, -2), Vector2(5, 9), 20)


func _a_chair(m: Vector2) -> void:
	_line(m, [Vector2(-24, 52), Vector2(-24, -48), Vector2(18, -54), Vector2(18, 4)], 3.0)
	_line(m, [Vector2(-24, 6), Vector2(18, 4), Vector2(36, 16), Vector2(-8, 20), Vector2(-24, 6)], 2.8)
	_line(m, [Vector2(36, 16), Vector2(36, 58)], 2.6)
	_line(m, [Vector2(-8, 20), Vector2(-8, 62)], 2.6)
	for y: float in [-34.0, -18.0]:
		_line(m, [Vector2(-22, y), Vector2(17, y - 4)], 2.0)
	_shade(m, Vector2(-34, 62), Vector2(52, 62), Vector2(12, 3), 14)
	_small_people(m + Vector2(-70, 36), 2)
	_small_people(m + Vector2(78, 36), 2)


## A stroke for everybody, five to a bundle.
func _count(at: Vector2, wide: float) -> void:
	var here: int = int(picture["alive"])
	var gone: int = int(picture["dead"])
	var step: float = minf(9.0, wide / maxf(1.0, (here + gone) * 1.2))
	var x: float = 0.0
	for i: int in here + gone:
		_line(at + Vector2(x, 0), [Vector2(0, 0), Vector2(_off(1.5), 17)], 2.0, 0.6)
		if i >= here:
			_line(at + Vector2(x, 0), [Vector2(-4, 12), Vector2(5, 4)], 2.0, 0.6)
		x += step * (1.9 if i % 5 == 4 or i == here - 1 else 1.0)
