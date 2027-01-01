class_name Wardrobe extends Sheet
## Where somebody is dressed: hair, face, outfit, dyes, and what they carry it with, on the person themselves. Looks only. Nothing here costs
## anything or changes a number, and nothing is kept until Keep is pressed. Outfits belong to the base: one put in the closet is still there when
## whoever wore it is not. A face belongs to its person, so an outfit never brings one along.

const PAGES: Array[String] = ["Sets", "Hair", "Face", "Outfit", "Dyes", "Extras"]
const WORDS: Dictionary = {"fringe": "Fringe", "swept": "Swept back", "wolf": "Wolf", "tied": "Tied", "long": "Long", "bob": "Bob", "parted": "Parted", "coat": "Long collar coat", "vest": "Quilted vest", "vigil": "Vigil", "ember": "Ember", "reed": "Reed", "half": "Over one shoulder"}
const MOODS: Dictionary = {"Calm": {}, "Smile": {"smile": 0.9}, "Stern": {"brow_down": 0.9, "grim": 0.35}, "Sad": {"sad": 0.8}, "Shout": {"angry": 0.9}}
const VIEW_OF: Dictionary = {"Sets": "whole", "Hair": "bust", "Face": "face", "Outfit": "whole", "Dyes": "whole", "Extras": "whole"}
const STEPS: int = 40

var hero_id: String = ""
var look: PackedByteArray = []
var room: StarRoom
var _was: PackedByteArray = []
var _had: bool = false                     # whether anything had been chosen for them before
var _back: Array[PackedByteArray] = []
var _page: String = "Sets"
var _tabs: HBoxContainer
var _list: ScrollContainer
var _said: Label
var _undo: Button
var _moods: HBoxContainer
var _mood: String = "Calm"
var _fingers: Dictionary = {}


static func make(id: String) -> Wardrobe:
	var w: Wardrobe = Wardrobe.new()
	w.hero_id = id
	return w


func _hero() -> HeroData:
	return GameState.session.hero(hero_id) if GameState.session != null else null


func _ready() -> void:
	setup("Wardrobe", 1.0, 1.0, true, "person")
	var h: HeroData = _hero()
	if h == null or not StarFigure.here():
		body.add_child(UiKit.para("There is nobody here to dress."))
		return
	_had = h.visual.has("wardrobe")
	look = StarLook.of(h.visual)
	_was = look.duplicate()
	panel.add_theme_stylebox_override("panel", _clear())
	var hold: TextureRect = TextureRect.new()          # a container would draw it in units of the interface, which is half as fine as a phone
	hold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hold)
	move_child(hold, panel.get_index())
	room = StarRoom.new()
	room.off_side = 0.215
	room.layers = _carried(h)
	add_child(room)
	hold.texture = room.get_texture()
	get_tree().root.size_changed.connect(_fit)
	_fit()
	room.wear(look)

	head(UiKit.label(h.given_name(), 17, UiKit.SOFT))
	head(UiKit.button("Keep", "main", _keep), true)
	_undo = UiKit.button("Undo", "", _take_back)
	head(_undo, true)
	var touch: Control = Control.new()             # the left of the picture, which a finger turns
	touch.mouse_filter = Control.MOUSE_FILTER_STOP
	touch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	touch.gui_input.connect(_on_touch)
	_moods = UiKit.row([], 0)
	_said = UiKit.fit("Drag to turn, pinch to come closer.", 13, UiKit.SOFT)
	var foot: PanelContainer = PanelContainer.new()          # a white coat may stand behind these words
	foot.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.86), Color(0, 0, 0, 0), 0, 0.0, 0))
	foot.add_child(UiKit.col([UiKit.pad(_said, 8, 3, 8, 0), _moods], 0))
	var left: VBoxContainer = UiKit.col([touch, foot], 2)
	_tabs = UiKit.row([], 0)
	_list = UiKit.scroll(Control.new())
	var right: VBoxContainer = UiKit.col([_tabs, _list], 6)
	var side: PanelContainer = PanelContainer.new()
	var ground: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.80), Color(0, 0, 0, 0), 0, 10.0, 0)
	side.add_theme_stylebox_override("panel", ground)
	side.add_child(right)
	var cols: HBoxContainer = UiKit.row([UiKit.grow(left, 1.18), UiKit.grow(side)], 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	_show_moods()
	_show_page()


func _fit() -> void:
	room.size = get_tree().root.size.max(Vector2i(64, 64))


func _clear() -> StyleBoxEmpty:
	var s: StyleBoxEmpty = StyleBoxEmpty.new()
	s.content_margin_left = 18.0
	s.content_margin_right = 18.0
	s.content_margin_top = 4.0
	s.content_margin_bottom = 12.0
	return s


## How they hold themselves goes by what they carry, as in a fight. Swords show here; other weapons only in the field.
static func _carried(h: HeroData) -> Array[String]:
	var out: Array[String] = ["star", "body_coat", "main_sword"]
	return out if StarLook.SWORDS.has(str(h.visual["main"])) else _bare()


func _show_moods() -> void:
	UiKit.clear(_moods)
	for m: String in MOODS:
		_moods.add_child(UiKit.grow(_tab(m, m == _mood, func() -> void:
			_mood = m
			room.figure.feel(MOODS[m])
			_show_moods())))
	_moods.add_child(UiKit.grow(_tab("Draw", false, func() -> void: room.play("weapon_swing"))))


func _show_page() -> void:
	UiKit.clear(_tabs)
	for p: String in PAGES:
		_tabs.add_child(UiKit.grow(_tab(p, p == _page, open.bind(p))))
	var lines: VBoxContainer = UiKit.col([], 2)
	if _page == "Sets":
		_sets(lines)
	for f: Array in StarLook.FIELDS:
		if f[1] == _page:
			lines.add_child(_swatches(f) if f[3] == "color" else _choice(f) if f[3] == "pick" else _line(f))
			if f[0] == "man":                      # the head itself comes before what changes it
				lines.move_child(lines.get_child(-1), 0)
	if _page == "Face" or _page == "Hair" or _page == "Dyes":
		lines.add_child(UiKit.pad(UiKit.button("Surprise me", "", _shake.bind(_page)), 0, 6, 0, 6))
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_list.add_child(UiKit.grow(UiKit.pad(lines, 0, 0, 8, 0)))
	_undo.disabled = _back.is_empty()


func open(p: String) -> void:
	_page = p
	_list.scroll_vertical = 0
	room.look_at_them(VIEW_OF[p])
	_show_page()


func _sets(lines: VBoxContainer) -> void:
	lines.add_child(UiKit.section("To begin from"))
	for called: String in StarLook.SETS:
		lines.add_child(_outfit(called, StarLook.SETS[called], -1))
	var s: GameSession = GameState.session
	lines.add_child(UiKit.section("The closet", "%d/%d" % [s.closet.size(), GameSession.CLOSET]))
	for i: int in s.closet.size():
		lines.add_child(_outfit("Outfit %d" % (i + 1), StarLook.outfit_of(StarLook.read(s.closet[i])), i))
	var put_in: Button = UiKit.button("Hang up what they wear", "", func() -> void:
		var r: Dictionary = GameState.keep_outfit(StarLook.text(StarLook.dressed(StarLook.plain(), StarLook.outfit_of(look))))
		_said.text = "It hangs in the closet, for anyone." if r["ok"] else str(r["reason"]) + "."
		_show_page())
	lines.add_child(UiKit.pad(put_in, 0, 6, 0, 2))
	lines.add_child(UiKit.section("A look as words"))
	lines.add_child(UiKit.pad(UiKit.row([UiKit.grow(UiKit.button("Copy", "", _copy)), UiKit.grow(UiKit.button("Paste", "", _paste))], 6), 0, 4, 0, 2))
	lines.add_child(UiKit.pad(UiKit.button("As they came to us", "", _as_they_came), 0, 2, 0, 8))


## One outfit: its name, and its colours side by side.
func _outfit(called: String, outfit: Dictionary, number: int) -> Control:
	var d: PackedByteArray = StarLook.dressed(look, outfit)
	var patches: HBoxContainer = UiKit.row([], 2)
	for f: String in ["main", "second", "lining", "leather", "metal", "steel", "glow"]:
		var r: ColorRect = ColorRect.new()
		r.color = StarLook.color(d, f)
		r.custom_minimum_size = Vector2(15, 24)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		patches.add_child(r)
	var b: Button = UiKit.line_button(UiKit.row([UiKit.fit(called, 17, UiKit.TEXT, "strong"), patches], 10), StarLook.outfit_of(look) == StarLook.outfit_of(d), func() -> void:
		_remember()
		_set_look(d)
		_show_page(), 48.0)
	if number < 0:
		return b
	return UiKit.row([UiKit.grow(b), UiKit.button("Drop", "", func() -> void:
		GameState.drop_outfit(number)
		_show_page())], 6)


func _tab(text: String, on: bool, on_press: Callable) -> Button:
	var b: Button = UiKit.tab(text, on, on_press)
	for state: String in ["normal", "hover", "pressed"]:
		var tight: StyleBox = b.get_theme_stylebox(state).duplicate()
		tight.content_margin_left = 3.0
		tight.content_margin_right = 3.0
		b.add_theme_stylebox_override(state, tight)
	b.add_theme_font_size_override("font_size", 15)
	return b


func _name(text: String) -> Label:
	var l: Label = UiKit.fit(text, 15, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_FILL
	l.custom_minimum_size.x = 104
	return l


func _line(f: Array) -> Control:
	var i: int = StarLook.place(f[0])
	var s: HSlider = SettingsOverlay.slide(1.0, 255.0, 1.0, float(look[i]))
	var first: Array = [true]
	s.value_changed.connect(func(v: float) -> void:
		if first[0]:                         # one step back for a whole drag
			_remember()
			first[0] = false
		look[i] = int(v)
		room.wear(look))
	s.drag_ended.connect(func(_moved: bool) -> void: first[0] = true)
	return UiKit.row([_name(f[2]), s], 8)


func _choice(f: Array) -> Control:
	var all: Array = f[4]
	var now: int = look[StarLook.place(f[0])] % all.size()
	if all.size() == 2 and all[0] == "none":
		var b: Button = _tab("On" if now == 1 else "Off", now == 1, _set_to.bind(f[0], 1 - now))
		b.custom_minimum_size.x = 76
		return UiKit.row([_name(f[2]), UiKit.spacer(), b], 8)
	var words: GridContainer = GridContainer.new()
	words.columns = 4 if all.size() > 3 else all.size()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("h_separation", 0)
	words.add_theme_constant_override("v_separation", 0)
	for i: int in all.size():
		words.add_child(UiKit.grow(_tab(str(WORDS.get(all[i], str(all[i]).capitalize())), i == now, _set_to.bind(f[0], i))))
	return UiKit.col([UiKit.pad(UiKit.fit(f[2], 13, UiKit.SOFT), 0, 4, 0, 0), words], 0)


func _swatches(f: Array) -> Control:
	var all: Array = StarLook.list_of(f[0])
	var now: int = look[StarLook.place(f[0])] % all.size()
	var patches: GridContainer = GridContainer.new()
	patches.columns = 8 if all.size() > 10 else all.size()
	patches.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	patches.add_theme_constant_override("h_separation", 4)
	patches.add_theme_constant_override("v_separation", 4)
	for i: int in all.size():
		var b: Button = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(24, 40)
		var c: Color = Color(all[i]) * (Color("f2cbb0") if f[0] == "skin" else Color.WHITE)
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box(c, UiKit.TEXT if i == now else UiKit.LINE, 2, 2.0, 3 if i == now else 1))
		b.pressed.connect(_set_to.bind(f[0], i))
		patches.add_child(UiKit.grow(b))
	return UiKit.pad(UiKit.col([UiKit.fit(f[2], 13, UiKit.SOFT), patches], 2), 0, 4, 0, 4)


func _set_to(field: String, v: int) -> void:
	_remember()
	look[StarLook.place(field)] = v
	_set_look(look)
	if field in ["sword"]:
		room.play("weapon_swing")
	_show_page()


func _set_look(d: PackedByteArray) -> void:
	look = d.duplicate()
	room.wear(look)


func _remember() -> void:
	_back.append(look.duplicate())
	if _back.size() > STEPS:
		_back.pop_front()
	_undo.disabled = false


func _take_back() -> void:
	if not _back.is_empty():
		_set_look(_back.pop_back())
		_show_page()


func _shake(page_of: String) -> void:
	_remember()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()          # only a suggestion on a screen, no part of the game's own chance
	rng.randomize()
	var new: PackedByteArray = StarLook.shaken(look, 1.0, rng)
	for i: int in StarLook.FIELDS.size():
		if StarLook.FIELDS[i][1] == page_of:
			look[i] = new[i]
	_set_look(look)
	_show_page()


func _copy() -> void:
	DisplayServer.clipboard_set(StarLook.text(look))
	_said.text = "Copied. Anyone can paste it here."


func _paste() -> void:
	var d: PackedByteArray = StarLook.read(DisplayServer.clipboard_get())
	if d.is_empty():
		_said.text = "What was copied is not a look, or part of it is missing."
		return
	_remember()
	_set_look(d)
	_said.text = "Pasted."
	_show_page()


func _as_they_came() -> void:
	if GameState.dress_up(hero_id, "")["ok"]:
		close()


func _keep() -> void:
	if look != _was or not _had:
		var r: Dictionary = GameState.dress_up(hero_id, StarLook.text(look))
		if not r["ok"]:
			_said.text = str(r["reason"]) + "."
			return
	close()


func _on_touch(e: InputEvent) -> void:
	if e is InputEventScreenDrag and _said.text.begins_with("Drag"):
		_said.text = ""
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT and _fingers.size() < 2:
		room.turn += (e as InputEventMouseMotion).relative.x * 0.011
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		room.near = clampf(room.near * (0.94 if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP else 1.06), 0.55, 1.15)
	elif e is InputEventScreenTouch:
		if (e as InputEventScreenTouch).pressed: _fingers[(e as InputEventScreenTouch).index] = (e as InputEventScreenTouch).position
		else: _fingers.erase((e as InputEventScreenTouch).index)
	elif e is InputEventScreenDrag and _fingers.size() == 2:
		var was: float = (_fingers.values()[0] as Vector2).distance_to(_fingers.values()[1])
		_fingers[(e as InputEventScreenDrag).index] = (e as InputEventScreenDrag).position
		room.near = clampf(room.near * was / maxf(20.0, (_fingers.values()[0] as Vector2).distance_to(_fingers.values()[1])), 0.55, 1.15)


static func _bare() -> Array[String]:
	return ["star", "body_coat"]
