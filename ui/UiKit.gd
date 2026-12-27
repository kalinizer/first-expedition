class_name UiKit extends RefCounted
## Colours, type and small builders for the Moebius client. One unit is one dp: Main sets the window's
## content scale from the screen density, so the 48 below really is 48 dp on a phone.

const SLATE: Color = Color("0e1218")
const CARD: Color = Color("161c26")
const RAISED: Color = Color("1f2733")
const LINE: Color = Color("2b3544")
const TEXT: Color = Color("e6ebf2")
const SOFT: Color = Color("a3b0c2")
const FAINT: Color = Color("8290a5")
const CYAN: Color = Color("38bdf8")
const GOLD: Color = Color("fbbf24")
const GREEN: Color = Color("34d399")
const RED: Color = Color("f43f5e")
const VIOLET: Color = Color("a78bfa")
const TOUCH: float = 48.0

static var _theme: Theme
static var _fonts: Dictionary = {}
static var _icon_index: Dictionary = {}
static var _icon_cache: Dictionary = {}


static func font(which: String) -> Font:
	if _fonts.is_empty():
		_fonts = {
			"body": load("res://assets/fonts/barlow-latin-500-normal.woff2"),
			"label": load("res://assets/fonts/barlow-condensed-latin-500-normal.woff2"),
			"strong": load("res://assets/fonts/barlow-condensed-latin-600-normal.woff2"),
			"title": load("res://assets/fonts/barlow-condensed-latin-700-normal.woff2"),
			"mono": load("res://assets/fonts/jetbrains-mono-latin-500-normal.woff2"),
		}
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


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t: Theme = Theme.new()
	t.default_font = font("label")
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(CARD))
	for state: Array in [["normal", RAISED, LINE], ["hover", Color("263140"), Color("3a4759")], ["pressed", Color("0f1620"), CYAN], ["disabled", Color("141a23"), Color("212a36")]]:
		t.set_stylebox(state[0], "Button", box(state[1], state[2]))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), CYAN))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", Color("66748a"))
	t.set_font("font", "Button", font("strong"))
	t.set_font_size("font_size", "Button", 16)
	t.set_stylebox("normal", "LineEdit", box(SLATE))
	t.set_stylebox("focus", "LineEdit", box(SLATE, CYAN))
	t.set_font("font", "LineEdit", font("mono"))
	t.set_font_size("font_size", "LineEdit", 14)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", FAINT)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	var grab: StyleBoxFlat = box(Color("3a4759"), Color("3a4759"), 2, 2.0, 0)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 2.0, 0))
	for c: String in ["HBoxContainer", "VBoxContainer"]:
		t.set_constant("separation", c, 8)
	_theme = t
	return t


static func label(text: String, size: int = 16, color: Color = TEXT, which: String = "label") -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", font(which))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A one-line label that gives way instead of pushing its neighbours out: long names end in dots.
static func fit(text: String, size: int = 16, color: Color = TEXT, which: String = "label") -> Label:
	var l: Label = label(text, size, color, which)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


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


static func para(text: String, size: int = 14, color: Color = SOFT) -> Label:
	var l: Label = label(text, size, color, "body")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## kind: "" quiet, "main" the one action to take, "danger" cannot be undone, "gold"
static func button(text: String, kind: String = "", on_press: Callable = Callable()) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	b.focus_mode = Control.FOCUS_NONE
	var tint: Color = {"main": CYAN, "danger": RED, "gold": GOLD}.get(kind, Color.TRANSPARENT)
	if kind != "":
		b.add_theme_stylebox_override("normal", box(tint if kind == "main" else CARD.lerp(tint, 0.15), tint))
		b.add_theme_stylebox_override("hover", box(tint.lightened(0.12) if kind == "main" else CARD.lerp(tint, 0.26), tint))
		b.add_theme_stylebox_override("pressed", box(tint.darkened(0.25) if kind == "main" else CARD.lerp(tint, 0.36), tint))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, SLATE if kind == "main" else tint.lightened(0.25))
	b.pressed.connect(func() -> void: Sound.play("tap"))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


static func icon_texture(id: String) -> AtlasTexture:
	if _icon_index.is_empty():
		_icon_index = JSON.parse_string(FileAccess.get_file_as_string("res://assets/icons.json"))
	if not _icon_cache.has(id):
		var a: AtlasTexture = AtlasTexture.new()
		a.atlas = load("res://assets/icons.png")
		a.region = Rect2(int(_icon_index[id]) * 12, 0, 12, 12)
		_icon_cache[id] = a
	return _icon_cache[id]


static func icon(id: String, size: float = 18.0) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = icon_texture(id)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func stars(count: int, size: float = 12.0) -> HBoxContainer:
	var line: HBoxContainer = row([], 1)
	for i: int in count:
		line.add_child(icon("star", size))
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


static func scroll(child: Control) -> ScrollContainer:
	var s: ScrollContainer = ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func cost(icon_id: String, amount: String, enough: bool = true) -> HBoxContainer:
	return row([icon(icon_id, 16), label(amount, 14, TEXT if enough else RED, "mono")], 5)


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
