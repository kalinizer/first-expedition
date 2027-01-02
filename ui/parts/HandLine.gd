class_name HandLine extends RefCounted
## A number that has just changed is underlined by hand for a few seconds: gold when it went up, red when it went down. Small things that
## trickle, as food does every hour, are not worth a line.

const STAYS: float = 5.0

static var _lines: Dictionary = {}          # label -> [seconds left, whether it went up]


## Sets the words of a number, and marks them when the amount is another one by at least so much.
static func tell(l: Label, text: String, amount: float, least: float = 1.0) -> void:
	l.text = text
	var had: float = l.get_meta("amount", NAN)
	l.set_meta("amount", amount)
	if is_nan(had) or absf(amount - had) < least:
		return
	if not l.has_meta("lined"):
		l.set_meta("lined", true)
		l.draw.connect(_draw.bind(l))
	_lines[l] = [STAYS, amount > had]
	l.queue_redraw()


static func under(l: Label) -> bool:
	return _lines.has(l)


static func advance(delta: float) -> void:
	for l: Variant in _lines.keys():
		if not is_instance_valid(l):
			_lines.erase(l)
			continue
		_lines[l][0] = float(_lines[l][0]) - delta
		if float(_lines[l][0]) <= 0.0:
			_lines.erase(l)
		(l as Label).queue_redraw()


## Two strokes of one pen, the second shorter: nobody draws a line twice in the same way.
static func _draw(l: Label) -> void:
	if not _lines.has(l):
		return
	var left: float = _lines[l][0]
	var ink: Color = Color(UiKit.GOLD if _lines[l][1] else UiKit.RED, clampf(left / 1.2, 0.0, 1.0) * 0.9)
	var come: float = clampf((STAYS - left) / 0.3, 0.05, 1.0) if UiKit.motion else 1.0
	var y: float = l.size.y - 1.0
	var wide: float = l.size.x + 4.0
	l.draw_polyline(PackedVector2Array([Vector2(-2, y + 1.2), Vector2(-2 + wide * 0.45 * come, y - 0.4), Vector2(-2 + wide * come, y + 0.8)]), ink, 1.5, true)
	if come >= 1.0:
		l.draw_polyline(PackedVector2Array([Vector2(wide * 0.3, y + 3.0), Vector2(wide * 0.85, y + 2.2)]), ink, 1.1, true)
