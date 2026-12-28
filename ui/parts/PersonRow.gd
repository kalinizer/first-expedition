class_name PersonRow extends RefCounted
## One person as a list button: face, name, stars, and one line about why they are in this list.


static func make(h: HeroData, picked: bool, on_press: Callable, about: String = "", about_color: Color = UiKit.FAINT, narrow: bool = false) -> Button:
	var b: Button = UiKit.button("", "gold" if picked else "", on_press)
	b.custom_minimum_size.y = 52
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var first: HBoxContainer = UiKit.row([UiKit.fit(h.given_name(), 16, UiKit.TEXT, "strong")], 6)
	if not narrow:
		first.add_child(UiKit.stars(h.star_rank, 10))
		first.add_child(UiKit.label("Lv %d" % h.level, 13, UiKit.SOFT))
	return UiKit.face_line(b, Portrait.of(h, 2, true), UiKit.col([first,
		UiKit.fit(about if about != "" else h.profession, 13, about_color)], 0))
