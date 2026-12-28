class_name RivalEmblem extends Control
## A small coat of arms worked out from one number, so every rival on the board is recognisable.

const FIELDS: Array[Color] = [Color("7c2d3e"), Color("28527a"), Color("2f5d50"), Color("6b4a2b"), Color("4a3b78"), Color("3d4654"), Color("80612a"), Color("27616b")]
const CHARGES: Array[Color] = [Color("e6ebf2"), Color("fbbf24"), Color("f2a48f"), Color("9fdcc4")]

var code: int = 0


static func make(emblem: int, side: float = 34.0) -> RivalEmblem:
	var r: RivalEmblem = RivalEmblem.new()
	r.code = absi(emblem)
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _draw() -> void:
	var u: float = custom_minimum_size.x / 34.0
	var field: Color = FIELDS[code % FIELDS.size()]
	var charge: Color = CHARGES[(code / 8) % CHARGES.size()]
	var shield: PackedVector2Array = _pts([[4, 3], [30, 3], [30, 17], [26, 25], [17, 32], [8, 25], [4, 17]], u)
	match (code / 3) % 3:
		1:
			shield = _pts([[17, 2], [30, 9], [30, 25], [17, 32], [4, 25], [4, 9]], u)
		2:
			shield = _pts([[17, 1], [32, 17], [17, 33], [2, 17]], u)
	draw_colored_polygon(shield, field)
	var half: PackedVector2Array = PackedVector2Array()
	match (code / 5) % 4:            # how the field is divided
		1:
			half = _pts([[17, 1], [32, 1], [32, 33], [17, 33]], u)
		2:
			half = _pts([[0, 14], [34, 14], [34, 20], [0, 20]], u)
		3:
			half = _pts([[0, 34], [34, 0], [34, 34]], u)
	if not half.is_empty():
		for part: PackedVector2Array in Geometry2D.intersect_polygons(shield, half):
			draw_colored_polygon(part, field.lightened(0.16))
	match (code / 7) % 6:
		0:   # sword
			draw_line(Vector2(17, 8) * u, Vector2(17, 25) * u, charge, 2.6 * u)
			draw_line(Vector2(12, 20) * u, Vector2(22, 20) * u, charge, 2.6 * u)
		1:   # crown
			draw_colored_polygon(_pts([[10, 22], [9, 11], [13, 16], [17, 9], [21, 16], [25, 11], [24, 22]], u), charge)
		2:   # two chevrons
			for y: float in [12.0, 18.0]:
				draw_polyline(_pts([[10, y + 5], [17, y], [24, y + 5]], u), charge, 2.6 * u)
		3:   # moon
			draw_circle(Vector2(17, 17) * u, 7.0 * u, charge)
			draw_circle(Vector2(20, 15) * u, 6.0 * u, field.lightened(0.08))
		4:   # tower
			draw_colored_polygon(_pts([[12, 25], [12, 10], [15, 10], [15, 12], [19, 12], [19, 10], [22, 10], [22, 25]], u), charge)
		5:   # star
			var star: PackedVector2Array = PackedVector2Array()
			for i: int in 10:
				star.append((Vector2(17, 17) + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (8.0 if i % 2 == 0 else 3.6)) * u)
			draw_colored_polygon(star, charge)
	shield.append(shield[0])
	draw_polyline(shield, field.lightened(0.45), 1.2 * u, true)


static func _pts(list: Array, u: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for p: Array in list:
		out.append(Vector2(float(p[0]), float(p[1])) * u)
	return out
