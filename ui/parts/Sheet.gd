class_name Sheet extends Control
## Base for every overlay: a dimmed backdrop, a slate card, a title, and a close button.

signal closed

var body: VBoxContainer
var title_row: HBoxContainer
var panel: PanelContainer
var closable: bool = true
var backdrop: ColorRect


## width and height are shares of the screen.
func setup(title: String, width: float = 0.9, height: float = 0.92, can_close: bool = true) -> void:
	closable = can_close
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	backdrop = ColorRect.new()
	backdrop.color = Color(0.03, 0.045, 0.07, 0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.CARD, UiKit.LINE, 4, 14.0))
	panel.anchor_left = (1.0 - width) / 2.0
	panel.anchor_right = 1.0 - panel.anchor_left
	panel.anchor_top = (1.0 - height) / 2.0
	panel.anchor_bottom = 1.0 - panel.anchor_top
	add_child(panel)
	body = VBoxContainer.new()
	panel.add_child(body)
	title_row = UiKit.row([UiKit.label(title, 22, UiKit.TEXT, "title"), UiKit.spacer()], 14)
	title_row.custom_minimum_size.y = UiKit.TOUCH if can_close else 34.0
	body.add_child(title_row)
	if can_close:
		title_row.add_child(UiKit.button("Close", "", close))


func close() -> void:
	closed.emit()
	queue_free()
