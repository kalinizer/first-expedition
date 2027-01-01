class_name SquadCard extends Button
## One of the squad as a strip cut out of a manhwa page: the face close up, the name, and along the foot what is left of them.
## Quiet as long as nothing is wrong. The number comes with the first wound, violet rises with fear, crossed swords show once a
## weapon is nearly gone, and whoever is close to death steps out of the row with a red edge. A tap looks at them and shows it all
## for a moment. Whoever dies stays here to the end of the fight, in pencil on paper.

const WIDE: float = 78.0
const NARROW: float = 70.0
const TALL: float = 66.0
const LEAN: float = 9.3                # how far the top stands to the right of the foot, eight degrees
const GUTTER: float = 1.5              # black round every strip, so that five of them are one page
const FOOT: float = 44.0               # below this the picture gives way to words

const EYES_AT: float = 21.0            # how far down the eyes are
const CLOSE: float = 0.215             # interface units to one pixel of the picture
const PAPER_CLOSE: float = 0.15        # a drawing keeps the whole head
const NEAR_DEATH: float = 0.15
const LOW: float = 0.25
const BREAKING: float = 90.0           # stress, the same line Psyche.mood draws
const WORN_OUT: int = 2                # pips at which a weapon is worth a word
const PENCIL: Color = Color("6b5a4c")
const LOOKS_FOR: int = 3000            # milliseconds a tap keeps everything on show

static var _looked: int = -1           # whoever was tapped last, and until when that counts
static var _look_until: int = 0

var unit: CombatUnit
var wide: float = WIDE
var fellow: bool = false               # another of the squad is close to death
var fell: Dictionary = {}              # once they are dead: {at: seconds into the fight, killer}
var _t: float = 0.0
var _next: float = 0.0                 # when to look at them again
var _rise: float = 0.0                 # 0 to 1: how far the strip of somebody close to death stands out of the row
var _trail: float = 1.0
var _shake: float = 0.0
var _last_hp: float = -1.0
var _now: Array = []                   # what is drawn, so that a quiet strip is not drawn again
var _picture: Texture2D
var _asked: String = "-"               # the face that was asked for last
var _nudge: Vector2 = Vector2.ZERO     # heaving, trembling
var _back: Control
var _face: Control
var _front: Control


func _ready() -> void:
	wide = clampf(wide, NARROW, WIDE)
	custom_minimum_size = Vector2(wide, TALL)
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	accessibility_name = unit.label
	pressed.connect(func() -> void:
		_looked = unit.uid
		_look_until = Time.get_ticks_msec() + LOOKS_FOR)
	_back = _layer(_draw_back)
	_face = _layer(_draw_face)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_show.gdshader")
	_face.material = m
	_front = _layer(_draw_front)
	_trail = unit.ratio()
	_ask()


func _layer(on_draw: Callable) -> Control:
	var c: Control = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(on_draw)
	add_child(c)
	return c


## Whoever was tapped a moment ago: their name stands over their head, and their strip shows everything.
static func looked_at(uid: int) -> bool:
	return uid == _looked and Time.get_ticks_msec() < _look_until


## The studio paints them for how they feel now. What hangs here stays until the new picture is ready.
func _ask() -> void:
	var face: String = "paper" if unit.dead else face_now(unit, fellow)
	if face == _asked:
		return
	_asked = face
	var studio: PortraitStudio = PortraitStudio.get_one()
	if studio == null:
		return
	studio.ask(unit.hero.visual, unit.hero.star_rank, "neutral" if unit.dead else face, unit.dead, Portrait.worn_by(unit.hero), func(picture: ImageTexture) -> void:
		if face != _asked:
			return                             # they changed their mind while it was being painted
		_picture = picture
		(_face.material as ShaderMaterial).set_shader_parameter("cut", 0.0 if unit.dead else 1.0)
		_face.queue_redraw())


func _process(delta: float) -> void:
	_t += delta
	if unit.hp < _last_hp - 0.5:
		_shake = 0.22
		_next = 0.0
	_last_hp = unit.hp
	_shake = maxf(0.0, _shake - delta)
	_trail = maxf(unit.ratio(), move_toward(_trail, unit.ratio(), delta * 0.5))
	_move(delta)
	if _t < _next:
		return
	_next = _t + 0.08
	_ask()
	var look: Array = [ceili(unit.hp), snappedf(_trail, 0.01), snappedf(unit.fear, 2.0), snappedf(unit.wind, 2.0), unit.winded, can_act(), word(unit), unit.dead, unit.gone, unit.scavenged,
		pips(unit.hero.equipped_weapon_durability), _shake > 0.0, fell.size(), looked_at(unit.uid), size, ArenaView.numbers]
	if look != _now:
		_now = look
		_face.self_modulate = Color.WHITE if unit.dead else Color(0.42, 0.42, 0.42) if unit.gone else Color(1.35, 0.8, 0.76) if _shake > 0.0 else Color.WHITE
		for c: Control in [_back, _face, _front]:
			c.queue_redraw()


## Only the picture moves, never the layout. Somebody out of breath heaves, somebody breaking trembles, and whoever is
## close to death stands a little out of the row.
func _move(delta: float) -> void:
	var near: float = float(near_death(unit))
	_rise = move_toward(_rise, near, delta * 3.0) if UiKit.motion else near
	var at: Vector2 = Vector2.ZERO
	if unit.winded and unit.active():
		at.y = 2.0 + (1.2 * sin(_t * 6.5) if UiKit.motion else 0.0)
	elif UiKit.motion and unit.active() and (unit.panic > 0.0 or unit.hero.stress >= BREAKING):
		at.x = sin(_t * 41.0) * 0.6
	if at != _nudge:
		_nudge = at
		_face.queue_redraw()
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
	return GameState.fight() != null and GameState.fight().act_ready(unit)


static func pips(durability: float) -> int:
	return clampi(ceili(durability / 20.0), 0, 5)


# ------------------------------------------------------------------ drawing

## A piece of the strip between two heights and two distances from its left side, slanted like the strip itself.
func _piece(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	var a: float = LEAN * (1.0 - y0 / TALL)
	var b: float = LEAN * (1.0 - y1 / TALL)
	return PackedVector2Array([Vector2(x0 + a, y0), Vector2(x1 + a, y0), Vector2(x1 + b, y1), Vector2(x0 + b, y1)])


func _draw_back() -> void:
	_back.draw_colored_polygon(_piece(-GUTTER, -GUTTER, size.x + GUTTER, TALL + GUTTER), Color("060506"))
	if unit.dead:
		_back.draw_colored_polygon(_piece(0, 0, size.x, TALL), UiKit.PAPER)
		return
	var deep: Color = HeroPlate.DEEP[clampi(unit.hero.star_rank, 0, 7)]
	var high: Color = deep.lightened(0.10)
	var low: Color = deep.darkened(0.45)
	_back.draw_polygon(_piece(0, 0, size.x, FOOT), PackedColorArray([high, high, low, low]))


## The picture, cut along the strip. Everybody looks to one side, so the middle of the head is not between the eyes; and it
## stands a little to the left, so that the number has the other side.
func _draw_face() -> void:
	if _picture == null:
		return
	var k: float = PAPER_CLOSE if unit.dead else CLOSE
	var turned: float = -Portrait.BEHIND if Dna.pick(Dna.of(unit.hero.visual), "side") == "right" else Portrait.BEHIND
	var middle: Vector2 = Vector2(size.x * (0.5 if unit.dead else 0.42) + LEAN * 0.6, EYES_AT + (4.0 if unit.dead else 0.0)) + _nudge
	var corner: Vector2 = middle - (PortraitStudio.EYES + Vector2(turned * 0.8, 0)) * k
	var on: PackedVector2Array = _piece(0, 0, size.x, TALL)
	var uv: PackedVector2Array = []
	for p: Vector2 in on:
		uv.append((p - corner) / (Vector2(PortraitStudio.SIZE) * k))
	_face.draw_colored_polygon(on, Color.WHITE, uv, _picture)


func _text(font: String, at: Vector2, words: String, size_px: int, color: Color, room: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, edge: int = 0) -> void:
	var px: int = FightLettering.fitting(UiKit.font(font), words, size_px, room)
	if edge > 0:
		_front.draw_string_outline(UiKit.font(font), at, words, align, room, px, edge, UiKit.SLATE)
	_front.draw_string(UiKit.font(font), at, words, align, room, px, color)


func _draw_front() -> void:
	var c: Control = _front
	var w: float = size.x
	if unit.dead:
		_draw_paper()
		return
	var ink: Color = Color("0b090c")
	var none: Color = Color(ink, 0.0)
	var says: String = word(unit)
	var tone: Color = word_color(unit) if says != "" else UiKit.TEXT
	if not unit.gone:
		_draw_fear()
	c.draw_polygon(_piece(0, FOOT - 12, w, FOOT), PackedColorArray([none, none, ink, ink]))
	c.draw_colored_polygon(_piece(0, FOOT, w, TALL), ink)
	if unit.leader:
		c.draw_colored_polygon(_piece(0, 0, w, 3.0), UiKit.GOLD)
	if unit.gone:
		_text("title", Vector2(6, 61), "Out", 17, UiKit.GREEN, w - 10)
		return
	var all: bool = looked_at(unit.uid)
	var low: bool = unit.ratio() < LOW
	# What is wrong with them takes the place of the name: their face says who it is
	if says != "":
		c.draw_colored_polygon(_piece(0, FOOT - 1.0, w, 57.0), tone)
	_text("strong" if says != "" else "title", Vector2(5, 55), says if says != "" else unit.label, 14 if says != "" else 15, ink if says != "" else UiKit.TEXT, w - 8)
	if ArenaView.numbers and (all or unit.ratio() < 0.995):
		_text("mono", Vector2(6, FOOT - 3.0), str(ceili(unit.hp)), 20, UiKit.RED if low else UiKit.TEXT, w - 7, HORIZONTAL_ALIGNMENT_RIGHT, 6)
	var room: float = w - 8.0
	var step: float = (room + 2.0) / FightLettering.PIECES
	var left: int = FightLettering.pieces(unit.ratio(), FightLettering.PIECES)
	var lost: int = FightLettering.pieces(_trail, FightLettering.PIECES)      # what has just gone stays pale for a moment
	for i: int in FightLettering.PIECES if ArenaView.numbers else 0:
		c.draw_colored_polygon(_piece(4 + i * step, 58.5, 4 + (i + 1) * step - 2.0, 63), (UiKit.RED if low else UiKit.TEXT) if i < left else Color("ff9a80") if i < lost else Color("3a3033"))
	c.draw_colored_polygon(_piece(4, 64.3, 4 + maxf(1.0, room * clampf(unit.wind / 100.0, 0.0, 1.0)), 65.6), UiKit.RED if unit.winded else UiKit.BLUE)
	if can_act():                          # what a flare would set off
		var at: Vector2 = Vector2(LEAN + 9.0, 11.0)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6.5), at + Vector2(6.5, 0), at + Vector2(0, 6.5), at + Vector2(-6.5, 0)]), ink)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4.2), at + Vector2(4.2, 0), at + Vector2(0, 4.2), at + Vector2(-4.2, 0)]), UiKit.GOLD)
	_draw_weapon(all)
	if near_death(unit):
		var edge: PackedVector2Array = _piece(0.5, 0.5, w - 0.5, TALL - 0.5)
		edge.append(edge[0])
		c.draw_polyline(edge, UiKit.RED, 2.5, true)


## Nothing about a sound weapon. A nearly broken one, bare hands and something off the ground each have a sign in the corner.
func _draw_weapon(all: bool) -> void:
	var n: int = pips(unit.hero.equipped_weapon_durability)
	var bare: bool = unit.hero.weapon_broken()
	if n > WORN_OUT and not bare and unit.scavenged == "" and not all:
		return
	var c: Color = UiKit.GOLD if unit.scavenged != "" else UiKit.RED if n <= 1 or bare else UiKit.GOLD if n <= WORN_OUT else UiKit.TEXT
	var box: Rect2 = Rect2(size.x + LEAN - 21.0, 5.0, 15.0, 15.0)
	_front.draw_circle(box.get_center(), 9.5, Color("0b090c", 0.8))
	_front.draw_texture_rect(UiKit.glyph_texture("hand" if unit.scavenged != "" or bare else "duel"), box, false, c)
	if not bare and unit.scavenged == "":
		for i: int in 5:
			_front.draw_rect(Rect2(box.position.x - 1.0 + i * 3.6, 22.0, 2.6, 2.5), c if i < n else Color("0b090c", 0.8))


## Violet that rises from the foot. It never reaches the eyes before they are close to running.
func _draw_fear() -> void:
	var grip: float = clampf((unit.fear - 15.0) / 80.0, 0.0, 1.0)
	if grip <= 0.0:
		return
	var top: float = lerpf(FOOT - 6.0, 2.0, grip)
	var none: Color = Color(UiKit.VIOLET, 0.0)
	var full: Color = Color(UiKit.VIOLET.darkened(0.25), 0.45 + 0.35 * grip)
	_front.draw_polygon(_piece(0, top, size.x, FOOT), PackedColorArray([none, none, full, full]))


## Pencil on paper: who it was, what did it and when. Nothing on it counts any more.
func _draw_paper() -> void:
	var w: float = size.x
	var none: Color = Color(UiKit.PAPER, 0.0)
	_front.draw_polygon(_piece(0, FOOT - 14, w, FOOT - 2), PackedColorArray([none, none, UiKit.PAPER, UiKit.PAPER]))
	_front.draw_colored_polygon(_piece(0, FOOT - 2, w, TALL), UiKit.PAPER)
	var edge: PackedVector2Array = _piece(2.5, 2.5, w - 2.5, TALL - 2.5)
	edge.append(edge[0])
	_front.draw_polyline(edge, Color(PENCIL, 0.6), 1.0, true)
	_text("title", Vector2(6, 52), unit.label, 15, UiKit.SEPIA, w - 10)
	if not fell.is_empty():
		_text("label", Vector2(5, 62), "%s, %d:%02d" % [fell["killer"], int(fell["at"]) / 60, int(fell["at"]) % 60], 12, PENCIL, w - 9)


static func tag_color(tag: String) -> Color:
	return UiKit.VIOLET if tag == Psyche.PANICKED else UiKit.RED if tag == Psyche.DISTRUSTS else UiKit.GOLD


## The tag without its brackets, short enough for a strip.
static func tag_word(tag: String) -> String:
	return {Psyche.DISTRUSTS: "Distrusts you", Psyche.PROTECTING: "Protecting"}.get(tag, tag.trim_prefix("[").trim_suffix("]"))
