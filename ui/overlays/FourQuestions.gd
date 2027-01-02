class_name FourQuestions extends Sheet
## Four questions after twenty minutes, once on a device. What is written stays here, with the build and the seed under it, until
## whoever wrote it sends it themselves. The game sends nothing.

const AFTER: float = 20.0 * 60.0
const FILE: String = "user://answers.cfg"
const ASKS: Array[String] = ["What did you think you were meant to do?", "Who do you remember, and what of them?",
	"Where were you lost, or bored?", "Would you open it again tomorrow? Why, or why not?"]

static var file: String = FILE          # tests write somewhere else

var _lines: Array[TextEdit] = []
var _told: Label


static func due(seconds: float) -> bool:
	return seconds >= AFTER and not FileAccess.file_exists(file)


static func kept() -> Array:
	var c: ConfigFile = ConfigFile.new()
	return c.get_value("answers", "said", []) if c.load(file) == OK else []


func _ready() -> void:
	setup("May we ask you four things?", 0.86, 0.96, true, "log")
	var list: VBoxContainer = UiKit.col([UiKit.para("Twenty minutes are over. A word for each is enough.", 15, UiKit.SOFT)], 6)
	var had: Array = kept()
	for i: int in ASKS.size():
		var t: TextEdit = TextEdit.new()
		t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		t.custom_minimum_size.y = 58
		t.text = str(had[i]) if i < had.size() else ""
		t.accessibility_name = ASKS[i]
		t.add_theme_stylebox_override("normal", UiKit.box(UiKit.SLATE, UiKit.LINE))
		t.add_theme_stylebox_override("focus", UiKit.box(UiKit.SLATE, UiKit.MARK))
		t.add_theme_font_override("font", UiKit.font("body"))
		t.add_theme_font_size_override("font_size", 15)
		t.add_theme_color_override("font_color", UiKit.TEXT)
		_lines.append(t)
		list.add_child(UiKit.label(ASKS[i], 16, UiKit.TEXT, "strong"))
		list.add_child(t)
	var all: ScrollContainer = UiKit.scroll(list)
	all.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(all)
	_told = UiKit.para("It stays on this device until you send it yourself.", 13)
	body.add_child(_told)
	body.add_child(UiKit.row([UiKit.grow(UiKit.button("Copy, to send it", "", _copy, "log")), UiKit.grow(UiKit.button("Keep and go on", "main", func() -> void:
		keep()
		close()))], 8))
	closed.connect(keep)                    # shut without a word counts as an answer: nobody is asked twice


func answers() -> Array:
	return _lines.map(func(t: TextEdit) -> String: return t.text.strip_edges())


func keep() -> bool:
	var c: ConfigFile = ConfigFile.new()
	c.set_value("answers", "said", answers())
	c.set_value("answers", "build", Report.build())
	return c.save(file) == OK


func text() -> String:
	var out: PackedStringArray = []
	var said: Array = answers()
	for i: int in ASKS.size():
		out.append("%s\n%s" % [ASKS[i], said[i] if said[i] != "" else "-"])
	return Report.feedback(GameState.session, "\n\n".join(out))


func _copy() -> void:
	keep()
	DisplayServer.clipboard_set(text())
	_told.text = "Copied. Paste it to whoever gave you the game."
