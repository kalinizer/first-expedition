class_name Roster extends PanelContainer
## The living, down the right side of the base. A face, what strength they have left, and how afraid they are.
## Whoever is worst off stands first, so trouble is never below the fold. Touch somebody to look at them.

signal picked(hero_id: String)
signal graves_asked()

const WIDE: float = 146.0
const ROW: float = 50.0

var _head: Label
var _list: VBoxContainer
var _graves: Button
var _shown: Array = []               # what the rows were last made of


func _ready() -> void:
	var s: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.94), UiKit.LINE, 0, 0.0, 0)
	s.border_width_left = 1
	add_theme_stylebox_override("panel", s)
	_head = UiKit.label("", 15, UiKit.FAINT, "mono")
	_list = UiKit.col([], 0)
	_graves = UiKit.tab("", false, func() -> void: graves_asked.emit())
	_graves.add_theme_font_size_override("font_size", 15)
	add_child(UiKit.col([UiKit.pad(UiKit.row([UiKit.label("The living", 17, UiKit.TEXT, "title"), UiKit.spacer(), _head], 6), 10, 3, 10, 0),
		UiKit.scroll(_list), _graves], 0))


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
	_head.text = "%d/%d" % [s.heroes.size(), s.citadel.housing_cap()]
	_head.add_theme_color_override("font_color", UiKit.RED if s.overcrowded() else UiKit.GOLD if s.beds_left() == 0 else UiKit.FAINT)
	var dead: int = s.memorial.fallen.size()
	_graves.visible = dead > 0
	_graves.text = "%d in the ground" % dead
	var people: Array[HeroData] = order(s.heroes)
	var now: Array = people.map(func(h: HeroData) -> Array:
		return [h.hero_id, h.star_rank, roundi(h.fatigue / 4.0), roundi(dread(h) / 4.0), Portrait.expression_of(h), WoundTag.left(h) if WoundTag.hurt(h) else ""])
	if now == _shown:
		return
	_shown = now
	UiKit.clear(_list)
	for h: HeroData in people:
		_list.add_child(_row(h))


func _row(h: HeroData) -> Button:
	var id: String = h.hero_id
	var name_of: Label = UiKit.fit(h.given_name(), 15, UiKit.TEXT, "strong")
	var words: VBoxContainer = UiKit.col([name_of], 2)
	if WoundTag.hurt(h):
		words.add_child(UiKit.fit("Hurt, " + WoundTag.left(h), 13, UiKit.RED))
	else:
		var left: float = 1.0 - h.fatigue / 100.0
		words.add_child(_bar(left, UiKit.RED if left < 0.25 else UiKit.TEXT, 5.0))
	words.add_child(_bar(dread(h) / 100.0, UiKit.VIOLET, 3.0))
	var b: Button = UiKit.line_button(Control.new(), false, func() -> void: picked.emit(id), ROW)
	b.accessibility_name = "%s, strength %d, fear %d" % [h.given_name(), roundi(100.0 - h.fatigue), roundi(dread(h))]
	var line: Button = UiKit.face_line(b, HeroPlate.face(h, Vector2(46, 49)), words)
	(line.get_child(-1) as Control).offset_left = 0
	return line


static func _bar(share: float, c: Color, tall: float) -> Control:
	var bar: Control = Control.new()
	bar.custom_minimum_size = Vector2(20, tall)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(1, 1, 1, 0.10))
		bar.draw_rect(Rect2(0, 0, bar.size.x * clampf(share, 0.0, 1.0), tall), c))
	return bar
