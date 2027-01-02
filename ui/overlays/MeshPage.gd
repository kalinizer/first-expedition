class_name MeshPage extends Control
## What really happened, on the left, and what each of them holds of it, on the right. The paper and ink of the Chronicle, and opened from
## it. Whoever has something wrong can be shown so: choose who, then the piece that speaks against it. See core/mesh/Inquiry.gd.

signal closed()

const MOST: int = 60                    # rows of the list: the latest, or the latest somebody has wrong

var _list: VBoxContainer
var _page: VBoxContainer
var _talks: Label
var _tabs: HBoxContainer
var _tab: int = 0                       # everything, what is not so, lost schools
var _lost: String = ""
var _when: String = ""
var _then: String = ""
var _deed: int = 0
var _who: String = ""
var _said: String = ""                  # what came of the last piece
var _two: Dictionary = {}               # deeds that are told in two ways


static func open_on(parent: Node, deed: int = 0) -> MeshPage:
	var page: MeshPage = MeshPage.new()
	page._deed = deed
	page.closed.connect(page.queue_free)
	parent.add_child(page)
	return page


func close() -> void:
	closed.emit()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.theme()
	_talks = ChroniclePage._text("", 15, ChroniclePage.FADED)
	_talks.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tabs = UiKit.row([], 4)
	_list = UiKit.col([], 0)
	_page = UiKit.col([], 8)
	var left: ScrollContainer = UiKit.scroll(UiKit.pad(_list, 0, 0, 10, 8))
	var right: ScrollContainer = UiKit.scroll(UiKit.pad(_page, 0, 0, 12, 8))
	for s: ScrollContainer in [left, right]:
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var both: HBoxContainer = UiKit.row([UiKit.grow(left, 0.8), UiKit.grow(right, 1.2)], 18)
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head: HBoxContainer = UiKit.row([UiKit.label("What happened", 28, UiKit.SEPIA, "quote"), _tabs, UiKit.push(), _talks, LostPage._pen("Close", close)], 12)
	var page: MarginContainer = UiKit.pad(UiKit.col([head, both], 4), 44, 16, 36, 26)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_show()
	UiKit.fade_in(self, 0.3)


func _show() -> void:
	var s: GameSession = GameState.session
	var wrong: Dictionary = {}
	for c: Dictionary in Inquiry.open(s):
		wrong[int(c["deed"]["id"])] = int(wrong.get(int(c["deed"]["id"]), 0)) + 1
	_two.clear()
	for o: Dictionary in Oath.open(s):
		_two[int(o["deed"])] = true
	var left: int = Inquiry.talks_left(s)
	_talks.text = "No more talks today" if left <= 0 else "One talk left today" if left == 1 else "%d talks left today" % left
	UiKit.clear(_tabs)
	var schools: Dictionary = Origins.lost(s)
	for i: int in 3 if not schools.is_empty() else 2:
		var b: Button = LostPage._pen(["Everything", "Not so (%d)" % wrong.size(), "Lost schools (%d)" % schools.size()][i], _turn_to.bind(i))
		if i == _tab:
			b.add_theme_color_override("font_color", LostPage.RUST)
		_tabs.add_child(b)
	UiKit.clear(_list)
	if _tab == 2:
		_schools(s, schools)
		return
	var shown: Array = Deeds.all(s).filter(func(d: Dictionary) -> bool: return _tab == 0 or wrong.has(int(d["id"])))
	shown = shown.slice(-MOST)
	shown.reverse()
	if Deeds.of(s, _deed).is_empty() and not shown.is_empty():
		_deed = int(shown[0]["id"])
	if shown.is_empty():
		_list.add_child(ChroniclePage._text("Nobody has anything wrong that you could show them." if _tab == 1 else "Nothing has happened yet that anybody would tell. Each floor, each gift and each quarrel gives them something.", 15, ChroniclePage.FADED))
	for d: Dictionary in shown:
		_list.add_child(_row(d, wrong.has(int(d["id"]))))
	_open(s)


func _turn_to(tab: int) -> void:
	_tab = tab
	_lost = ""
	_deed = 0
	_who = ""
	_said = ""
	_show()


func _row(d: Dictionary, wrong: bool) -> Button:
	var two: bool = _two.has(int(d["id"]))
	var words: VBoxContainer = UiKit.col([ChroniclePage._text("Day %d%s" % [int(d["day"]), ", told in two ways" if two else ", and somebody has it wrong" if wrong else ""], 13, LostPage.RUST if wrong or two else ChroniclePage.FADED),
		ChroniclePage._text(Deeds.line(d), 15, UiKit.SEPIA)], 0)
	return _pressable(words, int(d["id"]) == _deed, _choose.bind(int(d["id"])))


## A piece of the page that can be touched: no box, only a stroke beside it once it is chosen.
func _pressable(inside: Control, chosen: bool, on_press: Callable) -> Button:
	var b: Button = UiKit.button("", "", on_press)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiKit.bare(0.0))
	var body: MarginContainer = UiKit.pad(inside, 10, 5, 4, 5)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	b.add_child(body)
	var fit: Callable = func() -> void: b.custom_minimum_size.y = maxf(UiKit.TOUCH, body.get_combined_minimum_size().y)
	body.minimum_size_changed.connect(fit)      # a line that wraps is only as tall as it is once it knows its width
	fit.call()
	b.draw.connect(func() -> void:
		if chosen:
			b.draw_rect(Rect2(0, 6, 3, b.size.y - 12), LostPage.RUST)
		b.draw_line(Vector2(10, b.size.y), Vector2(b.size.x - 4, b.size.y), Color(UiKit.SEPIA, 0.18), 1.0))
	return b


func _choose(id: int) -> void:
	_deed = id
	_who = ""
	_said = ""
	_show()


func _open(s: GameSession) -> void:
	UiKit.clear(_page)
	var d: Dictionary = Deeds.of(s, _deed)
	if d.is_empty():
		return
	var line: Label = ChroniclePage._text(Deeds.line(d), 20, UiKit.SEPIA)
	line.add_theme_font_override("font", UiKit.font("quote"))
	_page.add_child(line)
	var whole: Dictionary = Deeds.of(s, int(d["of"]))
	if not whole.is_empty():
		_page.add_child(ChroniclePage._text("Part of it: " + Deeds.line(whole), 14, ChroniclePage.FADED))
	if _said != "":
		_page.add_child(ChroniclePage._text(_said, 16, LostPage.RUST))
	_oaths(s)
	var all: Array[HeroData] = Minds.holders(s, d)
	all.sort_custom(func(a: HeroData, b: HeroData) -> bool:
		var x: Dictionary = Minds.of(s, d, a.hero_id)
		var y: Dictionary = Minds.of(s, d, b.hero_id)
		return bool(x["saw"]) if x["saw"] != y["saw"] else float(x["sure"]) > float(y["sure"]) if x["sure"] != y["sure"] else a.hero_id < b.hero_id)
	_page.add_child(ChroniclePage._head("What they hold of it"))
	if all.is_empty():
		_page.add_child(ChroniclePage._text("Nobody here knows of it.", 15, ChroniclePage.FADED))
	for h: HeroData in all:
		_page.add_child(_mind(s, d, h))
		if h.hero_id == _who:
			_page.add_child(UiKit.pad(_pieces(s, d, h), 14, 0, 0, 6))


## Two of them tell this one differently. The Master can swear to it, if it was on the screen. See core/salin/Oath.gd.
func _oaths(s: GameSession) -> void:
	var here: Array[Dictionary] = Oath.open(s).filter(func(o: Dictionary) -> bool: return int(o["deed"]) == _deed)
	if here.is_empty():
		return
	_page.add_child(ChroniclePage._head(Oath.words("head")))
	for o: Dictionary in here:
		for who: String in ["a", "b"]:
			_page.add_child(ChroniclePage._text("%s: \u201c%s\u201d" % [Deeds.name_of(s, o[who]), o["says_" + who]], 16, UiKit.SEPIA))
		var why: String = Oath.problem(s, o["id"])
		if why != "":
			_page.add_child(ChroniclePage._text(why if why.ends_with(".") else why + ".", 15, ChroniclePage.FADED))
			continue
		var b: Button = UiKit.button(Oath.words("button"), "main", _swear.bind(o["id"]))
		b.custom_minimum_size = Vector2(220, 54)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_page.add_child(b)


func _swear(id: String) -> void:
	var r: Dictionary = GameState.swear_oath(id)
	_said = str(r["text"]) if r["ok"] else str(r["reason"])
	_show()


func _mind(s: GameSession, d: Dictionary, h: HeroData) -> Button:
	var m: Dictionary = Minds.of(s, d, h.hero_id)
	var how: String = Minds.source(s, m) + ". " + ("Sure of it" if float(m["sure"]) >= 0.8 else "Fairly sure" if float(m["sure"]) >= 0.5 else "Not sure at all")
	if int(m["grown"]) > 0:
		how += ". " + str(Deeds.table()["grown"][int(m["grown"])])
	var words: VBoxContainer = UiKit.col([UiKit.fit(h.given_name(), 17, UiKit.SEPIA, "title"), ChroniclePage._text(how + ".", 13, ChroniclePage.FADED)], 0)
	var says: String = Minds.says(s, d, h.hero_id)
	if says != "":
		words.add_child(ChroniclePage._text("\u201c%s\u201d" % says, 15, UiKit.SEPIA))
	for was: Dictionary in m["old"]:
		words.add_child(ChroniclePage._text("Saw it otherwise until day %d. %s." % [int(was["day"]), was["why"]], 13, ChroniclePage.FADED))
	return _pressable(words, h.hero_id == _who, _pick.bind(h.hero_id))


func _pick(id: String) -> void:
	_who = "" if _who == id else id
	_said = ""
	_show()


## What can be done with whoever is chosen: hear them out, or lay something in front of them.
func _pieces(s: GameSession, d: Dictionary, h: HeroData) -> VBoxContainer:
	var out: VBoxContainer = UiKit.col([], 2)
	var why: String = Inquiry.ask_problem(s, d, h.hero_id)
	var hear: Button = LostPage._pen("Hear them out, and keep what they say", _ask.bind(h.hero_id))
	hear.disabled = why != ""
	hear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.add_child(hear)
	if why != "":
		out.add_child(ChroniclePage._text(why + ".", 13, ChroniclePage.FADED))
	var there: Array[Dictionary] = Inquiry.pieces(s, d).filter(func(p: Dictionary) -> bool: return p["id"] != "said:" + h.hero_id)
	if there.is_empty():
		return out
	out.add_child(ChroniclePage._text("If %s has it wrong, one of these speaks against it:" % h.given_name(), 14, UiKit.SEPIA))
	for p: Dictionary in there:
		var b: Button = _pressable(UiKit.col([ChroniclePage._text(p["text"], 15, UiKit.SEPIA), ChroniclePage._text(p["from"], 13, ChroniclePage.FADED)], 0), false, _put.bind(h.hero_id, p["id"]))
		b.disabled = Inquiry.put_problem(s, d, h.hero_id, p["id"]) != ""
		b.modulate.a = 0.5 if b.disabled else 1.0
		out.add_child(b)
	return out


func _ask(id: String) -> void:
	var r: Dictionary = GameState.ask_about(_deed, id)
	_said = "Now you can hold it against what the others say." if r["ok"] else str(r["reason"])
	_show()


func _put(id: String, piece: String) -> void:
	var r: Dictionary = GameState.set_right(_deed, id, piece)
	_said = str(r["text"]) if r["ok"] else str(r["reason"])
	_show()


# ------------------------------------------------------------------ a school nobody knows any more

func _schools(s: GameSession, schools: Dictionary) -> void:
	if not schools.has(_lost):
		_lost = "" if schools.is_empty() else str(schools.keys()[-1])
		_when = ""
		_then = ""
	UiKit.clear(_page)
	for id: String in schools:
		var words: VBoxContainer = UiKit.col([ChroniclePage._text("%s, %d left to find" % ["Of this house" if schools[id]["school"] != "" else "From before this house", (schools[id]["traces"] as Array).size()], 13, ChroniclePage.FADED),
			ChroniclePage._text(schools[id]["name"], 17, UiKit.SEPIA)], 0)
		_list.add_child(_pressable(words, id == _lost, _turn_school.bind(id)))
	if _said != "":
		_page.add_child(ChroniclePage._text(_said, 16, LostPage.RUST))
	if _lost == "":
		return
	var row: Dictionary = schools[_lost]
	_page.add_child(ChroniclePage._head(row["name"]))
	for t: String in row["has"]:
		_page.add_child(ChroniclePage._text(Origins.table()["traces"][t]["text"], 15, UiKit.SEPIA))
	if (row["has"] as Array).is_empty():
		_page.add_child(ChroniclePage._text("Nobody has said anything about it yet.", 15, ChroniclePage.FADED))
	if row["school"] != "" and not (row["traces"] as Array).is_empty():
		var ask: HFlowContainer = HFlowContainer.new()
		for h: HeroData in s.heroes:
			if Origins.recall_problem(s, _lost, h.hero_id) == "":
				ask.add_child(LostPage._pen("Ask " + h.given_name(), _recall.bind(h.hero_id)))
		if ask.get_child_count() > 0:
			_page.add_child(ask)
		else:
			ask.queue_free()
	for part: String in ["when", "then"]:
		_page.add_child(ChroniclePage._text("What set it off?" if part == "when" else "And what did it do?", 14, ChroniclePage.FADED))
		for x: String in row[part]:
			var says: String = Forms.table()[part][x]["text"]
			_page.add_child(_pressable(ChroniclePage._text(says.left(1).to_upper() + says.substr(1), 15, UiKit.SEPIA), x == (_when if part == "when" else _then), _part.bind(part, x)))
	if _when == "" or _then == "":
		return
	var try_it: HFlowContainer = HFlowContainer.new()
	var why: String = ""
	for h: HeroData in s.heroes:
		var no: String = Origins.try_problem(s, _lost, h.hero_id, _when, _then)
		if no == "":
			try_it.add_child(LostPage._pen("%s tries it" % h.given_name(), _try.bind(h.hero_id)))
		elif why == "" or Forms.hands(str(h.weapon["kind"])) == Forms.hands(row["weapon"]):
			why = "%s: %s" % [h.given_name(), no.left(1).to_lower() + no.substr(1)]
	if try_it.get_child_count() > 0:
		_page.add_child(try_it)
	else:
		try_it.queue_free()
		_page.add_child(ChroniclePage._text("Nobody can try it now. %s." % why, 14, LostPage.RUST))


func _turn_school(id: String) -> void:
	_lost = id
	_when = ""
	_then = ""
	_said = ""
	_show()


func _part(part: String, x: String) -> void:
	if part == "when":
		_when = x
	else:
		_then = x
	_said = ""
	_show()


func _recall(id: String) -> void:
	var r: Dictionary = GameState.ask_school(_lost, id)
	_said = str(r["text"]) if r["ok"] else str(r["reason"])
	_show()


func _try(id: String) -> void:
	var r: Dictionary = GameState.try_school(_lost, id, _when, _then)
	_said = str(r["text"]) if r["ok"] else str(r["reason"])
	_show()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("32241d"))
	var r: Rect2 = Rect2(Vector2.ZERO, size).grow_individual(-22, -12, -22, -12)
	draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, UiKit.PAPER)
	draw_rect(r.grow(-5), Color(UiKit.SEPIA, 0.28), false, 1.0)
