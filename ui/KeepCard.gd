class_name KeepCard extends RefCounted
## A picture of one moment to keep or to show somebody: who died, or who came home from a boss. Painted from what the game knows, on a page
## of its own, and written where HousePicture puts its own. Nothing is sent anywhere.

const SIZE: Vector2i = Vector2i(1600, 900)


## Somebody from the memorial, or from a report.
static func of_the_dead(s: GameSession, d: Dictionary) -> Control:
	var m: Dictionary = s.memorial.of(str(d.get("id", "")))
	var face: Portrait = Portrait.make(d["visual"], int(d.get("star", 1)), false, 1, true)
	face.on_paper = true
	face.custom_minimum_size = Vector2(600, 730)
	var words: VBoxContainer = UiKit.col([], 14)
	words.add_child(UiKit.named(str(d["name"]), 84, UiKit.SEPIA))
	words.add_child(UiKit.para("Fell on %s, Day %d" % [SideDoors.name_of(int(m.get("floor", d.get("floor", 1)))), int(m.get("day", s.clock.day()))], 34, Color("6b5548")))
	var how: String = str(m.get("how", ""))
	if how != "":
		words.add_child(UiKit.para(how, 34, UiKit.SEPIA))
	if str(m.get("last_words", "")) != "":
		words.add_child(UiKit.para("\"%s\"" % str(m["last_words"]).trim_prefix("\"").trim_suffix("\""), 40, Color("7a2c1d")))
	return _page(s, UiKit.row([face, UiKit.grow(words)], 60), UiKit.PAPER, UiKit.SEPIA)


## The report of a floor with somebody at its end: who stands there, and who does not any more.
static func of_the_won(s: GameSession, r: Dictionary) -> Control:
	var line: HBoxContainer = UiKit.row([], 18)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for id: String in r["survivors"]:
		var h: HeroData = s.hero(id)
		if h != null:
			line.add_child(_one(Portrait.of(h, 1, false, "determined"), h.given_name(), UiKit.TEXT))
	for d: Dictionary in r["dead"]:
		var gone: Portrait = Portrait.make(d["visual"], int(d.get("star", 1)), false, 1, false)
		gone.modulate = Color(0.45, 0.42, 0.42)
		line.add_child(_one(gone, str(d["name"]).get_slice(" ", 0), UiKit.RED))
	var all: VBoxContainer = UiKit.col([], 10)
	all.add_child(UiKit.named("%s is dead" % boss_of(r), 76, UiKit.TEXT))
	var lost: int = (r["dead"] as Array).size()
	all.add_child(UiKit.para("%s, Day %d. %s" % [r["floor_name"], s.clock.day(), "All of them came home." if lost == 0 else "One did not come home." if lost == 1 else "%d did not come home." % lost], 32, UiKit.SOFT))
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(line)
	return _page(s, all, Color("171113"), UiKit.SOFT)


static func _one(face: Portrait, called: String, ink: Color) -> Control:
	face.custom_minimum_size = Vector2(280, 515)
	var l: Label = UiKit.named(called, 32, ink)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return UiKit.col([face, l], 8)


static func _page(s: GameSession, what: Control, paper: Color, ink: Color) -> Control:
	var page: PanelContainer = PanelContainer.new()
	page.theme = UiKit.theme()
	page.size = SIZE
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = paper
	box.set_content_margin_all(54.0)
	box.content_margin_bottom = 34.0
	page.add_theme_stylebox_override("panel", box)
	what.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var game: String = str(ProjectSettings.get_setting("application/config/name")).get_slice(" - ", 0)
	var foot: HBoxContainer = UiKit.row([UiKit.label(s.base_name, 26, ink), UiKit.spacer(), UiKit.label(game, 26, ink)], 20)
	page.add_child(UiKit.col([what, foot], 18))
	return page


## The one at the end of it, or "" when nobody of that kind fell.
static func boss_of(r: Dictionary) -> String:
	for e: Dictionary in r.get("timeline", []):
		if e["kind"] == "boss_kill":
			return str(e.get("target", ""))
	return ""


## Where it was put, or "". host: anything that is on the screen.
static func take(host: Node, page: Control, called_file: String, folders: Array) -> String:
	var view: SubViewport = SubViewport.new()
	view.size = SIZE
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(view)
	view.add_child(page)
	await host.get_tree().create_timer(0.8).timeout      # faces are painted one after the other, see PortraitStudio
	await RenderingServer.frame_post_draw
	var picture: Image = view.get_texture().get_image()
	view.queue_free()
	return HousePicture.keep(picture, called_file, folders)
