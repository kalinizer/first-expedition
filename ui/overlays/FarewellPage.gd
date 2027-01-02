class_name FarewellPage extends Control
## One page of paper for each person who did not come back, before any numbers. The page is turned by hand.

signal turned_all

var dead: Array = []                      # rows of report["dead"]
var _at: int = 0
var _on: Control
var _asked: Dictionary = {}               # hero id -> the counting that was begun for them, see Fate.Work


static func make(of: Array) -> FarewellPage:
	var p: FarewellPage = FarewellPage.new()
	p.dead = of
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.theme()
	_show()


func turn() -> void:
	for c: Node in get_children():
		if c is FatePage:                  # going back closes the question first
			(c as FatePage).close()
			return
	_at += 1
	if _at >= dead.size():
		Sound.hush_tune()
		turned_all.emit()
		queue_free()
	else:
		_show()


func _show() -> void:
	if _on != null:
		_on.queue_free()
	var d: Dictionary = dead[_at]
	var kept: Dictionary = GameState.session.memorial.of(str(d["id"]))
	var soft: Color = Color("6b5548")
	var face: Portrait = Portrait.make(d["visual"], int(d.get("star", 1)), false, 2, true)
	face.on_paper = true
	face.worn = {"scars": (kept.get("marks", []) as Array).size(), "years": int(kept.get("age", 0))}
	var tall: float = minf(get_viewport_rect().size.y - 72.0, get_viewport_rect().size.x * 0.40)
	face.custom_minimum_size = Vector2(tall * 0.92, tall)
	face.size = face.custom_minimum_size
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var said_how: Array[String] = Grief.page_of(kept)
	if said_how.is_empty():
		said_how.append("%s, %s." % [d["killer"], SideDoors.name_of(int(kept.get("floor", 0)))])
	var words: VBoxContainer = UiKit.col([UiKit.named(str(d["name"]), 40, UiKit.SEPIA, 24, "title")], 2)
	for line: String in said_how:
		words.add_child(UiKit.para(line, 17, soft))
	if str(d.get("save", "")) != "":
		words.add_child(UiKit.para(str(d["save"]), 15, LostPage.RUST))
	if str(kept.get("last_words", "")) != "":
		var said: Label = UiKit.para("\u201c%s\u201d" % kept["last_words"], 24, UiKit.SEPIA)
		said.add_theme_font_override("font", UiKit.font("quote"))
		said.add_theme_constant_override("line_spacing", -9)      # Grenze leaves a lot of air above its letters
		words.add_child(UiKit.pad(said, 0, 10, 0, 10))
	var days: int = int(kept.get("days", 0))
	var kills: int = int(kept.get("kills", 0))
	words.add_child(UiKit.para("%s here. %s." % ["One day" if days <= 1 else "%d days" % days, "Stopped nobody" if kills == 0 else "Stopped one enemy" if kills == 1 else "Stopped %d enemies" % kills], 15, soft))
	if str(kept.get("unfinished", "")) != "":
		words.add_child(UiKit.para(str(kept["unfinished"]), 15, LostPage.RUST))
	for one: Dictionary in (kept.get("mourners", []) as Array).slice(0, 1):
		words.add_child(UiKit.para(str(one["line"]), 15, soft))
	for line: String in Blame.page(kept):
		words.add_child(UiKit.para(line, 15, LostPage.RUST))
	var names: Control = _burial(words, str(d["id"]), kept, soft)
	if Quirks.first_line(kept) != "":
		words.add_child(UiKit.para(Quirks.first_line(kept), 15, soft))
	if Tomorrow.page(kept) != "":
		words.add_child(UiKit.para(Tomorrow.page(kept), 15, soft))
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var text: ScrollContainer = UiKit.scroll(words)
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var next: Button = LostPage._pen("Turn the page", turn)
	next.add_theme_font_size_override("font_size", 20)
	next.add_theme_font_override("font", UiKit.font("title"))
	next.custom_minimum_size = Vector2(140, UiKit.TOUCH)
	var foot: HBoxContainer = UiKit.row([UiKit.label("%d of %d" % [_at + 1, dead.size()] if dead.size() > 1 else "", 15, soft, "strong"), UiKit.spacer(), next], 8)
	if Fate.problem(GameState.session, str(d["id"])) == "":
		var why: Button = LostPage._pen(Fate.table()["text"]["ask"], _was_it_me.bind(str(d["id"])))
		why.custom_minimum_size = Vector2(150, UiKit.TOUCH)
		foot.add_child(why)
		foot.move_child(why, next.get_index())
	# Who is to speak stands still under the words: on a low screen it would be under the edge, and nobody would know they were asked
	var cols: HBoxContainer = UiKit.row([face, UiKit.grow(UiKit.col([text, names, foot] if names != null else [text, foot], 4))], 30)
	_on = UiKit.pad(cols, 44, 28, 48, 24)
	_on.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_on)
	UiKit.fade_in(_on, 0.45)
	Sound.tune(Tune.back_into_the_light(Tune.cut_short(str(d["id"]), str(kept.get("name", d["name"])))), -2.0, 0.9)


## Whether the body is home, and who says something for them: the row to choose from, or null.
func _burial(words: VBoxContainer, id: String, kept: Dictionary, soft: Color) -> Control:
	var s: GameSession = GameState.session
	var body: String = Burial.body_line(s, kept)
	if body != "":
		words.add_child(UiKit.para(body, 15, soft))
	var t: Dictionary = Burial.table()["speak"]
	if kept.has("speech"):
		words.add_child(UiKit.para("%s: \u201c%s\u201d" % [kept["speaker_name"], kept["speech"]], 15, UiKit.SEPIA))
		return null
	var who: Array[String] = Burial.speakers(s, id)
	if who.is_empty():
		return null
	var names: HFlowContainer = HFlowContainer.new()      # wraps: four or five names are wider than the column
	names.add_theme_constant_override("h_separation", 6)
	names.add_child(UiKit.label(str(t["ask"]), 15, soft))
	for h: String in who:
		var b: Button = LostPage._pen(s.hero(h).given_name(), func() -> void:
			GameState.speak_for(id, h)
			_show())
		b.custom_minimum_size = Vector2(72, UiKit.TOUCH)
		names.add_child(b)
	return names


func _was_it_me(id: String) -> void:
	if not _asked.has(id):
		_asked[id] = Fate.ask(GameState.session, id)
	add_child(FatePage.make(_asked[id]))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.PAPER)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-12), Color(UiKit.SEPIA, 0.28), false, 1.0)
