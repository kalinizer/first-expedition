class_name InsideOverlay extends SidePanel
## Moving the furniture of one building about, on a drawing of its floor. Everything that is put down stands there at once,
## and the building beside the panel shows it. See Inside.

signal changed

var id: String = "mess"
var picked: String = ""
var _plan: FloorPlan
var _words: Label
var _turn: Button
var _back: Button


static func make(building: String) -> InsideOverlay:
	var o: InsideOverlay = InsideOverlay.new()
	o.id = building
	return o


func _ready() -> void:
	setup("What is in the %s?" % CitadelState.rows()[id]["name"], "hand", 0.5)
	_plan = FloorPlan.new()
	_plan.id = id
	_plan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plan.picked.connect(func(thing: String) -> void:
		picked = thing
		_show(""))
	_plan.dropped.connect(_put)
	body.add_child(_plan)
	_scroll.resized.connect(func() -> void:                       # all of it in view: a list that scrolls and a thing that is dragged do not go together
		_plan.tall = _scroll.size.y - 4.0
		_plan._fit())
	_words = UiKit.para("", 15, UiKit.SOFT)
	_words.custom_minimum_size.y = 42
	_turn = UiKit.button("Turn it", "", _turn_it, "next")
	_back = UiKit.button("All as it was", "", func() -> void:
		picked = ""
		_told(GameState.move_inside(id, "all", 0, 0, 0)))
	foot.add_child(_words)
	foot.add_child(UiKit.row([UiKit.grow(_back), UiKit.grow(_turn), UiKit.grow(UiKit.button("Done", "main", close))], 8))
	_show("")


func _show(why: String) -> void:
	var c: CitadelState = GameState.session.citadel
	_plan.now = c.inside
	_plan.level = c.level(id)
	_plan.chosen = picked
	_plan.queue_redraw()
	_turn.disabled = picked == ""
	_back.disabled = not c.inside.has(id)
	_words.text = why + "." if why != "" else "Move something with a finger. People go on sitting, sleeping and working at it, wherever it is." if picked == "" else "%s. Move it, or turn it." % Inside.things(id)[picked]["name"]
	_words.add_theme_color_override("font_color", UiKit.RED if why != "" else UiKit.SOFT)


func _put(thing: String, to: Vector2) -> void:
	var p: Vector2i = Vector2i(((to - Inside.room(id).position) * 100.0).round())
	_told(GameState.move_inside(id, thing, maxi(0, p.x), maxi(0, p.y), Inside.turn(GameState.session.citadel.inside, id, thing)))


## By a quarter. Where there is no room for it like that, half a metre to any side may do.
func _turn_it() -> void:
	var now: Dictionary = GameState.session.citadel.inside
	var deg: int = posmod(Inside.turn(now, id, picked) + 90, 360)
	var at: Vector2 = Inside.at(now, id, picked) - Inside.room(id).position
	var r: Dictionary = {}
	for by: Vector2 in [Vector2.ZERO, Vector2(0.25, 0), Vector2(-0.25, 0), Vector2(0, 0.25), Vector2(0, -0.25), Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
		var p: Vector2i = Vector2i(((at + by) * 100.0).round())
		var there: Dictionary = now.duplicate(true)
		(there.get_or_add(id, {}) as Dictionary)[picked] = [p.x, p.y, deg]
		if p.x >= 0 and p.y >= 0 and Inside.problem(there, id, picked) == "":
			_told(GameState.move_inside(id, picked, p.x, p.y, deg))
			return
	_told(GameSession.no("There is no room to turn it here"))


func _told(r: Dictionary) -> void:
	Sound.play("block" if r["ok"] else "refuse", -8.0)
	if r["ok"]:
		changed.emit()
	_show("" if r["ok"] else str(r["reason"]))


## The floor as one would draw it on the back of something. Back wall at the top.
class FloorPlan extends Control:
	signal picked(thing: String)
	signal dropped(thing: String, to: Vector2)

	var id: String
	var now: Dictionary = {}
	var level: int = 1
	var tall: float = 380.0
	var chosen: String = ""
	var _held: String = ""
	var _off: Vector2
	var _at: Vector2
	var _from: Vector2
	var _bad: String = ""

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		resized.connect(_fit)
		_fit()

	func _fit() -> void:
		var r: Rect2 = Inside.room(id)
		custom_minimum_size.y = minf(tall, maxf(1.0, size.x - 12.0) * r.size.y / r.size.x + 12.0)
		queue_redraw()

	func _scale() -> float:
		var r: Rect2 = Inside.room(id)
		return minf((size.x - 12.0) / r.size.x, (size.y - 12.0) / r.size.y)

	func _corner() -> Vector2:
		return (size - Inside.room(id).size * _scale()) / 2.0

	func _seen(r: Rect2) -> Rect2:
		return Rect2(_corner() + (r.position - Inside.room(id).position) * _scale(), r.size * _scale())

	func _floor(p: Vector2) -> Vector2:
		return (p - _corner()) / _scale() + Inside.room(id).position

	func _here(thing: String) -> bool:
		return int(Inside.things(id)[thing].get("from", 1)) <= level

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if e.pressed:
				var p: Vector2 = _floor(e.position)
				_held = ""
				for thing: String in Inside.things(id):
					if _here(thing) and Inside.rect(now, id, thing).grow(0.12).has_point(p) and (_held == "" or thing == chosen):
						_held = thing
				if _held != "":
					_at = Inside.at(now, id, _held)
					_from = _at
					_off = _at - p
				_bad = ""
				picked.emit(_held)
			elif _held != "":
				var thing: String = _held
				_held = ""
				if _at.distance_to(_from) > 0.04:
					dropped.emit(thing, _at)
				_bad = ""
				queue_redraw()
		elif e is InputEventMouseMotion and _held != "":
			accept_event()
			var half: Vector2 = Inside.rect(now, id, _held).size / 2.0
			var r: Rect2 = Inside.room(id)
			_at = ((_floor(e.position) + _off) * 20.0).round() / 20.0
			_at = _at.clamp(r.position + half, r.end - half)            # along the wall and not through it
			_bad = Inside.problem(_with(), id, _held)
			queue_redraw()

	func _with() -> Dictionary:
		var out: Dictionary = now.duplicate(true)
		var p: Vector2i = Vector2i(((_at - Inside.room(id).position) * 100.0).round())
		(out.get_or_add(id, {}) as Dictionary)[_held] = [p.x, p.y, Inside.turn(now, id, _held)]
		return out

	func _draw() -> void:
		var r: Rect2 = _seen(Inside.room(id))
		draw_rect(r, Color(UiKit.SLATE, 0.75))
		var ink: Color = UiKit.SOFT
		draw_rect(r.grow(3.0), ink, false, 3.0)
		for d: Array in Inside.table()[id]["doors"]:                  # a gap where one comes in
			var p: Vector2 = _seen(Rect2(d[0], d[1], 0, 0)).position
			if r.end.y - p.y < p.x - r.position.x:
				draw_line(Vector2(p.x - 20, r.end.y + 3), Vector2(p.x + 20, r.end.y + 3), UiKit.MARK, 4.0)
			else:
				draw_line(Vector2(r.position.x - 3, p.y - 20), Vector2(r.position.x - 3, p.y + 20), UiKit.MARK, 4.0)
		for f: Array in Inside.fixed(id):
			var b: Rect2 = _seen(Rect2(f[1], f[2], f[3], f[4]))
			for x: float in range(0, int(b.size.x + b.size.y), 9):    # hatched: it stays
				var from: Vector2 = Vector2(minf(x, b.size.x), maxf(0.0, x - b.size.x))
				var to: Vector2 = Vector2(maxf(0.0, x - b.size.y), minf(x, b.size.y))
				draw_line(b.position + from, b.position + to, Color(UiKit.FAINT, 0.45), 1.0, true)
			draw_rect(b, UiKit.FAINT, false, 1.5)
			_name(f[0], b, UiKit.FAINT)
		var shown: Dictionary = now if _held == "" else _with()
		for thing: String in Inside.things(id):
			if thing != _held:
				_one(shown, thing, UiKit.MARK if thing == chosen else UiKit.TEXT if _here(thing) else Color(UiKit.FAINT, 0.6))
		if _held != "":
			_one(shown, _held, UiKit.RED if _bad != "" else UiKit.MARK)

	func _one(at: Dictionary, thing: String, ink: Color) -> void:
		var row: Dictionary = Inside.things(id)[thing]
		var b: Rect2 = _seen(Inside.rect(at, id, thing)).grow(-2.0)
		var size_of: Vector2 = Vector2(row["size"][0], row["size"][1]) * _scale() - Vector2.ONE * 4.0
		var here: bool = _here(thing)
		draw_set_transform(b.get_center(), -deg_to_rad(Inside.turn(at, id, thing)))
		var o: Rect2 = Rect2(-size_of / 2.0, size_of)
		match row["kind"]:
			"bed":
				_box(o, ink, here)
				_box(Rect2(o.position + Vector2(size_of.x * 0.18, 5), Vector2(size_of.x * 0.64, size_of.y * 0.17)), ink, here)
				draw_line(o.position + Vector2(0, size_of.y * 0.36), o.position + Vector2(size_of.x, size_of.y * 0.36), ink, 1.5)
			"table":
				var wide: float = size_of.y * 0.42
				_box(Rect2(o.position.x, -wide / 2.0, size_of.x, wide), ink, here)
				_box(Rect2(o.position.x + 4, o.position.y, size_of.x - 8, size_of.y * 0.16), ink, here)
				_box(Rect2(o.position.x + 4, o.end.y - size_of.y * 0.16, size_of.x - 8, size_of.y * 0.16), ink, here)
			"round":
				var wide: float = minf(size_of.x, size_of.y) / 2.0
				draw_circle(Vector2.ZERO, wide, Color(ink, 0.14 if here else 0.0))
				draw_arc(Vector2.ZERO, wide, 0, TAU, 28, ink, 2.0, true)
			"anvil":
				draw_colored_polygon(PackedVector2Array([Vector2(o.position.x + size_of.x * 0.3, -size_of.y * 0.28), Vector2(o.end.x, -size_of.y * 0.28), Vector2(o.end.x, size_of.y * 0.28), Vector2(o.position.x + size_of.x * 0.3, size_of.y * 0.28), Vector2(o.position.x, 0)]), Color(ink, 0.5 if here else 0.1))
			_:
				_box(o, ink, here)
		draw_set_transform(Vector2.ZERO)
		if not here:
			_name("Level %d" % int(row["from"]), b, ink)
		elif row["kind"] not in ["bed", "table"]:
			_name(row["name"], b, ink)

	func _box(b: Rect2, ink: Color, here: bool) -> void:
		draw_rect(b, Color(ink, 0.14 if here else 0.0))
		draw_rect(b, ink, false, 2.0 if here else 1.0)

	func _name(words: String, b: Rect2, ink: Color) -> void:
		var f: Font = UiKit.font("strong")
		var wide: float = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		if wide < b.size.x + 2.0:
			draw_string(f, b.get_center() + Vector2(-wide / 2.0, 4.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)
