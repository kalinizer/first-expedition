class_name DecisionOverlay extends Sheet
## One question, after an expedition or at dawn. The people it is about are in the room. Every choice
## says what it costs before it is pressed.

signal decided


func _ready() -> void:
	var s: GameSession = GameState.session
	setup("", 1.0, 1.0, false)
	body.get_child(0).visible = false              # no head line: the question is the title
	var people: Array[HeroData] = []
	for who: String in ["subject", "friend"]:
		var h: HeroData = s.hero(str(s.decision.get(who, "")))
		if h != null:
			people.append(h)
	lit_by(UiKit.rank_color(people[0].star_rank) if not people.is_empty() else PageGround.HOME)
	if str(s.decision.get("id", "")) in ["same_light", "last_door"]:       # the light of the plaza, and its three notes
		lit_by(Tune.LIGHT)
		Sound.tune(Tune.light(), 0.0, 0.6)
	var cols: HBoxContainer = UiKit.row([], 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	if not people.is_empty():
		var faces: LeanRow = LeanRow.new()                  # up to three edges of the screen, like the first panel of a page
		for i: int in people.size():
			var h: HeroData = people[i]
			var words: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 14), UiKit.fit(h.given_name(), 24, UiKit.TEXT, "title"), UiKit.fit(Psyche.mood(h), 15, UiKit.SOFT)], -3)
			var plate: HeroPlate = HeroPlate.make(h, Vector2(100, 200), words)
			words.offset_bottom = -16
			words.offset_left = 11 if i > 0 else 38         # the first one runs out over the edge of the screen
			faces.add_child(plate)
			UiKit.slide_in(plate, Vector2(0, 30), 0.28, 0.1 * i)
		var frame: MarginContainer = UiKit.pad(faces, 0)
		for side: Array in [["left", -40], ["top", -6], ["bottom", -12]]:
			frame.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
		cols.add_child(UiKit.grow(frame, 0.50 if people.size() == 1 else 0.86))
	var name_of: Label = UiKit.para(s.decision["title"], 30, UiKit.TEXT)
	name_of.add_theme_font_override("font", UiKit.font("title"))
	name_of.add_theme_constant_override("line_spacing", -6)
	var words: VBoxContainer = UiKit.col([UiKit.label(_when(s), 15, UiKit.MARK, "strong"), name_of, UiKit.para(s.decision["text"], 15, UiKit.TEXT)], 4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var right: VBoxContainer = UiKit.col([UiKit.scroll(words)], 7)
	for c: Dictionary in s.decision_choices():
		var why: String = s.choice_problem(c)
		var b: Button = UiKit.button("", "", func() -> void:
			if GameState.resolve_decision(c["id"])["ok"]:
				decided.emit()
				close())
		b.custom_minimum_size.y = 58
		b.disabled = why != ""
		var line: VBoxContainer = UiKit.col([UiKit.fit((c["label"] as String).format(s.decision["values"]), 20, UiKit.TEXT if why == "" else UiKit.FAINT, "title"),
			_hint(why if why != "" else (c["hint"] as String).format(s.decision["values"]))], -4)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 14
		line.offset_right = -14
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(line)
		UiKit.grow_to(b, line, 58.0)             # with larger text a hint takes a third line, and the button with it
		right.add_child(b)
	cols.add_child(UiKit.grow(right))
	ReadAloud.say("%s. %s" % [s.decision["title"], s.decision["text"]])
	tree_exited.connect(ReadAloud.hush)


static func _when(s: GameSession) -> String:
	if s.decision.get("id", "") == "first_night":
		return "Day 1, in the plaza"
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["id"] == s.decision.get("id", "") and ev["when"] in ["dawn", "revolt", "truth", "fairy", "village", "season", "saga", "errand", "read", "star", "watcher", "rift", "book", "ending"]:
			return "Day %d, dawn" % s.clock.day()
	return "After " + SideDoors.name_of(int(s.report["floor"])).replace("The ", "the ") if s.report.has("floor") else "After the expedition"


## What a choice leads to is never cut off: a long one takes two lines.
static func _hint(text: String) -> Control:
	return UiKit.fit(text, 15, UiKit.SOFT) if text.length() < 62 else UiKit.para(text, 13, UiKit.SOFT)
