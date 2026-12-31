class_name ExpeditionPage extends RefCounted
## How the page before the door is laid out: the place as one picture at the left with its name on it, what matters most about it
## underneath, and five people in leaning panels up to the edge of the screen. ExpeditionOverlay says what there is to say; this only
## decides what is seen first. So a new line there needs nothing here: its colour says how urgent it is.

const PICTURES: String = "res://ui/look/floors/%s.webp"
const OPEN: int = 3                        # lines about the floor that are open at once
const TOP: float = 62.0                    # the head line and what lies between it and the page
const SIDE: float = 18.0

var page: Sheet
var land: String = ""
var light: Color = PageGround.HOME
var picture: Texture2D
var _block: Control                        # what stands on the picture: it ends where this ends
var _doors: Control


static func on(o: Sheet) -> ExpeditionPage:
	if not o.has_meta("look"):
		var p: ExpeditionPage = ExpeditionPage.new()
		p.page = o
		o.set_meta("look", p)
		p._clear_the_head()
		o.panel.draw.connect(p._draw_place)
	return o.get_meta("look")


## The place itself is the title of this page. The way out moves to the corner, over the last panel.
func _clear_the_head() -> void:
	var line: Control = page.title_row.get_parent()
	(line.get_child(1) as Control).visible = false
	for i: int in 2:
		(page.title_row.get_child(i) as Control).visible = false
	var out: Button = page.title_row.get_child(-1)
	page.title_row.remove_child(out)
	page.add_child(out)
	out.anchor_left = 1.0
	out.anchor_right = 1.0
	out.offset_left = -UiKit.TOUCH - 2.0
	out.offset_right = -2.0
	out.offset_top = 2.0
	out.offset_bottom = 2.0 + UiKit.TOUCH
	var tab: Control = Control.new()             # a corner of ink, or the cross is lost on somebody's hair
	tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.show_behind_parent = true
	tab.draw.connect(func() -> void: tab.draw_colored_polygon(PackedVector2Array([Vector2(7, -2), Vector2(50, -2), Vector2(50, 42), Vector2(1, 42)]), Color(UiKit.SLATE, 0.72)))
	out.add_child(tab)


# ------------------------------------------------------------------ the place

## column is what ExpeditionOverlay made: everything there is to say in a list, then what the floor pays.
func about(column: Control, floor_num: int) -> Control:
	land = PageGround.land(floor_num)
	light = PageGround.light_of(floor_num)
	picture = load(PICTURES % land) if land != "" and ResourceLoader.exists(PICTURES % land) else null
	page.lit_by(light)
	var list: Node = column.get_child(0).get_child(0)
	var title: Control = list.get_child(0)
	list.remove_child(title)
	var tall: float = page.get_viewport_rect().size.y
	_block = UiKit.pad(title, 0, clampf((tall - 394.0) * 0.6, 2.0, 190.0), 14, 6)
	for l: Node in title.get_children():
		if l is Label and (l as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			(l as Label).add_theme_constant_override("line_spacing", -13)      # these letters have a lot of air above them
	_block.item_rect_changed.connect(page.panel.queue_redraw)
	var notes: Array[Control] = []
	var acts: Array[Control] = []
	for c: Control in list.get_children():
		list.remove_child(c)
		if _is_act(c):
			acts.append(c)
		else:
			_calm(c)
			notes.append(c)
	var first: Array[int] = []
	for i: int in notes.size():
		first.append(i)
	first.sort_custom(func(a: int, b: int) -> bool:
		var x: int = _weight(notes[a])
		var y: int = _weight(notes[b])
		return x < y if x != y else a < b)
	var open: VBoxContainer = UiKit.col([], 7)
	open.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rest: VBoxContainer = UiKit.col([], 12)
	rest.visible = false
	var order: Array[Control] = []
	for i: int in first:
		order.append(notes[i])
		rest.add_child(notes[i])
	var under: VBoxContainer = UiKit.col([], 7)
	for a: Control in acts:
		if a is Button and (a as Button).text in ["Side doors", "Back to the Tower"]:
			_to_the_head(a)
		else:
			under.add_child(a)
	var more: Button = _more(rest)
	under.add_child(open)
	var room: ScrollContainer = UiKit.scroll(under)
	room.resized.connect(_fold.bind(room, open, rest, more, order), CONNECT_DEFERRED)
	_count(rest, more)
	var pays: Array[Node] = column.get_children().slice(1)
	var out: VBoxContainer = UiKit.col([_block, room, more, rest], 3)
	for p: Node in pays:
		column.remove_child(p)
		out.add_child(p)
		if p is HFlowContainer:
			(p as HFlowContainer).add_theme_constant_override("h_separation", 9)
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.queue_free()
	return out


## Something to press, or a row of such things.
static func _is_act(c: Control) -> bool:
	return c is Button or c is HBoxContainer and c.get_child_count() > 0 and c.get_children().all(func(n: Node) -> bool: return n is Button)


## Its sign carries the colour. The words are all of one ink and of a size to be read, or five colours of small print shout at once.
func _calm(c: Control) -> void:
	for n: Node in ([c] as Array[Node]) + c.find_children("*", "Label", true, false):
		var l: Label = n as Label
		if l == null or l.get_parent() is Button:
			continue
		if l.get_theme_font_size("font_size") < 15:
			l.add_theme_font_size_override("font_size", 15)
		l.add_theme_constant_override("line_spacing", -2)
		l.add_theme_color_override("font_color", UiKit.TEXT if _weight(c) < 5 else UiKit.SOFT)


## Danger first, then what somebody has sworn or asked, then a weak spot, then what helps, then what is only good to know.
static func _weight(c: Control) -> int:
	var signs: Array[Node] = c.find_children("*", "TextureRect", true, false)
	if signs.is_empty():
		return 9
	var ink: Color = (signs[0] as TextureRect).self_modulate
	for pair: Array in [[UiKit.RED, 0], [UiKit.EMBER, 1], [UiKit.GOLD, 2], [UiKit.GREEN, 3], [UiKit.VIOLET, 4], [UiKit.MARK, 1], [UiKit.PAPER, 6]]:
		if ink.is_equal_approx(pair[0]):
			return pair[1]
	return 7


## The side doors belong beside the number of the floor.
func _to_the_head(b: Control) -> void:
	if _doors != null and is_instance_valid(_doors):
		_doors.queue_free()
	_doors = b
	page.title_row.add_theme_constant_override("separation", 8)
	page.head(b)


## Opens as many lines as there is room for, the most important first. One that is too long for what is left lets a shorter one past.
func _fold(room: ScrollContainer, open: Container, rest: Container, more: Button, order: Array[Control]) -> void:
	if not is_instance_valid(room) or not is_instance_valid(open) or room.size.y < 8.0 or rest.visible:
		return
	var left: float = room.size.y
	for c: Node in open.get_parent().get_children():
		if c != open:
			left -= (c as Control).get_combined_minimum_size().y + 7.0
	var seen: Array[Control] = []
	for c: Control in order:
		var tall: float = _tall(c, room.size.x)
		if seen.is_empty() or seen.size() < OPEN and tall <= left:
			seen.append(c)
			left -= tall + 7.0
	for c: Control in order:
		var to: Container = open if seen.has(c) else rest
		if c.get_parent() != to:
			c.get_parent().remove_child(c)
			to.add_child(c)
	for i: int in order.size():                         # both lists keep the order of what matters
		order[i].get_parent().move_child(order[i], -1)
	_count(rest, more)


## How tall a line of the list will be once it has this width. It cannot be asked: it may not have been laid out yet.
static func _tall(c: Control, wide: float) -> float:
	var all: float = 0.0
	for n: Node in ([c] as Array[Node]) + c.find_children("*", "Control", true, false):
		if n is Label and not n.get_parent() is Button:
			var l: Label = n as Label
			var f: Font = l.get_theme_font("font")
			var size: int = UiKit.pt(int(l.get_meta("pt", l.get_theme_font_size("font_size"))))
			var one: float = f.get_height(size)
			all += ceilf(f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, wide - (0.0 if l == c else 26.0), size).y / one) * (one - 2.0) + 3.0
		elif n is Button:
			all += UiKit.TOUCH + 4.0
	return all


static func _count(rest: Container, more: Button) -> void:
	var n: int = rest.get_child_count()
	more.visible = n > 0
	(more.get_child(0).get_child(0) as Label).text = "%d more thing%s you know" % [n, "" if n == 1 else "s"]


func _more(rest: VBoxContainer) -> Button:
	var words: HBoxContainer = UiKit.row([UiKit.fit("", 15, UiKit.MARK, "strong"), UiKit.glyph("next", 14, UiKit.MARK)], 6)
	var b: Button = UiKit.line_button(words, false, _open_rest.bind(rest), UiKit.TOUCH)
	words.offset_left = 0
	b.name = "MoreAboutIt"
	return b


func _open_rest(rest: VBoxContainer) -> void:
	var s: Sheet = Sheet.new()
	page.add_child(s)
	s.setup("What you know about this floor", 0.7, 0.9, true, "eye")
	rest.get_parent().remove_child(rest)
	rest.visible = true
	s.body.add_child(UiKit.scroll(UiKit.pad(rest, 0, 0, 8, 0)))
	for b: Node in rest.find_children("*", "Button", true, false):
		(b as Button).pressed.connect(s.close)          # what it changes is on the page behind
	s.closed.connect(func() -> void: page.call("_refresh"))


func _draw_place() -> void:
	if _block == null or not is_instance_valid(_block) or not _block.is_inside_tree():
		return
	var c: Control = page.panel
	var foot: Vector2 = _block.get_global_rect().end - c.global_position
	var lean: float = foot.y * PageGround.LEAN
	var shape: PackedVector2Array = [Vector2.ZERO, Vector2(foot.x + lean, 0), foot, Vector2(0, foot.y)]
	if picture != null:                              # as large as it has to be to fill the panel, cut at the sides rather than at the foot
		var has: Vector2 = picture.get_size()
		var k: float = maxf(shape[1].x / has.x, foot.y / has.y)
		var off: Vector2 = (has * k - Vector2(shape[1].x, foot.y)) * Vector2(0.5, 0.5)
		var uv: PackedVector2Array = []
		for p: Vector2 in shape:
			uv.append((p + off) / (has * k))
		c.draw_polygon(shape, PackedColorArray([Color.WHITE]), uv, picture)
	else:
		_draw_wash(c, shape, foot.y, lean)
	# Dark where words stand: a little at the top, more over the name
	var ink: Color = UiKit.SLATE.lerp(light, 0.05)
	var none: Color = Color(ink, 0.0)
	var top: float = minf(70.0, foot.y * 0.45)
	c.draw_polygon(_band(foot, lean, 0.0, top), PackedColorArray([Color(ink, 0.55), Color(ink, 0.55), none, none]))
	var words: float = maxf(foot.y - (_block.get_child(0) as Control).size.y - 8.0, 2.0)
	var most: Color = Color(ink, 0.66)              # a real picture can be as bright as snow just there
	c.draw_polygon(_band(foot, lean, maxf(words - 46.0, 0.0), words), PackedColorArray([none, none, most, most]))
	c.draw_polygon(_band(foot, lean, words, foot.y), PackedColorArray([most, most, Color(ink, 0.97), Color(ink, 0.97)]))
	c.draw_line(shape[1], shape[2], Color(UiKit.TEXT, 0.8), 1.5, true)
	c.draw_line(shape[2], shape[3], Color(light, 0.55), 1.0)


static func _band(foot: Vector2, lean: float, a: float, b: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, a), Vector2(foot.x + lean * (1.0 - a / foot.y), a), Vector2(foot.x + lean * (1.0 - b / foot.y), b), Vector2(0, b)])


## Until there is a picture of the place: its light, and three ridges of ink one before the other.
func _draw_wash(c: Control, shape: PackedVector2Array, tall: float, lean: float) -> void:
	var far: Color = UiKit.SLATE.lerp(light, 0.62)
	var near: Color = UiKit.SLATE.lerp(light, 0.22)
	c.draw_polygon(shape, PackedColorArray([near, far, UiKit.SLATE.lerp(light, 0.42), near]))
	var wide: float = shape[2].x
	for ridge: int in 3:
		var base: float = tall * (0.40 + 0.17 * ridge)
		var line: PackedVector2Array = [Vector2(0, tall)]
		for i: int in 9:
			var h: float = base + sin(i * (1.7 + ridge) + ridge * 2.1 + land.length()) * tall * 0.07 - (tall * 0.12 if (i + ridge * 2) % 4 == 1 else 0.0)
			line.append(Vector2((wide + lean * (1.0 - h / tall)) * i / 8.0, h))
		line.append(Vector2(wide, tall))
		c.draw_colored_polygon(line, UiKit.SLATE.lerp(light, 0.26 - 0.09 * ridge))


# ------------------------------------------------------------------ the people

## column is five places, who stays, and the door. The five go up to the edge of the screen and past the head line.
func people(column: Control) -> Control:
	var five: Control = column.get_child(0)
	column.remove_child(five)
	var frame: MarginContainer = UiKit.pad(five, 0, 0, 0, 0)
	frame.add_theme_constant_override("margin_top", int(-TOP))
	frame.add_theme_constant_override("margin_right", int(-SIDE))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(frame)
	column.move_child(frame, 0)
	return column


## Somebody who is going: the panel, and the mark of the leader in its upper corner. A line of gold under whoever leads.
static func stand(panel: Button, crown: Button, leads: bool) -> Control:
	var c: Control = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(panel)
	var sign: Control = crown.get_child(0)
	sign.self_modulate = UiKit.SLATE if leads else Color(UiKit.TEXT, 0.75)
	var tab: Control = Control.new()
	tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.show_behind_parent = true
	tab.draw.connect(func() -> void:
		var s: Vector2 = tab.size
		var over: float = 30.0 * PageGround.LEAN
		var mid: Vector2 = s / 2.0
		tab.draw_colored_polygon(PackedVector2Array([mid + Vector2(-17 + over, -15), mid + Vector2(17 + over, -15), mid + Vector2(17, 15), mid + Vector2(-17, 15)]), UiKit.GOLD if leads else Color(UiKit.SLATE, 0.62)))
	crown.add_child(tab)
	c.add_child(crown)
	var place: Callable = func() -> void:
		crown.size = Vector2(UiKit.TOUCH, UiKit.TOUCH)
		crown.position = Vector2(PageGround.lean_of(c.size) + 2.0, 4.0)
	c.resized.connect(place)
	if leads:
		var line: Control = Control.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.draw.connect(func() -> void: line.draw_rect(Rect2(0, line.size.y - 4.0, line.size.x - PageGround.lean_of(line.size), 4.0), UiKit.GOLD))
		c.add_child(line)
	return c


static func empty_place() -> Control:
	var p: Control = Control.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func() -> void:
		var r: Rect2 = Rect2(Vector2.ONE, p.size - Vector2.ONE * 2.0)
		var s: float = PageGround.lean_of(p.size)
		var shape: PackedVector2Array = PageGround.panel(r, s)
		p.draw_colored_polygon(shape, Color(UiKit.CARD, 0.8))
		for i: int in 4:
			p.draw_dashed_line(shape[i], shape[(i + 1) % 4], Color(UiKit.SOFT, 0.45), 1.0, 5.0)
		p.draw_texture_rect(UiKit.glyph_texture("plus"), Rect2(p.size / 2.0 - Vector2(14, 14), Vector2(28, 28)), false, Color(UiKit.SOFT, 0.6)))
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return p
