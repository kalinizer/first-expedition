class_name SquadCard extends Button
## One squad member: a face, one large number, and three lines under it: health, breath, fear. Five pips
## for what is left of the weapon. Tap to look at them. When they refuse, the reason stands on the card
## as well as over their head.

const WIDE: float = 86.0
const TALL: float = 92.0
const HEAD: float = 49.0               # the part with the face

const FACE_AT: Vector2 = Vector2(-17, -8)    # where the big portrait sits so that the face is in the window

var unit: CombatUnit
var wide: float = WIDE
var _trail: float = 1.0
var _shake: float = 0.0
var _portrait: Portrait
var _last_hp: float = -1.0
var _now: Array = []                   # what is drawn, so that a quiet card is not drawn again
var _back: Control
var _front: Control


func _ready() -> void:
	custom_minimum_size = Vector2(wide, TALL)
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	accessibility_name = unit.label
	_back = _layer(_draw_back)
	# Close enough to know the face at arm's length: three times, and the window cuts off what is below the collar
	var window: Control = Control.new()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.position = Vector2(0, 2)
	window.size = Vector2(wide, HEAD - 2)
	add_child(window)
	_portrait = Portrait.of(unit.hero, 3, true)
	_portrait.position = FACE_AT
	window.add_child(_portrait)
	_front = _layer(_draw_front)
	_trail = unit.ratio()


func _layer(on_draw: Callable) -> Control:
	var c: Control = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(on_draw)
	add_child(c)
	return c


func _process(delta: float) -> void:
	if unit.hp < _last_hp - 0.5:
		_shake = 0.22
	_last_hp = unit.hp
	_shake = maxf(0.0, _shake - delta)
	_trail = maxf(unit.ratio(), move_toward(_trail, unit.ratio(), delta * 0.5))
	var look: Array = [ceili(unit.hp), snappedf(_trail, 0.01), snappedf(unit.fear, 1.0), snappedf(unit.wind, 2.0), unit.winded, can_act(), unit.tag, unit.dead, unit.gone, unit.scavenged, pips(unit.hero.equipped_weapon_durability), _shake > 0.1]
	_portrait.set_expression(face_now())
	if look != _now:
		_now = look
		_portrait.modulate = Color(0.32, 0.35, 0.42) if unit.dead or unit.gone else Color(1.7, 0.9, 0.9) if _shake > 0.1 else Color.WHITE
		_back.queue_redraw()
		_front.queue_redraw()


## What the fight is doing to them, on their face.
func face_now() -> String:
	if unit.panic > 0.0 or unit.fear >= 70.0:
		return "afraid"
	if unit.ratio() < 0.35:
		return "hurt"
	if unit.hero.fatigue > 75.0:
		return "exhausted"
	return "angry" if float(unit.sway.get("power", 0.0)) > 0.0 else "determined"


func can_act() -> bool:
	return GameState.session != null and GameState.session.raid != null and GameState.session.raid.act_ready(unit)


static func pips(durability: float) -> int:
	return clampi(ceili(durability / 20.0), 0, 5)


func _draw_back() -> void:
	var s: Vector2 = size
	var deep: Color = HeroPlate.DEEP[clampi(unit.hero.star_rank, 0, 7)]
	if unit.dead:
		deep = Color("241d1f")
	var low: Color = Color(UiKit.SLATE, 0.92)
	var high: Color = Color(deep, 0.92)
	_back.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, HEAD), Vector2(0, HEAD)]), PackedColorArray([high, high.darkened(0.35), low, low]))
	_back.draw_rect(Rect2(0, HEAD, s.x, s.y - HEAD), low)


func _bar(y: float, h: float, share: float, c: Color) -> void:
	_front.draw_rect(Rect2(6, y, size.x - 12, h), Color(1, 1, 1, 0.10))
	_front.draw_rect(Rect2(6, y, (size.x - 12) * clampf(share, 0.0, 1.0), h), c)


func _draw_front() -> void:
	var h: HeroData = unit.hero
	var c: Control = _front
	var s: Vector2 = size
	var none: Color = Color(UiKit.SLATE, 0.0)
	var dark: Color = Color(UiKit.SLATE, 0.9)
	c.draw_polygon(PackedVector2Array([Vector2(0, HEAD - 9), Vector2(s.x, HEAD - 9), Vector2(s.x, HEAD), Vector2(0, HEAD)]), PackedColorArray([none, none, dark, dark]))
	c.draw_rect(Rect2(0, HEAD, s.x, 16), dark)
	Frame.edge(c, Rect2(Vector2.ZERO, s), UiKit.GOLD if unit.leader else Frame.metal(h.star_rank, unit.dead), 5.0)
	var gone: bool = unit.dead
	c.draw_string(UiKit.font("title"), Vector2(6, 62), unit.label, HORIZONTAL_ALIGNMENT_LEFT, s.x - 10, 16, UiKit.FAINT if gone else UiKit.TEXT)
	if unit.leader:
		c.draw_texture_rect(UiKit.glyph_texture("crown"), Rect2(s.x - 19, 5, 14, 14), false, UiKit.GOLD if not gone else UiKit.FAINT)
	if gone or unit.gone:
		c.draw_string(UiKit.font("title"), Vector2(6, 82), "Gone" if gone else "Out", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.FAINT if gone else UiKit.GREEN)
		return
	if can_act():                          # what a flare would set off
		c.draw_colored_polygon(PackedVector2Array([Vector2(11, 5), Vector2(17, 11), Vector2(11, 17), Vector2(5, 11)]), UiKit.SLATE)
		c.draw_colored_polygon(PackedVector2Array([Vector2(11, 7), Vector2(15, 11), Vector2(11, 15), Vector2(7, 11)]), UiKit.GOLD)
	var low: bool = unit.ratio() < 0.25
	c.draw_string(UiKit.font("mono"), Vector2(0, 24 if not unit.leader else 37), str(ceili(unit.hp)), HORIZONTAL_ALIGNMENT_RIGHT, s.x - 6, 22, UiKit.RED if low else UiKit.TEXT)
	_bar(67, 8, _trail, Color("ff9a80"))
	c.draw_rect(Rect2(6, 67, (s.x - 12) * clampf(unit.ratio(), 0.0, 1.0), 8), UiKit.RED if low else UiKit.TEXT)
	_bar(77, 3, unit.wind / 100.0, UiKit.RED if unit.winded else UiKit.BLUE)
	# Left the weapon, right the fear
	if h.weapon_broken():
		c.draw_string(UiKit.font("label"), Vector2(6, 90), "picked up" if unit.scavenged != "" else "bare hands", HORIZONTAL_ALIGNMENT_LEFT, s.x * 0.55, 11, UiKit.GOLD if unit.scavenged != "" else UiKit.RED)
	else:
		var n: int = pips(h.equipped_weapon_durability)
		for i: int in 5:
			c.draw_rect(Rect2(6 + i * 7, 84, 5, 4), (UiKit.RED if n <= 1 else UiKit.GOLD if n == 2 else UiKit.SOFT) if i < n else Color(1, 1, 1, 0.12))
	var from: float = s.x * 0.55
	c.draw_rect(Rect2(from, 84, s.x - 6 - from, 4), Color(1, 1, 1, 0.10))
	c.draw_rect(Rect2(from, 84, (s.x - 6 - from) * clampf(unit.fear / 100.0, 0.0, 1.0), 4), UiKit.VIOLET)
	if unit.tag != "":
		var tone: Color = tag_color(unit.tag)
		c.draw_rect(Rect2(1, 1, s.x - 2, s.y - 2), tone, false, 2.0)
		c.draw_rect(Rect2(0, -18, s.x, 18), tone)
		c.draw_string(UiKit.font("title"), Vector2(2, -4), tag_word(unit.tag), HORIZONTAL_ALIGNMENT_CENTER, s.x - 4, 14, UiKit.SLATE)


static func tag_color(tag: String) -> Color:
	return UiKit.VIOLET if tag == Psyche.PANICKED else UiKit.RED if tag == Psyche.DISTRUSTS else UiKit.GOLD


## The tag without its brackets, short enough for a card.
static func tag_word(tag: String) -> String:
	return {Psyche.DISTRUSTS: "Distrusts you", Psyche.PROTECTING: "Protecting"}.get(tag, tag.trim_prefix("[").trim_suffix("]"))
