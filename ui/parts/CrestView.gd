class_name CrestView extends Control
## The crest of the house, drawn: dyed cloth with a seam, and the sign cut out of a lighter one.

const CLOTH: Array[Color] = [Color("7a2b33"), Color("2a4560"), Color("38553d"), Color("6a5128"), Color("44355c"), Color("383c44"), Color("8a4a26"), Color("235a58")]
const SIGN: Color = Color("e9dfc8")
const SHAPE: Array[Array] = [
	[[.10, .06], [.90, .06], [.90, .55], [.74, .82], [.50, .97], [.26, .82], [.10, .55]],                # a shield
	[[.14, .04], [.86, .04], [.86, .96], [.50, .76], [.14, .96]],                                       # a banner cut in two at the foot
	[[.50, .03], [.97, .50], [.50, .97], [.03, .50]],                                                   # a square on its point
	[[.30, .05], [.70, .05], [.95, .30], [.95, .70], [.70, .95], [.30, .95], [.05, .70], [.05, .30]]]   # a patch with its corners off

var crest: Dictionary = {}


static func make(c: Dictionary, side: float) -> CrestView:
	var v: CrestView = CrestView.new()
	v.crest = c
	v.custom_minimum_size = Vector2(side, side)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _draw() -> void:
	if crest.is_empty():
		return
	var side: float = custom_minimum_size.x
	var cloth: Color = CLOTH[int(crest["cloth"])]
	var all: PackedVector2Array = PackedVector2Array()
	var seam: PackedVector2Array = PackedVector2Array()
	for p: Array in SHAPE[int(crest["shape"])]:
		var at: Vector2 = Vector2(p[0], p[1])
		all.append(at * side)
		seam.append((Vector2(.5, .5) + (at - Vector2(.5, .5)) * 0.84) * side)
	draw_colored_polygon(all, cloth)
	var left: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(side * 0.5, 0), Vector2(side * 0.5, side), Vector2(0, side)])
	for part: PackedVector2Array in Geometry2D.intersect_polygons(all, left):
		draw_colored_polygon(part, cloth.lightened(0.09))
	all.append(all[0])
	seam.append(seam[0])
	draw_polyline(all, Color("0b0809"), maxf(1.5, side / 26.0), true)
	if side >= 40.0:                            # stitches, where they can be seen
		for i: int in seam.size() - 1:
			draw_dashed_line(seam[i], seam[i + 1], Color(SIGN, 0.55), maxf(1.0, side / 60.0), side / 18.0)
	var s: float = side * 0.52
	var mid: Vector2 = Vector2(0.5, 0.46 if int(crest["shape"]) < 2 else 0.5) * side - Vector2(s, s) * 0.5
	draw_texture_rect(UiKit.glyph_texture(str(Crest.SIGNS[crest["sign"]][0])), Rect2(mid, Vector2(s, s)), false, SIGN)
