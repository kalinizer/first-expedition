class_name EventFeed extends VBoxContainer
## What happened at home, as one line: the newest, and how many more there are. Touch the line and the camera goes to whoever it is
## about, touch the number and the others open under it, all of them in full. Once there was time to read it only the number stays,
## so that nothing lies over the island for hours. They leave after a while by themselves; the Archive keeps the whole log.

signal picked(about: String)

const WIDE: float = 300.0
const ROW: float = 48.0                 # what a finger needs. What is seen of it is less
const INK: float = 30.0
const FOLDED: float = 100.0
const READ: float = 12.0                # seconds the line stays before it folds up
const STAY: int = 14                    # in-world hours

var most: int = 3
var _shown: Array = []
var _open: bool = false
var _folded: bool = false
var _age: float = 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	add_to_group("sided_relay")
	custom_minimum_size.x = WIDE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## It changed sides.
func resided() -> void:
	_lay()


## The lines worth showing now. at is "Day 2  14:05".
static func recent(s: GameSession, count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var picked_of: Dictionary = {}          # day -> the two lines of its dawn worth showing. The Archive has the rest
	for i: int in range(s.notes.size() - 1, -1, -1):
		if out.size() >= count or s.clock.hours - _hour_of(str(s.notes[i]["at"])) > STAY:
			break
		var day: int = int(str(s.notes[i]["at"]).split(" ", false)[1])
		if Today.of_dawn(s.notes[i], day):
			if not picked_of.has(day):
				picked_of[day] = Today.pick(s, day).values()
			if not picked_of[day].has(s.notes[i]):
				continue
		out.append(s.notes[i])
	return out


static func _hour_of(at: String) -> int:
	var words: PackedStringArray = at.split(" ", false)
	return (int(words[1]) - 1) * 24 + int(words[2].get_slice(":", 0)) if words.size() >= 3 else 0


func newest() -> String:
	return str(_shown[0]["text"]) if not _shown.is_empty() else ""


func refresh(s: GameSession) -> void:
	var now: Array[Dictionary] = recent(s, most)
	if now == _shown:
		return
	var fresh: bool = not now.is_empty() and (_shown.is_empty() or now[0] != _shown[0])
	_shown = now.duplicate()
	UiKit.clear(self)
	for n: Dictionary in now:
		add_child(_row(s, n))
	if not now.is_empty():
		get_child(-now.size()).add_child(_count())
	if fresh:
		_folded = false
		_age = 0.0
	_lay()
	if fresh and is_visible_in_tree():
		UiKit.slide_in(get_child(-now.size()), Vector2(-14, 0), 0.16)


func _process(delta: float) -> void:
	if _shown.is_empty() or _folded or _open or not is_visible_in_tree():
		return
	_age += delta
	if _age > READ:
		_folded = true
		_lay()


## Three ways to stand: the newest line with the number of the others, all of them, or only how many there are.
func _lay() -> void:
	var rows: Array[Node] = get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	for i: int in rows.size():
		var b: Button = rows[i]
		var line: HBoxContainer = b.get_child(0)
		var words: Label = line.get_child(1)
		b.visible = i == 0 or _open
		b.set_meta("tall", _open)
		b.custom_minimum_size.x = FOLDED if _folded else WIDE
		b.size_flags_horizontal = Control.SIZE_SHRINK_END if UiKit.left_handed else Control.SIZE_SHRINK_BEGIN
		words.visible = not _folded
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _open else TextServer.AUTOWRAP_OFF
		words.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if _open else TextServer.OVERRUN_TRIM_ELLIPSIS
		words.max_lines_visible = 2
		words.add_theme_constant_override("line_spacing", -3)
		line.offset_right = -UiKit.TOUCH if i == 0 else -14.0
		b.queue_redraw()
		if i == 0:
			var number: Button = b.get_child(1)
			number.text = "less" if _open and rows.size() > 1 else "+%d" % (rows.size() - 1) if rows.size() > 1 else "more" if not _open else "less"


## The number of the others, at the end of the first line. It opens them, and closes them again.
func _count() -> Button:
	var b: Button = UiKit.button("", "", func() -> void:
		_open = not _open
		_folded = false
		_age = 0.0
		_lay())
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", UiKit.MARK)
	b.accessibility_name = "Everything that happened"
	b.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	b.offset_left = -UiKit.TOUCH
	b.offset_right = 0
	return b


func _row(s: GameSession, n: Dictionary) -> Button:
	var about: String = str(n.get("about", ""))
	var here: bool = s.hero(about) != null or CitadelState.rows().has(about)
	var tint: Color = {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}.get(n["tone"], UiKit.SOFT)
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(WIDE, ROW)
	b.disabled = not here
	b.accessibility_name = str(n["text"])
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: picked.emit(about))
	b.draw.connect(func() -> void:                 # a strip of ink with the colour of the news at its head
		var ink: float = ROW - 1.0 if b.get_meta("tall", false) else INK
		var r: Rect2 = Rect2(0, (b.size.y - ink) / 2.0, b.size.x, ink)
		PageGround.strip(b, r, 0.88 if ink > INK else 0.72)
		b.draw_colored_polygon(PageGround.left_edge(r, ink * PageGround.LEAN * 1.6, 3.0), tint))
	var when: Label = UiKit.label(str(n["at"]).right(5), 13, UiKit.SOFT, "mono")
	var line: HBoxContainer = UiKit.row([when, UiKit.fit(str(n["text"]), 15, UiKit.TEXT)], 8)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 14
	line.offset_right = -UiKit.TOUCH
	b.add_child(line)
	return b
