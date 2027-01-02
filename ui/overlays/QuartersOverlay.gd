class_name QuartersOverlay extends Sheet
## Three terraces, three columns. Choose someone, then the floor they should sleep on.

var picked: String = ""
var _cols: HBoxContainer
var _said: Label


func _ready() -> void:
	setup("Who sleeps where?", 1.0, 1.0, true, "bed")
	_said = UiKit.fit("", 15, UiKit.SOFT)
	head(_said)
	title_row.get_child(-2).visible = false          # the fitted label does the pushing
	_cols = UiKit.row([], 18)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh("Choose someone, then a floor. Moving down hurts.")


func _refresh(text: String) -> void:
	_said.text = text
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	var who: HeroData = s.hero(picked)
	for t: int in [1, 2, 3]:
		var row: Dictionary = CitadelState.terrace_row(t)
		var list: VBoxContainer = UiKit.col([], 0)
		var n: int = 0
		var empty: Array[Dictionary] = Bearing.empty_beds(s, t)      # first, where they cannot be scrolled past
		for f: Dictionary in empty:
			list.add_child(_empty_bed(f))
		for h: HeroData in s.heroes:
			if h.terrace == t:
				n += 1
				list.add_child(PersonRow.make(h, h.hero_id == picked, func() -> void:
					picked = "" if picked == h.hero_id else h.hero_id
					_refresh("Now a floor for %s." % h.given_name() if picked != "" else "Choose someone, then a floor."),
					Psyche.mood(h), UiKit.GREEN if h.loyalty >= 75.0 else UiKit.RED if h.stress >= 65.0 or h.loyalty < 25.0 else UiKit.FAINT))
		if n == 0 and empty.is_empty():
			list.add_child(UiKit.pad(UiKit.para("Nobody sleeps here yet. Touch somebody on another floor, then this one.", 15, UiKit.FAINT), 0, 8))
		var beds: int = s.citadel.terrace_beds(t)
		var gives: String = {1: "Straw, and company", 2: "Rest +10%, loyalty +1 every two days", 3: "Rest +20%, loyalty +2 a day"}[t]
		var ruin: bool = not Wards.open(s.citadel, t)
		var shut: bool = ruin or t == 3 and not s.citadel.built("quarters")
		var top: VBoxContainer = UiKit.col([UiKit.row([UiKit.fit(row["name"], 20, UiKit.GOLD if t == 3 else UiKit.TEXT, "title"), UiKit.label("%d/%d" % [n, beds] if t > 1 else str(n), 20, UiKit.SOFT, "mono")]),
			UiKit.fit(gives if not shut else "Still a ruin. Clear the stairs first" if ruin else "The Vanguard Quarters are not built", 15, UiKit.SOFT),
			UiKit.cost("gold", "%d a day each" % int(row["upkeep"])) if int(row["upkeep"]) > 0 else UiKit.label("Costs nothing", 15, UiKit.FAINT)], 0)
		var go: Button = UiKit.button("Move %s here" % who.given_name() if who != null else "Move here", "main" if who != null else "", func() -> void:
			var r: Dictionary = GameState.assign_terrace(picked, t)
			var name_of: String = GameState.session.hero(picked).given_name()
			if r["ok"]:
				picked = ""
			_refresh("%s has moved." % name_of if r["ok"] else str(r["reason"]) + "."), "bed")
		go.disabled = who == null or who.terrace == t or shut
		if t > 1:
			_cols.add_child(UiKit.hairline(true))
		_cols.add_child(UiKit.grow(UiKit.col([top, UiKit.hairline(), UiKit.scroll(list), go], 7)))


## A bed that was somebody's: the frame with nothing in it, and their name. It cannot be pressed.
func _empty_bed(f: Dictionary) -> Control:
	var frame: Control = Control.new()
	frame.custom_minimum_size = Vector2(52, PersonRow.TALL)
	frame.draw.connect(func() -> void:
		frame.draw_rect(Rect2(6, 14, 40, 32), Color(UiKit.FAINT, 0.9), false, 1.5)
		frame.draw_rect(Rect2(10, 18, 9, 24), Color(UiKit.FAINT, 0.5), false, 1.0)    # the pillow, smooth
		frame.draw_line(Vector2(6, 46), Vector2(6, 52), Color(UiKit.FAINT, 0.9), 1.5)
		frame.draw_line(Vector2(46, 46), Vector2(46, 52), Color(UiKit.FAINT, 0.9), 1.5))
	var words: VBoxContainer = UiKit.col([UiKit.fit(str(f["name"]).get_slice(" ", 0), 17, UiKit.SOFT, "strong"),
		UiKit.fit("Empty bed", 15, UiKit.RED)], -2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UiKit.row([frame, words], 11)
