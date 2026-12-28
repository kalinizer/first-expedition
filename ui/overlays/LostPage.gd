class_name LostPage extends Control
## The page for the dead. The one place that is paper and brown ink instead of black: it should feel like something
## that was taken down off a shelf. Three people at a time, in the order they were lost.

signal closed()

const AT_ONCE: int = 3
const RUST: Color = Color("96301f")

var index: int = 0                    # who the page was opened for
var _row: HBoxContainer
var _earlier: Button
var _later: Button
var _first: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.theme()
	var title: Label = UiKit.label("The lost", 30, UiKit.SEPIA, "quote")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.grow(title)
	_earlier = _pen("Earlier", _turn.bind(-1))
	_later = _pen("Later", _turn.bind(1))
	var shut: Button = _pen("Close", func() -> void: closed.emit())
	_row = UiKit.row([], 26)
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left: HBoxContainer = UiKit.row([_earlier], 0)
	var right: HBoxContainer = UiKit.row([_later, shut], 4)
	for side: HBoxContainer in [left, right]:           # equally wide, so the title stays in the middle
		side.custom_minimum_size.x = 142
	right.alignment = BoxContainer.ALIGNMENT_END
	var page: MarginContainer = UiKit.pad(UiKit.col([UiKit.row([left, title, right], 0), _row], 2), 44, 16, 44, 26)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_first = maxi(0, mini(index, _people().size() - AT_ONCE))
	_show()
	UiKit.fade_in(self, 0.3)


func _people() -> Array[Dictionary]:
	return GameState.session.memorial.fallen


static func _pen(text: String, on_press: Callable) -> Button:
	var b: Button = UiKit.button(text, "", on_press)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiKit.bare(6.0))
	for c: String in ["font_color", "font_hover_color"]:
		b.add_theme_color_override(c, UiKit.SEPIA)
	b.add_theme_color_override("font_pressed_color", RUST)
	b.add_theme_font_size_override("font_size", 17)
	return b


func _turn(by: int) -> void:
	_first = clampi(_first + by * AT_ONCE, 0, maxi(0, _people().size() - AT_ONCE))
	index = -1
	_show()


func _show() -> void:
	var all: Array[Dictionary] = _people()
	_earlier.visible = _first > 0
	_later.visible = _first + AT_ONCE < all.size()
	UiKit.clear(_row)
	for i: int in AT_ONCE:
		var one: Control = _person(all[_first + i], _first + i == index and all.size() > 1) if _first + i < all.size() else Control.new()
		_row.add_child(UiKit.grow(one))


## Everything that was written down about one person. Older saves kept less, so any of it may be missing.
func _person(f: Dictionary, asked: bool) -> Control:
	var face: Portrait = Portrait.make(f["visual"], int(f["star"]), false, 1, true)
	face.on_paper = true
	face.worn = {"scars": (f.get("marks", []) as Array).size(), "years": int(f.get("age", 0))}
	face.custom_minimum_size = Vector2(200, clampf(get_viewport_rect().size.y * 0.37, 122.0, 300.0))
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rule: ColorRect = ColorRect.new()
	rule.color = RUST if asked else UiKit.SEPIA
	rule.custom_minimum_size.y = 2
	var name_of: Label = UiKit.fit(f["name"], 24, UiKit.SEPIA, "title")
	name_of.draw.connect(func() -> void:                # struck out by hand: not quite straight
		var wide: float = minf(name_of.size.x, UiKit.font("title").get_string_size(name_of.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x)
		var y: float = name_of.size.y * 0.56
		name_of.draw_polyline(PackedVector2Array([Vector2(-3, y + 1.5), Vector2(wide * 0.45, y - 0.5), Vector2(wide + 5, y - 2.0)]), Color(UiKit.SEPIA, 0.85), 1.6, true))
	var stay: int = int(f.get("days", 0))
	var when: String = "Day %d to day %d" % [int(f["day"]) - stay + 1, int(f["day"])] if stay > 1 else "Day %d" % int(f["day"])
	var words: VBoxContainer = UiKit.col([_line("%s. %s of %s" % [when, f["profession"], f["world"]], Color("6b5548")),
		_line(str(f["how"]) if str(f.get("how", "")) != "" else "%s." % str(f["cause"]).capitalize(), UiKit.SEPIA)], 3)
	if str(f.get("last_words", "")) != "":
		var said: Label = _line("\u201c%s\u201d" % f["last_words"], RUST)
		said.add_theme_font_override("font", UiKit.font("quote"))
		said.add_theme_font_size_override("font_size", 20)
		said.add_theme_constant_override("line_spacing", -9)      # Grenze leaves a lot of air above its letters
		words.add_child(said)
	if stay > 0:
		words.add_child(_line(_times(int(f.get("expeditions", 0))) + ".", Color("6b5548")))
	for one: Dictionary in (f.get("mourners", []) as Array).slice(0, 2):
		if one["kind"] != "settlement":
			words.add_child(_line(str(one["line"]), Color("6b5548")))
	var s: GameSession = GameState.session
	if str(f.get("unfinished", "")) != "":
		words.add_child(_line(str(f["unfinished"]), RUST))
	var story: Dictionary = Witness.of(s, f["id"])
	var told: int = 0
	for id: String in (story.get("versions", {}) as Dictionary):
		var who: HeroData = s.hero(id)
		if who != null and told < 3:
			told += 1
			words.add_child(_line("%s: %s" % [who.given_name(), Witness.text(story, story["versions"][id])], Color("6b5548")))
	var held: float = Witness.held(s, f["id"])
	face.forgotten = 1.0 - held
	if held <= 0.0:
		face.modulate.a = 0.0             # nobody left who knew them: only the name
	var rest: ScrollContainer = UiKit.scroll(words)
	rest.get_v_scroll_bar().modulate = Color(UiKit.SEPIA, 0.5)
	return UiKit.col([face, rule, name_of, rest], 0)


static func _line(text: String, color: Color) -> Label:
	return UiKit.para(text, 15, color)


static func _times(n: int) -> String:
	return "Never went into the Tower" if n == 0 else "Went into the Tower %s" % (["once", "twice"][n - 1] if n < 3 else "%d times" % n)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("32241d"))
	var r: Rect2 = Rect2(Vector2.ZERO, size).grow_individual(-22, -12, -22, -12)
	draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, UiKit.PAPER)
	draw_rect(r.grow(-5), Color(UiKit.SEPIA, 0.28), false, 1.0)
