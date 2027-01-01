class_name RosterOverlay extends SidePanel
## Everybody who lives here, in one column on the left. Pressing somebody opens their page on the right, and the list
## stays, so going from one to the next is one press.

signal chosen(hero_id: String)
signal summon_requested
signal market_requested

var tab: String = "all"
var picked: String = ""
var _tabs: HBoxContainer


func _ready() -> void:
	setup("People", "person", 0.34)
	_tabs = UiKit.row([], 0)
	panel.get_child(0).add_child(_tabs)
	panel.get_child(0).move_child(_tabs, 1)
	EventBus.state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(body)
	var down: int = _scroll.scroll_vertical
	var s: GameSession = GameState.session
	if s == null:
		return
	var sets: Dictionary = {"all": s.heroes.duplicate(), "rest": s.heroes.filter(func(h: HeroData) -> bool: return h.station == "barracks" and not WoundTag.hurt(h)), "hurt": s.heroes.filter(WoundTag.hurt)}
	for t: Array in [["all", "All"], ["rest", "Resting"], ["hurt", "Hurt"]]:
		_tabs.add_child(UiKit.grow(UiKit.tab("%s %d" % [t[1], (sets[t[0]] as Array).size()], tab == t[0], func() -> void:
			tab = t[0]
			_scroll.scroll_vertical = 0
			_refresh())))
	var people: Array = sets[tab]
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.star_rank * 1000 + a.level > b.star_rank * 1000 + b.level)
	for h: HeroData in people:
		body.add_child(_row(h))
	if people.is_empty():
		body.add_child(UiKit.para({"rest": "Nobody is resting. Everyone has something to do.", "hurt": "Nobody is hurt. Keep it that way."}.get(tab, "Nobody lives here yet. The plaza is lit."), 15))
	if tab == "all" and not Burial.listed(s).is_empty():
		var t: Dictionary = Burial.table()["list"]
		body.add_child(UiKit.section(str(t["title"])))
		for f: Dictionary in Burial.listed(s):
			var id: String = f["id"]
			body.add_child(UiKit.para(str(t["row"]).format({"dead": f["name"], "job": str(f.get("profession", "")).to_lower(), "day": int(f["day"])}), 15, UiKit.SOFT))
			body.add_child(UiKit.button(str(t["strike"]), "", func() -> void: GameState.strike_name(id)))
	if tab == "all":
		body.add_child(UiKit.section("Beds", "%d of %d%s" % [s.sleepers(), s.citadel.housing_cap(), ", %d in houses" % (s.heroes.size() - s.sleepers()) if s.heroes.size() > s.sleepers() else ""], UiKit.RED if s.overcrowded() else UiKit.SOFT))
		if not Village.lived_in(s).is_empty():
			body.add_child(UiKit.section(Village.words("page"), "%d in %d %s" % [Village.folk(s), Village.lived_in(s).size(), "house" if Village.lived_in(s).size() == 1 else "houses"], UiKit.SOFT))
			for id: String in Village.lived_in(s):
				var row: Dictionary = Village.line(s, id)
				body.add_child(UiKit.para("%s. %s" % [row["title"], row["text"]], 15, UiKit.SOFT))
		body.add_child(UiKit.section(str(Mastery.data()["text"]["section"])))
		for l: Dictionary in Mastery.lines(s):
			body.add_child(UiKit.para("%s: %s. %s %s" % [l["name"], l["stage"], l["does"], l["out"]], 15, UiKit.SOFT if int(l["level"]) > 0 else UiKit.FAINT))
		for line: String in Mastery.history(s).slice(0, 4):
			body.add_child(UiKit.para(line, 14, UiKit.FAINT))
		if Mastery.lines(s).is_empty():
			body.add_child(UiKit.para(str(Mastery.data()["text"]["none"]), 15, UiKit.FAINT))
		if Onboarding.revealed(s, "market"):
			body.add_child(UiKit.button("To the market", "", func() -> void:
				market_requested.emit()
				close(), "gift"))
		if s.beds_left() > 0:
			body.add_child(UiKit.button("Summon someone", "main" if s.heroes.is_empty() else "", func() -> void:
				summon_requested.emit()
				close(), "summon"))
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = down


## Their page was closed.
func let_go() -> void:
	picked = ""
	if not is_queued_for_deletion():
		_refresh()


func _row(h: HeroData) -> Button:
	var hurt: bool = WoundTag.hurt(h)
	var troubled: bool = h.stress >= 65.0 or h.loyalty < 25.0
	return PersonRow.make(h, h.hero_id == picked, func() -> void:
		picked = h.hero_id
		chosen.emit(h.hero_id)
		_refresh(), "Hurt, " + WoundTag.left(h) if hurt else "Lv %d, %s" % [h.level, Psyche.mood(h).to_lower()], UiKit.RED if hurt or troubled else UiKit.SOFT, true)
