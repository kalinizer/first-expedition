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
	var head: String = ("You held the floor" if goblins else "It would have worked") if report["won"] else ("They got past you" if goblins else "It would have been a funeral")
	setup(head, 0.86, 0.9, false)
	title_row.add_child(UiKit.label("Mock battle, Floor %d, %d s" % [int(report["floor"]), roundi(float(report["seconds"]))], 15, UiKit.FAINT))
	body.add_child(DebriefOverlay.timeline_strip(report["timeline"]))
	var list: VBoxContainer = UiKit.col([], 5)
	for r: Dictionary in report["rows"]:
		list.add_child(_row(r))
	body.add_child(UiKit.scroll(list))
	var fell: int = (report["rows"] as Array).filter(func(r: Dictionary) -> bool: return r.get("fell", false)).size()
	body.add_child(UiKit.para(_lesson(fell), 15, UiKit.GOLD if fell > 0 and not goblins else UiKit.SOFT))
	body.add_child(UiKit.row([UiKit.grow(UiKit.button("Back to the base", "", func() -> void:
		GameState.clear_report()
		done.emit()
		close())), UiKit.grow(UiKit.button("Plan it again", "main", func() -> void:
		GameState.clear_report()
		again.emit()
		close()))], 8))


func _lesson(fell: int) -> String:
	if report["side"] == "monsters":
		return "Now you know what they are waiting for."
	if fell == 0:
		return "All of them were still standing at the end. The Tower does not promise the same."
	if fell >= (report["rows"] as Array).size():
		return "None of them would have come home."
	return "%s of them would not have come home." % ["One", "Two", "Three", "Four"][fell - 1]


func _row(r: Dictionary) -> Control:
	var h: HeroData = GameState.session.hero(r["id"])
	var line: HBoxContainer = UiKit.row([], 10)
	if h != null:
		line.add_child(Portrait.of(h, 1, true))
	line.add_child(UiKit.label(r["name"], 16, UiKit.TEXT, "strong"))
	line.add_child(UiKit.fit("%d damage, %s" % [int(r["damage"]), "1 kill" if int(r["kills"]) == 1 else "%d kills" % int(r["kills"])], 14, UiKit.SOFT))
	if float(r.get("loyalty", 0.0)) > 0.0:
		line.add_child(UiKit.label("Trusts you more", 14, UiKit.GREEN))
	line.add_child(UiKit.label("fell" if r.get("fell", false) else "standing", 14, UiKit.RED if r.get("fell", false) else UiKit.GREEN))
	return UiKit.card(line, UiKit.SLATE, UiKit.LINE, 6.0)
