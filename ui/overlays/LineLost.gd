class_name LineLost extends Control
## Lies over everything while the server is not there. Nothing under it can be touched, and nothing under it goes on.

const AFTER: float = 0.6                  # a line that is back sooner is not worth a word

signal given_up()

var _card: Control
var _t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dark: ColorRect = ColorRect.new()
	dark.color = Color(0.03, 0.045, 0.07, 0.74)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var words: VBoxContainer = UiKit.col([UiKit.label("The server cannot be reached", 24, UiKit.TEXT, "title"),
		UiKit.para("Trying again. Nothing goes on here until it answers. In the Tower the server waits one minute, then the fight goes on without you.", 15),
		UiKit.button("Leave for the title screen", "", func() -> void: given_up.emit(), "exit")], 12)
	words.custom_minimum_size.x = 380
	var middle: CenterContainer = CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.add_child(UiKit.card(words, UiKit.CARD, UiKit.LINE, 18.0))
	_card = Control.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(dark)
	_card.add_child(middle)
	_card.visible = false
	add_child(_card)


func _process(delta: float) -> void:
	_t += delta
	_card.visible = _t > AFTER
