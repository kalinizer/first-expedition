class_name WallOverlay extends SidePanel
## The wall people write on. What hangs there was written by them to each other, and the Master may read it. The Master may also write:
## one sentence a week. Beside the notes hang what they have drawn of the Master, what was promised, and what they gave.

const LONGEST: int = 80

var _sure: bool = false


func _ready() -> void:
	setup("What is on the wall?", "log", 0.36)
	panel.anchor_bottom = 0.96
	_refresh()


func _refresh() -> void:
	UiKit.clear(body)
	var s: GameSession = GameState.session
	_yours(s)
	_drawn(s)
	var open: Array[String] = Regard.promises(s)
	if not open.is_empty():
		body.add_child(UiKit.section("You gave your word"))
		for line: String in open:
			body.add_child(UiKit.para(line, 15, UiKit.GOLD))
	body.add_child(UiKit.section("Written"))
	var notes: Array = Household.wall(s).duplicate()
	notes.reverse()
	if notes.is_empty():
		body.add_child(UiKit.para("Nobody has written anything yet. They begin when something has happened that they would rather not say aloud: a quarrel, a loss, a debt.", 15, UiKit.SOFT))
	for n: Dictionary in notes:
		body.add_child(_note(s, n))
	_kept(s)
	_sorry(s)


func _yours(s: GameSession) -> void:
	if Regard.wall_problem(s, "..") != "":
		body.add_child(UiKit.para(Regard.wall_problem(s, "..") + ".", 14, UiKit.FAINT))
		return
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "A sentence a week"
	field.max_length = LONGEST
	field.custom_minimum_size.y = UiKit.TOUCH
	field.accessibility_name = "What you write on the wall"
	var go: Button = UiKit.button("Write", "main")
	go.disabled = true
	field.text_changed.connect(func(t: String) -> void: go.disabled = Regard.wall_problem(s, t) != "")
	var send: Callable = func() -> void:
		if GameState.write_on_wall(field.text)["ok"]:
			_refresh()
	go.pressed.connect(send)
	field.text_submitted.connect(func(_t: String) -> void: send.call())
	body.add_child(UiKit.row([UiKit.grow(field), go], 6))


func _drawn(s: GameSession) -> void:
	var p: Dictionary = Regard.you(s).get("picture", {})
	if p.is_empty():
		return
	body.add_child(UiKit.section("You", "day %d" % int(p["day"])))
	body.add_child(DrawnYou.make(p))
	body.add_child(UiKit.para(str(p["says"]), 15, UiKit.SOFT))


## What they gave, and what the Master did against the rules. Neither is ever taken down.
func _kept(s: GameSession) -> void:
	var gifts: Array = Regard.you(s).get("gifts", [])
	if not gifts.is_empty():
		body.add_child(UiKit.section("Given to you"))
		for g: Dictionary in gifts:
			var thing: String = str(g["thing"])
			body.add_child(UiKit.para("%s. %s, day %d." % [thing.left(1).to_upper() + thing.substr(1), g["by"], int(g["day"])], 15, UiKit.SOFT))
	var broke: Array = Regard.you(s).get("broke", [])
	if not broke.is_empty():
		body.add_child(UiKit.section("Somebody has kept count"))
		for b: Dictionary in broke.slice(-4):
			body.add_child(UiKit.para("Day %d. %s" % [int(b["day"]), b["text"]], 15, UiKit.SOFT))


func _sorry(s: GameSession) -> void:
	if Regard.sorry_problem(s) != "" or s.clock.day() < 5:
		return
	var b: Button = UiKit.button("Say it. It cannot be said twice" if _sure else "Say that you are sorry", "", func() -> void:
		if not _sure:
			_sure = true
			_refresh()
			return
		GameState.say_sorry()
		_refresh(), "person")
	body.add_child(b)
	if not _sure:
		body.add_child(UiKit.para("Once, ever. It is worth what you have done before.", 14, UiKit.FAINT))


func _note(s: GameSession, n: Dictionary) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	var mine: bool = n["kind"] == "you"
	box.add_child(UiKit.para(str(n["text"]), 16, UiKit.GOLD if mine else UiKit.SOFT))
	var gone: bool = n["by"] != "" and s.hero(n["by"]) == null
	box.add_child(UiKit.label("%s, day %d%s" % [n["name"], int(n["day"]), ". Not here any more" if gone else ""], 13, UiKit.FAINT))
	if n["back"] != "":
		box.add_child(UiKit.para("%s: %s" % [n["back_by"], n["back"]], 15, UiKit.SOFT))
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 12
	box.add_child(gap)
	return box
