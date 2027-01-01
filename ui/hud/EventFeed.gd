class_name EventFeed extends VBoxContainer
## The last few things that happened at home, newest first. Touch one and the camera goes to whoever it is about.
## They leave after a while by themselves; the Archive keeps the whole log.

signal picked(about: String)

const WIDE: float = 196.0
const ROW: float = 48.0                 # two lines, all a phone has room for
const TALL: float = 62.0                # three, where the screen is high enough
const STAY: int = 14                    # in-world hours

var most: int = 3
var tall: bool = false                  # room for a third line
var _shown: Array = []


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	custom_minimum_size.x = WIDE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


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


func row_height() -> float:
	return TALL if tall else ROW


func refresh(s: GameSession) -> void:
	var now: Array[Dictionary] = recent(s, most)
	if now == _shown:
		return
	var fresh: bool = not now.is_empty() and (_shown.is_empty() or now[0] != _shown[0])
	_shown = now.duplicate()
	UiKit.clear(self)
	for n: Dictionary in now:
		add_child(_row(s, n))
	if fresh and is_visible_in_tree():
		UiKit.slide_in(get_child(-now.size()), Vector2(-14, 0), 0.16)


func _row(s: GameSession, n: Dictionary) -> Button:
	var about: String = str(n.get("about", ""))
	var here: bool = s.hero(about) != null or CitadelState.rows().has(about)
	var tint: Color = {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}.get(n["tone"], UiKit.SOFT)
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(WIDE, row_height())
	b.disabled = not here
	b.accessibility_name = str(n["text"])
	var ground: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.80), tint, 0, 0.0, 0)
	ground.border_width_left = 3
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, ground)
	b.pressed.connect(func() -> void: picked.emit(about))
	var words: Label = UiKit.para(str(n["at"]).right(5) + "  " + str(n["text"]), 13, UiKit.TEXT)
	words.max_lines_visible = 3 if tall else 2
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 10
	words.offset_right = -24.0 if here else -6.0
	b.add_child(words)
	if here:
		var go: TextureRect = UiKit.glyph("next", 12, UiKit.FAINT)
		go.anchor_left = 1.0
		go.anchor_right = 1.0
		go.anchor_top = 0.5
		go.anchor_bottom = 0.5
		go.offset_left = -18
		go.offset_right = -6
		go.offset_top = -6
		go.offset_bottom = 6
		b.add_child(go)
	return b
