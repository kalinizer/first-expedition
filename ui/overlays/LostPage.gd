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
var _alone: int = -1                  # whose accounts are open beside them, on a page that is otherwise full
var _naming: String = ""              # whom a place is being named after just now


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
	var keep: Button = _pen("Keep a picture", Callable())
	var film: Button = _pen("Their life", func() -> void: EventBus.film_asked.emit(_whose()))
	keep.pressed.connect(_keep.bind(keep))
	var left: HBoxContainer = UiKit.row([_earlier, keep, film], 0)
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


## A picture of whoever the page is open at, to keep.
func _whose() -> Dictionary:
	var all: Array[Dictionary] = _people()
	if all.is_empty():
		return {}
	return all[_alone if _alone >= 0 else index if index >= 0 and index < all.size() else _first]


func _keep(b: Button) -> void:
	var who: Dictionary = _whose()
	if who.is_empty():
		return
	b.disabled = true
	var path: String = await KeepCard.take(self, KeepCard.of_the_dead(GameState.session, who), HousePicture.file_name(GameState.session) + "-in-memory", HousePicture.places())
	if is_inside_tree():
		b.disabled = false
		b.text = "No room" if path == "" else "Kept"


func _turn(by: int) -> void:
	_first = clampi(_first + by * AT_ONCE, 0, maxi(0, _people().size() - AT_ONCE))
	index = -1
	_alone = -1
	_show()


func _show() -> void:
	var all: Array[Dictionary] = _people()
	var shown: Array[int] = []
	if _alone >= 0:
		shown.append(_alone)
	else:
		for i: int in range(_first, mini(_first + AT_ONCE, all.size())):
			shown.append(i)
	_earlier.visible = _alone < 0 and _first > 0
	_later.visible = _alone < 0 and _first + AT_ONCE < all.size()
	UiKit.clear(_row)
	var beside: bool = shown.size() < AT_ONCE and not shown.is_empty()      # room to spare: the accounts get it
	var whose: int = -1
	if beside:
		whose = index if shown.has(index) else shown[-1]
	for i: int in shown:
		_row.add_child(UiKit.grow(_person(all[i], i == index and all.size() > 1 and _alone < 0, i, not beside)))
	if beside:
		var told: Control = UiKit.grow(_accounts(all[whose]))
		told.size_flags_stretch_ratio = AT_ONCE - shown.size()
		_row.add_child(told)
	else:
		for i: int in AT_ONCE - shown.size():
			_row.add_child(UiKit.grow(Control.new()))


## What the living say about one death, each in their own way.
func _accounts(f: Dictionary) -> Control:
	var s: GameSession = GameState.session
	var list: VBoxContainer = UiKit.col([], 10)
	var drawn: TextureRect = LastBlow.drawing(s.root, str(f["id"]))
	if drawn != null:
		list.add_child(drawn)
	var story: Dictionary = Witness.of(s, f["id"])
	var ids: Array[String] = Witness.differing(s, story, 4)
	if not story.is_empty():
		list.add_child(UiKit.label("What they say happened" if not ids.is_empty() else "Nobody left can say what happened.", 20, UiKit.SEPIA, "quote"))
	var said: Dictionary = {}              # the same words from two people are printed once, under both names
	for id: String in ids:
		var v: Dictionary = story["versions"][id]
		var line: String = Witness.text(story, v)
		if not said.has(line):
			said[line] = []
		(said[line] as Array).append(s.hero(id).given_name() + ("" if v["saw"] else ", who was told"))
	for line: String in said:
		list.add_child(UiKit.col([UiKit.label(" and ".join(said[line]), 15, RUST, "title"), _line(line, Color("4a382e"))], 1))
	if _alone >= 0:
		list.add_child(_pen("Back to the page", _open.bind(-1)))
	var rest: ScrollContainer = UiKit.scroll(list)
	rest.get_v_scroll_bar().modulate = Color(UiKit.SEPIA, 0.5)
	return rest


func _open(who: int) -> void:
	_alone = who
	_show()


## Everything that was written down about one person. Older saves kept less, so any of it may be missing.
func _person(f: Dictionary, asked: bool, at: int, offer: bool) -> Control:
	var face: Portrait = Portrait.make(f["visual"], int(f["star"]), false, 1, true)
	face.on_paper = true
	face.worn = {"scars": (f.get("marks", []) as Array).size(), "years": int(f.get("age", 0))}
	var tall: float = clampf(get_viewport_rect().size.y * 0.37, 122.0, 300.0)
	face.custom_minimum_size = Vector2(tall * 1.05, tall)       # wide enough for a hood
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rule: ColorRect = ColorRect.new()
	rule.color = RUST if asked else UiKit.SEPIA
	rule.custom_minimum_size.y = 2
	var strip: ColorRect = ColorRect.new()                # the cloth they wore: the same colour as on what they left behind
	strip.color = Carriage.colour(f["visual"])
	strip.custom_minimum_size = Vector2(0, 5)
	var name_of: Label = UiKit.fit(f["name"], 24, UiKit.SEPIA, "title")
	name_of.draw.connect(func() -> void:                # struck out by hand: not quite straight
		var wide: float = minf(name_of.size.x, UiKit.font("title").get_string_size(name_of.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x)
		var y: float = name_of.size.y * 0.56
		name_of.draw_polyline(PackedVector2Array([Vector2(-3, y + 1.5), Vector2(wide * 0.45, y - 0.5), Vector2(wide + 5, y - 2.0)]), Color(UiKit.SEPIA, 0.85), 1.6, true))
	var stay: int = int(f.get("days", 0))
	var when: String = "Day %d to day %d" % [int(f["day"]) - stay + 1, int(f["day"])] if stay > 1 else "Day %d" % int(f["day"])
	var words: VBoxContainer = UiKit.col([_line("%s. %s of %s" % [when, f["profession"], f["world"]], Color("6b5548")),
		_line(str(f["how"]) if str(f.get("how", "")) != "" else "%s%s." % [str(f["cause"]).left(1).to_upper(), str(f["cause"]).substr(1)], UiKit.SEPIA)], 3)
	if str(f.get("last_words", "")) != "":
		var said: Label = _line("\u201c%s\u201d" % f["last_words"], RUST)
		said.add_theme_font_override("font", UiKit.font("quote"))
		said.add_theme_font_size_override("font_size", 20)
		said.add_theme_constant_override("line_spacing", -9)      # Grenze leaves a lot of air above its letters
		words.add_child(said)
	if Keepsake.letter_of(f) != "":
		words.add_child(HandWriting.piece(str(f["id"]), "A letter, never given", Keepsake.letter_of(f), UiKit.SEPIA))
	var body: String = Burial.body_line(GameState.session, f)
	if body != "":
		words.add_child(_line(body, Color("6b5548")))
	if str(f.get("speech", "")) != "":
		words.add_child(_line("%s: \u201c%s\u201d" % [f["speaker_name"], f["speech"]], UiKit.SEPIA))
	if Quirks.first_line(f) != "":
		words.add_child(_line(Quirks.first_line(f), Color("6b5548")))
	if Tomorrow.page(f) != "":
		words.add_child(_line(Tomorrow.page(f), Color("6b5548")))
	if Keepsake.work_line(f) != "":
		words.add_child(_line(Keepsake.work_line(f), Color("6b5548")))
	for line: String in Blame.page(f) + [Marking.piece_line(f), Marking.place_line(f)]:
		if line != "":
			words.add_child(_line(line, RUST))
	if not f.has("place"):
		_name_a_place(words, str(f["id"]))
	if str(f.get("told", "")) != "":                     # what is said of it at home, under what the Master saw
		words.add_child(_line(str(f["told"]), Color("6b5548")))
	if str(f.get("owed", "")) != "":
		words.add_child(_line(str(f["owed"]), RUST))
	if Arcs.grave(GameState.session, f["id"]) != "":
		words.add_child(_line(Arcs.grave(GameState.session, f["id"]), RUST))
	for left: String in Masters.legacy(GameState.session, f):
		words.add_child(_line(left, RUST))
	if stay > 0:
		words.add_child(_line(_times(int(f.get("expeditions", 0))) + ".", Color("6b5548")))
	for one: Dictionary in (f.get("mourners", []) as Array).slice(0, 2):
		if one["kind"] != "settlement":
			words.add_child(_line(str(one["line"]), Color("6b5548")))
	var s: GameSession = GameState.session
	if str(f.get("unfinished", "")) != "":
		words.add_child(_line(str(f["unfinished"]), RUST))
	var held: float = Witness.held(s, f["id"])
	face.forgotten = 1.0 - held
	if held <= 0.0:
		face.modulate.a = 0.0             # nobody left who knew them: only the name
		UiKit.clear(words)
	var rest: ScrollContainer = UiKit.scroll(words)
	rest.get_v_scroll_bar().modulate = Color(UiKit.SEPIA, 0.5)
	var page: VBoxContainer = UiKit.col([face, rule, strip, name_of, rest], 0)
	if offer and not Witness.differing(s, Witness.of(s, f["id"]), 1).is_empty():
		face.custom_minimum_size.y *= 0.82              # make room under the words, not among them
		page.add_child(_pen("How they tell it", _open.bind(at)))
	return page


## One button, and after it the places that have no name yet.
func _name_a_place(words: VBoxContainer, id: String) -> void:
	if _naming != id:
		words.add_child(_pen("Name a place for them", func() -> void:
			_naming = id
			_show()))
		return
	for p: Dictionary in Marking.places():
		if Marking.name_problem(GameState.session, id, p["id"]) != "":
			continue
		words.add_child(_pen("The %s" % p["name"], func() -> void:
			GameState.name_place(id, p["id"])
			_naming = ""
			_show()))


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
