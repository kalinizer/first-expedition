class_name Portrait extends Control
## A person in the interface: a picture from PortraitStudio of the same body, face and clothes that they have in a fight, looking as they
## feel now. Only where the models are missing, or a face is a few pixels small, the old sprite sheet is used, and there one sheet
## pixel is a whole number of screen pixels.

## Windows onto the sprite cell, in halves of a sprite pixel's old size.
const BUST: Rect2 = Rect2(100, 88, 56, 52)        # head and shoulders
const WHOLE: Rect2 = Rect2(74, 88, 104, 144)

const EXPRESSIONS: Array[String] = ["neutral", "happy", "angry", "sad", "afraid", "exhausted", "hurt", "determined"]
const EYES_DOWN: float = 0.45                     # how far down the box the eyes are put
const EYES_SMALL: float = 0.56                    # lower in a small one, so that the hair stays in the picture
const TALL: float = 430.0                         # how much of the picture a tall box shows, in picture pixels
const TALL_SMALL: float = 405.0                   # a small one: from the top of the hair to under the chin
const SMALLEST: float = 30.0                      # below this, in screen pixels, the sprite reads better
const CHIN: float = 375.0                         # from the top of the hair to under the chin, in picture pixels
const BEHIND: float = 42.0                        # how far the middle of the head is from the eyes, away from where they look
const CARD_WIDE: float = 380.0                    # and how much of its width fills a card
const HEAD_WIDE: float = 312.0                    # a head with its hair, which fills a leaning panel from side to side
const OVER_EYES: float = 212.0                    # from the eyes up to the top of the hair
const BELOW_EYES: float = 312.0                   # and down to where the painting ends
const BROW: float = 165.0                         # the least that has to be seen over the eyes, when there is little room
const MOUTH: float = 124.0                        # and under them: to just below the lower lip

var visual: Dictionary = {}
var star: int = 1
var awake: bool = false
var broken: bool = false
var state: String = "idle"
var zoom: int = 2
var bust: bool = false          # head and shoulders only
var dim: float = 0.0
var on_paper: bool = false      # brown ink on a page, for somebody who is gone
var forgotten: float = 0.0      # 0 to 1: how much of the drawing has gone with the people who knew them
var expression: String = "neutral"
var _t: float = 0.0
var worn: Dictionary = {}       # what the Tower has done to them, see worn_by()
var _parts: Array[TextureRect] = []
var _layers: Array[String] = []
var _art: Control               # holds the layers, so they can be nudged onto whole screen pixels
var _detailed: bool = false     # painted, not a sprite
var _whole: bool = false        # from head to foot
var cut_out: bool = false       # without the wall behind them
var covered: float = -1.0       # on a card: how much of the bottom lies under words. The whole head is then shown, hair and all
var spot: Vector3 = Vector3.ZERO     # in a leaning panel, see HeroPlate: where the middle of the head is, how far down the eyes, and the scale
var pane: Vector3 = Vector3.ZERO     # and what of the box the panel shows: its left and right side along the top, and how far it leans


static func make(v: Dictionary, star_rank: int, is_awake: bool, scale_by: int = 2, only_bust: bool = false, is_dim: bool = false,
		face: String = "neutral") -> Portrait:
	var p: Portrait = Portrait.new()
	p.visual = v
	p.star = star_rank
	p.awake = is_awake
	p.zoom = scale_by
	p.bust = only_bust
	p.dim = 1.0 if is_dim else 0.0
	p.expression = face if EXPRESSIONS.has(face) else "neutral"
	p.custom_minimum_size = (Vector2(28, 26) if only_bust else Vector2(50, 56)) * scale_by
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.clip_contents = true
	return p


## face: one of EXPRESSIONS. Left empty, their face shows how they are.
static func of(h: HeroData, scale_by: int = 2, only_bust: bool = false, face: String = "") -> Portrait:
	var p: Portrait = make(h.visual, h.star_rank, h.engraving_awake, scale_by, only_bust, false, face if face != "" else expression_of(h))
	p.broken = h.weapon_broken()
	p.worn = worn_by(h)
	return p


## Old wounds that never closed right stay on the face, and a dressed one is under a bandage.
static func worn_by(h: HeroData) -> Dictionary:
	return {"years": h.age(), "toll": Toll.share(h), "scars": h.lasting_marks.size(), "bandage": h.worst_wound() >= Wounds.SERIOUS and h.injury_care.values().has(true)}


## What shows on somebody's face, from what is true of them now. The first thing that applies wins.
static func expression_of(h: HeroData) -> String:
	var mourning: bool = false
	var chosen: bool = false
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var keeper: Node = tree.root.get_node_or_null("GameState") if tree != null else null
	if keeper != null and keeper.get("session") != null:
		var s: GameSession = keeper.get("session")
		mourning = int(s.mourning.get(h.hero_id, 0)) > 0
		chosen = s.raid_squad.has(h.hero_id)
	if h.worst_wound() >= Wounds.SERIOUS:
		return "hurt"
	if Psyche.fear(h, 1.0, 0, 0.0) >= 40.0 or h.stress >= 85.0 or h.sanity < 30.0:
		return "afraid"
	if mourning:
		return "sad"
	if h.loyalty < 25.0:
		return "angry"
	if h.fatigue > 70.0:
		return "exhausted"
	if h.worst_wound() > 0 or h.stress >= 65.0 or h.sanity < 45.0:
		return "sad"
	if h.loyalty >= 75.0 and h.stress < 35.0:
		return "happy"
	if chosen or h.composure >= 70.0:
		return "determined"
	return "neutral"


## Changes the face of a portrait that is already on screen.
func set_expression(face: String) -> void:
	if face == expression or not EXPRESSIONS.has(face):
		return
	expression = face
	if _art != null and _detailed:
		_ask()


func _ready() -> void:
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_build()


func _screen_scale() -> float:
	return get_tree().root.content_scale_factor


func _build() -> void:
	for r: TextureRect in _parts:
		r.queue_free()
	_parts.clear()
	_layers.clear()
	_whole = not bust and PortraitStudio.has_figures() and PortraitStudio.get_one() != null
	_detailed = _whole or bust and custom_minimum_size.y * _screen_scale() >= SMALLEST
	if _detailed:
		_ask()
		return
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_palette.gdshader")
	m.set_shader_parameter("paper", 1.0 if on_paper else 0.0)
	m.set_shader_parameter("palette_lut", Palettes.texture())
	m.set_shader_parameter("palette_row", float(Palettes.hero_row(visual)))
	m.set_shader_parameter("dim", dim)
	for layer: String in ModularSpriteAssembler.hero_layers(visual, star, awake, broken):
		if ModularSpriteAssembler.sheet_meta("sprites")["variants"].has(layer) and not (bust and (layer.begins_with("main_") or layer.begins_with("off_"))):
			_layers.append(layer)
	_layers.sort_custom(func(a: String, b: String) -> bool: return ModularSpriteAssembler.order_of(a, false) < ModularSpriteAssembler.order_of(b, false))
	var atlas: Texture2D = load("res://assets/sprites.png")
	for layer: String in _layers:
		var r: TextureRect = TextureRect.new()
		var a: AtlasTexture = AtlasTexture.new()
		a.atlas = atlas
		r.texture = a
		r.material = m
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.add_child(r)
		_parts.append(r)
	_show_frame()


## Asks for the picture. What is on screen stays until the new one is ready.
func _ask() -> void:
	var studio: PortraitStudio = PortraitStudio.get_one()
	if studio != null:
		studio.ask(visual, star, expression, on_paper, worn, _hang.bind(expression), [state, awake, broken] if _whole else [])


func _hang(picture: ImageTexture, face: String) -> void:
	if face != expression:                         # they changed their mind while it was being painted
		return
	var first: bool = _parts.is_empty()
	for r: TextureRect in _parts:
		r.queue_free()
	_parts.clear()
	var r: TextureRect = TextureRect.new()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_show.gdshader")
	m.set_shader_parameter("cut", 1.0 if _whole else 0.0 if on_paper else 1.0 if cut_out else 0.0)
	m.set_shader_parameter("forgotten", forgotten)
	m.set_shader_parameter("paper", 1.0 if on_paper else 0.0)
	m.set_shader_parameter("dim", dim)
	r.texture = picture
	r.material = m
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(r)
	_parts.append(r)
	_show_portrait()
	if first and is_inside_tree():
		_art.modulate.a = 0.0
		_art.create_tween().tween_property(_art, "modulate:a", 1.0, 0.16)


func _process(delta: float) -> void:
	_t += delta
	if not bust and not _whole:
		_show_frame()
	# A layout may put this control between two screen pixels; the art is moved back onto one.
	var f: float = _screen_scale()
	var here: Vector2 = get_global_transform().origin
	_art.position = (here * f).round() / f - here


func _show_frame() -> void:
	if _detailed:
		_show_portrait()
	else:
		_show_sprite()


## The middle of the head in the picture. Everybody looks to one side, so it is not between the eyes.
func _middle() -> float:
	return PortraitStudio.EYES.x + (-BEHIND if Dna.pick(Dna.of(visual), "side") == "right" else BEHIND)


## How far down a card the eyes are when `under` of it lies under words.
static func eyes_on_card(card: Vector2, under: float) -> float:
	var k: float = _card_scale(card, under)
	return _card_top(card, under, k) + PortraitStudio.EYES.y * k


## In a leaning panel: how far down the eyes are, and the scale. A close-up: the head fills the width, the eyes are in the upper
## third, nothing is left empty over the hair, and what lies under words is never the mouth.
static func close_up(card: Vector2, wide: float, under: float) -> Vector2:
	var foot: float = card.y - under * 0.7               # the picture has to reach down behind the words
	var room: float = card.y - under
	var k: float = minf(maxf(wide / HEAD_WIDE, foot / (OVER_EYES + BELOW_EYES)), maxf(room / (BROW + MOUTH), wide / float(PortraitStudio.SIZE.x)))
	var eyes: float = clampf(card.y * 0.36, foot - BELOW_EYES * k, maxf(OVER_EYES * k, foot - BELOW_EYES * k))
	return Vector2(maxf(minf(eyes, room - MOUTH * k), BROW * k * 0.8), k)


## As large as the card is wide, unless the words would then cover the mouth.
static func _card_scale(card: Vector2, under: float) -> float:
	return clampf((card.y - under) / CHIN, card.x / float(PortraitStudio.SIZE.x), card.x / CARD_WIDE)


## The picture ends behind the words, and the hair stays on the card.
static func _card_top(card: Vector2, under: float, k: float) -> float:
	return maxf(4.0 - 40.0 * k, card.y - under * 0.7 - PortraitStudio.SIZE.y * k)


func _show_portrait() -> void:
	if _parts.is_empty():
		return
	var box: Vector2 = custom_minimum_size
	if _whole:                                      # it stands on the lower edge
		var fits: float = box.y / PortraitStudio.WHOLE.y
		_parts[0].size = Vector2(PortraitStudio.WHOLE) * fits
		_parts[0].position = Vector2((box.x - PortraitStudio.WHOLE.x * fits) * 0.5, 0.0)
		return
	var k: float = box.y / lerpf(TALL_SMALL, TALL, smoothstep(60.0, 150.0, box.y))      # units of the interface to one picture pixel
	var eyes: float = lerpf(EYES_SMALL, EYES_DOWN, smoothstep(60.0, 150.0, box.y))
	var at: Vector2
	if spot.z > 0.0:
		k = spot.z
		at = Vector2(spot.x - _middle() * k, spot.y - PortraitStudio.EYES.y * k)
	elif covered >= 0.0:
		k = _card_scale(box, covered)
		at = Vector2(box.x * 0.5 - _middle() * k, _card_top(box, covered, k))
	else:
		if on_paper:
			k = box.y / 470.0
		k = maxf(k, box.x / float(PortraitStudio.SIZE.x)) if not cut_out and not on_paper else k
		at = Vector2(box.x * 0.5 - _middle() * k, box.y * (0.56 if on_paper else eyes) - PortraitStudio.EYES.y * k)
		at.y = clampf(at.y, box.y - PortraitStudio.SIZE.y * k, 0.0) if not cut_out and not on_paper else maxf(at.y, box.y - PortraitStudio.SIZE.y * k)
		at.x = clampf(at.x, box.x - PortraitStudio.SIZE.x * k, 0.0) if not cut_out and not on_paper else at.x
	_parts[0].size = Vector2(PortraitStudio.SIZE) * k
	_parts[0].position = at
	if pane != Vector3.ZERO and not on_paper:
		var paint: Vector2 = Vector2(PortraitStudio.SIZE) * k
		var down: float = pane.z / box.y                      # how far a side moves for every unit down the box
		(_parts[0].material as ShaderMaterial).set_shader_parameter("pane", Vector4((pane.x - down * at.y - at.x) / paint.x, (pane.y - down * at.y - at.x) / paint.x, -down * paint.y / paint.x, 0.0))
	if on_paper:
		var whole: Vector2 = Vector2(PortraitStudio.SIZE) * k
		var from: Vector2 = (-at / whole).clamp(Vector2.ZERO, Vector2.ONE)
		var to: Vector2 = ((box - at) / whole).clamp(Vector2.ZERO, Vector2.ONE)
		(_parts[0].material as ShaderMaterial).set_shader_parameter("seen", Vector4(from.x, from.y, to.x, to.y))


func _show_sprite() -> void:
	var info: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")
	var frame: int = ModularSpriteAssembler.frame_of(info, ModularSpriteAssembler.act(state, _layers), _t)
	var window: Rect2 = BUST if bust else WHOLE
	var f: float = _screen_scale()
	var k: float = minf(custom_minimum_size.x / window.size.x, custom_minimum_size.y / window.size.y)
	if bust and k * f >= 1.0:
		k = floorf(k * f + 0.01) / f                  # a small face: whole pixels, smaller rather than cropped
	elif k * f >= 1.75:
		k = roundf(k * f) / f                         # the same rule the cards use for a whole figure
	var corner: Vector2 = Vector2((custom_minimum_size.x - window.size.x * k) / 2.0, custom_minimum_size.y - window.size.y * k)
	corner = (corner * f).round() / f
	for i: int in _parts.size():
		var where: Dictionary = ModularSpriteAssembler.frame_rect(info, _layers[i], frame)
		(_parts[i].texture as AtlasTexture).region = where["region"]
		_parts[i].size = Vector2((where["region"] as Rect2i).size) * k
		_parts[i].position = corner + (Vector2(where["at"] as Vector2i) - window.position) * k
