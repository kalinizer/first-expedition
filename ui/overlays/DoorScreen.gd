class_name DoorScreen extends Control
## What stands on the screen while the Tower is put together, which takes about a second: one of those going, close enough to
## look at, and what they left unfinished at home. A touch does not wait for the end of it.

signal opened

const HOLD: int = 2200                    # milliseconds, long enough to read two lines

var hero: HeroData
var over: String = ""                     # the floor
var where: String = ""
var arc: String = ""                      # what this floor is to them, see Arcs.door
var _since: int = 0
var _ready_behind: bool = false
var _leaving: bool = false
var _opens: float = -1.0                  # how far the door has swung, or -1


static func make(h: HeroData, floor_num: int, floor_name: String) -> DoorScreen:
	var d: DoorScreen = DoorScreen.new()
	d.hero = h
	d.over = "Floor %d" % floor_num if not SideDoors.is_door(floor_num) else "Beside the stairs"
	d.where = floor_name
	return d


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.theme()
	_since = Time.get_ticks_msec()
	var back: ColorRect = ColorRect.new()
	back.color = UiKit.SLATE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	if hero != null:
		var tall: float = get_viewport_rect().size.y * 1.06
		var p: Portrait = Portrait.make(hero.visual, hero.star_rank, hero.engraving_awake, 4, true)
		p.cut_out = true
		p.worn = Portrait.worn_by(hero)
		p.clip_contents = false
		p.custom_minimum_size = Vector2(tall, tall)        # it is painted for the size it has when it arrives
		p.size = p.custom_minimum_size
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.anchor_left = 0.72
		p.anchor_right = 0.72
		p.anchor_top = 1.0
		p.anchor_bottom = 1.0
		p.offset_left = -tall / 2.0
		p.offset_right = tall / 2.0
		p.offset_top = -tall * 0.92
		p.offset_bottom = tall * 0.08
		add_child(p)
		UiKit.slide_in(p, Vector2(18, 0), 0.5)
	var side: ColorRect = ColorRect.new()             # words never lie on a face
	side.color = UiKit.SLATE
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	side.anchor_right = 0.44
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)
	var words: VBoxContainer = UiKit.col([], 2)
	if hero != null:
		words.add_child(UiKit.fit(hero.given_name(), 40, UiKit.TEXT, "title"))
		words.add_child(UiKit.para(arc if arc != "" else "%s %s" % [_been(hero.expeditions - 1), Nature.doing(hero)], 17, UiKit.TEXT if arc != "" else UiKit.SOFT))
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var all: VBoxContainer = UiKit.col([words, UiKit.hairline(), UiKit.col([UiKit.fit(where, 20, UiKit.TEXT, "title"), UiKit.label(over, 15, UiKit.MARK, "strong")], -2)], 8)
	all.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	all.anchor_right = 0.44
	all.offset_left = 40
	all.offset_right = -20
	all.offset_top = 24
	all.offset_bottom = -22
	add_child(all)


## How often they have been up there before this.
static func _been(n: int) -> String:
	return "Has never been up there." if n <= 0 else "Has been up there once." if n == 1 else "Has been up there %d times." % n


## The Tower stands behind it now.
func ready_behind() -> void:
	_ready_behind = true


func _process(_delta: float) -> void:
	if _ready_behind and not _leaving and (not UiKit.motion or Time.get_ticks_msec() - _since > HOLD):
		_go()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed:
		accept_event()
		_since = -HOLD


func _go() -> void:
	_leaving = true
	opened.emit()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not UiKit.motion:
		queue_free()
		return
	_opens = 0.0
	var t: Tween = create_tween().set_parallel()
	for c: Node in get_children():                # the words go, and what they stood on is a door, seen from inside
		t.tween_property(c, "modulate:a", 0.0, 0.16)
	t.tween_method(func(v: float) -> void:
		_opens = v
		queue_redraw(), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.chain().tween_callback(queue_free)


## Two leaves of wood that swing away from whoever goes through: they get narrower, and day falls on their edges.
func _draw() -> void:
	if _opens < 0.0:
		return
	var half: float = size.x / 2.0
	for side: float in [-1.0, 1.0]:
		var wide: float = half * (1.0 - _opens)
		var hinge: float = 0.0 if side < 0.0 else size.x
		var edge: float = hinge - side * wide
		var deep: float = size.y * 0.16 * sin(_opens * PI / 2.0)      # the far edge is further off, so it is less high
		var leaf: PackedVector2Array = [Vector2(hinge, 0), Vector2(edge, deep), Vector2(edge, size.y - deep), Vector2(hinge, size.y)]
		draw_colored_polygon(leaf, UiKit.SLATE)
		for i: int in range(1, 6):
			var x: float = lerpf(hinge, edge, i / 6.0)
			var y: float = deep * i / 6.0
			draw_line(Vector2(x, y), Vector2(x, size.y - y), Color(UiKit.LINE, 0.55), 2.0)
		for at: float in [0.22, 0.78]:            # the iron that holds the planks together
			draw_line(Vector2(hinge, size.y * at), Vector2(edge, lerpf(deep, size.y - deep, at)), Color(UiKit.LINE.lightened(0.08), 0.8), 9.0)
		draw_line(Vector2(edge, deep), Vector2(edge, size.y - deep), Color(UiKit.MARK, 0.85 * (1.0 - _opens)), 3.0)
