class_name ThumbKey extends Control
## The face of a key under the thumb: a line sign, the name, and its price under it. It lies over an ordinary button and reads the
## button's own words ("Flare 40", "Loose 15", "Press again"), so whoever sets those has nothing to know about how they look.

var sign: String = ""
var title: String = ""                 # stands in for the name when the button's words are a state, as with a formation
var _of: Button


## Turns a button into a key of this size. The button keeps its words, its press and its reasons to be shut.
static func dress(b: Button, sign_of: String, tall: Vector2 = Vector2(56, 56), name_of: String = "") -> ThumbKey:
	var k: ThumbKey = ThumbKey.new()
	k.sign = sign_of
	k.title = name_of
	k._of = b
	b.icon = null
	b.clip_text = true
	b.custom_minimum_size = tall
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.TRANSPARENT)
	b.add_theme_stylebox_override("normal", UiKit.cut(Color(UiKit.SLATE, 0.82)))
	b.add_theme_stylebox_override("hover", UiKit.cut(Color(UiKit.SLATE, 0.82)))
	b.add_theme_stylebox_override("pressed", UiKit.cut(Color("2b2326", 0.95), UiKit.MARK))
	b.add_theme_stylebox_override("disabled", UiKit.cut(Color(UiKit.SLATE, 0.66), Color("2a2224")))
	k.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.add_child(k)
	b.draw.connect(k.queue_redraw)            # new words or a new state redraw the button, and the button its face
	return k


## "Flare 40" is a name and a price; "12 s" is a wait; "Press again" is only words.
static func split(words: String) -> PackedStringArray:
	var last: String = words.get_slice(" ", words.get_slice_count(" ") - 1)
	if words.contains(" ") and (last.is_valid_int() or last == "free"):
		return PackedStringArray([words.trim_suffix(" " + last), last])
	return PackedStringArray([words, ""])


func _draw() -> void:
	var words: PackedStringArray = split(_of.text)
	var name_of: String = words[0]
	var below: String = words[1]
	if title != "":
		name_of = title
		below = _of.text if _of.text != title else ""
	var sure: bool = _of.text == "Press again"
	if sure:
		name_of = "Press again"
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(UiKit.EMBER, 0.55))
	var off: bool = _of.disabled
	var ink: Color = Color("85786a") if off else UiKit.TEXT
	var quiet: Color = ink if off or sure else UiKit.SOFT
	var sign_color: Color = Color("85786a") if off else UiKit.MARK
	if size.y < 56.0:                      # a low key has two lines: the sign stands beside the price
		var wide: float = 17.0 + (UiKit.font("mono").get_string_size(below, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(13)).x + 5.0 if below != "" else 0.0)
		draw_texture_rect(UiKit.glyph_texture(sign), Rect2((size.x - wide) / 2.0, 6, 17, 17), false, sign_color)
		draw_string(UiKit.font("mono"), Vector2((size.x - wide) / 2.0 + 22.0, 19.5), below, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(13), quiet)
		_line(name_of, "strong", size.y - 9.0, 14, ink)
		return
	draw_texture_rect(UiKit.glyph_texture(sign), Rect2((size.x - 20.0) / 2.0, 5.0 if below != "" else 10.0, 20, 20), false, sign_color)
	_line(name_of, "strong", 37.5 if below != "" else 44.0, 14, ink)
	if below != "":
		_line(below, "mono" if below.is_valid_int() else "label", 51.0, 13, quiet)


func _line(words: String, font: String, y: float, px: int, color: Color) -> void:
	var f: Font = UiKit.font(font)
	draw_string(f, Vector2(2, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, FightLettering.fitting(f, words, UiKit.pt(px), size.x - 6), color)
