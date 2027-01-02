class_name TurnedHero extends Control
## Takes the place of the still picture on a card as soon as a finger turns the person: the same one, alive, and looking at whoever turns them.
## Costs a small room of its own, so it is made on the first touch and not before.

const FAR: float = 9.0                     # pixels a finger goes before it is a turn and not a tap
const AWAY: float = 1.9                    # from here on they look where they stand, not back over the shoulder

var room: StarRoom
var close: bool = false                    # head and shoulders, for a low card
var lean: float = 0.0
var mid: float = 0.5                       # where across this control they stand
var _hero: HeroData
var _found: bool = false


static func can(h: HeroData) -> bool:
	return h != null and StarFigure.here() and FigureStage.here() and LiveFigures.kind_of(ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false, h.weapon_broken())).begins_with("star")


static func of(h: HeroData, near: bool) -> TurnedHero:
	var t: TurnedHero = TurnedHero.new()
	t._hero = h
	t.close = near
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _ready() -> void:
	room = StarRoom.new()
	room.bare = true
	room.size = Vector2i(64, 64)
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(_hero.visual, _hero.star_rank, _hero.engraving_awake, _hero.weapon_broken())
	if not close:
		room.held = FigureStage.in_hand(layers)
	room.layers = layers
	room.cut = LiveFigures.cut_of(_hero.visual, _hero.star_rank, Toll.step(_hero))
	room.state = "idle" if close else "ready"
	add_child(room)
	var right: bool = Dna.pick(Dna.of(_hero.visual), "side") == "right"
	room.turn = deg_to_rad((FigureStage.TURNED if right else -FigureStage.TURNED) if close else 32.0 if right else -4.0)
	room.figure.armed = not close and StarLook.SWORDS.has(str(_hero.visual.get("main", "")))
	room.wear(StarLook.aged(StarLook.of(_hero.visual, _hero.star_rank), Toll.step(_hero)))
	var shapes: Dictionary = {}
	for shape: String in str(FigureStage.FEELS.get(Portrait.expression_of(_hero), ["", ""])[0]).split("~", false):
		shapes[shape.trim_suffix("_half")] = 0.5 if shape.ends_with("_half") else 1.0
	room.figure.feel_now(shapes)
	room._view = [Vector3(0.0, 1.58, 0.0), 1.42, 17.0] if close else [Vector3(0.0, 0.93, 0.0), 4.6, 26.0]
	room._now = room._view.duplicate()
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	if room != null and size.x > 4.0 and size.y > 4.0:
		var fine: float = get_viewport().get_screen_transform().get_scale().x if is_inside_tree() else 1.0
		room.size = Vector2i((size * clampf(fine, 1.0, 3.0)).round())
		room.off_side = 0.5 - mid


func _process(_delta: float) -> void:
	if close and room.people.knows("star"):          # tall or short, the eyes are where they were in the still picture
		var at: float = room.people.eyes_of("star").y - 0.045
		room._view[0] = Vector3(0.0, at, 0.0)
		if not _found:
			_found = true
			room._now = room._view.duplicate()
	queue_redraw()


func turn(by: float) -> void:
	room.turn = wrapf(room.turn + by * 0.013, -PI, PI)


## Cut along the lean of the card they are on.
func _draw() -> void:
	if room == null:
		return
	var p: PackedVector2Array = PageGround.panel(Rect2(Vector2.ZERO, size), lean)
	var uv: PackedVector2Array = PackedVector2Array()
	for q: Vector2 in p:
		uv.append(q / size)
	draw_polygon(p, PackedColorArray([Color.WHITE]), uv, room.get_texture())
