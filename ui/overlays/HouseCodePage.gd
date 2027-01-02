class_name HouseCodePage extends Sheet
## The code of this house to send to somebody, and a place to put in theirs. What comes out of it is shown as it is on a server: a small
## drawing, the names, the wall. Where both have the same seed, beside each other who lives here and who lives there. See HouseCode.

var _field: LineEdit
var _out: VBoxContainer
var _said: Label


func _ready() -> void:
	setup("Whose house is it?", 0.92, 0.96, true, "eye")
	var code: String = HouseCode.make(GameState.session)
	var copy: Button = UiKit.button("Copy the code of this house", "main", func() -> void:
		DisplayServer.clipboard_set(code)
		_said.text = "Copied. Whoever has the game can look at your house with it.", "log")
	_said = UiKit.para("%d letters. In it: who lives here, who died, how far you got. Nothing about you or this device." % code.length(), 14, UiKit.FAINT)
	_field = LineEdit.new()
	_field.placeholder_text = "Somebody else's code"
	_field.max_length = HouseCode.LONGEST
	_field.clear_button_enabled = true
	_field.custom_minimum_size.y = UiKit.TOUCH
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.text_submitted.connect(look)
	var paste: Button = UiKit.button("Paste", "", func() -> void:
		_field.text = DisplayServer.clipboard_get().strip_edges().left(HouseCode.LONGEST)
		look(_field.text))
	var see: Button = UiKit.button("Look", "", func() -> void: look(_field.text))
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(UiKit.row([copy, UiKit.grow(_said)], 12))
	body.add_child(UiKit.row([_field, paste, see], 8))
	_out = UiKit.col([], 6)
	body.add_child(UiKit.scroll(UiKit.pad(_out, 0, 0, 8, 0)))


func look(typed: String) -> void:
	UiKit.clear(_out)
	var h: Dictionary = HouseCode.read(typed)
	if h.is_empty():
		_out.add_child(UiKit.para("That is not a whole code. Perhaps a piece of it is missing.", 15, UiKit.SOFT))
		return
	var s: GameSession = GameState.session
	_out.add_child(UiKit.section(h["name"] if h["name"] != "" else "A house without a name", HouseName.name_of(h["title"])))
	var far: FarBase = FarBase.new()               # only its drawing is wanted
	var view: Control = far.drawing(h)
	view.tree_exited.connect(far.queue_free)
	_out.add_child(view)
	_out.add_child(UiKit.para("%sDay %d. %d live there. Floor %d is behind them. %s" % ["In %s. " % h["world"] if h["world"] != "" else "", h["day"], h["people"], h["floor"],
		"There is no name on their wall." if int(h["dead"]) == 0 else "1 name on their wall." if int(h["dead"]) == 1 else "%d names on their wall." % h["dead"]], 17, UiKit.TEXT))
	_week(h)
	var both: Array[Dictionary] = HouseCode.compare(s, h)
	if int(h["root"]) == s.root:
		_out.add_child(UiKit.section("The same seed", "%d called by both" % both.size()))
		for b: Dictionary in both:
			_out.add_child(UiKit.row([UiKit.grow(UiKit.fit(b["name"], 16, UiKit.TEXT, "strong")), UiKit.grow(_state("Here", b["here"])), UiKit.grow(_state("There", b["there"]))], 10))
		if both.is_empty():
			_out.add_child(UiKit.para("Nobody has come to both houses yet. The more of you summon from this seed, the more often it happens.", 15, UiKit.SOFT))
	_out.add_child(UiKit.section("Who lives there", str((h["who"] as Array).size())))
	for p: Dictionary in h["who"]:
		_out.add_child(UiKit.row([UiKit.grow(UiKit.fit(p["name"], 16, UiKit.TEXT, "strong")), UiKit.stars(int(p["star"]), 11), UiKit.grow(UiKit.fit("%s, since Day %d" % [p["profession"], p["day"]], 14, UiKit.SOFT))], 10))
	if not (h["wall"] as Array).is_empty():
		_out.add_child(UiKit.section("On their wall"))
		var names: Array = (h["wall"] as Array).map(func(w: Dictionary) -> String: return "%s, %s, Day %d" % [w["name"], SideDoors.name_of(int(w["floor"])) if int(w["floor"]) > 0 else "at home", w["day"]])
		names.reverse()
		_out.add_child(UiKit.para(". ".join(names) + ".", 15, UiKit.VIOLET))


static func _state(where: String, text: String) -> Label:
	return UiKit.fit("%s: %s" % [where, text], 14, UiKit.SOFT if text.begins_with("Alive") else UiKit.VIOLET)


## The floor of the week, where both had the same.
func _week(h: Dictionary) -> void:
	var w: Dictionary = h["weekly"]
	if w.is_empty() or int(w["week"]) != Weekly.number(Time.get_unix_time_from_system()):
		return
	var m: Dictionary = Weekly.mine(GameState.session)
	_out.add_child(UiKit.section(Weekly.table()["title"]))
	_out.add_child(UiKit.para("There: %s" % Weekly.result(w), 15))
	_out.add_child(UiKit.para("Here: %s" % Weekly.result(m) if int(m.get("week", -1)) == int(w["week"]) else "You have not been up yet.", 15))
