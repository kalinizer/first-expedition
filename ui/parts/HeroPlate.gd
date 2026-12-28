class_name HeroPlate extends Control
## A person as a tall card: a large bust in front of the light of their star rank. One arc stands behind
## the head for every star, so the rank can be read before the stars are. The name goes in the shade below.

const DEEP: Array[Color] = [Color("2c3646"), Color("2c3646"), Color("1d5372"), Color("4a3a96"), Color("a3650f"), Color("9c3420"), Color("8a2350"), Color("5c6b86")]

var hero: HeroData
var star: int = 1
var dark: bool = false                 # gone, or not chosen
var lean: float = 0.5                  # where across the card the person stands
var shade: float = 0.55                # how much of the lower half darkens for words
var _face: Portrait
var _top: float = 0.0                  # where the hair begins


static func make(h: HeroData, at_size: Vector2, words: Control = null) -> HeroPlate:
	return of(h.visual, h.star_rank, h, at_size, words)


## Also for people who are no longer in the account: pass their look and rank, and null.
static func of(visual: Dictionary, star_rank: int, h: HeroData, at_size: Vector2, words: Control = null, is_dark: bool = false) -> HeroPlate:
	var p: HeroPlate = HeroPlate.new()
	p.hero = h
	p.star = star_rank
	p.dark = is_dark
	p.custom_minimum_size = at_size
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p._face = _figure(visual, star_rank, h, at_size, is_dark)
	p.add_child(p._face)
	var veil: Control = Control.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.draw.connect(func() -> void: p._draw_veil(veil))
	p.add_child(veil)
	if words != null:
		words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		words.grow_vertical = Control.GROW_DIRECTION_BEGIN
		words.offset_left = 8
		words.offset_right = -8
		words.offset_bottom = -6
		if words is BoxContainer:
			(words as BoxContainer).alignment = BoxContainer.ALIGNMENT_END
		p.add_child(words)
	p.resized.connect(p._stand)
	return p


## The same card, as something to press. on draws a cyan frame around it.
static func pressable(plate: HeroPlate, on: bool, on_press: Callable) -> Button:
	var b: Button = UiKit.button("", "", on_press)
	b.custom_minimum_size = plate.custom_minimum_size
	for state: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(plate)
	if on:
		var frame: Panel = Panel.new()
		frame.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0), UiKit.CYAN, 0, 0.0, 2))
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(frame)
	return b


## The whole figure, scaled so that the head fills the card: a wide card shows head and shoulders, a tall
## one goes down to the knees with the weapon in hand.
static func _figure(visual: Dictionary, star_rank: int, h: HeroData, at_size: Vector2, is_dark: bool) -> Portrait:
	var p: Portrait = Portrait.make(visual, star_rank, false, 1, false, true) if is_dark or h == null else Portrait.of(h, 1)
	p.zoom = _zoom_for(p, at_size)
	p.set("window", Rect2(8, 12, 64, 68))        # wider than usual, so no hair or bow is cut; older portraits ignore it
	return p


## Portraits that sample smoothly take any zoom. Plain pixels need a whole one.
static func _zoom_for(p: Portrait, at: Vector2) -> float:
	var z: float = maxf(1.0, minf(at.y / 31.0, at.x / 25.0 if at.x > 0.0 else 99.0))
	return floorf(z) if typeof(p.get("zoom")) == TYPE_INT else z


## The head stands at 40, 34 in the 80 unit cell. Its top gets a little air.
func _stand() -> void:
	var z: float = float(_face.zoom)
	var seen: Variant = _face.get("window")
	var from: Rect2 = seen if seen is Rect2 else Portrait.WHOLE
	_face.custom_minimum_size = from.size * z
	_face.size = from.size * z
	_top = clampf(size.y - 34.0 * z, size.y * 0.04, size.y * 0.15)
	_face.position = Vector2(size.x * lean - (40.5 - from.position.x) * z, _top - (19.0 - from.position.y) * z).round()
	queue_redraw()


func _draw() -> void:
	var c: Color = UiKit.rank_color(star)
	if dark:
		c = Color("3b4452")
	var low: Color = UiKit.SLATE.lerp(c, 0.10)
	var high: Color = c if dark else DEEP[clampi(star, 0, 7)]
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([high, high.darkened(0.25), low, low]))
	var z: float = float(_face.zoom)
	var mid: Vector2 = Vector2(size.x * lean, _top + 14.0 * z)
	for i: int in mini(star, 7):
		draw_arc(mid, z * (14.5 + i * 3.3), -PI * 0.98, -PI * 0.02, 48, Color(c, 0.75 - i * 0.09), 1.5 if i > 0 else 2.5, true)
	if star >= 4 and not dark:                # the high ranks throw light
		for i: int in 9:
			var a: float = -PI * 0.92 + i * PI * 0.105
			var d: Vector2 = Vector2.from_angle(a)
			var n: Vector2 = d.orthogonal() * z * 1.1
			draw_polygon(PackedVector2Array([mid + d * z * 13.0, mid + d * z * 44.0 + n, mid + d * z * 44.0 - n]), PackedColorArray([Color(c, 0.30), Color(c, 0.0), Color(c, 0.0)]))


func _draw_veil(on: Control) -> void:
	var y: float = size.y * (1.0 - shade)
	var none: Color = Color(UiKit.SLATE, 0.0)
	var full: Color = Color(UiKit.SLATE, 0.94)
	var knee: float = lerpf(y, size.y, 0.62)
	if shade > 0.0:
		on.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, knee), Vector2(0, knee)]), PackedColorArray([none, none, Color(UiKit.SLATE, 0.72), Color(UiKit.SLATE, 0.72)]))
		on.draw_polygon(PackedVector2Array([Vector2(0, knee), Vector2(size.x, knee), size, Vector2(0, size.y)]), PackedColorArray([Color(UiKit.SLATE, 0.72), Color(UiKit.SLATE, 0.72), full, full]))
	on.draw_rect(Rect2(0, 0, size.x, 2), UiKit.rank_color(star) if not dark else UiKit.LINE)
