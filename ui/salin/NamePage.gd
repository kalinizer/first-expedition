class_name NamePage extends Sheet
## After a fight: up to three things they did, one of which can have a word. Everything that is needed while typing lies in the upper
## half, because the keyboard covers the rest. Closing it, either way, leads home.

var _at: int = -1                        # the moment that is being named
var _all: Array[Dictionary] = []
var _content: VBoxContainer
var _typed: LineEdit
var _said: Label


func _ready() -> void:
	_all = SalinMoments.offers(GameState.session)
	setup(_t("title"), 1.0, 1.0, false)
	_content = UiKit.col([], 10)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_content)
	_at = 0 if _all.size() == 1 else -1
	_show()


static func _t(key: String) -> String:
	return SalinMoments.table()["page"][key]


func _show() -> void:
	UiKit.clear(_content)
	if _at < 0:
		_pick()
	else:
		_name()


func _pick() -> void:
	_content.add_child(UiKit.para(_t("pick"), 15, UiKit.SOFT))
	var cards: HBoxContainer = UiKit.row([], 10)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i: int in _all.size():
		var b: Button = UiKit.button("", "on", func() -> void:
			_at = i
			_show())
		var said: Label = UiKit.para(str(_all[i]["line"]), 17, UiKit.TEXT)
		said.size_flags_vertical = Control.SIZE_EXPAND_FILL
		said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var inside: MarginContainer = UiKit.pad(UiKit.col([said, UiKit.label(DebriefOverlay.clock(float(_all[i]["at"])), 13, UiKit.FAINT, "mono")], 4), 12, 8, 12, 8)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inside)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cards.add_child(UiKit.grow(b))
	_content.add_child(cards)
	_content.add_child(UiKit.row([UiKit.spacer(), UiKit.button(_t("leave"), "", close)], 8))


func _name() -> void:
	_content.add_child(UiKit.para(str(_all[_at]["line"]), 17, UiKit.TEXT))
	_typed = LineEdit.new()
	_typed.placeholder_text = _t("hint")
	_typed.max_length = int(SalinMoments.rules()["most"]) + 1
	_typed.custom_minimum_size.y = UiKit.TOUCH
	_typed.text_submitted.connect(func(_x: String) -> void: _keep())
	_content.add_child(UiKit.row([UiKit.grow(_typed), UiKit.button(_t("name"), "main", _keep), UiKit.button(_t("leave"), "", close)], 8))
	var ready_words: HBoxContainer = UiKit.row([], 8)
	for w: String in _all[_at]["words"]:
		ready_words.add_child(UiKit.grow(UiKit.button(w, "on", func() -> void:
			_typed.text = w
			_said.text = "")))
	_said = UiKit.para("", 15, UiKit.RED)
	_content.add_child(_said)
	_content.add_child(ready_words)
	if _all.size() > 1:
		_content.add_child(UiKit.row([UiKit.button("Back", "", func() -> void:
			_at = -1
			_show())], 8))


func _keep() -> void:
	var r: Dictionary = GameState.name_moment(_at, _typed.text)
	if r["ok"]:
		close()
	else:
		_said.text = r["reason"]
