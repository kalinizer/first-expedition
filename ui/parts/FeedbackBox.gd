class_name FeedbackBox extends VBoxContainer
## A few words from whoever is playing, with the seed, the floor and the orders of the last fight under them. It is
## saved as a file on this device and can be copied. The game sends nothing anywhere.

var _words: TextEdit
var _told: Label
var path: String = ""              # of the last report written


static func sheet() -> Sheet:
	var p: Sheet = Sheet.new()
	p.setup("What should we know?", 0.74, 0.92, true, "log")
	p.body.add_child(FeedbackBox.new())
	return p


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_words = TextEdit.new()
	_words.placeholder_text = "What happened, or what did you think?"
	_words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_words.custom_minimum_size.y = 84
	_words.add_theme_stylebox_override("normal", UiKit.box(UiKit.SLATE, UiKit.LINE))
	_words.add_theme_stylebox_override("focus", UiKit.box(UiKit.SLATE, UiKit.MARK))
	_words.add_theme_font_override("font", UiKit.font("body"))
	_words.add_theme_font_size_override("font_size", 15)
	_words.add_theme_color_override("font_color", UiKit.TEXT)
	_words.add_theme_color_override("font_placeholder_color", UiKit.FAINT)
	add_child(_words)
	add_child(UiKit.row([UiKit.grow(UiKit.button("Save report", "", _save, "check")), UiKit.grow(UiKit.button("Copy text", "", _copy, "log"))], 8))
	_told = UiKit.para("With the build, seed, floor and your orders in the last fight. Nothing is sent.", 13)
	add_child(_told)


func text() -> String:
	return Report.feedback(GameState.session, _words.text)


func _save() -> void:
	path = Report.save_feedback(GameState.session, _words.text)
	if path == "":
		_told.text = "The file could not be written. Is the disk full?"
		return
	_told.text = "Saved on this device as %s. Nothing was sent." % path.get_file()


func _copy() -> void:
	DisplayServer.clipboard_set(text())
	_told.text = "Copied. Paste it wherever you want it to go."
