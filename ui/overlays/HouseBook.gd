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


func _days(list: VBoxContainer, s: GameSession, from: int) -> void:
	UiKit.clear(list)
	var all: Array = Scenes.book(s)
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
