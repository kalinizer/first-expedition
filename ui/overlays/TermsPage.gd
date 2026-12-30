class_name TermsPage extends Sheet
## The terms of the company in the story, and what somebody has written beside them since. Opened from the settings, also from the title,
## where there is only a file to read it from. It asks for nothing: a line at the foot says that it is part of the story.


func _ready() -> void:
	setup(Company.words("terms"), 0.7, 0.88, true, "log")
	var saved: Dictionary = saved_company()
	var list: VBoxContainer = UiKit.col([], 9)
	for t: Dictionary in Company.table()["terms"]:
		var id: String = str(t.get("claim", ""))
		var beside: String = Company.margin(saved, id) if id != "" else ""
		var number: Label = UiKit.label(str(int(t["n"])), 17, UiKit.MARK, "mono")
		number.custom_minimum_size.x = 24
		number.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var words: VBoxContainer = UiKit.col([UiKit.para(Company.claim(id) if id != "" else str(t["text"]), 17, UiKit.TEXT if beside == "" else UiKit.FAINT)], 0)
		if beside != "":
			words.add_child(by_hand(beside))
		list.add_child(UiKit.row([number, UiKit.grow(words)], 8))
	body.add_child(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)))
	body.add_child(UiKit.para(Company.words("note"), 13, UiKit.FAINT))


## Whatever somebody has written into the margin: always in the same hand.
static func by_hand(text: String, size_of: int = 20) -> Label:
	var l: Label = UiKit.para(text, size_of, UiKit.GOLD)
	l.add_theme_font_override("font", UiKit.font("quote"))
	return l


## What this account has found out so far, also before it has been opened.
static func saved_company() -> Dictionary:
	if GameState.session != null:
		return GameState.session.company
	var file: Dictionary = IronmanSerializer.newest(GameState.slot)
	return (file["data"] as Dictionary).get("company", {}) if file["status"] == IronmanSerializer.Status.OK else {}
