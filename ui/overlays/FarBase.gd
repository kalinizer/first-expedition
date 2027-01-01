class_name FarBase extends Sheet
## Over the edge, to somebody else's base on the same server: a small drawing of what stands there, one lantern for each of their dead, and
## the last names on their wall. There is nothing to press but Close: nobody can be taken, hurt or visited from here.

const TALL: float = 150.0
const LANTERNS: int = 24                  # drawn. The number beside them is the whole of it

var place: int = 0
var called: String = ""
var _view: Control
var _lines: VBoxContainer
var _base: Dictionary = {}


static func make(at: int, name_of: String) -> FarBase:
	var f: FarBase = FarBase.new()
	f.place = at
	f.called = name_of
	return f


func _ready() -> void:
	setup(called, 0.6, 0.84, true, "eye")
	body.add_child(drawing({}))
	_lines = UiKit.col([], 5)
	body.add_child(UiKit.scroll(UiKit.pad(_lines, 0, 0, 8, 0)))
	if GameState.link == null:
		_lines.add_child(UiKit.para(ServerLink.WORDS["gone"], 15))
		return
	_lines.add_child(UiKit.para("Looking.", 15, UiKit.FAINT))
	GameState.link.heard_of.connect(_come)
	GameState.link.look(place)


## Only the picture, for a page that has its own words.
func drawing(p: Dictionary) -> Control:
	_base = p
	_view = Control.new()
	_view.custom_minimum_size.y = TALL
	_view.clip_contents = true
	_view.draw.connect(_draw_base)
	return _view


func _come() -> void:
	var l: ServerLink = GameState.link
	if l == null or l.picture.is_empty() and l.picture_why == "":
		return                               # that was the board
	UiKit.clear(_lines)
	if l.picture.is_empty():
		_lines.add_child(UiKit.para(l.picture_why, 15))
		return
	show_base(l.picture)


func show_base(p: Dictionary) -> void:
	_base = p
	_view.queue_redraw()
	UiKit.clear(_lines)
	_lines.add_child(UiKit.para("Day %d. %d people live here. Floor %d is behind them." % [p["day"], p["people"], p["floor"]], 17, UiKit.TEXT))
	if int(p["kept"]) > 0:
		_lines.add_child(UiKit.para("%d season%s kept." % [p["kept"], "" if int(p["kept"]) == 1 else "s"], 15, UiKit.GOLD))
	if int(p["dead"]) == 0:
		_lines.add_child(UiKit.para("There is no name on their wall.", 15))
	else:
		var names: Array = (p["wall"] as Array).map(func(w: Dictionary) -> String: return "%s, day %d" % [w["name"], w["day"]])
		names.reverse()
		_lines.add_child(UiKit.para("%d on their wall. The last: %s." % [p["dead"], "; ".join(names)], 15, UiKit.VIOLET))
	_lines.add_child(UiKit.para("They do not know that you are looking.", 13, UiKit.FAINT))


## Three terraces of ink, each higher than the one before, a house for every building and a lit window for every level of it.
func _draw_base() -> void:
	var wide: float = _view.size.x
	var ground: float = _view.size.y - 20.0
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color("070507"))
	_view.draw_circle(Vector2(wide * 0.84, 30), 15, Color(UiKit.SOFT, 0.75))
	_view.draw_circle(Vector2(wide * 0.84 + 6, 26), 13, Color("070507"))
	if _base.is_empty():
		return
	var ink: Color = Color(UiKit.SOFT, 0.9)
	var third: float = wide / 3.0
	for t: int in 3:
		var y: float = ground - t * 24.0
		_view.draw_colored_polygon(PackedVector2Array([Vector2(t * third - 9.0, ground + 20.0), Vector2(t * third + 5.0, y), Vector2((t + 1) * third + 6.0, y), Vector2((t + 1) * third + 6.0, ground + 20.0)]), UiKit.CARD)
		_view.draw_polyline(PackedVector2Array([Vector2(t * third - 9.0, minf(ground, y + 24.0)), Vector2(t * third + 5.0, y), Vector2((t + 1) * third - 4.0, y + 1.0)]), ink, 1.5, true)
		var here: Array = CitadelState.rows().keys().filter(func(id: String) -> bool: return (_base["stands"] as Dictionary).has(id) and int(CitadelState.rows()[id]["terrace"]) == t + 1)
		var step: float = (third - 16.0) / maxf(1.0, here.size())
		for i: int in here.size():
			_house(Vector2(t * third + 10.0 + step * (i + 0.5), y), minf(30.0, step - 4.0), int(_base["stands"][here[i]]), ink)
	var dead: int = mini(LANTERNS, int(_base["dead"]))
	for i: int in dead:
		var at: Vector2 = Vector2(14.0 + i * (wide - 28.0) / LANTERNS, ground + 10.0)
		_view.draw_circle(at, 5.0, Color(UiKit.GOLD, 0.16))
		_view.draw_circle(at, 1.8, UiKit.GOLD)


func _house(foot: Vector2, wide: float, level: int, ink: Color) -> void:
	var tall: float = 12.0 + 8.0 * mini(level, 5)
	var half: float = wide / 2.0
	var roof: PackedVector2Array = PackedVector2Array([foot + Vector2(-half - 2.0, -tall), foot + Vector2(-half * 0.1, -tall - wide * 0.45), foot + Vector2(half + 2.0, -tall + 1.0)])
	_view.draw_rect(Rect2(foot + Vector2(-half, -tall), Vector2(wide, tall)), UiKit.RAISED)
	_view.draw_colored_polygon(roof, UiKit.SLATE)
	_view.draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), ink, 1.3, true)
	_view.draw_line(foot + Vector2(-half, -tall), foot + Vector2(-half, 0), ink, 1.3, true)
	_view.draw_line(foot + Vector2(half, -tall), foot + Vector2(half, 0), ink, 1.3, true)
	for i: int in mini(level, 5):
		_view.draw_rect(Rect2(foot + Vector2(-2.0, -8.0 - i * 8.0), Vector2(4, 4)), UiKit.GOLD)
