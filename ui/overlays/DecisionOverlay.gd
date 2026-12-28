class_name DecisionOverlay extends Sheet
## One question, after an expedition or at dawn. The people it is about are in the room. Every choice
## says what it costs before it is pressed.

signal decided


func _ready() -> void:
	var s: GameSession = GameState.session
	setup(s.decision["title"], 0.72, 0.9, false)
	title_row.add_child(UiKit.label(_when(s), 14, UiKit.FAINT))
	var people: HBoxContainer = UiKit.row([], 8)
	people.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for who: String in ["subject", "friend"]:
		var h: HeroData = s.hero(str(s.decision.get(who, "")))
		if h != null:
			var short: bool = get_viewport_rect().size.y < 400.0       # a small phone has no room for whole people
			people.add_child(UiKit.card(Portrait.of(h, 2, true) if short else UiKit.col([Portrait.of(h, 2), _centered(h.given_name())], 0), UiKit.SLATE, UiKit.LINE, 4.0))
	var text: Label = UiKit.para(s.decision["text"], 18, UiKit.TEXT)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var top: HBoxContainer = UiKit.row([people, text] if people.get_child_count() > 0 else [text], 16)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(top)
	for c: Dictionary in s.decision_choices():
		var why: String = s.choice_problem(c)
		var b: Button = UiKit.button("", "", func() -> void:
			if GameState.resolve_decision(c["id"])["ok"]:
				decided.emit()
				close())
		b.custom_minimum_size.y = 58
		b.disabled = why != ""
		var words: VBoxContainer = UiKit.col([UiKit.fit((c["label"] as String).format(s.decision["values"]), 18, UiKit.TEXT if why == "" else UiKit.FAINT, "strong"),
			UiKit.fit(why if why != "" else (c["hint"] as String).format(s.decision["values"]), 14, UiKit.FAINT)], 0)
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		words.offset_left = 14
		words.offset_right = -14
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(words)
		body.add_child(b)


func _centered(text: String) -> Label:
	var l: Label = UiKit.label(text, 14, UiKit.SOFT, "strong")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _when(s: GameSession) -> String:
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["id"] == s.decision.get("id", "") and ev["when"] == "dawn":
			return "Day %d, dawn" % s.clock.day()
	return "After Floor %d" % int(s.report["floor"]) if s.report.has("floor") else "After the expedition"
