class_name TitleScreen extends Control
## The door to the client: the best three of the saved account look out at the Tower, the name of the game stands on the left
## and the choices on the right. A press anywhere else goes in as well. With no account, the form to register one stands
## where the choices do. The picture behind it is painted by tools/art/title.py, the people by TitleCast.

signal started

const BLURB: Dictionary = {
	"": "The seed decides, and you find out after Floor 1.",
	"Standard": "Normal odds. The fairy warns you when it matters.",
	"Hardcore": "Enemies 25% stronger. The Chieftain has a twist. Panic spreads faster.",
	"Unmeasurable": "As Hardcore, and stars almost never fall. One recruit in your first five has done this before.",
}
const LAYERS: Array[Array] = [["sky", 5.0], ["far", 11.0], ["near", 30.0]]          # and how far each moves with the pointer
const CAST_MOVES: float = 17.0
const MENU: float = 196.0                  # how wide the choices are, and the form
const FORM: float = 306.0
const SIDE: float = 30.0
const BAR: float = 34.0
const STRANGERS: Array[Dictionary] = [
	{"visual": {"skin": 0, "hair": 0, "cloth": 1, "trim": 1, "body": "body_coat", "head": "head_spiky", "main": "main_sword", "off": "", "mark": ""}, "star": 3, "level": 1},
	{"visual": {"skin": 1, "hair": 3, "cloth": 3, "trim": 0, "body": "body_robe", "head": "head_long", "main": "main_staff", "off": "", "mark": ""}, "star": 2, "level": 1},
	{"visual": {"skin": 2, "hair": 1, "cloth": 2, "trim": 2, "body": "body_leather", "head": "head_undercut", "main": "main_axe", "off": "", "mark": ""}, "star": 1, "level": 1},
]

var _seed: LineEdit
var _picked: String = ""                    # left to the world
var _choices: VBoxContainer
var _about: Label
var _sure: bool = false
var _new: Button
var _form: Control
var _menu: Control                         # what is there when there is an account, or null
var _signs: Control                        # news and settings beside the form
var _cast: TitleCast
var _moving: Array[Array] = []             # [control, how far]
var _look: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _account: Dictionary = {}              # what the save says, or empty


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	LiveContent.wake()
	var status: int = GameState.save_status()
	if status == IronmanSerializer.Status.OK:
		_account = IronmanSerializer.newest(GameState.slot)["data"]
	for l: Array in LAYERS:
		if l[0] == "near":
			_cast = TitleCast.new()
			_cast.people = _company()
			add_child(_cast)
			_moving.append([_cast, CAST_MOVES])
		_layer(l[0], l[1])
	add_child(_shade())
	var small: bool = get_viewport_rect().size.y < 400.0 or UiKit.large
	if not _account.is_empty():
		add_child(_anywhere())
	add_child(_name_of(small))
	_bar()
	if status not in [IronmanSerializer.Status.DAMAGED, IronmanSerializer.Status.NEWER]:
		_menu = _choices_of()
		add_child(_menu)
	_form = _register_form(status, small)
	add_child(_form)
	_signs = UiKit.row([UiKit.sign_button("log", "News", _open_news), UiKit.sign_button("gear", "Settings", _open_settings)], 0)
	_signs.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_signs.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_signs.offset_right = -SIDE + 12.0
	_signs.offset_top = 6
	add_child(_signs)
	_show_form(_menu == null)
	_show_choices()
	if GameState.parting != "":
		_open_server()


## The picture is wider than any screen it has to fill: it is cut at the sides, and on a very wide phone at the top.
func _layer(id: String, moves: float) -> void:
	var r: TextureRect = TextureRect.new()
	r.texture = load("res://assets/title/%s.webp" % id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.offset_left = -moves - 2.0
	r.offset_right = moves + 2.0
	r.offset_top = -moves * 0.4 - 2.0
	r.offset_bottom = moves * 0.4 + 2.0
	add_child(r)
	_moving.append([r, moves])


## Near things move more than far ones: a little by themselves, and a little with the pointer.
func _process(delta: float) -> void:
	if not UiKit.motion:
		return
	_t += delta
	var to: Vector2 = Vector2(sin(_t * 0.11) * 0.30, 0.0)
	if not OS.has_feature("mobile"):
		to += (get_local_mouse_position() / size - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_look = _look.lerp(to, 1.0 - exp(-delta * 2.4))
	for m: Array in _moving:
		(m[0] as Control).offset_transform_enabled = true
		(m[0] as Control).offset_transform_position = Vector2(-_look.x, -_look.y * 0.4) * float(m[1])


## Dark behind the words, and nowhere else.
func _shade() -> Control:
	var c: Control = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var none: Color = Color(UiKit.NIGHT, 0.0)
	var left: Texture2D = _fade(Color(UiKit.NIGHT, 0.62), none, true)          # kept here: a picture that is let go is not drawn
	var right: Texture2D = _fade(none, Color(UiKit.NIGHT, 0.30), true)
	var below: Texture2D = _fade(none, Color(UiKit.NIGHT.darkened(0.45), 0.88), false)
	var above: Texture2D = _fade(Color(UiKit.NIGHT, 0.45), none, false)
	c.draw.connect(func() -> void:
		var w: float = c.size.x
		var h: float = c.size.y
		c.draw_texture_rect(left, Rect2(0, 0, w * 0.44, h), false)
		c.draw_texture_rect(right, Rect2(w * 0.60, 0, w * 0.40, h), false)
		c.draw_texture_rect(below, Rect2(0, h - 96.0, w, 96.0), false)
		c.draw_texture_rect(above, Rect2(0, 0, w, 70.0), false))
	return c


static func _fade(from: Color, to: Color, across: bool) -> Texture2D:
	var g: Gradient = Gradient.new()
	g.colors = PackedColorArray([from, to])
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = g
	picture.width = 256 if across else 1
	picture.height = 1 if across else 256
	picture.fill_to = Vector2(1, 0) if across else Vector2(0, 1)
	return picture


## Whose client it is in the corner, and the name of the game in two lines with the one thing to know about it under a rule.
func _name_of(small: bool) -> Control:
	var all: Control = Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var whose: HBoxContainer = UiKit.row([UiKit.glyph("mark", 26, UiKit.IVORY), UiKit.label("%s client" % Tables.word("client"), 15, UiKit.IVORY, "title")], 10)
	whose.position = Vector2(SIDE, 18)
	all.add_child(whose)
	var words: VBoxContainer = UiKit.col([], -31 if not UiKit.large else -35)
	var big: int = 44 if small else 49
	for word: String in Tables.word("game_title").split(" "):
		words.add_child(UiKit.label(word, big, UiKit.IVORY, "title"))
	var under: Control = Control.new()
	under.custom_minimum_size = Vector2(0, 40)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.draw.connect(func() -> void:
		var y: float = 36.0
		under.draw_polyline_colors(PackedVector2Array([Vector2(1, y), Vector2(120, y), Vector2(214, y)]), PackedColorArray([UiKit.GILT, UiKit.GILT, Color(UiKit.GILT, 0.0)]), 1.0, true)
		under.draw_colored_polygon(PackedVector2Array([Vector2(-3, y), Vector2(1, y - 4), Vector2(5, y), Vector2(1, y + 4)]), UiKit.GILT))
	words.add_child(under)
	var block: VBoxContainer = UiKit.col([words, UiKit.label(_motto(), 17, Color(UiKit.IVORY, 0.82), "quote")], 4)
	block.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	block.anchor_right = 0.0
	block.offset_left = SIDE
	block.alignment = BoxContainer.ALIGNMENT_CENTER
	all.add_child(block)
	UiKit.slide_in(block, Vector2(-26, 0), 0.5, 0.1)
	UiKit.fade_in(whose, 0.5)
	return all


## The line under the name. In an account that has found something out it is another one on some days.
func _motto() -> String:
	var other: String = "" if _account.is_empty() else Company.crack(int(_account["root"]), int(_account["clock"]["hours"]) / 24 + 1, _account.get("company", {}), "title")
	return other if other != "" else "Nobody comes back twice."


## Everything that is not a choice is one large button with nothing on it.
func _anywhere() -> Button:
	var b: Button = UiKit.button("", "", _enter)
	b.accessibility_name = "Continue"
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for c: Callable in [UiKit._give, UiKit._spring]:          # and the whole screen does not shrink under the thumb
		for s: Signal in [b.button_down, b.button_up]:
			if s.is_connected(c.bind(b)):
				s.disconnect(c.bind(b))
	return b


func _choices_of() -> Control:
	var c: VBoxContainer = UiKit.col([], 9)
	if _account.is_empty():                 # somebody new has one thing to press. The seed and the odds are for later
		c.add_child(Pennant.button("Begin", "play", true, _register))
		c.add_child(Pennant.button("Choose a world", "world", false, _open_form))
	else:
		c.add_child(Pennant.button("Continue", "play", true, _enter))
	c.add_child(Pennant.button("Play on a server", "chain", false, _open_server))
	c.add_child(Pennant.button("News", "log", false, _open_news))
	if not _account.is_empty():
		c.add_child(Pennant.button("Account", "person", false, _open_account))
	c.add_child(Pennant.button("Settings", "gear", false, _open_settings))
	c.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	c.offset_left = -SIDE - MENU
	c.offset_right = -SIDE
	c.offset_top = 40                       # a little under the middle, where the Tower is broad and dark
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in c.get_child_count():
		UiKit.slide_in(c.get_child(i), Vector2(40, 0), 0.34, 0.15 + 0.06 * i)
	return c


## What is saved, and where. One line along the foot of the screen.
func _bar() -> void:
	var line: ColorRect = ColorRect.new()
	line.color = Color(UiKit.DUSK, 0.30)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_left = SIDE
	line.offset_right = -SIDE
	line.offset_top = -BAR
	line.offset_bottom = -BAR + 1.0
	add_child(line)
	var quiet: Color = UiKit.DUSK.lerp(UiKit.IVORY, 0.45)
	var here: HBoxContainer = UiKit.row([], 8)
	if _account.is_empty():
		here.add_child(UiKit.label("No account on this device", 13, quiet))
	else:
		here.add_child(UiKit.glyph("person", 15, quiet))
		here.add_child(UiKit.label(_whose(), 13, UiKit.IVORY))
		here.add_child(UiKit.pad(null, 6))
		here.add_child(UiKit.glyph("check", 15, quiet))
		here.add_child(UiKit.label("Saved on this device", 13, quiet))
		here.add_child(UiKit.spacer())
		here.add_child(UiKit.label("Press anywhere", 13, UiKit.IVORY))
	here.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	here.offset_left = SIDE
	here.offset_right = -SIDE
	here.offset_top = -BAR + 4.0
	here.offset_bottom = -6
	add_child(here)


func _whose() -> String:
	var people: int = (_account.get("heroes", []) as Array).size()
	return "Day %d, %s" % [int(_account["clock"]["hours"]) / 24 + 1, "one person" if people == 1 else "%d people" % people]


func _enter() -> void:
	if GameState.load_account():
		started.emit()


func _open_settings() -> void:
	add_child(SettingsOverlay.new())


## An account that lies somewhere else. The one on this device is not touched.
func _open_server() -> void:
	var page: ServerOverlay = ServerOverlay.make(GameState.parting)
	GameState.parting = ""
	page.ready_to_play.connect(func(link: ServerLink) -> void:
		GameState.go_online(link)
		started.emit())
	add_child(page)


func _open_news() -> void:
	var page: Sheet = Sheet.new()
	add_child(page)
	page.setup("What is new?", 0.64, 0.86, true, "log")
	var list: VBoxContainer = UiKit.col([], 14)
	for n: Dictionary in Tables.table("news")["items"]:
		list.add_child(UiKit.col([UiKit.label(n["kind"], 13, UiKit.MARK, "strong"), UiKit.para(n["title"], 20, UiKit.TEXT), UiKit.para(n["text"], 15)], 1))
	for id: String in Company.news():
		var beside: String = Company.margin(_account.get("company", {}), id)
		var item: VBoxContainer = UiKit.col([UiKit.label(Company.words("from"), 13, UiKit.MARK, "strong"), UiKit.para(Company.row(id)["title"], 20, UiKit.TEXT if beside == "" else UiKit.FAINT),
			UiKit.para(Company.claim(id), 15, UiKit.SOFT if beside == "" else UiKit.FAINT)], 1)
		if beside != "":
			item.add_child(TermsPage.by_hand(beside))
		list.add_child(item)
	page.body.add_child(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)))


## What is saved, where, and the way to start over.
func _open_account() -> void:
	var page: Sheet = Sheet.new()
	add_child(page)
	page.setup("Which account?", 0.56, 0.74, true, "person")
	var dead: int = (_account.get("memorial", {}).get("fallen", []) as Array).size()
	page.body.add_child(UiKit.para("%s, %d in the ground. Floor %d is open." % [_whose(), dead, mini(int(_account.get("floors_cleared", 0)) + 1, TowerGenerator.top_floor())], 17, UiKit.TEXT))
	page.body.add_child(UiKit.para("ID %08d, %s" % [absi(int(_account.get("root", 0))) % 100000000, "???" if bool(_account.get("rank_hidden", false)) and int(_account.get("floors_cleared", 0)) == 0 else str(_account.get("difficulty", ""))], 15))
	page.body.add_child(UiKit.para("This account is saved on this device and nowhere else. Deleting the game's files deletes it.", 15))
	page.body.add_child(UiKit.push())
	page.body.add_child(UiKit.button("New account", "", func() -> void:
		page.close()
		_open_form(), "plus"))


func _register_form(status: int, small: bool) -> Control:
	var c: VBoxContainer = UiKit.col([], 8)
	var back: Button = null
	if status == IronmanSerializer.Status.NEWER:
		c.add_child(UiKit.para(SaveCopy.said(status), 15, UiKit.GOLD))
	elif status != IronmanSerializer.Status.DAMAGED:
		back = UiKit.sign_button("back", "Back", func() -> void: _show_form(false))
	elif status == IronmanSerializer.Status.DAMAGED:
		c.add_child(UiKit.para(SaveCopy.said(status) + " Registering a new account replaces it.", 15, UiKit.RED))
	_seed = LineEdit.new()
	_seed.placeholder_text = "Seed: a word, or nothing"
	_seed.custom_minimum_size.y = UiKit.TOUCH
	_seed.max_length = 40
	_seed.add_theme_stylebox_override("normal", UiKit.box(Color(UiKit.NIGHT.darkened(0.4), 0.9), Color(UiKit.DUSK, 0.4), 1))
	_seed.add_theme_stylebox_override("focus", UiKit.box(UiKit.NIGHT.darkened(0.4), UiKit.GILT, 1))
	c.add_child(_seed if back == null else UiKit.row([back, UiKit.grow(_seed)], 4))
	_choices = UiKit.col([], 4)
	c.add_child(_choices)
	_about = UiKit.para("", 15)
	_about.custom_minimum_size.y = 40
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(_about)
	if status != IronmanSerializer.Status.NEWER:
		var told: Label = UiKit.para("", 15, UiKit.GOLD)
		told.visible = false
		c.add_child(UiKit.button("Open a copy of a save", "", func() -> void:
			CopyOfSave.open(func(words: String, ok: bool) -> void:
				if ok:
					_enter()
				told.text = words
				told.visible = not ok), "log"))
		c.add_child(told)
	_new = Pennant.button("Register", "", true, _register)
	_new.disabled = status == IronmanSerializer.Status.NEWER         # it would be written over
	_new.custom_minimum_size.y = UiKit.TOUCH if small else 56.0
	if status == IronmanSerializer.Status.MISSING:        # only where nothing can be lost by it
		c.add_child(UiKit.button("Start on day 12, with eight people", "", func() -> void:
			GameState.start_late(SeedManager.fresh_seed() if _seed.text.strip_edges() == "" else SeedManager.seed_from_text(_seed.text))
			started.emit(), "person"))
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var page: PanelContainer = PanelContainer.new()
	page.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NIGHT, 0.88), Color(UiKit.DUSK, 0.35), 1, 14.0))
	page.add_child(UiKit.col([UiKit.scroll(c), _new], 8))       # the button never scrolls out of sight
	page.anchor_left = 1.0
	page.anchor_right = 1.0
	page.anchor_bottom = 1.0
	page.offset_left = -SIDE - FORM
	page.offset_right = -SIDE
	page.offset_top = 56
	page.offset_bottom = -BAR - 10.0
	return page


## The best three of the saved account, or three strangers.
func _company() -> Array[Dictionary]:
	var who: Array[Dictionary] = []
	for row: Dictionary in _account.get("heroes", []):
		who.append({"visual": row.get("visual", {}), "star": int(row.get("star_rank", 1)), "level": int(row.get("level", 1))})
	who = who.filter(func(w: Dictionary) -> bool: return (w["visual"] as Dictionary).has("body"))
	who.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["star"] * 1000 + a["level"] > b["star"] * 1000 + b["level"])
	if who.size() < 3:
		who.assign(STRANGERS)
	return who


func _open_form() -> void:
	_show_form(true)
	UiKit.slide_in(_form, Vector2(0, 14), 0.18)


## The form or the choices, never both.
func _show_form(on: bool) -> void:
	_form.visible = on
	_signs.visible = on
	_cast.make_room(on)
	if _menu != null:
		_menu.visible = not on


func _show_choices() -> void:
	UiKit.clear(_choices)
	var own: HBoxContainer = UiKit.row([], 0)
	for d: String in [""] + MoebiusSummoner.DIFFICULTIES:
		var text: String = "Let the world decide" if d == "" else Tables.word("unmeasurable_label") if d == "Unmeasurable" else d
		(_choices if d == "" else own).add_child(UiKit.grow(UiKit.tab(text, d == _picked, func() -> void:
			_picked = d
			_show_choices())))
	_choices.add_child(own)
	_about.text = BLURB[_picked] + (" The first world on a device is an ordinary one." if _picked == "" and not GameState.has_save() else "")


func _register() -> void:
	if _new.disabled:
		return
	if GameState.has_save() and not _sure:
		_sure = true
		_new.text = "This erases the saved account. Press again"
		_new.add_theme_font_size_override("font_size", 15)
		return
	var typed: String = _seed.text.strip_edges()
	var root: int = SeedManager.fresh_seed() if typed == "" else SeedManager.seed_from_text(typed)
	if typed == "" and _picked == "" and not GameState.has_save():
		root = WorldRank.gentle_seed()
	GameState.new_account(root, _picked)
	started.emit()
