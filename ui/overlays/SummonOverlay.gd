class_name SummonOverlay extends SidePanel
## Two banners on the left; the camera shows the plaza on the right, where people actually arrive.
## The arrival is its own moment: the screen darkens, the light climbs one star at a time, and stops.

signal summoned(hero: HeroData)
signal framed(shift: float)            # where the ring should stand: -1 beside the panel, 0 in the middle, 1 beside the card

const FIRST: float = 0.55              # seconds of plain light before the first star
const STEP: float = 0.42               # and between one star and the next
const FLASH: float = 0.30
const ALONE: float = 1.6              # seconds somebody only stands there, before the card

var _stage: Control                    # everything over the world while somebody arrives
var _card: Control
var _who: HeroData
var _banner: String = ""
var _t: float = -1.0
var _lit: int = 0
var _landed: bool = false


func _ready() -> void:
	setup("Who will you call?", "summon", 0.38)
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.visible = false
	_stage.draw.connect(_draw_light)
	_stage.gui_input.connect(func(e: InputEvent) -> void:       # nobody has to watch it twice
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
			if not _landed:
				_t = _charge()
				_lit = _who.star_rank
			elif _card == null and _t > _charge() + 0.25:
				_introduce())
	add_child(_stage)
	_refresh()


func _refresh() -> void:
	UiKit.clear(body)
	UiKit.clear(foot)
	var s: GameSession = GameState.session
	var said: String = ""
	for star: int in [4, 3]:
		if StarRoad.writs(s, star) > 0:
			var banner: String = "writ_%d" % star
			var use: Button = UiKit.button("Use a writ: %d stars" % star, "gold", _pull.bind(banner), "star")
			use.custom_minimum_size.y = 50
			use.disabled = s.can_summon(banner) != ""
			body.add_child(UiKit.row([UiKit.grow(use), UiKit.label("%d left" % StarRoad.writs(s, star), 15, UiKit.SOFT)], 10))
	for b: String in HeroCaller.BANNERS:
		var row: Dictionary = Tables.table("banners")[b]
		var gems: bool = row["currency"] == "gems"
		var why: String = s.can_summon(b)
		var go: Button = _pull_button("Summon", b)
		var part: VBoxContainer = UiKit.col([UiKit.label(row["title"], 20, UiKit.GOLD if gems else UiKit.TEXT, "title"), _odds(Tables.table("banners")["rates"][s.difficulty][b]), go], 7)
		if why != "" and why != said:                    # said in full, and once if it holds for both
			body.add_child(UiKit.row([UiKit.glyph("alert", 18, UiKit.RED), UiKit.para(why.trim_suffix(".") + ".", 15, UiKit.TEXT)], 8))
			said = why
		body.add_child(UiKit.pad(part, 0, 2, 0, 10))
	body.add_child(UiKit.para("Three stars or more within %s." % ("the next summons" if StarRoad.until_sure(s) <= 1 else "%d summons" % StarRoad.until_sure(s)), 15, UiKit.SOFT))
	for more: String in [WhyUs.of_the_light(s, "call"), Unlit.shown(s)]:
		if more != "":
			body.add_child(UiKit.para(more, 15, UiKit.MARK))
	var so_far: int = int(s.cursors.get("HERO", 0))
	var other: String = Company.crack(s.root, s.clock.day(), s.company, "plaza")
	foot.add_child(TermsPage.by_hand(other.format({"count": so_far}), 17) if other != "" else UiKit.para(record(so_far, s.heroes.size()), 15, UiKit.FAINT))


## The Master's own record. Two numbers, and nothing said about them.
static func record(called: int, left: int) -> String:
	return "Called: %d. Left: %d." % [called, left]


func _pull_button(text: String, banner: String) -> Button:
	var s: GameSession = GameState.session
	var row: Dictionary = Tables.table("banners")[banner]
	var gems: bool = row["currency"] == "gems"
	var can: bool = s.can_summon(banner) == ""
	var b: Button = UiKit.button("", "gold" if gems else "main", _pull.bind(banner))
	b.custom_minimum_size = Vector2(150, 54)
	b.disabled = not can
	var ink: Color = Color("75695a") if not can else UiKit.GOLD.lightened(0.3) if gems else UiKit.SLATE
	var line: HBoxContainer = UiKit.row([UiKit.fit(text, 20 if can else 16, ink, "title"), UiKit.icon("gem" if gems else "gold", 16), UiKit.label(UiKit.commas(s.summon_cost(banner)), 17, ink, "mono")], 6)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 14
	line.offset_right = -14
	b.add_child(line)
	return b


## The chances as one bar in the light of each rank, with the small ones kept wide enough to see.
func _odds(rates: Array) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size.y = 34
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var x: float = 0.0
		var room: float = c.size.x - 6.0 * 4
		for i: int in 4:
			var part: float = float(rates[i]) / 10000.0
			var w: float = 6.0 + room * part
			c.draw_rect(Rect2(x, 0, w - 2.0, 6), UiKit.rank_color(i + 1))
			x += w
		for i: int in 4:
			var at: float = c.size.x * i / 4.0
			c.draw_texture_rect(UiKit.glyph_texture("star"), Rect2(at, 14, 12, 12), false, UiKit.rank_color(i + 1))
			c.draw_string(UiKit.font("mono"), Vector2(at + 13, 25), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.rank_color(i + 1))
			c.draw_string(UiKit.font("mono"), Vector2(at + 23, 25), "%s%%" % String.num(float(rates[i]) / 100.0, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.SOFT))
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return c


func _pull(banner: String) -> void:
	var r: Dictionary = GameState.summon(banner)
	if not r["ok"]:
		return
	_banner = banner
	Sound.play("summon")
	_refresh()
	show_arrival(r["hero"])


# ------------------------------------------------------------------ the arrival

func show_arrival(h: HeroData) -> void:
	_who = h
	_landed = false
	_lit = 0
	_t = 0.0
	if _card != null:
		_card.queue_free()
		_card = null
	_stage.visible = true
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	if not UiKit.motion:
		_land()
		return
	framed.emit(0.0)
	panel.visible = false


func _charge() -> float:
	return FIRST + STEP * _who.star_rank


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	while not _landed and _lit < _who.star_rank and _t >= FIRST + STEP * _lit:
		_lit += 1
		Sound.play("star_%d" % clampi(_lit, 1, 4), -9.0 + 3.0 * _lit)
	if not _landed and _t >= _charge():
		_land()
	if _landed and _card == null and _t >= _charge() + ALONE:
		_introduce()
	_stage.queue_redraw()


func _land() -> void:
	_landed = true
	_lit = _who.star_rank
	_t = maxf(_t, _charge())
	summoned.emit(_who)
	if not UiKit.motion:
		_introduce()


## First there is only somebody standing there. Who they are comes after.
func _introduce() -> void:
	framed.emit(1.0)
	_card = _identity(_who)
	_stage.add_child(_card)
	Sound.tune(Tune.after_the_light(Tune.of(_who.hero_id, _who.hero_name)))
	UiKit.slide_in(_card, Vector2(60, 0), 0.34)


func _done() -> void:
	Sound.hush_tune()
	framed.emit(-1.0)
	_t = -1.0
	_stage.visible = false
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _card != null:
		_card.queue_free()
		_card = null
	if not panel.visible:
		panel.visible = true
		UiKit.slide_in(panel, Vector2(-46, 0), 0.2)


## The card they carry: a tall picture, and beside it where they are from and what they brought.
func _identity(h: HeroData) -> Control:
	var s: GameSession = GameState.session
	var w: DimensionData = s.world_of(h)
	var tint: Color = UiKit.rank_color(h.star_rank)
	var name_part: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 24), UiKit.named(h.hero_name, 24, UiKit.TEXT, 17)], 0)
	var tall: float = maxf(size.y, 280.0)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(clampf(tall * 0.70, 190.0, 400.0), tall), name_part)
	name_part.offset_bottom = -18
	plate.let_turn()
	var lean: float = PageGround.lean_of(plate.custom_minimum_size)
	var facts: VBoxContainer = UiKit.col([
		UiKit.row([UiKit.glyph("world", 16, UiKit.MARK), UiKit.fit(w.where() + (", gone" if s.collapsed.has(w.dimension_id) else ""), 15, UiKit.MARK, "strong")], 6),
		UiKit.fit(h.profession, 20, UiKit.TEXT, "title"),
		], 5)
	var rest: VBoxContainer = UiKit.col([UiKit.para(h.bio, 15)], 5)          # the rest is there for whoever asks
	rest.visible = false
	if Reputation.said(h) != "":               # what they had heard of you comes before where they are from
		facts.add_child(TermsPage.by_hand("\"%s\"" % Reputation.said(h), 17))
		facts.move_child(facts.get_child(-1), 0)
		rest.add_child(UiKit.para(Reputation.manner(h), 15, UiKit.MARK))
	else:
		facts.add_child(TermsPage.by_hand("\"%s\"" % WhyUs.first_words(h), 17))
		facts.move_child(facts.get_child(-1), 0)
	facts.add_child(UiKit.para("In their hands: %s." % WhyUs.in_hand(h), 15, UiKit.MARK))
	if WhyUs.left(s, h) != "":
		facts.add_child(UiKit.para(WhyUs.left(s, h), 15, UiKit.MARK))
	if h.taste_known:
		rest.add_child(UiKit.para("%s. %s" % [h.taste, GiftEngine.table()["taste_lines"][h.taste]], 15, UiKit.GOLD))
	rest.add_child(UiKit.section("Brought"))
	rest.add_child(UiKit.row([GearPlate.make(h.weapon, str(h.weapon["kind"]), 30), UiKit.fit(h.weapon["name"], 15, UiKit.TEXT, "strong")], 9))
	var marks: HBoxContainer = UiKit.row([], 4)
	for p: Array in [["STR", h.strength], ["DEX", h.dexterity], ["INT", h.intelligence], ["STA", h.stamina]]:
		marks.add_child(UiKit.grow(UiKit.figure(p[0], str(roundi(p[1])), 24)))
	rest.add_child(marks)
	var more: Button = UiKit.button("More about them", "", Callable())
	more.pressed.connect(func() -> void:
		rest.visible = true
		more.visible = false)
	facts.add_child(more)
	facts.add_child(rest)
	var act: VBoxContainer = UiKit.col([], 6)
	if _banner != "":
		act.add_child(_pull_button("Again", _banner))
	act.add_child(UiKit.button("Welcome them", "main" if _banner == "" else "", _done, "check"))
	var foot: MarginContainer = UiKit.pad(act, 0)
	foot.add_theme_constant_override("margin_left", int(-lean * 0.78))      # the panel beside them leans away down there
	var right: VBoxContainer = UiKit.col([UiKit.scroll(facts), foot], 8)
	right.custom_minimum_size.x = 214
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.bare())
	var far: float = plate.custom_minimum_size.x + LeanRow.GUTTER
	frame.draw.connect(func() -> void:                                      # the words stand on ink that goes on from the edge of the picture
		frame.draw_polygon(PackedVector2Array([Vector2(far, 0), Vector2(frame.size.x, 0), frame.size, Vector2(far - lean, frame.size.y)]), PackedColorArray([UiKit.SLATE.lerp(tint, 0.12), UiKit.SLATE.lerp(tint, 0.05), UiKit.SLATE, UiKit.SLATE])))
	frame.add_child(UiKit.row([plate, UiKit.pad(right, 14, 12, 16, 14)], 0))
	frame.anchor_left = 1.0
	frame.anchor_right = 1.0
	frame.anchor_top = 0.0
	frame.anchor_bottom = 1.0
	frame.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	return frame


## Where the ring is on this screen. The camera belongs to the world, not to this overlay.
func _ring_at() -> Vector2:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return Vector2(size.x * 0.32, size.y * 0.62)
	return cam.unproject_position(ThreeTerraceCitadel.PADS["plaza"]["at"] + Vector3(0, 0.25, 0)) - _stage.global_position


func _draw_light() -> void:
	if _t < 0.0 or _who == null:
		return
	var s: Vector2 = _stage.size
	var at: Vector2 = _ring_at()
	var end: float = _charge()
	var after: float = _t - end
	var into: float = clampf(_t / FIRST, 0.0, 1.0)
	_stage.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.03, 0.05, 0.80 * into if after < 0.0 else lerpf(0.80, 0.42, clampf(after / 0.6, 0.0, 1.0))))
	# The colour of the last star reached, blending over from the one before
	var since: float = clampf((_t - FIRST - STEP * (_lit - 1)) / 0.14, 0.0, 1.0)
	var c: Color = UiKit.MARK if _lit == 0 else (UiKit.MARK if _lit == 1 else UiKit.rank_color(_lit - 1)).lerp(UiKit.rank_color(_lit), since)
	var hum: float = 1.0 + 0.05 * sin(_t * 31.0)
	var wide: float = (7.0 + 15.0 * _lit + 10.0 * (1.0 - since) * signf(_lit)) * into * hum
	var glow: float = 1.0
	if after >= 0.0:
		wide = lerpf(s.x * 0.5, 26.0 + 12.0 * _lit, clampf(after / FLASH, 0.0, 1.0))
		glow = 1.0 - clampf((after - 0.5) / 0.9, 0.0, 0.72)
	_pool(at, wide * 1.9 + 24.0, Color(c, 0.55 * glow * into))
	_beam(at, wide * 3.2, Color(c, 0.20 * glow))
	_beam(at, wide * 1.5, Color(c, 0.42 * glow))
	_beam(at, wide * 0.55, Color(c.lerp(Color.WHITE, 0.75), 0.9 * glow))
	_pool(at, wide * 0.55, Color(c.lerp(Color.WHITE, 0.75), 0.9 * glow * into))
	for k: int in 3:                            # rings of light running out over the stone
		var out: float = fposmod(_t * 0.9 + k / 3.0, 1.0)
		_ellipse(at, 30.0 + 150.0 * out * (0.6 + 0.18 * _lit), Color(c, (1.0 - out) * 0.55 * glow * into))
	for i: int in 10 + 8 * _lit:                # motes lifted by it, always the same ones
		var a: float = fposmod(i * 0.61803, 1.0)
		var rise: float = fposmod(_t * (0.25 + 0.35 * a) + a * 7.0, 1.0)
		var x: float = at.x + (fposmod(i * 0.387, 1.0) - 0.5) * (90.0 + 46.0 * _lit)
		_stage.draw_rect(Rect2(x, at.y - rise * at.y, 2.5, 2.5 + 5.0 * a), Color(c.lightened(0.4), (1.0 - rise) * 0.9 * glow * into))
	if after < 0.0:
		for i: int in _lit:                     # the stars come out over the light one by one
			var born: float = clampf((_t - FIRST - STEP * i) / 0.22, 0.0, 1.0)
			var big: float = lerpf(92.0, 34.0, 1.0 - pow(1.0 - born, 3.0))
			var where: Vector2 = Vector2(at.x + (i - (_lit - 1) / 2.0) * 42.0, at.y * 0.42)
			_stage.draw_texture_rect(UiKit.glyph_texture("star"), Rect2(where - Vector2.ONE * big / 2.0, Vector2.ONE * big), false, Color(UiKit.GOLD.lerp(Color.WHITE, 1.0 - born), born))
	elif after < FLASH:
		_stage.draw_rect(Rect2(Vector2.ZERO, s), Color(c.lerp(Color.WHITE, 0.6), 0.6 * (1.0 - after / FLASH)))


func _beam(at: Vector2, wide: float, c: Color) -> void:
	var none: Color = Color(c, 0.0)
	for side: float in [-1.0, 1.0]:
		var e: float = wide * 0.5 * side
		_stage.draw_polygon(PackedVector2Array([Vector2(at.x, -4), Vector2(at.x + e, -4), Vector2(at.x + e, at.y), Vector2(at.x, at.y)]), PackedColorArray([c, none, none, c]))


## Light lying on the stone: bright in the middle, gone at the rim.
func _pool(at: Vector2, r: float, c: Color) -> void:
	if r < 1.0:
		return
	var none: Color = Color(c, 0.0)
	for i: int in 24:
		var a: Vector2 = Vector2(cos(i * TAU / 24.0) * r, sin(i * TAU / 24.0) * r * 0.62)
		var b: Vector2 = Vector2(cos((i + 1) * TAU / 24.0) * r, sin((i + 1) * TAU / 24.0) * r * 0.62)
		_stage.draw_polygon(PackedVector2Array([at, at + a, at + b]), PackedColorArray([c, none, none]))


func _ellipse(at: Vector2, r: float, c: Color) -> void:
	var ring: PackedVector2Array = PackedVector2Array()
	for i: int in 49:
		ring.append(at + Vector2(cos(i * TAU / 48.0) * r, sin(i * TAU / 48.0) * r * 0.62))
	_stage.draw_polyline(ring, c, 2.0, true)
