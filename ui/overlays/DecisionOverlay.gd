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
	var cols: HBoxContainer = UiKit.row([], 22)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	if not people.is_empty():
		var faces: HBoxContainer = UiKit.row([], 4)
		for i: int in people.size():
			var h: HeroData = people[i]
			var words: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 14), UiKit.fit(h.given_name(), 24, UiKit.TEXT, "title"), UiKit.fit(Psyche.mood(h), 15, UiKit.SOFT)], -3)
			var plate: HeroPlate = HeroPlate.make(h, Vector2(100, 200), words)
			faces.add_child(UiKit.grow(plate))
			UiKit.slide_in(plate, Vector2(0, 30), 0.28, 0.1 * i)
		cols.add_child(UiKit.grow(faces, 0.36 * people.size()))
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
		b.custom_minimum_size.y = 56
		b.disabled = why != ""
		var line: VBoxContainer = UiKit.col([UiKit.fit((c["label"] as String).format(s.decision["values"]), 20, UiKit.TEXT if why == "" else UiKit.FAINT, "title"),
			_hint(why if why != "" else (c["hint"] as String).format(s.decision["values"]))], -4)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 14
		line.offset_right = -14
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(line)
		right.add_child(b)
	cols.add_child(UiKit.grow(right))


static func _when(s: GameSession) -> String:
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["id"] == s.decision.get("id", "") and ev["when"] in ["dawn", "revolt", "truth", "fairy", "village", "season", "saga", "errand", "read", "star", "watcher", "rift", "book", "ending"]:
			return "Day %d, dawn" % s.clock.day()
	return "After " + SideDoors.name_of(int(s.report["floor"])).replace("The ", "the ") if s.report.has("floor") else "After the expedition"


## What a choice leads to is never cut off: a long one takes two lines.
static func _hint(text: String) -> Control:
	return UiKit.fit(text, 15, UiKit.FAINT) if text.length() < 62 else UiKit.para(text, 13, UiKit.FAINT)
