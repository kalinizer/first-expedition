class_name PromotionOverlay extends Sheet
## Choose, go with them through the dark (DepthsPlay), and see who comes out. The trial was fixed when the doors closed.
## What the Master can still change is whether somebody who lost it is found again.

signal finished

var _cols: HBoxContainer
var _watching: bool = false
var preselected: String = ""
var _armed: String = ""


func _ready() -> void:
	if not GameState.session.trial.is_empty():
		watch(GameState.session.trial)
		return
	setup("Promotion Chamber", 1.0, 1.0, true, "door")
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
			_list(), why if why != "" else "Ready", UiKit.FAINT if why != "" else UiKit.GREEN))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)), 0.8))
	_cols.add_child(UiKit.grow(_chosen(s, s.hero(preselected))))


func _chosen(s: GameSession, h: HeroData) -> Control:
	var why: String = PromotionEngine.problem(h, s.citadel.stones)
	var need: int = int(Tables.economy("promotion_stones"))
	var rise: HBoxContainer = UiKit.row([UiKit.stars(h.star_rank, 20), UiKit.glyph("next", 18, UiKit.SOFT), UiKit.stars(h.star_rank + 1, 20)], 8)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(0, 108), UiKit.col([rise, UiKit.fit(h.hero_name, 24, UiKit.TEXT, "title")], -2))
	plate.lean = 0.74
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var go: Button = UiKit.button("Send in" if _armed != h.hero_id else "Press again. They may not come back", "danger", func() -> void:
		if _armed != h.hero_id:        # they may not come back, so it takes two presses
			_armed = h.hero_id
			_list()
			return
		var r: Dictionary = GameState.start_promotion(h.hero_id)
		if r["ok"]:
			watch(r["trial"]), "door")
	go.disabled = why != "" or s.busy() != ""
	go.custom_minimum_size.y = 58
	go.add_theme_font_size_override("font_size", 20)
	return UiKit.col([plate, UiKit.para(why if why != "" else "%s: \"%s\"" % [Tables.word("fairy"), PromotionEngine.counsel(h)], 15, UiKit.SOFT if why != "" else UiKit.MARK),
		UiKit.para("They go through the dark of their own past. They come back with one more star, or not at all. You hold the light: face every room with them, and they come back either way.", 15),
		UiKit.row([UiKit.label("Costs, either way", 15, UiKit.FAINT), UiKit.cost("stone", "%d of your %d" % [need, s.citadel.stones], s.citadel.stones >= need)], 8), go], 8)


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
