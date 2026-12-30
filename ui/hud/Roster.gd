class_name Roster extends PanelContainer
## The living, down the right side of the base: a face on a blot of ink, what strength they have left, and how afraid they are.
## Whoever is worst off stands first, so trouble is never below the fold. Touch somebody to look at them.

signal picked(hero_id: String)
signal graves_asked()
signal all_asked()

const WIDE: float = 74.0
const ROW: float = 57.0
const FACE: float = 36.0

var _head: Label
var _list: VBoxContainer
var _shown: Array = []               # what the rows were last made of
var _rows: Dictionary = {}           # hero_id -> [what it was made of, the row]: a row costs a tablet 20 ms, so only what changed is made again
var _graves: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_head = UiKit.label("", 13, UiKit.MARK, "mono")
	_list = UiKit.col([], 0)
	var all: Button = UiKit.button("", "", func() -> void: all_asked.emit())
	for state: String in ["normal", "hover", "pressed"]:
		all.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title: Label = UiKit.label("The living", 13, UiKit.TEXT, "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var words: VBoxContainer = UiKit.col([title, _head], -3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.add_child(words)
	add_child(UiKit.col([all, UiKit.scroll(_list)], 0))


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
	var blot: TextureRect = TextureRect.new()
	blot.texture = preload("res://assets/ink/blot.png")
	blot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blot.flip_h = hash(id) % 2 == 0                # not everybody has the same one
	blot.flip_v = hash(id) % 3 == 0
	blot.self_modulate = Color(UiKit.SLATE, 0.94)
	blot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blot.offset_left = 6
	blot.offset_right = -6
	blot.offset_top = -7
	blot.offset_bottom = -4
	b.add_child(blot)
	var face: Portrait = Portrait.of(h, 1, true)
	face.cut_out = true
	face.custom_minimum_size = Vector2(FACE + 8.0, FACE)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var words: VBoxContainer = UiKit.col([face], 1)
	if not WoundTag.hurt(h):
		var left: float = 1.0 - h.fatigue / 100.0
		words.add_child(_bar(left, UiKit.RED if left < 0.25 else UiKit.TEXT, 3.0))
	words.add_child(_bar(dread(h) / 100.0, UiKit.VIOLET, 2.0))
	var name_of: Label = UiKit.fit(h.given_name() if not WoundTag.hurt(h) else WoundTag.left(h), 13, UiKit.TEXT if not WoundTag.hurt(h) else UiKit.RED, "strong")
	name_of.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.9))          # bright ground can lie behind it
	name_of.add_theme_constant_override("outline_size", 5)
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(name_of)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(words)
	UiKit.grow_to(b, words, ROW)
	return b


static func _bar(share: float, c: Color, tall: float) -> Control:
	var bar: Control = Control.new()
	bar.custom_minimum_size = Vector2(38, tall)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(1, 1, 1, 0.16))
		bar.draw_rect(Rect2(0, 0, bar.size.x * clampf(share, 0.0, 1.0), tall), c))
	return bar
