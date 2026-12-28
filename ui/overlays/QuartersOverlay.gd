class_name QuartersOverlay extends Sheet
## Three terraces, three columns. Choose someone, then the floor they should sleep on.

var picked: String = ""
var _cols: HBoxContainer
var _said: Label


func _ready() -> void:
	setup("Who sleeps where", 0.96, 0.95)
	_said = UiKit.fit("", 15, UiKit.SOFT)
	title_row.add_child(_said)
	title_row.move_child(_said, 1)
	title_row.get_child(2).visible = false
	_cols = UiKit.row([], 10)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh("Choose someone, then a floor. Moving down hurts more than staying down.")


func _refresh(text: String) -> void:
	_said.text = text
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	var who: HeroData = s.hero(picked)
	for t: int in [1, 2, 3]:
		var row: Dictionary = CitadelState.terrace_row(t)
		var list: VBoxContainer = UiKit.col([], 5)
		var n: int = 0
		for h: HeroData in s.heroes:
			if h.terrace == t:
				n += 1
				list.add_child(PersonRow.make(h, h.hero_id == picked, func() -> void:
					picked = "" if picked == h.hero_id else h.hero_id
					_refresh("Now a floor for %s." % h.given_name() if picked != "" else "Choose someone, then a floor."),
					Psyche.mood(h), UiKit.GREEN if h.loyalty >= 75.0 else UiKit.RED if h.stress >= 65.0 or h.loyalty < 25.0 else UiKit.FAINT))
		var beds: int = s.citadel.terrace_beds(t)
		var gives: String = {1: "Straw, and company", 2: "Rest is worth 10% more. Loyalty +1 every two days", 3: "Rest is worth 20% more. Loyalty +2 a day"}[t]
		var shut: bool = t == 3 and not s.citadel.built("quarters")
		var head: VBoxContainer = UiKit.col([UiKit.row([UiKit.fit(row["name"], 18, UiKit.GOLD if t == 3 else UiKit.TEXT, "title"), UiKit.label("%d/%d" % [n, beds] if t > 1 else str(n), 14, UiKit.SOFT, "mono")]),
			UiKit.para(gives if not shut else "The Vanguard Quarters are not built. They cost %s Gold." % UiKit.commas(s.citadel.upgrade_cost("quarters")), 13, UiKit.FAINT),
			UiKit.label("%d Gold a day for each" % int(row["upkeep"]) if int(row["upkeep"]) > 0 else "No extra cost", 13, UiKit.FAINT)], 2)
		var go: Button = UiKit.button("Move %s here" % who.given_name() if who != null else "Move here", "main" if who != null else "", func() -> void:
			var r: Dictionary = GameState.assign_terrace(picked, t)
			var name_of: String = GameState.session.hero(picked).given_name()
			if r["ok"]:
				picked = ""
			_refresh("%s has moved." % name_of if r["ok"] else str(r["reason"]) + "."))
		go.disabled = who == null or who.terrace == t or shut
		_cols.add_child(UiKit.grow(UiKit.card(UiKit.col([head, UiKit.scroll(list), go], 8), UiKit.SLATE, Color(UiKit.GOLD, 0.6) if t == 3 and not shut else UiKit.LINE)))
