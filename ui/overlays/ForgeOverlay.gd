class_name ForgeOverlay extends Control
## Five seconds, one strike. A compact strip along the lower third, as the document asks.

signal closed

const ROUND: float = 5.0
const ZONE: float = 0.16           # half-width of the golden part

var _kind: String = "sword"
var _running: bool = false
var _t: float = 0.0
var _bar: Control
var _result: Label
var _strike: Button
var _kinds: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(UiKit.CARD, UiKit.LINE, 4, 14.0))
	p.anchor_left = 0.12
	p.anchor_right = 0.88
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_bottom = -12
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)
	_result = UiKit.label("Choose a shape, then strike while the mark is in the gold.", 15, UiKit.SOFT)
	_kinds = UiKit.row([], 6)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 34)
	_bar.draw.connect(_draw_bar)
	_strike = UiKit.button("Heat the iron", "main", _press)
	_strike.custom_minimum_size = Vector2(170, 56)
	var done: Button = UiKit.button("Close", "", func() -> void:
		closed.emit()
		queue_free())
	p.add_child(UiKit.col([UiKit.row([UiKit.label("Forge", 22, UiKit.TEXT, "title"), _result, UiKit.spacer(), done], 14), _kinds,
		UiKit.row([UiKit.grow(_bar), _strike], 12)], 8))
	_show_kinds()


func _show_kinds() -> void:
	UiKit.clear(_kinds)
	for k: String in ForgeEngine.NAMES:
		var b: Button = UiKit.button(str(ForgeEngine.NAMES[k][1]), "gold" if k == _kind else "", func() -> void:
			_kind = k
			_show_kinds())
		b.disabled = _running
		_kinds.add_child(UiKit.grow(b))


## Position of the mark, 0 to 1. It speeds up as the iron cools.
func mark() -> float:
	return 0.5 + 0.5 * sin(_t * _t * 0.55 + _t * 2.4)


func _press() -> void:
	if not _running:
		var why: String = GameState.session.can_forge()
		if why != "":
			_result.text = why
			return
		_running = true
		_t = 0.0
		_strike.text = "Strike"
		_result.text = "Now."
		_show_kinds()
		return
	_finish(1.0 - clampf(absf(mark() - 0.5) / ZONE, 0.0, 1.0))


func _finish(centre: float) -> void:
	_running = false
	_strike.text = "Heat the iron"
	var heat: float = 0.35 + 0.65 * centre if centre > 0.0 else 0.0
	var r: Dictionary = GameState.forge_weapon(_kind, heat)
	if r["ok"]:
		Sound.play("anvil")
		_result.text = "%s, %d%%. %s" % [r["weapon"]["name"], roundi(float(r["weapon"]["quality"]) * 100.0),
			"Clean strike, +%d%%." % roundi(ForgeEngine.strike_bonus(heat) * 100.0) if centre > 0.0 else "Missed the gold, no bonus."]
	else:
		_result.text = r["reason"]
	_show_kinds()


func _process(delta: float) -> void:
	if _running:
		_t += delta
		if _t >= ROUND:
			_finish(0.0)
	_bar.queue_redraw()


func _draw_bar() -> void:
	var w: float = _bar.size.x
	var h: float = _bar.size.y
	_bar.draw_rect(Rect2(0, 6, w, h - 12), UiKit.SLATE)
	_bar.draw_rect(Rect2(w * (0.5 - ZONE), 6, w * ZONE * 2.0, h - 12), Color(UiKit.GOLD, 0.35))
	_bar.draw_rect(Rect2(w * 0.5 - 1, 6, 2, h - 12), UiKit.GOLD)
	if _running:
		_bar.draw_rect(Rect2(w * mark() - 3, 0, 6, h), UiKit.TEXT)
		_bar.draw_rect(Rect2(0, h - 3, w * (1.0 - _t / ROUND), 3), UiKit.RED)
