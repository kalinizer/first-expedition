class_name TableOverlay extends Control
## Supper, seen from above. Tap one person and then another, and they swap places. What each would learn is on them. The rules are in
## core/salin/SupperTable.gd; nothing is decided here.

signal closed

const FOOT: float = 60.0            # the line at the bottom, and the button
const EDGE: float = 6.0

var seats: Array[String] = []
var picked: String = ""             # waits for somebody to swap with
var told: String = ""               # whom the line at the bottom is about
var only: String = ""               # the one word that is shown, or "" for every word
var _cards: Dictionary = {}         # person -> Seat
var _board: Control                 # the table itself
var _wood: Rect2
var _line: Label
var _which: Button
var _title: Label


static func words() -> Dictionary:
	return SupperTable.table()["screen"]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var back: ColorRect = ColorRect.new()
	back.color = UiKit.SLATE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_board = Control.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_table)
	add_child(_board)
	_title = UiKit.label(words()["title"], 24, UiKit.TEXT, "title")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)
	_which = UiKit.button("", "", _next_word, "again")
	add_child(_which)
	seats = SupperTable.tonight(GameState.session)
	for id: String in seats:
		var c: Seat = Seat.new(GameState.session.hero(id))
		c.pressed.connect(_tap.bind(id))
		_cards[id] = c
		add_child(c)
	var shut: Button = UiKit.sign_button("close", "Close", close)
	shut.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shut.offset_left = -UiKit.TOUCH
	shut.offset_bottom = UiKit.TOUCH
	add_child(shut)
	_line = UiKit.para(words()["hint"], 15, UiKit.TEXT)
	_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sit: Button = UiKit.button(words()["sit"], "main", _sit_down)
	sit.custom_minimum_size.x = 150
	var foot: HBoxContainer = UiKit.row([_line, sit], 14)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 14
	foot.offset_right = -10
	foot.offset_top = -FOOT
	foot.offset_bottom = -6
	add_child(foot)
	resized.connect(_place)
	_refresh()
	_place()


func close() -> void:
	closed.emit()
	queue_free()


func _tap(id: String) -> void:
	if picked == "" or picked == id:
		picked = id if picked == "" else ""
		told = id
	else:
		var a: int = seats.find(picked)
		var b: int = seats.find(id)
		seats[a] = id
		seats[b] = picked
		told = picked                    # the one who was moved
		picked = ""
		_place()
	_refresh()


func _sit_down() -> void:
	var r: Dictionary = GameState.seat_table(seats)
	if r["ok"]:
		close()
	else:
		_line.text = str(r["reason"]) + "."


## The words somebody at this table knows, in the order of the book.
func _at_table() -> Array[String]:
	var out: Array[String] = []
	var book: Dictionary = Salin.book(GameState.session)
	for m: String in book["moments"]:
		if seats.any(func(id: String) -> bool: return not SalinCore.of(book, id, m).is_empty()):
			out.append(m)
	return out


func _next_word() -> void:
	var all: Array[String] = [""]
	all.append_array(_at_table())
	only = all[(all.find(only) + 1) % all.size()]
	_refresh()


func _refresh() -> void:
	var s: GameSession = GameState.session
	var book: Dictionary = Salin.book(s)
	var lessons: Dictionary = {}
	for l: Dictionary in SupperTable.result(s, seats):
		if only == "" or l["moment"] == only:
			lessons[l["person"]] = l
	for id: String in seats:
		(_cards[id] as Seat).show_state(lessons.get(id, {}), _holds(book, id), id == picked, id == told)
	var many: bool = _at_table().size() > 1
	_which.visible = many
	_title.visible = not many
	_which.text = str(words()["all"]) if only == "" else str(words()["only"]).format({"word": book["moments"][only]["word"]})
	if told != "":
		_line.text = SupperTable.says(s, seats, told)


## What somebody already has of the word or words shown: {sign, text}, {} for nothing.
func _holds(book: Dictionary, id: String) -> Dictionary:
	var mine: Array = _at_table().filter(func(m: String) -> bool: return (only == "" or m == only) and not SalinCore.of(book, id, m).is_empty())
	if mine.is_empty():
		return {}
	var saw: bool = mine.any(func(m: String) -> bool: return SalinCore.of(book, id, m)["how"] != "heard")
	if mine.size() > 1:
		return {"sign": "eye" if saw else "", "text": str(words()["many"]).format({"n": mine.size()})}
	var c: Dictionary = SalinCore.of(book, id, mine[0])
	if not SalinCore.right(book, c["version"]):
		return {"sign": "", "text": words()["mistaken"]}
	return {"sign": "", "text": words()["heard"]} if c["how"] == "heard" else {"sign": "eye", "text": words()["there"]}


## Seats run clockwise from the top left: the far side, one at the right end, the near side, one at the left end.
func _place() -> void:
	var n: int = seats.size()
	if n == 0 or size.y < 100.0:
		return
	var ends: bool = n >= 5
	var far: int = ceili((n - 2) / 2.0) if ends else ceili(n / 2.0)
	var near: int = n - far - (2 if ends else 0)
	var room: Rect2 = Rect2(EDGE, 2, size.x - EDGE * 2.0, size.y - FOOT - 6.0)
	var cell: Vector2 = Vector2(minf(room.size.x / 7.0, 132.0), clampf(room.size.y * 0.335, 96.0, 124.0))
	var wide: float = maxf(far, 2) * cell.x
	var mid: Vector2 = room.get_center()
	_wood = Rect2(mid.x - wide / 2.0, room.position.y + cell.y + 4.0, wide, room.size.y - cell.y * 2.0 - 8.0)
	var at: Array[Vector2] = []
	for i: int in far:
		at.append(Vector2(mid.x + (i - (far - 1) / 2.0) * cell.x, room.position.y + cell.y / 2.0))
	if ends:
		at.append(Vector2(_wood.end.x + cell.x / 2.0 + 2.0, mid.y))
	for i: int in near:
		at.append(Vector2(mid.x - (i - (near - 1) / 2.0) * cell.x, room.end.y - cell.y / 2.0))
	if ends:
		at.append(Vector2(_wood.position.x - cell.x / 2.0 - 2.0, mid.y))
	for i: int in n:
		var c: Seat = _cards[seats[i]]
		c.size = cell - Vector2(4, 0)
		c.position = at[i] - c.size / 2.0
	_title.size = _wood.size
	_title.position = _wood.position
	_which.size = Vector2(minf(220.0, wide - 24.0), UiKit.TOUCH)
	_which.position = _wood.get_center() - _which.size / 2.0
	_board.queue_redraw()


func _draw_table() -> void:
	_board.draw_style_box(UiKit.box(Color("2c2019"), Color("5a4230"), 18, 0.0, 2), _wood)
	for k: int in [1, 2]:                  # the joints between the boards
		var y: float = _wood.position.y + _wood.size.y * k / 3.0
		_board.draw_line(Vector2(_wood.position.x + 6, y), Vector2(_wood.end.x - 6, y), Color("1e1510"), 1.5)


## One person at the table: the face, the sign beside it, the name, and one short line.
class Seat extends Button:
	var _sign: Control
	var _eye: TextureRect
	var _small_eye: TextureRect             # was there for one word, and would learn another
	var _how: Label
	var _note: Label
	var _lesson: Dictionary = {}

	func _init(h: HeroData) -> void:
		focus_mode = Control.FOCUS_NONE
		accessibility_name = h.given_name()
		var name_of: Label = UiKit.named(h.given_name(), 17, UiKit.TEXT, 13, "strong")
		_note = UiKit.named("", 15, UiKit.SOFT, 13)
		for l: Label in [name_of, _note]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sign = Control.new()
		_sign.custom_minimum_size = Vector2(26, 26)
		_sign.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_sign.draw.connect(_draw_sign)
		_eye = UiKit.glyph("eye", 24, UiKit.SOFT)
		_eye.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_how = UiKit.label("", 13, UiKit.TEXT, "strong")
		_how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var beside: VBoxContainer = UiKit.col([_sign, _eye, _how], 0)
		beside.alignment = BoxContainer.ALIGNMENT_CENTER
		beside.custom_minimum_size.x = 38
		var top: HBoxContainer = UiKit.row([Portrait.of(h, 2, true), beside], 2)
		top.alignment = BoxContainer.ALIGNMENT_CENTER
		var all: VBoxContainer = UiKit.col([top, name_of, _note], -2)
		all.alignment = BoxContainer.ALIGNMENT_CENTER
		all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(all)
		for c: Node in find_children("*", "Control", true, false):
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_small_eye = UiKit.glyph("eye", 18, UiKit.TEXT)
		_small_eye.position = Vector2(4, 3)
		add_child(_small_eye)

	func show_state(lesson: Dictionary, holds: Dictionary, picked: bool, told: bool) -> void:
		_lesson = lesson
		var learns: bool = not lesson.is_empty()
		_sign.visible = learns
		_eye.visible = not learns and holds.get("sign", "") == "eye"
		_small_eye.visible = learns and holds.get("sign", "") == "eye"
		_how.visible = learns
		if learns:
			_how.text = TableOverlay.words()["whole" if lesson["right"] else "wrong"]
			_how.add_theme_color_override("font_color", _ink())
		_note.text = str(lesson["word"]) if learns else str(holds.get("text", ""))
		_note.add_theme_color_override("font_color", _ink() if learns else UiKit.SOFT)
		var look: StyleBoxFlat = UiKit.cut(Color("3a3024") if picked else UiKit.CARD, UiKit.MARK if picked or told else UiKit.LINE, 2.0)
		look.set_border_width_all(2 if picked else 1)
		for state: String in ["normal", "hover", "pressed"]:
			add_theme_stylebox_override(state, look)
		_sign.queue_redraw()

	func _ink() -> Color:
		return UiKit.GREEN if _lesson["right"] else UiKit.GOLD

	## Whole: a full disc with a tick. With a mistake: a disc broken in two.
	func _draw_sign() -> void:
		if _lesson.is_empty():
			return
		var mid: Vector2 = _sign.size / 2.0
		if _lesson["right"]:
			_sign.draw_circle(mid, 12.0, _ink(), true, -1.0, true)
			_sign.draw_polyline(PackedVector2Array([mid + Vector2(-6, 0), mid + Vector2(-2, 5), mid + Vector2(6, -5)]), UiKit.SLATE, 3.0, true)
			return
		var crack: Array[Vector2] = [Vector2(2, 0), Vector2(-3, -4), Vector2(3, 3), Vector2(-2, 0)]
		for side: float in [-1.0, 1.0]:
			var half: PackedVector2Array = []
			for i: int in 13:
				var a: float = -PI / 2.0 + side * PI * i / 12.0
				half.append(mid + Vector2(cos(a), sin(a)) * 11.0 + Vector2(side * 2.0, side * 1.5))
			for i: int in crack.size():
				half.append(mid + Vector2(crack[3 - i].x, 7.0 - i * 4.7) + Vector2(side * 2.0, side * 1.5))
			_sign.draw_colored_polygon(half, _ink())
