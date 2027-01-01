class_name SidePanel extends Control
## A panel on the left with the place it belongs to still in view on the right. For rooms you walk
## into from the map; Sheet is for the ones that need the whole screen.

signal closed

var body: VBoxContainer
var foot: VBoxContainer
var title_row: HBoxContainer
var heading: Label                     # the question this panel answers
var panel: PanelContainer
var _scroll: ScrollContainer


## width is a share of the screen.
func setup(title: String, sign: String = "", width: float = 0.44) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	panel = PanelContainer.new()
	var s: StyleBoxEmpty = UiKit.bare(16.0)
	s.content_margin_top = 4
	s.content_margin_right = 10
	s.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", s)
	panel.draw.connect(func() -> void: PageGround.side(panel, Rect2(Vector2.ZERO, panel.size), PageGround.room(sign)))
	panel.anchor_right = width
	panel.anchor_bottom = 1.0
	add_child(panel)
	title_row = UiKit.row([], 11)
	title_row.custom_minimum_size.y = UiKit.TOUCH
	if sign != "":
		title_row.add_child(UiKit.glyph(sign, 22, UiKit.MARK))
	heading = UiKit.named(title, 24, UiKit.TEXT, 17)
	title_row.add_child(heading)
	title_row.add_child(UiKit.sign_button("close", "Close", close))
	body = UiKit.col([], 9)
	foot = UiKit.col([], 8)
	_scroll = UiKit.scroll(UiKit.pad(body, 0, 0, 8, 0))       # the scroll bar gets its own lane
	panel.add_child(UiKit.col([UiKit.col([title_row, UiKit.hairline()], 2), _scroll, UiKit.pad(foot, 0, 0, 6, 0)], 9))
	Sound.page()
	UiKit.slide_in(panel, Vector2(-46, 0), 0.2)


func close() -> void:
	closed.emit()
	queue_free()
