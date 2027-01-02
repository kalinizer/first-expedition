class_name TowerRound extends Control
## The Tower from outside, drawn. A finger across it turns it, a finger up or down it climbs. Behind the windows of a floor that was won
## there is light, and into the wall beside them is cut who never came down from there.

signal chosen(floor_num: int)

const TALL: float = 50.0
const BAYS: int = 12                      # windows and the wall between them, all the way round
const LEFT: float = 0.44                  # how much of the width belongs to the words
const STONE: Color = Color("5b5049")
const DARK: Color = Color("241d1b")
const INK: Color = Color("0b0809")
const LAMP: Color = Color("f4b75a")
const MOVED: float = 7.0                  # further than this a press is a drag

var at: int = 1
var yaw: float = 0.0
var _up: float = 0.0                      # how far it is scrolled, in pixels from the top
var _to_yaw: float = NAN
var _spin: float = 0.0
var _held: bool = false
var _from: Vector2
var _dragged: bool = false
var _rows: Array[Dictionary] = []         # from floor 1 on: {name, open, won, boss, dead: [names], signs: [[glyph, colour]]}


func _init() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	accessibility_name = "The Tower. Up and down chooses a floor, left and right turns it"


func fill(rows: Array[Dictionary]) -> void:
	_rows = rows
	queue_redraw()


## Turns so that the names of this floor face us, or the nearest window, and brings it to the middle.
func show_floor(f: int, at_once: bool = false) -> void:
	at = clampi(f, 1, maxi(1, _rows.size()))
	if at <= _rows.size():
		var n: int = mini((_rows[at - 1]["dead"] as Array).size(), 3)
		if n > 0:
			var mid: float = -_bay(at, (n - 1) / 2.0 * 2.0 + 1.0)
			_to_yaw = yaw + wrapf(mid - yaw, -PI, PI)
	if at_once:
		_up = _top_of(at) + TALL * 0.5 - size.y * 0.5
		if not is_nan(_to_yaw):
			yaw = _to_yaw
			_to_yaw = NAN
	_keep()
	queue_redraw()


func _top_of(f: int) -> float:
	return (_rows.size() - f) * TALL + 46.0


func _keep() -> void:
	_up = clampf(_up, 0.0, maxf(0.0, _rows.size() * TALL + 64.0 - size.y))


func _process(delta: float) -> void:
	var moved: bool = false
	if not is_nan(_to_yaw):
		yaw = lerpf(yaw, _to_yaw, 1.0 - exp(-delta * 7.0))
		moved = true
		if absf(yaw - _to_yaw) < 0.002:
			_to_yaw = NAN
	elif not _held and absf(_spin) > 0.02:
		yaw += _spin * delta
		_spin *= exp(-delta * 3.5)
		moved = true
	if moved:
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var b: InputEventMouseButton = e as InputEventMouseButton
	if b != null and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and b.pressed:
		_up += TALL * (-1.0 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
		_keep()
		queue_redraw()
		accept_event()
	elif b != null and b.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if b.pressed:
			_held = true
			_dragged = false
			_from = b.position
			_spin = 0.0
			_to_yaw = NAN
		else:
			_held = false
			if not _dragged:
				_pick(floor_at(b.position))
	elif e is InputEventMouseMotion and _held:
		var m: InputEventMouseMotion = e
		_dragged = _dragged or m.position.distance_to(_from) > MOVED
		if _dragged:
			yaw += m.relative.x / (_wide(at) * 0.5)
			_spin = clampf(m.velocity.x / (_wide(at) * 0.5), -6.0, 6.0)
			_up -= m.relative.y
			_keep()
			queue_redraw()
		accept_event()
	elif e.is_action_pressed("ui_up", true) and at < _rows.size() and bool(_rows[at]["open"]):
		_pick(at + 1)
		accept_event()
	elif e.is_action_pressed("ui_down", true) and at > 1:
		_pick(at - 1)
		accept_event()
	elif e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true):
		_to_yaw = yaw + TAU / BAYS * (1.0 if e.is_action_pressed("ui_right", true) else -1.0)
		accept_event()


func floor_at(p: Vector2) -> int:
	return _rows.size() - floori((p.y + _up - 46.0) / TALL)


func _pick(f: int) -> void:
	if f < 1 or f > _rows.size() or not bool(_rows[f - 1]["open"]):
		return
	if f != at:
		Sound.play("tap")
	show_floor(f)
	var y: float = _top_of(f) - _up
	if y < TALL or y > size.y - TALL * 2.0:
		_up = _top_of(f) - size.y * 0.5
		_keep()
	chosen.emit(f)


func _wide(f: int) -> float:
	return size.x * (1.0 - LEFT) * lerpf(0.90, 0.56, (f - 1.0) / maxf(1.0, _rows.size() - 1.0))


## Each floor is set a little round from the one under it, so that the windows do not stand in rows.
func _bay(f: int, n: float) -> float:
	return TAU / BAYS * (n + 0.5 * (f % 2)) + f * 0.13


## Edge of a storey: how far below its ends the middle of the curve lies. We stand level with the middle of what can be seen.
func _sag(y: float, w: float) -> float:
	return w * 0.13 * (y / maxf(1.0, size.y) - 0.5) * 2.0


func _on_wall(f_w: float, y: float, a: float) -> Vector2:
	return Vector2(size.x * (LEFT + (1.0 - LEFT) * 0.5) + sin(a) * f_w * 0.5, y + cos(a) * _sag(y, f_w))


func _band(w0: float, w1: float, y0: float, y1: float, a0: float, a1: float, color: Color) -> void:
	var n: int = maxi(2, ceili((a1 - a0) / 0.22))
	var pts: PackedVector2Array = []
	for i: int in n + 1:
		pts.append(_on_wall(w0, y0, lerpf(a0, a1, float(i) / n)))
	for i: int in n + 1:
		pts.append(_on_wall(w1, y1, lerpf(a1, a0, float(i) / n)))
	draw_colored_polygon(pts, color)


func _edge(w: float, y: float, color: Color, thick: float) -> void:
	var pts: PackedVector2Array = []
	for i: int in 17:
		pts.append(_on_wall(w, y, lerpf(-PI * 0.5, PI * 0.5, i / 16.0)))
	draw_polyline(pts, color, thick, true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("120e10"))
	for f: int in range(1, _rows.size() + 1):
		var y: float = _top_of(f) - _up
		if y < -TALL or y > size.y + 8.0:
			continue
		_storey(f, y)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color(UiKit.MARK, 0.5), false, 2.0)


func _storey(f: int, y: float) -> void:
	var r: Dictionary = _rows[f - 1]
	var open: bool = r["open"]
	var w1: float = _wide(f)
	var w0: float = _wide(f) - 3.0
	var y1: float = y + TALL
	var wall: Color = STONE if open else DARK
	_band(w0, w1, y, y1, -PI * 0.5, PI * 0.5, wall)
	_band(w0, w1, y, y1, 0.52, PI * 0.5, wall.darkened(0.42))                 # the light comes from the left, and the edge of the shade is hard
	_band(w0, w1, y, y1, -PI * 0.5, -1.18, wall.darkened(0.2))
	if f == at:
		_band(w0, w1, y, y1, -PI * 0.5, PI * 0.5, Color(UiKit.MARK, 0.13))
	if open:
		_stones(f, y, y1, w0, w1, wall)
	_band(w0 + 7.0, w0 + 7.0, y - 2.0, y + 4.0, -PI * 0.5, PI * 0.5, wall.lightened(0.10))      # the ledge
	_band(w0 + 7.0, w0 + 7.0, y - 2.0, y + 4.0, 0.52, PI * 0.5, wall.darkened(0.3))
	_edge(w0 + 7.0, y + 4.0, INK, 1.6)
	_edge(w0 + 7.0, y - 2.0, INK, 1.2)
	for s: float in [-1.0, 1.0]:
		draw_line(_on_wall(w0, y, s * PI * 0.5), _on_wall(w1, y1, s * PI * 0.5), INK, 2.0, true)
	var dead: Array = r["dead"]
	for n: int in BAYS:
		var a: float = wrapf(_bay(f, n) + yaw, -PI, PI)
		if absf(a) > PI * 0.47:
			continue
		var i: int = n / 2
		if open and n % 2 == 1 and i < mini(dead.size(), BAYS / 2):
			_name(str(dead[dead.size() - 1 - i]), (w0 + w1) * 0.5, y + TALL * 0.62, a)
		elif n % 2 == 0 or not open:
			_window(r, a, y, (w0 + w1) * 0.5)
	_words(f, r, y)


func _stones(f: int, y: float, y1: float, w0: float, w1: float, wall: Color) -> void:
	for k: int in 3:
		var ya: float = lerpf(y + 4.0, y1, k / 3.0)
		var yb: float = lerpf(y + 4.0, y1, (k + 1.0) / 3.0)
		if k > 0:
			_edge(lerpf(w0, w1, k / 3.0), ya, Color(INK, 0.28), 1.0)
		for n: int in 20:
			var a: float = wrapf(TAU * (n + 0.5 * (k % 2)) / 20.0 + f * 0.7 + yaw, -PI, PI)
			if absf(a) < PI * 0.48:
				draw_line(_on_wall(w0, ya, a), _on_wall(w1, yb, a), Color(INK, 0.28), 1.0, true)


func _window(r: Dictionary, a: float, y: float, w: float) -> void:
	var half: float = 0.072
	var up: float = y + 13.0
	var low: float = y + TALL - 9.0
	var pts: PackedVector2Array = [_on_wall(w, low, a - half), _on_wall(w, up + 7.0, a - half), _on_wall(w, up + 1.5, a - half * 0.6), _on_wall(w, up, a),
		_on_wall(w, up + 1.5, a + half * 0.6), _on_wall(w, up + 7.0, a + half), _on_wall(w, low, a + half)]
	var won: bool = r["won"]
	if won:
		draw_circle(_on_wall(w, (up + low) * 0.5, a), 19.0 * (0.4 + 0.6 * cos(a)), Color(LAMP, 0.10))
	draw_colored_polygon(pts, LAMP.darkened(0.25 * (1.0 - cos(a))) if won else Color("8c2f20") if r["open"] else Color("0e0b0c"))
	pts.append(pts[0])
	draw_polyline(pts, INK, 1.6, true)
	if won:
		draw_line(_on_wall(w, up, a), _on_wall(w, low, a), INK, 1.2, true)
		draw_line(_on_wall(w, (up + low) * 0.5, a - half), _on_wall(w, (up + low) * 0.5, a + half), INK, 1.2, true)


## Cut into the wall: it gets narrower as it turns away.
func _name(who: String, w: float, y: float, a: float) -> void:
	var font: Font = UiKit.font("strong")
	var px: int = UiKit.pt(15)
	var wide: float = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var room: float = TAU / BAYS * 0.8 * 1.35 * w * 0.5
	var k: float = minf(1.0, room / maxf(1.0, wide)) * cos(a)
	var at_p: Vector2 = _on_wall(w, y, a)
	var tilt: float = -sin(a) * _sag(y, w) / maxf(1.0, w * 0.5)
	draw_set_transform_matrix(Transform2D(Vector2(k, tilt * k), Vector2(0, 1), at_p))
	draw_string(font, Vector2(-wide * 0.5, 4.0) + Vector2(0, 1.5), who, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(INK, 0.9))
	draw_string(font, Vector2(-wide * 0.5, 4.0), who, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiKit.PAPER)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _words(f: int, r: Dictionary, y: float) -> void:
	var ink: Color = UiKit.MARK if f == at else UiKit.TEXT if r["open"] else UiKit.FAINT
	var wide: float = size.x * LEFT - 12.0
	if f == at:
		draw_rect(Rect2(0, y + 2, wide + 8.0, TALL - 4.0), Color(UiKit.MARK, 0.12))
		draw_rect(Rect2(0, y + 2, 3, TALL - 4.0), UiKit.MARK)
	draw_string(UiKit.font("mono"), Vector2(10, y + TALL * 0.5 + 7.0), str(f), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(20), ink)
	var font: Font = UiKit.font("strong")
	var px: int = UiKit.pt(17)
	var words: String = str(r["name"]) if r["open"] else "Nobody has seen it"
	while px > 11 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide - 42.0:
		px -= 1
	var signs: Array = r["signs"]
	draw_string(font, Vector2(42, y + (TALL * 0.5 + 6.0 if signs.is_empty() else TALL * 0.5 - 3.0)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	for i: int in signs.size():
		draw_texture_rect(UiKit.glyph_texture(signs[i][0]), Rect2(42.0 + i * 22.0, y + TALL * 0.5 + 3.0, 17, 17), false, signs[i][1])
