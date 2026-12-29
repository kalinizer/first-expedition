class_name MasterCommandHUD extends Control
## The base screen's frame: a thin bar on top, the fairy on the left, three big buttons by the thumb.

signal open_requested(screen: String)
signal ward_requested(ward: int)
signal person_requested(hero_id: String)

var _day: Label
var _gold: Label
var _gems: Label
var _food: Label
var _scrap: Label
var _stones: Label
var _beds: Label
var _beds_card: Control
var _place: Label
var _place_card: Control
var _seal: Control
var _goal: Label
var _goal_card: Control
var _tower_note: Label
var _lines: Array[String] = []     # what the fairy still has to say, a sentence or two at a time
var _archive: Button
var _people: Button
var _orders: Button
var _orders_panel: OrdersPanel
var _hurt: Control                  # how many are hurt, on the corner of People
var _left_tiles: HBoxContainer
var _build: Button
var _tower: Button
var _plaza: Button
var _cluster: Control
var _map: WardMap
var _roster: Roster
var _aside: bool = false
var _listen: bool = true           # something changed since the fairy last looked for news
var _fairy: Label
var _fairy_card: Control
var _orb: FairyOrb
var _dawn: Button
var _levy: Button
var _decide: Button
var _fairy_left: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_top_bar()
	_left_dock()
	_thumb_cluster()
	_map = WardMap.new()
	_map.anchor_left = 1.0
	_map.anchor_right = 1.0
	_map.offset_left = -_map.custom_minimum_size.x - 10 - Roster.WIDE
	_map.offset_right = -10 - Roster.WIDE
	_map.offset_top = 46
	_map.offset_bottom = 46 + _map.custom_minimum_size.y
	add_child(_map)
	_map.picked.connect(func(ward: int) -> void: ward_requested.emit(ward))
	_roster = Roster.new()
	_roster.anchor_left = 1.0
	_roster.anchor_right = 1.0
	_roster.anchor_bottom = 1.0
	_roster.offset_left = -Roster.WIDE
	_roster.offset_top = 36
	_roster.offset_bottom = -88               # the button to the Tower stands under it
	add_child(_roster)
	_roster.picked.connect(func(id: String) -> void: person_requested.emit(id))
	_roster.graves_asked.connect(func() -> void: open_requested.emit("lost"))
	EventBus.state_changed.connect(refresh)
	EventBus.lobby_note.connect(_on_note)
	refresh()


## Left: who you are, which world, what time it is. Right: what you own and where you stand.
func _top_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.92), UiKit.LINE, 0, 14.0)
	s.set_border_width_all(0)
	s.border_width_bottom = 1
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", s)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = 36
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	_day = UiKit.label("", 17, UiKit.MARK, "mono")
	_gold = UiKit.label("", 17, UiKit.TEXT, "mono")
	_gems = UiKit.label("", 17, UiKit.TEXT, "mono")
	_food = UiKit.label("", 17, UiKit.TEXT, "mono")
	_scrap = UiKit.label("", 17, UiKit.TEXT, "mono")
	_stones = UiKit.label("", 17, UiKit.TEXT, "mono")
	_beds = UiKit.label("", 17, UiKit.TEXT, "mono")
	_beds_card = UiKit.row([UiKit.glyph("bed", 18, UiKit.SOFT), _beds], 5)
	_place = UiKit.label("", 17, UiKit.GOLD, "mono")
	_place_card = UiKit.row([UiKit.glyph("rank", 18, UiKit.GOLD), _place], 4)
	var hard: Color = {"Hardcore": UiKit.GOLD, "Unmeasurable": UiKit.RED}.get(GameState.session.difficulty if GameState.session != null else "", UiKit.FAINT)
	_seal = UiKit.row([UiKit.label("%s #%04d" % [HomeDimension.place(GameState.session) if GameState.session != null else Tables.word("settlement"), int(GameState.session.home["dimension"]) if GameState.session != null else 0], 17, UiKit.TEXT, "title"),
		UiKit.label(_rank(), 15, hard)], 7)
	bar.add_child(UiKit.row([_seal, _day, UiKit.spacer(),
		UiKit.row([UiKit.icon("gold", 16), _gold], 5), UiKit.row([UiKit.icon("gem", 16), _gems], 5),
		UiKit.row([UiKit.icon("ration", 16), _food], 5), UiKit.row([UiKit.icon("scrap", 16), _scrap], 5),
		UiKit.row([UiKit.icon("stone", 16), _stones], 5), _bar_gap(), _beds_card, _place_card], 14))
	# The words are thinner than a fingertip, so the part that takes the touch hangs below the bar
	_hot(_seal, func() -> void: open_requested.emit("home"))
	_hot(_place_card, func() -> void: open_requested.emit("ranking"))


func _hot(over: Control, on_press: Callable) -> void:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(on_press)
	add_child(b)
	var fit: Callable = func() -> void:
		var wide: float = maxf(over.size.x + 8.0, UiKit.TOUCH)
		b.size = Vector2(wide, UiKit.TOUCH)
		b.position = Vector2(clampf(over.global_position.x - global_position.x + over.size.x / 2.0 - wide / 2.0, 0.0, maxf(0.0, size.x - wide)), 0)
		b.visible = over.is_visible_in_tree()
	over.resized.connect(fit)
	over.item_rect_changed.connect(fit)
	over.visibility_changed.connect(fit)
	resized.connect(fit)
	fit.call_deferred()


func _rank() -> String:
	var s: GameSession = GameState.session
	return "??? " + Tables.word("unmeasurable_label") if s != null and s.difficulty == "Unmeasurable" else s.difficulty if s != null else ""


## A short upright hairline between what you own and where you stand.
func _bar_gap() -> Control:
	var r: ColorRect = UiKit.hairline(true)
	r.custom_minimum_size = Vector2(1, 16)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## The fairy and one caption beside her. It is a subtitle, not a window: two short lines on a shade that
## runs out to the right, and whatever is longer comes after it.
func _left_dock() -> void:
	_orb = FairyOrb.new()
	_orb.position = Vector2(12, 46)
	add_child(_orb)
	_orb.pressed.connect(func() -> void:
		if not _next_line():
			say(_advice()))
	_fairy = UiKit.para("", 15, UiKit.TEXT)
	_fairy.max_lines_visible = 2
	_fairy.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fairy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fairy_card = _caption(_fairy, 330, 46)
	_fairy_card.position = Vector2(58, 49)
	_goal = UiKit.label("", 15, UiKit.TEXT, "strong")
	_goal_card = _caption(UiKit.row([UiKit.glyph("next", 14, UiKit.MARK), _goal], 5), 270, 28)
	_goal_card.position = Vector2(58, 58)
	move_child(_orb, -1)
	_archive = UiKit.tile("archive", "Archive", "", func() -> void: open_requested.emit("archive"), 62, true)
	_people = UiKit.tile("person", "People", "", func() -> void: open_requested.emit("people"), 62, true)
	_hurt = PanelContainer.new()
	_hurt.add_theme_stylebox_override("panel", UiKit.box(Color("b03420"), Color(0, 0, 0, 0), 0, 5.0, 0))
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt.add_child(UiKit.label("", 13, Color.WHITE, "mono"))
	_hurt.anchor_left = 1.0
	_hurt.anchor_right = 1.0
	_hurt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_people.add_child(_hurt)
	_orders = UiKit.tile("hand", "Orders", "", _toggle_orders, 62, true)
	_left_tiles = UiKit.row([_people, _orders, _archive], 8)
	_left_tiles.anchor_top = 1.0
	_left_tiles.anchor_bottom = 1.0
	_left_tiles.offset_left = 12
	_left_tiles.offset_bottom = -12
	_left_tiles.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_left_tiles)


func _toggle_orders() -> void:
	if _orders_panel != null:
		_orders_panel.queue_free()
		_orders_panel = null
		_show_goal()
		return
	_orders_panel = OrdersPanel.new()
	_orders_panel.anchor_top = 1.0
	_orders_panel.anchor_bottom = 1.0
	_orders_panel.offset_left = 12
	_orders_panel.offset_bottom = -84
	_orders_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_orders_panel)
	_orders_panel.spoken.connect(func(text: String, tone: String) -> void: say(text, tone))
	_orders_panel.finished.connect(func() -> void:
		if _orders_panel != null:
			_toggle_orders())
	UiKit.slide_in(_orders_panel, Vector2(0, 14), 0.16)
	_show_goal()


func _caption(words: Control, wide: float, tall: float) -> Control:
	var c: Control = Control.new()
	c.size = Vector2(wide, tall)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	c.draw.connect(func() -> void:
		var dark: Color = Color(UiKit.SLATE, 0.9)
		var none: Color = Color(UiKit.SLATE, 0.0)
		var x: float = wide * 0.72
		c.draw_rect(Rect2(0, 0, x, tall), dark)
		c.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(wide, 0), Vector2(wide, tall), Vector2(x, tall)]), PackedColorArray([dark, none, none, dark])))
	words.position = Vector2(16, 0)
	words.size = Vector2(wide - 40, tall)
	c.add_child(words)
	add_child(c)
	return c


func _thumb_cluster() -> void:
	_tower = UiKit.button("", "main", func() -> void: open_requested.emit("expedition"))
	_tower.custom_minimum_size = Vector2(214, 64)
	_tower_note = UiKit.label("", 15, Color(UiKit.SLATE, 0.8), "strong")
	var words: VBoxContainer = UiKit.col([UiKit.label("Tower Expedition", 20, UiKit.SLATE, "title"), _tower_note], -4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var face: HBoxContainer = UiKit.row([UiKit.glyph("tower", 36, UiKit.SLATE), words], 9)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 14
	_tower.add_child(face)
	_plaza = UiKit.tile("summon", "Summoning Plaza", "", func() -> void: open_requested.emit("summon"), 100, true)
	_build = UiKit.tile("build", "Build", "", func() -> void: open_requested.emit("build"), 62, true)
	_dawn = UiKit.tile("dawn", "Wait until dawn", "", func() -> void: open_requested.emit("dawn"), 92, true)
	_levy = UiKit.button("Emergency levy", "gold", func() -> void: open_requested.emit("levy"), "alert")
	_decide = UiKit.button("They are waiting", "gold", func() -> void: open_requested.emit("decision"), "person")
	var c: VBoxContainer = UiKit.col([UiKit.row([_levy, _decide], 8), UiKit.row([_dawn, _build, _plaza, _tower], 8)], 8)
	(c.get_child(0) as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	(c.get_child(1) as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	for b: Button in [_plaza, _build, _dawn]:
		b.size_flags_vertical = Control.SIZE_SHRINK_END
	c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_right = -12
	c.offset_bottom = -12
	add_child(c)
	_cluster = c


## While the dossier is open the bottom buttons step aside, so nothing is half covered.
func step_aside(on: bool) -> void:
	_aside = on
	if on and _orders_panel != null:
		_toggle_orders()
	_cluster.visible = not on
	_map.visible = not on
	_roster.visible = not on and GameState.session != null and not GameState.session.heroes.is_empty()
	if on:
		_fairy_card.visible = false
	refresh()


## Where the camera is. Main says so every frame; the map only redraws when it changes.
func show_ward(ward: int) -> void:
	var s: GameSession = GameState.session
	if s == null:
		return
	var counts: Array[int] = [0, 0, 0]
	for h: HeroData in s.heroes:
		counts[clampi(h.terrace, 1, 3) - 1] += 1
	_map.show_state(ward, counts)


func refresh() -> void:
	var s: GameSession = GameState.session
	if s == null or _gold == null:
		return
	_gold.text = UiKit.commas(s.citadel.gold)
	_gems.text = UiKit.commas(s.citadel.gems)
	_food.text = str(int(s.citadel.rations))
	_food.add_theme_color_override("font_color", UiKit.RED if s.citadel.rations < s.heroes.size() else UiKit.TEXT)
	_scrap.text = str(s.citadel.scrap)
	_stones.text = str(s.citadel.stones)
	_beds.text = "%d/%d" % [s.heroes.size(), s.citadel.housing_cap()]
	_beds.add_theme_color_override("font_color", UiKit.RED if s.overcrowded() else UiKit.GOLD if s.beds_left() == 0 else UiKit.TEXT)
	_levy.visible = s.levy_available()
	_decide.visible = not s.decision.is_empty()
	_roster.offset_bottom = -88.0 - (56.0 if _levy.visible or _decide.visible else 0.0)      # and the row above it, when there is one
	# On the first day there is one thing to press, and then two. The rest arrives with something to use it on
	var started: bool = Onboarding.been_up(s) or s.heroes.size() >= 5
	_tower.visible = started or not s.heroes.is_empty()
	_build.visible = started
	_dawn.visible = started
	_archive.visible = started
	_people.visible = not s.heroes.is_empty()
	_orders.visible = started and not s.heroes.is_empty()
	_left_tiles.visible = not _aside
	_roster.visible = not _aside and not s.heroes.is_empty()
	_roster.refresh(s)
	var hurt: int = s.heroes.filter(WoundTag.hurt).size()
	_hurt.visible = hurt > 0
	(_hurt.get_child(0) as Label).text = str(hurt)
	_place_card.visible = Onboarding.revealed(s, "ranking")
	if _place_card.visible:
		for row: Dictionary in s.rankings():
			if row["you"]:
				_place.text = "#%d" % int(row["rank"])
	_listen = true
	_goal.text = Onboarding.goal(s)
	# Short words of its own: the session's reason is a sentence, and ran off the edge of the screen
	_tower_note.text = "Floor %d" % s.highest_open_floor() if s.busy() == "" else "Answer them first" if not s.decision.is_empty() else "Chamber sealed"
	_show_goal()


func _show_goal() -> void:
	_goal_card.visible = _goal.text != "" and not _aside and _orders_panel == null
	_goal_card.position.y = 98.0 if _fairy_card.visible else 58.0


func _process(delta: float) -> void:
	if GameState.session != null:
		_day.text = GameState.session.clock.label()
	if _fairy_left > 0.0:
		_fairy_left -= delta
		if _fairy_left <= 0.0 and not _next_line():
			_fairy_card.visible = false
			_show_goal()
	elif _listen and not _aside and is_visible_in_tree() and GameState.session != null and GameState.session.busy() == "":
		_listen = false
		var news: String = Onboarding.next_news(GameState.session)      # one new thing at a time, once she has finished speaking
		if news != "":
			say(news, "good")
			_listen = true


func say(text: String, tone: String = "plain") -> void:
	_lines = _captions(text)
	_orb.alert(tone)
	_next_line()
	_show_goal()


## Shows the next caption, if there is one.
func _next_line() -> bool:
	if _lines.is_empty():
		return false
	_fairy.text = _lines.pop_front()
	_fairy_card.visible = true
	_fairy_left = 1.6 + _fairy.text.length() * 0.05
	UiKit.slide_in(_fairy_card, Vector2(-14, 0), 0.16)
	return true


## Cuts a speech at its full stops into pieces that fit two lines.
static func _captions(text: String) -> Array[String]:
	var out: Array[String] = []
	for part: String in text.replace("? ", "?|").replace(". ", ".|").split("|", false):
		if not out.is_empty() and out[-1].length() + part.length() < 74:
			out[-1] += " " + part
		else:
			out.append(part)
	return out


func _on_note(text: String, tone: String) -> void:
	say(text, tone)


## One useful thing, chosen from what is actually true right now.
func _advice() -> String:
	var s: GameSession = GameState.session
	if s.heroes.is_empty():
		return "The beds are empty, Master. The plaza is lit. Try the Normal banner; it is what we can afford."
	if not s.decision.is_empty():
		return "They are waiting for you to say something about the last expedition."
	if s.citadel.rations < s.heroes.size() * 1.5:
		return "We have about a day of food. Put a cook in the Mess Hall. Orders will do it, or hold someone and drop them there."
	var short: String = Onboarding.shorthanded(s)      # before any talk of the next floor
	if short != "":
		return short + "."
	if s.heroes.size() < 5 and s.citadel.gold >= 1000:
		return "Five go up the Tower together. We have %d." % s.heroes.size()
	for h: HeroData in s.heroes:
		if h.stress >= 80.0:
			return "%s has stopped sleeping. I would leave them home." % h.given_name()
	for h: HeroData in s.heroes:
		if PromotionEngine.problem(h, s.citadel.stones) == "":
			return "%s has gone as far as they can like this. The Chamber would take them. I am only reporting." % h.given_name()
	if best_untrained(s) != "":
		return "%s has nothing to do. Press Orders and I will find them something." % best_untrained(s)
	if s.floors_cleared == 0:
		return "Floor 1 is goblins. Mostly. Drag from your people to where you want them, and tap the ground for a flare."
	if s.floors_cleared < 3:
		return "Floor %d is open. Two patrols first would not hurt anyone. Well." % (s.floors_cleared + 1)
	for id: String in ["tactics", "arena", "altar", "workshop", "quarters", "gifts"]:
		if not s.citadel.built(id) and s.citadel.gold >= s.build_cost(id):
			return "We have the gold for the %s. It is in Build, if you want it." % CitadelState.rows()[id]["name"]
	if s.floors_cleared < TowerGenerator.top_floor():
		return "Floor %d is open. They have been up there longer than we have been down here." % (s.floors_cleared + 1)
	return str(s.home["fairy_lines"]["idle"])


static func best_untrained(s: GameSession) -> String:
	for h: HeroData in s.heroes:
		if h.station == "barracks" and h.persistent_injuries.is_empty():
			return h.given_name()
	return ""
