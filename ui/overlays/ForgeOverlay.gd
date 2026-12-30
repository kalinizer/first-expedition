class_name ForgeOverlay extends Control
## Five seconds, one strike. A compact strip along the lower third, as the document asks. The smithy
## stays in view above it, and the finished weapon is shown there with its maker's mark.

signal closed

const ROUND: float = 5.0
const ZONE: float = 0.16           # half-width of the golden part

var _kind: String = "sword"
var _price: HBoxContainer = UiKit.row([], 12)
var _worn: bool = false            # the row shows armour rather than weapons
var _running: bool = false
var _t: float = 0.0
var _bar: Control
var _result: Label
var _strike: Button
var _kinds: GridContainer
var _made: PanelContainer
var _hit_at: float = -1.0          # where the hammer fell, 0 to 1, until the next heating
var _hit_good: float = 0.0
var _hit_age: float = 9.0
var _sparks: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.96), UiKit.LINE, 0, 16.0))
	p.anchor_right = 1.0
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -1
	p.offset_right = 1
	p.offset_bottom = 1
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)
	_result = UiKit.fit(_opening(), 15, UiKit.SOFT)
	_kinds = GridContainer.new()
	_kinds.columns = 8                 # the weapons in two rows, the armour in one
	_kinds.add_theme_constant_override("h_separation", 6)
	_kinds.add_theme_constant_override("v_separation", 6)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 56)
	_bar.draw.connect(_draw_bar)
	_strike = UiKit.button("Heat the iron", "main", _press, "flare")
	_strike.custom_minimum_size = Vector2(176, 64)
	_strike.add_theme_font_size_override("font_size", 20)
	var done: Button = UiKit.sign_button("close", "Close", func() -> void:
		closed.emit()
		queue_free())
	p.add_child(UiKit.col([UiKit.row([UiKit.glyph("anvil", 22, UiKit.MARK), UiKit.label("Forge", 24, UiKit.TEXT, "title"), _result, _price, done], 12), _kinds, UiKit.row([UiKit.grow(_bar), _strike], 12)], 8))
	_made = PanelContainer.new()
	_made.anchor_left = 0.5
	_made.anchor_right = 0.5
	_made.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_made.offset_top = 14
	_made.visible = false
	add_child(_made)
	_show_kinds()
	UiKit.slide_in(p, Vector2(0, 60), 0.22)


func _opening() -> String:
	var smith: HeroData = GameState.session.best_smith()
	return "%s is at the anvil. Strike while the mark is in the gold." % smith.given_name() if smith != null else "Nobody is at the anvil."


func _about_kind() -> String:
	return str(Tables.table("heroes")["armours"][_kind]["text"]) if _worn else _opening()


func _show_kinds() -> void:
	UiKit.clear(_kinds)
	UiKit.clear(_price)
	for k: String in ["gold", "scrap"]:
		_price.add_child(UiKit.cost(k, UiKit.commas(int(ForgeEngine.price(_kind)[k]))))
	var swap: Button = UiKit.button("Weapons" if _worn else "Armour", "", func() -> void:
		_worn = not _worn
		_kind = "leather" if _worn else "sword"
		_result.text = _about_kind()
		_show_kinds(), "next")
	swap.disabled = _running
	var armours: Dictionary = Tables.table("heroes")["armours"]
	for k: String in armours if _worn else ForgeEngine.NAMES:
		var plate: bool = GameState.session.citadel.blueprints.has(k)
		var text: String = str(armours[k]["name"]) if _worn else str(RuinEngine.table()["blueprints"][k]["name"]) if plate else str(ForgeEngine.NAMES[k][1])
		var b: Button = UiKit.button("", "on" if k == _kind else "", func() -> void:
			_kind = k
			_result.text = _about_kind()
			_show_kinds())
		b.disabled = _running
		var picture: TextureRect = UiKit.icon("armour" if _worn else k, 24)     # over the name: seven abreast leaves no room beside it
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var said: Label = UiKit.label(text, 13, UiKit.GOLD if plate else UiKit.TEXT, "strong")
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		said.add_theme_constant_override("line_spacing", -2)
		var line: VBoxContainer = UiKit.col([picture, said], 0)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 4
		line.offset_right = -4
		line.offset_top = 3
		line.offset_bottom = -3
		b.add_child(line)
		b.custom_minimum_size.y = 62
		UiKit.grow_to(b, line, 62.0)
		_kinds.add_child(UiKit.grow(b))
	_kinds.add_child(UiKit.grow(swap))


## Position of the mark, 0 to 1. It speeds up as the iron cools.
func mark() -> float:
	return 0.5 + 0.5 * sin(_t * _t * 0.55 + _t * 2.4)


func _press() -> void:
	if not _running:
		var why: String = GameState.session.can_forge(_kind)
		if why != "":
			_result.text = why
			return
		_running = true
		_t = 0.0
		_hit_at = -1.0
		_made.visible = false
		_strike.text = "Strike"
		_result.text = "It is hot. Now."
		_show_kinds()
		return
	_finish(1.0 - clampf(absf(mark() - 0.5) / ZONE, 0.0, 1.0))


func _finish(centre: float) -> void:
	_running = false
	_strike.text = "Heat the iron"
	_hit_at = mark()
	_hit_good = centre
	_hit_age = 0.0
	for i: int in 10 + int(centre * 34.0):
		_sparks.append({"at": Vector2(_hit_at * _bar.size.x, 24), "v": Vector2(randf_range(-150, 150), randf_range(-210, -40)) * (0.5 + centre * 0.7), "left": randf_range(0.25, 0.7)})
	var heat: float = 0.35 + 0.65 * centre if centre > 0.0 else 0.0
	var r: Dictionary = GameState.forge_weapon(_kind, heat)
	if r["ok"]:
		Sound.play("anvil", 0.0 if centre > 0.0 else -8.0)
		if centre > 0.85:
			Sound.play("chime", -10.0)
		_result.text = ("Dead centre, +%d%%." if centre > 0.85 else "Clean strike, +%d%%.") % roundi(ForgeEngine.strike_bonus(heat) * 100.0) if centre > 0.0 else "Outside the gold, no bonus."
		_show_weapon(r["weapon"])
	else:
		_result.text = r["reason"]
	_show_kinds()


func _show_weapon(w: Dictionary) -> void:
	UiKit.clear(_made)
	var fine: bool = bool(w.get("masterwork", false))
	_made.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.96), UiKit.GOLD if fine else UiKit.LINE, 2, 14.0))
	var words: VBoxContainer = UiKit.col([UiKit.label(w["name"], 24, UiKit.GOLD if fine else UiKit.TEXT, "title"),
		UiKit.label(w.get("mark", "Forged by " + str(w["maker"])), 15, UiKit.SOFT)], 1)
	if fine:
		words.add_child(UiKit.label("Masterwork, +15%", 15, UiKit.GOLD, "strong"))
	if bool(w.get("blueprint", false)):
		words.add_child(UiKit.label(RuinEngine.table()["blueprints"][w["kind"]]["text"], 15, UiKit.VIOLET))
	var worn: bool = w.has("slot")
	var line: HBoxContainer = UiKit.row([GearPlate.make(w, "armour" if worn else str(w["kind"]), 48), words, _quality(w)], 14)
	if worn:
		words.add_child(UiKit.label(Tables.table("heroes")["armours"][w["kind"]]["text"], 15, UiKit.SOFT))
		var to: HeroData = BuildOverlay.wearer_for(GameState.session, w)
		if to != null:
			line.add_child(UiKit.button("Give to %s" % to.given_name(), "main", func() -> void:
				var r: Dictionary = GameState.wear(to.hero_id, GameState.session.citadel.armours.size() - 1)
				_result.text = "%s rolls their shoulders in it, and stands a little straighter." % to.given_name() if r["ok"] else str(r["reason"])
				_made.visible = false))
	var rack: Array[Dictionary] = GameState.session.citadel.armory
	var best: HeroData = null                 # whoever would gain the most from it
	for h: HeroData in GameState.session.heroes:
		if not worn and h.weapon["kind"] == w["kind"] and float(h.weapon["quality"]) < float(w["quality"]) and (best == null or float(h.weapon["quality"]) < float(best.weapon["quality"])):
			best = h
	if best != null:
		line.add_child(UiKit.button("Give to %s" % best.given_name(), "main", func() -> void:
			var r: Dictionary = GameState.equip(best.hero_id, rack.size() - 1)
			_result.text = "%s weighs it in one hand and nods." % best.given_name() if r["ok"] else str(r["reason"])
			_made.visible = false))
	line.add_child(UiKit.button("To the rack", "", func() -> void: _made.visible = false))
	_made.add_child(line)
	_made.visible = true
	_made.reset_size()
	UiKit.slide_in(_made, Vector2(0, -24), 0.25, 0.25)


## The number that matters runs up from what an ordinary weapon has.
func _quality(w: Dictionary) -> Label:
	var l: Label = UiKit.label("", 40, UiKit.GOLD, "mono")
	l.ready.connect(func() -> void: UiKit.count(l, 100.0, float(w["quality"]) * 100.0, func(v: float) -> String: return "%d%%" % roundi(v), 0.6, 0.4))
	l.text = "%d%%" % roundi(float(w["quality"]) * 100.0)
	return l


func _process(delta: float) -> void:
	_hit_age += delta
	for s: Dictionary in _sparks.duplicate():
		s["left"] -= delta
		s["v"] += Vector2(0, 520) * delta
		s["at"] += s["v"] * delta
		if s["left"] <= 0.0:
			_sparks.erase(s)
	if _running:
		_t += delta
		if _t >= ROUND:
			_finish(0.0)
	_bar.queue_redraw()


## The bar of iron itself: white hot in the middle of its length, dull at the ends, darker as it cools.
func _draw_bar() -> void:
	var w: float = _bar.size.x
	var hot: float = 1.0 - _t / ROUND if _running else 0.0
	var iron: Rect2 = Rect2(0, 12, w, 24)
	var steps: int = 48
	for i: int in steps:
		var x: float = (i + 0.5) / steps
		var near: float = 1.0 - absf(x - 0.5) * 2.0
		var heat: float = clampf(near * 1.15 * (0.35 + hot * 0.65), 0.0, 1.0) if _running else 0.0
		var c: Color = Color("2b2326").lerp(Color("8f2a1c"), clampf(heat * 2.2, 0.0, 1.0)).lerp(Color("f59e2c"), clampf(heat * 2.2 - 0.9, 0.0, 1.0)).lerp(Color("fff1c4"), clampf(heat * 3.0 - 2.1, 0.0, 1.0))
		_bar.draw_rect(Rect2(w * i / steps, iron.position.y, w / steps + 1.0, iron.size.y), c)
	_bar.draw_rect(iron, UiKit.LINE, false, 1.0)
	var zone: Rect2 = Rect2(w * (0.5 - ZONE), 8, w * ZONE * 2.0, 32)
	_bar.draw_rect(zone, UiKit.GOLD, false, 2.0)
	for side: float in [-0.5, 0.5]:
		_bar.draw_line(Vector2(w * (0.5 + ZONE * side), 8), Vector2(w * (0.5 + ZONE * side), 13), UiKit.GOLD, 1.0)
	_bar.draw_line(Vector2(w * 0.5, 4), Vector2(w * 0.5, 13), UiKit.GOLD, 2.0)
	if _running:
		var x: float = w * mark()
		_bar.draw_rect(Rect2(x - 2, 4, 4, 40), UiKit.TEXT)
		_bar.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 0), Vector2(x + 7, 0), Vector2(x, 9)]), UiKit.TEXT)
		_bar.draw_rect(Rect2(0, 48, w, 4), UiKit.SLATE)
		_bar.draw_rect(Rect2(0, 48, w * hot, 4), UiKit.RED if hot < 0.35 else UiKit.GOLD)
	elif _hit_at >= 0.0:
		var x: float = w * _hit_at
		var tint: Color = UiKit.GOLD if _hit_good > 0.0 else UiKit.FAINT
		_bar.draw_rect(Rect2(x - 2, 4, 4, 40), tint)
		if _hit_age < 0.35:
			_bar.draw_arc(Vector2(x, 24), 8.0 + _hit_age * 150.0, 0, TAU, 40, Color(tint, 1.0 - _hit_age / 0.35), 3.0, true)
	for s: Dictionary in _sparks:
		_bar.draw_rect(Rect2(s["at"], Vector2(3, 3)), Color(UiKit.GOLD.lerp(Color.WHITE, 0.4), clampf(s["left"] * 3.0, 0.0, 1.0)))
