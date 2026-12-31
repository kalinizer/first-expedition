class_name Pennant extends StyleBox
## The shape of a choice on the title screen: a bar that leans like every panel of the client behind it. A thin edge, a fill
## that thins out to the right, and when it is lit a gilt point with a line running out of it.

const POINT: float = 9.0                          # how far it leans

var fill: Color = Color(UiKit.NIGHT, 0.76)
var fades_to: float = 0.55                       # how much of the fill is left at the far end
var edge: Color = Color(UiKit.DUSK, 0.38)
var lit: float = 0.0


static func of(fill_: Color, edge_: Color, lit_: float = 0.0, fades: float = 0.55) -> Pennant:
	var s: Pennant = Pennant.new()
	s.fill = fill_
	s.edge = edge_
	s.lit = lit_
	s.fades_to = fades
	s.content_margin_left = 30
	s.content_margin_right = 14
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


## One of the choices. main: the way in, which is the one red thing here as on every other screen.
static func button(text: String, sign: String, main: bool, on_press: Callable) -> Button:
	var b: Button = UiKit.button(text, "", on_press, sign)
	b.custom_minimum_size = Vector2(0, 56 if main else UiKit.TOUCH)
	b.focus_mode = Control.FOCUS_ALL                # arrow keys and Enter work here as well
	var looks: Dictionary = {
		"normal": of(UiKit.EMBER, UiKit.EMBER.lightened(0.25), 0.55, 1.0) if main else of(Color(UiKit.NIGHT, 0.76), Color(UiKit.DUSK, 0.38)),
		"hover": of(UiKit.EMBER.lightened(0.10), UiKit.IVORY, 1.0, 1.0) if main else of(Color(UiKit.NIGHT.lightened(0.10), 0.86), UiKit.GILT, 1.0),
		"pressed": of(UiKit.EMBER.darkened(0.25), UiKit.GILT, 1.0, 1.0) if main else of(Color(UiKit.NIGHT.darkened(0.25), 0.94), UiKit.GILT, 1.0),
	}
	looks["focus"] = of(Color(0, 0, 0, 0), UiKit.GILT, 1.0)
	for state: String in looks:
		b.add_theme_stylebox_override(state, looks[state])
	b.add_theme_font_override("font", UiKit.font("title"))
	b.add_theme_font_size_override("font_size", 20 if main else 17)
	b.add_theme_constant_override("icon_max_width", 22 if main else 20)
	b.add_theme_constant_override("h_separation", 14)
	var ink: Color = Color("100a0b") if main else UiKit.IVORY
	for c: String in ["font_color", "icon_normal_color", "font_hover_color", "icon_hover_color", "font_pressed_color", "icon_pressed_color", "font_focus_color", "icon_focus_color"]:
		b.add_theme_color_override(c, ink)
	b.mouse_entered.connect(_lean.bind(b, -7.0))
	b.mouse_exited.connect(_lean.bind(b, 0.0))
	b.focus_entered.connect(_lean.bind(b, -7.0))
	b.focus_exited.connect(_lean.bind(b, 0.0))
	return b


## It comes a little way out to meet the pointer. Only the picture moves.
static func _lean(b: Button, to: float) -> void:
	if UiKit.motion and b.is_inside_tree():
		b.offset_transform_enabled = true
		b.create_tween().tween_property(b, "offset_transform_position", Vector2(to, 0.0), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw(to: RID, r: Rect2) -> void:
	var m: float = r.position.y + r.size.y * 0.5
	var shape: PackedVector2Array = [Vector2(r.position.x + POINT, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x - POINT, r.end.y), Vector2(r.position.x, r.end.y)]
	var end: Color = Color(fill, fill.a * fades_to)
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_polygon(to, shape, PackedColorArray([fill, end, end, fill]))
	shape.append(shape[0])
	var thin: Color = Color(edge, edge.a * 0.45)
	RenderingServer.canvas_item_add_polyline(to, shape, PackedColorArray([edge, thin, thin, edge, edge]), 1.0, true)
	if lit > 0.0:
		var out: float = 46.0 * lit
		RenderingServer.canvas_item_add_polyline(to, PackedVector2Array([Vector2(r.position.x + POINT * 0.5 - out, m), Vector2(r.position.x + POINT * 0.5 - 3, m)]), PackedColorArray([Color(UiKit.GILT, 0.0), UiKit.GILT]), 1.0, true)
		var d: float = 3.2 + 1.2 * lit
		r.position.x += POINT * 0.5
		RenderingServer.canvas_item_add_polygon(to, PackedVector2Array([Vector2(r.position.x - d, m), Vector2(r.position.x, m - d), Vector2(r.position.x + d, m), Vector2(r.position.x, m + d)]), PackedColorArray([UiKit.GILT.lightened(0.25)]))
