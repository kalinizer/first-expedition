class_name CombatHUD extends Control
## Boss bar or objective on top, five cards bottom left, Command Energy bottom right.

signal flare_armed(on: bool)

var sim: CombatSimulator
var view: ArenaView
var flare_ready: bool = false
var _title: Label
var _clock: Label
var _cards: HBoxContainer
var _arc: CeArc
var _flare: Button
var _evac: Button
var _pause: Button
var _boss: BossBar
var _edge: Control
var _hint: Label
var _sure_until: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_edge = Control.new()
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.draw.connect(_draw_edge)
	add_child(_edge)
	_title = UiKit.label("", 17, UiKit.TEXT, "strong")
	_clock = UiKit.label("", 20, UiKit.TEXT, "mono")
	for l: Label in [_title, _clock]:
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.85))
	_boss = BossBar.new()
	_pause = UiKit.button("Pause", "", _toggle_pause)
	# Anchors go on before a node joins the tree. Afterwards Godot keeps the old size and moves the offsets.
	_title.anchor_right = 0.0
	_title.offset_left = 14
	_title.offset_top = 20
	_clock.anchor_left = 0.5
	_clock.anchor_right = 0.5
	_clock.offset_top = 16
	_clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.anchor_left = 1.0
	_pause.anchor_right = 1.0
	_pause.offset_right = -12
	_pause.offset_top = 8
	_pause.custom_minimum_size.x = 76
	_pause.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_boss.anchor_left = 0.24
	_boss.anchor_right = 0.76
	_boss.offset_top = 8
	for c: Control in [_title, _clock, _pause, _boss]:
		add_child(c)
	_cards = UiKit.row([], 6)
	_cards.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_cards.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cards.offset_left = 12
	_cards.offset_bottom = -12
	add_child(_cards)
	_arc = CeArc.new()
	_flare = UiKit.button("Flare 40", "gold", func() -> void: _arm(not flare_ready))
	_evac = UiKit.button("Evacuate 80", "", _evacuate)
	for b: Button in [_flare, _evac]:
		b.custom_minimum_size = Vector2(112, 50)
	_hint = UiKit.label("Drag from your people to order them. Tap the ground for a flare.", 14, UiKit.SOFT)
	var right: HBoxContainer = UiKit.row([UiKit.col([_flare, _evac], 6), _arc], 10)
	right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -12
	right.offset_bottom = -12
	add_child(right)
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.85))
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 14
	_hint.offset_bottom = -94
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_hint)


func open(simulator: CombatSimulator, arena: ArenaView) -> void:
	sim = simulator
	view = arena
	for u: CombatUnit in sim.units:
		if u.team == 0:
			var c: SquadCard = SquadCard.new()
			c.unit = u
			c.pressed.connect(_focus.bind(u))
			_cards.add_child(c)
	_boss.sim = sim
	_boss.visible = sim.bp.mission_mode == "Boss"
	if _boss.visible:            # the bar takes the middle, so the clock moves beside the pause button
		_clock.anchor_left = 1.0
		_clock.anchor_right = 1.0
		_clock.offset_right = -104
		_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.visible = GameState.session.floors_cleared == 0


func _focus(u: CombatUnit) -> void:
	view.pan_offset = Vector3.ZERO
	if u.active():
		view.camera.goal_focus = ArenaView.to3(u.pos)


func _arm(on: bool) -> void:
	flare_ready = on
	flare_armed.emit(on)


func flash_reason(text: String) -> void:
	_hint.text = text
	_hint.visible = true
	_hint.modulate.a = 1.0
	create_tween().tween_property(_hint, "modulate:a", 0.0, 0.6).set_delay(1.6)


func _evacuate() -> void:
	# Costly and final, so it takes a second press within three seconds
	if Time.get_ticks_msec() > _sure_until:
		_sure_until = Time.get_ticks_msec() + 3000
		return
	var r: Dictionary = GameState.emergency_evacuate()
	if not r["ok"]:
		flash_reason(r["reason"])


func _toggle_pause() -> void:
	GameState.paused = not GameState.paused
	_pause.text = "Resume" if GameState.paused else "Pause"


func _process(_delta: float) -> void:
	if sim == null:
		return
	var left: float = sim.bp.time_limit_sec - sim.time
	_clock.text = "%d:%02d" % [int(left) / 60, int(left) % 60] if left > 0.0 else "overrun"
	_clock.add_theme_color_override("font_color", UiKit.TEXT if left > 30.0 else UiKit.RED)
	var foes: int = sim.living(1).size()
	_title.text = "Floor %d" % sim.bp.floor_number if sim.bp.mission_mode == "Boss" else "Floor %d, %s" % [sim.bp.floor_number, "%d in sight" % foes if foes > 0 else "push on"]
	_flare.disabled = sim.ctl.flare_cd > 0.0 or sim.ctl.ce < InterferenceController.FLARE_COST or sim.ctl.evac_called
	_flare.text = "%d s" % ceili(sim.ctl.flare_cd) if sim.ctl.flare_cd > 0.0 else "Tap ground" if flare_ready else "Flare 40"
	_evac.disabled = sim.ctl.ce < InterferenceController.EVAC_COST or sim.ctl.evac_called
	_evac.text = "Press again" if Time.get_ticks_msec() < _sure_until and not sim.ctl.evac_called else "Evacuate 80"
	_arc.ce = sim.ctl.ce
	_arc.slow = sim.ctl.slowmo
	_arc.queue_redraw()
	_edge.queue_redraw()


## The screen edge pulses when someone is close to dying or breaking.
func _draw_edge() -> void:
	if sim == null:
		return
	var bad: bool = false
	for u: CombatUnit in sim.living(0):
		bad = bad or u.ratio() < 0.15 or u.hero.stress >= 90.0
	if bad:
		var a: float = 0.20 + 0.16 * sin(Time.get_ticks_msec() * 0.007)
		for i: int in 5:
			_edge.draw_rect(Rect2(i * 3, i * 3, _edge.size.x - i * 6, _edge.size.y - i * 6), Color(UiKit.RED, a * (1.0 - i / 5.0)), false, 3.0)
