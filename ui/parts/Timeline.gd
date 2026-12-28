class_name Timeline extends Control
## What mattered in a fight, on one line, each thing where it happened. The marks arrive one after another.

const TALL: float = 82.0

var marks: Array[Dictionary] = []       # {at, sign, text, color}
var seconds: float = 1.0
var _t: float = 0.0
var _x: PackedFloat32Array = []


static func make(list: Array[Dictionary], length: float) -> Timeline:
	var t: Timeline = Timeline.new()
	t.marks = list
	t.seconds = maxf(length, 1.0)
	t.custom_minimum_size.y = TALL if not list.is_empty() else 34.0
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t._t = 0.0 if UiKit.motion else 99.0
	t.resized.connect(t._spread)
	return t


## Places the marks by time, then pushes them apart until every one has room for its words.
func _spread() -> void:
	_x.resize(marks.size())
	var room: float = size.x / maxf(marks.size(), 1.0)
	for i: int in marks.size():
		_x[i] = clampf(size.x * float(marks[i]["at"]) / seconds, room * i, room * i + room * 0.45) if marks.size() > 1 else size.x * 0.4
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > 0.6 + marks.size() * 0.4:
		set_process(false)


func _draw() -> void:
	var y: float = 13.0
	var run: float = clampf(_t / (0.3 + marks.size() * 0.4), 0.0, 1.0)
	draw_rect(Rect2(0, y, size.x, 1), UiKit.LINE)
	draw_rect(Rect2(0, y, size.x * run, 1), UiKit.SOFT)
	if marks.is_empty():
		draw_string(UiKit.font("label"), Vector2(0, 32), "Quiet, start to finish", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.FAINT)
		return
	for i: int in marks.size():
		var a: float = clampf((_t - 0.15 - i * 0.36) / 0.2, 0.0, 1.0)
		if a <= 0.0:
			continue
		var c: Color = Color(marks[i]["color"], a)
		var x: float = _x[i]
		var room: float = (_x[i + 1] if i + 1 < marks.size() else size.x) - x - 6.0
		draw_rect(Rect2(x, 0, 27, 27), Color(UiKit.SLATE, a))
		draw_rect(Rect2(x, 0, 27, 27), c, false, 1.0)
		var big: float = 17.0 + 12.0 * (1.0 - a)
		draw_texture_rect(UiKit.glyph_texture(marks[i]["sign"]), Rect2(Vector2(x + 13.5, y + 0.5) - Vector2.ONE * big / 2.0, Vector2.ONE * big), false, c)
		draw_rect(Rect2(x + 30, 4, 38, 18), Color(UiKit.SLATE, a))
		draw_string(UiKit.font("mono"), Vector2(x + 32, 19), "%d s" % roundi(float(marks[i]["at"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UiKit.FAINT, a))
		draw_multiline_string(UiKit.font("strong"), Vector2(x, 44), marks[i]["text"], HORIZONTAL_ALIGNMENT_LEFT, maxf(room, 40.0), 15, 3, Color((marks[i]["color"] as Color).lerp(UiKit.TEXT, 0.3), a))
