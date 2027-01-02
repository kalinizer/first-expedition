class_name PromotionOverlay extends Sheet
## Choose, go with them through the dark (DepthsPlay), and see who comes out. The trial was fixed when the doors closed.
## What the Master can still change is whether somebody who lost it is found again.

signal finished

var _cols: HBoxContainer
var _watching: bool = false
var preselected: String = ""
var _armed: String = ""
var _along: PackedStringArray = []      # what they take with them, see StarRoad


func _ready() -> void:
	if not GameState.session.trial.is_empty():
		watch(GameState.session.trial)
		return
	setup("Who goes in?", 1.0, 1.0, true, "door")
	_cols = UiKit.row([], 18)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_list()


## Everybody on the left, whoever is ready first. The one who is chosen on the right, large.
func _list() -> void:
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	var people: Array[HeroData] = s.heroes.duplicate()
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return int(PromotionEngine.problem(a, s.citadel.stones) == "") * 100 + a.level > int(PromotionEngine.problem(b, s.citadel.stones) == "") * 100 + b.level)
	if people.is_empty():
		_cols.add_child(UiKit.para("There is nobody to send in.", 15, UiKit.FAINT))
		return
	if s.hero(preselected) == null:
		preselected = people[0].hero_id
	var list: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in people:
		var why: String = PromotionEngine.problem(h, s.citadel.stones)
		list.add_child(PersonRow.make(h, h.hero_id == preselected, func() -> void:
			preselected = h.hero_id
			_armed = ""
			_along.clear()
			_list(), why if why != "" else "At their limit" if StarRoad.at_limit(h) else "Ready", UiKit.FAINT if why != "" else UiKit.EMBER if StarRoad.at_limit(h) else UiKit.GREEN))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)), 0.8))
	_cols.add_child(UiKit.grow(_chosen(s, s.hero(preselected))))


func _chosen(s: GameSession, h: HeroData) -> Control:
	var why: String = PromotionEngine.problem(h, s.citadel.stones)
	var need: int = StarRoad.cost(h, _along)
	if why == "":
		why = StarRoad.problem(s, h, _along)
	var rise: HBoxContainer = UiKit.row([UiKit.stars(h.star_rank, 20), UiKit.glyph("next", 18, UiKit.SOFT), UiKit.stars(h.star_rank + 1, 20)], 8)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(0, 84), UiKit.col([rise, UiKit.fit(h.hero_name, 24, UiKit.TEXT, "title")], -2))
	plate.lean = 0.74
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var go: Button = UiKit.button("Send in" if _armed != h.hero_id else "Press again. They may not come back", "danger", func() -> void:
		if _armed != h.hero_id:        # they may not come back, so it takes two presses
			_armed = h.hero_id
			_list()
			return
		var r: Dictionary = GameState.start_promotion(h.hero_id, " ".join(_along))
		if r["ok"]:
			watch(r["trial"])
		else:
			_armed = ""
			_list(), "door")
	go.disabled = why != "" or s.busy() != ""
	go.custom_minimum_size.y = 52
	go.add_theme_font_size_override("font_size", 20)
	var ready: bool = PromotionEngine.problem(h, 999) == ""
	var no_word: String = Ties.refusal(s, h)
	go.disabled = go.disabled or no_word != ""
	var said: VBoxContainer = UiKit.col([UiKit.para(why if why != "" else "%s: \"%s\"" % [Tables.word("fairy"), PromotionEngine.counsel(h, _along)], 15, UiKit.SOFT if why != "" else UiKit.MARK), _signs(h)], 8)
	if no_word != "":
		said.add_child(UiKit.para("%s says no. \"%s\"" % [h.given_name(), no_word], 16, UiKit.EMBER))
		said.move_child(said.get_child(-1), 0)
	for w: String in _along:             # nobody hovers on a phone
		said.add_child(UiKit.para(_about(h, w), 14, UiKit.SOFT))
	if WhyUs.of_the_light(s, "gate") != "":
		said.add_child(UiKit.para(WhyUs.of_the_light(s, "gate"), 15, UiKit.MARK))
	said.add_child(UiKit.para("They come back with one more star, or not at all. You hold the light: face every room with them, and they come back either way.", 15))
	var words: Control = UiKit.scroll(said)          # a small screen scrolls this, and the button stays where it is
	words.size_flags_stretch_ratio = 1.1
	var out: VBoxContainer = UiKit.col([plate, words], 6)
	if ready:
		out.add_child(_take(s, h))
	out.add_child(UiKit.row([UiKit.label("Costs", 15, UiKit.FAINT), UiKit.cost("stone", "%d of your %d" % [need, s.citadel.stones], s.citadel.stones >= need)], 8))
	out.add_child(go)
	return out


## What speaks against it, in words, and nothing else: what it comes to is for the Master to judge.
func _signs(h: HeroData) -> Control:
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	for it: Dictionary in StarRoad.signs(h):
		if it["id"] == "limit" and not _along.has(StarRoad.BLANK):
			continue                    # the fairy has just said it
		var ink: Color = UiKit.RED if it["id"] in ["limit", "hurt"] else UiKit.GREEN if it["id"] == "none" else UiKit.EMBER
		row.add_child(UiKit.row([UiKit.glyph("check" if it["id"] == "none" else "alert", 15, ink), UiKit.label(it["text"], 14, ink)], 5))
	return row


## What can be taken along. Pressed again it stays here.
func _take(s: GameSession, h: HeroData) -> Control:
	var row: HBoxContainer = UiKit.row([], 6)
	var offers: Array[Array] = [[StarRoad.LINE, "Line the walls", true],
		[StarRoad.OIL, "Lamp oil (%d)" % StarRoad.count(s, "oil"), StarRoad.count(s, "oil") > 0]]
	if StarRoad.at_limit(h):
		offers.append([StarRoad.BLANK, "Unlit Star (%d)" % StarRoad.count(s, "blank"), StarRoad.count(s, "blank") > 0])
	for o: Array in offers:
		var b: Button = UiKit.button(o[1], "on" if _along.has(o[0]) else "", func() -> void:
			if _along.has(o[0]):
				_along.remove_at(_along.find(o[0]))
			else:
				_along.append(o[0])
			_armed = ""
			_list())
		b.tooltip_text = _about(h, o[0])
		b.disabled = not o[2]
		row.add_child(UiKit.grow(b))
	return row


static func _about(h: HeroData, what: String) -> String:
	match what:
		StarRoad.LINE:
			return "Lined walls: %s. Steadier, whatever they meet." % ("one more stone" if StarRoad.line_price(h) == 1 else "%d more stones" % StarRoad.line_price(h))
		StarRoad.OIL:
			return "Lamp oil: if one room stays dark, they find the way out all the same. Only burnt when it is needed."
	return "Unlit Star: one star further than they had in them. Used up, whatever happens."


## Into the dark with them. A trial from before there was anything to see goes straight to the doors.
func watch(t: Dictionary) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	if not t.has("rooms"):
		_open_doors()
		return
	_watching = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	closable = false
	var play: DepthsPlay = DepthsPlay.make(t)
	play.finished.connect(func() -> void:
		_watching = false
		_open_doors())
	add_child(play)
	Sound.play("doors")


func _open_doors() -> void:
	Sound.play("unseal")
	var t: Dictionary = GameState.conclude_promotion()["trial"]
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	var won: bool = t["success"]
	var back: bool = t.get("back", false)
	setup("", 1.0, 1.0, false)
	body.get_child(0).visible = false
	backdrop.color = Color("060507")
	var c: VBoxContainer = UiKit.col([], 10)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var cols: HBoxContainer = UiKit.row([], 26)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	if won or back:
		Sound.play("star_%d" % clampi(int(t["star"]), 1, 4) if won else "chime", 2.0)
		var h: HeroData = GameState.session.hero(t["hero_id"])
		var plate: HeroPlate = HeroPlate.make(h, Vector2(220, 300))
		plate.shade = 0.2
		cols.add_child(UiKit.grow(plate, 0.8))
		UiKit.slide_in(plate, Vector2(-40, 0), 0.7)
		c.add_child(UiKit.stars(int(t["star"]), 34))
		c.add_child(UiKit.fit(t["name"], 40, UiKit.TEXT, "title"))
		c.add_child(UiKit.para("It stepped aside. They walk out by themselves, and look at you, which they have never done before." if won
			else "The other one stayed standing. But somebody had held a light all the way, and they followed it out.", 17))
		if t.has("word"):
			c.add_child(UiKit.para("\"%s\"" % Depths.table()["words"][t["word"]]["after"], 17, UiKit.IVORY))
			if won:
				c.add_child(UiKit.para(str(Depths.table()["words"][t["word"]]["told"]), 15, UiKit.GREEN))
		if back:
			if t.get("burnt", false):
				c.add_child(UiKit.para(StarRoad.words("used_oil"), 15, UiKit.SOFT))
			c.add_child(UiKit.para("No new star. They are alive.", 17, UiKit.GOLD))
	if won:
		var h: HeroData = GameState.session.hero(t["hero_id"])
		c.add_child(UiKit.para("Engraving awake: %s." % t["engraving"] if t["engraving"] != "" else "Three more in every attribute. A new level cap.", 17, UiKit.GOLD))
		if h.engraving_awake and EngravingData.price_of(h) != "":
			c.add_child(UiKit.para("It takes something too. " + EngravingData.price_of(h), 15, UiKit.RED.lerp(UiKit.TEXT, 0.4)))
		if t.get("recall", "") != "":
			c.add_child(UiKit.section("They remember"))
			c.add_child(UiKit.para(t["recall"], 17, UiKit.VIOLET.lerp(UiKit.TEXT, 0.35)))
	if not won and not back:
		c.add_child(UiKit.label("The room is empty", 40, UiKit.TEXT, "title"))
		c.add_child(UiKit.para("There is nothing of %s to bring to the Archive. The name has been added." % t["name"], 17))
		if t.has("rooms"):
			c.add_child(UiKit.para("You faced %d of %d rooms with them. Had it been all of them, they would have found the way out." % [(t.get("faced", []) as Array).size(), (t["rooms"] as Array).size() - 1], 15, UiKit.SOFT))
	UiKit.fade_in(c, 0.8, 0.5)
	cols.add_child(UiKit.grow(c))
	var leave: Button = UiKit.button("Go back", "main" if won else "", func() -> void:
		finished.emit()
		close(), "back")
	leave.custom_minimum_size = Vector2(150, 56)
	c.add_child(UiKit.row([leave]))
