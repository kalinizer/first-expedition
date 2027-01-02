class_name HandWriting extends RefCounted
## What somebody wrote, as they wrote it: everybody leans, spaces and presses a little differently, and always the same way. A tap shows
## it in plain letters, for whoever cannot read it.

static var _hands: Dictionary = {}


static func of(writer: String) -> Font:
	if not _hands.has(writer):
		var rng: DeterministicStream = DeterministicStream.new(DeterministicStream.hash_text("hand " + writer))
		var f: FontVariation = FontVariation.new()
		f.base_font = UiKit.font("quote")
		var lean: float = rng.range_f(-0.16, 0.24)
		f.variation_transform = Transform2D(Vector2(rng.range_f(0.86, 1.14), 0.0), Vector2(lean, 1.0), Vector2.ZERO)
		f.variation_embolden = rng.range_f(-0.25, 0.55)
		f.spacing_glyph = rng.range_i(-1, 1)
		f.spacing_space = rng.range_i(-1, 4)
		_hands[writer] = f
	return _hands[writer]


## A written piece. before: what is said about it, in print.
static func piece(writer: String, before: String, text: String, ink: Color, size: int = 20) -> Control:
	var words: Label = UiKit.para(text, size, ink)
	var said: Label = UiKit.label(before, 15, ink.lightened(0.25))
	var by_hand: Callable = func(on: bool) -> void:
		words.set_meta("by_hand", on)
		words.add_theme_font_override("font", of(writer) if on else UiKit.font("body"))
		words.add_theme_font_size_override("font_size", UiKit.pt(size if on else 15))
		words.add_theme_constant_override("line_spacing", -7 if on else 2)
	by_hand.call(true)
	words.mouse_filter = Control.MOUSE_FILTER_PASS
	words.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not (e as InputEventMouseButton).pressed:
			by_hand.call(not words.get_meta("by_hand")))
	words.accessibility_name = text
	return UiKit.col([said, words], 0)
