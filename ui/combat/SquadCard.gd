class_name SquadCard extends Button
## One squad member: face, health, fear, weapon wear. Tap to look at them.

var unit: CombatUnit


func _ready() -> void:
	custom_minimum_size = Vector2(84, 74)
	focus_mode = Control.FOCUS_NONE
	var p: Portrait = Portrait.of(unit.hero, 1, true)
	p.position = Vector2(4, 18)
	p.zoom = 1
	add_child(p)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var h: HeroData = unit.hero
	var gone: bool = unit.dead
	var name_color: Color = UiKit.FAINT if gone else UiKit.GOLD if unit.leader else UiKit.TEXT
	draw_string(UiKit.font("strong"), Vector2(6, 15), unit.label, HORIZONTAL_ALIGNMENT_LEFT, 74, 14, name_color)
	if gone or unit.gone:
		draw_string(UiKit.font("label"), Vector2(32, 40), "gone" if gone else "out", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.RED if gone else UiKit.GREEN)
		return
	draw_string(UiKit.font("mono"), Vector2(32, 36), str(ceili(unit.hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.TEXT)
	if unit.panic > 0.0:
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), UiKit.VIOLET, false, 2.0)
	var y: float = 46.0
	for row: Array in [[unit.ratio(), UiKit.RED if unit.ratio() < 0.25 else UiKit.GREEN, 5.0], [unit.fear / 100.0, UiKit.VIOLET, 3.0], [h.equipped_weapon_durability / 100.0, UiKit.RED if h.equipped_weapon_durability < 25.0 else UiKit.FAINT, 3.0]]:
		draw_rect(Rect2(6, y, size.x - 12, row[2]), UiKit.SLATE)
		draw_rect(Rect2(6, y, (size.x - 12) * clampf(row[0], 0.0, 1.0), row[2]), row[1])
		y += float(row[2]) + 4.0
