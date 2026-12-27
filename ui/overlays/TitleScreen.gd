class_name TitleScreen extends Control
## First screen: carry on, or register a new account with a seed and a difficulty.

signal started

const BLURB: Dictionary = {
	"Standard": "Normal odds. The fairy warns you when it matters.",
	"Hardcore": "Enemies 25% stronger. The Chieftain has a twist. Panic spreads faster.",
	"Unmeasurable": "As Hardcore, and stars almost never fall. One recruit in your first five has done this before.",
}

var _seed: LineEdit
var _picked: String = "Standard"
var _choices: HBoxContainer
var _about: Label
var _sure: bool = false
var _new: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(UiKit.SLATE, 0.94)
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.52
	add_child(shade)
	var edge: ColorRect = ColorRect.new()
	edge.color = UiKit.LINE
	edge.anchor_left = 0.52
	edge.anchor_right = 0.52
	edge.anchor_bottom = 1.0
	edge.offset_right = 1
	add_child(edge)
	var status: int = GameState.save_status()
	var c: VBoxContainer = UiKit.col([], 9)
	c.add_child(UiKit.label("%s client" % Tables.word("client"), 15, UiKit.CYAN))
	c.add_child(UiKit.label(Tables.word("game_title"), 46, UiKit.TEXT, "title"))
	if status != IronmanSerializer.Status.OK:
		c.add_child(UiKit.para("Prototype 0.1. Every recruit is one of a kind, and nobody comes back twice.", 15))
	if status == IronmanSerializer.Status.OK:
		c.add_child(UiKit.button("Continue", "main", func() -> void:
			if GameState.load_account():
				started.emit()))
	elif status == IronmanSerializer.Status.DAMAGED:
		c.add_child(UiKit.para("The saved account is damaged and cannot be opened. Registering a new one replaces it.", 14, UiKit.RED))
	c.add_child(UiKit.label("New account", 17, UiKit.TEXT, "strong"))
	_seed = LineEdit.new()
	_seed.placeholder_text = "Seed: a word, a number, or nothing"
	_seed.custom_minimum_size.y = UiKit.TOUCH
	_seed.max_length = 40
	c.add_child(_seed)
	_choices = UiKit.row([], 6)
	c.add_child(_choices)
	_about = UiKit.para("", 14)
	_about.custom_minimum_size.y = 40
	c.add_child(_about)
	_new = UiKit.button("Register", "" if status == IronmanSerializer.Status.OK else "main", _register)
	c.add_child(_new)
	var pad: MarginContainer = MarginContainer.new()
	pad.anchor_right = 0.52
	pad.anchor_bottom = 1.0
	for side: String in ["margin_left", "margin_right"]:
		pad.add_theme_constant_override(side, 28)
	for side: String in ["margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, 14)
	var s: ScrollContainer = UiKit.scroll(c)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_child(s)
	add_child(pad)
	_show_choices()


func _show_choices() -> void:
	UiKit.clear(_choices)
	for d: String in MoebiusSummoner.DIFFICULTIES:
		var text: String = Tables.word("unmeasurable_label") if d == "Unmeasurable" else d
		_choices.add_child(UiKit.grow(UiKit.button(text, "gold" if d == _picked else "", func() -> void:
			_picked = d
			_show_choices())))
	_about.text = BLURB[_picked]


func _register() -> void:
	if GameState.has_save() and not _sure:
		_sure = true
		_new.text = "This erases the saved account. Press again to go on"
		return
	var typed: String = _seed.text.strip_edges()
	GameState.new_account(SeedManager.fresh_seed() if typed == "" else SeedManager.seed_from_text(typed), _picked)
	started.emit()
