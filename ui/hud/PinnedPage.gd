class_name PinnedPage extends Control
## Somebody whose page was pinned to the edge for a day: what they do now and how they are, without opening anything. A tap opens the
## page. It comes off by itself the next morning.

signal picked(hero_id: String)

const SIZE: Vector2 = Vector2(212, 50)

static var who: String = ""
static var day: int = 0

var _name: Label
var _does: Label
var _open: Button
var _left: float = 1.0
var _calm: float = 1.0


static func pin(s: GameSession, id: String) -> void:
	who = "" if is_pinned(s, id) else id
	day = s.clock.day()


static func is_pinned(s: GameSession, id: String) -> bool:
	return who == id and day == s.clock.day()


func _ready() -> void:
	size = SIZE
	custom_minimum_size = SIZE
	_name = UiKit.label("", 15, UiKit.TEXT, "strong")
	_does = UiKit.fit("", 13, UiKit.SOFT)
	var words: VBoxContainer = UiKit.col([_name, _does], -3)
	words.position = Vector2(16, 3)
	words.size = Vector2(SIZE.x - 30, 36)
	_open = UiKit.button("", "", func() -> void: picked.emit(who))
	_open.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state: String in ["normal", "hover", "pressed"]:
		_open.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(_open)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_open.add_child(words)


func refresh(s: GameSession) -> void:
	var h: HeroData = s.hero(who) if who != "" and day == s.clock.day() else null
	visible = h != null
	if h == null:
		return
	_name.text = h.given_name()
	_does.text = str(LobbyLife.now(s, h)["do"])
	_open.accessibility_name = "%s: %s" % [_name.text, _does.text]
	_left = 1.0 - h.fatigue / 100.0
	_calm = 1.0 - h.stress / 100.0
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(PageGround.panel(Rect2(Vector2(4, 0), SIZE - Vector2(4, 4)), 9.0), Color(UiKit.SLATE, 0.85))
	for i: int in 2:                             # strength, and calm under it
		var share: float = [_left, _calm][i]
		var at: Vector2 = Vector2(16, SIZE.y - 11.0 + i * 4.0)
		draw_rect(Rect2(at, Vector2(SIZE.x - 40.0, 2.0)), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(at, Vector2((SIZE.x - 40.0) * clampf(share, 0.0, 1.0), 2.0)), UiKit.RED if share < 0.25 else [UiKit.TEXT, UiKit.VIOLET][i])
	draw_circle(Vector2(SIZE.x - 12.0, 8.0), 3.5, UiKit.EMBER)      # the head of the pin
	draw_circle(Vector2(SIZE.x - 13.0, 7.0), 1.2, Color(1, 1, 1, 0.5))
