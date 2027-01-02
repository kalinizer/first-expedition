class_name ChroniclePage extends Control
## This run on one scrolling page, in the paper and ink of LostPage: who came through the door and is still here, and
## who did not. It only says what the save holds. Somebody dead whom nobody alive remembers keeps their name and nothing else.
##
## From anywhere: ChroniclePage.open_on(parent). Android back is handled by Main._go_back().

signal closed()

var called: String = "Chronicle"

const FACE: Vector2 = Vector2(56, 58)
const FADED: Color = Color("6b5548")


## Adds the page over parent and frees it when it is closed.
static func open_on(parent: Node) -> ChroniclePage:
	var page: ChroniclePage = ChroniclePage.new()
	page.closed.connect(page.queue_free)
	parent.add_child(page)
	return page


func close() -> void:
	closed.emit()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.theme()
	var title: Label = UiKit.label(called, 30, UiKit.SEPIA, "quote")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.grow(title)
	var balance: Control = Control.new()             # as wide as Close, so the title stays in the middle
	balance.custom_minimum_size.x = 72
	var shut: Button = LostPage._pen("Close", close)
	shut.custom_minimum_size.x = 72
	var list: VBoxContainer = UiKit.col([], 12)
	_write(list, GameState.session)
	var roll: ScrollContainer = UiKit.scroll(UiKit.pad(list, 0, 2, 14, 8))
	roll.get_v_scroll_bar().modulate = Color(UiKit.SEPIA, 0.5)
	var page: MarginContainer = UiKit.pad(UiKit.col([UiKit.row([balance, title, shut], 0), roll], 2), 44, 16, 36, 26)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	UiKit.fade_in(self, 0.3)


func _write(list: VBoxContainer, s: GameSession) -> void:
	var fallen: Array[Dictionary] = s.memorial.fallen
	# Every arrival takes the next number. Whoever is in none of the three lists left without a record.
	var accounted: int = s.heroes.size() + fallen.size() + s.sent_away.size() + int(Taken.is_one(s))
	var came: int = maxi(int(s.cursors.get("HERO", 0)), accounted)
	list.add_child(_text("Day %d. %s came through the door." % [s.clock.day(), "One person" if came == 1 else "%d people" % came], 17, UiKit.SEPIA))

	if Rewatch.ready(s) and s.raid == null:
		var see: Button = LostPage._pen("Watch the last fight again", func() -> void: EventBus.rewatch_asked.emit())
		see.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		list.add_child(see)
	if not Deeds.all(s).is_empty():
		var what: Button = LostPage._pen("What happened, and who believes what", func() -> void: MeshPage.open_on(self))
		what.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		list.add_child(what)
	list.add_child(_head("Still here"))
	if s.heroes.is_empty():
		list.add_child(_text("Nobody is here.", 15, UiKit.SEPIA))
	var living: Array[HeroData] = s.heroes.duplicate()
	living.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.summon_index < b.summon_index)
	for h: HeroData in living:
		list.add_child(_living(s, h))

	list.add_child(_head("Dead"))
	if fallen.is_empty():
		list.add_child(_text("Nobody has died.", 15, UiKit.SEPIA))
	for f: Dictionary in fallen:
		list.add_child(_dead(s, f))

	if not Seasons.done(s).is_empty():
		list.add_child(_head("Seasons"))
	for d: Dictionary in Seasons.done(s):
		list.add_child(_text("%s %s." % [Seasons.line(d), Seasons.how(d)], 15, UiKit.SEPIA))

	var unrecorded: int = came - accounted
	if s.sent_away.is_empty() and unrecorded == 0:
		return
	list.add_child(_head("Gone"))
	for gone: Dictionary in s.sent_away:
		var line: String = "%s went to the lobby of %s" % [gone.get("name", "Someone"), gone.get("rival", "another Master")]
		line += " on day %d." % int(gone["day"]) if int(gone.get("day", 0)) > 0 else "."
		list.add_child(_text(line + (" They wrote once." if gone.get("wrote", false) else ""), 15, UiKit.SEPIA))
	if unrecorded > 0:
		list.add_child(_text("One more is not here. No name was kept." if unrecorded == 1 else "%d more are not here. No names were kept." % unrecorded, 15, UiKit.SEPIA))


func _living(s: GameSession, h: HeroData) -> Control:
	var face: Portrait = _face(h.visual, h.star_rank, h.age(), h.lasting_marks.size())
	var words: VBoxContainer = UiKit.col([UiKit.fit(h.hero_name, 20, UiKit.SEPIA, "title")], 1)
	var world: DimensionData = s.worlds.get(h.home_dimension_id)
	var from: String = h.profession + (" of " + world.world_name if world != null else "")
	words.add_child(_text(("Came on day %d. %s." % [h.arrived_day, from]) if h.arrived_day > 0 else from + ".", 15, FADED))
	words.add_child(_text(_record(h.expeditions, h.kills), 15, FADED))
	if not Nature.goal_done(h):
		var goal: Dictionary = Nature.goal(h)
		var taken: String = str(h.taken_goal.get("from", ""))
		words.add_child(_text("Is finishing %s for %s." % [goal["what"], taken] if taken != "" else str(goal["doing"]), 15, UiKit.SEPIA))
	var grief: Dictionary = s.grief_for.get(h.hero_id, {})
	if int(s.mourning.get(h.hero_id, 0)) > 0 and grief.has("name"):
		words.add_child(_text(("Misses %s, who is somewhere else." if grief.get("kind", "") == "gone" else "Is mourning %s.") % grief["name"], 15, LostPage.RUST))
	return _entry(face, words)


## One row of the list of the dead. Older saves kept less, so any of it may be missing.
func _dead(s: GameSession, f: Dictionary) -> Control:
	var id: String = str(f.get("id", ""))
	var name_of: Label = _struck(str(f.get("name", "Someone")))
	var words: VBoxContainer = UiKit.col([name_of], 1)
	var story: Dictionary = Witness.of(s, id)
	# A story from a save that did not yet list who knew them cannot say they are forgotten.
	var held: float = Witness.held(s, id) if story.has("knew") else 1.0
	if held <= 0.0:
		return _entry(null, words)
	var face: Portrait = null
	if not (f.get("visual", {}) as Dictionary).is_empty():
		face = _face(f["visual"], int(f.get("star", 1)), int(f.get("age", 0)), (f.get("marks", []) as Array).size())
		face.on_paper = true
		face.forgotten = 1.0 - held
	var day: int = int(f.get("day", 0))
	var stay: int = int(f.get("days", 0))
	var when: String = "Day %d to day %d. " % [day - stay + 1, day] if stay > 1 else ("Day %d. " % day if day > 0 else "")
	var who: String = str(f.get("profession", ""))
	if str(f.get("world", "")) != "":
		who += (" of " if who != "" else "From ") + str(f["world"])
	if when + who != "":
		words.add_child(_text(when + (who + "." if who != "" else ""), 15, FADED))
	var how: String = str(f.get("how", ""))
	if how == "":
		var cause: String = str(f.get("cause", ""))       # not capitalize(): that would capital every word
		how = cause.left(1).to_upper() + cause.substr(1) + "." if cause != "" else ""
	if how != "":
		words.add_child(_text(how, 15, UiKit.SEPIA))
	if str(f.get("last_words", "")) != "":
		var said: Label = _text("\u201c%s\u201d" % f["last_words"], 20, LostPage.RUST)
		said.add_theme_font_override("font", UiKit.font("quote"))
		words.add_child(said)
	if f.has("expeditions"):
		words.add_child(_text(_record(int(f["expeditions"]), int(f.get("kills", 0))), 15, FADED))
	var shown: int = 0
	for one: Dictionary in f.get("mourners", []):
		if shown < 2 and one.get("kind", "") != "settlement" and str(one.get("line", "")) != "":
			words.add_child(_text(str(one["line"]), 15, FADED))
			shown += 1
	if str(f.get("unfinished", "")) != "":
		words.add_child(_text(str(f["unfinished"]), 15, LostPage.RUST))
	return _entry(face, words)


static func _record(expeditions: int, kills: int) -> String:
	var out: String = LostPage._times(expeditions) + "."
	if kills > 0:
		out += " Killed %d." % kills
	return out


static func _face(visual: Dictionary, star: int, years: int, scars: int) -> Portrait:
	var face: Portrait = Portrait.make(visual, star, false, 1, true)
	face.cut_out = true
	face.worn = {"years": years, "scars": scars}
	face.custom_minimum_size = FACE
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return face


## A face, or the room where one would be, and what is written beside it.
static func _entry(face: Control, words: Control) -> HBoxContainer:
	if face == null:
		face = Control.new()
		face.custom_minimum_size.x = FACE.x
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return UiKit.row([face, UiKit.grow(words)], 14)


static func _text(text: String, size: int, color: Color) -> Label:
	var l: Label = LostPage._line(text, color)
	l.add_theme_font_size_override("font_size", size)
	return l


static func _head(text: String) -> Control:
	var rule: ColorRect = ColorRect.new()
	rule.color = Color(UiKit.SEPIA, 0.6)
	rule.custom_minimum_size.y = 2
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return UiKit.col([UiKit.label(text, 24, UiKit.SEPIA, "quote"), rule], 0)


## Struck out by hand, as on the page for the dead.
static func _struck(text: String) -> Label:
	var name_of: Label = UiKit.fit(text, 20, UiKit.SEPIA, "title")
	name_of.draw.connect(func() -> void:
		var wide: float = minf(name_of.size.x, UiKit.font("title").get_string_size(name_of.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_of.get_theme_font_size("font_size")).x)
		var y: float = name_of.size.y * 0.56
		name_of.draw_polyline(PackedVector2Array([Vector2(-3, y + 1.5), Vector2(wide * 0.45, y - 0.5), Vector2(wide + 5, y - 2.0)]), Color(UiKit.SEPIA, 0.85), 1.6, true))
	return name_of


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("32241d"))
	var r: Rect2 = Rect2(Vector2.ZERO, size).grow_individual(-22, -12, -22, -12)
	draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, UiKit.PAPER)
	draw_rect(r.grow(-5), Color(UiKit.SEPIA, 0.28), false, 1.0)
