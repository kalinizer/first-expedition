class_name RosterOverlay extends Sheet
## Everybody who lives here, as cards. Pressing one goes to that person.

signal chosen(hero_id: String)
signal summon_requested

var tab: String = "all"
var _tabs: HBoxContainer
var _list: Control


func _ready() -> void:
	setup("People", 1.0, 1.0, true, "person")
	_tabs = UiKit.row([], 0)
	head(_tabs)
	var s: GameSession = GameState.session
	head(UiKit.row([UiKit.glyph("bed", 18, UiKit.SOFT), UiKit.label("%d of %d beds" % [s.heroes.size(), s.citadel.housing_cap()], 15, UiKit.RED if s.overcrowded() else UiKit.SOFT, "mono")], 6), true)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_tabs)
	var s: GameSession = GameState.session
	var sets: Dictionary = {"all": s.heroes.duplicate(), "rest": s.heroes.filter(func(h: HeroData) -> bool: return h.station == "barracks" and not WoundTag.hurt(h)), "hurt": s.heroes.filter(WoundTag.hurt)}
	for t: Array in [["all", "Everyone"], ["rest", "Resting"], ["hurt", "Hurt"]]:
		var n: int = (sets[t[0]] as Array).size()
		_tabs.add_child(UiKit.tab("%s %d" % [t[1], n] if t[0] != "all" else str(t[1]), tab == t[0], func() -> void:
			tab = t[0]
			_refresh()))
	if _list != null:
		body.remove_child(_list)
		_list.queue_free()
	var people: Array = sets[tab]
	if people.is_empty():
		_list = _nobody(s)
	else:
		people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.star_rank * 1000 + a.level > b.star_rank * 1000 + b.level)
		var grid: GridContainer = GridContainer.new()
		var room: float = get_viewport_rect().size.x - 52.0
		grid.columns = maxi(3, int(room / 132.0))
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		for h: HeroData in people:
			grid.add_child(UiKit.grow(_card(h)))
		if tab == "all" and s.beds_left() > 0:
			var more: Button = UiKit.tile("plus", "Summon someone", "", func() -> void:
				summon_requested.emit()
				close(), 104)
			more.custom_minimum_size.y = 172
			grid.add_child(UiKit.grow(more))
		while grid.get_child_count() < grid.columns:           # a short row keeps the width of its cards
			grid.add_child(UiKit.grow(Control.new()))
		_list = UiKit.scroll(UiKit.pad(grid, 0, 0, 8, 0))
	body.add_child(_list)


func _nobody(s: GameSession) -> Control:
	var words: String = {"rest": "Nobody is resting. Everyone has something to do.", "hurt": "Nobody is hurt. Keep it that way."}.get(tab, "Nobody lives here yet. The plaza is lit.")
	var c: VBoxContainer = UiKit.col([UiKit.glyph({"rest": "bed", "hurt": "cross"}.get(tab, "person"), 44, UiKit.LINE), UiKit.label(words, 17, UiKit.SOFT)], 12)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(c.get_child(0) as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(c.get_child(1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if s.heroes.is_empty():
		var go: Button = UiKit.button("Summon someone", "main", func() -> void:
			summon_requested.emit()
			close(), "summon")
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(go)
	return c


func _card(h: HeroData) -> Control:
	var hurt: bool = WoundTag.hurt(h)
	var mood: Color = UiKit.RED if h.stress >= 65.0 or h.loyalty < 25.0 else UiKit.SOFT
	var work: String = BuildOverlay.SIGNS.get(h.station, {"infirmary": "cross", "dig": "shovel"}.get(h.station, "bed"))
	var words: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 13), UiKit.fit(h.given_name(), 20, UiKit.TEXT, "title"),
		UiKit.row([UiKit.glyph(work, 14, UiKit.RED if hurt else UiKit.SOFT), UiKit.fit(Psyche.mood(h), 13, mood), UiKit.label("Lv %d" % h.level, 13, UiKit.TEXT, "mono")], 5)], -2)
	return HeroPlate.pressable(HeroPlate.make(h, Vector2(104, 172), words), false, func() -> void:
		chosen.emit(h.hero_id)
		close())
