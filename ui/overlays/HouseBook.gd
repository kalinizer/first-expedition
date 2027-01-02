class_name HouseBook extends ChroniclePage
## The days as they were written down: what each is called, and the small things that happened on it, with what was said. Tap one to hear it.
## Whoever was in it stays in it, also when they are gone. See Scenes.book.

const DAYS: int = 40                   # so many at once; older ones a page further


static func read_on(parent: Node) -> HouseBook:
	var page: HouseBook = HouseBook.new()
	page.called = "The house book"
	page.closed.connect(page.queue_free)
	parent.add_child(page)
	return page


func _write(list: VBoxContainer, s: GameSession) -> void:
	_album(list, s)
	var things: Array = Finds.kept(s).map(func(k: Dictionary) -> String: return str(Finds.table()["kept"][k["id"]]["name"]))
	if not things.is_empty():
		list.add_child(_text("Things that stayed with us", 20, UiKit.SEPIA))
		for t: String in things:
			list.add_child(_text(t + ".", 15, FADED))
	if not Oddities.seen(s).is_empty():
		list.add_child(_text("What is not right with the Tower", 20, UiKit.SEPIA))
		for o: Dictionary in Oddities.seen(s):
			list.add_child(_text("%s Floor %d." % [Oddities.table()["all"][o["id"]]["home"], int(o["floor"])], 15, FADED))
		list.add_child(_text("%d of these so far. Nobody knows how many there are." % Oddities.seen(s).size(), 15, FADED))
	var days: VBoxContainer = UiKit.col([], 8)
	list.add_child(days)
	_days(days, s, 0)


## The house as it was every tenth evening, the newest first. Tap one to see it large.
func _album(list: VBoxContainer, s: GameSession) -> void:
	var all: Array = HousePicture.album(s)
	if all.is_empty():
		return
	list.add_child(_text("The house, every tenth evening", 20, UiKit.SEPIA))
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	for p: Dictionary in all.slice(0, 12):
		var picture: Image = Image.load_from_file(p["path"])
		if picture == null:
			continue
		var frame: TextureRect = TextureRect.new()
		var whole: Texture2D = ImageTexture.create_from_image(picture)
		picture.resize(336, 252, Image.INTERPOLATE_LANCZOS)
		var small: Texture2D = ImageTexture.create_from_image(picture)
		frame.texture = small
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		frame.custom_minimum_size = Vector2(168, 126)
		frame.accessibility_name = "The house on day %d" % int(p["day"])
		frame.mouse_filter = Control.MOUSE_FILTER_PASS
		frame.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not (e as InputEventMouseButton).pressed:
				var large: bool = frame.custom_minimum_size.x < 200.0
				frame.texture = whole if large else small
				frame.custom_minimum_size = Vector2(minf(640.0, row.size.x), minf(640.0, row.size.x) * 0.75) if large else Vector2(168, 126))
		row.add_child(UiKit.col([frame, _text("Day %d" % int(p["day"]), 13, FADED)], 1))
	list.add_child(row)


func _days(list: VBoxContainer, s: GameSession, from: int) -> void:
	UiKit.clear(list)
	var all: Array = Scenes.book(s)
	if all.is_empty():
		list.add_child(_text("Nothing is written here yet. It begins on the third day, when two of them have an hour for each other.", 15, FADED))
	for d: Dictionary in all.slice(from, from + DAYS):
		var head: String = "Day %d" % int(d["day"])
		list.add_child(_text(head + (", the day of " + str(d["name"]) if d["name"] != "" else ""), 20, UiKit.SEPIA))
		for l: Dictionary in d["lines"]:
			var said: VBoxContainer = UiKit.col([], 2)
			said.visible = false
			for w: Dictionary in l["says"]:
				said.add_child(_text("%s: %s" % [w["who"], w["text"]], 15, FADED))
			var line: Button = LostPage._pen(l["text"], func() -> void: said.visible = not said.visible)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.alignment = HORIZONTAL_ALIGNMENT_LEFT
			list.add_child(line)
			list.add_child(said)
	if all.size() > from + DAYS:
		list.add_child(LostPage._pen("Older days", func() -> void: _days(list, s, from + DAYS)))
