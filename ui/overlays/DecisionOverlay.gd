class_name DecisionOverlay extends Sheet
## One question after each expedition. Every choice says what it costs before it is pressed.

signal decided


func _ready() -> void:
	var s: GameSession = GameState.session
	setup(s.decision["title"], 0.66, 0.86, false)
	body.add_child(UiKit.para(s.decision["text"], 18, UiKit.TEXT))
	var push: Control = Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(push)
	for c: Dictionary in s.decision_choices():
		var why: String = s.choice_problem(c)
		var b: Button = UiKit.button("", "", func() -> void:
			if GameState.resolve_decision(c["id"])["ok"]:
				decided.emit()
				close())
		b.custom_minimum_size.y = 62
		b.disabled = why != ""
		var text: VBoxContainer = UiKit.col([UiKit.label((c["label"] as String).format(s.decision["values"]), 18, UiKit.TEXT if why == "" else UiKit.FAINT, "strong"),
			UiKit.label(why if why != "" else str(c["hint"]), 14, UiKit.FAINT)], 0)
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		text.offset_left = 14
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(text)
		body.add_child(b)
