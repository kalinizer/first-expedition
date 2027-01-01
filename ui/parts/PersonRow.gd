class_name PersonRow extends RefCounted
## One person as a list line: face, name, stars, and a few words about why they are in this list.

const TALL: float = 60.0


static func make(h: HeroData, picked: bool, on_press: Callable, about: String = "", about_color: Color = UiKit.FAINT, narrow: bool = false) -> Button:
	var first: HBoxContainer = UiKit.row([UiKit.named(h.given_name(), 17, UiKit.TEXT, 15, "strong")], 6)
	if not narrow:
		first.add_child(UiKit.stars(h.star_rank, 11))
		first.add_child(UiKit.label("Lv %d" % h.level, 15, UiKit.SOFT, "mono"))
	else:
		first.add_child(UiKit.stars(h.star_rank, 10))
	var second: HBoxContainer = UiKit.row([UiKit.fit(about if about != "" else h.profession, 15, about_color)], 6)
	if not narrow and WoundTag.hurt(h):
		second.add_child(UiKit.glyph("cross", 12, UiKit.RED))
		second.add_child(UiKit.label(WoundTag.left(h), 13, UiKit.RED, "mono"))
	var b: Button = UiKit.line_button(line(h, UiKit.col([first, second], -2), Vector2(46, TALL - 1.0) if narrow else Vector2(62, TALL - 1.0)), picked, on_press, TALL)
	(b.get_child(0) as Control).offset_left = 3
	if narrow:
		(b.get_child(0) as Control).offset_right = -4
		(b.get_child(0) as HBoxContainer).add_theme_constant_override("separation", 7)
	return b


## A face cut to the height of the line, with words beside it.
static func line(h: HeroData, words: Control, face: Vector2 = Vector2(46, 53)) -> HBoxContainer:
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UiKit.row([HeroPlate.face(h, face), words], 9)
