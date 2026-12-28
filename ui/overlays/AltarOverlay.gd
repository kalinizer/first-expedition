class_name AltarOverlay extends SidePanel
## Three small stones in, one worth having out, 87 times in 100 before anyone helps.

var _ring: Control
var _t: float = -1.0
var _won: bool = false
var _odds: Label
var _go: Button
var _said: Label
var _note: VBoxContainer


func _ready() -> void:
	setup("Composition Altar", "stone")
	_ring = Control.new()
	_ring.custom_minimum_size.y = 172
	_ring.draw.connect(_draw_ring)
	_odds = UiKit.label("", 30, UiKit.TEXT, "mono")
	_said = UiKit.para("", 15, UiKit.SOFT)
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note = UiKit.col([], 4)
	body.add_child(_ring)
	body.add_child(_said)
	body.add_child(_note)
	_go = UiKit.button("Compose", "main", _compose)
	_go.custom_minimum_size = Vector2(120, 56)
	foot.add_child(UiKit.row([UiKit.col([_odds, UiKit.label("chance it takes", 14, UiKit.FAINT)], -2), UiKit.grow(_go)], 16))
	_refresh()


func _refresh() -> void:
	var s: GameSession = GameState.session
	_odds.text = "%d%%" % roundi(s.composition_chance() * 100.0)
	var why: String = s.can_compose()
	_go.disabled = why != "" or _t >= 0.0
	if _t < 0.0:
		_said.text = why if why != "" else "One of each goes in, whether or not it works."
		_said.add_theme_color_override("font_color", UiKit.GOLD if why != "" else UiKit.SOFT)
	UiKit.clear(_note)
	var hand: HeroData = s.alchemist()
	_note.add_child(UiKit.para("%s is at the altar, and it shows in the odds." % hand.given_name() if hand != null else "Nobody is at the altar. Someone clever with powders would raise the odds.", 14, UiKit.FAINT))
	_note.add_child(UiKit.para("Floors and patrols leave the small ones.", 14, UiKit.FAINT))


func _compose() -> void:
	var r: Dictionary = GameState.compose_stone()
	if not r["ok"]:
		_said.text = r["reason"]
		return
	_won = r["success"]
	_t = 0.0
	_said.text = " "
	Sound.play("cast")
	_refresh()


func _process(delta: float) -> void:
	if _t >= 0.0:
		var before: float = _t
		_t += delta
		if before < 1.3 and _t >= 1.3:
			Sound.play("chime" if _won else "block", 0.0 if _won else -4.0)
			_said.text = "It took. One Attribute Stone, still warm." if _won else "Grey, and then dust. All three are gone."
			_said.add_theme_color_override("font_color", UiKit.CYAN if _won else UiKit.RED)
		if _t > 3.0:
			_t = -1.0
			_go.disabled = GameState.session.can_compose() != ""
	_ring.queue_redraw()


func _draw_ring() -> void:
	var c: Vector2 = Vector2(_ring.size.x / 2.0, 92)
	var s: GameSession = GameState.session
	var now: float = Time.get_ticks_msec() / 1000.0
	var pull: float = clampf(_t / 1.3, 0.0, 1.0) if _t >= 0.0 else 0.0
	var tints: Dictionary = {"fire": Color("f9623f"), "water": UiKit.CYAN, "wind": UiKit.GREEN}
	_ring.draw_arc(c, 66, 0, TAU, 72, UiKit.LINE, 1.5, true)
	_ring.draw_arc(c, 50, 0, TAU, 72, Color(UiKit.LINE, 0.6), 1.0, true)
	for i: int in 3:                    # the triangle cut into the stone
		var a: Vector2 = Vector2.from_angle(-PI / 2.0 + i * TAU / 3.0) * 66.0
		var b: Vector2 = Vector2.from_angle(-PI / 2.0 + (i + 1) * TAU / 3.0) * 66.0
		_ring.draw_line(c + a, c + b, Color(UiKit.LINE.lerp(UiKit.CYAN, pull), 0.9), 1.5, true)
	var after: float = maxf(0.0, _t - 1.3)
	if _t < 1.3:
		for i: int in 3:
			var id: String = CompositionEngine.ELEMENTS[i]
			var spin: float = pull * pull * 5.0
			var at: Vector2 = c + Vector2.from_angle(-PI / 2.0 + i * TAU / 3.0 + spin) * 66.0 * (1.0 - pull * pull)
			var have: int = int(s.citadel.elements[id]) + int(_t >= 0.0)
			_ring.draw_circle(at, 23, UiKit.SLATE)
			_ring.draw_arc(at, 23, 0, TAU, 40, Color(tints[id], 0.9 if have > 0 else 0.25), 2.0, true)
			_ring.draw_texture_rect(UiKit.icon_texture(id), Rect2(at - Vector2(12, 12 + sin(now * 2.0 + i) * 1.2), Vector2(24, 24)), false, Color(1, 1, 1, 1.0 if have > 0 else 0.3))
			if _t < 0.0:
				_ring.draw_string(UiKit.font("mono"), at + Vector2(16, 24), str(have), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.TEXT if have > 0 else UiKit.RED)
		if _t < 0.0:
			_ring.draw_texture_rect(UiKit.icon_texture("stone"), Rect2(c - Vector2(18, 18), Vector2(36, 36)), false, Color(1, 1, 1, 0.22))
			_ring.draw_string(UiKit.font("mono"), c + Vector2(-30, 34), "have %d" % s.citadel.stones, HORIZONTAL_ALIGNMENT_CENTER, 60, 13, UiKit.SOFT)
		return
	if _won:
		var k: float = clampf(after / 0.5, 0.0, 1.0)
		_ring.draw_arc(c, 20.0 + k * 58.0, 0, TAU, 72, Color(UiKit.CYAN, 1.0 - k), 4.0, true)
		for i: int in 12:
			var d: Vector2 = Vector2.from_angle(i * TAU / 12.0 + 0.2)
			_ring.draw_line(c + d * (24.0 + k * 14.0), c + d * (32.0 + k * 30.0), Color(UiKit.CYAN, 0.8 * (1.0 - clampf(after / 1.2, 0.0, 1.0))), 2.0, true)
		var side: float = 60.0 + 14.0 * sin(minf(after * 7.0, PI))
		_ring.draw_texture_rect(UiKit.icon_texture("stone"), Rect2(c - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)
	else:
		for i: int in 14:
			var d: Vector2 = Vector2.from_angle(i * 2.4) * (6.0 + (i * 13) % 30) * minf(1.0, after * 2.5)
			_ring.draw_rect(Rect2(c + d + Vector2(0, after * after * 26.0), Vector2(6, 5)), Color(UiKit.FAINT, clampf(1.6 - after, 0.0, 1.0)))
