class_name HeroPlate extends Control
## A person as a panel of a page: it leans, top to the right, and the face fills it like a close-up. The stroke down its left
## side has the colour of their rank, so that can be read before the stars are. The words stand in the shade at its foot.
## A wide one is a heading: the words on the left, and the person in a panel at the right.

const FIGURES: bool = true             # tall panels show the hero from head to foot. false: the face as a close-up
const TALL_ENOUGH: float = 200.0       # from this height on
const DEEP: Array[Color] = [Color("382c2c"), Color("382c2c"), Color("24414f"), Color("3f3168"), Color("6e4412"), Color("7d2a1a"), Color("6b2038"), Color("6a5f58")]
const EDGE: float = 4.0                # the stroke in the colour of the rank

var hero: HeroData
var look: Dictionary = {}
var star: int = 1
var dark: bool = false                 # gone, or not chosen
var lean: float = 0.5                  # where across the card the person stands
var shade: float = 0.55                # how much of the lower half darkens for words
var mirror: bool = false               # looks to the left
var plain: bool = false                # a small face: no blades, no shade
var upright: bool = false              # keeps the whole head over the words however wide it is made
var low_shade: bool = false            # a short card: the shade starts at the words, so eyes and mouth stay clear of it
var turnable: bool = false             # a finger can turn the person round
var live: TurnedHero                   # once it has
var _drag: float = -1.0
var _face: Portrait
var _veil: Control
var _words: Control
var _box: Vector2 = Vector2.ZERO
var _sides: Vector2 = Vector2.INF      # how far the words were set in from the sides before the lean of the panel is added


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


## The same card, as something to press. on draws a bone frame around it.
static func pressable(plate: HeroPlate, on: bool, on_press: Callable) -> Button:
	var b: Button = UiKit.dress(LeanButton.new(), "", "", on_press)
	b.custom_minimum_size = plate.custom_minimum_size
	for state: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(plate)
	var frame: Control = Control.new()             # bone round the one that is chosen, and round any other while a finger is on it
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.visible = on
	frame.draw.connect(func() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, frame.size).grow(-1.0)
		var line: PackedVector2Array = PageGround.panel(r, PageGround.lean_of(frame.size))
		line.append(line[0])
		frame.draw_polyline(line, UiKit.MARK, 2.0, true))
	b.add_child(frame)
	if not on:
		b.button_down.connect(frame.show)
		b.button_up.connect(frame.hide)
	return b


## Rank, name, or whatever else a card has to say, may be set in further than its corner: the panel leans away from it.
func _set_in_words() -> void:
	if _words == null or _wide():
		return
	if _sides == Vector2.INF:
		_sides = Vector2(_words.offset_left, _words.offset_right)
	var s: float = PageGround.lean_of(size)
	var tall: float = _words.get_combined_minimum_size().y - _words.offset_bottom
	var left: float = roundf(_sides.x + s * clampf(tall / maxf(size.y, 1.0), 0.0, 1.0) * 0.8)
	var right: float = roundf(_sides.y - s * 0.8)
	if not is_equal_approx(_words.offset_left, left) or not is_equal_approx(_words.offset_right, right):
		_words.offset_left = left
		_words.offset_right = right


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


## From now on a finger that goes sideways over the picture turns the person. before: the one who was on this card until it was made anew.
func let_turn(before: TurnedHero = null) -> HeroPlate:
	if TurnedHero.can(hero) and not dark:
		turnable = true
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "Drag to turn"
		if before != null:
			_live(before)
	elif before != null:
		before.queue_free()
	return self


## Takes the living picture off this card, to go on to the next one.
func give_live() -> TurnedHero:
	var t: TurnedHero = live
	live = null
	if t != null:
		remove_child(t)
	return t


func _live(t: TurnedHero) -> void:
	live = t
	add_child(t)
	move_child(t, _veil.get_index())
	_stand_live()


func _stand_live() -> void:
	if live == null:
		return
	var r: Rect2 = _pane()
	var s: float = PageGround.lean_of(r.size)
	live.lean = s
	live.mid = clampf((s * 0.5 + (r.size.x - s) * lean) / r.size.x, 0.2, 0.8) if not _wide() else 0.5
	live.position = r.position
	live.size = r.size
	live._fit()
	if _face != null:
		_face.visible = false


func _gui_input(e: InputEvent) -> void:
	if not turnable:
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drag = 0.0 if e.is_pressed() else -1.0
	elif e is InputEventMouseMotion and _drag >= 0.0:
		var by: float = (e as InputEventMouseMotion).relative.x
		_drag += absf(by)
		if _drag > TurnedHero.FAR:
			if live == null:
				_live(TurnedHero.of(hero, _wide() or size.y < TALL_ENOUGH))
			live.turn(by)
			accept_event()


## Words on the left and the person on the right, rather than words below them.
func _wide() -> bool:
	return not plain and not upright and size.x > size.y * 1.4


## How far down the card the lower lip is. Words that start above this would cover the mouth.
func mouth() -> float:
	return _face.spot.y + Portrait.MOUTH * _face.spot.z * 0.9 if _face != null else 0.0


## The panel the person is in: the whole card, or the right part of a wide one.
func _pane() -> Rect2:
	if not _wide():
		return Rect2(Vector2.ZERO, size)
	var from: float = maxf(size.x * lean - size.y * 0.72, size.x * 0.34)
	return Rect2(from, 0, size.x + size.y * PageGround.LEAN - from, size.y)      # its right side lies past the edge of the card


## Works out how large the person is on this card, and builds the picture again when that changes.
func _stand() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	_set_in_words()
	_stand_live.call_deferred()
	if FIGURES and PortraitStudio.has_figures() and not plain and not dark and not _wide() and size.y >= TALL_ENOUGH:
		_stand_whole()
		return
	var under: float = _words.get_combined_minimum_size().y + 8.0 if _words != null and not _wide() else 0.0
	if _face == null or not size.is_equal_approx(_box):
		_box = size
		if _face != null:
			_face.queue_free()
		var awake: bool = hero != null and hero.engraving_awake and not dark
		_face = Portrait.make(look, star, awake, maxi(1, roundi(size.y / 26.0)), true, dark,
			Portrait.expression_of(hero) if hero != null and not dark else "neutral")
		_face.cut_out = not plain
		if plain and dark:                         # gone: pencil on paper, not a face in the dark
			_face.on_paper = true
			_face.dim = 0.0
		if hero != null:
			_face.worn = Portrait.worn_by(hero)
		_face.broken = hero != null and hero.weapon_broken()
		_face.custom_minimum_size = size
		_face.clip_contents = false                # this card cuts them, not their own window
		_place(under)
		add_child(_face)
		move_child(_face, 0)
	else:
		_place(under)
		if _face.is_inside_tree() and _face._detailed:
			_face._show_portrait()
	_face.size = size
	_face.position = Vector2.ZERO
	_face.pivot_offset = size / 2.0
	_face.scale.x = -1.0 if mirror else 1.0
	_veil.queue_redraw()
	queue_redraw()


## The hero from head to foot as they stand in a fight, feet just behind the words. In a panel this tall that shows who they are, what
## they wear and what they carry.
func _stand_whole() -> void:
	var under: float = _words.get_combined_minimum_size().y if _words != null else 0.0
	var r: Rect2 = _pane()
	var s: float = PageGround.lean_of(r.size)
	var tall: float = minf(size.y - under + 14.0, (r.size.x - s) * 2.5)
	var box: Vector2 = Vector2(float(PortraitStudio.WHOLE.x) / PortraitStudio.WHOLE.y, 1.0) * tall
	if _face == null or not size.is_equal_approx(_box):
		_box = size
		if _face != null:
			_face.queue_free()
		_face = Portrait.make(look, star, hero != null and hero.engraving_awake, 1, false, false, Portrait.expression_of(hero) if hero != null else "neutral")
		_face.broken = hero != null and hero.weapon_broken()
		if hero != null:
			_face.worn = Portrait.worn_by(hero)
		_face.state = "ready"
		_face.clip_contents = false
		_face.custom_minimum_size = box
		add_child(_face)
		move_child(_face, 0)
	_face.size = box
	_face.position = Vector2(r.position.x + (r.size.x - s) * lean + s * 0.5 - box.x * 0.5, size.y - under + 14.0 - box.y).round()
	_face.pivot_offset = box / 2.0
	_face.scale.x = -1.0 if mirror else 1.0
	_veil.queue_redraw()
	queue_redraw()


## Tells the portrait where the head goes and what of it the panel shows. In a mirrored card the panel must still lean the same way.
func _place(under: float) -> void:
	var r: Rect2 = _pane()
	var s: float = PageGround.lean_of(r.size)
	var sides: Vector2 = Vector2(r.position.x + s, r.end.x)
	if not plain:
		_face.covered = under
		var at: Vector2 = Portrait.close_up(r.size, r.size.x - s, under)
		var x: float = size.x * lean
		if _wide():
			at = Vector2(Portrait.OVER_EYES + 6.0, 1.0) * (size.y / 400.0)
		else:
			x = r.position.x + s * (1.0 - at.x / r.size.y) + (r.size.x - s) * lean
		_face.spot = Vector3(size.x - x if mirror else x, at.x, at.y)
	_face.pane = Vector3(size.x - sides.y, size.x - sides.x, -s) if mirror else Vector3(sides.x, sides.y, s)


func _draw() -> void:
	if plain and dark:
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.PAPER)
		return
	var c: Color = Color("463b3d") if dark else UiKit.rank_color(star)
	var high: Color = Color("2a2224") if dark else DEEP[clampi(star, 0, 7)]
	var low: Color = UiKit.SLATE.lerp(high, 0.42)
	var r: Rect2 = _pane()
	var s: float = PageGround.lean_of(r.size)
	if _wide():
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.SLATE.lerp(high, 0.30))
	draw_polygon(PageGround.panel(r, s), PackedColorArray([high.lerp(c, 0.16), high.lerp(c, 0.30), low, low]))
	if plain:
		return
	# Light falls behind the head the way everything leans
	var wide: float = r.size.x - s
	for shaft: Array in [[0.52, 0.30, 0.34], [0.88, 0.05, 0.22]]:
		var x: float = r.position.x + wide * float(shaft[0])
		var broad: float = wide * float(shaft[1])
		var lit: Color = Color(c, float(shaft[2]))
		var none: Color = Color(c, 0.0)
		draw_polygon(PackedVector2Array([Vector2(x + s, 0), Vector2(x + s + broad, 0), Vector2(x + broad, r.size.y), Vector2(x, r.size.y)]), PackedColorArray([lit, lit, none, none]))


func _draw_veil() -> void:
	var high: Color = Color("2a2224") if dark else DEEP[clampi(star, 0, 7)]
	var r: Rect2 = _pane()
	var s: float = PageGround.lean_of(r.size)
	var edge: Color = UiKit.rank_color(star) if not dark else UiKit.LINE
	if shade > 0.0 and not _wide() and not plain:
		var deep: Color = UiKit.SLATE.lerp(high, 0.34)
		var none: Color = Color(deep, 0.0)
		var solid: float = size.y - _words.get_combined_minimum_size().y - 12.0 if _words != null else size.y
		var from: float = maxf(0.0, solid - size.y * (0.20 if _words != null else shade * 0.5))
		if _words != null and _face != null:       # never over the mouth
			from = clampf(from, minf(mouth(), solid - 6.0), solid - 6.0)
		_veil.draw_polygon(PageGround.slice(r, s, from, solid), PackedColorArray([none, none, deep, deep]))
		if solid < size.y:
			_veil.draw_colored_polygon(PageGround.slice(r, s, solid, size.y), deep)
	elif _wide() and shade > 0.0:                  # a long name runs on into the panel, and is still read there
		var ink: Color = Color(UiKit.SLATE.lerp(high, 0.30), 0.80)
		var gone: Color = Color(ink, 0.0)
		var far: float = r.position.x + s * 0.6 + size.y * 0.42
		_veil.draw_polygon(PackedVector2Array([Vector2(r.position.x + s * 0.6, size.y * 0.4), Vector2(far, size.y * 0.4), Vector2(far - s * 0.6, size.y), Vector2(r.position.x, size.y)]), PackedColorArray([gone, gone, gone, ink]))
	if not (plain and dark):
		_veil.draw_colored_polygon(PageGround.left_edge(r, s, EDGE - 1.0 if plain else EDGE), edge)
