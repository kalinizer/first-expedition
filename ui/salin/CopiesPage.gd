class_name CopiesPage extends Sheet
## Before the door: what each of them would do when a word is shouted, and how they come to know it. It never says who has it wrong.

const SKETCH: Vector2 = Vector2(104, 54)
const PALE: Color = Color("fff6e0")

var squad: Array[String] = []
var _shown: String = ""
var _rows: VBoxContainer


static func make(who: Array[String]) -> CopiesPage:
	var p: CopiesPage = CopiesPage.new()
	p.squad = who.duplicate()
	return p


func _ready() -> void:
	setup("Who knows which word?", 1.0, 1.0, true, "person")
	var all: Array = (Salin.book(GameState.session).get("moments", {}) as Dictionary).keys()
	_rows = UiKit.col([], 3)
	var list: ScrollContainer = UiKit.scroll(_rows)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(list)
	if all.is_empty():
		_rows.add_child(UiKit.para(str(said()["no_words"]), 17, UiKit.TEXT))
		return
	_show(all[0])


static func said() -> Dictionary:
	return Tables.table("salin_hud")


## Which word is looked at. The words stand in the head line, all of them when there is more than one.
func _show(id: String) -> void:
	_shown = id
	var b: Dictionary = Salin.book(GameState.session)
	var old: Node = title_row.get_node_or_null("Pick")
	if old != null:
		title_row.remove_child(old)
		old.queue_free()
	var pick: HBoxContainer = UiKit.row([], 6)
	var ids: Array = (b["moments"] as Dictionary).keys()
	if ids.size() == 1:
		pick.add_child(UiKit.label(str(b["moments"][id]["word"]), 30, UiKit.MARK, "title"))
	else:
		for m: String in ids:
			var one: Button = UiKit.button(str(b["moments"][m]["word"]), "on" if m == id else "", _show.bind(m))
			one.add_theme_font_size_override("font_size", 20)
			pick.add_child(one)
	var at: Control = pick
	if ids.size() > 2:
		var across: ScrollContainer = ScrollContainer.new()
		across.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		across.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		across.custom_minimum_size.x = minf(480.0, get_viewport_rect().size.x - 230.0)
		across.add_child(pick)
		at = across
	at.name = "Pick"
	head(at)
	UiKit.clear(_rows)
	if squad.is_empty():
		_rows.add_child(UiKit.para(str(said()["empty"]), 17, UiKit.TEXT))
	elif not squad.any(func(h: String) -> bool: return not SalinCore.of(b, h, id).is_empty()):
		_rows.add_child(UiKit.para(str(said()["nobody"]), 15, UiKit.SOFT))
	for who: String in squad:
		var h: HeroData = GameState.session.hero(who)
		if h != null:
			_rows.add_child(_person(h, b, id))


func _person(h: HeroData, b: Dictionary, id: String) -> Control:
	var c: Dictionary = SalinCore.of(b, h.hero_id, id)
	var name_of: VBoxContainer = UiKit.col([UiKit.named(h.given_name(), 20, UiKit.TEXT, 15, "strong")], 0)
	name_of.custom_minimum_size.x = 140
	name_of.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line: HBoxContainer = UiKit.row([HeroPlate.face(h, Vector2(48, 53)), name_of], 10)
	if c.is_empty():
		name_of.add_child(UiKit.fit(str(said()["unknown"]), 15, UiKit.FAINT))
		line.modulate.a = 0.75
		return line
	name_of.add_child(UiKit.fit(how(c), 15, UiKit.SOFT))
	var mark: Control = Control.new()
	mark.custom_minimum_size = Vector2(34, 34)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.draw.connect(func() -> void: SalinHud.badge(mark, Rect2(6, 6, 22, 18), c["how"], ""))
	line.add_child(mark)
	var does: VBoxContainer = UiKit.col([], 1)
	does.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	does.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var beats: Array = SalinCore.beats(b, c["version"])
	for role: Array in tells(b["moments"][id], beats):
		var part: Label = UiKit.label(role[0], 15, UiKit.FAINT)
		part.custom_minimum_size.x = 80
		does.add_child(UiKit.row([part, UiKit.named(role[1], 20, UiKit.TEXT, 15, "strong")], 6))
	line.add_child(does)
	var sketch: Control = Control.new()
	sketch.custom_minimum_size = SKETCH
	sketch.draw.connect(_sketch.bind(sketch, b["moments"][id], beats))
	line.add_child(sketch)
	return line


# ------------------------------------------------------------------ in words

static func how(c: Dictionary) -> String:
	var from: HeroData = GameState.session.hero(str(c["from"]))
	var who: String = from.given_name() if from != null else str((GameState.session.salin.get("names", {}) as Dictionary).get(c["from"], said()["somebody"]))
	return str(said()["how"][c["how"]]).format({"who": who})


## For every role of the moment what this copy has it do: [["As the runner", "goes round behind, then strikes"], ..]
static func tells(moment: Dictionary, beats: Array) -> Array[Array]:
	var out: Array[Array] = []
	var t: Dictionary = said()
	for role: String in moment["roles"]:
		var own: Array = (moment["beats"] as Array).filter(func(b: Dictionary) -> bool: return b["who"] == role)
		var part: String = str(t["parts"].get(own[0]["does"], t["part_else"])) if not own.is_empty() else str(t["part_else"])
		if out.any(func(o: Array) -> bool: return o[0] == part):       # both of them struck
			part = str(t["part_else"])
		out.append([part, does(role, beats)])
	return out


static func does(role: String, beats: Array) -> String:
	var t: Dictionary = said()
	var start: int = 99
	for b: Dictionary in beats:
		start = mini(start, int(b["when"]))
	var mine: Array = beats.filter(func(b: Dictionary) -> bool: return b["who"] == role)
	if mine.is_empty():
		return str(t["nothing"])
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["when"]) < int(b["when"]))
	var steps: PackedStringArray = []
	for b: Dictionary in mine:
		steps.append(str(t["acts"][b["does"]]).format({"side": t["sides"].get(b["side"], "")}).strip_edges() + (str(t["mate"]) if b["to"] == "mate" else ""))
	if mine.size() > 1 and mine[0]["does"] == "strike":
		steps[0] += str(t["first"])
	return ("" if int(mine[0]["when"]) == start else str(t["waits"])) + str(t["then"]).join(steps)


# ------------------------------------------------------------------ seen from above

const AT: Dictionary = {"front": Vector2(-1, 0), "behind": Vector2(1, 0), "left": Vector2(0, -1), "right": Vector2(0, 1), "": Vector2(-0.75, 0.45)}

## The one it is about in the middle, looking to the left, where the squad comes from.
static func _sketch(c: Control, moment: Dictionary, beats: Array) -> void:
	var mid: Vector2 = c.size * Vector2(0.56, 0.5)
	var reach: Vector2 = Vector2(27, 17)
	c.draw_rect(Rect2(Vector2.ZERO, c.size), UiKit.CARD)
	c.draw_circle(mid, 7.0, UiKit.RED, true, -1.0, true)
	c.draw_colored_polygon(PackedVector2Array([mid + Vector2(-13, 0), mid + Vector2(-5, -5), mid + Vector2(-5, 5)]), UiKit.RED)
	var order: Array = beats.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["when"]) < int(b["when"]))
	for i: int in (moment["roles"] as Array).size():
		var at: Vector2 = Vector2(8, c.size.y * (0.22 if i == 0 else 0.86))
		for b: Dictionary in order:
			if b["who"] != moment["roles"][i]:
				continue
			if b["does"] == "strike":
				var hit: Vector2 = mid + (at - mid).normalized() * 9.0
				_arrow(c, at, hit, UiKit.GOLD, 2.5)
				continue
			var to: Vector2 = mid + (AT[b["side"]] as Vector2) * reach + (Vector2(0, 11) if b["does"] == "round" and b["side"] == "front" else Vector2.ZERO)
			if b["does"] == "round" and b["side"] == "behind":
				var low: Vector2 = mid + Vector2(0, 21)
				c.draw_polyline(PackedVector2Array([at, low, to]), PALE, 2.0, true)
			else:
				c.draw_line(at, to, PALE, 2.0, true)
			if b["does"] == "round":
				c.draw_circle(to, 4.0, PALE, true, -1.0, true)
			else:
				c.draw_rect(Rect2(to - Vector2(4, 4), Vector2(8, 8)), PALE)
			at = to


static func _arrow(c: Control, a: Vector2, b: Vector2, color: Color, wide: float) -> void:
	var d: Vector2 = (b - a).normalized()
	c.draw_line(a, b - d * 5.0, color, wide, true)
	c.draw_colored_polygon(PackedVector2Array([b, b - d * 8.0 + d.orthogonal() * 5.0, b - d * 8.0 - d.orthogonal() * 5.0]), color)
