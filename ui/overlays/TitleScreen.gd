class_name TitleScreen extends Control
## First screen: carry on, or register a new account with a seed and a difficulty. The settlement is
## behind it, so only the left side is dark, and the dark runs out.

signal started

const BLURB: Dictionary = {
	"Standard": "Normal odds. The fairy warns you when it matters.",
	"Hardcore": "Enemies 25% stronger. The Chieftain has a twist. Panic spreads faster.",
	"Unmeasurable": "As Hardcore, and stars almost never fall. One recruit in your first five has done this before.",
}
const SHARE: float = 0.50

var _seed: LineEdit
var _picked: String = "Standard"
var _choices: HBoxContainer
var _about: Label
var _sure: bool = false
var _new: Button
var _form: VBoxContainer
var _start: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var shade: Control = Control.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(func() -> void:
		var x: float = shade.size.x * 0.36
		var e: float = shade.size.x * 0.74
		var dark: Color = Color(UiKit.SLATE, 0.96)
		var none: Color = Color(UiKit.SLATE, 0.0)
		shade.draw_rect(Rect2(0, 0, x, shade.size.y), dark)
		shade.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(e, 0), Vector2(e, shade.size.y), Vector2(x, shade.size.y)]), PackedColorArray([dark, none, none, dark])))
	add_child(shade)
	var status: int = GameState.save_status()
	var c: VBoxContainer = UiKit.col([], 5 if get_viewport_rect().size.y < 430.0 else 9)
	c.add_child(UiKit.row([UiKit.glyph("mark", 26, UiKit.CYAN), UiKit.label("%s client" % Tables.word("client"), 17, UiKit.CYAN, "strong")], 8))
	var small: bool = get_viewport_rect().size.y < 400.0
	var big: Label = UiKit.label(Tables.word("game_title"), 48 if small else 60, UiKit.TEXT, "title")
	big.add_theme_constant_override("line_spacing", 0)
	c.add_child(big)
	_start = UiKit.col([], 9)
	_form = UiKit.col([], 7)
	c.add_child(_start)
	c.add_child(_form)
	if status == IronmanSerializer.Status.OK:
		var go: Button = UiKit.button("Continue", "main", func() -> void:
			if GameState.load_account():
				started.emit(), "play")
		go.custom_minimum_size.y = 64
		go.add_theme_font_size_override("font_size", 22)
		_start.add_child(go)
		_start.add_child(UiKit.button("New account", "", _open_form, "plus"))
		_form.visible = false
		_form.add_child(UiKit.button("Back", "", func() -> void:
			_form.visible = false
			_start.visible = true, "back"))
	elif status == IronmanSerializer.Status.DAMAGED:
		_start.add_child(UiKit.para("The saved account is damaged and cannot be opened. Registering a new one replaces it.", 15, UiKit.RED))
	else:
		_start.add_child(UiKit.para("Every recruit is one of a kind, and nobody comes back twice.", 16))
	_seed = LineEdit.new()
	_seed.placeholder_text = "World seed: a word, a number, or nothing"
	_seed.custom_minimum_size.y = UiKit.TOUCH
	_seed.max_length = 40
	_form.add_child(_seed)
	_choices = UiKit.row([], 0)
	_form.add_child(_choices)
	_about = UiKit.para("", 14)
	_about.custom_minimum_size.y = 38
	_form.add_child(_about)
	_new = UiKit.button("Register", "main", _register)
	_new.custom_minimum_size.y = UiKit.TOUCH if small else 58.0
	_new.add_theme_font_size_override("font_size", 20)
	_form.add_child(_new)
	var side: MarginContainer = UiKit.pad(null, 32, 8)
	side.anchor_right = SHARE
	side.anchor_bottom = 1.0
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var s: ScrollContainer = UiKit.scroll(c)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(s)
	add_child(side)
	_show_choices()
	UiKit.slide_in(side, Vector2(-30, 0), 0.4, 0.1)


func _open_form() -> void:
	_start.visible = false
	_form.visible = true
	UiKit.slide_in(_form, Vector2(0, 14), 0.18)


func _show_choices() -> void:
	UiKit.clear(_choices)
	for d: String in MoebiusSummoner.DIFFICULTIES:
		var text: String = Tables.word("unmeasurable_label") if d == "Unmeasurable" else d
		_choices.add_child(UiKit.grow(UiKit.tab(text, d == _picked, func() -> void:
			_picked = d
			_show_choices())))
	_about.text = BLURB[_picked]


func _register() -> void:
	if GameState.has_save() and not _sure:
		_sure = true
		_new.text = "This erases the saved account. Press again"
		return
	var typed: String = _seed.text.strip_edges()
	GameState.new_account(SeedManager.fresh_seed() if typed == "" else SeedManager.seed_from_text(typed), _picked)
	started.emit()
