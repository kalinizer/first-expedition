class_name MasterCommandHUD extends Control
## The base screen's frame, and as little of it as can be: strips of ink at the edges, and the island between them. The stores are
## one line at the top, the living stand down the right side, and the foot holds what concerns everybody. The way up the Tower is
## the one red thing. Every other menu is pinned to its place, see PlacePins.

const HANG: Vector2 = Vector2(430, 32)     # the strip of ink the stores stand on
const HEART: float = 27.0                   # half the width of what is in the middle of it
const TRAY: float = 62.0                    # how much of the foot the tray takes
const TRAY_WIDE: float = 516.0
const CELL: float = 78.0
const FEED_TOP: float = 100.0
const SPEECH: Rect2 = Rect2(56, 48, 330, 48)      # where the fairy speaks, two lines at the most

signal open_requested(screen: String)
signal ward_requested(ward: int)
signal person_requested(hero_id: String)
signal officer_asked(action: String, hero_id: String)      # something an officer proposed that has a page of its own
signal place_requested(id: String)
signal event_requested(about: String)      # a hero id or a building: take the camera there

var _day: Label
var _strip_day: DayStrip
var _gold: Label
var _gems: Label
var _food: Label
var _scrap: Label
var _stones: Label
var _beds: Label
var _mind: Label                   # how the living are holding up, and five strokes for it
var _mind_strokes: Control
var _mind_share: float = 1.0
var _place: Label
var _place_card: Control
var _gear: Button
var _touches: Array[Array] = []         # [what is read, the button that takes the touch over it]
var _top_row: Array[Control] = []  # what stands beside each other up there, from left to right
var _stores: Control               # everything that hangs from the top
var _whose_place: Label
var _how_hard: Label
var _seal: Control
var _supper: Button                # only with Salin, and while nobody has sat down yet
var _alerts: Control               # what cannot wait, over the tray
var _goal: Label
var _goal_card: Control
var _asks: Label
var _asks_card: Control
var _tower_note: Label
var _doors_due: bool = false        # a new day, and its side doors are not named yet
var _spoken: String = ""            # the last of it, whole
var _lines: Array[String] = []     # what the fairy still has to say, a sentence or two at a time
var pins: PlacePins
var _orders: Button
var _orders_panel: OrdersPanel
var _tower: Button
var _cluster: Control
var _map: WardMap
var _roster: Roster
var _pinned: PinnedPage
var _aside: bool = false
var _listen: bool = true           # something changed since the fairy last looked for news
var _fairy: Label
var _fairy_card: Control
var _orb: FairyOrb
var _dawn: Button
var _strip: SpeedStrip
var _slowed: Label                 # why the base went back to 1x, for a few seconds
var _slowed_left: float = 0.0
var _feed: EventFeed
var _levy: Button
var _decide: Button
var _undo: Button                  # for a little while after something was arranged. Orders has it all day
var _undo_seen: int = 0            # how many things could be taken back when it was last looked at
var _undo_left: float = 0.0
const UNDO_SHOWN: float = 12.0
var _fairy_left: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	pins = PlacePins.new()              # under everything else, so nothing of the frame is ever covered
	add_child(pins)
	pins.asked.connect(func(id: String) -> void:
		place_requested.emit(id))
	_top()
	_left_dock()
	_thumb_cluster()
	_map = WardMap.new()
	_map.anchor_top = 1.0
	_map.anchor_bottom = 1.0
	_map.offset_left = 10
	_map.offset_right = 10 + _map.custom_minimum_size.x
	_map.offset_top = -10 - _map.custom_minimum_size.y
	_map.offset_bottom = -10
	add_child(_map)
	_map.picked.connect(func(ward: int) -> void: ward_requested.emit(ward))
	_roster = Roster.new()
	_roster.anchor_left = 1.0
	_roster.anchor_right = 1.0
	_roster.anchor_bottom = 1.0
	_roster.offset_left = -Roster.WIDE
	_roster.offset_top = 48
	_roster.offset_bottom = -4
	add_child(_roster)
	UiKit.sided(_roster)
	add_to_group("sided_relay")
	_roster.picked.connect(func(id: String) -> void: person_requested.emit(id))
	_pinned = PinnedPage.new()
	_pinned.anchor_left = 1.0
	_pinned.anchor_right = 1.0
	_pinned.offset_left = -Roster.WIDE - PinnedPage.SIZE.x - 4.0
	_pinned.offset_right = -Roster.WIDE - 4.0
	_pinned.offset_top = 56
	_pinned.offset_bottom = 56 + PinnedPage.SIZE.y
	_pinned.visible = false
	add_child(_pinned)
	UiKit.sided(_pinned)
	_pinned.picked.connect(func(id: String) -> void: person_requested.emit(id))
	_roster.all_asked.connect(func() -> void: open_requested.emit("people"))
	_roster.graves_asked.connect(func() -> void: open_requested.emit("lost"))
	_feed = EventFeed.new()
	_feed.position = Vector2(8, FEED_TOP)
	add_child(_feed)
	_feed.picked.connect(func(about: String) -> void: event_requested.emit(about))
	EventBus.speed_changed.connect(_on_speed)
	EventBus.state_changed.connect(refresh)
	EventBus.lobby_note.connect(_on_note)
	EventBus.day_started.connect(func(_day: int) -> void:
		_doors_due = true
		if GameState.session != null and Today.words(GameState.session) != "":
			say(Today.words(GameState.session), "good"))
	resized.connect(_make_room)
	refresh()
	if UiKit.left_handed:
		resided.call_deferred()


## Left: which world, and what time it is there. Middle: what you own. Right: where you stand among the others.
func _top() -> void:
	_stores = Control.new()
	_stores.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stores)
	_stores.draw.connect(func() -> void:                               # as long as what stands on it
		var from: float = _top_row[1].position.x - 18.0
		PageGround.strip(_stores, Rect2(from, 0, _top_row[3].position.x + _top_row[3].size.x + 18.0 - from, HANG.y), 0.82))
	draw.connect(func() -> void:
		PageGround.strip(self, Rect2(-20, 0, _seal.position.x + _seal.size.x + 36.0, 44), 0.72)
		if _place_card.visible:
			PageGround.strip(self, Rect2(_place_card.position.x - 16.0, 0, size.x - _place_card.position.x + 40.0, 40), 0.72))      # by day pale stairs lie behind them
	_day = UiKit.label("", 15, UiKit.MARK, "mono")
	_gold = UiKit.label("", 15, UiKit.TEXT, "mono")
	_gems = UiKit.label("", 15, UiKit.TEXT, "mono")
	_food = UiKit.label("", 15, UiKit.TEXT, "mono")
	_scrap = UiKit.label("", 15, UiKit.TEXT, "mono")
	_stones = UiKit.label("", 15, UiKit.TEXT, "mono")
	_beds = UiKit.label("", 15, UiKit.TEXT, "mono")
	var left: HBoxContainer = UiKit.row([], 13)
	for k: Array in [["gold", _gold], ["gem", _gems], ["ration", _food]]:
		left.add_child(UiKit.row([UiKit.icon(k[0], 16), k[1]], 4))
	var right: HBoxContainer = UiKit.row([], 13)
	for k: Array in [["scrap", _scrap], ["stone", _stones]]:
		right.add_child(UiKit.row([UiKit.icon(k[0], 16), k[1]], 4))
	right.add_child(UiKit.row([UiKit.glyph("bed", 18, UiKit.SOFT), _beds], 4))
	for side: Array in [[left, -1.0], [right, 1.0]]:
		var c: HBoxContainer = side[0]
		c.anchor_left = 0.5
		c.anchor_right = 0.5
		c.offset_left = side[1] * HEART
		c.offset_right = side[1] * HEART
		c.offset_top = 6
		c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if side[1] < 0.0 else Control.GROW_DIRECTION_END
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stores.add_child(c)
	_mind = UiKit.label("Sanity", 13, UiKit.SOFT, "title")
	_mind.visible = false                    # the eye and its strokes say it. The word is for whoever cannot see them
	_mind_strokes = Control.new()
	_mind_strokes.custom_minimum_size = Vector2(44, 5)
	_mind_strokes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mind_strokes.draw.connect(func() -> void:
		for i: int in 5:
			var on: bool = _mind_share * 5.0 > i + 0.5
			_mind_strokes.draw_line(Vector2(i * 9.0 + 1.0, 2.5), Vector2(i * 9.0 + 7.0, 1.5), _mind_color() if on else Color(UiKit.FAINT, 0.35), 2.0, true))
	var eye: TextureRect = UiKit.glyph("eye", 19, UiKit.TEXT)
	for c: Control in [_mind, eye, _mind_strokes]:
		c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var heart: VBoxContainer = UiKit.col([_mind, eye, _mind_strokes], 0)
	heart.anchor_left = 0.5
	heart.anchor_right = 0.5
	heart.offset_left = -HEART + 5.0
	heart.offset_right = HEART - 5.0
	heart.offset_top = 3
	heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stores.add_child(heart)
	var s: GameSession = GameState.session
	_whose_place = UiKit.label("", 17, UiKit.TEXT, "title")
	_how_hard = UiKit.label("", 13, UiKit.SOFT)
	_seal = UiKit.col([_whose_place, UiKit.row([_day, _how_hard], 7)], -3)
	_name_place()
	_seal.position = Vector2(14, 4)
	add_child(_seal)
	_strip_day = DayStrip.new()
	_strip_day.position = Vector2(14, 0)
	_strip_day.tapped.connect(func() -> void: open_requested.emit("home"))
	add_child(_strip_day)
	add_to_group("fairy_voice")
	_place = UiKit.label("", 15, UiKit.GOLD, "mono")
	_place_card = UiKit.row([UiKit.glyph("rank", 18, UiKit.GOLD), _place], 4)
	_gear = UiKit.sign_button("gear", "Settings", func() -> void: open_requested.emit("settings"), 20.0)
	_gear.anchor_left = 1.0
	_gear.anchor_right = 1.0
	_gear.offset_left = -UiKit.TOUCH
	_gear.offset_bottom = UiKit.TOUCH
	_place_card.anchor_left = 1.0
	_place_card.anchor_right = 1.0
	_place_card.offset_left = -UiKit.TOUCH - 4.0
	_place_card.offset_right = -UiKit.TOUCH - 4.0
	_place_card.offset_top = 13
	_place_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_place_card)
	add_child(_gear)
	_top_row = [_seal, left, heart, right, _place_card, _gear]
	for c: Control in _top_row:
		c.item_rect_changed.connect(_stores.queue_redraw)
		c.item_rect_changed.connect(queue_redraw)
	# The words are thinner than a fingertip, so what takes the touch is larger than they are
	_hot(_seal, func() -> void: open_requested.emit("home"))
	_strip_day.move_to_front()               # over it: a tap goes on to the same page, a drag is the day
	_hot(_place_card, func() -> void: open_requested.emit("ranking"))
	_hot(heart, func() -> void: open_requested.emit("people"))


func _mind_color() -> Color:
	return UiKit.RED if _mind_share < 0.4 else UiKit.VIOLET if _mind_share < 0.7 else UiKit.TEXT


func _hot(over: Control, on_press: Callable) -> void:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(on_press)
	add_child(b)
	_touches.append([over, b])
	var fit: Callable = _fit_touch.bind(over, b)
	over.resized.connect(fit)
	over.item_rect_changed.connect(fit)
	over.visibility_changed.connect(fit)
	if not resized.is_connected(_fit_touches):
		resized.connect(_fit_touches)
	fit.call_deferred()


func _fit_touches() -> void:
	for t: Array in _touches:
		_fit_touch(t[0], t[1])


## A method and no lambda: a deferred call to a method is dropped when the screen is gone by then, a lambda complains.
func _fit_touch(over: Control, b: Button) -> void:
	var wide: float = maxf(over.size.x + 8.0, UiKit.TOUCH)
	b.size = Vector2(wide, UiKit.TOUCH)
	b.position = Vector2(clampf(over.global_position.x - global_position.x + over.size.x / 2.0 - wide / 2.0, 0.0, maxf(0.0, size.x - wide)), 0)
	b.visible = over.is_visible_in_tree()


## The name of the base and how hard its world is. Both can change while the screen stands.
func _name_place() -> void:
	var s: GameSession = GameState.session
	_whose_place.text = Tables.word("settlement") if s == null else HomeDimension.place(s) if s.one_world else "%s #%04d" % [HomeDimension.place(s), int(s.home["dimension"])]
	_how_hard.text = _rank()
	_how_hard.add_theme_color_override("font_color", {"Hardcore": UiKit.GOLD, "Unmeasurable": UiKit.RED}.get(s.difficulty if s != null and s.rank_known() else "", UiKit.SOFT))


func _rank() -> String:
	var s: GameSession = GameState.session
	return WorldRank.shown(s) if s != null else ""


## The fairy and one caption beside her. It is a subtitle, not a window: a few short lines on a shade that
## runs out to the right, and whatever is longer comes after it.
func _left_dock() -> void:
	_orb = FairyOrb.new()
	_orb.position = Vector2(6, 48)
	add_child(_orb)
	_orb.pressed.connect(func() -> void:
		if not _next_line():
			say(_advice()))
	_fairy = UiKit.para("", 15, UiKit.TEXT)
	_fairy.max_lines_visible = 2
	_fairy.add_theme_constant_override("line_spacing", -1)
	_fairy.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fairy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fairy_card = _caption(_fairy, SPEECH.size.x, SPEECH.size.y)
	_fairy_card.position = SPEECH.position
	_goal = UiKit.label("", 15, UiKit.TEXT, "strong")
	_goal_card = _caption(UiKit.row([UiKit.glyph("next", 14, UiKit.MARK), _goal], 5), 300, 28)
	_goal_card.position = Vector2(56, 58)
	_asks = UiKit.label("", 13, UiKit.SOFT)            # under what to do next, quietly, what nobody can tell you
	_asks_card = _caption(_asks, 268, 24)
	_asks.position.x = 35
	move_child(_orb, -1)


func _toggle_orders() -> void:
	if _orders_panel != null:
		_orders_panel.queue_free()
		_orders_panel = null
		_show_goal()
		return
	_orders_panel = OrdersPanel.new()
	_orders_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_orders_panel.offset_bottom = -TRAY - 8.0
	_orders_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_orders_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_orders_panel)
	_orders_panel.spoken.connect(func(text: String, tone: String) -> void: say(text, tone))
	_orders_panel.asked.connect(func(action: String, id: String) -> void: officer_asked.emit(action, id))
	_orders_panel.house_requested.connect(func() -> void:
		_toggle_orders()
		open_requested.emit("house"))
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
		var dark: Color = Color(UiKit.SLATE, 0.82)
		var none: Color = Color(UiKit.SLATE, 0.0)
		var x: float = wide * 0.72
		if UiKit.left_handed:
			c.draw_set_transform(Vector2(wide, 0), 0.0, Vector2(-1, 1))       # the shade runs out toward the middle of the screen
		c.draw_polygon(PackedVector2Array([Vector2(tall * PageGround.LEAN, 0), Vector2(x, 0), Vector2(x, tall), Vector2(0, tall)]), PackedColorArray([dark]))
		c.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(wide, 0), Vector2(wide, tall), Vector2(x, tall)]), PackedColorArray([dark, none, none, dark])))
	words.position = Vector2(16, 0)
	words.size = Vector2(wide - 40, tall)
	c.add_child(words)
	add_child(c)
	return c


func _thumb_cluster() -> void:
	_tower = UiKit.tile("tower", "", "", func() -> void: open_requested.emit("expedition"), CELL)      # as large as the other two: only its sign is red
	var face: VBoxContainer = _tower.get_child(0)
	_tower_note = face.get_child(1)
	_tower.accessibility_name = "Tower Expedition"
	var name_of: Label = UiKit.label("Tower Expedition")
	name_of.visible = false
	_tower.add_child(name_of)
	_orders = UiKit.tile("hand", "Orders", "", _toggle_orders, CELL)
	_strip = SpeedStrip.new()
	_dawn = UiKit.tile("dawn", "Skip shift", "", func() -> void: open_requested.emit("dawn"), 60.0)      # small: watching is the way to spend a day
	_dawn.accessibility_name = "Skip shift: wait until dawn"
	var until: Label = UiKit.label("Wait until dawn")
	until.visible = false
	_dawn.add_child(until)
	_slowed = UiKit.label("", 13, UiKit.MARK, "strong")
	_slowed.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.95))
	_slowed.add_theme_constant_override("outline_size", 7)
	_slowed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slowed.visible = false
	_levy = UiKit.button("Emergency levy", "gold", func() -> void: open_requested.emit("levy"), "alert")
	_decide = UiKit.button("They are waiting", "gold", func() -> void: open_requested.emit("decision"), "person")
	for b: Button in [_orders, _dawn]:              # cells of the tray, without edges of their own
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", UiKit.box(Color(UiKit.TEXT, 0.07), UiKit.LINE, 0, 0.0, 0))
		b.add_theme_stylebox_override("pressed", UiKit.box(Color(UiKit.TEXT, 0.14), UiKit.LINE, 0, 0.0, 0))
	var tray: PanelContainer = PanelContainer.new()
	var ground: StyleBoxEmpty = UiKit.bare(0.0)
	ground.content_margin_left = 10
	ground.content_margin_right = 10
	tray.add_theme_stylebox_override("panel", ground)
	tray.add_child(UiKit.row([_orders, _tower, _strip, _dawn], 3))
	tray.draw.connect(func() -> void: PageGround.strip(tray, Rect2(Vector2(0, 5), tray.size - Vector2(0, 9)), 0.66))
	_supper = UiKit.button(TableOverlay.words()["open"], "gold", func() -> void: open_requested.emit("table"), "pot")
	_undo = UiKit.button("Undo", "", _take_back, "again")
	HeldName.on(_undo, _last_three)
	_undo.visible = false
	_alerts = UiKit.row([_levy, _decide, _supper, _undo], 8)
	(_alerts as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var c: VBoxContainer = UiKit.col([_alerts, _slowed, tray], 6)
	c.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_bottom = -8
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_cluster = c


## The way up is the one red thing on this screen, as long as the door will open.
func _red(open: bool) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var dress: StyleBox = StyleBoxEmpty.new()
		if open:
			dress = Slab.of(UiKit.EMBER if state == "normal" else UiKit.EMBER.lightened(0.10) if state == "hover" else UiKit.EMBER.darkened(0.25))
		_tower.add_theme_stylebox_override(state, dress)
	((_tower.get_child(0) as Control).get_child(0) as TextureRect).self_modulate = Color("100a0b") if open else UiKit.SOFT
	_tower_note.add_theme_color_override("font_color", Color("100a0b") if open else UiKit.TEXT)


## Held: what the next presses would take back, the nearest first.
func _last_three() -> Control:
	var rows: Array = [UiKit.label("Taken back one by one", 15, UiKit.SOFT)]
	for what: String in Undo.last(GameState.session, 3):
		rows.append(UiKit.label("%d. %s" % [rows.size(), what.left(1).to_upper() + what.substr(1)], 15, UiKit.TEXT, "strong"))
	return UiKit.col(rows, 3)


func _take_back() -> void:
	var r: Dictionary = GameState.undo()
	say("Taken back: %s." % r["what"] if r["ok"] else str(r["reason"]) + ".", "plain")
	_undo_left = UNDO_SHOWN if r["ok"] else 0.0
	refresh()


## While the dossier is open the bottom buttons step aside, so nothing is half covered.
func step_aside(on: bool) -> void:
	_aside = on
	if on and _orders_panel != null:
		_toggle_orders()
	_stores.visible = not on                  # a page beside them would cut them in half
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
	HandLine.tell(_gold, UiKit.commas(s.citadel.gold), s.citadel.gold)
	HandLine.tell(_gems, UiKit.commas(s.citadel.gems), s.citadel.gems)
	HandLine.tell(_food, str(int(s.citadel.rations)), s.citadel.rations, 3.0)
	_food.add_theme_color_override("font_color", UiKit.RED if s.citadel.rations < s.heroes.size() else UiKit.TEXT)
	HandLine.tell(_scrap, str(s.citadel.scrap), s.citadel.scrap)
	HandLine.tell(_stones, str(s.citadel.stones), s.citadel.stones)
	_pinned.refresh(s)
	_pinned.visible = _pinned.visible and not _aside
	_name_place()
	_beds.text = "%d/%d" % [s.sleepers(), s.citadel.housing_cap()]
	_beds.add_theme_color_override("font_color", UiKit.RED if s.overcrowded() else UiKit.GOLD if s.beds_left() == 0 else UiKit.TEXT)
	_levy.visible = s.levy_available()
	_decide.visible = not s.decision.is_empty()
	_supper.visible = SupperTable.problem(s) == "" and SupperTable.worth_it(s)
	var logged: int = s.undo_log.size()
	if logged > _undo_seen:
		_undo_left = UNDO_SHOWN
	_undo_seen = logged
	_undo.visible = _undo_left > 0.0 and Undo.next(s) != ""
	_alerts.visible = _levy.visible or _decide.visible or _supper.visible or _undo.visible
	_mind_share = 1.0
	for h: HeroData in s.heroes:
		_mind_share -= (1.0 - h.sanity / 100.0) / s.heroes.size()
	_mind.add_theme_color_override("font_color", UiKit.SOFT if _mind_share >= 0.7 else _mind_color())
	_mind_strokes.queue_redraw()
	# On the first day there is one thing to press, and then two. The rest arrives with something to use it on
	var started: bool = Onboarding.been_up(s) or s.heroes.size() >= 5
	_tower.visible = started or not s.heroes.is_empty()
	# Beside a hero's page only the speeds stay, in the middle of what is left of the screen
	_dawn.visible = started and not _aside
	_orders.visible = started and not s.heroes.is_empty() and not _aside
	_tower.visible = _tower.visible and not _aside
	_strip.visible = not s.heroes.is_empty()
	_cluster.offset_left = -size.x * HeroDossierPanel.WIDTH / 2.0 if _aside else 0.0
	_cluster.offset_right = _cluster.offset_left
	_map.visible = started and not _aside                  # three noughts say nothing to somebody new
	_alerts.visible = _alerts.visible and not _aside
	_cluster.visible = _strip.visible or _tower.visible or _alerts.visible
	_feed.refresh(s)
	_strip_day.refresh(s)
	pins.refresh(s)
	_roster.visible = not _aside and not s.heroes.is_empty()
	if not GameState.by_itself:
		_roster.refresh(s)
	elif _roster_in <= 0:                          # the hour struck. The list can wait until the hour is worked out
		_roster_in = 3
	_place_card.visible = Onboarding.revealed(s, "ranking")
	if _place_card.visible:
		for row: Dictionary in s.rankings():
			if row["you"]:
				_place.text = "#%d" % int(row["rank"])
	_listen = true
	_goal.text = Onboarding.goal(s)
	_asks.text = Onboarding.wonder(s)
	# Short words of its own: the session's reason is a sentence, and ran off the edge of the screen
	_red(s.busy() == "")
	_tower_note.text = "Floor %d" % s.highest_open_floor() if s.busy() == "" else "Answer first" if not s.decision.is_empty() else "Sealed"
	_show_goal()


func _show_goal() -> void:
	# One voice at a time: while she speaks the goal waits, and what she says is not written under it once more
	var asked: bool = GameState.session != null and not GameState.session.decision.is_empty()
	_goal_card.visible = _goal.text != "" and not _aside and _orders_panel == null and not _fairy_card.visible and not asked
	_feed.visible = not _aside and _orders_panel == null and not (_fairy_card.visible and _feed.newest() == _spoken)
	_asks_card.visible = _goal_card.visible and _asks.text != "" and not _fairy_card.visible
	_asks_card.position = _goal_card.position + Vector2(0, 28)
	_make_room()


## Where pins may stand, and what they have to go round.
func _make_room() -> void:
	var wide: float = size.x - (Roster.WIDE if _roster.visible else 0.0)
	var from: float = Roster.WIDE if UiKit.left_handed and _roster.visible else 0.0
	pins.visible = not _aside and _orders_panel == null
	var high: float = _map.custom_minimum_size.y              # where the tray reaches as far as the map, the map stands on it
	var under: float = 10.0 if size.x / 2.0 - TRAY_WIDE / 2.0 > 10.0 + _map.custom_minimum_size.x else TRAY + 12.0
	var row: float = EventFeed.ROW + 2.0
	var room: float = size.y - FEED_TOP - under - 4.0
	var beside: bool = room - high < row * 2.0         # on a low screen it would leave the news one line: then it stands next to them
	var map_x: float = 10.0 + (EventFeed.WIDE if beside else 0.0)
	var map_wide: float = _map.custom_minimum_size.x
	_map.anchor_left = 1.0 if UiKit.left_handed else 0.0
	_map.anchor_right = _map.anchor_left
	_map.offset_left = -map_x - map_wide if UiKit.left_handed else map_x
	_map.offset_right = _map.offset_left + map_wide
	_map.offset_bottom = -under
	_map.offset_top = -under - high
	_sides()
	pins.room = Rect2(from + (4.0 if UiKit.left_handed else 8.0), 48, wide - 12, size.y - 48 - 10)
	var tall: float = TRAY + (56.0 if _alerts.visible else 0.0)
	pins.taken = [Rect2(UiKit.across(0, 60, size.x), 48, 60, 54), Rect2(UiKit.across(map_x, map_wide, size.x), _map.offset_top + size.y, map_wide, _map.custom_minimum_size.y),
		Rect2(size.x / 2.0 - TRAY_WIDE / 2.0, size.y - tall, TRAY_WIDE, tall)]
	# The room for her lines is kept whether she is speaking or not, or every pin would move each time she does
	pins.taken.append(Rect2(UiKit.across(SPEECH.position.x, SPEECH.size.x * 0.85, size.x), SPEECH.position.y, SPEECH.size.x * 0.85, SPEECH.size.y))
	_feed.most = clampi(int((room if beside else room - high) / row), 1, 3)
	pins.taken.append(Rect2(UiKit.across(8, EventFeed.WIDE, size.x), FEED_TOP, EventFeed.WIDE, EventFeed.ROW))      # opened, it lies over them for as long as somebody reads
	pins.unsettle()


## What has a place and no anchors: the fairy, what she says, the next step and the news. With "Left-handed" on the column of
## the living stands on the left, so all of these stand on the right, and the tray reads the other way round.
func _sides() -> void:
	_orb.position.x = UiKit.across(6.0, 52.0, size.x)
	_fairy_card.position.x = UiKit.across(SPEECH.position.x, SPEECH.size.x, size.x)
	_goal_card.position.x = UiKit.across(56.0, _goal_card.size.x, size.x)
	_asks_card.position.x = UiKit.across(56.0, _asks_card.size.x, size.x)
	_feed.position.x = UiKit.across(8.0, EventFeed.WIDE, size.x)
	_feed.custom_minimum_size.x = EventFeed.WIDE
	var tray: Array[Control] = [_orders, _tower, _strip, _dawn]
	if UiKit.left_handed:
		tray.reverse()
	var row: Node = _orders.get_parent()
	for i: int in tray.size():
		if tray[i].get_index() != i:
			row.move_child(tray[i], i)


## "Left-handed" was pressed in Settings.
func resided() -> void:
	_fairy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if UiKit.left_handed else HORIZONTAL_ALIGNMENT_LEFT
	_asks.horizontal_alignment = _fairy.horizontal_alignment
	(_goal.get_parent() as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END if UiKit.left_handed else BoxContainer.ALIGNMENT_BEGIN
	for c: Control in [_fairy_card, _goal_card, _asks_card]:
		var words: Control = c.get_child(0)
		words.position.x = UiKit.across(16.0, words.size.x, c.size.x)
		c.queue_redraw()
	_make_room()


var _roster_in: int = 0

func _process(delta: float) -> void:
	HandLine.advance(delta)
	if _roster_in > 0:
		_roster_in -= 1
		if _roster_in == 0 and GameState.session != null:
			_roster.refresh(GameState.session)
	if GameState.session != null:
		_day.text = GameState.session.clock.label()
	if _undo_left > 0.0 and is_visible_in_tree() and not GameState.covered:
		_undo_left -= delta
		if _undo_left <= 0.0:
			refresh()
	if _slowed_left > 0.0:
		_slowed_left -= delta
		_slowed.visible = _slowed_left > 0.0
	if is_visible_in_tree() and not GameState.covered and GameState.session != null and GameState.session.would_greet():
		if GameState.greet()["ok"]:             # the first person's question, as soon as the base is in view again
			open_requested.emit("decision")
	if _fairy_left > 0.0:
		if is_visible_in_tree():                 # what nobody can see is not used up
			_fairy_left -= delta
		if _fairy_left <= 0.0 and not _next_line():
			_fairy_card.visible = false
			_show_goal()
	elif _listen and not _aside and _orders_panel == null and is_visible_in_tree() and GameState.session != null and GameState.session.busy() == "":
		_listen = false
		var news: String = Onboarding.next_news(GameState.session)      # one new thing at a time, once she has finished speaking
		if news != "":
			say(news, "good")
			_listen = true


func say(text: String, tone: String = "plain") -> void:
	_spoken = text
	ReadAloud.say(text)
	_lines = _captions(text)
	_orb.alert(tone)
	_next_line()
	_show_goal()


## Shows the next caption, if there is one.
func _next_line() -> bool:
	if _lines.is_empty() and _doors_due:
		_name_doors()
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


func _on_speed(_speed: int, why: String) -> void:
	_slowed_left = 4.0 if why != "" else 0.0
	_slowed.visible = why != ""
	_slowed.text = "Slowed to 1x: something happened"


## What a dawn writes is not read out line by line: two of them are, once it is through.
func _on_note(text: String, tone: String) -> void:
	if not GameState.session.dawning:
		say(text, tone)


## The side doors are gone by the next one, so they are named when she is through with the rest.
func _name_doors() -> void:
	_doors_due = false
	var doors: String = SideDoors.line(GameState.session) if GameState.session != null else ""
	if doors != "" and _spoken != doors:
		_lines = _captions(doors)


## One useful thing, chosen from what is actually true right now.
## The first thing said when the game is opened: what is new since yesterday, and what waits. One line each, no more.
func opening(first: String) -> String:
	var changed: String = Today.changed(GameState.session)
	return " ".join([first, changed if changed != "" else "Nothing happened that you need to know.", _advice()])


func _advice() -> String:
	var s: GameSession = GameState.session
	if GoingHome.closed(s):
		return str(GoingHome.table()["shut"]) + "."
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
		return ("%s has nothing to do. Press Orders and I will find them something." if s.clock.day() < 4 or s.citadel.officers.has("second") or not Onboarding.revealed(s, "house")
			else "%s has nothing to do. Under Orders you can give somebody the job of seeing to that every morning.") % best_untrained(s)
	if s.floors_cleared == 0:
		return "Floor 1 is goblins. Mostly. Drag from your people to where you want them, and tap the ground for a flare."
	if s.floors_cleared < 3:
		return "Floor %d is open. Two patrols first would not hurt anyone. Well." % (s.floors_cleared + 1)
	var theirs: Array[Dictionary] = OpenEnds.goals(s)      # what somebody here wants goes before what could be built
	if not theirs.is_empty() and (theirs[0]["kind"] != "own" or s.clock.day() % 2 == 0):
		return str(theirs[0]["text"])
	for id: String in ["tactics", "arena", "altar", "workshop", "quarters", "gifts"]:
		if not s.citadel.built(id) and s.citadel.gold >= s.build_cost(id):
			return "We have the gold for the %s. The plot is on the ground there, if you want it." % CitadelState.rows()[id]["name"]
	if s.floors_cleared < TowerGenerator.top_floor():
		return "Floor %d is open. They have been up there longer than we have been down here." % (s.floors_cleared + 1)
	return str(s.home["fairy_lines"]["idle"])


static func best_untrained(s: GameSession) -> String:
	for h: HeroData in s.heroes:
		if h.station == "barracks" and h.persistent_injuries.is_empty():
			return h.given_name()
	return ""
