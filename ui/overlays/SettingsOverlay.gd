class_name SettingsOverlay extends Sheet
## Sound and motion on the left, what the hands do on the right. Kept outside the save, so the choices
## belong to the device and not to the account.

const HOW: Array[Array] = [
	["In the base", [["hand", "Tap someone to read about them. Hold them, then drop them on a building to give them work."], ["world", "Drag to look around. Pinch to come closer."]]],
	["In the Tower", [["next", "Drag from your people to where they should go. From anywhere else, hold first. It costs Command Energy."],  ["world", "Drag the ground to look around. Pinch to come closer."], ["flare", "Tap the ground for a flare. They gather there."]]],
	["What lasts", [["cross", "Wounds take days. The cots make them shorter."], ["skull", "The dead stay dead. Their names go to the Archive."]]],
]


signal _shake_row                  # "Less movement" switches the shake off too, and its row must say so

var _told: Label


func _ready() -> void:
	setup("What should change?", 0.86, 0.90, true, "gear")
	var left: VBoxContainer = UiKit.col([UiKit.section("Sound")], 8)
	for row: Array in [["Music", "music"], ["Effects", "effects"], ["Voices", "voices"], ["Around you", "around"]]:
		left.add_child(_slider(row[0], row[1]))
	left.add_child(_switch("All sound", func() -> bool: return not Sound.mute, func() -> void: Sound.set_mute(not Sound.mute), "sound", "mute"))
	left.add_child(UiKit.pad(UiKit.section("Screen"), 0, 6, 0, 0))
	left.add_child(_levels())
	left.add_child(_switch("Save battery", func() -> bool: return Pace.saver, func() -> void:
		Pace.set_saver(not Pace.saver)
		_save("saver", Pace.saver), "check", "cross"))
	left.add_child(UiKit.para("30 pictures a second instead of 60. Less heat, and steadier on older phones.", 13))
	left.add_child(_switch("Less movement", func() -> bool: return not UiKit.motion, func() -> void:
		UiKit.motion = not UiKit.motion
		MasterCamera.shaking = UiKit.motion
		_save("motion", UiKit.motion)
		_save("shake", MasterCamera.shaking)
		_shake_row.emit(), "pause", "play"))
	left.add_child(_switch("Left-handed", func() -> bool: return UiKit.left_handed, func() -> void:
		UiKit.set_left_handed(not UiKit.left_handed)
		_save("left_handed", UiKit.left_handed), "hand", "hand"))
	if OS.has_feature("mobile"):         # a window on a desk already has the shape somebody gave it
		left.add_child(_switch("Fights upright, one hand", func() -> bool: return UiKit.upright, func() -> void:
			UiKit.upright = not UiKit.upright
			_save("upright", UiKit.upright), "hand", "hand"))
	left.add_child(_switch("Larger text", func() -> bool: return UiKit.large, func() -> void:
		UiKit.set_large(not UiKit.large)
		_save("large_text", UiKit.large), "eye", "eye"))
	var shake: Control = _switch("Camera shake", func() -> bool: return MasterCamera.shaking, func() -> void:
		MasterCamera.shaking = not MasterCamera.shaking
		_save("shake", MasterCamera.shaking), "play", "pause")
	left.add_child(shake)
	_shake_row.connect(func() -> void: (shake.get_meta("show") as Callable).call())
	left.add_child(_switch("Vibration", func() -> bool: return Buzz.on, func() -> void:
		Buzz.on = not Buzz.on
		_save("vibration", Buzz.on)
		Buzz.feel("order"), "alert", "pause"))
	left.add_child(_switch("Captions", Captions.wanted, func() -> void:
		Captions.on = not Captions.on
		_save("captions", Captions.on), "sound", "mute"))
	if ReadAloud.can():
		left.add_child(_switch("Read it to me", func() -> bool: return ReadAloud.on, func() -> void:
			ReadAloud.hush()
			ReadAloud.on = not ReadAloud.on
			_save("read_aloud", ReadAloud.on)
			ReadAloud.say("This is how it sounds."), "sound", "mute"))
	left.add_child(UiKit.pad(UiKit.section("Fights"), 0, 6, 0, 0))
	left.add_child(_switch("Numbers and bars", func() -> bool: return ArenaView.numbers, func() -> void:
		ArenaView.numbers = not ArenaView.numbers
		_save("fight_numbers", ArenaView.numbers), "eye", "eye"))
	left.add_child(_switch("Slow as somebody falls", func() -> bool: return GameState.slow_when_falling, func() -> void:
		GameState.slow_when_falling = not GameState.slow_when_falling
		_save("slow_when_falling", GameState.slow_when_falling), "alert", "play"))
	left.add_child(UiKit.pad(UiKit.section("Time in the base"), 0, 6, 0, 0))
	left.add_child(_switch("Slow down for news", func() -> bool: return GameState.slow_for_news, func() -> void:
		GameState.slow_for_news = not GameState.slow_for_news
		_save("slow_for_news", GameState.slow_for_news), "alert", "play"))
	var right: VBoxContainer = UiKit.col([], 8)
	right.add_child(UiKit.section("Feedback"))
	right.add_child(FeedbackBox.new())
	_told = UiKit.para("For a bug: your save, the log and a picture in one file. The game sends nothing itself. Build %s." % Report.build(), 13)
	var tell: Button = UiKit.button("Report a problem", "", _report, "alert")
	tell.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(UiKit.row([tell, UiKit.grow(_told)], 12))
	if GameState.session != null and GameState.link == null:
		var kept: Label = UiKit.para("One file with your account in it, for another device or to put away. It opens from the first screen, and never turns back time.", 13)
		var copy: Button = UiKit.button("Copy of the save", "", func() -> void: CopyOfSave.keep(func(words: String) -> void: kept.text = words), "log")
		copy.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		right.add_child(UiKit.row([copy, UiKit.grow(kept)], 12))
	var main: Node = get_tree().get_first_node_in_group("main")
	if main != null and (main.citadel != null or main.arena != null) and GameState.session != null:
		var still: Button = UiKit.button("Take a picture", "", func() -> void:
			var close_over: Array = main.find_children("*", "Sheet", true, false) + main.find_children("*", "SidePanel", true, false)
			for c: Node in close_over:
				c.queue_free()
			main._next(main.hold_still), "eye")
		still.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		right.add_child(UiKit.row([still, UiKit.grow(UiKit.para("Everybody holds still, and you can look from anywhere.", 13))], 12))
		if main.arena == null and main.citadel != null:
			var bare: Button = UiKit.button("Only the yard", "", func() -> void:
				var pages: Array = main.find_children("*", "Sheet", true, false) + main.find_children("*", "SidePanel", true, false)
				for c: Node in pages:
					c.queue_free()
				main._next(main.only_the_yard), "eye")
			bare.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			right.add_child(UiKit.row([bare, UiKit.grow(UiKit.para("No words and no buttons, and time goes on. A tap brings them back.", 13))], 12))
	var terms: Button = UiKit.button("Terms", "", func() -> void: add_child(TermsPage.new()), "log")
	terms.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(UiKit.row([terms, UiKit.grow(UiKit.para("What %s says it owes you. Part of the story." % Tables.word("client"), 13))], 12))
	var credits: Button = UiKit.button("Credits", "", func() -> void: add_child(CreditsPage.new()), "log")
	credits.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(UiKit.row([credits, UiKit.grow(UiKit.para("Who made what is in the game, and under which licence.", 13))], 12))
	for part: Array in HOW:
		right.add_child(UiKit.pad(UiKit.section(part[0]), 0, 4 if right.get_child_count() > 0 else 0, 0, 0))
		for line: Array in part[1]:
			var g: TextureRect = UiKit.glyph(line[0], 18, UiKit.MARK)
			g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			right.add_child(UiKit.row([g, UiKit.para(line[1] if OS.has_feature("mobile") else (line[1] as String).replace("Pinch", "Turn the wheel"), 15, UiKit.TEXT)], 10))
	var cols: HBoxContainer = UiKit.row([UiKit.grow(UiKit.scroll(UiKit.pad(left, 0, 0, 4, 0)), 0.62), UiKit.hairline(true), UiKit.grow(UiKit.scroll(UiKit.pad(right, 0, 0, 8, 0)))], 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)


## The picture is of what lies under this page.
func _report() -> void:
	var picture: Image = null
	if DisplayServer.get_name() != "headless":
		visible = false
		await RenderingServer.frame_post_draw
		picture = get_viewport().get_texture().get_image()
		visible = true
	var path: String = Report.write(GameState.session, picture)
	if path == "":
		_told.text = "The file could not be written. Is the disk full?"
		return
	_told.text = "Saved as %s. Send that file to whoever gave you the game." % path.get_file()
	if DisplayServer.get_name() != "headless" and not OS.has_feature("mobile"):
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(path))


## How much the picture may cost. It takes hold at once; only the finer models wait until the next place is built.
func _levels() -> Control:
	var say: Label = UiKit.para("", 13)
	var line: HBoxContainer = UiKit.row([], 4)
	var all: ButtonGroup = ButtonGroup.new()
	Quality.get_value("scale")
	for l: String in Quality.LEVELS:
		var b: Button = UiKit.button(l.capitalize(), "", Callable())
		b.toggle_mode = true
		b.button_group = all
		b.button_pressed = l == Quality.level
		b.pressed.connect(func() -> void:
			Quality.set_level(l)
			say.text = Quality.LABELS[l])
		line.add_child(UiKit.grow(b))
	say.text = Quality.LABELS[Quality.level]
	return UiKit.col([line, say], 4)


## A name, and a button that says what it is now.
func _switch(text: String, now: Callable, flip: Callable, sign_on: String, sign_off: String) -> Control:
	var b: Button = UiKit.button("", "", Callable(), sign_on)
	b.custom_minimum_size.x = 84
	var show_it: Callable = func() -> void:
		b.text = "On" if now.call() else "Off"
		b.icon = UiKit.glyph_texture(sign_on if now.call() else sign_off)
	b.pressed.connect(func() -> void:
		flip.call()
		show_it.call())
	show_it.call()
	var line: HBoxContainer = UiKit.row([UiKit.fit(text, 17, UiKit.TEXT, "strong"), b], 12)
	line.set_meta("show", show_it)
	return line


## Whether menus slide and fade, and how big the words are, from the same file as the volumes.
static func load_client() -> void:
	var c: ConfigFile = ConfigFile.new()
	if c.load(Sound.settings_path) != OK:
		return
	UiKit.motion = bool(c.get_value("client", "motion", UiKit.motion))
	UiKit.set_left_handed(bool(c.get_value("client", "left_handed", false)))
	UiKit.set_large(bool(c.get_value("client", "large_text", UiKit.large)))
	GameState.slow_for_news = bool(c.get_value("client", "slow_for_news", GameState.slow_for_news))
	MasterCamera.shaking = bool(c.get_value("client", "shake", MasterCamera.shaking))
	UiKit.upright = bool(c.get_value("client", "upright", UiKit.upright))
	Buzz.on = bool(c.get_value("client", "vibration", Buzz.on))
	Captions.on = bool(c.get_value("client", "captions", false))
	ArenaView.numbers = bool(c.get_value("client", "fight_numbers", true))
	GameState.slow_when_falling = bool(c.get_value("client", "slow_when_falling", true))
	RosterOverlay.order = str(c.get_value("client", "people_by", "rank"))
	if not RosterOverlay.ORDERS.has(RosterOverlay.order):
		RosterOverlay.order = "rank"
	ReadAloud.on = bool(c.get_value("client", "read_aloud", false))
	Pace.set_saver(bool(c.get_value("client", "saver", false)))


static func _save(key: String, value: bool) -> void:
	keep(key, value)


static func keep(key: String, value: Variant) -> void:
	var c: ConfigFile = ConfigFile.new()
	c.load(Sound.settings_path)
	c.set_value("client", key, value)
	c.save(Sound.settings_path)


func _slider(text: String, which: String) -> Control:
	var number: Label = UiKit.label("", 17, UiKit.TEXT, "mono")
	number.custom_minimum_size.x = 44
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var name_label: Label = UiKit.label(text, 17, UiKit.TEXT, "strong")
	name_label.custom_minimum_size.x = 92
	var s: HSlider = slide(0, 100, 5, float(Sound.levels[which]) * 100.0)
	number.text = str(int(s.value))
	s.value_changed.connect(func(v: float) -> void:
		Sound.set_level(which, v / 100.0)
		number.text = str(int(v)))
	s.drag_ended.connect(func(_changed: bool) -> void:
		Sound.save_settings()
		if which in ["effects", "voices"]:
			Sound.play("anvil" if which == "effects" else "hurt"))
	return UiKit.row([name_label, s, number], 12)


## The slider every screen uses.
static func slide(least: float, most: float, step: float, value: float) -> HSlider:
	var s: HSlider = HSlider.new()
	s.min_value = least
	s.max_value = most
	s.step = step
	s.custom_minimum_size = Vector2(120, UiKit.TOUCH)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider", UiKit.box(UiKit.SLATE, UiKit.LINE, 3, 5.0))
	s.add_theme_stylebox_override("grabber_area", UiKit.box(UiKit.MARK.darkened(0.35), UiKit.MARK, 3, 5.0))
	s.add_theme_stylebox_override("grabber_area_highlight", UiKit.box(UiKit.MARK.darkened(0.2), UiKit.MARK, 3, 5.0))
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(state, _knob())
	s.value = value
	return s


static var _knob_image: ImageTexture
static func _knob() -> ImageTexture:
	if _knob_image == null:
		var i: Image = Image.create(18, 34, false, Image.FORMAT_RGBA8)
		i.fill(UiKit.MARK)
		i.fill_rect(Rect2i(2, 2, 14, 30), UiKit.TEXT)
		i.fill_rect(Rect2i(8, 9, 2, 16), UiKit.LINE)
		_knob_image = ImageTexture.create_from_image(i)
	return _knob_image


func _exit_tree() -> void:
	Sound.save_settings()
