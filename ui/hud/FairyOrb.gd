class_name FairyOrb extends Button
## The guide fairy: a small light that pulses when she has something to say.

var _pulse: float = 0.0
var _tone: Color = UiKit.MARK


func _ready() -> void:
	custom_minimum_size = Vector2(52, 52)
	size = Vector2(52, 52)
	focus_mode = Control.FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())


func alert(tone: String) -> void:
	_pulse = 1.0
	_tone = {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}.get(tone, UiKit.MARK)


func _process(delta: float) -> void:
	_pulse = maxf(0.0, _pulse - delta * 0.35)
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = Vector2(26, 26)
	var t: float = Time.get_ticks_msec() / 1000.0 if UiKit.motion else 0.0        # with less movement her wings rest
	var col: Color = UiKit.MARK.lerp(_tone, _pulse)
	draw_circle(c, 25, Color(UiKit.SLATE, 0.85))
	draw_arc(c, 24.5, 0, TAU, 48, Color(col, 0.6), 1.0, true)
	draw_arc(c, 19.0 + sin(t * 2.0) * 1.0 + _pulse * 3.0, t * 0.7, t * 0.7 + 4.2, 32, Color(col, 0.85), 1.6, true)
	for side: float in [-1.0, 1.0]:
		var flap: float = sin(t * 9.0) * 1.6
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(side * 12, -9 + flap), c + Vector2(side * 13, -2 + flap)]), Color(col, 0.55))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 1), c + Vector2(side * 9, 7 - flap * 0.5), c + Vector2(side * 5, 9)]), Color(col, 0.4))
	draw_rect(Rect2(c - Vector2(3, 4), Vector2(6, 8)), col.lightened(0.55))
