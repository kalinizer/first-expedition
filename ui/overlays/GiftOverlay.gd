class_name GiftOverlay extends SidePanel
## Who, then what. Nobody says what they like; you find out by getting it right.

var hero_id: String = ""
var _said: Label
var _plate: HeroPlate
var _room: VBoxContainer
var _shown: String = ""          # the reaction to the last gift, "" before the first one


func _ready() -> void:
	setup("What will you give?", "gift", 0.62)
	if hero_id == "" and not GameState.session.heroes.is_empty():
		hero_id = GameState.session.heroes[0].hero_id
	_room = UiKit.col([], 8)
	_room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack: Node = panel.get_child(0)
	stack.add_child(_room)
	stack.move_child(_room, 1)
	_scroll.visible = false          # only the gifts move, not the person they are for
	_refresh()


func _refresh() -> void:
	UiKit.clear(_room)
	UiKit.clear(foot)
	var s: GameSession = GameState.session
	var faces: HBoxContainer = UiKit.row([], 4)
	for h: HeroData in s.heroes:
		var b: Button = HeroPlate.pressable(HeroPlate.face(h, Vector2(54, 50)), h.hero_id == hero_id, func() -> void:
			hero_id = h.hero_id
			_shown = ""
			_refresh())
		b.tooltip_text = h.given_name()
		b.modulate.a = 1.0 if h.hero_id == hero_id else 0.72
		faces.add_child(b)
	var strip: ScrollContainer = ScrollContainer.new()
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.custom_minimum_size.y = 50
	strip.add_child(faces)
	_room.add_child(strip)
	var h: HeroData = s.hero(hero_id)
	if h == null:
		_room.add_child(UiKit.para("There is nobody to give anything to yet. Summon someone first.", 15))
		return
	var words: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 15), UiKit.fit(h.given_name(), 24, UiKit.TEXT, "title"),
		UiKit.fit(h.taste if h.taste_known else "Has not said what they like", 13, UiKit.MARK if h.taste_known else UiKit.SOFT), UiKit.pad(Meter.make("Fond of you", h.favorability, 100, UiKit.GOLD), 0, 3, 0, 0)], -1)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(158, 0), words)
	_plate = plate
	var choice: HBoxContainer = UiKit.row([plate], 12)
	choice.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room.add_child(choice)
	var had: bool = h.last_gift_day == s.clock.day()
	var grid: GridContainer = GridContainer.new()
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var shut: Array[String] = []
	for g: Dictionary in s.gift_catalog():
		if g["locked"] != "":
			if not shut.has(g["locked"]):
				shut.append(g["locked"])
			continue
		var afford: bool = int(s.citadel.get(g["currency"])) >= int(g["cost"])
		var b: Button = UiKit.button("", "", _give.bind(g["id"]))
		b.disabled = had or not afford
		b.tooltip_text = g["text"]
		b.custom_minimum_size.y = 54
		var hit: bool = h.taste_known and h.taste == g["tag"]
		var line: HBoxContainer = UiKit.row([UiKit.icon(g["icon"], 32), UiKit.grow(UiKit.col([
			UiKit.row([UiKit.fit(g["name"], 17, UiKit.GOLD if hit else UiKit.TEXT if afford else UiKit.FAINT, "strong"), UiKit.cost("gem" if g["currency"] == "gems" else "gold", UiKit.commas(int(g["cost"])), afford)]),
			UiKit.para(g["text"], 13, UiKit.SOFT)], -3))], 10)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 10
		line.offset_right = -12
		line.offset_top = 3
		line.offset_bottom = -3
		(line.get_child(1) as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.grow_to(b, line, 54.0)
		if had:
			line.modulate.a = 0.45
		b.add_child(line)
		grid.add_child(UiKit.grow(b))
	var shelf: VBoxContainer = UiKit.col([grid], 8)
	choice.add_child(UiKit.scroll(UiKit.pad(shelf, 0, 0, 8, 0)))
	if not shut.is_empty():
		shelf.add_child(UiKit.para("Better gifts: %s." % shut[0].to_lower(), 13, UiKit.FAINT))
	_said = UiKit.para("", 15)
	foot.add_child(_said)
	if _shown == "":
		_said.text = "One gift a day. %s has had theirs." % h.given_name() if had else "They will show you whether you got it right."
		_said.add_theme_color_override("font_color", UiKit.FAINT)


func _picture_of(gift_id: String) -> String:
	for g: Dictionary in GameState.session.gift_catalog():
		if g["id"] == gift_id:
			return g["icon"]
	return "gift"


func _give(gift_id: String) -> void:
	var r: Dictionary = GameState.give_gift(hero_id, gift_id)
	if not r["ok"]:
		_said.text = r["reason"]
		_said.add_theme_color_override("font_color", UiKit.RED)
		return
	_shown = r["reaction"]
	Sound.play("chime" if _shown == "loved" else "tap", -4.0)
	_refresh()
	var h: HeroData = GameState.session.hero(hero_id)
	if _plate != null and TurnedHero.can(h):
		_plate.add_child(GivenHands.of(h, _picture_of(gift_id)))
	UiKit.clear(foot)
	var tint: Color = {"loved": UiKit.GOLD, "liked": UiKit.GREEN, "cold": UiKit.FAINT}[_shown]
	var words: VBoxContainer = UiKit.col([UiKit.row([UiKit.label({"loved": "They loved it", "liked": "They liked it", "cold": "They were polite"}[_shown], 24, tint, "title"), UiKit.spacer(),
		UiKit.label("Loyalty +%d" % roundi(float(r["loyalty"])), 15, UiKit.GREEN, "strong")]), UiKit.para(r["line"], 15, UiKit.TEXT)], 3)
	if r["unlocked"] != "":
		var found: String = str(r["unlocked"])
		var name_of: String = found.get_slice(": ", 1)
		var about: String = Traits.text(name_of) if Traits.text(name_of) != "" else str(GiftEngine.table()["taste_lines"].get(name_of, ""))
		words.add_child(UiKit.row([UiKit.icon("eye", 18), UiKit.para("You learned something. %s. %s" % [name_of, about], 15, UiKit.MARK)], 8))
	var said: Control = UiKit.row([UiKit.glyph({"loved": "star", "liked": "check", "cold": "log"}[_shown], 30, tint), UiKit.grow(words)], 12)
	foot.add_child(UiKit.col([UiKit.hairline(), said], 8))
	UiKit.slide_in(said, Vector2(0, 16), 0.25)
