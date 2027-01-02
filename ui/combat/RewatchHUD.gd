class_name RewatchHUD extends Control
## Over a fight that is only being looked at: what it was, how it stands, how fast it runs and the way back.
## It gives no orders. See Rewatch.

signal closed()
signal fight_asked()                 # to go on from here oneself
signal last_asked()                  # the last seconds of the one who fell

var sim: CombatSimulator
var _goal: Label
var _clock: Label
var _said: Label
var _cards: HBoxContainer
var _bar: PanelContainer
var _paces: Dictionary = {}            # speed -> its button, 0 is standing still
var _seen: int = 0
var arena: ArenaView
var _row: Control
var _on: Button
var moment: Dictionary = {}            # Rewatch.last_fall while it is being looked at from beside a friend
var _after: float = 0.0                # seconds since


static func make(fight: CombatSimulator) -> RewatchHUD:
	var h: RewatchHUD = RewatchHUD.new()
	h.sim = fight
	return h


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var day: int = int(GameState.session.last_fight["day"])
	_goal = _line("", 20, 0.0, 14, 18, "title")
	_clock = _line("", 30, 0.5, 0, 10, "mono")
	_line("Day %d, as it was" % day, 15, 0.0, 14, 44, "strong").add_theme_color_override("font_color", UiKit.SOFT)
	_said = _line("", 17, 0.5, 0, 52, "strong")
	_cards = UiKit.row([], 5)
	_cards.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_cards.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cards.offset_left = 12
	_cards.offset_bottom = -12
	add_child(_cards)
	_deal()
	var row: HBoxContainer = UiKit.row([], 4)
	for pace: int in [0, 1, 2, 4]:
		var b: Button = UiKit.button("%dx" % pace if pace > 0 else "Pause", "", _pace.bind(pace))
		b.custom_minimum_size = Vector2(48 if pace > 0 else 68, 48)
		row.add_child(b)
		_paces[pace] = b
	var back: Button = UiKit.button("Back", "main", func() -> void: closed.emit(), "back")
	back.custom_minimum_size = Vector2(88, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.88), UiKit.LINE, 0, 6.0, 0))
	var lines: Array = [back, row]
	_row = row
	var fall: Dictionary = Rewatch.last_fall(GameState.session)
	if not fall.is_empty() and moment.is_empty():
		var last: Button = UiKit.button("%s's last moment" % str(fall["name"]).get_slice(" ", 0), "", func() -> void: last_asked.emit())
		last.custom_minimum_size = Vector2(0, 44)
		lines.insert(1, last)
	var on: Button = UiKit.button("Fight on from here", "", func() -> void: fight_asked.emit())
	on.custom_minimum_size = Vector2(0, 44)
	lines.insert(lines.size() - 1, on)
	_on = on
	on.visible = GameState.link == null
	_bar.add_child(UiKit.col(lines, 6))
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.offset_right = -12
	_bar.offset_bottom = -12
	add_child(_bar)
	_pace(1)
	if not moment.is_empty():
		_beside()


## As the friend saw it: slow, close, and nothing over it but whose eyes these are.
func _beside() -> void:
	var friend: CombatUnit = _who(moment["by"])
	var lost: CombatUnit = _who(moment["hero"])
	if friend == null or lost == null or arena == null:
		moment = {}
		return
	GameState.replay_speed = 0.5
	arena.beside = [friend.uid, lost.uid]
	arena._aim_camera(0.0)
	arena.camera.snap()
	_cards.visible = false
	_row.visible = false
	_on.visible = false
	_said.text = "As %s saw it" % friend.label.get_slice(" ", 0)


func _who(id: String) -> CombatUnit:
	for u: CombatUnit in sim.units:
		if u.hero != null and u.hero.hero_id == id:
			return u
	return null


func _stay(delta: float) -> void:
	_said.modulate.a = 1.0
	if sim.time < float(moment["at"]) - 0.01 and sim.outcome == "":
		return
	_after += delta
	if _after > 3.5:
		moment = {}
		_cards.visible = true
		_row.visible = true
		_on.visible = GameState.link == null
		arena.leave_beside()
		_deal()
		_pace(0 if sim.outcome == "" else 1)


## Everybody on the field, and whoever fell while there is room for their card.
func _deal() -> void:
	for c: Node in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	var people: Array[CombatUnit] = sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0)
	for u: CombatUnit in people.duplicate():
		if people.size() > Reserve.MOST and not u.active():
			people.erase(u)
	for u: CombatUnit in people:
		var c: SquadCard = SquadCard.new()
		c.unit = u
		c.wide = clampf((get_viewport_rect().size.x - 340.0) / 5.0, 76.0, 104.0)
		c.disabled = true
		_cards.add_child(c)


func _line(text: String, size_of: int, anchor: float, left: float, top: float, face: String) -> Label:
	var l: Label = UiKit.label(text, size_of, UiKit.TEXT, face)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.85))
	l.anchor_left = anchor
	l.anchor_right = anchor
	l.offset_left = left
	l.offset_top = top
	if anchor > 0.0:
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(l)
	return l


func covered() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [_goal, _clock, _said, _cards, _bar]:
		out.append(c.get_global_rect())
	return out


func _pace(to: int) -> void:
	GameState.paused = to == 0
	if to > 0:
		GameState.replay_speed = to
	for k: int in _paces:
		(_paces[k] as Button).modulate = Color.WHITE if k == to else Color(1, 1, 1, 0.55)


func _process(_delta: float) -> void:
	_goal.text = CombatHUD.objective(sim)
	if not moment.is_empty():
		_stay(_delta)
		_clock.text = DebriefOverlay.clock(sim.time)
		_seen = sim.log_at
		return
	_clock.text = DebriefOverlay.clock(sim.time)
	for i: int in range(_seen, sim.log_at):
		var what: String = {"arrow": "You sent them there", "flare": "You sent up a flare", "evac": "You called them back", "shift": "You changed the formation",
			"shop": "You sent something down", "hold": "You told them to hold back", "lead": "You gave the command away", "point": "You pointed the way", "camp": "You let them light a fire", "leave": "You had them leave something", "ground": "You called for the land", "surprise": "You decided", "wayback": "You chose the way home", "parley": "You answered them"}.get(sim.log[i]["what"], "")
		if sim.log[i]["what"] == "hold" and not bool(sim.log[i]["args"][0]):
			what = "You told them to stop holding back"
		if sim.log[i]["what"] == "lead" and not bool(sim.log[i]["args"][0]):
			what = "You took the command back"
		if sim.log[i]["what"] == "parley":
			what = str({"pay": "You offered them money", "scare": "You had them threatened", "talk": "You had somebody talk to them"}[sim.log[i]["args"][0]])
		if sim.log[i]["what"] == "duel":
			what = "You let one of them go alone" if sim.log[i]["args"][0] == "yes" else "You let nobody go alone"
		if sim.log[i]["what"] == "reserve":
			what = "The others stepped in"
			_deal()
		if what != "":
			_said.text = what
			_said.modulate.a = 1.0
	_seen = sim.log_at
	_said.modulate.a = maxf(0.0, _said.modulate.a - _delta * 0.4)
	_on.disabled = sim.outcome != ""
	if sim.outcome != "":
		_said.text = "That is how it went" if Rewatch.same(GameState.session, sim) else "The rules have changed since then. It went differently that day"
		_said.modulate.a = 1.0
