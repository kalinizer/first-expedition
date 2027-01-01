class_name OrdersPanel extends PanelContainer
## One word to everybody, and the chores the fairy offers to do. It stands over the buttons it came from and covers nothing else.

signal spoken(text: String, tone: String)
signal finished
signal asked(action: String, id: String)
signal house_requested

const ORDERS: Array[Array] = [["train", "yard", "Train"], ["rest", "bed", "Rest"], ["eat", "pot", "Eat"], ["work", "wrench", "Own work"]]
const WIDE: float = 300.0


func _ready() -> void:
	var s: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.97), UiKit.LINE, 0, 12.0, 1)
	add_theme_stylebox_override("panel", s)
	custom_minimum_size.x = WIDE
	refresh()


func refresh() -> void:
	UiKit.clear(self)
	var s: GameSession = GameState.session
	var now: String = s.everyone
	var line: HBoxContainer = UiKit.row([], 6)
	for o: Array in ORDERS:
		line.add_child(UiKit.grow(UiKit.tile(o[1], o[2], "on" if now == o[0] else "", func() -> void: _say(o[0]), 48)))
	var c: VBoxContainer = UiKit.col([UiKit.section("Everyone", "until dawn" if now != "" else ""), line], 8)
	for why: Dictionary in Regard.reasons(s).slice(0, 3):       # the same order, with the reason said. Only what is true is there to be said
		if why["order"] != now:
			var said: Button = UiKit.button(str(why["label"]), "", _say.bind(str(why["order"]), str(why["id"])), "person")
			said.clip_text = true
			c.add_child(said)
	if Revolt.line(s) != "":
		c.add_child(UiKit.para(Revolt.line(s), 15, UiKit.EMBER))
	if FairyWish.line(s) != "":
		c.add_child(UiKit.para(FairyWish.line(s), 15, UiKit.MARK))
	var plan: Array[Dictionary] = s.post_plan()
	if not plan.is_empty():
		var words: PackedStringArray = []
		for row: Dictionary in plan.slice(0, 3):
			words.append("%s, %s" % [row["name"], str(CitadelState.rows()[row["station"]]["name"]).to_lower()])
		if plan.size() > 3:
			words.append("%d more" % (plan.size() - 3))
		c.add_child(UiKit.section("%s could fill the empty posts" % Tables.word("fairy")))
		c.add_child(UiKit.para("%s." % "; ".join(words), 15, UiKit.SOFT))
		c.add_child(UiKit.button("Do that", "", func() -> void:
			var r: Dictionary = GameState.fill_posts()
			_tell(r, "%d %s to work." % [int(r.get("went", 0)), "person went" if int(r.get("went", 0)) == 1 else "people went"]), "hand"))
	if Strike.on(s):
		c.add_child(UiKit.section("Your word"))
		c.add_child(UiKit.para(Strike.line(s), 15, UiKit.RED if int(s.strike["until"]) > 0 else UiKit.GOLD))
	if not s.proposals.is_empty():
		c.add_child(UiKit.section("Your officers propose"))
	for p: Dictionary in s.proposals:
		var yes: String = "Go there" if p["kind"] == "promote" else "Agreed"
		c.add_child(UiKit.para(p["text"], 15, UiKit.SOFT))
		c.add_child(UiKit.row([UiKit.grow(UiKit.button(yes, "", _answer.bind(p, true), "check")), UiKit.grow(UiKit.button("Not now", "", _answer.bind(p, false)))], 6))
	if Undo.next(s) != "":                # all day: the button on the base goes after a while
		var back: Button = UiKit.button("Undo: %s" % Undo.next(s), "", func() -> void:
			var r: Dictionary = GameState.undo()
			_tell(r, "Taken back: %s." % r.get("what", "")), "again")
		back.clip_text = true
		back.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.add_child(back)
	if Onboarding.revealed(s, "house"):
		c.add_child(UiKit.button("Officers and rules", "", func() -> void: house_requested.emit(), "hand"))
	var s_box: ScrollContainer = UiKit.scroll(c)
	add_child(s_box)
	c.minimum_size_changed.connect(_fit.bind(c, s_box))
	_fit(c, s_box)


## As tall as what is in it, but never past the top of the screen: from there on it scrolls.
func _fit(c: Control, s_box: ScrollContainer) -> void:
	var room: float = get_viewport_rect().size.y + offset_bottom - 12.0 - get_theme_stylebox("panel").get_minimum_size().y
	s_box.custom_minimum_size.y = minf(c.get_combined_minimum_size().y, room)
	reset_size.call_deferred()


func _answer(p: Dictionary, yes: bool) -> void:
	var r: Dictionary = GameState.answer_proposal(p["id"], yes)
	if yes and r["ok"] and p["kind"] == "promote":
		finished.emit()
		asked.emit("promote", p["hero"])
		return
	if not r["ok"]:
		spoken.emit(str(r["reason"]) + ".", "bad")
	refresh()


func _say(what: String, why: String = "") -> void:
	var r: Dictionary = GameState.order_everyone(what, why)
	var went: int = int(r.get("went", 0))
	var left: int = int(r.get("of", 0)) - went
	var words: String = {"train": "%d will drill until dawn.", "rest": "%d will rest until dawn.", "eat": "%d sat down to eat.", "work": "%d back to their own work."}[what] % went
	if left > 0:
		words += {"train": " %d cannot: hurt, starving, worn out, or not listening.", "rest": " %d stay on the cots.", "eat": " %d got nothing. The larder is empty.", "work": " %d are hurt."}[what] % left
	_tell(r, words)


func _tell(r: Dictionary, words: String) -> void:
	spoken.emit(words if r["ok"] else str(r["reason"]) + ".", "plain" if r["ok"] else "bad")
	if r["ok"]:
		finished.emit()
	else:
		refresh()
