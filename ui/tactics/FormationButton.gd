class_name FormationButton extends Button
## Five dots in the shape they will stand in. The enemy is to the right.

const DOTS: Dictionary = {
	"loose": [Vector2(8, 0), Vector2(3, -8), Vector2(3, 8), Vector2(-8, -5), Vector2(-8, 6)],
	"line": [Vector2(5, 0), Vector2(5, -8), Vector2(5, 8), Vector2(-5, -5), Vector2(-5, 5)],
	"wedge": [Vector2(10, 0), Vector2(3, -6), Vector2(3, 6), Vector2(-5, -11), Vector2(-5, 11)],
	"column": [Vector2(14, -2), Vector2(7, 2), Vector2(0, -2), Vector2(-7, 2), Vector2(-14, -2)],
}

var shape: String
var on: bool


static func make(id: String, chosen: bool, on_press: Callable) -> FormationButton:
	var b: FormationButton = FormationButton.new()
	b.shape = id
	b.on = chosen
	b.custom_minimum_size = Vector2(UiKit.TOUCH, UiKit.TOUCH)
	b.focus_mode = Control.FOCUS_NONE
	if chosen:
		b.add_theme_stylebox_override("normal", UiKit.box(UiKit.CARD.lerp(UiKit.CYAN, 0.18), UiKit.CYAN))
	b.pressed.connect(func() -> void: Sound.play("tap"))
	b.pressed.connect(on_press)
	return b


func _draw() -> void:
	for d: Vector2 in DOTS[shape]:
		draw_circle(size / 2.0 + d, 3.4, UiKit.CYAN if on else UiKit.SOFT)
