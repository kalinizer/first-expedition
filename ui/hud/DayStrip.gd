class_name DayStrip extends Control
## The day so far as one thin line under the name of the place, with a stroke for whatever was said. A finger drawn along it pulls the
## day back: what happened at that hour stands under it until the finger is lifted. It changes nothing. A tap is
## still a tap on the name of the place.

signal tapped

const WIDE: float = 186.0
const TALL: float = 48.0                   # what a finger needs; of it only the line at the foot is seen
const CARD: float = 330.0
const MOVED: float = 7.0                   # further than this a press is a drag
const MOST: int = 4                       # lines at once

var _s: GameSession
var _card: PanelContainer
var _from: float = -1.0
var _hour: float = -1.0                   # under the finger. Below 0 nobody holds it


func _ready() -> void:
	size = Vector2(WIDE, TALL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	accessibility_name = "The day so far"


## [[hour of the day with its minutes, the note]] of one day, the oldest first.
static func of_day(s: GameSession, day: int) -> Array[Array]:
	var out: Array[Array] = []
	for n: Dictionary in s.notes:
		var w: PackedStringArray = str(n["at"]).split(" ", false)
		if w.size() >= 3 and int(w[1]) == day:
			out.append([int(w[2].get_slice(":", 0)) + int(w[2].get_slice(":", 1)) / 60.0, n])
	return out


## What was said round an hour: in the hour before it, or if nothing was, the last thing before that.
static func near(list: Array[Array], hour: float) -> Array[Array]:
	var out: Array[Array] = []
	var last: Array = []
	for r: Array in list:
		if r[0] > hour + 0.25:
			break
		last = r
		if r[0] >= hour - 1.0:
			out.append(r)
	if out.is_empty() and not last.is_empty():
		out.append(last)
	return out.slice(-MOST)


func refresh(s: GameSession) -> void:
	_s = s
	queue_redraw()


func _now() -> float:
	return fmod(_s.clock.hours, 24.0)


func _gui_input(e: InputEvent) -> void:
	if _s == null:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_from = e.position.x
		else:
			if _from >= 0.0 and _hour < 0.0 and Rect2(Vector2.ZERO, size).has_point(e.position):
				tapped.emit()
			let_go()
		accept_event()
	elif e is InputEventMouseMotion and _from >= 0.0 and (_hour >= 0.0 or absf(e.position.x - _from) > MOVED):
		pull(e.position.x)
		accept_event()


func pull(x: float) -> void:
	_hour = clampf(x / WIDE * 24.0, 0.0, _now() + 1.0)
	if _card != null:
		_card.queue_free()
	var rows: Array = [UiKit.label("Day %d, about %02d:00" % [_s.clock.day(), mini(23, int(_hour))], 13, UiKit.MARK, "mono")]
	for r: Array in near(of_day(_s, _s.clock.day()), _hour):
		var n: Dictionary = r[1]
		var words: Label = UiKit.para(str(n["text"]), 15, {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}.get(n["tone"], UiKit.TEXT))
		words.custom_minimum_size.x = CARD - 24.0
		rows.append(words)
	if rows.size() == 1:
		rows.append(UiKit.label("Nothing yet", 15, UiKit.SOFT))
	_card = UiKit.card(UiKit.col(rows, 5), Color(UiKit.SLATE, 0.97), UiKit.LINE, 12.0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.position = Vector2(WIDE - CARD if UiKit.left_handed and position.x > CARD else 0.0, TALL + 4.0)
	_card.custom_minimum_size.x = CARD
	_card.z_index = 60
	add_child(_card)
	queue_redraw()


func let_go() -> void:
	_from = -1.0
	_hour = -1.0
	if _card != null:
		_card.queue_free()
		_card = null
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _hour >= 0.0:
		let_go()


func _draw() -> void:
	if _s == null:
		return
	var y: float = TALL - 3.0
	draw_line(Vector2(0, y), Vector2(WIDE, y), Color(UiKit.TEXT, 0.16), 1.0)
	draw_line(Vector2(0, y), Vector2(WIDE * _now() / 24.0, y), Color(UiKit.TEXT, 0.6), 2.0)
	for r: Array in of_day(_s, _s.clock.day()):
		var tone: String = str(r[1]["tone"])
		draw_line(Vector2(r[0] / 24.0 * WIDE, y - (5.0 if tone in ["bad", "good"] else 3.0)), Vector2(r[0] / 24.0 * WIDE, y), {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}.get(tone, UiKit.SOFT), 1.5)
	if _hour >= 0.0:
		draw_circle(Vector2(_hour / 24.0 * WIDE, y), 4.0, UiKit.EMBER)
