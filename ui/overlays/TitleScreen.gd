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
const STRANGERS: Array[Dictionary] = [
	{"visual": {"skin": 0, "hair": 0, "cloth": 1, "trim": 1, "body": "body_coat", "head": "head_spiky", "main": "main_sword", "off": "", "mark": ""}, "star": 3, "level": 1},
	{"visual": {"skin": 1, "hair": 3, "cloth": 3, "trim": 0, "body": "body_robe", "head": "head_long", "main": "main_staff", "off": "", "mark": ""}, "star": 2, "level": 1},
	{"visual": {"skin": 2, "hair": 1, "cloth": 2, "trim": 2, "body": "body_leather", "head": "head_undercut", "main": "main_axe", "off": "", "mark": ""}, "star": 1, "level": 1},
]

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
		var x: float = shade.size.x * 0.30
		var e: float = shade.size.x * 0.66
		var dark: Color = Color(UiKit.SLATE, 0.96)
		var none: Color = Color(UiKit.SLATE, 0.0)
		shade.draw_rect(Rect2(0, 0, x, shade.size.y), dark)
		shade.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(e, 0), Vector2(e, shade.size.y), Vector2(x, shade.size.y)]), PackedColorArray([dark, none, none, dark]))
		var low: float = shade.size.y * 0.74
		shade.draw_polygon(PackedVector2Array([Vector2(0, low), Vector2(shade.size.x, low), shade.size, Vector2(0, shade.size.y)]), PackedColorArray([none, none, Color(dark, 0.7), Color(dark, 0.7)])))
	add_child(shade)
	add_child(_company())
	move_child(shade, 1)
	var gear: Button = UiKit.sign_button("gear", "Settings", func() -> void: add_child(SettingsOverlay.new()))
	gear.anchor_left = 1.0
	gear.anchor_right = 1.0
	gear.offset_left = -56
	gear.offset_right = -8
	gear.offset_top = 8
	gear.offset_bottom = 56
	add_child(gear)
	var status: int = GameState.save_status()
	var c: VBoxContainer = UiKit.col([], 8)
	c.add_child(UiKit.row([UiKit.glyph("mark", 26, UiKit.CYAN), UiKit.label("%s client" % Tables.word("client"), 17, UiKit.CYAN, "strong")], 8))
	var small: bool = get_viewport_rect().size.y < 400.0
	var big: Label = UiKit.label(Tables.word("game_title"), 48 if small else 60, UiKit.TEXT, "title")
	big.add_theme_constant_override("line_spacing", 0)
	c.add_child(big)
	_start = UiKit.col([], 9)
	_form = UiKit.col([], 8)
	c.add_child(_start)
	c.add_child(_form)
	if status == IronmanSerializer.Status.OK:
		var go: Button = UiKit.button("Continue", "main", func() -> void:
			if GameState.load_account():
				started.emit(), "play")
		go.custom_minimum_size.y = 64
		go.add_theme_font_size_override("font_size", 24)
		_start.add_child(go)
		_start.add_child(UiKit.button("New account", "", _open_form, "plus"))
		_form.visible = false
		_form.add_child(UiKit.button("Back", "", func() -> void:
			_form.visible = false
			_start.visible = true, "back"))
	elif status == IronmanSerializer.Status.DAMAGED:
		_start.add_child(UiKit.para("The saved account is damaged and cannot be opened. Registering a new one replaces it.", 15, UiKit.RED))
	else:
		_start.add_child(UiKit.para("Every recruit is one of a kind, and nobody comes back twice.", 15))
	_seed = LineEdit.new()
	_seed.placeholder_text = "World seed: a word, a number, or nothing"
	_seed.custom_minimum_size.y = UiKit.TOUCH
	_seed.max_length = 40
	_form.add_child(_seed)
	_choices = UiKit.row([], 0)
	_form.add_child(_choices)
	_about = UiKit.para("", 15)
	_about.custom_minimum_size.y = 40
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	UiKit.slide_in(side, Vector2(-30, 0), 0.24)


## Three people in front of the settlement: the best of the saved account, or three strangers.
func _company() -> Control:
	var who: Array[Dictionary] = []
	for row: Dictionary in IronmanSerializer.read(GameState.slot)["data"].get("heroes", []):
		who.append({"visual": row.get("visual", {}), "star": int(row.get("star_rank", 1)), "level": int(row.get("level", 1))})
	who = who.filter(func(w: Dictionary) -> bool: return (w["visual"] as Dictionary).has("body"))
	who.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["star"] * 1000 + a["level"] > b["star"] * 1000 + b["level"])
	if who.size() < 3:
		who.assign(STRANGERS)
	var stage: Control = Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	var f: float = get_tree().root.content_scale_factor
	var room: Vector2 = get_viewport_rect().size
	for i: int in [1, 2, 0]:                       # the first one stands in front
		var k: float = maxf(1.0, floorf(room.y * [0.90, 0.80, 0.80][i] / 129.0 * f) + [1.0, 0.0, 0.0][i]) / f
		var p: Portrait = Portrait.make(who[i]["visual"], who[i]["star"], false, 4)
		p.custom_minimum_size = Portrait.WHOLE.size * k
		p.size = p.custom_minimum_size
		p.clip_contents = false
		p.position = Vector2(room.x * [0.76, 0.555, 0.94][i] - p.size.x / 2.0, room.y * 0.045 - p.size.y * 0.05 if i == 0 else room.y * 1.06 - p.size.y * HeroPlate.FEET).round()
		if i == 2:
			p.pivot_offset = p.size / 2.0
			p.scale.x = -1.0
		p.modulate = Color.WHITE if i == 0 else Color("8f9ab0")
		stage.add_child(p)
		UiKit.slide_in(p, Vector2(30.0 + 14.0 * i, 0), 0.24, 0.05 * (2 - i))
	return stage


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
