class_name CombatHUD extends Control
## Boss bar or objective on top, five cards bottom left, Command Energy, orders and the shop bottom right.

const HINT_TOP: float = 48.0           # under the clock; under the boss bar when there is one
const HINT_TOP_BOSS: float = 62.0
const UPRIGHT: float = 400.0           # interface units across when the phone is held upright: five people side by side
const KEYS: float = 92.0               # what the thumb row takes there, as it stands over the people and not beside them

signal settings_requested()

var sim: CombatSimulator
var view: ArenaView
var placing: Dictionary = {}          # the shop item waiting for a place on the ground
var _title: Label
var _clock: Label
var _cards: HBoxContainer
var _right: VBoxContainer
var _arc: CommandBar
var words_lane: HBoxContainer          # over the thumb row, for buttons 48 tall. Empty it takes no room
var _flare: Button
var _evac: Button
var _pause: Button
var _speed: Button                     # three speeds, see GameState.FIGHT_SPEEDS
var _shop: Button
var _tray: ShopTray
var _stance: Button
var _reserve: Button                   # the second squad steps in
var _camp: Button                      # a fire, on open land, with what it risks written on it
var _small_orders: Control               # the row over the big buttons
var _leave: Button                     # something for whoever comes here next
var _leaving: VBoxContainer
var _parley: PanelContainer            # a band that waits for an answer
var _parley_title: Label
var _duel: PanelContainer              # the boss waits for one of them
var _duel_title: Label
var _ground: Button                    # what the land offers just now, and only then
var _question: PanelContainer         # something nobody was told about, and what can be done
var _lead: Button                      # the command given to the one who leads, and taken back
var _hold: Button                      # the order to hold back, and to stop holding back
var _stances: Control                # the other three, while somebody is choosing
var _boss: BossBar
var _edge: Control
var _hint: PanelContainer            # one line on a plate of its own, under the top row
var _hint_text: Label
var _teaching: bool = false          # the first hint of all stays until it has been followed
var _hint_fade: Tween
var _pause_card: Control
var reading: Control                    # what is read off an enemy while a finger rests on them
var _was_paused: bool = false
var _sure_until: int = 0
var _shop_slow: bool = false          # the shop started this slow-mo, so the shop ends it
var _captions: VBoxContainer           # short words for the sounds that matter, on the left edge
var _caption_left: Array[float] = []


var _rooms: LandMap                 # on a floor to explore
var watching: Watching               # what was really on the screen, see Oath
var _salin: SalinHud                # the words, while Salin is on


func _ready() -> void:
	GameState.came_back_to_fight.connect(_toggle_pause)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_edge = Control.new()
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.draw.connect(_draw_edge)
	add_child(_edge)
	_captions = UiKit.col([], 6)
	_captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_captions.anchor_left = 0.0
	_captions.anchor_top = 0.5
	_captions.anchor_right = 0.0
	_captions.anchor_bottom = 0.5
	_captions.offset_left = 12
	_captions.offset_right = 12
	_captions.offset_top = -48
	_captions.offset_bottom = -48
	_captions.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_captions)
	GameState.raid_ticked.connect(_hear_fight)
	_title = UiKit.label("", 20, UiKit.TEXT, "title")
	_title.add_theme_constant_override("line_spacing", -7)
	_clock = UiKit.label("", 30, UiKit.TEXT, "mono")
	for l: Label in [_title, _clock]:
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.85))
	_boss = BossBar.new()
	_pause = UiKit.sign_button("pause", "Pause", _toggle_pause, 24.0)
	for state: String in ["normal", "hover"]:
		_pause.add_theme_stylebox_override(state, UiKit.cut(Color(UiKit.SLATE, 0.82)))
	(_pause.get_child(0) as Control).self_modulate = UiKit.TEXT
	# Anchors go on before a node joins the tree. Afterwards Godot keeps the old size and moves the offsets.
	_title.anchor_right = 0.0
	_title.offset_left = 14
	_title.offset_top = 18
	_clock.anchor_left = 0.5
	_clock.anchor_right = 0.5
	_clock.offset_top = 10
	_clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.anchor_left = 1.0
	_pause.anchor_right = 1.0
	_pause.offset_right = -12
	_pause.offset_top = 8
	_pause.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_speed = UiKit.button("1x", "", func() -> void: GameState.next_fight_speed())
	_speed.custom_minimum_size = Vector2(52, 48)
	_speed.accessibility_name = "Speed of the fight"
	_speed.add_theme_stylebox_override("normal", UiKit.cut(Color(UiKit.SLATE, 0.82)))
	_speed.anchor_left = 1.0
	_speed.anchor_right = 1.0
	_speed.offset_right = -12
	_speed.offset_top = 76
	_speed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_speed)
	_boss.anchor_left = 0.24
	_boss.anchor_right = 0.76
	_boss.offset_top = 8
	for c: Control in [_title, _clock, _pause, _boss]:
		add_child(c)
	_cards = UiKit.row([], 5)
	_cards.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_cards.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cards.offset_left = 12
	_cards.offset_bottom = -12
	add_child(_cards)
	UiKit.sided(_cards)
	_arc = CommandBar.new()
	_flare = UiKit.button("Flare 40", "on", _flare_now, "flare")
	_evac = UiKit.button("Evacuate", "", _evacuate, "exit")
	_shop = UiKit.button("Shop drop", "", _open_shop, "drop")
	for b: Button in [_flare, _evac]:
		b.custom_minimum_size = Vector2(124, 50)
	_shop.custom_minimum_size = Vector2(104, 48)
	_stance = UiKit.button("", "", _choose_stance, "plan")
	_stance.custom_minimum_size = Vector2(104, 48)
	_hold = UiKit.button("Hold back", "", _hold_back, "hand")
	_hold.custom_minimum_size = Vector2(124, 48)
	_hold.size_flags_horizontal = Control.SIZE_SHRINK_END
	_ground = UiKit.button("", "", _use_ground, "flare")
	_ground.custom_minimum_size = Vector2(150, 48)
	_leave = UiKit.button("Leave", "", _choose_leaving, "drop")
	_camp = UiKit.button("Camp", "", _make_camp, "flare")
	_reserve = UiKit.button("Send in %d" % int(Reserve.COST), "", _send_reserve, "person")
	_lead = UiKit.button("", "", _hand_over, "person")
	for b: Button in [_lead, _reserve, _camp, _leave, _ground]:      # only there when they can be used
		b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 104.0)
		b.add_theme_stylebox_override("normal", UiKit.cut(Color(UiKit.SLATE, 0.86)))
		b.visible = false
	_hint_text = UiKit.label("", 15, UiKit.TEXT)
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.90), UiKit.LINE, 0, 11.0, 0))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(_hint_text)
	# Every order is as big as the next, and all of them stand beside the people, not over the field
	var orders: VBoxContainer = UiKit.col([UiKit.row([_hold, _stance, _shop], 4), UiKit.row([_flare, _evac], 4)], 4)
	var foot: HBoxContainer = UiKit.row([orders, _arc], 8)
	foot.size_flags_horizontal = Control.SIZE_SHRINK_END      # it stays where it is when the row above grows
	_right = UiKit.col([_reserve_row(), foot], 6)
	_right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_right.offset_right = -12
	_right.offset_bottom = -12
	add_child(_right)
	UiKit.sided(_right)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_top = HINT_TOP
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.visible = false
	_hint.minimum_size_changed.connect(_hint.reset_size)      # a long line measures itself before it knows how wide it may be, and the plate kept that height
	add_child(_hint)
	FightLook.dress(self)
	for state: String in ["normal", "hover"]:      # a green edge while the charge is there
		var own: StyleBox = _evac.get_theme_stylebox(state).duplicate()
		if own is StyleBoxFlat:
			(own as StyleBoxFlat).border_color = UiKit.GREEN
		_evac.add_theme_stylebox_override(state, own)


func open(simulator: CombatSimulator, arena: ArenaView) -> void:
	sim = simulator
	view = arena
	for u: CombatUnit in sim.units:
		if u.team == 0:
			_card(u)
	_boss.sim = sim
	_boss.visible = sim.bp.mission_mode == "Boss"
	if _boss.visible:            # the bar takes the middle, so the clock moves beside the pause button
		_clock.anchor_left = 1.0
		_clock.anchor_right = 1.0
		_clock.offset_right = -72
		_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_stand()
	get_viewport().size_changed.connect(_stand)
	if Explore.on(sim):
		_rooms = LandMap.new()
		_rooms.sim = sim
		_rooms.view = arena
		_rooms.position = Vector2(14, 48)
		add_child(_rooms)
	if sim.mind.has("salin"):
		_salin = SalinHud.new()
		_salin.hud = self
		add_child(_salin)
		watching = Watching.beside(self)
		add_child(watching)
		_hint.move_to_front()
	_shop.visible = not sim.mock
	_hold.visible = sim.mock_side != "monsters" and sim.night.is_empty()
	_evac.visible = not sim.mock
	_flare.size_flags_vertical = Control.SIZE_SHRINK_END if sim.mock else Control.SIZE_FILL
	_hint.visible = false
	if GameState.session.floors_cleared == 0 and not sim.mock:
		flash_reason("Drag from your people to order them. Tap the ground for a flare.", 40.0)
		_teaching = true
	if sim.mock:
		flash_reason("One try, and it is not your people up there." if GameState.session.mock.has("week") else "A practice fight. Nobody is hurt by it." if sim.mock_side != "monsters" else "You lead the monsters. Drag from them to send them.", 4.0)


## What the overlay must not write over, in screen units: names and tags keep out of these.
func covered() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [_title, _clock, _pause, _speed, _boss, _cards, _right, _tray, _hint, _rooms, _parley, _duel, _evac, _captions]:
		if c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.modulate.a > 0.1 and c.get_global_rect().has_area():
			out.append(c.get_global_rect())
	if _salin != null:
		out.append_array(_salin.covered())
	return out


func _focus(u: CombatUnit) -> void:
	view.pan_offset = Vector3.ZERO
	if u.active():
		view.look_at_unit(u.uid) if view.has_method("look_at_unit") else view.camera.set("goal_focus", ArenaView.to3(u.pos))


## The button drops the flare where it is needed most: on whoever is panicking, or else in the middle of the squad.
## A tap on the ground still puts it exactly there.
func _flare_now() -> void:
	if GameState.paused:
		flash_reason("Resume first")
		return
	var at: Vector2 = _squad_middle()
	var worst: float = 0.0
	for u: CombatUnit in sim.living(0):
		if u.panic > 0.0 and u.fear >= worst:
			worst = u.fear
			at = u.pos
	var r: Dictionary = GameState.rally_flare(at)
	if not r["ok"]:
		flash_reason(r["reason"])


func flash_reason(text: String, stay: float = 1.6) -> void:
	_teaching = false
	_hint_text.text = text
	var room: float = get_viewport_rect().size.x - 56.0          # a long line breaks in two and is not cut off
	var wide: float = _hint_text.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _hint_text.get_theme_font_size("font_size")).x
	var long: bool = wide > minf(room, 560.0)
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	_hint_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_text.custom_minimum_size.x = minf(room, 560.0) if long else 0.0
	_hint.reset_size()
	_hint.visible = true
	_hint.modulate.a = 1.0
	if _hint_fade != null:
		_hint_fade.kill()              # an older line must not take the new one with it
	_hint_fade = create_tween()
	_hint_fade.tween_property(_hint, "modulate:a", 0.0, 0.4).set_delay(stay)
	_hint_fade.tween_callback(_hint.hide)


## A card for everybody on the field. Whoever steps in takes the place of the first who has fallen.
func _card(u: CombatUnit) -> void:
	var at: int = -1
	if _cards.get_child_count() >= Reserve.MOST:
		for old: SquadCard in _cards.get_children():
			if not old.unit.active() and at < 0:
				at = old.get_index()
				_cards.remove_child(old)
				old.queue_free()
	var c: SquadCard = SquadCard.new()
	c.unit = u
	c.wide = _card_wide()
	c.pressed.connect(_focus.bind(u))
	_cards.add_child(c)
	if at >= 0:
		_cards.move_child(c, at)


func _card_wide() -> float:
	var across: float = get_viewport_rect().size.x
	return (across - 44.0) / 5.0 if _is_tall() else clampf((across - 318.0) / 5.0, 80.0, 104.0)


func _is_tall() -> bool:
	var s: Vector2 = get_viewport_rect().size
	return s.y > s.x


## Upright everything a thumb needs lies at the bottom: the people, and the orders right over them. What is only read goes to the top.
func _stand() -> void:
	var tall: bool = _is_tall()
	_right.offset_bottom = -12.0 - (SquadCard.TALL + 12.0 if tall else 0.0)
	_boss.anchor_left = 0.0 if tall else 0.24
	_boss.anchor_right = 1.0 if tall else 0.76
	_boss.offset_left = 14.0 if tall else 0.0
	_boss.offset_right = -14.0 if tall else 0.0
	_boss.offset_top = 64.0 if tall else 8.0
	_hint.offset_top = (HINT_TOP_BOSS if _boss.visible else HINT_TOP) + (54.0 if tall else 0.0)
	_speed.offset_top = 136.0 if tall else 76.0
	_speed.offset_bottom = _speed.offset_top + 48.0
	if _boss.visible or tall:
		_clock.anchor_left = 1.0
		_clock.anchor_right = 1.0
		_clock.offset_right = -136.0 if tall else -72.0
		_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for c: SquadCard in _cards.get_children():
		c.wide = _card_wide()
		c.custom_minimum_size.x = c.wide
	view.keys_room = KEYS if tall else 0.0
	view.head_room = 56.0 if tall else 0.0


func _reserve_row() -> HBoxContainer:
	var row: HBoxContainer = UiKit.row([_lead, _ground, _reserve, _leave, _camp], 6)
	_small_orders = row
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	return row


func _send_reserve() -> void:
	var r: Dictionary = GameState.send_reserve()
	if not r["ok"]:
		flash_reason(r["reason"])
		return
	var names: PackedStringArray = []
	for u: CombatUnit in sim.units:
		if u.hero != null and (r["went"] as Array).has(u.hero.hero_id):
			_card(u)
			names.append(u.label)
	flash_reason("%s %s in. The portal has fewer hands now." % [" and ".join(names), "steps" if names.size() == 1 else "step"], 3.0)


## What the squad has found, with every way out of it and what that costs. It goes away by itself when the one who leads decides.
func _ask() -> void:
	var home: bool = WayBack.open(sim)
	var open: bool = (home or not Surprise.of(sim).is_empty() and Surprise.of(sim)["state"] == "open") and sim.outcome == "" and sim.in_it(1).is_empty()
	if not open:
		if _question != null:
			_question.queue_free()
			_question = null
			_small_orders.visible = true
			_cards.visible = true
			_right.visible = true
			if _rooms != null:
				_rooms.visible = true
		return
	var low: bool = home and size.y < 480.0
	if _question == null:
		var ways: HBoxContainer = UiKit.row([], 10)
		var all: Array = WayBack.options(sim) if home else Surprise.options(sim)
		for i: int in all.size():
			var o: Dictionary = all[i]
			var b: Button = UiKit.button(str(o["label"]), "", _answer.bind(i))
			b.custom_minimum_size = Vector2(160 if low else 200, 48)
			var way: VBoxContainer = UiKit.col([b, UiKit.para(WayBack.hint(sim, i) if home else str(o["hint"]), 13, UiKit.SOFT)], 4)
			way.custom_minimum_size = Vector2(160 if low else 200, 0)
			ways.add_child(way)
		var c: VBoxContainer = UiKit.col([UiKit.label(str((WayBack.row(sim) if home else Surprise.row(sim))["title"]), 20, UiKit.GOLD, "title"), UiKit.para(WayBack.sees(sim) if home else str(Surprise.row(sim)["sees"]), 15, UiKit.TEXT), ways], 6)
		if home:                         # what the numbers under the buttons are made of
			c.add_child(UiKit.para(" ".join(WayBack.lines(sim)), 13, UiKit.SOFT))
		_question = PanelContainer.new()
		_question.add_theme_stylebox_override("panel", UiKit.cut(UiKit.SLATE))
		_question.add_child(c)
		add_child(_question)
		_small_orders.visible = false    # it may stand where they are
	_question.reset_size()               # the lines know how often they break only once they know how wide they are
	_question.position = Vector2((size.x - _question.size.x) * 0.5, 96.0)      # over the field, clear of the people below
	if low:                              # nobody fights while they look back, so it may stand where the map and the people are
		_question.position = Vector2(8.0, 48.0)
		_cards.visible = false
		_right.visible = false
		if _rooms != null:
			_rooms.visible = false


func _answer(i: int) -> void:
	var r: Dictionary = GameState.choose_way_back(i) if WayBack.open(sim) else GameState.answer_surprise(i)
	if not r["ok"]:
		flash_reason(r["reason"], 2.4)


func _use_ground() -> void:
	var r: Dictionary = GameState.use_ground(Ground.best(sim))
	if not r["ok"]:
		flash_reason(r["reason"], 2.4)


# ------------------------------------------------------------------ words first

## A band waits for an answer: three ways, how likely each is, and everything that number is made of.
func _show_parley() -> void:
	if not Parley.open(sim) or sim.mock:
		if _parley != null:
			_parley.queue_free()
			_parley = null
			_cards.visible = true
			if _rooms != null:
				_rooms.visible = true
		return
	if _parley == null:
		_parley = _build_parley()
		add_child(_parley)
		_hint.move_to_front()            # why an answer did not count is read over it
	_parley_title.text = Parley.words("title").format({"left": ceili(float(sim.tour["parley"]["left"]))})
	_parley.reset_size()
	_parley.position = Vector2(14.0, _hint.offset_top)       # where the map was, so that those it is about can be seen
	if _rooms != null:
		_rooms.visible = false
	if _parley.get_rect().end.y > size.y - 4.0:      # a long list on a low screen: wider, so that fewer lines wrap
		(_parley.get_child(0) as Control).custom_minimum_size.x = minf(470.0, size.x - 56.0)
	_cards.visible = _parley.get_rect().end.y < _cards.position.y      # on a small screen it stands where they were, for as long as nobody strikes


## The boss points at one of them. What it would mean stands over the two answers.
func _show_duel() -> void:
	if not BossWays.duel_open(sim) or sim.mock:
		if _duel != null:
			_duel.queue_free()
			_duel = null
		return
	if _duel == null:
		_duel_title = UiKit.label("", 17, UiKit.TEXT, "title")
		var who: CombatUnit = sim.unit(int(sim.boss_way["one"]))
		var yes: Button = UiKit.button("%s goes" % who.label, "gold", _answer_duel.bind("yes"))
		var no: Button = UiKit.button("Nobody goes", "", _answer_duel.bind("no"))
		for b: Button in [yes, no]:
			b.custom_minimum_size = Vector2(120, 48)
		var body: VBoxContainer = UiKit.col([_duel_title, UiKit.para(BossWays.terms(sim), 13, UiKit.TEXT), UiKit.row([UiKit.grow(yes), UiKit.grow(no)], 6)], 4)
		body.custom_minimum_size.x = 316
		_duel = PanelContainer.new()
		_duel.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.93), UiKit.LINE, 0, 8.0, 0))
		_duel.add_child(body)
		add_child(_duel)
		_hint.move_to_front()
	_duel_title.text = "It points at %s, and waits. %d s" % [sim.unit(int(sim.boss_way["one"])).label, ceili(float(sim.boss_way["left"]))]
	_duel.reset_size()
	_duel.position = Vector2(14.0, _hint.offset_top)


func _answer_duel(word: String) -> void:
	var r: Dictionary = GameState.answer_duel(word)
	if not r["ok"]:
		flash_reason(r["reason"], 2.4)


func _build_parley() -> PanelContainer:
	_parley_title = UiKit.label("", 17, UiKit.TEXT, "title")
	var body: VBoxContainer = UiKit.col([_parley_title], 1)
	for r: Dictionary in sim.tour["parley"]["said"]:
		body.add_child(UiKit.para(Parley.line(r), 13, UiKit.TEXT))
	body.add_child(UiKit.para(Parley.terms(), 13))
	body.custom_minimum_size.x = 316
	var row: HBoxContainer = UiKit.row([], 6)
	for way: String in Parley.WAYS:
		var price: int = Parley.price(sim) if way == "pay" else 0
		var b: Button = UiKit.button("%s, %d%%" % ["Pay %d" % price if way == "pay" else way.capitalize(), Parley.chance(sim, way)], "gold" if way == "pay" else "", _answer_band.bind(way))
		b.custom_minimum_size = Vector2(90, 48)
		b.disabled = GameState.session.citadel.gold < price
		row.add_child(UiKit.grow(b))
	body.add_child(row)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.93), UiKit.LINE, 0, 8.0, 0))
	card.add_child(body)
	return card


func _answer_band(way: String) -> void:
	var r: Dictionary = GameState.answer_band(way)
	if not r["ok"]:
		flash_reason(r["reason"], 2.4)


func _choose_leaving() -> void:
	if _leaving != null:
		_leaving.queue_free()
		_leaving = null
		return
	if GameState.paused:
		flash_reason("Resume first")
		return
	var list: VBoxContainer = UiKit.col([], 4)
	for kind: String in [Cache.SUPPLIES, Cache.WARNING]:
		var price: String = ", %d rations" % int(Cache.table()["rations"]) if kind == Cache.SUPPLIES else ""
		var b: Button = UiKit.button(kind.capitalize() + price, "", _leave_it.bind(kind))
		b.custom_minimum_size = Vector2(104, 48)
		b.add_theme_stylebox_override("normal", UiKit.cut(Color(UiKit.SLATE, 0.92)))
		list.add_child(b)
	_leaving = list
	add_child(list)
	list.reset_size()
	list.global_position = _leave.global_position - Vector2(0, list.size.y + 6.0)


func _leave_it(kind: String) -> void:
	_leaving.queue_free()
	_leaving = null
	var r: Dictionary = GameState.leave_here(kind)
	if not r["ok"]:
		flash_reason(r["reason"], 2.4)


func _make_camp() -> void:
	var r: Dictionary = GameState.make_camp()
	if not r["ok"]:
		flash_reason(r["reason"], 2.4)


func _hand_over() -> void:
	var r: Dictionary = GameState.give_command(HandOver.who(sim) == null)
	flash_reason(r["line"] if r["ok"] else r["reason"], 3.0)


func _hold_back() -> void:
	var r: Dictionary = GameState.hold_back(not Mercy.on(sim))
	flash_reason(r["line"] if r["ok"] else r["reason"], 2.4)


func _evacuate() -> void:
	# Costly and final, so it takes a second press within three seconds
	if Time.get_ticks_msec() > _sure_until:
		_sure_until = Time.get_ticks_msec() + 3000
		return
	var r: Dictionary = GameState.emergency_evacuate()
	if not r["ok"]:
		flash_reason(r["reason"])


# ------------------------------------------------------------------ standing differently

## The other three, over the button. What each is good for is said once it is chosen.
func _choose_stance() -> void:
	if _stances != null:
		_close_stances()
		return
	if GameState.paused:
		flash_reason("Resume first")
		return
	var list: VBoxContainer = UiKit.col([], 4)
	for id: String in CombatSimulator.FORMATIONS:
		if id != str(sim.plan.get("formation", "loose")):
			var b: Button = UiKit.button(id.capitalize(), "", _take_stance.bind(id))
			b.custom_minimum_size = Vector2(104, 48)
			b.add_theme_stylebox_override("normal", UiKit.cut(Color(UiKit.SLATE, 0.92)))
			list.add_child(b)
	_stances = list
	add_child(list)
	list.reset_size()
	list.global_position = _stance.global_position - Vector2(0, list.size.y + 6.0)


func _close_stances() -> void:
	if _stances != null:
		_stances.queue_free()
	_stances = null


func _take_stance(id: String) -> void:
	_close_stances()
	var r: Dictionary = GameState.shift_formation(id)
	flash_reason(r["reason"] if not r["ok"] else str(CombatSimulator.FORMATIONS[id]["text"]), 2.4)


# ------------------------------------------------------------------ the shop

func _open_shop() -> void:
	if GameState.paused:
		flash_reason("Resume first")
		return
	if sim.outcome != "" or sim.ctl.evac_called:
		return
	placing = {}
	_close_stances()
	_shop_slow = not sim.ctl.slowmo and GameState.start_slow()
	_tray = ShopTray.new()
	_tray.anchor_left = 0.0
	_tray.anchor_right = 1.0
	_tray.anchor_top = 1.0
	_tray.anchor_bottom = 1.0
	_tray.offset_left = 12
	_tray.offset_right = -12
	_tray.offset_bottom = -12
	_tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tray.closed.connect(close_shop)
	_tray.bought.connect(func(item: Dictionary) -> void:
		_buy(item, _squad_middle())
		close_shop())
	_tray.placing.connect(func(item: Dictionary) -> void:
		close_shop(true)
		placing = item
		flash_reason("Tap where the %s should land." % str(item["name"]).to_lower(), 6.0))
	add_child(_tray)
	_cards.visible = false
	_right.visible = false


## keep_slow: an item still has to be placed, so time stays slow until it is.
func close_shop(keep_slow: bool = false) -> void:
	if _tray != null:
		_tray.queue_free()
		_tray = null
	_cards.visible = true
	_right.visible = true
	if not keep_slow:
		placing = {}
		_end_slow()


func _end_slow() -> void:
	if _shop_slow:
		GameState.stop_slow()
	_shop_slow = false


## A tap or a drag ended on the ground while an item was waiting.
func place(at: Vector2) -> void:
	var item: Dictionary = placing
	placing = {}
	_buy(item, at)
	_end_slow()


func _buy(item: Dictionary, at: Vector2) -> void:
	var r: Dictionary = GameState.buy_in_raid(str(item["id"]), at)
	flash_reason(r["reason"] if not r["ok"] else "%s is on its way." % str(item["name"]).trim_prefix("Skill book: "), 1.6)


func _squad_middle() -> Vector2:
	var mid: Vector2 = Vector2.ZERO
	var squad: Array[CombatUnit] = sim.living(0)
	for u: CombatUnit in squad:
		mid += u.pos / squad.size()
	return mid


# ------------------------------------------------------------------ reading an enemy

## Time stands still for as long as the finger is down.
func read_enemy(u: CombatUnit, finger: Vector2 = Vector2.ZERO) -> void:
	close_reading()
	_was_paused = GameState.paused
	GameState.paused = true
	reading = EnemyReading.card(u, finger.x < get_viewport_rect().size.x / 2.0)
	add_child(reading)


func close_reading() -> void:
	if reading == null:
		return
	reading.queue_free()
	reading = null
	GameState.paused = _was_paused


# ------------------------------------------------------------------ pause

func _toggle_pause() -> void:
	if not GameState.paused:
		if _tray != null or not placing.is_empty():
			close_shop()
		GameState.paused = true
		_pause_card = _build_pause_card()
		add_child(_pause_card)
	else:
		GameState.paused = false
		if _pause_card != null:
			_pause_card.queue_free()
			_pause_card = null
	(_pause.get_child(0) as TextureRect).texture = UiKit.glyph_texture("play" if GameState.paused else "pause")
	(_pause.get_child(1) as Label).text = "Resume" if GameState.paused else "Pause"


func _build_pause_card() -> Control:
	var words: String = "No orders while time stands still.\n\nOn each strip: the bar at the foot is health, the thin line under it breath, and violet rising is fear. Crossed swords mean a weapon nearly gone. Tap somebody to see it all.\n\nAn arrow costs 25 Command, a flare 40. Evacuation costs none: there is one a fight."
	var text: Label = UiKit.para(words, 13)
	text.custom_minimum_size.x = 280
	var card: PanelContainer = UiKit.card(UiKit.col([UiKit.label("Paused", 30, UiKit.TEXT, "title"), text,
		UiKit.row([UiKit.grow(UiKit.button("Settings and help", "", func() -> void: settings_requested.emit())), UiKit.grow(UiKit.button("Resume", "main", _toggle_pause, "play"))], 8)], 10), Color(UiKit.SLATE, 0.96), UiKit.LINE, 18.0)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	return card


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	_fade_captions(delta)
	if sim == null:
		return
	var rate: float = GameState.fight_rate()
	_speed.visible = GameState.link == null and GameState.replay == null and sim.outcome == ""
	_speed.text = "2x" if rate > 1.5 else "1x" if rate > 0.75 else "½x"
	var held: bool = sim.bp.mission_mode == "Survival" or Turn.on(sim, "bell")
	var left: float = sim.bp.time_limit_sec - sim.time if Turn.ground(sim) == Vector2.INF else float(sim.turn["left"])
	_clock.text = "%d:%02d" % [int(left) / 60, int(left) % 60] if left > 0.0 else "0:00"
	_clock.add_theme_color_override("font_color", UiKit.TEXT if left > 30.0 else UiKit.GREEN if held else UiKit.RED)
	_title.text = objective(sim)
	_title.offset_top = 72 if sim.ctl.portal_left > 0.0 and _boss.visible else 18      # below the boss bar, not under it
	_flare.disabled = HandOver.who(sim) != null or sim.ctl.flare_cd > 0.0 or sim.ctl.ce < InterferenceController.FLARE_COST or sim.ctl.evac_called
	_flare.text = "%d s" % ceili(sim.ctl.flare_cd) if sim.ctl.flare_cd > 0.0 else "Flare 40"
	_evac.disabled = sim.mock or sim.outcome != "" or not sim.ctl.can_retreat()
	_evac.text = "Door open" if not sim.ctl.can_retreat() else "Press again" if not _evac.disabled and Time.get_ticks_msec() < _sure_until else "Evacuate"
	_reserve.visible = not sim.mock and not sim.keepers.is_empty() and Reserve.room(sim) > 0 and sim.night.is_empty()
	_reserve.disabled = Reserve.problem(sim) != ""
	var land: int = Ground.best(sim) if sim.outcome == "" and not sim.ctl.evac_called else -1
	_ground.visible = land >= 0
	if land >= 0:
		_ground.text = str(Ground.row(Ground.places(sim)[land])["call"])
	_ask()
	_show_parley()
	_show_duel()
	_leave.visible = not sim.mock and Cache.problem(sim) == ""
	if not _leave.visible and _leaving != null:
		_leaving.queue_free()
		_leaving = null
	_camp.visible = not sim.mock and Camp.problem(sim) == ""
	if _camp.visible:
		var near: int = roundi(Camp.risk(sim) * 100.0)
		var what: String = "Camp" if Trodden.camp_near(sim).is_empty() else "Your camp"
		_camp.text = "%s, %d%% risk" % [what, near] if near > 0 else "%s, safe" % what
	var led: bool = HandOver.who(sim) != null
	# Offered in the first seconds, when nobody has been told anything yet, and longer to whoever was promised it
	var may: bool = HandOver.problem(sim, true) == "" and GameState.replay == null and (sim.time < 12.0 and GameState.session.floors_cleared >= 1 or HandOver.promised(GameState.session, sim))
	_lead.visible = not sim.mock and (led or may)
	if _lead.visible:
		_lead.text = "Take command back" if led else "Let %s lead" % HandOver.leads(sim)
	for b: Button in [_hold, _stance, _shop, _flare]:
		b.modulate.a = 0.35 if led else 1.0
	_hold.text = "No mercy" if Mercy.on(sim) else "Hold back"
	_hold.disabled = led or Mercy.problem(sim) != ""
	var price: float = CombatRules.shift_cost(sim)
	_stance.text = "%s %s" % [str(sim.plan.get("formation", "loose")).capitalize(), "free" if price <= 0.0 else str(roundi(price))]
	_stance.visible = sim.mock_side != "monsters" and sim.night.is_empty()
	_stance.disabled = led or sim.ctl.ce < price or sim.outcome != "" or sim.ctl.evac_called
	if _stances != null and _stance.disabled:
		_close_stances()
	_shop.disabled = led or sim.outcome != "" or sim.ctl.evac_called
	if _shop_slow and not sim.ctl.slowmo:
		_shop_slow = false               # the energy ran out while they were reading
	if sim.outcome != "" and _tray != null:
		close_shop()
	if _teaching and is_instance_valid(view) and view.orders_given > 0:
		flash_reason(_hint_text.text, 0.0)       # they know now
	# The camera keeps heads out from under the hint while it is up
	if is_instance_valid(view):
		view.hint_room = _hint.size.y + 4.0 if _hint.visible and _hint.modulate.a > 0.5 else 0.0
	_arc.ce = sim.ctl.ce
	_arc.slow = sim.ctl.slowmo
	_arc.queue_redraw()
	_edge.queue_redraw()
	_tell_cards()


func _hear_fight(s: CombatSimulator) -> void:
	if sim != s:
		return
	for e: Dictionary in s.events:           # why somebody fell, and an order that came too late
		if e["t"] == "hero_die" and e.has("why"):
			flash_reason(str(e["why"]), 7.0)
		elif e["t"] == "late":
			flash_reason(str(e["line"]), 3.0)
	if not Captions.wanted():
		return
	for e: Dictionary in s.events:
		var word: String = Captions.words(s, e)
		if word != "":
			caption(word)


## One short line at the left edge. Newest at the bottom of the stack, and what is there already only stays longer.
func caption(word: String) -> void:
	if _captions == null:
		return
	for i: int in _captions.get_child_count():
		if (_captions.get_child(i).get_child(0) as Label).text == word:
			_caption_left[i] = Captions.HOLD
			return
	var plate: PanelContainer = PanelContainer.new()
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.88), UiKit.LINE, 0, 8.0, 0))
	var l: Label = UiKit.label(word, 17, UiKit.TEXT, "strong")
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.9))
	plate.add_child(l)
	_captions.add_child(plate)
	_caption_left.append(Captions.HOLD)
	while _captions.get_child_count() > 3:
		var old: Node = _captions.get_child(0)
		_captions.remove_child(old)
		old.queue_free()
		if not _caption_left.is_empty():
			_caption_left.remove_at(0)


func _fade_captions(delta: float) -> void:
	if _captions == null:
		return
	for i: int in range(_caption_left.size() - 1, -1, -1):
		_caption_left[i] -= delta
		if _caption_left[i] <= 0.0:
			var old: Node = _captions.get_child(i)
			_captions.remove_child(old)
			old.queue_free()
			_caption_left.remove_at(i)


func _exit_tree() -> void:
	if GameState.raid_ticked.is_connected(_hear_fight):
		GameState.raid_ticked.disconnect(_hear_fight)


## Everybody sees it when one of them is close to death, and a card keeps what happened to whoever died.
func _tell_cards() -> void:
	for c: SquadCard in _cards.get_children():
		c.fellow = sim.living(0).any(func(o: CombatUnit) -> bool: return o != c.unit and SquadCard.near_death(o))
		if c.unit.dead and c.fell.is_empty():
			for e: Dictionary in sim.timeline:
				if e["kind"] == "death" and e["hero"] == c.unit.hero.hero_id:
					c.fell = {"at": e["at"], "killer": e["killer"]}


## One line top left: where this is, and what is left to do.
static func objective(s: CombatSimulator) -> String:
	if s.ctl.portal_left > 0.0:
		var out: Array[Dictionary] = s.still_outside()
		var late: Array[Dictionary] = out.filter(func(o: Dictionary) -> bool: return not o["will_make_it"])
		var who: String = "Everyone is through" if out.is_empty() else "%d still outside" % out.size()
		if not late.is_empty():
			who = "%s %s" % [late[0]["name"], "cannot move" if late[0]["frozen"] else "will not make it"]
		return "Portal closes in %d s. %s" % [ceili(s.ctl.portal_left), who]
	var foes: int = s.living(1).size()
	var where: String = str(Weekly.table()["title"]) if s.mock and GameState.session.mock.has("week") else "Mock battle, Floor %d" % s.bp.floor_number if s.mock else SideDoors.name_of(s.bp.floor_number)
	if s.front != null:
		where += ", other stair " + {"": "%d up" % OtherStair.standing(s), "clear": "held"}.get(s.front.outcome, "lost")
	for b: Dictionary in s.structures:
		if b["kind"] in ["gate", "crystal", "wagon"]:
			return "%s, %s %d%%" % [where, s.bp.ward.get("name", b["kind"]), ceili(100.0 * float(b["hp"]) / float(b["max_hp"]))]
	if not s.night.is_empty():
		return "%s, %s" % [where, NightWatch.aim(s)]
	if Turn.on(s) and (s.turn["kind"] != "head" or int(s.turn["head"]) != -1 or s.next_wave < s.bp.enemy_squad_definitions.size()):
		return "%s, %s" % [where, Turn.row(s)["goal"]]
	if Trace.waiting(s):
		return "%s, quiet now" % where
	if BossWays.goal(s) != "":
		return "%s\n%s" % [where, BossWays.goal(s)]        # the bar stands beside it: two short lines, not one that runs under it
	if Twists.goal(s) != "":
		return "%s, %s" % [where, Twists.goal(s)]
	if WayBack.on(s):
		return "%s won, %s" % [where, "the way home" if foes == 0 else "%d in the way" % foes]
	if s.bp.mission_mode == "Boss":
		return where
	if s.bp.mission_mode == "Survival":
		return "%s, hold out: %d in sight" % [where, foes]
	return "%s, %s" % [where, "%d in sight" % foes if foes > 0 else "push on" if not Explore.on(s) else str(Places.use(s.bp, s.bp.room_of(Explore.middle(s))).get("name", "looking around"))]


## The screen edge darkens when someone is close to dying or breaking.
static func alarm(s: CombatSimulator) -> bool:
	for u: CombatUnit in s.living(0):
		if u.ratio() < 0.15 or u.hero.stress >= 90.0:
			return true
	return false


func _draw_edge() -> void:
	if sim == null or sim.mock or not alarm(sim):
		return
	# Ink closing in, with a slow breath of red inside it. It never flashes
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0026) if UiKit.motion else 0.5
	frame(_edge, Color(UiKit.SLATE, 0.72), 90.0)
	frame(_edge, Color(UiKit.RED, 0.12 + 0.08 * beat), 26.0)


## How deep an edge may be before its slopes would cross. Nothing before the first layout has given the box a size.
static func fitting(size: Vector2, depth: float) -> float:
	return minf(depth, minf(size.x, size.y) * 0.45)


## A coloured edge that fades towards the middle, drawn as four slopes.
static func frame(c: CanvasItem, color: Color, depth: float) -> void:
	var s: Vector2 = (c as Control).size
	depth = fitting(s, depth)
	if depth <= 0.0:
		return
	var none: Color = Color(color, 0.0)
	var o: Array[Vector2] = [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
	var i: Array[Vector2] = [Vector2(depth, depth), Vector2(s.x - depth, depth), s - Vector2(depth, depth), Vector2(depth, s.y - depth)]
	for k: int in 4:
		var n: int = (k + 1) % 4
		c.draw_polygon(PackedVector2Array([o[k], o[n], i[n], i[k]]), PackedColorArray([color, color, none, none]))
