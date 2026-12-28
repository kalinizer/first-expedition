class_name PersonRow extends RefCounted
## One person as a list line: face, name, stars, and a few words about why they are in this list.


static func make(h: HeroData, picked: bool, on_press: Callable, about: String = "", about_color: Color = UiKit.FAINT, narrow: bool = false) -> Button:
	var first: HBoxContainer = UiKit.row([UiKit.fit(h.given_name(), 17, UiKit.TEXT, "strong")], 6)
	if not narrow:
		first.add_child(UiKit.stars(h.star_rank, 11))
		first.add_child(UiKit.label("Lv %d" % h.level, 14, UiKit.SOFT, "mono"))
	var b: Button = UiKit.line_button(line(h, UiKit.col([first, UiKit.fit(about if about != "" else h.profession, 14, about_color)], -2)), picked, on_press, 54.0)
	return b


## A face standing on the line, with words beside it.
static func line(h: HeroData, words: Control) -> HBoxContainer:
	var face: Portrait = Portrait.of(h, 2, true)
	face.size_flags_vertical = Control.SIZE_SHRINK_END
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UiKit.row([face, words], 9)
