class_name GearPlate extends Control
## A weapon or a piece of armour on what it would be shown on. How good it is can be told from the shape and the material alone, without
## a glow, a number or a colour of rank: a rag, a board, riveted iron, faceted steel, a pointed plate edged in gold.
## The rules decide the quality; this only looks at it.

enum { WORN, PLAIN, GOOD, FINE, MASTER }

const NAMES: Array[String] = ["Worn", "Plain", "Good", "Fine", "Masterwork"]
## Each: face, lit edge, dark edge
const STUFF: Array[Array] = [["5a4a3c", "75624e", "33291f"], ["7d5a38", "a67c50", "46301c"], ["5b626c", "8d96a2", "2f343b"], ["8794a4", "d2dce6", "47525f"], ["39404e", "f0c257", "7a5a1c"]]

var item: Dictionary = {}


static func make(what: Dictionary, picture: String, size_of: float, broken: bool = false) -> GearPlate:
	var p: GearPlate = GearPlate.new()
	p.item = what.duplicate()
	p.item["broken"] = broken
	var room: float = size_of * 1.34
	p.custom_minimum_size = Vector2(room, room)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var i: TextureRect = UiKit.icon(picture, size_of * 0.9)
	i.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	if finish_of(p.item) == WORN:
		i.self_modulate = Color("c9b29a")          # dull metal, no shine left
	p.add_child(i)
	return p


static func finish_of(w: Dictionary) -> int:
	var q: float = float(w.get("quality", 1.0))
	if bool(w.get("broken", false)) or q < 0.95:
		return WORN
	if bool(w.get("masterwork", false)):
		return MASTER
	return FINE if q >= 1.35 or bool(w.get("blueprint", false)) else GOOD if q >= 1.12 else PLAIN


static func shape_of(finish: int) -> PackedVector2Array:
	match finish:
		WORN:       # torn cloth
			return PackedVector2Array([Vector2(.08, .12), Vector2(.36, .06), Vector2(.60, .11), Vector2(.93, .07), Vector2(.88, .40), Vector2(.94, .72), Vector2(.80, .90), Vector2(.68, .80), Vector2(.54, .95), Vector2(.40, .84), Vector2(.22, .93), Vector2(.10, .76), Vector2(.13, .44)])
		PLAIN:      # a sawn board
			return PackedVector2Array([Vector2(.07, .09), Vector2(.93, .09), Vector2(.93, .91), Vector2(.07, .91)])
		GOOD:       # iron with its corners cut
			return PackedVector2Array([Vector2(.18, .06), Vector2(.82, .06), Vector2(.94, .18), Vector2(.94, .82), Vector2(.82, .94), Vector2(.18, .94), Vector2(.06, .82), Vector2(.06, .18)])
		FINE:       # steel, stepped at the corners
			return PackedVector2Array([Vector2(.22, .04), Vector2(.78, .04), Vector2(.78, .13), Vector2(.87, .13), Vector2(.87, .22), Vector2(.96, .22), Vector2(.96, .78), Vector2(.87, .78), Vector2(.87, .87), Vector2(.78, .87),
				Vector2(.78, .96), Vector2(.22, .96), Vector2(.22, .87), Vector2(.13, .87), Vector2(.13, .78), Vector2(.04, .78), Vector2(.04, .22), Vector2(.13, .22), Vector2(.13, .13), Vector2(.22, .13)])
	return PackedVector2Array([Vector2(.50, 0), Vector2(.62, .09), Vector2(.92, .08), Vector2(.91, .38), Vector2(1, .50), Vector2(.91, .62), Vector2(.92, .92), Vector2(.62, .91), Vector2(.50, 1), Vector2(.38, .91), Vector2(.08, .92),
		Vector2(.09, .62), Vector2(0, .50), Vector2(.09, .38), Vector2(.08, .08), Vector2(.38, .09)])      # a plate with a point on every side


func _draw() -> void:
	var finish: int = finish_of(item)
	var face: Color = Color(STUFF[finish][0])
	var lit: Color = Color(STUFF[finish][1])
	var dark: Color = Color(STUFF[finish][2])
	var side: float = minf(size.x, size.y)
	var from: Vector2 = (size - Vector2.ONE * side) * 0.5
	var outline: PackedVector2Array = PackedVector2Array()
	for v: Vector2 in shape_of(finish):
		outline.append(from + v * side)
	draw_colored_polygon(outline, face)
	var px: float = maxf(1.0, side / 26.0)
	if finish == PLAIN:
		for i: int in 3:                             # the grain of the board
			var y: float = from.y + side * (0.28 + 0.21 * i)
			draw_line(Vector2(from.x + side * 0.10, y), Vector2(from.x + side * 0.90, y + px * (i - 1)), dark.lerp(face, 0.5), px)
	elif finish == FINE or finish == MASTER:       # light falls across polished metal in one band
		draw_colored_polygon(PackedVector2Array([from + side * Vector2(.20, .16), from + side * Vector2(.46, .16), from + side * Vector2(.16, .50), from + side * Vector2(.16, .22)]), face.lightened(0.20))
	for i: int in outline.size():                  # lit from the upper left, like everything that is drawn
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var out_there: Vector2 = Vector2(b.y - a.y, a.x - b.x).normalized()
		draw_line(a, b, lit if finish == MASTER or out_there.dot(Vector2(-0.6, -0.8)) > 0.05 else dark, px * (1.6 if finish == MASTER else 1.2))
	if finish in [GOOD, MASTER]:                   # rivets
		for c: Vector2 in [Vector2(.18, .18), Vector2(.82, .18), Vector2(.18, .82), Vector2(.82, .82)]:
			draw_rect(Rect2((from + c * side - Vector2.ONE * px).round(), Vector2.ONE * px * 2.0), lit)
	if item.has("epithet"):                        # it has killed something that had a name: a seal of its own at the foot
		var at: Vector2 = from + side * Vector2(.5, .93)
		var r: float = px * 2.6
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), Color("b8323e"))
