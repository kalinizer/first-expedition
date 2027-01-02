class_name GivenHands extends Control
## For three seconds after something was given: the hands that have it now, from close by, and the thing in them. Then the person again.

const STAYS: float = 3.2
const FADES: float = 0.45
const NEAR: float = 0.95                   # metres from the hand
const ACT: String = "do_eat"               # at HELD seconds of it they have both hands before them, one of them open
const HELD: float = 2.0

var room: StarRoom
var _hero: HeroData
var _icon: Texture2D
var _age: float = 0.0
var _at: Vector3 = Vector3.INF             # the hand that holds it


static func of(h: HeroData, icon: String) -> GivenHands:
	var g: GivenHands = GivenHands.new()
	g._hero = h
	g._icon = UiKit.icon_texture(icon)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room = StarRoom.new()
	room.bare = true
	room.size = Vector2i(64, 64)
	room.layers = ModularSpriteAssembler.hero_layers(_hero.visual, _hero.star_rank, _hero.engraving_awake, _hero.weapon_broken())
	room.cut = LiveFigures.cut_of(_hero.visual, _hero.star_rank, Toll.step(_hero))
	room.state = ACT
	room._t = HELD
	room.turn = deg_to_rad(18.0)
	add_child(room)
	room.figure.armed = false
	room.wear(StarLook.aged(StarLook.of(_hero.visual, _hero.star_rank), Toll.step(_hero)))
	modulate.a = 0.0


func _process(delta: float) -> void:
	_age += delta
	modulate.a = smoothstep(0.0, FADES, _age) * smoothstep(STAYS, STAYS - FADES, _age)
	if _age > STAYS:
		queue_free()
		return
	room._t -= delta * 0.85                 # and there they stay for a while: they look at it
	var fine: float = clampf(get_viewport().get_screen_transform().get_scale().x, 1.0, 3.0)
	room.size = Vector2i((size * fine).round()).max(Vector2i(8, 8))
	var b: LiveFigures.Body = room.people._bodies.get("star")
	if b != null:
		var mid: Vector3 = (b.bones.global_transform * b.bones.get_bone_global_pose(b.bones.find_bone("middle_01_r"))).origin
		var first: bool = is_inf(_at.x)
		_at = mid if first else _at.lerp(mid, 1.0 - exp(-delta * 5.0))
		room._view = [_at, NEAR, 24.0]
		if first:
			room._now = room._view.duplicate()
	queue_redraw()


func _draw() -> void:
	var all: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(all, UiKit.CARD)
	if is_inf(_at.x):
		return
	draw_texture_rect(room.get_texture(), all, false)
	var mark: float = minf(size.x, size.y) * 0.30
	var at: Vector2 = room._camera.unproject_position(_at) / Vector2(room.size) * size
	draw_texture_rect(_icon, Rect2(at - Vector2(mark * 0.5, mark * 0.86), Vector2.ONE * mark), false, UiKit.GOLD)
