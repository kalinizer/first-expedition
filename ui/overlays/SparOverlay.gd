class_name SparOverlay extends Sheet
## Two people, one ring, everyone watching. It shows what someone has been hiding.

var left_id: String = ""
var right_id: String = ""
var _cols: HBoxContainer
var _said: String = ""


func _ready() -> void:
	setup("Who spars with whom?", 1.0, 1.0, true, "duel")
	_cols = UiKit.row([], 14)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_cols)
	_cols.add_child(UiKit.grow(_picker(left_id, right_id, func(id: String) -> void: left_id = id)))
	_cols.add_child(UiKit.grow(_ring(), 1.9))
	_cols.add_child(UiKit.grow(_picker(right_id, left_id, func(id: String) -> void: right_id = id)))


func _picker(mine: String, other: String, on_pick: Callable) -> Control:
	var s: GameSession = GameState.session
	var list: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in s.heroes:
		var about: String = "Hurt" if not h.persistent_injuries.is_empty() else "Tired" if h.fatigue > 75.0 else "Has fought today" if int(h.feats.get("spar_day", 0)) == s.clock.day() else \
			"Old enemies" if other != "" and s.bonds.feuding(h.hero_id, other) else "Unproven" if not h.trait_known else "%d star, level %d" % [h.star_rank, h.level]
		var b: Button = PersonRow.make(h, h.hero_id == mine, func() -> void:
			on_pick.call(h.hero_id)
			_said = ""
			_refresh(), about, UiKit.VIOLET if about == "Old enemies" else UiKit.MARK if about == "Unproven" else UiKit.FAINT, true)
		b.disabled = h.hero_id == other
		list.add_child(b)
	return UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0))


func _ring() -> Control:
	var s: GameSession = GameState.session
	var a: HeroData = s.hero(left_id)
	var b: HeroData = s.hero(right_id)
	var c: VBoxContainer = UiKit.col([], 9)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var go: Button = UiKit.button("Begin", "main", _fight, "duel")
	go.disabled = a == null or b == null
	go.custom_minimum_size.y = 60
	go.add_theme_font_size_override("font_size", 20)
	if a == null or b == null:
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_child(UiKit.para("Any two people, no quarrel needed. Both learn from it, a feud ends in it, and whatever they have been hiding shows.", 17))
	else:
		var facing: HBoxContainer = UiKit.row([_corner(a), _corner(b, true)], 4)
		facing.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(facing)
		if s.bonds.feuding(left_id, right_id):
			c.add_child(UiKit.para("They have been waiting for this. Whoever wins, it ends here.", 15, UiKit.VIOLET))
	if _said != "":
		c.add_child(UiKit.para(_said, 15, UiKit.RED))
	return UiKit.col([c, go], 9)


func _corner(h: HeroData, facing_left: bool = false) -> Control:
	var words: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 15), UiKit.fit(h.given_name(), 24, UiKit.TEXT, "title"), UiKit.label("Level %d" % h.level, 15, UiKit.SOFT)], -3)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(100, 150), words)
	plate.mirror = facing_left
	return UiKit.grow(plate)


func _fight() -> void:
	var a: HeroData = GameState.session.hero(left_id)
	var b: HeroData = GameState.session.hero(right_id)
	var r: Dictionary = GameState.spar(left_id, right_id)
	if not r["ok"]:
		_said = str(r["reason"]) + "."
		_refresh()
		return
	Sound.play("slam", -4.0)
	var won: HeroData = GameState.session.hero(r["winner"])
	var lost: HeroData = b if won == a else a
	UiKit.clear(_cols)
	var c: VBoxContainer = UiKit.col([UiKit.label("%s wins" % won.given_name(), 40, UiKit.GOLD, "title"),
		UiKit.para("%s %s got up, and took the hand." % [r["decided"], lost.given_name()], 15), UiKit.label("+%d experience each" % int(r["xp"]), 15, UiKit.GREEN, "strong")], 8)
	for id: String in r["revealed"]:
		var h: HeroData = GameState.session.hero(id)
		c.add_child(UiKit.row([UiKit.glyph("eye", 20, UiKit.MARK), UiKit.para("%s: %s" % [h.given_name(), HeroDossierPanel.potential(h)], 15, UiKit.MARK)], 8))
	if not lost.persistent_injuries.is_empty():
		c.add_child(UiKit.para("%s will need the cots." % lost.given_name(), 15, UiKit.RED))
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(UiKit.row([UiKit.button("Another bout", "main", func() -> void:
		left_id = ""
		right_id = ""
		_refresh(), "again"), UiKit.button("Go back", "", close, "back")], 8))
	_cols.add_child(UiKit.grow(_corner(won), 0.8))
	_cols.add_child(UiKit.grow(c))
