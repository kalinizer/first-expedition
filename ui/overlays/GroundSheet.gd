class_name GroundSheet extends Sheet
## One floor as your people know it: the map with the way they went, and beside it what can be done from home. Notes and marks of your
## own, the short way, and what the camp is fitted out with. Opened from FloorMap.

var at: int = 1
var _map: GroundSketch
var _side: VBoxContainer
var _spot: Vector2 = Vector2.INF


static func make(floor_num: int) -> GroundSheet:
	var g: GroundSheet = GroundSheet.new()
	g.at = floor_num
	return g


func _ready() -> void:
	setup("What do we know of Floor %d?" % at, 1.0, 1.0, true, "tower")
	var s: GameSession = GameState.session
	_map = GroundSketch.make(s.floor_preview(at), Trodden.of(s, at))
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.tapped.connect(func(p: Vector2) -> void:
		_spot = p
		_map.marked = p
		_map.queue_redraw()
		_show())
	_side = UiKit.col([], 8)
	var cols: HBoxContainer = UiKit.row([UiKit.grow(_map, 1.45), UiKit.grow(UiKit.scroll(_side))], 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	_show()


func _again() -> void:
	_spot = Vector2.INF
	_map.marked = Vector2.INF
	_map.row = Trodden.of(GameState.session, at)
	_map.queue_redraw()
	_show()


func _show() -> void:
	var s: GameSession = GameState.session
	var row: Dictionary = Trodden.of(s, at)
	UiKit.clear(_side)
	var ago: int = s.clock.day() - int(row["day"])
	var when: String = "today" if ago <= 0 else "yesterday" if ago == 1 else "%d days ago" % ago
	_side.add_child(UiKit.para("The last time was %s: %s." % [when, ", ".join(row["who"])], 15, UiKit.TEXT))
	for line: Array in Trodden.lines(s, at):
		_side.add_child(UiKit.para(line[0], 15, UiKit.EMBER if line[1] == "bad" else UiKit.GREEN if line[1] == "good" else UiKit.SOFT))
	_note(row)
	_marks(row)
	if bool(row.get("short", false)):
		_side.add_child(UiKit.section("The short way"))
		_side.add_child(UiKit.para("Out of the door from Floor %d, right behind the last of them. It pays %d%%." % [at + 1, roundi(Trodden.rule("short_pays") * 100.0)], 15))
		var line: HBoxContainer = UiKit.row([], 6)
		for on: bool in [true, false]:
			line.add_child(UiKit.grow(UiKit.button("Short way" if on else "Long way", "on" if on == bool(row.get("by", false)) else "", func() -> void:
				if GameState.take_short(at, on)["ok"]:
					_again())))
		_side.add_child(line)
	if row.has("camp"):
		_camp(s, row["camp"])


func _field(hint: String, text: String, most: int, name_of: String) -> LineEdit:
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = hint
	field.text = text
	field.max_length = most
	field.custom_minimum_size.y = UiKit.TOUCH
	field.accessibility_name = name_of
	return field


func _note(row: Dictionary) -> void:
	_side.add_child(UiKit.section("Your note"))
	var field: LineEdit = _field("For the next time", str(row.get("note", "")), int(Trodden.rule("note_long")), "Your note for this floor")
	var go: Button = UiKit.button("Keep")
	var send: Callable = func() -> void:
		if GameState.note_floor(at, field.text)["ok"]:
			_again()
	go.pressed.connect(send)
	field.text_submitted.connect(func(_t: String) -> void: send.call())
	_side.add_child(UiKit.row([UiKit.grow(field), go], 6))


func _marks(row: Dictionary) -> void:
	var pins: Array = row.get("pins", [])
	_side.add_child(UiKit.section("Your marks", "%d of %d" % [pins.size(), int(Trodden.rule("pins"))]))
	for i: int in pins.size():
		var off: Button = UiKit.button("Remove", "", func() -> void:
			if GameState.unpin_map(at, i)["ok"]:
				_again())
		_side.add_child(UiKit.row([UiKit.label(str(i + 1), 17, UiKit.MARK, "mono"), UiKit.grow(UiKit.para(pins[i][2], 15, UiKit.TEXT)), off], 8))
	if _spot == Vector2.INF:
		if pins.size() < int(Trodden.rule("pins")):
			_side.add_child(UiKit.para("Tap the map to put one there. They see it on the map when they go back.", 14, UiKit.FAINT))
		return
	var field: LineEdit = _field("What is there?", "", int(Trodden.rule("pin_long")), "What the mark says")
	var spot: Vector2 = _spot
	var put: Callable = func() -> void:
		if GameState.pin_map(at, roundi(spot.x * 10.0), roundi(spot.y * 10.0), field.text)["ok"]:
			_again()
	field.text_submitted.connect(func(_t: String) -> void: put.call())
	_side.add_child(UiKit.row([UiKit.grow(field), UiKit.button("Mark", "main", put)], 6))
	field.grab_focus.call_deferred()


func _camp(s: GameSession, c: Dictionary) -> void:
	_side.add_child(UiKit.section("The camp", "%d gold, %d scrap" % [s.citadel.gold, s.citadel.scrap]))
	for what: String in Trodden.things():
		var t: Dictionary = Trodden.things()[what]
		var words: VBoxContainer = UiKit.col([UiKit.para(t["name"], 15, UiKit.TEXT), UiKit.para(t["does"], 13, UiKit.SOFT)], 0)
		if (c["has"] as Array).has(what):
			_side.add_child(UiKit.row([UiKit.grow(words), UiKit.label("There", 15, UiKit.GREEN)], 8))
			continue
		var why: String = Trodden.fit_problem(s, at, what)
		var b: Button = UiKit.button("%d gold, %d scrap" % [int(t["gold"]), int(t["scrap"])], "", func() -> void:
			if GameState.fit_camp(at, what)["ok"]:
				_again())
		b.disabled = why != ""
		b.tooltip_text = why
		_side.add_child(UiKit.row([UiKit.grow(words), b], 8))
