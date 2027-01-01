class_name MockResultOverlay extends Sheet
## After a wargame: who won, what decided it, and what the leader made of being asked.

signal done
signal again

var report: Dictionary


static func make(r: Dictionary) -> MockResultOverlay:
	var o: MockResultOverlay = MockResultOverlay.new()
	o.report = r
	return o


func _ready() -> void:
	var goblins: bool = report["side"] == "monsters"
	var head_line: String = ("You held the floor" if goblins else "It would have worked") if report["won"] else ("They got past you" if goblins else "It would have been a funeral")
	var week: bool = report.has("week")
	if week:
		head_line = "The stair of the week is cleared" if report["won"] else "Not this week"
	setup(head_line, 1.0, 1.0, false, "plan")
	head(UiKit.label(("This week's floor, %d s" % roundi(float(report["seconds"]))) if week else "Mock battle, Floor %d, %d s" % [int(report["floor"]), roundi(float(report["seconds"]))], 15, UiKit.FAINT), true)
	body.add_child(DebriefOverlay.timeline_strip(report["timeline"], float(report["seconds"])))
	var people: HBoxContainer = UiKit.row([], 6)
	people.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for r: Dictionary in report["rows"]:
		people.add_child(UiKit.grow(_row(r)))
	DebriefOverlay.keep_width(people)
	for i: int in people.get_child_count():
		UiKit.slide_in(people.get_child(i), Vector2(0, 26), 0.26, 0.12 + 0.09 * i)
	body.add_child(people)
	var fell: int = (report["rows"] as Array).filter(func(r: Dictionary) -> bool: return r.get("fell", false)).size()
	var said: Label = UiKit.para(_lesson(fell), 15, UiKit.GOLD if fell > 0 and not goblins else UiKit.SOFT)
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var home: Button = UiKit.button("Back to the base", "", func() -> void:
		GameState.clear_report()
		done.emit()
		close(), "back")
	var more: Button = UiKit.button("Plan it again", "main", func() -> void:
		GameState.clear_report()
		again.emit()
		close(), "plan")
	more.visible = not week
	home.custom_minimum_size.y = 56
	more.custom_minimum_size = Vector2(170, 56)
	body.add_child(UiKit.row([said, home, more], 8))


func _lesson(fell: int) -> String:
	if report.has("week"):
		return "%s It is in the code of your house now, for whoever had the same five." % Weekly.result(Weekly.mine(GameState.session))
	if report["side"] == "monsters":
		return "Now you know what they are waiting for."
	if fell == 0:
		return "All of them were still standing at the end. The Tower does not promise the same."
	if fell >= (report["rows"] as Array).size():
		return "None of them would have come home."
	return "%s of them would not have come home." % ["One", "Two", "Three", "Four"][fell - 1]


func _row(r: Dictionary) -> Control:
	var fell: bool = r.get("fell", false)
	var c: VBoxContainer = UiKit.col([DebriefOverlay._line("skull" if fell else "check", "Fell" if fell else "Standing", UiKit.RED if fell else UiKit.GREEN)], -2)
	if float(r.get("loyalty", 0.0)) > 0.0:
		c.add_child(DebriefOverlay._line("up", "Trusts you more", UiKit.GREEN))
	var h: HeroData = GameState.session.hero(r["id"])
	for one: Dictionary in report.get("lent", []):
		if one["hero_id"] == r["id"]:
			h = HeroData.from_dict(one)
	return DebriefOverlay.tally(h, r, c, fell)
