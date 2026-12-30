class_name SpeedStrip extends HBoxContainer
## How fast the base lives: standing still, and one to five times. One touch each, and the one that counts is lit.

const CELL: float = 48.0

var _cells: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	for speed: int in GameState.FASTEST + 1:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(CELL, 50)
		b.focus_mode = Control.FOCUS_NONE
		b.accessibility_name = "Pause" if speed == 0 else "Speed %dx" % speed
		b.pressed.connect(func() -> void: GameState.set_speed(speed))
		if speed == 0:
			var sign_of: TextureRect = UiKit.glyph("pause", 18)
			sign_of.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			sign_of.offset_top = 14
			sign_of.offset_bottom = -14
			b.add_child(sign_of)
		else:
			b.text = "%dx" % speed
			b.add_theme_font_override("font", UiKit.font("mono"))
			b.add_theme_font_size_override("font_size", 17)
		add_child(b)
		_cells.append(b)
	EventBus.speed_changed.connect(func(_speed: int, _why: String) -> void: show_speed())
	show_speed()


func show_speed() -> void:
	for i: int in _cells.size():
		var on: bool = i == GameState.speed
		var lit: StyleBoxFlat = UiKit.box(Color(UiKit.MARK, 0.17 if on else 0.0), UiKit.MARK, 0, 0.0, 0)
		lit.border_width_bottom = 3 if on else 0
		for state: String in ["normal", "hover", "pressed"]:
			_cells[i].add_theme_stylebox_override(state, lit)
		var ink: Color = UiKit.MARK if on else UiKit.SOFT
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_cells[i].add_theme_color_override(state, ink)
		if i == 0:
			(_cells[i].get_child(0) as TextureRect).self_modulate = ink
