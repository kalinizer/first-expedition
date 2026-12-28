class_name HeroPlate extends Control
## A person as a card, and the star of it. Wide and square cards show head and shoulders filling the frame.
## Tall ones show the whole figure in a metal frame, before a round wall with one lit stone per star; wide ones have
## a blade of light per star instead. So the rank can be read before the stars are. The words go in the shade below.

const DEEP: Array[Color] = [Color("313c4d"), Color("313c4d"), Color("1b5475"), Color("4a3a96"), Color("9a5c0c"), Color("9c3420"), Color("8a2350"), Color("5c6b86")]
const HEAD_TOP: float = 0.15           # how far down a bust the hair begins
const FEET: float = 0.944              # and where in a whole figure the soles are
const HAIR: float = 0.055

var hero: HeroData
var look: Dictionary = {}
var star: int = 1
var dark: bool = false                 # gone, or not chosen
var lean: float = 0.5                  # where across the card the person stands
var shade: float = 0.55                # how much of the lower half darkens for words
var whole: bool = false                # the whole figure, whatever the shape of the card
var mirror: bool = false               # looks to the left
var plain: bool = false                # a small face: no blades, no shade
var _face: Portrait
var _veil: Control
var _words: Control
var _box: Vector2 = Vector2.ZERO
var _floor: float = 0.0


static func make(h: HeroData, at_size: Vector2, words: Control = null) -> HeroPlate:
	return of(h.visual, h.star_rank, h, at_size, words)


## Also for people who are no longer in the account: pass their look and rank, and null.
static func of(visual: Dictionary, star_rank: int, h: HeroData, at_size: Vector2, words: Control = null, is_dark: bool = false) -> HeroPlate:
	var p: HeroPlate = HeroPlate.new()
	p.hero = h
	p.look = visual
	p.star = star_rank
	p.dark = is_dark
	p.custom_minimum_size = at_size
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p._veil = Control.new()
	p._veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p._veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p._veil.draw.connect(p._draw_veil)
	p.add_child(p._veil)
	if words != null:
		words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		words.grow_vertical = Control.GROW_DIRECTION_BEGIN
		words.offset_left = 11
		words.offset_right = -10
		words.offset_bottom = -10
		if words is BoxContainer:
			(words as BoxContainer).alignment = BoxContainer.ALIGNMENT_END
		p.add_child(words)
		p._words = words
	return p


## Only the face, for a list line or a small button.
static func face(h: HeroData, at_size: Vector2 = Vector2(56, 52)) -> HeroPlate:
	return face_of(h.visual, h.star_rank, h, at_size)


static func face_of(visual: Dictionary, star_rank: int, h: HeroData, at_size: Vector2, is_dark: bool = false) -> HeroPlate:
	var p: HeroPlate = of(visual, star_rank, h, at_size, null, is_dark)
	p.plain = true
	p.shade = 0.0
	p.size_flags_vertical = Control.SIZE_SHRINK_END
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


func _ready() -> void:
	resized.connect(_stand)
	if _words != null:
		_words.resized.connect(_stand)
	if hero != null and not plain and not dark:
		var hurt: Control = WoundTag.tag(hero)
		if hurt != null:
			if lean <= 0.6:
				hurt.anchor_left = 1.0
				hurt.anchor_right = 1.0
				hurt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
				hurt.offset_right = -6
			else:
				hurt.offset_left = 14
			hurt.offset_top = 8
			add_child(hurt)
	_stand()


func _tall() -> bool:
	return whole or (size.y >= 200.0 and size.y >= size.x * 1.75)


## Words on the left and the person on the right, rather than words below them.
func _wide() -> bool:
	return not plain and not whole and size.x > size.y * 1.4


## Works out how large the person is on this card, and builds the picture again when that changes.
func _stand() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	var under: float = _words.get_combined_minimum_size().y + 8.0 if _words != null else 0.0
	var box: Vector2
	var at: Vector2
	if _tall():
		_floor = size.y - maxf(under + 7.0, size.y * 0.05)
		var figure: Vector2 = Portrait.WHOLE.size
		var k: float = _snap(minf((_floor - maxf(12.0, size.y * 0.07)) / 129.0, size.x / 42.0))
		box = figure * k
		at = Vector2(size.x * lean - box.x * 0.5, _floor - box.y * FEET)
	else:
		_floor = 0.0
		var wide: float = size.x * (1.9 if plain else 1.72)
		var room: float = 1.8 if plain else 1.30 if _wide() else 1.06
		var bust: Vector2 = Portrait.BUST.size
		var k: float = _snap(minf(wide / bust.x, size.y * room / bust.y))
		box = bust * k
		at = Vector2(size.x * lean - box.x * 0.5, size.y * HAIR - box.y * HEAD_TOP + (0.0 if plain else 3.0))
		if at.y + box.y < size.y and _words == null:
			at.y = size.y - box.y                  # nothing below hides where the bust ends, so it stands on the edge
	var card: bool = not _tall() and not _wide() and not plain
	if card:
		box = size
		at = Vector2.ZERO
	if _face == null or not box.is_equal_approx(_box):
		_box = box
		if _face != null:
			_face.queue_free()
		var awake: bool = hero != null and hero.engraving_awake and not dark
		_face = Portrait.make(look, star, awake, maxi(1, roundi(box.y / 26.0)), not _tall(), dark,
			Portrait.expression_of(hero) if hero != null and not dark else "neutral")
		_face.broken = hero != null and hero.weapon_broken()
		_face.custom_minimum_size = box
		if card:
			_face.covered = under
		_face.clip_contents = false                # this card cuts them, not their own window
		add_child(_face)
		move_child(_face, 0)
	_face.size = box
	_face.position = at.round()
	_face.pivot_offset = box / 2.0
	_face.scale.x = -1.0 if mirror else 1.0
	_veil.queue_redraw()
	queue_redraw()


## Drawn pixels need a whole number of screen pixels each, once there are enough to choose from.
func _snap(k: float) -> float:
	var f: float = get_tree().root.content_scale_factor
	return roundf(k * f) / f if k * f >= 1.75 else k


func _draw() -> void:
	var c: Color = Color("3b4452") if dark else UiKit.rank_color(star)
	var high: Color = Color("252d39") if dark else DEEP[clampi(star, 0, 7)]
	var low: Color = UiKit.SLATE.lerp(high, 0.12)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([high.darkened(0.30), high.darkened(0.12), low, low]))
	if plain:
		return
	if _tall():
		var r: float = minf(size.x * 0.43, _floor * 0.40)
		Frame.ward(self, Vector2(size.x * lean, maxf(r + 10.0, _floor * 0.36)), r, 0 if dark else star, Frame.metal(star, dark), c)
		_ground(c)
		return
	if not _wide():
		var over: float = size.x * 0.47
		Frame.ward(self, Vector2(size.x * lean, over + 9.0), over, 0 if dark else star, Frame.metal(star, dark), c)
		return
	# Blades of light, leaning the way the light falls. One for every star, the widest behind the head
	var slope: float = size.y * 0.34
	var mid: float = size.x * lean
	var wide: float = clampf(size.x * 0.42, 34.0, 96.0)
	_blade(mid - wide * 0.62, wide, slope, Color(high.lerp(c, 0.45), 0.62))
	for i: int in range(1, star):
		var thin: float = maxf(3.0, wide * 0.15 - i * 1.2)
		var side: float = 1.0 if i % 2 == 1 else -1.0
		var off: float = wide * (0.52 + 0.24 * ceilf(i / 2.0))
		_blade(mid + (off if side > 0.0 else -off - thin - wide * 0.05), thin, slope, Color(c, 0.60 - i * 0.07))


## A line of light where they stand, and the shadow under them.
func _ground(c: Color) -> void:
	var mid: float = size.x * lean
	var warm: Color = Color(c, 0.55)
	var none: Color = Color(c, 0.0)
	for s: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(mid, _floor), Vector2(mid + s * size.x * 0.52, _floor), Vector2(mid + s * size.x * 0.40, _floor + 1.5), Vector2(mid, _floor + 1.5)]), PackedColorArray([warm, none, none, warm]))
		draw_polygon(PackedVector2Array([Vector2(mid, _floor - 7), Vector2(mid + s * 40.0, _floor - 1), Vector2(mid, _floor + 5)]), PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55)]))


func _blade(x: float, wide: float, slope: float, c: Color) -> void:
	var end: Color = Color(c, 0.0)
	draw_polygon(PackedVector2Array([Vector2(x + slope * 0.5, 0), Vector2(x + slope * 0.5 + wide, 0), Vector2(x - slope * 0.5 + wide, size.y), Vector2(x - slope * 0.5, size.y)]), PackedColorArray([c, c, end, end]))


func _draw_veil() -> void:
	if shade > 0.0 and _wide():
		var ink: Color = Color(UiKit.SLATE, 0.90)
		var gone: Color = Color(UiKit.SLATE, 0.0)
		var x: float = size.x * (lean - 0.30)
		var y: float = size.y * 0.30
		_veil.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(x, y), Vector2(x, size.y), Vector2(0, size.y)]), PackedColorArray([gone, gone, Color(ink, 0.45), ink]))
		_veil.draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(size.x, y), size, Vector2(x, size.y)]), PackedColorArray([gone, gone, gone, Color(ink, 0.45)]))
	elif shade > 0.0:
		var none: Color = Color(UiKit.SLATE, 0.0)
		var under: float = _words.get_combined_minimum_size().y + 14.0 if _words != null else size.y * shade * 0.4
		var solid: float = maxf(0.0, size.y - under)
		var full: Color = Color(UiKit.SLATE, 0.93)
		var from: float = maxf(0.0, solid - (size.y * 0.12 if _tall() else size.y * 0.26))
		if _tall():
			from = _floor
			solid = minf(size.y, _floor + 6.0)
		_veil.draw_polygon(PackedVector2Array([Vector2(0, from), Vector2(size.x, from), Vector2(size.x, solid), Vector2(0, solid)]), PackedColorArray([none, none, Color(UiKit.SLATE, 0.80), Color(UiKit.SLATE, 0.80)]))
		_veil.draw_polygon(PackedVector2Array([Vector2(0, solid), Vector2(size.x, solid), size, Vector2(0, size.y)]), PackedColorArray([Color(UiKit.SLATE, 0.80), Color(UiKit.SLATE, 0.80), full, full]))
	var edge: Color = UiKit.rank_color(star) if not dark else UiKit.LINE
	if plain:
		_veil.draw_rect(Rect2(0, size.y - 2, size.x, 2), edge)
	elif _tall():
		var metal: Color = Frame.metal(star, dark)
		if _words != null:
			Frame.rule(_veil, minf(size.y - 10.0, _floor + 6.0), 9.0, size.x - 9.0, metal)
		Frame.edge(_veil, Rect2(Vector2.ZERO, size), metal, clampf(size.x * 0.06, 6.0, 11.0))
	elif not _wide():
		Frame.edge(_veil, Rect2(Vector2.ZERO, size), Frame.metal(star, dark), clampf(size.x * 0.05, 5.0, 8.0))
	else:
		_veil.draw_rect(Rect2(0, 0, size.x, 2), edge)
