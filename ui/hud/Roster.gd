class_name Roster extends PanelContainer
## The living, down the right side of the base: a face on a blot of ink, what strength they have left, and how afraid they are.
## Whoever is worst off stands first, so trouble is never below the fold. Touch somebody to look at them.

signal picked(hero_id: String)
signal graves_asked()
signal all_asked()

const WIDE: float = 88.0
const ROW: float = 70.0
const FACE: float = 46.0

var _head: Label
var _list: VBoxContainer
var _shown: Array = []               # what the rows were last made of


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_head = UiKit.label("", 15, UiKit.MARK, "mono")
	_list = UiKit.col([], 0)
	var all: Button = UiKit.button("", "", func() -> void: all_asked.emit())
	for state: String in ["normal", "hover", "pressed"]:
		var f: StyleBoxTexture = StyleBoxTexture.new()
		f.texture = preload("res://assets/ink/blot.png")
		f.region_rect = Rect2(40, 60, 176, 130)
		f.modulate_color = Color(UiKit.SLATE if state == "normal" else UiKit.RAISED, 0.85)
		f.set_expand_margin_all(4.0)
		all.add_theme_stylebox_override(state, f)
	var words: HBoxContainer = UiKit.row([UiKit.label("The living", 15, UiKit.TEXT, "title"), _head], 4)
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
	UiKit.clear(_list)
	for h: HeroData in people:
		_list.add_child(_row(h))
	if dead > 0:
		var graves: Button = UiKit.tab("%d in the ground" % dead, false, func() -> void: graves_asked.emit())
		graves.add_theme_font_size_override("font_size", 13)
		for state: String in ["normal", "hover", "pressed"]:          # as wide as the column, and no wider
			graves.add_theme_stylebox_override(state, UiKit.box(Color(UiKit.SLATE, 0.85), UiKit.LINE, 0, 2.0, 0))
		_list.add_child(graves)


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
	blot.offset_top = -8
	blot.offset_bottom = 12
	b.add_child(blot)
	var face: Portrait = Portrait.of(h, 1, true)
	face.cut_out = true
	face.custom_minimum_size = Vector2(FACE + 8.0, FACE)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var words: VBoxContainer = UiKit.col([face], 2)
	if not WoundTag.hurt(h):
		var left: float = 1.0 - h.fatigue / 100.0
		words.add_child(_bar(left, UiKit.RED if left < 0.25 else UiKit.TEXT, 3.0))
	words.add_child(_bar(dread(h) / 100.0, UiKit.VIOLET, 2.0))
	var name_of: Label = UiKit.fit(h.given_name() if not WoundTag.hurt(h) else "%s, %s" % [h.given_name(), WoundTag.left(h)], 13, UiKit.TEXT if not WoundTag.hurt(h) else UiKit.RED, "strong")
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
	bar.custom_minimum_size = Vector2(50, tall)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(1, 1, 1, 0.16))
		bar.draw_rect(Rect2(0, 0, bar.size.x * clampf(share, 0.0, 1.0), tall), c))
	return bar
