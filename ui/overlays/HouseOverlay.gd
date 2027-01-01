class_name HouseOverlay extends Sheet
## Who runs the base for you, and how you run it. Three offices or three questions, a column each; the rules of the High Keep below.

var rules: bool = false
var picked: Dictionary = {}            # office -> the person looked at for it
var _said: Label
var _turn: Button
var _cols: VBoxContainer


func _ready() -> void:
	setup("Who runs the house?", 1.0, 1.0, true, "hand")
	_said = UiKit.fit("", 15, UiKit.SOFT)
	head(_said)
	title_row.get_child(-2).visible = false          # the fitted label does the pushing
	_turn = UiKit.button("", "", func() -> void:
		rules = not rules
		_refresh(""), "log")
	head(_turn)
	_cols = UiKit.col([], 10)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh("")


func _refresh(text: String) -> void:
	_said.text = text if text != "" else "One of each. They hold for everybody." if rules else "They do these chores every dawn."
	_turn.text = "Officers" if rules else "Rules"
	UiKit.clear(_cols)
	if rules:
		_show_rules(GameState.session)
	else:
		_show_offices(GameState.session)


func _line() -> HBoxContainer:
	var line: HBoxContainer = UiKit.row([], 18)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(line)
	return line


func _beside(line: HBoxContainer, c: Control) -> void:
	if line.get_child_count() > 0:
		line.add_child(UiKit.hairline(true))
	line.add_child(UiKit.grow(c))


# ------------------------------------------------------------------ officers

func _show_offices(s: GameSession) -> void:
	var line: HBoxContainer = _line()
	for office: String in Officers.table()["offices"]:
		var row: Dictionary = Officers.row(office)
		var now: HeroData = Officers.holder(s, office)
		var list: VBoxContainer = UiKit.col([UiKit.para(row["does"], 15, UiKit.SOFT)], 6)
		if now != null:
			list.add_child(PersonRow.make(now, false, func() -> void: pass, "Has the job", UiKit.GOLD, true))
			list.add_child(UiKit.para(Officers.way_text(office, now), 15, UiKit.TEXT))
			if not Officers.works(now):
				list.add_child(UiKit.para("Hurt. Nothing gets done until they are up.", 15, UiKit.RED))
		else:
			var people: Array = s.heroes.duplicate()
			people.sort_custom(func(a: HeroData, b: HeroData) -> bool:
				var x: bool = Officers.problem(s, office, a.hero_id) == ""
				var y: bool = Officers.problem(s, office, b.hero_id) == ""
				return x if x != y else a.level > b.level if a.level != b.level else a.hero_id < b.hero_id)
			for h: HeroData in people:
				var why: String = Officers.problem(s, office, h.hero_id)
				list.add_child(PersonRow.make(h, picked.get(office, "") == h.hero_id, func() -> void:
					picked[office] = h.hero_id if why == "" else ""
					_refresh(why + "." if why != "" else Officers.way_text(office, h)),
					why if why != "" else "Level %d" % h.level, UiKit.FAINT if why != "" else UiKit.SOFT, true))
		var who: HeroData = s.hero(str(picked.get(office, "")))
		var go: Button
		if now != null:
			go = UiKit.button("Take it from them", "", func() -> void: _ask(office, "", "%s gave it back without a word." % now.given_name()))
		else:
			go = UiKit.button("Ask %s" % who.given_name() if who != null else "Ask somebody", "main" if who != null else "", func() -> void:
				_ask(office, who.hero_id, "%s has the job." % who.given_name()), "hand")
			go.disabled = who == null
		_beside(line, UiKit.col([UiKit.row([UiKit.glyph(row["icon"], 20, UiKit.GOLD if now != null else UiKit.SOFT), UiKit.fit(row["name"], 20, UiKit.GOLD if now != null else UiKit.TEXT, "title")], 8),
			UiKit.hairline(), UiKit.scroll(list), go], 7))


func _ask(office: String, id: String, words: String) -> void:
	var r: Dictionary = GameState.appoint(office, id)
	if r["ok"]:
		picked.clear()
	_refresh(words if r["ok"] else str(r["reason"]) + ".")


# ------------------------------------------------------------------ rules

func _show_rules(s: GameSession) -> void:
	var line: HBoxContainer = _line()
	for of: String in House.table()["groups"]:
		if of == "yard":                        # one switch: a row of its own below, or four columns would be too narrow to read
			continue
		var list: VBoxContainer = UiKit.col([], 8)
		for id: String in House.table()["decrees"]:
			if House.group(id) == of:
				list.add_child(_rule(s, id))
		_beside(line, UiKit.col([UiKit.section(House.table()["groups"][of]), UiKit.scroll(list)], 7))
	_cols.add_child(UiKit.hairline())
	_cols.add_child(_rule(s, "hired_teachers", true))
	if not House.open(s):
		_cols.add_child(UiKit.para("Three more can be read out once the High Keep stands.", 15, UiKit.FAINT))
		return
	line = _line()
	for id: String in House.table()["decrees"]:
		if House.group(id) == "":
			_beside(line, UiKit.scroll(_rule(s, id)))


## wide: the words beside the icon instead of under it, for a rule with a row of its own.
func _rule(s: GameSession, id: String, wide: bool = false) -> Control:
	var row: Dictionary = House.row(id)
	var on: bool = House.stands(s.citadel, id)
	var why: String = House.problem(s, id)
	var turn: Button = UiKit.button("Take down" if on else "Read out", "", func() -> void:
		var r: Dictionary = GameState.turn_decree(id)
		_refresh("It is up on the door." if r["ok"] and r["on"] else "It is down." if r["ok"] else str(r["reason"]) + "."))
	turn.disabled = why != ""
	turn.tooltip_text = why
	turn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_of: Label = UiKit.para(row["name"], 18, UiKit.GOLD if on else UiKit.TEXT)      # wraps where a title would be cut off
	name_of.add_theme_font_override("font", UiKit.font("title"))
	name_of.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_of.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var words: Label = UiKit.para(row["text"], 15, UiKit.TEXT if on else UiKit.SOFT)
	var out: VBoxContainer = UiKit.col([name_of, words], 2) if wide else UiKit.col([UiKit.row([UiKit.icon(row["icon"], 24), name_of, turn], 8), words], 5)
	if row.has("school"):
		var tonight: Array[Dictionary] = House.school(s, id)
		var gold: int = 0
		for l: Dictionary in tonight:
			gold += int(l["cost"])
		out.add_child(UiKit.para("Tonight: %d %s, %d gold." % [tonight.size(), "person" if tonight.size() == 1 else "people", gold] if not tonight.is_empty() else "Nobody is far enough behind, or the gold does not reach.", 15, UiKit.MARK))
	if why != "" and on:
		out.add_child(UiKit.para(why + ".", 15, UiKit.FAINT))
	if wide:
		out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return UiKit.row([UiKit.icon(row["icon"], 24), out, turn], 12)
	return out
