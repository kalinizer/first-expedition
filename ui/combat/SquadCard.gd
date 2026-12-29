class_name SquadCard extends Button
## One squad member: a face, one large number, and three lines under it: health, breath, fear. Five pips
## for what is left of the weapon. Tap to look at them. When they refuse, the reason stands on the card
## as well as over their head. Whoever dies stays here to the end of the fight, in pencil on paper.

const WIDE: float = 86.0
const TALL: float = 104.0
const HEAD: float = 65.0               # the part with the face

const FACE: Vector2 = Vector2(84, 98)  # the whole picture; what is under HEAD lies behind the words
const NEAR_DEATH: float = 0.15
const BREAKING: float = 90.0           # stress, the same line Psyche.mood draws
const PENCIL: Color = Color("6b5a4c")

var unit: CombatUnit
var wide: float = WIDE
var fellow: bool = false               # another of the squad is close to death
var fell: Dictionary = {}              # once they are dead: {at: seconds into the fight, killer}
var _t: float = 0.0
var _rise: float = 0.0                 # 0 to 1: how far the card of somebody close to death stands out of the row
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
	# From the hair to the collar with nothing cut off; the shoulders run out behind the name
	var window: Control = Control.new()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.position = Vector2(2, 2)
	window.size = Vector2(wide - 4, TALL - 4)
	add_child(window)
	_portrait = Portrait.of(unit.hero, 3, true)
	_portrait.custom_minimum_size = FACE
	_portrait.covered = FACE.y - HEAD
	_portrait.cut_out = true
	_portrait.on_paper = unit.dead
	_portrait.position = _face_at()
	window.add_child(_portrait)
	_front = _layer(_draw_front)
	_trail = unit.ratio()


## A little to the left, so that the number has the other side.
func _face_at() -> Vector2:
	return Vector2((wide - 4.0 - FACE.x) / 2.0 - 5.0, 0.0)


func _layer(on_draw: Callable) -> Control:
	var c: Control = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(on_draw)
	add_child(c)
	return c


func _process(delta: float) -> void:
	_t += delta
	if unit.hp < _last_hp - 0.5:
		_shake = 0.22
	_last_hp = unit.hp
	_shake = maxf(0.0, _shake - delta)
	_trail = maxf(unit.ratio(), move_toward(_trail, unit.ratio(), delta * 0.5))
	var look: Array = [ceili(unit.hp), snappedf(_trail, 0.01), snappedf(unit.fear, 1.0), snappedf(unit.wind, 2.0), unit.winded, can_act(), word(unit), unit.dead, unit.gone, unit.scavenged, pips(unit.hero.equipped_weapon_durability), _shake > 0.1, fell.size()]
	if unit.dead and not _portrait.on_paper:
		_portrait.on_paper = true
		_portrait._build()                 # the page is empty for a moment, then the drawing comes
	_move(delta)
	_portrait.set_expression(face_now(unit, fellow))
	if look != _now:
		_now = look
		_portrait.modulate = Color.WHITE if unit.dead else Color(0.42, 0.42, 0.42) if unit.gone else Color(1.35, 0.8, 0.76) if _shake > 0.1 else Color.WHITE
		_back.queue_redraw()
		_front.queue_redraw()


## Only the picture moves, never the layout. Somebody out of breath heaves, somebody breaking trembles, and whoever is
## close to death stands a little out of the row.
func _move(delta: float) -> void:
	var near: float = float(near_death(unit))
	_rise = move_toward(_rise, near, delta * 3.0) if UiKit.motion else near
	var at: Vector2 = _face_at()
	if unit.winded and unit.active():
		at.y += 3.0 + (1.6 * sin(_t * 6.5) if UiKit.motion else 0.0)
	elif UiKit.motion and unit.active() and (unit.panic > 0.0 or unit.hero.stress >= BREAKING):
		at.x += sin(_t * 41.0) * 0.7
	_portrait.position = at
	offset_transform_enabled = _rise > 0.0
	offset_transform_position = Vector2(0, -7.0 * smoothstep(0.0, 1.0, _rise))


## What the fight is doing to them, on their face. fellow_dying: one of the others is, and they see it.
static func face_now(u: CombatUnit, fellow_dying: bool = false) -> String:
	if u.dead:
		return "neutral"
	if u.panic > 0.0 or u.fear >= 70.0 or u.hero.stress >= BREAKING:
		return "afraid"
	if u.ratio() < 0.35:
		return "hurt"
	if u.winded or u.hero.fatigue > 75.0:
		return "exhausted"
	if fellow_dying:
		return "sad"
	return "angry" if float(u.sway.get("power", 0.0)) > 0.0 else "determined"


static func near_death(u: CombatUnit) -> bool:
	return u.active() and u.ratio() < NEAR_DEATH


## The one thing to know about them now, or "". Close to death comes first.
static func word(u: CombatUnit) -> String:
	if not u.active():
		return ""
	if near_death(u):
		return "Near death"
	if u.tag != "":
		return tag_word(u.tag)
	return "About to break" if u.hero.stress >= BREAKING else ""


static func word_color(u: CombatUnit) -> Color:
	return UiKit.RED if near_death(u) else tag_color(u.tag) if u.tag != "" else UiKit.VIOLET


func can_act() -> bool:
	return GameState.session != null and GameState.session.raid != null and GameState.session.raid.act_ready(unit)


static func pips(durability: float) -> int:
	return clampi(ceili(durability / 20.0), 0, 5)


func _draw_back() -> void:
	var s: Vector2 = size
	if unit.dead:
		_back.draw_rect(Rect2(Vector2.ZERO, s), UiKit.PAPER)
		return
	var deep: Color = HeroPlate.DEEP[clampi(unit.hero.star_rank, 0, 7)]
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
	if unit.dead:
		_draw_paper()
		return
	var none: Color = Color(UiKit.SLATE, 0.0)
	var dark: Color = Color(UiKit.SLATE, 0.92)
	if not unit.gone:
		_draw_fear()
	c.draw_polygon(PackedVector2Array([Vector2(0, HEAD - 9), Vector2(s.x, HEAD - 9), Vector2(s.x, HEAD), Vector2(0, HEAD)]), PackedColorArray([none, none, dark, dark]))
	c.draw_rect(Rect2(0, HEAD, s.x, s.y - HEAD), dark)
	Frame.edge(c, Rect2(Vector2.ZERO, s), UiKit.GOLD if unit.leader else Frame.metal(h.star_rank), 5.0)
	c.draw_string(UiKit.font("title"), Vector2(6, 76), unit.label, HORIZONTAL_ALIGNMENT_LEFT, s.x - 10, 16, UiKit.TEXT)
	if unit.leader:
		c.draw_texture_rect(UiKit.glyph_texture("crown"), Rect2(s.x - 19, 5, 14, 14), false, UiKit.GOLD)
	if unit.gone:
		c.draw_string(UiKit.font("title"), Vector2(6, 95), "Out", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.GREEN)
		return
	if can_act():                          # what a flare would set off
		c.draw_colored_polygon(PackedVector2Array([Vector2(11, 5), Vector2(17, 11), Vector2(11, 17), Vector2(5, 11)]), UiKit.SLATE)
		c.draw_colored_polygon(PackedVector2Array([Vector2(11, 7), Vector2(15, 11), Vector2(11, 15), Vector2(7, 11)]), UiKit.GOLD)
	var low: bool = unit.ratio() < 0.25
	c.draw_string_outline(UiKit.font("mono"), Vector2(0, 24 if not unit.leader else 37), str(ceili(unit.hp)), HORIZONTAL_ALIGNMENT_RIGHT, s.x - 6, 22, 5, UiKit.SLATE)
	c.draw_string(UiKit.font("mono"), Vector2(0, 24 if not unit.leader else 37), str(ceili(unit.hp)), HORIZONTAL_ALIGNMENT_RIGHT, s.x - 6, 22, UiKit.RED if low else UiKit.TEXT)
	_bar(81, 7, _trail, Color("ff9a80"))
	c.draw_rect(Rect2(6, 81, (s.x - 12) * clampf(unit.ratio(), 0.0, 1.0), 7), UiKit.RED if low else UiKit.TEXT)
	_bar(90, 3, unit.wind / 100.0, UiKit.RED if unit.winded else UiKit.BLUE)
	# Left the weapon, right the fear
	if h.weapon_broken():
		c.draw_string(UiKit.font("label"), Vector2(6, 102), "picked up" if unit.scavenged != "" else "bare hands", HORIZONTAL_ALIGNMENT_LEFT, s.x * 0.55, 11, UiKit.GOLD if unit.scavenged != "" else UiKit.RED)
	else:
		var n: int = pips(h.equipped_weapon_durability)
		for i: int in 5:
			c.draw_rect(Rect2(6 + i * 7, 96, 5, 4), (UiKit.RED if n <= 1 else UiKit.GOLD if n == 2 else UiKit.SOFT) if i < n else Color(1, 1, 1, 0.12))
	var from: float = s.x * 0.55
	c.draw_rect(Rect2(from, 96, s.x - 6 - from, 4), Color(1, 1, 1, 0.10))
	c.draw_rect(Rect2(from, 96, (s.x - 6 - from) * clampf(unit.fear / 100.0, 0.0, 1.0), 4), UiKit.VIOLET)
	if word(unit) != "":
		var tone: Color = word_color(unit)
		c.draw_rect(Rect2(1, 1, s.x - 2, s.y - 2), tone, false, 2.0)
		c.draw_rect(Rect2(0, -18, s.x, 18), tone)
		c.draw_string(UiKit.font("title"), Vector2(2, -4), word(unit), HORIZONTAL_ALIGNMENT_CENTER, s.x - 4, 14, UiKit.SLATE)


## Hatching that comes in from both sides as the fear grows, and leaves the face free.
func _draw_fear() -> void:
	var grip: float = clampf((unit.fear - 35.0) / 55.0, 0.0, 1.0)
	if grip <= 0.0:
		return
	var ink: Color = Color(UiKit.VIOLET, 0.30 + 0.45 * grip)
	for i: int in 12:
		var y: float = 3.0 + i * 5.0
		var reach: float = (5.0 + 17.0 * grip) * (0.65 + 0.35 * absf(sin(i * 2.4 + unit.uid)))
		_front.draw_line(Vector2(2, y), Vector2(2 + reach, y + reach * 0.45), ink, 1.3, true)
		_front.draw_line(Vector2(size.x - 2, y), Vector2(size.x - 2 - reach, y + reach * 0.45), ink, 1.3, true)


## Pencil on paper: who it was, what did it and when. Nothing on it counts any more.
func _draw_paper() -> void:
	var s: Vector2 = size
	var none: Color = Color(UiKit.PAPER, 0.0)
	_front.draw_polygon(PackedVector2Array([Vector2(0, HEAD - 12), Vector2(s.x, HEAD - 12), Vector2(s.x, HEAD), Vector2(0, HEAD)]), PackedColorArray([none, none, UiKit.PAPER, UiKit.PAPER]))
	_front.draw_rect(Rect2(0, HEAD, s.x, s.y - HEAD), UiKit.PAPER)
	_front.draw_rect(Rect2(2.5, 2.5, s.x - 5, s.y - 5), Color(PENCIL, 0.7), false, 1.0)
	_front.draw_string(UiKit.font("title"), Vector2(7, 77), unit.label, HORIZONTAL_ALIGNMENT_LEFT, s.x - 12, 16, UiKit.SEPIA)
	if fell.is_empty():
		return
	_front.draw_string(UiKit.font("label"), Vector2(7, 89), str(fell["killer"]), HORIZONTAL_ALIGNMENT_LEFT, s.x - 12, 12, PENCIL)
	_front.draw_string(UiKit.font("label"), Vector2(7, 100), "after %d:%02d" % [int(fell["at"]) / 60, int(fell["at"]) % 60], HORIZONTAL_ALIGNMENT_LEFT, s.x - 12, 11, PENCIL)


static func tag_color(tag: String) -> Color:
	return UiKit.VIOLET if tag == Psyche.PANICKED else UiKit.RED if tag == Psyche.DISTRUSTS else UiKit.GOLD


## The tag without its brackets, short enough for a card.
static func tag_word(tag: String) -> String:
	return {Psyche.DISTRUSTS: "Distrusts you", Psyche.PROTECTING: "Protecting"}.get(tag, tag.trim_prefix("[").trim_suffix("]"))
