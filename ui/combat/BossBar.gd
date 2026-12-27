class_name BossBar extends Control
## Health in two halves, one for each phase, with the gate shield as its own bar underneath.

var sim: CombatSimulator


func _ready() -> void:
	custom_minimum_size = Vector2(200, 44)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null or sim.the_boss() == null:
		return
	var b: CombatUnit = sim.the_boss()
	draw_rect(Rect2(-8, -2, size.x + 16, 45), Color(UiKit.SLATE, 0.72))
	draw_string(UiKit.font("title"), Vector2(0, 16), b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.TEXT)
	draw_string(UiKit.font("label"), Vector2(0, 16), "Gate shield" if b.guard > 0.0 else "Shield broken", HORIZONTAL_ALIGNMENT_RIGHT, size.x, 14, UiKit.SOFT if b.guard > 0.0 else UiKit.GREEN)
	draw_rect(Rect2(0, 22, size.x, 10), Color(UiKit.SLATE, 0.9))
	draw_rect(Rect2(0, 22, size.x * clampf(b.ratio(), 0.0, 1.0), 10), UiKit.RED)
	draw_rect(Rect2(size.x * 0.5 - 1, 20, 2, 14), UiKit.SLATE)
	if b.guard > 0.0:
		draw_rect(Rect2(0, 35, size.x, 4), Color(UiKit.SLATE, 0.9))
		draw_rect(Rect2(0, 35, size.x * b.guard / b.guard_max, 4), Color("c89b6a"))
