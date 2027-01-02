class_name Roster extends PanelContainer
## The living, down the right side of the base: a small face in a leaning panel, and what strength they have left under it. Only
## somebody in trouble has a word beside them. Whoever is worst off stands first, so trouble is never below the fold, and no more
## of them stand there than can be seen whole. Touch somebody to look at them.

signal picked(hero_id: String)
signal graves_asked()
signal all_asked()

const WIDE: float = 64.0
const ROW: float = 49.0
const FACE: Vector2 = Vector2(42, 38)
const MOST: int = 5                    # of them at once. The rest are one swipe or the number above away
const DREAD: float = 45.0              # from here on their fear is shown

var _head: Label
var _list: VBoxContainer
var _window: ScrollContainer
var _shown: Array = []               # what the rows were last made of
var _rows: Dictionary = {}           # hero_id -> [what it was made of, the row]: a row costs a tablet 20 ms, so only what changed is made again
var _graves: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_to_group("sided_relay")
	_head = UiKit.label("", 15, UiKit.TEXT, "mono")
	_list = UiKit.col([], 0)
	var all: Button = UiKit.button("", "", func() -> void: all_asked.emit())
	for state: String in ["normal", "hover", "pressed"]:
		all.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title: Label = UiKit.label("The living", 13, UiKit.TEXT, "title")
	title.visible = false                          # for whoever has the screen read to them
	var words: HBoxContainer = UiKit.row([UiKit.glyph("person", 17, UiKit.SOFT), _head], 3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.add_child(words)
	all.add_child(title)
	all.draw.connect(func() -> void: PageGround.strip(all, Rect2(8, 11, all.size.x - 16, 26), 0.72))
	_window = UiKit.scroll(_list)
	_window.size_flags_vertical = Control.SIZE_FILL
	_window.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(UiKit.col([all, _window], 0))
	resized.connect(_whole)


## As tall as a whole number of faces.
func _whole() -> void:
	var rows: int = _list.get_child_count()
	_window.custom_minimum_size.y = ROW * clampi(floori((size.y - UiKit.TOUCH) / ROW), 1, mini(maxi(rows, 1), MOST))


## The worst off first: badly hurt, then the most afraid, then the most tired.
static func order(people: Array[HeroData]) -> Array[HeroData]:
	var out: Array[HeroData] = people.duplicate()
	out.sort_custom(func(a: HeroData, b: HeroData) -> bool:
		var x: float = trouble(a)
		var y: float = trouble(b)
		return x > y if not is_equal_approx(x, y) else a.hero_id < b.hero_id)
	return out


static func trouble(h: HeroData) -> float:
	return h.worst_wound() * 200.0 + dread(h) + h.fatigue * 0.4


## The fear they would walk into the Tower with.
static func dread(h: HeroData) -> float:
	return Psyche.fear(h, 1.0, 0, 0.0)


## The column changed sides: every row is made again, with its face toward the edge.
func resided() -> void:
	_shown = []
	for id: String in _rows.keys():
		_drop(_rows[id][1])
	_rows.clear()
	if GameState.session != null:
		refresh(GameState.session)


func refresh(s: GameSession) -> void:
	var dead: int = s.memorial.fallen.size()
	_head.text = str(s.heroes.size())
	var people: Array[HeroData] = order(s.heroes)
	var now: Array = people.map(func(h: HeroData) -> Array:
		return [h.hero_id, h.star_rank, roundi(h.fatigue / 4.0), roundi(dread(h) / 4.0), Portrait.expression_of(h), WoundTag.left(h) if WoundTag.hurt(h) else ""])
	now.append(dead)
	if now == _shown:
		return
	_shown = now
	var living: Dictionary = {}
	for i: int in people.size():
		var id: String = people[i].hero_id
		living[id] = true
		var had: Array = _rows.get(id, [])
		if had.is_empty() or had[0] != now[i]:
			if not had.is_empty():
				_drop(had[1])
			_rows[id] = [now[i], _row(people[i])]
			_list.add_child(_rows[id][1])
		_list.move_child(_rows[id][1], i)
	for id: String in _rows.keys():
		if not living.has(id):
			_drop(_rows[id][1])
			_rows.erase(id)
	if _graves != null:
		_drop(_graves)
		_graves = null
	if dead > 0:
		_graves = UiKit.tab("%d in the ground" % dead, false, func() -> void: graves_asked.emit())
		_graves.add_theme_font_size_override("font_size", 13)
		for state: String in ["normal", "hover", "pressed"]:          # as wide as the column, and no wider
			_graves.add_theme_stylebox_override(state, UiKit.box(Color(UiKit.SLATE, 0.85), UiKit.LINE, 0, 2.0, 0))
		_graves.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(_graves)
		_list.move_child(_graves, mini(MOST, _list.get_child_count()) - 1)      # in view without a swipe
	_whole()


func _drop(row: Control) -> void:
	_list.remove_child(row)
	row.queue_free()


func _row(h: HeroData) -> Button:
	var id: String = h.hero_id
	var b: Button = UiKit.button("", "", func() -> void: picked.emit(id))
	b.custom_minimum_size = Vector2(0, ROW)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.accessibility_name = "%s, strength %d, fear %d" % [h.given_name(), roundi(100.0 - h.fatigue), roundi(dread(h))]
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var troubled: bool = WoundTag.hurt(h) or dread(h) >= DREAD
	var left: float = 1.0 - h.fatigue / 100.0
	var face: HeroPlate = HeroPlate.face(h, FACE)
	face.position = Vector2(UiKit.across(WIDE - FACE.x - 6.0, FACE.x, WIDE), 3.0)
	face.size = FACE
	b.add_child(face)
	b.draw.connect(func() -> void:
		var lean: float = PageGround.lean_of(FACE)
		b.draw_colored_polygon(PageGround.panel(Rect2(face.position - Vector2(3, 2), FACE + Vector2(6, 9)), lean), Color(UiKit.SLATE, 0.85))
		var foot: Vector2 = face.position + Vector2(0, FACE.y + 2.0)
		b.draw_rect(Rect2(foot, Vector2(FACE.x - lean, 2.0)), Color(1, 1, 1, 0.18))
		b.draw_rect(Rect2(foot, Vector2((FACE.x - lean) * clampf(left, 0.0, 1.0), 2.0)), UiKit.RED if left < 0.25 or WoundTag.hurt(h) else UiKit.TEXT)
		if troubled:                                      # a tick beside whoever needs something: red for a wound, violet for fear
			b.draw_colored_polygon(PageGround.panel(Rect2(face.position.x + (FACE.x + 4.0 if UiKit.left_handed else -10.0), 8, 6, 22), 3.0), UiKit.RED if WoundTag.hurt(h) else UiKit.VIOLET))
	return HeldName.on(b, func() -> Control: return HeldName.close_to(GameState.session, h), h.hero_id)
