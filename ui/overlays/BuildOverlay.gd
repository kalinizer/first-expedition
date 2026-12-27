class_name BuildOverlay extends Sheet
## Every facility with what it does and what an upgrade costs, plus the weapon rack.

signal forge_requested

var _list: VBoxContainer


func _ready() -> void:
	setup("Build and equip")
	_list = UiKit.col([], 8)
	body.add_child(UiKit.scroll(_list))
	_refresh()


func _refresh() -> void:
	UiKit.clear(_list)
	var s: GameSession = GameState.session
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for id: String in ["yard", "mess", "smithy"]:
		var row: Dictionary = CitadelState.rows()[id]
		var cost: int = s.citadel.upgrade_cost(id)
		var here: Array[String] = []
		for h: HeroData in s.heroes:
			if h.station == id:
				here.append(h.given_name())
		var act: Button = UiKit.button("Upgrade  %s" % UiKit.commas(cost) if cost > 0 else "Finished", "", func() -> void:
			_say(GameState.upgrade_facility(id))
			_refresh())
		act.disabled = cost < 0 or s.citadel.gold < cost
		act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(UiKit.grow(UiKit.card(UiKit.row([UiKit.grow(UiKit.col([
			UiKit.label("%s, level %d" % [row["name"], s.citadel.level(id)], 17, UiKit.TEXT, "strong"), UiKit.para(row["text"], 13),
			UiKit.label("%d of %d posts: %s" % [here.size(), int(row["slots"]), ", ".join(here) if not here.is_empty() else "nobody"], 13, UiKit.FAINT)], 2)), act]), UiKit.SLATE)))
	var why: String = s.can_forge()
	var forge: Button = UiKit.button("Forge", "main", func() -> void:
		forge_requested.emit()
		close())
	forge.disabled = why != ""
	forge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	forge.custom_minimum_size.x = 92
	grid.add_child(UiKit.grow(UiKit.card(UiKit.row([UiKit.grow(UiKit.col([UiKit.label("Forge a weapon", 17, UiKit.TEXT, "strong"),
		UiKit.para("Your timing sets the bonus. The smith's hands set the rest.", 13), UiKit.label(why if why != "" else "500 Gold and 2 Scrap", 13, UiKit.GOLD if why != "" else UiKit.FAINT)], 2)), forge]), UiKit.SLATE)))
	_list.add_child(grid)
	_list.add_child(UiKit.label("Weapon rack", 18, UiKit.TEXT, "strong"))
	if s.citadel.armory.is_empty():
		_list.add_child(UiKit.para("Empty.", 14, UiKit.FAINT))
	for i: int in s.citadel.armory.size():
		_list.add_child(_rack_row(s, i))


func _rack_row(s: GameSession, i: int) -> Control:
	var w: Dictionary = s.citadel.armory[i]
	var about: String = "Belonged to %s" % w["owner"] if w.has("owner") else "Made by %s" % w["maker"] if w["maker"] != "" else "Left behind"
	var words: VBoxContainer = UiKit.col([UiKit.fit(w["name"], 16, UiKit.TEXT, "strong"), UiKit.fit("%s. %s" % [str(w["kind"]).capitalize(), about], 13, UiKit.FAINT)], 1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var line: HBoxContainer = UiKit.row([UiKit.grow(words),
		UiKit.label("%d%%" % roundi(float(w["quality"]) * 100.0), 14, UiKit.GOLD, "mono")], 6)
	if w.has("owner"):
		line.add_child(UiKit.button("Enshrine", "gold", func() -> void:
			_say(GameState.enshrine_from_armory(i))
			_refresh()))
	for h: HeroData in s.heroes:
		if h.weapon["kind"] == w["kind"] and float(h.weapon["quality"]) < float(w["quality"]):
			line.add_child(UiKit.button("Give to %s" % h.given_name(), "", func() -> void:
				_say(GameState.equip(h.hero_id, i))
				_refresh()))
	return UiKit.card(line, UiKit.SLATE)


func _say(r: Dictionary) -> void:
	if not r["ok"]:
		EventBus.lobby_note.emit(r["reason"], "bad")
