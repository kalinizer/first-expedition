class_name ArchiveOverlay extends SidePanel
## The drawer on the left: the Memorial Archive, the atlas of dying worlds, the ranking board, the log.

var tab: String = "memorial"
var _content: VBoxContainer
var _tabs: HBoxContainer


func _ready() -> void:
	setup("Archive", "", 0.56)
	_tabs = UiKit.row([], 6)
	panel.get_child(0).add_child(_tabs)
	panel.get_child(0).move_child(_tabs, 1)
	_content = body
	_show()


func _show() -> void:
	UiKit.clear(_tabs)
	for t: Array in [["memorial", "Memorial"], ["atlas", "Worlds"], ["ranking", "Ranking"], ["log", "Log"]]:
		if t[0] == "ranking" and not Onboarding.revealed(GameState.session, "ranking"):
			continue
		_tabs.add_child(UiKit.grow(UiKit.button(t[1], "gold" if tab == t[0] else "", func() -> void:
			tab = t[0]
			_scroll.scroll_vertical = 0
			_show())))
	UiKit.clear(_content)
	match tab:
		"memorial":
			_memorial()
		"atlas":
			_home()
			_atlas()
		"ranking":
			_ranking()
		"log":
			_log()


func _memorial() -> void:
	var m: MemorialArchive = GameState.session.memorial
	var shelf: GridContainer = GridContainer.new()
	shelf.columns = 5
	shelf.add_theme_constant_override("h_separation", 6)
	shelf.add_theme_constant_override("v_separation", 6)
	for i: int in m.slots():
		var place: PanelContainer
		if i < m.relics.size():
			place = UiKit.card(_shrink(UiKit.icon(m.relics[i]["kind"], 36)), UiKit.SLATE, UiKit.GOLD, 6.0)
		else:
			place = UiKit.card(_shrink(UiKit.icon("star_off", 16)), UiKit.SLATE, UiKit.LINE, 6.0)
			place.modulate.a = 0.6
		place.custom_minimum_size.y = 52
		shelf.add_child(UiKit.grow(place))
	_content.add_child(shelf)
	for r: Dictionary in m.relics:
		_content.add_child(UiKit.col([UiKit.fit(r["name"], 16, UiKit.GOLD, "strong"),
			UiKit.para("%s of %s, %d kills. %s" % [r["owner"], r["owner_world"], int(r["owner_kills"]), str(r.get("history", ""))], 14)], 0))
	_content.add_child(UiKit.para("Grief weighs %d%% less because of what is on this shelf." % roundi((1.0 - m.grief_factor()) * 100.0) if not m.relics.is_empty()
		else "When a squad carries a weapon home, it can rest here. Each one makes grief 5% lighter for everyone.", 14, UiKit.FAINT))
	if m.fallen.is_empty():
		_content.add_child(UiKit.para("No names yet.", 16))
	else:
		_content.add_child(UiKit.label("%d lost" % m.fallen.size(), 17, UiKit.TEXT, "strong"))
	for i: int in range(m.fallen.size() - 1, -1, -1):
		var f: Dictionary = m.fallen[i]
		_content.add_child(UiKit.card(UiKit.row([Portrait.make(f["visual"], int(f["star"]), false, 2, true, true), UiKit.grow(UiKit.col([
			UiKit.row([UiKit.fit(f["name"], 17, UiKit.TEXT, "strong"), UiKit.stars(int(f["star"]), 11)], 8),
			UiKit.para("%s of %s. %s, day %d." % [f["profession"], f["world"], f["cause"], int(f["day"])], 14)], 1))], 10), UiKit.SLATE))


static func _shrink(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


## The world under your own feet, from Stream 0.
func _home() -> void:
	var h: Dictionary = GameState.session.home
	var tint: Color = {"dawn_rose": Color("d98a94"), "pale_gold": Color("d8bd7a"), "storm_green": Color("7fae93"), "cold_blue": Color("84a8cf"), "ash_violet": Color("9b8bb5")}[h["sky"]]
	var globe: Control = Control.new()
	globe.custom_minimum_size = Vector2(92, 92)
	globe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	globe.draw.connect(func() -> void:
		var c: Vector2 = Vector2(46, 46)
		globe.draw_circle(c, 32, tint.darkened(0.55))
		for i: int in 5:                      # bands of cloud, cut to the disc
			var y: float = -22.0 + i * 10.0
			var half: float = sqrt(32.0 * 32.0 - y * y)
			var shift: float = [8.0, -5.0, 11.0, -9.0, 4.0][i]
			globe.draw_line(c + Vector2(maxf(-half, -half + shift + 4.0), y), c + Vector2(minf(half, half - 10.0 + shift), y), tint.darkened(0.12 + 0.08 * (i % 3)), 5.0)
		globe.draw_circle(c + Vector2(-9, -9), 30, Color(tint.lightened(0.3), 0.10))
		globe.draw_arc(c, 32, 0, TAU, 64, tint, 1.5, true)
		globe.draw_arc(c, 41, -0.5, 2.4, 40, Color(tint, 0.6), 1.5, true))
	var words: VBoxContainer = UiKit.col([UiKit.label("%s, Dimension #%04d" % [h["name"], int(h["dimension"])], 20, UiKit.TEXT, "title"),
		UiKit.para("Your home. The seal on the gate is %s." % h["seal"], 15),
		UiKit.para("%s %s." % [Tables.word("fairy"), h["fairy_quirk"]], 15, UiKit.CYAN)], 3)
	_content.add_child(UiKit.card(UiKit.row([globe, UiKit.grow(words)], 14), UiKit.SLATE, tint.darkened(0.3), 12.0))


func _atlas() -> void:
	var s: GameSession = GameState.session
	var here: Dictionary = {}
	for h: HeroData in s.heroes:
		here[h.home_dimension_id] = str(here.get(h.home_dimension_id, "")) + ("" if not here.has(h.home_dimension_id) else ", ") + h.given_name()
	_content.add_child(UiKit.para("%d other worlds are ending at once. These are the ones your people came from." % s.atlas.size(), 14))
	for w: DimensionData in s.atlas:
		if not here.has(w.dimension_id):
			continue
		var left: int = w.collapse_clock_ticks - s.clock.hours
		_content.add_child(UiKit.card(UiKit.col([
			UiKit.row([UiKit.fit("%s, Dimension #%04d" % [w.world_name, w.dimension_id], 17, UiKit.TEXT, "strong"),
				UiKit.label("%d days left" % ceili(left / 24.0) if left > 0 else "Gone", 14, UiKit.GOLD if left > 0 else UiKit.RED, "mono")], 8),
			UiKit.para("%s: %s. They fight with %s." % [w.catastrophe_type, w.catastrophe_text, w.magic_system.to_lower()], 14),
			UiKit.para("Home of %s." % here[w.dimension_id], 14, UiKit.CYAN)], 2), UiKit.SLATE))


func _ranking() -> void:
	var rows: Array[Dictionary] = GameState.session.rankings()
	var me: int = 0
	for i: int in rows.size():
		if rows[i]["you"]:
			me = i
	var line: String = "You are at the top. They are all looking down the list for your name."
	if me > 0:
		line = "%s Renown behind %s." % [UiKit.commas(int(rows[me - 1]["renown"]) - int(rows[me]["renown"]) + 1), rows[me - 1]["name"]]
	_content.add_child(UiKit.para("Renown comes from first clears. " + line, 14))
	var mine: Control = null
	for i: int in rows.size():
		var r: Dictionary = rows[i]
		var you: bool = r["you"]
		var place: Label = UiKit.label(str(int(r["rank"])), 16, UiKit.GOLD if i < 3 else UiKit.SOFT, "mono")
		place.custom_minimum_size.x = 28
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var arms: Control = RivalEmblem.make(int(r["emblem"]) + 8 * (str(r["name"]).hash() % 9973), 32) if not you else _shrink(UiKit.icon("eye", 26))
		if you:
			arms.custom_minimum_size = Vector2(32, 32)
		var guild: String = ", %s" % r["guild"] if str(r["guild"]) != "" else ""
		var words: VBoxContainer = UiKit.col([UiKit.fit(r["name"], 16, UiKit.CYAN if you else UiKit.TEXT, "strong"),
			UiKit.fit("%s%s. %s" % [r["doctrine"], guild, r["line"]] if not you else "%s, Dimension #%04d" % [Tables.word("settlement"), int(GameState.session.home["dimension"])], 13, UiKit.FAINT)], 0)
		var card: PanelContainer = UiKit.card(UiKit.row([place, arms, UiKit.grow(words), UiKit.label(UiKit.commas(int(r["renown"])), 15, UiKit.CYAN if you else UiKit.TEXT, "mono")], 11),
			UiKit.RAISED if you else UiKit.SLATE, UiKit.CYAN if you else UiKit.LINE, 8.0)
		_content.add_child(card)
		if you:
			mine = card
	await get_tree().process_frame
	if is_instance_valid(mine):
		_scroll.scroll_vertical = maxi(0, int(mine.position.y - _scroll.size.y * 0.45))


func _log() -> void:
	var tint: Dictionary = {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}
	var notes: Array[Dictionary] = GameState.session.notes
	if notes.is_empty():
		_content.add_child(UiKit.para("Nothing has happened yet. It will.", 15, UiKit.FAINT))
	for i: int in range(notes.size() - 1, -1, -1):
		var when: Label = UiKit.label(notes[i]["at"], 13, UiKit.FAINT, "mono")
		when.custom_minimum_size.x = 100
		when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_content.add_child(UiKit.row([when, UiKit.para(notes[i]["text"], 15, tint.get(notes[i]["tone"], UiKit.TEXT))], 10))
