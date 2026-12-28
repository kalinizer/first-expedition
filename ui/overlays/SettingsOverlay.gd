class_name SettingsOverlay extends Sheet
## Volume and mute. Kept outside the save, so they belong to the device and not to the account.


func _ready() -> void:
	setup("Sound", 0.52, 0.66, true, "sound")
	body.add_theme_constant_override("separation", 14)
	for row: Array in [["Music", "music"], ["Effects", "effects"]]:
		body.add_child(_slider(row[0], row[1]))
	var push: Control = Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(push)
	var b: Button = UiKit.button(_mute_text(), "", Callable(), "mute")
	b.pressed.connect(func() -> void:
		Sound.set_mute(not Sound.mute)
		b.text = _mute_text())
	body.add_child(b)


static func _mute_text() -> String:
	return "Sound is off. Turn it on" if Sound.mute else "Turn all sound off"


func _slider(text: String, which: String) -> Control:
	var number: Label = UiKit.label("", 20, UiKit.TEXT, "mono")
	number.custom_minimum_size.x = 44
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var name_label: Label = UiKit.label(text, 17, UiKit.TEXT, "strong")
	name_label.custom_minimum_size.x = 64
	var s: HSlider = HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.custom_minimum_size = Vector2(120, UiKit.TOUCH)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider", UiKit.box(UiKit.SLATE, UiKit.LINE, 3, 5.0))
	s.add_theme_stylebox_override("grabber_area", UiKit.box(UiKit.CYAN.darkened(0.35), UiKit.CYAN, 3, 5.0))
	s.add_theme_stylebox_override("grabber_area_highlight", UiKit.box(UiKit.CYAN.darkened(0.2), UiKit.CYAN, 3, 5.0))
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(state, _knob())
	s.value = float(Sound.levels[which]) * 100.0
	number.text = str(int(s.value))
	s.value_changed.connect(func(v: float) -> void:
		Sound.set_level(which, v / 100.0)
		number.text = str(int(v)))
	s.drag_ended.connect(func(_changed: bool) -> void:
		Sound.save_settings()
		if which == "effects":
			Sound.play("anvil"))
	return UiKit.row([name_label, s, number], 12)


static var _knob_image: ImageTexture
static func _knob() -> ImageTexture:
	if _knob_image == null:
		var i: Image = Image.create(18, 34, false, Image.FORMAT_RGBA8)
		i.fill(UiKit.CYAN)
		i.fill_rect(Rect2i(2, 2, 14, 30), UiKit.TEXT)
		i.fill_rect(Rect2i(8, 9, 2, 16), UiKit.LINE)
		_knob_image = ImageTexture.create_from_image(i)
	return _knob_image


func _exit_tree() -> void:
	Sound.save_settings()
