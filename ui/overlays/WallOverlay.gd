class_name WallOverlay extends SidePanel
## The wall people write on. What hangs there was written by them to each other. The Master may read it.


func _ready() -> void:
	setup("The wall", "log", 0.36)
	panel.anchor_bottom = 0.86
	_refresh()


func _refresh() -> void:
	UiKit.clear(body)
	var s: GameSession = GameState.session
	var notes: Array = Household.wall(s).duplicate()
	notes.reverse()
	if notes.is_empty():
		body.add_child(UiKit.para("Nobody has written anything yet.", 15, UiKit.SOFT))
	for n: Dictionary in notes:
		body.add_child(_note(s, n))


func _note(s: GameSession, n: Dictionary) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(UiKit.para(str(n["text"]), 16))
	var gone: bool = n["by"] != "" and s.hero(n["by"]) == null
	box.add_child(UiKit.label("%s, day %d%s" % [n["name"], int(n["day"]), ". Not here any more" if gone else ""], 13, UiKit.FAINT))
	if n["back"] != "":
		box.add_child(UiKit.para("%s: %s" % [n["back_by"], n["back"]], 15, UiKit.SOFT))
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 12
	box.add_child(gap)
	return box
