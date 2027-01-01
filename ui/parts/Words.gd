class_name Words extends RefCounted
## Words one may not know can be tapped. A word out of data/words.json that stands in readable text, not on a button, gets a
## dotted line under it, and a touch on it opens a small card that says what it means. The first of each in a line of text.

const PATH: String = "res://data/words.json"
const REACH: float = 10.0               # how far beside a word a finger may land
const SLIP: float = 12.0                # and how far it may move between down and up and still be a tap, not a drag
const CARD: float = 270.0
const HEADING: int = 20                 # from this size on it is a heading, and a heading is not underlined

static var _rows: Array = []


static func rows() -> Array:
	if _rows.is_empty():
		_rows = JSON.parse_string(FileAccess.get_file_as_string(PATH))["words"]
	return _rows


## The words to mark in a text: [from, to, row], each row once, never two over the same letters.
static func find(text: String) -> Array:
	var out: Array = []
	var low: String = text.to_lower()
	for row: Dictionary in rows():
		var exact: bool = bool(row.get("exact", false))
		var where: String = text if exact else low
		for one: String in row["match"]:
			var word: String = one if exact else one.to_lower()
			var at: int = where.find(word)
			while at >= 0 and not _whole(text, at, at + word.length(), out):
				at = where.find(word, at + 1)
			if at >= 0:
				out.append([at, at + word.length(), row])
				break
	return out


static func _whole(text: String, from: int, to: int, taken: Array) -> bool:
	for edge: int in [from - 1, to]:
		if edge >= 0 and edge < text.length() and (text[edge].to_lower() != text[edge].to_upper() or text[edge].is_valid_int()):
			return false
	return not taken.any(func(t: Array) -> bool: return from < t[1] and to > t[0])


## Every label that enters the tree is looked at when it is drawn. Called by UiKit.watch.
static func see(n: Node) -> void:
	var l: Label = n as Label
	if l != null and not l.draw.is_connected(_mark.bind(l)):
		l.draw.connect(_mark.bind(l))


## Where the words of this label stand: [rect in the label, row].
static func places(l: Label) -> Array:
	var out: Array = []
	for f: Array in find(l.text):
		var r: Rect2 = Rect2()
		for i: int in range(f[0], f[1]):
			var c: Rect2 = l.get_character_bounds(i)
			if c.has_area():                       # a letter that was trimmed away has none
				r = c if not r.has_area() else r.merge(c)
		if r.has_area() and Rect2(Vector2.ZERO, l.size).grow(2.0).has_point(r.get_center()):
			out.append([r, f[2]])
	return out


## What a press does here already, it goes on doing: only plain text explains itself.
static func _plain(l: Label) -> bool:
	if l.has_meta("no_words") or l.get_theme_font_size("font_size") >= HEADING:
		return false
	var up: Node = l.get_parent()
	while up is Control:
		if up is BaseButton:
			return false
		up = up.get_parent()
	return true


static func _mark(l: Label) -> void:
	if l.text == "" or not _plain(l):
		return
	var found: Array = places(l)
	if found.is_empty():
		return
	var ink: Color = l.get_theme_color("font_color")
	for p: Array in found:
		var r: Rect2 = p[0]
		var x: float = r.position.x
		while x < r.end.x - 1.0:
			l.draw_rect(Rect2(x, r.end.y - 2.0, 2.0, 1.0), Color(ink, 0.75))
			x += 4.0
	if not l.has_meta("asks"):
		l.set_meta("asks", true)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.gui_input.connect(_touched.bind(l))


static func _touched(event: InputEvent, l: Label) -> void:
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		l.set_meta("down", press.global_position)
		return
	if not l.has_meta("down") or press.global_position.distance_to(l.get_meta("down")) > SLIP:
		return
	for p: Array in places(l):
		if (p[0] as Rect2).grow(REACH).has_point(press.position):
			l.accept_event()
			explain(l, p[1], (p[0] as Rect2))
			return


## The card, beside the word and inside the screen. Any touch puts it away.
static func explain(l: Label, row: Dictionary, at: Rect2) -> CanvasLayer:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 60
	layer.name = "Word"
	var shade: Control = Control.new()
	shade.theme = UiKit.theme()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed:
			shade.accept_event()
			layer.queue_free())
	var title: Label = UiKit.label(str(row["title"]), 17, UiKit.MARK, "title")
	var text: Label = UiKit.para(str(row["text"]), 15, UiKit.TEXT)
	for one: Label in [title, text]:
		one.set_meta("no_words", true)
	text.custom_minimum_size.x = CARD - 24.0
	var card: PanelContainer = UiKit.card(UiKit.col([title, text], 2), UiKit.CARD, Color(UiKit.TEXT, 0.4), 12.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size.x = CARD
	shade.add_child(card)
	layer.add_child(shade)
	l.get_viewport().add_child(layer)
	l.tree_exiting.connect(layer.queue_free, CONNECT_ONE_SHOT)
	Sound.play("tap")
	var word: Rect2 = Rect2(l.global_position + at.position, at.size)
	var place: Callable = func() -> void:
		var screen: Vector2 = shade.size
		var size: Vector2 = card.get_combined_minimum_size()
		var under: float = word.end.y + 6.0
		card.size = size
		card.position = Vector2(clampf(word.position.x - 12.0, 8.0, maxf(8.0, screen.x - size.x - 8.0)),
			under if under + size.y <= screen.y - 8.0 else maxf(8.0, word.position.y - 6.0 - size.y))
	card.minimum_size_changed.connect(place)
	place.call_deferred()
	return layer
