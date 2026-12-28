class_name SidePanel extends Control
## A panel on the left with the place it belongs to still in view on the right. For rooms you walk
## into from the map; Sheet is for the ones that need the whole screen.

signal closed

var body: VBoxContainer
var foot: VBoxContainer
var title_row: HBoxContainer
var panel: PanelContainer
var _scroll: ScrollContainer


## width is a share of the screen.
func setup(title: String, icon_id: String = "", width: float = 0.44) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	panel = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(UiKit.CARD, UiKit.LINE, 0, 14.0)
	s.set_border_width_all(0)
	s.border_width_right = 1
	panel.add_theme_stylebox_override("panel", s)
	panel.anchor_right = width
	panel.anchor_bottom = 1.0
	add_child(panel)
	title_row = UiKit.row([], 10)
	if icon_id != "":
		title_row.add_child(UiKit.icon(icon_id, 24))
	title_row.add_child(UiKit.fit(title, 22, UiKit.TEXT, "title"))
	title_row.add_child(UiKit.button("Close", "", close))
	body = UiKit.col([], 9)
	foot = UiKit.col([], 8)
	var pad: MarginContainer = MarginContainer.new()       # keeps the scroll bar off the cards
	pad.add_theme_constant_override("margin_right", 6)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(body)
	_scroll = UiKit.scroll(pad)
	panel.add_child(UiKit.col([title_row, _scroll, foot], 9))


func close() -> void:
	closed.emit()
	queue_free()
