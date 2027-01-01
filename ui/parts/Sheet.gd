class_name Sheet extends Control
## Base for every overlay. A wide one is a page of the client: edge to edge, a head line, then content on
## the bare slate. A narrow one is a card in the middle, for one question or one result.

signal closed

var body: VBoxContainer
var title_row: HBoxContainer
var panel: PanelContainer
var closable: bool = true
var backdrop: ColorRect
var page: bool = true
var light: Color = PageGround.HOME         # what the place this page is about is lit by, see lit_by()


## width and height are shares of the screen. From 0.8 of the width on, it is a page.
func setup(title: String, width: float = 1.0, height: float = 1.0, can_close: bool = true, sign: String = "") -> void:
	closable = can_close
	page = width >= 0.8
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	backdrop = ColorRect.new()
	backdrop.color = Color("0b090c") if page else Color(0.03, 0.045, 0.07, 0.74)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	light = PageGround.room(sign)
	panel = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(UiKit.SLATE if page else UiKit.CARD, Color(UiKit.TEXT, 0.4), 0 if page else 2, 18.0, 0 if page else 1)
	s.content_margin_top = 4.0 if page else 12.0
	s.content_margin_bottom = 12.0 if page else 16.0
	panel.add_theme_stylebox_override("panel", s)
	if page:                                       # a screen that has taken the panel's ground away wants to see the place behind it
		panel.draw.connect(func() -> void:
			if panel.get_theme_stylebox("panel") == s:
				PageGround.page(panel, Rect2(Vector2.ZERO, panel.size), light))
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	if not page:
		panel.anchor_left = (1.0 - width) / 2.0
		panel.anchor_right = 1.0 - panel.anchor_left
		panel.anchor_top = (1.0 - height) / 2.0
		panel.anchor_bottom = 1.0 - panel.anchor_top
	add_child(panel)
	body = UiKit.col([], 10)
	panel.add_child(body)
	title_row = UiKit.row([], 12)
	if sign != "":
		title_row.add_child(UiKit.glyph(sign, 22, UiKit.MARK))
	title_row.add_child(UiKit.label(title, 24, UiKit.TEXT, "title"))
	title_row.add_child(UiKit.spacer())
	title_row.custom_minimum_size.y = UiKit.TOUCH if can_close else 38.0
	if can_close:
		title_row.add_child(UiKit.sign_button("close", "Close", close))
	if page:
		body.add_child(UiKit.col([title_row, UiKit.hairline()], 2))
	else:
		body.add_child(title_row)
	Sound.page()
	UiKit.fade_in(backdrop, 0.14)
	UiKit.slide_in(panel, Vector2(0, 22), 0.2)


## The colour of the place this page is about lies over its ground.
func lit_by(color: Color) -> void:
	light = color
	panel.queue_redraw()


## Puts something in the head line, after the title or before the close button.
func head(c: Control, at_end: bool = false) -> void:
	title_row.add_child(c)
	var gap: int = title_row.get_children().find_custom(func(k: Node) -> bool: return k.get_class() == "Control")
	title_row.move_child(c, gap + 1 if at_end else gap)


func close() -> void:
	closed.emit()
	queue_free()
