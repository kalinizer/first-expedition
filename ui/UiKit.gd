class_name UiKit extends RefCounted
## Colours, type and small builders for the client. One unit is one dp: Main sets the window's
## content scale from the screen density, so the 48 below really is 48 dp on a phone.
##
## The rules every screen follows:
##   A hairline border and one cut corner mean "you can press this". Nothing else gets a border.
##   Black ink and bone. Bone is the client speaking, and whatever is selected. Gold is value and stars.
##   Red is spent in two places only: the slab for the one main action, and somebody in danger. Health is bone until it is low.
##   Violet is fear, wherever it is shown. The page for the dead is the only thing on paper.
##   Things in the world are pixel art (icon). Things the phone does are line signs (glyph).
##   Groups are told apart by space and one hairline (section), not by putting boxes in boxes.

const SLATE: Color = Color("0b090c")
const CARD: Color = Color("1a1514")
const RAISED: Color = Color("292120")
const LINE: Color = Color("40352f")
const TEXT: Color = Color("ede2cb")
const SOFT: Color = Color("c6b89f")
const FAINT: Color = Color("a49680")
const MARK: Color = Color("f6e3b4")       # the client's own voice, and what is selected
const EMBER: Color = Color("cf4429")      # the slab under the one main action
const BLUE: Color = Color("86b4cc")       # breath, frost and water: cold things
const GOLD: Color = Color("dfb050")
const GREEN: Color = Color("a3bd8a")
const RED: Color = Color("ff6a50")        # danger, bright enough to read as words
const VIOLET: Color = Color("a893ea")
const PAPER: Color = Color("ece0c8")      # only for the dead
const SEPIA: Color = Color("2b1c18")
## The title screen stands outside the client, before anybody has logged in, so it has its own few colours.
const NIGHT: Color = Color("121829")      # its panels and shade
const DUSK: Color = Color("8a90ab")       # its hairlines and quiet words
const IVORY: Color = Color("f1e8d4")      # its words, and the one way in
const GILT: Color = Color("cda566")       # what is lit or under the finger
const TOUCH: float = 48.0
## The only text sizes there are: a note, reading text, a name in a list, a name on a card, a page title, a headline,
## and a figure meant to be seen from across the room. Gaps between things are 4, 8, 12 or 16.
const TYPE: Array[int] = [13, 15, 17, 20, 24, 30, 40]

## "Larger text" in Settings. Only type grows: the layouts are drawn for 740x360 units and have no room to be
## zoomed as a whole (at 16:9 the window has about 1% to spare).
static var large: bool = false
## Off in the test suite, where a layout is measured at rest, and for people who asked for less motion.
static var motion: bool = true
## "Left-handed" in Settings: what the thumbs use changes sides. See sided().
static var upright: bool = false          # fights are held upright, in one hand; everything else stays as it was
static var left_handed: bool = false

static var _theme: Theme
static var _glyph_index: Dictionary = {}
static var _glyph_cache: Dictionary = {}
static var _fonts: Dictionary = {}
static var _icon_index: Dictionary = {}
static var _icon_cache: Dictionary = {}
static var _gear_index: Dictionary = {}


static func font(which: String) -> Font:
	if _fonts.is_empty():
		_fonts = {
			"body": load("res://assets/fonts/barlow-latin-500-normal.woff2"),
			"label": load("res://assets/fonts/barlow-condensed-latin-500-normal.woff2"),
			"strong": load("res://assets/fonts/barlow-condensed-latin-600-normal.woff2"),
			"heavy": load("res://assets/fonts/barlow-condensed-latin-700-normal.woff2"),
			"quote": load("res://assets/fonts/grenze-latin-400-italic.woff2"),
			"term": load("res://assets/fonts/jetbrains-mono-latin-500-normal.woff2"),
		}
		var num: FontVariation = FontVariation.new()      # every digit equally wide, so counters do not shiver
		num.base_font = _fonts["strong"]
		num.opentype_features = {"tnum": 1, "lnum": 1}
		_fonts["mono"] = num
		var name_of: FontVariation = FontVariation.new()  # Grenze: carved letters for names and headlines, with figures of one height
		name_of.base_font = load("res://assets/fonts/grenze-latin-600-normal.woff2")
		name_of.opentype_features = {"lnum": 1}
		_fonts["title"] = name_of
	return _fonts[which]


static func box(fill: Color, border: Color = LINE, radius: int = 3, pad: float = 10.0, width: int = 1) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


## A type size as it should be drawn now. Small sizes gain the most, headlines are big enough already.
static func pt(size: int) -> int:
	if not large:
		return size
	return size + (3 if size < 24 else 2)


## Turns larger text on or off, on everything already on screen as well.
static func set_large(on: bool) -> void:
	large = on
	_size_theme(theme())
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		_resize(tree.root)


## Sizes text as it enters the tree, however its size was set, so no screen has to ask for it.
static func watch(tree: SceneTree) -> void:
	if not tree.node_added.is_connected(_resize_one):
		tree.node_added.connect(_resize_one)
		tree.node_added.connect(Words.see)            # words one may not know, see Words


static func _resize(n: Node) -> void:
	_resize_one(n)
	for k: Node in n.get_children():
		_resize(k)


## The size a screen asked for is kept on the node, so that turning the setting off gives it back exactly.
static func _resize_one(n: Node) -> void:
	var c: Control = n as Control
	if c == null or not c.has_theme_font_size_override("font_size"):
		return
	if not c.has_meta("pt"):
		if not large:
			return
		c.set_meta("pt", c.get_theme_font_size("font_size"))
		var l: Label = c as Label
		if l != null and l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING and l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			l.draw.connect(_squeeze.bind(l))
	c.add_theme_font_size_override("font_size", pt(c.get_meta("pt")))


## A line that would end in dots because it grew gives some of the growth back, down to the size it was asked for.
static func _squeeze(l: Label) -> void:
	var font_of: Font = l.get_theme_font("font")
	var size: int = pt(l.get_meta("pt"))
	var least: int = int(l.get_meta("least", l.get_meta("pt")))
	# Two units to spare: the line is trimmed a little sooner than this measure says it would have to be
	while size > least and font_of.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > l.size.x - 2.0:
		size -= 1
	if size != l.get_theme_font_size("font_size"):
		l.add_theme_font_size_override("font_size", size)


static func _size_theme(t: Theme) -> void:
	t.default_font_size = pt(16)
	t.set_font_size("font_size", "Button", pt(15))
	t.set_font_size("font_size", "LineEdit", pt(17))


## The shape of everything that can be pressed: a hairline and one cut corner.
static func cut(fill: Color, border: Color = LINE, pad: float = 10.0, notch: int = 9) -> StyleBoxFlat:
	var s: StyleBoxFlat = box(fill, border, 1, pad)
	s.corner_radius_bottom_right = notch
	s.corner_detail = 1
	return s


## Only space around something, for groups that need no box.
static func bare(pad: float = 0.0) -> StyleBoxEmpty:
	var s: StyleBoxEmpty = StyleBoxEmpty.new()
	s.set_content_margin_all(pad)
	return s


## Star ranks have a light of their own. It is on the plate behind a face and in the column at the plaza.
static func rank_color(star: int) -> Color:
	return [Color("8f8478"), Color("8f8478"), Color("7fa3b8"), Color("a893ea"), GOLD, Color("f08a5a"), Color("e8708c"), Color("fbf3e2")][clampi(star, 0, 7)]


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t: Theme = Theme.new()
	t.default_font = font("label")
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(CARD))
	for state: Array in [["normal", RAISED, Color("4e413b")], ["hover", Color("362b29"), Color("6e5b52")], ["pressed", Color("4a4139"), MARK], ["disabled", Color("141113"), Color("2a2224")]]:
		t.set_stylebox(state[0], "Button", cut(state[1], state[2]))
	t.set_stylebox("focus", "Button", cut(Color(0, 0, 0, 0), MARK))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", MARK)
	t.set_color("font_disabled_color", "Button", Color("75695a"))
	t.set_font("font", "Button", font("strong"))
	t.set_stylebox("normal", "LineEdit", box(SLATE))
	t.set_stylebox("focus", "LineEdit", box(SLATE, MARK))
	t.set_font("font", "LineEdit", font("label"))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", FAINT)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	var grab: StyleBoxFlat = box(Color("5d4c4c"), Color("5d4c4c"), 2, 2.0, 0)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 2.0, 0))
	for c: String in ["HBoxContainer", "VBoxContainer"]:
		t.set_constant("separation", c, 8)
	_size_theme(t)
	_theme = t
	return t


static func label(text: String, size: int = 15, color: Color = TEXT, which: String = "label") -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", font(which))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A one-line label that gives way instead of pushing its neighbours out: long names end in dots.
static func fit(text: String, size: int = 15, color: Color = TEXT, which: String = "label") -> Label:
	var l: Label = label(text, size, color, which)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A name on a card or in a narrow row: it gives up size, down to least, before it gives up letters.
static func named(text: String, size: int, color: Color = TEXT, least: int = 15, which: String = "title") -> Label:
	var l: Label = fit(text, pt(size), color, which)
	l.set_meta("pt", size)
	l.set_meta("least", least)
	l.draw.connect(_squeeze.bind(l))
	return l


## Makes a button as tall as what is laid over it needs, so words that wrap are not cut.
static func grow_to(b: Button, content: Control, tall: float) -> void:
	content.minimum_size_changed.connect(func() -> void:
		b.custom_minimum_size.y = maxf(tall, content.get_combined_minimum_size().y + content.offset_top - content.offset_bottom))


## Fills a list button with a face standing on its bottom edge and centred text beside it.
static func face_line(b: Button, face: Control, text: Control) -> Button:
	face.size_flags_vertical = Control.SIZE_SHRINK_END
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = row([face, text], 8)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_right = -8
	line.offset_bottom = -1
	b.add_child(line)
	return b


static func para(text: String, size: int = 15, color: Color = SOFT) -> Label:
	var l: Label = label(text, size, color, "body")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## kind: "" quiet, "main" the one action to take, "on" selected, "danger" cannot be undone, "gold" costs or gives value.
## sign: a glyph in front of the words.
static func button(text: String, kind: String = "", on_press: Callable = Callable(), sign: String = "") -> Button:
	return dress(Button.new(), text, kind, on_press, sign)


## The same for a button of another shape.
static func dress(b: Button, text: String, kind: String = "", on_press: Callable = Callable(), sign: String = "") -> Button:
	b.text = text
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	b.focus_mode = Control.FOCUS_NONE
	b.tree_entered.connect(_let_lists_scroll.bind(b))
	var tint: Color = {"main": MARK, "on": MARK, "danger": RED, "gold": GOLD}.get(kind, Color.TRANSPARENT)
	var ink: Color = TEXT
	if kind == "main":
		b.add_theme_stylebox_override("normal", Slab.of(EMBER))
		b.add_theme_stylebox_override("hover", Slab.of(EMBER.lightened(0.10)))
		b.add_theme_stylebox_override("pressed", Slab.of(EMBER.darkened(0.25)))
		b.add_theme_stylebox_override("disabled", Slab.of(Color("33272a")))
		b.add_theme_font_override("font", font("title"))
		b.add_theme_font_size_override("font_size", 17)
		ink = Color("100a0b")
	elif kind != "":
		var idle: StyleBoxFlat = cut(CARD.lerp(tint, 0.20 if kind == "on" else 0.13), Color(tint, 1.0 if kind == "on" else 0.75))
		if kind == "on":
			idle.border_width_left = 4             # chosen: a bar of bone, the same as in a list
		b.add_theme_stylebox_override("normal", idle)
		b.add_theme_stylebox_override("hover", cut(CARD.lerp(tint, 0.26), tint))
		b.add_theme_stylebox_override("pressed", cut(CARD.lerp(tint, 0.34), tint))
		ink = tint.lightened(0.3)
	if kind != "":
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, ink)
	if sign != "":
		b.icon = glyph_texture(sign)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_theme_constant_override("icon_max_width", 20)
		b.add_theme_constant_override("h_separation", 7)
		for c: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
			b.add_theme_color_override(c, ink)
		b.add_theme_color_override("icon_disabled_color", Color("75695a"))
	b.pressed.connect(func() -> void: Sound.play("tap"))
	b.button_down.connect(_give.bind(b))
	b.button_up.connect(_spring.bind(b))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## A sign on its own, for actions everybody knows. The word stays with it for screen readers.
static func sign_button(sign: String, word: String, on_press: Callable, size: float = 22.0) -> Button:
	var b: Button = button("", "", on_press)
	for state: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", cut(Color(MARK, 0.16), Color(MARK, 0.0)))
	b.tooltip_text = word
	b.accessibility_name = word
	var g: TextureRect = glyph(sign, size, SOFT)
	g.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var name_of: Label = label(word)
	name_of.visible = false
	b.add_child(g)
	b.add_child(name_of)
	return b


## A button gives a little under the thumb. The offset transform moves only the picture, never the layout.
static func _give(b: Button) -> void:
	if motion and b.is_inside_tree():
		b.offset_transform_enabled = true
		b.create_tween().tween_property(b, "offset_transform_scale", Vector2.ONE * 0.965, 0.05)


static func _spring(b: Button) -> void:
	if b.is_inside_tree() and b.offset_transform_enabled:
		b.create_tween().tween_property(b, "offset_transform_scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A sign with its word under it, for the places a thumb goes to all the time.
static func tile(sign: String, text: String, kind: String, on_press: Callable, wide: float = 48.0, over_world: bool = false) -> Button:
	var b: Button = button("", kind, on_press)
	b.custom_minimum_size = Vector2(maxf(wide, TOUCH), 50)
	if over_world and kind == "":
		b.add_theme_stylebox_override("normal", cut(Color(SLATE, 0.88)))
	var ink: Color = SLATE if kind == "main" else {"on": MARK, "danger": RED, "gold": GOLD}.get(kind, SOFT)
	var sign_of: TextureRect = glyph(sign, 22, ink)
	sign_of.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var word: Label = label(text, 13, ink.lerp(TEXT, 0.0 if kind == "main" else 0.55), "strong")
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c: VBoxContainer = col([sign_of, word], -1)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(c)
	return b


## A list line: no fill until it is chosen, one hairline under it. chosen lays a bone bar down its left side.
static func line_button(content: Control, chosen: bool, on_press: Callable, tall: float = 52.0, tint: Color = MARK) -> Button:
	var b: Button = button("", "", on_press)
	b.custom_minimum_size.y = tall
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var idle: StyleBoxFlat = box(Color(1, 1, 1, 0.0), LINE, 0, 10.0, 0)
	idle.border_width_bottom = 1
	var on: StyleBoxFlat = box(Color(tint, 0.18), tint, 0, 10.0, 0)
	on.border_width_left = 4
	var under: StyleBoxFlat = idle.duplicate()
	under.bg_color = Color(1, 1, 1, 0.06)
	b.add_theme_stylebox_override("normal", on if chosen else idle)
	b.add_theme_stylebox_override("hover", on if chosen else under)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("disabled", idle)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 11
	content.offset_right = -10
	content.offset_bottom = -1
	b.add_child(content)
	grow_to(b, content, tall)
	return b


## One choice out of a few, as words on a hairline. The chosen one is underlined.
static func tab(text: String, on: bool, on_press: Callable) -> Button:
	var b: Button = button(text, "", on_press)
	var idle: StyleBoxFlat = box(Color(0, 0, 0, 0), LINE, 0, 12.0, 0)
	idle.border_width_bottom = 1
	var lit: StyleBoxFlat = box(Color(MARK, 0.12), MARK, 0, 12.0, 0)
	lit.border_width_bottom = 3
	b.add_theme_stylebox_override("normal", lit if on else idle)
	b.add_theme_stylebox_override("hover", lit if on else idle)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("disabled", idle)
	b.add_theme_color_override("font_color", TEXT if on else SOFT)
	b.add_theme_font_size_override("font_size", 17)
	return b


## The head of a group: a leaning stroke, a few words, then a hairline to the edge, and a number at its end if there is one.
static func section(title: String, right: String = "", color: Color = TEXT) -> Control:
	var rule: ColorRect = ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(12, 1)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stroke: Control = Control.new()
	stroke.custom_minimum_size = Vector2(6, 13)
	stroke.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stroke.draw.connect(func() -> void:
		stroke.draw_colored_polygon(PackedVector2Array([Vector2(3, 0), Vector2(6, 0), Vector2(3, 13), Vector2(0, 13)]), color))
	var line: HBoxContainer = row([stroke, label(title, 15, color, "heavy"), rule], 7)
	if right != "":
		line.add_child(label(right, 15, SOFT, "mono"))
	return line


static func hairline(upright: bool = false) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = LINE
	r.custom_minimum_size = Vector2(1, 0) if upright else Vector2(0, 1)
	r.size_flags_vertical = Control.SIZE_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A name over its number: how every quantity is written.
static func figure(name_of: String, amount: String, size: int = 20, color: Color = TEXT) -> VBoxContainer:
	return col([label(name_of, 13, FAINT), label(amount, size, color, "mono")], -3)


static func pad(child: Control, left: float, top: float = 0.0, right: float = -1.0, bottom: float = -1.0) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", int(left))
	m.add_theme_constant_override("margin_top", int(top))
	m.add_theme_constant_override("margin_right", int(right if right >= 0.0 else left))
	m.add_theme_constant_override("margin_bottom", int(bottom if bottom >= 0.0 else top))
	if child != null:
		m.add_child(child)
	return m


static func push() -> Control:
	var c: Control = Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# ------------------------------------------------------------------ hands

## Marks an anchored control as one that belongs to the thumbs: with "Left-handed" on it stands mirrored. Call it after its
## anchors and offsets are set. A child of a container has no anchors of its own and cannot be sided this way.
static func sided(c: Control) -> void:
	c.add_to_group("sided")
	_flip(c)


static func set_left_handed(on: bool) -> void:
	left_handed = on
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group("sided"):
		_flip(n as Control)
	tree.call_group("sided_relay", "resided")


## Where something this wide stands in a field this wide: x as written for the right hand, mirrored for the left.
static func across(x: float, wide: float, field: float) -> float:
	return field - x - wide if left_handed else x


static func _flip(c: Control) -> void:
	if bool(c.get_meta("left", false)) == left_handed:
		return
	c.set_meta("left", left_handed)
	var anchors: Vector2 = Vector2(1.0 - c.anchor_right, 1.0 - c.anchor_left)
	var offsets: Vector2 = Vector2(-c.offset_right, -c.offset_left)
	c.anchor_left = anchors.x
	c.anchor_right = anchors.y
	c.anchor_left = anchors.x                  # setting one anchor may have pushed the other
	c.offset_left = offsets.x
	c.offset_right = offsets.y
	if c.grow_horizontal != Control.GROW_DIRECTION_BOTH:
		c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if c.grow_horizontal == Control.GROW_DIRECTION_END else Control.GROW_DIRECTION_END


# ------------------------------------------------------------------ motion: short, and only position, scale and alpha

## Slides something in from an edge. Only the picture moves: the layout is already where it will end.
static func slide_in(c: Control, from: Vector2, seconds: float = 0.2, delay: float = 0.0) -> void:
	if not motion:
		return
	c.offset_transform_enabled = true
	c.offset_transform_position = from
	c.modulate.a = 0.0
	var t: Tween = c.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "offset_transform_position", Vector2.ZERO, seconds).set_delay(delay)
	t.tween_property(c, "modulate:a", 1.0, seconds * 0.7).set_delay(delay)


static func fade_in(c: CanvasItem, seconds: float = 0.18, delay: float = 0.0) -> void:
	if not motion:
		return
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, seconds).set_delay(delay)


## Counts a number up. form turns the value into the words to show.
static func count(l: Label, from: float, to: float, form: Callable, seconds: float = 0.5, delay: float = 0.0) -> void:
	l.text = form.call(to)
	if not motion or is_equal_approx(from, to) or not l.is_inside_tree():
		return
	l.text = form.call(from)
	l.create_tween().tween_method(func(v: float) -> void: l.text = form.call(v), from, to, seconds).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ pictures

static func glyph_texture(id: String) -> AtlasTexture:
	if _glyph_index.is_empty():
		_glyph_index = JSON.parse_string(FileAccess.get_file_as_string("res://assets/glyphs.json"))
	if not _glyph_cache.has(id):
		var a: AtlasTexture = AtlasTexture.new()
		a.atlas = load("res://assets/glyphs.png")
		a.region = Rect2(int(_glyph_index[id]) * 72, 0, 72, 72)
		_glyph_cache[id] = a
	return _glyph_cache[id]


static func glyph(id: String, size: float = 20.0, color: Color = TEXT) -> TextureRect:
	var t: TextureRect = _picture(glyph_texture(id), size)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.self_modulate = color
	return t


static func _picture(texture: Texture2D, size: float) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = texture
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Drawn pixels need a whole number of screen pixels each, or some come out fatter than others. Small signs
## are twelve across, and the large ones have twenty four.
static func whole(size: float) -> float:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var k: float = tree.root.content_scale_factor if tree != null else 1.0
	var across: float = 12.0 if size * k < 40.0 else 24.0
	return maxf(1.0, roundf(size * k / across)) * across / k


static func icon_texture(id: String) -> AtlasTexture:
	if _icon_index.is_empty():
		_icon_index = JSON.parse_string(FileAccess.get_file_as_string("res://assets/icons.json"))
		_gear_index = JSON.parse_string(FileAccess.get_file_as_string("res://assets/icons_gear.json"))
	if not _icon_cache.has(id):
		var a: AtlasTexture = AtlasTexture.new()
		if _gear_index.has(id):                    # weapons and armour: pictures of the models, see tools/dev/WeaponIcons.gd
			a.atlas = load("res://assets/icons_gear.png")
			a.region = Rect2(int(_gear_index[id]) * 96, 0, 96, 96)
			_icon_cache[id] = a
			return a
		a.atlas = load("res://assets/icons.png")
		a.region = Rect2(int(_icon_index[id]) * 24, 0, 24, 24)
		_icon_cache[id] = a
	return _icon_cache[id]


static func icon(id: String, size: float = 18.0) -> TextureRect:
	var t: TextureRect = _picture(icon_texture(id), whole(size))
	if _gear_index.has(id):
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.custom_minimum_size = Vector2(size, size) * 1.4
	return t


## Stars stand close together, in the light of their rank from the fourth on.
static func stars(count_of: int, size: float = 12.0) -> HBoxContainer:
	var line: HBoxContainer = row([], int(-size * 0.08))
	for i: int in count_of:
		line.add_child(glyph("star", size, GOLD))
	return line


static func row(children: Array, gap: int = 8) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in children:
		h.add_child(c)
	return h


static func col(children: Array, gap: int = 8) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in children:
		v.add_child(c)
	return v


static func card(child: Control, fill: Color = CARD, border: Color = LINE, pad: float = 10.0) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(fill, border, 3, pad))
	p.add_child(child)
	return p


static func grow(c: Control, ratio: float = 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	return c


static func spacer() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A button in a list hands the finger on to the list, or a drag that starts on it would never scroll. Anywhere else it
## keeps the touch to itself, so nothing behind it reacts.
static func _let_lists_scroll(b: Button) -> void:
	var up: Node = b.get_parent()
	while up is Control:
		if up is ScrollContainer:
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		up = up.get_parent()


static func scroll(child: Control) -> ScrollContainer:
	var s: ScrollContainer = ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func cost(icon_id: String, amount: String, enough: bool = true) -> HBoxContainer:
	return row([icon(icon_id, 16), label(amount, 15, TEXT if enough else RED, "mono")], 5)


static func commas(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func clear(c: Node) -> void:
	for k: Node in c.get_children():
		c.remove_child(k)
		k.queue_free()
