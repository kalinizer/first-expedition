class_name HoldButton extends Button
## For what cannot be undone: it has to be held until it is full. Letting go early empties it again.

signal held
signal filled(share: float)            # 0 to 1, for whatever fills with it

const TALL: float = 54.0

var seconds: float = 1.4
var share: float = 0.0
var _down: bool = false


static func make(words: String, on_held: Callable) -> HoldButton:
	var b: HoldButton = HoldButton.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(UiKit.TOUCH, TALL)
	b.held.connect(on_held)
	return b


func _ready() -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var f: Fill = Fill.new()
		f.of = self
		add_theme_stylebox_override(state, f)
	add_theme_font_override("font", UiKit.font("title"))
	add_theme_font_size_override("font_size", UiKit.pt(20))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		add_theme_color_override(c, UiKit.TEXT)
	button_down.connect(func() -> void:
		_down = true
		Sound.play("tap"))
	button_up.connect(func() -> void: _down = false)


func _process(delta: float) -> void:
	var before: float = share
	share = clampf(share + (delta / seconds if _down and not disabled else -delta * 3.0), 0.0, 1.0)
	if share == before:
		return
	queue_redraw()
	filled.emit(share)
	if share >= 1.0:
		set_process(false)             # once
		held.emit()


class Fill extends StyleBox:
	var of: HoldButton

	func _draw(to: RID, r: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(to, r, UiKit.LINE)
		RenderingServer.canvas_item_add_rect(to, r.grow(-1.0), UiKit.RAISED if not of.disabled else UiKit.CARD)
		RenderingServer.canvas_item_add_rect(to, Rect2(r.position, Vector2(r.size.x * of.share, r.size.y)), UiKit.EMBER)
