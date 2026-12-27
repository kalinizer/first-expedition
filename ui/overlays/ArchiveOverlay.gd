class_name ArchiveOverlay extends Sheet
## The Memorial Archive, the atlas of dying worlds, and the log.

var _tab: String = "memorial"
var _content: VBoxContainer
var _tabs: HBoxContainer


func _ready() -> void:
	setup("Archive")
	_tabs = UiKit.row([], 6)
	body.add_child(_tabs)
	_content = UiKit.col([], 7)
	body.add_child(UiKit.scroll(_content))
	_show()


func _show() -> void:
	UiKit.clear(_tabs)
	for t: Array in [["memorial", "Memorial"], ["atlas", "Worlds"], ["log", "Log"]]:
		_tabs.add_child(UiKit.grow(UiKit.button(t[1], "gold" if _tab == t[0] else "", func() -> void:
			_tab = t[0]
			_show())))
	UiKit.clear(_content)
	match _tab:
		"memorial":
			_memorial()
		"atlas":
			_atlas()
		"log":
			_log()


func _memorial() -> void:
	var m: MemorialArchive = GameState.session.memorial
	var shelf: HBoxContainer = UiKit.row([], 8)
	for i: int in m.slots():
		if i < m.relics.size():
			var r: Dictionary = m.relics[i]
			shelf.add_child(UiKit.grow(UiKit.card(UiKit.col([UiKit.label(r["name"], 15, UiKit.GOLD, "strong"), UiKit.para(r["owner"], 14, UiKit.TEXT),
				UiKit.para("%s. %d kills." % [r["owner_world"], int(r["owner_kills"])], 13, UiKit.FAINT)], 2), UiKit.SLATE, UiKit.GOLD)))
		else:
			shelf.add_child(UiKit.grow(UiKit.card(UiKit.para("Empty", 14, UiKit.FAINT), UiKit.SLATE)))
	_content.add_child(shelf)
	_content.add_child(UiKit.para("Grief weighs %d%% less because of what is on this shelf." % roundi((1.0 - m.grief_factor()) * 100.0) if not m.relics.is_empty()
		else "When a squad carries a weapon home, it can rest here. Each one makes grief 5% lighter for everyone.", 14))
	if m.fallen.is_empty():
		_content.add_child(UiKit.para("No names yet.", 15, UiKit.FAINT))
	for i: int in range(m.fallen.size() - 1, -1, -1):
		var f: Dictionary = m.fallen[i]
		_content.add_child(UiKit.card(UiKit.row([Portrait.make(f["visual"], int(f["star"]), false, 2, true, true), UiKit.grow(UiKit.col([
			UiKit.row([UiKit.label(f["name"], 17, UiKit.TEXT, "strong"), UiKit.stars(int(f["star"]), 11)], 8),
			UiKit.para("%s of %s. %s, day %d." % [f["profession"], f["world"], f["cause"], int(f["day"])], 14)], 1))], 10), UiKit.SLATE))


func _atlas() -> void:
	var s: GameSession = GameState.session
	var here: Dictionary = {}
	for h: HeroData in s.heroes:
		here[h.home_dimension_id] = str(here.get(h.home_dimension_id, "")) + ("" if not here.has(h.home_dimension_id) else ", ") + h.given_name()
	_content.add_child(UiKit.para("%d worlds are ending at once. These are the ones your people came from." % s.atlas.size(), 14))
	for w: DimensionData in s.atlas:
		if not here.has(w.dimension_id):
			continue
		var left: int = w.collapse_clock_ticks - s.clock.hours
		_content.add_child(UiKit.card(UiKit.row([UiKit.grow(UiKit.col([
			UiKit.label("%s, Dimension %d" % [w.world_name, w.dimension_id], 17, UiKit.TEXT, "strong"),
			UiKit.para("%s: %s. They fight with %s." % [w.catastrophe_type, w.catastrophe_text, w.magic_system.to_lower()], 14),
			UiKit.para("Home of %s." % here[w.dimension_id], 14, UiKit.CYAN)], 2)),
			UiKit.label("%d days left" % ceili(left / 24.0) if left > 0 else "Gone", 14, UiKit.GOLD if left > 0 else UiKit.RED, "mono")]), UiKit.SLATE))


func _log() -> void:
	var tint: Dictionary = {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}
	var notes: Array[Dictionary] = GameState.session.notes
	if notes.is_empty():
		_content.add_child(UiKit.para("Nothing has happened yet. It will.", 15, UiKit.FAINT))
	for i: int in range(notes.size() - 1, -1, -1):
		var when: Label = UiKit.label(notes[i]["at"], 13, UiKit.FAINT, "mono")
		when.custom_minimum_size.x = 108
		when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_content.add_child(UiKit.row([when, UiKit.para(notes[i]["text"], 15, tint.get(notes[i]["tone"], UiKit.TEXT))], 10))
