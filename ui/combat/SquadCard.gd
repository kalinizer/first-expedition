class_name SquadCard extends Button
## One squad member: face, health, stamina, fear, and five pips for what is left of the weapon.
## Tap to look at them. When they refuse, the reason stands on the card as well as over their head.

const WIDE: float = 86.0
const TALL: float = 80.0

var unit: CombatUnit
var _trail: float = 1.0
var _shake: float = 0.0
var _portrait: Portrait
var _last_hp: float = -1.0


func _ready() -> void:
	custom_minimum_size = Vector2(WIDE, TALL)
	focus_mode = Control.FOCUS_NONE
	_portrait = Portrait.of(unit.hero, 1, true)
	_portrait.position = Vector2(3, 18)
	_portrait.zoom = 1
	add_child(_portrait)
	_trail = unit.ratio()


func _process(delta: float) -> void:
	if unit.hp < _last_hp - 0.5:
		_shake = 0.22
	_last_hp = unit.hp
	_shake = maxf(0.0, _shake - delta)
	_trail = maxf(unit.ratio(), move_toward(_trail, unit.ratio(), delta * 0.5))
	if _portrait != null:
		_portrait.modulate = Color(0.45, 0.48, 0.55) if unit.dead else Color(1.6, 1.0, 1.0) if _shake > 0.1 else Color.WHITE
	queue_redraw()


static func pips(durability: float) -> int:
	return clampi(ceili(durability / 20.0), 0, 5)


func _bar(y: float, h: float, share: float, c: Color) -> void:
	draw_rect(Rect2(6, y, size.x - 12, h), Color(0.02, 0.03, 0.05))
	draw_rect(Rect2(6, y, (size.x - 12) * clampf(share, 0.0, 1.0), h), c)


func _draw() -> void:
	var h: HeroData = unit.hero
	var gone: bool = unit.dead
	draw_string(UiKit.font("strong"), Vector2(6, 15), unit.label, HORIZONTAL_ALIGNMENT_LEFT, size.x - (22 if unit.leader else 10), 14, UiKit.FAINT if gone else UiKit.GOLD if unit.leader else UiKit.TEXT)
	if unit.leader:
		draw_texture_rect(UiKit.icon_texture("crown"), Rect2(size.x - 17, 4, 12, 12), false, UiKit.GOLD if not gone else UiKit.FAINT)
	if gone or unit.gone:
		draw_string(UiKit.font("label"), Vector2(34, 42), "gone" if gone else "out", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.RED if gone else UiKit.GREEN)
		return
	var low: bool = unit.ratio() < 0.25
	draw_string(UiKit.font("mono"), Vector2(34, 32), str(ceili(unit.hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.RED if low else UiKit.TEXT)
	# The weapon: five pips, or a word when there is nothing left to count
	if h.weapon_broken():
		draw_string(UiKit.font("label"), Vector2(34, 46), "picked up" if unit.scavenged != "" else "bare hands", HORIZONTAL_ALIGNMENT_LEFT, size.x - 36, 12, UiKit.GOLD if unit.scavenged != "" else UiKit.RED)
	else:
		var n: int = pips(h.equipped_weapon_durability)
		for i: int in 5:
			draw_rect(Rect2(34 + i * 9, 39, 7, 5), (UiKit.RED if n <= 1 else UiKit.GOLD if n == 2 else UiKit.SOFT) if i < n else Color("0a0d12"))
	_bar(53, 7, _trail, Color("ffd0d8"))
	draw_rect(Rect2(6, 53, (size.x - 12) * clampf(unit.ratio(), 0.0, 1.0), 7), UiKit.RED if low else UiKit.GOLD if unit.ratio() < 0.5 else UiKit.GREEN)
	_bar(63, 3, 1.0 - h.fatigue / 100.0, UiKit.CYAN)
	_bar(69, 5, unit.fear / 100.0, UiKit.VIOLET)
	if unit.tag != "":
		var c: Color = tag_color(unit.tag)
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), c, false, 2.0)
		draw_rect(Rect2(0, -17, size.x, 17), c)
		draw_string(UiKit.font("strong"), Vector2(2, -4), tag_word(unit.tag), HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 13, UiKit.SLATE)


static func tag_color(tag: String) -> Color:
	return UiKit.VIOLET if tag == Psyche.PANICKED else UiKit.RED if tag == Psyche.DISTRUSTS else UiKit.GOLD


## The tag without its brackets, short enough for a card.
static func tag_word(tag: String) -> String:
	return {Psyche.DISTRUSTS: "Distrusts you", Psyche.PROTECTING: "Protecting"}.get(tag, tag.trim_prefix("[").trim_suffix("]"))
