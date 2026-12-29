class_name TitleScreen extends Control
## The door to the client. The settlement and the people of the saved account fill the whole screen, one press anywhere
## goes in, and news, the account and the settings stand in the corner. With no account, the form to register one is open.

signal started

const BLURB: Dictionary = {
	"Standard": "Normal odds. The fairy warns you when it matters.",
	"Hardcore": "Enemies 25% stronger. The Chieftain has a twist. Panic spreads faster.",
	"Unmeasurable": "As Hardcore, and stars almost never fall. One recruit in your first five has done this before.",
}
const SHARE: float = 0.48
const BAND: float = 84.0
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
var _form: Control
var _band: Control
var _account: Dictionary = {}              # what the save says, or empty


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var status: int = GameState.save_status()
	if status == IronmanSerializer.Status.OK:
		_account = IronmanSerializer.newest(GameState.slot)["data"]
	add_child(_company())
	add_child(_shade())
	var small: bool = get_viewport_rect().size.y < 400.0 or UiKit.large
	var name_of: VBoxContainer = UiKit.col([UiKit.row([UiKit.glyph("mark", 22, UiKit.MARK), UiKit.label("%s client" % Tables.word("client"), 15, UiKit.MARK, "strong")], 8),
		UiKit.label(Tables.word("game_title"), 40 if small or _account.is_empty() else 48, UiKit.TEXT, "title")], -2)
	name_of.position = Vector2(32, 12 if _account.is_empty() else 24)
	name_of.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_of)
	if not _account.is_empty():
		_band = _enter_band()
		add_child(_band)
	_corner()
	_form = _register_form(status, small)
	add_child(_form)
	_form.visible = _account.is_empty()
	_show_choices()
	UiKit.slide_in(name_of, Vector2(-30, 0), 0.24)


## Dark behind the words, and nowhere else.
func _shade() -> Control:
	var c: Control = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var dark: Color = Color(UiKit.SLATE, 0.94)
		var none: Color = Color(UiKit.SLATE, 0.0)
		var w: float = c.size.x
		var h: float = c.size.y
		var side: float = w * (0.34 if not _form.visible else 0.44)
		c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(side, 0), Vector2(side, h), Vector2(0, h)]), PackedColorArray([dark, Color(dark, 0.62), Color(dark, 0.62), dark]))
		c.draw_polygon(PackedVector2Array([Vector2(side, 0), Vector2(side + w * 0.2, 0), Vector2(side + w * 0.2, h), Vector2(side, h)]), PackedColorArray([Color(dark, 0.62), none, none, Color(dark, 0.62)]))
		c.draw_polygon(PackedVector2Array([Vector2(w - 110, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - 110, h)]), PackedColorArray([none, Color(dark, 0.8), Color(dark, 0.8), none])))
	return c


## The whole screen is the button. The band says so, and whose save it opens.
func _enter_band() -> Control:
	var all: Control = Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: Button = UiKit.button("", "", _enter)
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var strip: Control = Control.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_top = -BAND
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.draw.connect(func() -> void:
		var w: float = strip.size.x
		var none: Color = Color(UiKit.SLATE, 0.0)
		strip.draw_polygon(PackedVector2Array([Vector2(0, -40), Vector2(w, -40), Vector2(w, 0), Vector2.ZERO]), PackedColorArray([none, none, Color(UiKit.SLATE, 0.9), Color(UiKit.SLATE, 0.9)]))
		strip.draw_rect(Rect2(Vector2.ZERO, strip.size), Color(UiKit.SLATE, 0.9))
		strip.draw_style_box(Slab.of(UiKit.EMBER), Rect2(w * 0.5 - 150, 2, 300, 50)))
	b.add_child(strip)
	var go: Label = UiKit.label("Continue", 24, UiKit.SLATE, "title")
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	go.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	go.offset_top = 2
	go.offset_bottom = 52
	strip.add_child(go)
	var foot: HBoxContainer = UiKit.row([UiKit.label(_whose(), 13, UiKit.SOFT), UiKit.spacer(), UiKit.label("Press anywhere", 13, UiKit.TEXT, "strong"), UiKit.spacer(), UiKit.label("Saved on this device", 13, UiKit.SOFT)], 8)
	for k: int in [0, 4]:                    # as wide as each other, so the middle one is in the middle
		UiKit.grow(foot.get_child(k))
		foot.get_child(k).size_flags_stretch_ratio = 3.0
	(foot.get_child(4) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 16
	foot.offset_right = -16
	foot.offset_top = -26
	foot.offset_bottom = -6
	strip.add_child(foot)
	all.add_child(b)
	return all


func _whose() -> String:
	var people: int = (_account.get("heroes", []) as Array).size()
	return "Day %d, %s" % [int(_account["clock"]["hours"]) / 24 + 1, "one person" if people == 1 else "%d people" % people]


func _enter() -> void:
	if GameState.load_account():
		started.emit()


## News, the account and the settings, one under the other.
func _corner() -> void:
	var c: VBoxContainer = UiKit.col([], 4)
	c.add_child(UiKit.tile("log", "News", "", _open_news, 64, true))
	if not _account.is_empty():
		c.add_child(UiKit.tile("person", "Account", "", _open_account, 64, true))
	c.add_child(UiKit.tile("gear", "Settings", "", func() -> void: add_child(SettingsOverlay.new()), 64, true))
	c.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.offset_right = -12
	c.offset_top = 12
	add_child(c)


func _open_news() -> void:
	var page: Sheet = Sheet.new()
	add_child(page)
	page.setup("News", 0.64, 0.86, true, "log")
	var list: VBoxContainer = UiKit.col([], 14)
	for n: Dictionary in Tables.table("news")["items"]:
		list.add_child(UiKit.col([UiKit.label(n["kind"], 13, UiKit.MARK, "strong"), UiKit.para(n["title"], 20, UiKit.TEXT), UiKit.para(n["text"], 15)], 1))
	page.body.add_child(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)))


## What is saved, where, and the way to start over.
func _open_account() -> void:
	var page: Sheet = Sheet.new()
	add_child(page)
	page.setup("Account", 0.56, 0.74, true, "person")
	var dead: int = (_account.get("memorial", {}).get("fallen", []) as Array).size()
	page.body.add_child(UiKit.para("%s, %d in the ground. Floor %d is open." % [_whose(), dead, mini(int(_account.get("floors_cleared", 0)) + 1, TowerGenerator.top_floor())], 17, UiKit.TEXT))
	page.body.add_child(UiKit.para("ID %08d, %s" % [absi(int(_account.get("root", 0))) % 100000000, str(_account.get("difficulty", ""))], 15))
	page.body.add_child(UiKit.para("This account is saved on this device and nowhere else. Deleting the game's files deletes it.", 15))
	page.body.add_child(UiKit.push())
	page.body.add_child(UiKit.button("New account", "", func() -> void:
		page.close()
		_open_form(), "plus"))


func _register_form(status: int, small: bool) -> Control:
	var c: VBoxContainer = UiKit.col([], 8)
	if status == IronmanSerializer.Status.OK:
		c.add_child(UiKit.button("Back", "", func() -> void: _show_form(false), "back"))
	elif status == IronmanSerializer.Status.DAMAGED:
		c.add_child(UiKit.para("The saved account is damaged and cannot be opened. Registering a new one replaces it.", 15, UiKit.RED))
	else:
		c.add_child(UiKit.para("Every recruit is one of a kind, and nobody comes back twice.", 15))
	_seed = LineEdit.new()
	_seed.placeholder_text = "World seed: a word, a number, or nothing"
	_seed.custom_minimum_size.y = UiKit.TOUCH
	_seed.max_length = 40
	c.add_child(_seed)
	_choices = UiKit.row([], 0)
	c.add_child(_choices)
	_about = UiKit.para("", 15)
	_about.custom_minimum_size.y = 40
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(_about)
	_new = UiKit.button("Register", "main", _register)
	_new.custom_minimum_size.y = UiKit.TOUCH if small else 58.0
	_new.add_theme_font_size_override("font_size", 20)
	c.add_child(_new)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side: MarginContainer = UiKit.pad(null, 32, 8)
	side.anchor_right = SHARE
	side.anchor_bottom = 1.0
	side.offset_top = 84
	side.add_child(UiKit.scroll(c))
	return side


## Three people in front of the settlement: the best of the saved account, or three strangers.
func _company() -> Control:
	var who: Array[Dictionary] = []
	for row: Dictionary in _account.get("heroes", []):
		who.append({"visual": row.get("visual", {}), "star": int(row.get("star_rank", 1)), "level": int(row.get("level", 1))})
	who = who.filter(func(w: Dictionary) -> bool: return (w["visual"] as Dictionary).has("body"))
	who.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["star"] * 1000 + a["level"] > b["star"] * 1000 + b["level"])
	if who.size() < 3:
		who.assign(STRANGERS)
	var stage: Control = Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	var room: Vector2 = get_viewport_rect().size
	for i: int in [1, 2, 0]:                       # the first one stands in front
		var tall: float = room.y * [0.62, 0.50, 0.50][i]
		var p: Portrait = Portrait.make(who[i]["visual"], who[i]["star"], false, 4, true)
		p.cut_out = true
		p.custom_minimum_size = Vector2(tall, tall)
		p.size = p.custom_minimum_size
		p.clip_contents = false
		p.position = Vector2(room.x * [0.60, 0.45, 0.75][i] - p.size.x / 2.0, room.y - tall - (0.0 if _account.is_empty() else 36.0)).round()
		if i == 2:
			p.pivot_offset = p.size / 2.0
			p.scale.x = -1.0
		p.modulate = Color.WHITE if i == 0 else Color("6e6266")
		stage.add_child(p)
		UiKit.slide_in(p, Vector2(30.0 + 14.0 * i, 0), 0.24, 0.05 * (2 - i))
	return stage


func _open_form() -> void:
	_show_form(true)
	UiKit.slide_in(_form, Vector2(0, 14), 0.18)


## The form or the way in, never both.
func _show_form(on: bool) -> void:
	_form.visible = on
	if _band != null:
		_band.visible = not on
	get_child(1).queue_redraw()                # the dark reaches further behind a form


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
