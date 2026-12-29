class_name TitleScreen extends Control
## First screen: a picture of the settlement at dusk with the people of the saved account in front of it, and one thing to
## press. If the best of them has died since, they are here too, as a small drawing on paper beside the living.
## Registering an account is a step of its own over the picture (_open_form).

signal started

const BLURB: Dictionary = {
	"Standard": "Normal odds. The fairy warns you when it matters.",
	"Hardcore": "Enemies 25% stronger. The Chieftain has a twist. Panic spreads faster.",
	"Unmeasurable": "As Hardcore, and stars almost never fall. One recruit in your first five has done this before.",
}
const STRANGERS: Array[Dictionary] = [
	{"visual": {"skin": 0, "hair": 0, "cloth": 1, "trim": 1, "body": "body_coat", "head": "head_crop", "main": "main_sword", "off": "", "mark": "", "face": 48121, "look": "striking/sharp", "cut": "wolf"}, "star": 3, "level": 1},
	{"visual": {"skin": 1, "hair": 3, "cloth": 3, "trim": 0, "body": "body_robe", "head": "head_long", "main": "main_staff", "off": "", "mark": "", "face": 7303, "look": "striking/classic", "cut": "waves"}, "star": 2, "level": 1},
	{"visual": {"skin": 2, "hair": 1, "cloth": 2, "trim": 2, "body": "body_leather", "head": "head_crop", "main": "main_axe", "off": "", "mark": "", "face": 1977, "look": "striking/rugged", "cut": "curtains"}, "star": 1, "level": 1},
]
const DUSK: float = 19.25               # low sun, and the first lamps lit
const EYE: Vector3 = Vector3(-4.0, 21.0, 74.0)
const LOOK: Vector3 = Vector3(1.0, 6.5, -12.0)
const MOTES: int = 46

var town: ThreeTerraceCitadel           # what stands behind the picture, handed over by Main
var _eye: Camera3D
var _was: Camera3D
var _t: float = 0.0
var _saved: Dictionary = {}
var _lost: Dictionary = {}              # the best person this account ever had, if the Tower kept them
var _people: Array[Control] = []        # nearest first
var _rest: Array[Vector2] = []
var _dust: Control
var _seed: LineEdit
var _picked: String = "Standard"
var _choices: HBoxContainer
var _about: Label
var _sure: bool = false
var _new: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var found: Dictionary = IronmanSerializer.newest(GameState.slot)
	_saved = found["data"]
	_look_at_town()
	add_child(_company())
	_dust = _layer(_draw_dust)
	_layer(_draw_shade)
	add_child(_name_of_the_game())
	if not _lost.is_empty():
		add_child(_drawing_of_the_lost())
	add_child(_signs())
	add_child(_prompt(found["status"]))


# ------------------------------------------------------------------ the picture

## A camera of our own, low over the front of the island, so that the wards climb into the sky instead of lying on a map.
func _look_at_town() -> void:
	if town == null:
		return
	town.set_hour(DUSK)
	_was = get_viewport().get_camera_3d()
	_eye = Camera3D.new()
	_eye.fov = 32.0
	_eye.near = 1.0
	_eye.far = 520.0
	Ink.lines(_eye)
	add_child(_eye)
	_eye.make_current()
	_place_eye()


func _place_eye() -> void:
	var sway: Vector3 = Vector3(sin(_t * 0.055) * 7.0, sin(_t * 0.041) * 1.2, -sin(_t * 0.033) * 4.0)
	_eye.position = EYE + sway
	_eye.look_at(LOOK + sway * 0.15)


func _exit_tree() -> void:
	if _was != null and is_instance_valid(_was) and _was.is_inside_tree():
		_was.make_current()


func _process(delta: float) -> void:
	if not UiKit.motion:
		return
	_t += delta
	if _eye != null:
		_place_eye()
	for i: int in _people.size():          # who stands nearer moves further against the camera
		_people[i].position = _rest[i] + Vector2(-sin(_t * 0.055) * [9.0, 5.0, 4.0][i], sin(_t * 0.5 + i) * 0.8)
	_dust.queue_redraw()


## Three people in front of the settlement: the best of the saved account, or three strangers.
func _company() -> Control:
	var who: Array[Dictionary] = []
	for row: Dictionary in _saved.get("heroes", []):
		who.append({"visual": row.get("visual", {}), "star": int(row.get("star_rank", 1)), "level": int(row.get("level", 1)), "worn": Portrait.worn_by(HeroData.from_dict(row))})
	who = who.filter(func(w: Dictionary) -> bool: return (w["visual"] as Dictionary).has("body"))
	who.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _worth(a) > _worth(b))
	for f: Dictionary in (_saved.get("memorial", {}) as Dictionary).get("fallen", []):
		if (f.get("visual", {}) as Dictionary).has("body") and _worth(f) > (_worth(_lost) if not _lost.is_empty() else _worth(who[0]) if not who.is_empty() else 0):
			_lost = f
	if who.is_empty() and _lost.is_empty():
		who.assign(STRANGERS)
	var stage: Control = Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	var room: Vector2 = get_viewport_rect().size
	for i: int in range(mini(who.size(), 3) - 1, -1, -1):          # the first one stands in front
		var tall: float = room.y * [0.86, 0.60, 0.52][i]
		var p: Portrait = Portrait.make(who[i]["visual"], who[i]["star"], false, 4, true)
		p.cut_out = true
		p.worn = who[i].get("worn", {})
		p.custom_minimum_size = Vector2(tall, tall)
		p.size = p.custom_minimum_size
		p.clip_contents = false
		p.position = Vector2(room.x * [0.66, 0.44, 0.86][i] - tall / 2.0, room.y - tall * [0.94, 0.90, 0.86][i]).round()
		if i == 2:
			p.pivot_offset = p.size / 2.0
			p.scale.x = -1.0
		p.modulate = [Color.WHITE, Color("8d7f86"), Color("70666f")][i]          # dusk lies on whoever stands further back
		stage.add_child(p)
		_people.push_front(p)
		_rest.push_front(p.position)
		UiKit.slide_in(p, Vector2(26.0 + 10.0 * i, 0), 0.5, 0.10 * (2 - i))
	return stage


static func _worth(w: Dictionary) -> int:
	return int(w.get("star", 1)) * 1000 + int(w.get("level", 1))


## The one who would have stood in front. A drawing, their name, and where it happened. Nothing else.
func _drawing_of_the_lost() -> Control:
	var tall: float = clampf(size.y * 0.27, 84.0, 124.0)
	var p: Portrait = Portrait.make(_lost["visual"], int(_lost.get("star", 1)), false, 4, true)
	p.on_paper = true
	p.custom_minimum_size = Vector2(tall * 0.86, tall)
	var page: PanelContainer = UiKit.card(p, UiKit.PAPER, UiKit.PAPER.darkened(0.25), 0.0)
	page.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var words: VBoxContainer = UiKit.col([UiKit.fit(str(_lost.get("name", "Someone")), 17, UiKit.TEXT, "title"),
		UiKit.fit("Floor %d, day %d" % [int(_lost.get("floor", 1)), int(_lost.get("day", 1))], 13, UiKit.SOFT)], -2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = UiKit.row([page, words], 12)
	line.position = Vector2(32, size.y * 0.44)
	line.size = Vector2(size.x * 0.34, tall)
	UiKit.fade_in(line, 1.2, 0.6)
	return line


func _layer(draw_it: Callable) -> Control:
	var c: Control = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(draw_it.bind(c))
	add_child(c)
	return c


## Only as dark as the words need: a little above, more below, and a thin strip behind the signs on the right.
func _draw_shade(c: Control) -> void:
	var s: Vector2 = c.size
	var none: Color = Color(UiKit.SLATE, 0.0)
	_fade(c, Rect2(0, 0, s.x, s.y * 0.34), Color(UiKit.SLATE, 0.62), Color(UiKit.SLATE, 0.62), none, none)
	_fade(c, Rect2(0, s.y * 0.58, s.x, s.y * 0.42), none, none, Color(UiKit.SLATE, 0.94), Color(UiKit.SLATE, 0.94))
	_fade(c, Rect2(s.x - 130.0, 0, 130.0, s.y), none, Color(UiKit.SLATE, 0.72), Color(UiKit.SLATE, 0.72), none)
	_fade(c, Rect2(0, 0, s.x * 0.42, s.y), Color(UiKit.SLATE, 0.50), none, none, Color(UiKit.SLATE, 0.50))


## Corners in order: top left, top right, bottom right, bottom left.
static func _fade(c: Control, r: Rect2, a: Color, b: Color, d: Color, e: Color) -> void:
	c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, d, e]))


## Embers from the lamps of the settlement, going up past whoever is looking.
func _draw_dust(c: Control) -> void:
	if not UiKit.motion:
		return
	for i: int in MOTES:
		var a: float = fposmod(i * 0.61803, 1.0)
		var b: float = fposmod(i * 0.38197 + 0.13, 1.0)
		var up: float = fposmod(_t * (0.018 + 0.03 * a) + b, 1.0)
		var at: Vector2 = Vector2(fposmod(a * 1.7 + up * (0.10 + 0.1 * b), 1.1) * c.size.x + sin(_t * 0.7 + i) * 6.0, (1.04 - up * 1.1) * c.size.y)
		var big: float = 1.0 + 2.4 * b * b
		var glow: float = sin(up * PI) * (0.45 + 0.4 * sin(_t * (1.0 + a) + i * 2.0))
		c.draw_rect(Rect2(at, Vector2(big, big)), Color(Color("ff9a45").lerp(Color("ffe0a8"), a), maxf(0.0, glow)))


# ------------------------------------------------------------------ words and signs

func _name_of_the_game() -> Control:
	var small: bool = size.y < 400.0 or UiKit.large
	var big: Label = UiKit.label(Tables.word("game_title"), 44 if small else 54, UiKit.TEXT, "title")
	var c: VBoxContainer = UiKit.col([UiKit.row([UiKit.glyph("mark", 22, UiKit.MARK), UiKit.label("%s client" % Tables.word("client"), 15, UiKit.MARK, "strong")], 8), big], 0)
	c.position = Vector2(32, 18)
	return c


## Down the right edge: what can be done besides carrying on.
func _signs() -> Control:
	var c: VBoxContainer = UiKit.col([], 6)
	c.add_child(_sign("plus", "New account", _open_form))
	c.add_child(_sign("gear", "Settings", func() -> void: add_child(SettingsOverlay.new())))
	if not OS.has_feature("mobile"):
		c.add_child(_sign("exit", "Leave", func() -> void: get_tree().quit()))
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.offset_left = -100
	c.offset_right = -8
	c.offset_top = 14
	return c


func _sign(sign: String, word: String, on_press: Callable) -> Button:
	var b: Button = UiKit.tile(sign, word, "", on_press, 88.0)
	for state: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, UiKit.bare())
	return b


## The wide quiet strip low in the middle. Its lower line says what pressing it does.
func _prompt(status: int) -> Control:
	var words: String = "Tap to begin"
	var under: String = "Registers you on Standard, in a world of its own"
	var go: Callable = _register
	if status == IronmanSerializer.Status.OK:
		words = "Tap to continue"
		under = "Continue the fight on the floor" if not (_saved.get("raid", {}) as Dictionary).is_empty() else _where_we_were()
		go = _carry_on
	elif status == IronmanSerializer.Status.DAMAGED:
		words = "Tap to start over"
		under = "The saved account is damaged and cannot be opened"
		go = _open_form
	var b: Button = UiKit.button("", "", go)
	var band: Callable = func(lit: float) -> StyleBoxTexture:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
		g.colors = PackedColorArray([Color(UiKit.SLATE, 0.0), Color(UiKit.SLATE.lerp(UiKit.MARK, lit), 0.82), Color(UiKit.SLATE.lerp(UiKit.MARK, lit), 0.82), Color(UiKit.SLATE, 0.0)])
		var t: GradientTexture2D = GradientTexture2D.new()
		t.gradient = g
		t.width = 256
		t.height = 4
		var s: StyleBoxTexture = StyleBoxTexture.new()
		s.texture = t
		return s
	b.add_theme_stylebox_override("normal", band.call(0.0))
	b.add_theme_stylebox_override("hover", band.call(0.06))
	b.add_theme_stylebox_override("pressed", band.call(0.16))
	var line: VBoxContainer = UiKit.col([UiKit.label(words, 20, UiKit.MARK, "title"), UiKit.label(under, 13, UiKit.SOFT)], -2)
	for l: Node in line.get_children():
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(line)
	b.anchor_left = 0.18
	b.anchor_right = 0.82
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_top = -74 if UiKit.large else -68
	b.offset_bottom = -14
	if UiKit.motion:
		var breath: Tween = line.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		breath.tween_property(line, "modulate:a", 0.62, 1.5)
		breath.tween_property(line, "modulate:a", 1.0, 1.5)
	return b


func _where_we_were() -> String:
	var people: int = (_saved.get("heroes", []) as Array).size()
	var clock: DilationClock = DilationClock.new()
	clock.from_dict(_saved["clock"])
	return "Continue on day %d. %s" % [clock.day(), "Nobody is here yet" if people == 0 else "One person is here" if people == 1 else "%d people are here" % people]


func _carry_on() -> void:
	if GameState.load_account():
		started.emit()


# ------------------------------------------------------------------ a new account

func _open_form() -> void:
	_sure = false
	var page: Sheet = Sheet.new()
	add_child(page)
	page.setup("New account", 0.62, 0.90, true, "plus")
	page.backdrop.color = Color(UiKit.SLATE, 0.55)
	var form: VBoxContainer = UiKit.col([], 8)
	if GameState.save_status() == IronmanSerializer.Status.DAMAGED:
		form.add_child(UiKit.para("The saved account is damaged and cannot be opened. Registering a new one replaces it.", 15, UiKit.RED))
	else:
		form.add_child(UiKit.para("Every recruit is one of a kind, and nobody comes back twice.", 15))
	_seed = LineEdit.new()
	_seed.placeholder_text = "World seed: a word, a number, or nothing"
	_seed.custom_minimum_size.y = UiKit.TOUCH
	_seed.max_length = 40
	form.add_child(_seed)
	_choices = UiKit.row([], 0)
	form.add_child(_choices)
	_about = UiKit.para("", 15)
	_about.custom_minimum_size.y = 40
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	form.add_child(_about)
	page.body.add_child(UiKit.scroll(form))
	_new = UiKit.button("Register", "main", _register)
	page.body.add_child(_new)
	_show_choices()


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
	var typed: String = _seed.text.strip_edges() if _seed != null and is_instance_valid(_seed) else ""
	GameState.new_account(SeedManager.fresh_seed() if typed == "" else SeedManager.seed_from_text(typed), _picked)
	started.emit()
