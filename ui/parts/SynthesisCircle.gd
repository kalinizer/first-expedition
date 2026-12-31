class_name SynthesisCircle extends Control
## The violet circle, and the two cards that lie on it. It burns round the edge while the button is held.

signal lifted(stays: bool)                 # one of the cards was touched

var share: float = 0.0
var _stays: Control
var _goes: Control
var _goes_plate: HeroPlate


func lay(host: HeroData, fodder: HeroData) -> void:
	UiKit.clear(self)
	_goes_plate = null
	_goes = _place(fodder, false)
	_stays = _place(host, true)
	_arrange()


func burn(to: float) -> void:
	share = to
	if _goes_plate != null:
		_goes_plate.modulate = Color.WHITE.lerp(Color(0.34, 0.30, 0.38), to)
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_arrange)


func _place(h: HeroData, stays: bool) -> Control:
	var c: Control
	if h == null:
		c = Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tint: Color = UiKit.GREEN if stays else UiKit.RED
		c.draw.connect(func() -> void:
			var shape: PackedVector2Array = PageGround.panel(Rect2(Vector2.ZERO, c.size), PageGround.lean_of(c.size))
			c.draw_colored_polygon(shape, Color(UiKit.SLATE, 0.7))
			shape.append(shape[0])
			c.draw_polyline(shape, Color(tint, 0.8), 1.0, true))
		var ask: Label = UiKit.label("Stays" if stays else "Is gone", 15, tint, "strong")
		ask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.add_child(ask)
	else:
		var plate: HeroPlate = HeroPlate.make(h, Vector2(96, 140), UiKit.col([UiKit.stars(h.star_rank, 12), UiKit.named(h.given_name(), 17),
			UiKit.label("Stays" if stays else "Is gone", 13, UiKit.GREEN if stays else UiKit.RED, "strong")], -2))
		plate._words.offset_left = 7               # a long name needs every unit
		plate._words.offset_right = -4
		if not stays:
			_goes_plate = plate
		c = HeroPlate.pressable(plate, false, func() -> void: lifted.emit(stays))
		c.tooltip_text = "Take %s off the circle" % h.given_name()
	add_child(c)
	return c


func _middle() -> Vector2:
	return size / 2.0


func _radius() -> float:
	return minf(size.x, size.y) / 2.0 - 2.0


## Side by side, edge to edge, inside the ring.
func _arrange() -> void:
	if _stays == null:
		return
	var tall: float = clampf(_radius() * 1.16, 124.0, 230.0)
	var wide: float = maxf(tall * 0.68, minf(98.0, size.x / 2.0 - 6.0))      # a name has to fit, on the smallest screen too
	for side: Array in [[_goes, -1.0], [_stays, 1.0]]:
		var c: Control = side[0]
		c.custom_minimum_size = Vector2.ZERO
		c.size = Vector2(wide, tall)
		c.pivot_offset = c.size / 2.0
		c.position = _middle() + Vector2(side[1] * (wide + LeanRow.GUTTER - PageGround.lean_of(c.size)) / 2.0, 0) - c.size / 2.0
	queue_redraw()


func _draw() -> void:
	var r: float = _radius()
	if r < 20.0:                       # not laid out yet
		return
	var m: Vector2 = _middle()
	draw_circle(m, r, Color("16111f", 0.62), true, -1.0, true)
	draw_arc(m, r - 3.0, 0, TAU, 90, UiKit.VIOLET, 3.0, true)
	draw_arc(m, r - 18.0, 0, TAU, 90, Color(UiKit.VIOLET, 0.4), 1.0, true)
	for k: int in 24:
		var a: Vector2 = Vector2.from_angle(TAU * k / 24.0)
		draw_line(m + a * (r - 16.0), m + a * (r - 5.0), UiKit.VIOLET, 1.0, true)
	if share > 0.0:
		draw_arc(m, r - 9.0, -PI / 2.0, -PI / 2.0 + TAU * share, 90, UiKit.EMBER, 9.0, true)
