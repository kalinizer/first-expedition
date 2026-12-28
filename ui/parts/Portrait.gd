class_name Portrait extends Control
## A person drawn flat in the interface.
##
## Head and shoulders are smooth ink drawings with a face for each expression, from one of two atlases: assets/portraits.png
## for small ones and portraits_large.png, three times as fine. A whole figure, and a face too small for a drawing, use the
## sprite sheet like the 3D world, and there one sheet pixel is a whole number of screen pixels.

## Windows onto the cell, in halves of a sprite pixel's old size: the art has twice the detail it had when the screens were laid out.
const BUST: Rect2 = Rect2(100, 88, 56, 52)        # head and shoulders
const WHOLE: Rect2 = Rect2(74, 88, 104, 144)

const EXPRESSIONS: Array[String] = ["neutral", "happy", "angry", "sad", "afraid", "exhausted", "hurt", "determined"]
const FACE_AT: Vector2 = Vector2(80, 89)          # between the eyes, in portrait pixels
const EYES_DOWN: float = 0.48                     # and how far down the box they are put
const TALL: float = 165.0                         # a box this high, in screen pixels, shows the small atlas at its own size
const CLOSEST: float = 0.62                       # smaller boxes crop closer to the face instead of shrinking it further
const SMALLEST: float = 48.0                      # below this lines run together, so the sprite is shown
const LARGE_FROM: float = 1.25                    # from this scale on the large atlas is used

var visual: Dictionary = {}
var star: int = 1
var awake: bool = false
var broken: bool = false
var state: String = "idle"
var zoom: int = 2
var bust: bool = false          # head and shoulders only
var dim: float = 0.0
var on_paper: bool = false      # brown ink on a page, for somebody who is gone
var expression: String = "neutral"
var _t: float = 0.0
var _parts: Array[TextureRect] = []
var _layers: Array[String] = []
var _art: Control               # holds the layers, so they can be nudged onto whole screen pixels
var _detailed: bool = false     # drawing from the portrait atlas
var covered: float = -1.0       # on a card: how much of the bottom lies under words. The whole head is then shown, hair and all

static var _meta: Dictionary = {}
static var _meta_large: Dictionary = {}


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
	return p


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
		_build()


static func portrait_meta() -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/portraits.json"))
	return _meta


static func large_meta() -> Dictionary:
	if _meta_large.is_empty():
		_meta_large = JSON.parse_string(FileAccess.get_file_as_string("res://assets/portraits_large.json"))
	return _meta_large


## The layers of one portrait, back to front. Ids nobody has drawn fall back to a plain head and tunic.
static func portrait_layers(v: Dictionary, star_rank: int, is_awake: bool, face: String) -> Array[String]:
	var known: Dictionary = portrait_meta()["parts"]
	var head: String = str(v.get("head", "")).trim_prefix("head_")
	if not known.has("head_" + head):
		head = "crop"
	var slight: bool = ModularSpriteAssembler.SLIGHT_HEADS.has("head_" + head)
	var worn: Array[String] = ModularSpriteAssembler.hero_layers(v, star_rank, is_awake)
	var cape: String = ""
	var body: String = ""
	var over: Array[String] = []
	var mark: String = ""
	for layer: String in worn:
		var plain: String = layer.trim_suffix("_slim")
		if plain.begins_with("cape_"):
			cape = layer
		elif plain.begins_with("body_"):
			body = layer
		elif plain.begins_with("gear_"):
			over.append(layer)
		elif plain.begins_with("mark_"):
			mark = plain
	if not known.has(body):
		body = "body_tunic_slim" if slight else "body_tunic"
	var out: Array[String] = [cape, "back_" + head, "neck_w" if slight else "neck_m", body]
	out.append_array(over)
	out.append_array(["head_" + head, "face_%s_%s" % [head, face], mark, "hair_" + head, "brow_%s_%s" % [head, face]])
	return out.filter(func(n: String) -> bool: return known.has(n))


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
	_detailed = bust and custom_minimum_size.y * _screen_scale() >= SMALLEST
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_ink.gdshader") if _detailed else preload("res://render/shaders/portrait_palette.gdshader")
	m.set_shader_parameter("paper", 1.0 if on_paper else 0.0)
	m.set_shader_parameter("palette_lut", Palettes.texture())
	m.set_shader_parameter("palette_row", float(Palettes.hero_row(visual)))
	m.set_shader_parameter("dim", dim)
	if _detailed:
		_layers = portrait_layers(visual, star, awake, expression)
	else:
		for layer: String in ModularSpriteAssembler.hero_layers(visual, star, awake, broken):
			if ModularSpriteAssembler.sheet_meta("sprites")["variants"].has(layer) and not (bust and (layer.begins_with("main_") or layer.begins_with("off_"))):
				_layers.append(layer)
		_layers.sort_custom(func(a: String, b: String) -> bool: return ModularSpriteAssembler.order_of(a, false) < ModularSpriteAssembler.order_of(b, false))
	var atlas: Texture2D = load("res://assets/sprites.png")
	if _detailed:
		atlas = load("res://assets/portraits_large.png" if _scale() >= LARGE_FROM else "res://assets/portraits.png")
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


func _process(delta: float) -> void:
	_t += delta
	if not bust:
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


## How far down a card the eyes are when covered of it lies under words. See _show_portrait().
static func eyes_on_card(card: Vector2, under: float) -> float:
	var k: float = card.x / float(portrait_meta()["cell"][0])
	return maxf(4.0, card.y - under * 0.7 - float(portrait_meta()["cell"][1]) * k) + FACE_AT.y * k


## Screen pixels to one pixel of the small atlas.
func _scale() -> float:
	var box: Vector2 = custom_minimum_size * _screen_scale()
	return maxf(box.y / TALL, CLOSEST) if covered < 0.0 else box.x / float(portrait_meta()["cell"][0])


func _show_portrait() -> void:
	var n: float = _scale()
	var info: Dictionary = large_meta() if n >= LARGE_FROM else portrait_meta()
	var f: float = _screen_scale()
	var box: Vector2 = custom_minimum_size * f                                  # in screen pixels
	var tall: float = float(portrait_meta()["cell"][1]) * n
	var origin: Vector2 = Vector2(box.x * 0.5 - FACE_AT.x * n, maxf(box.y * EYES_DOWN - FACE_AT.y * n, box.y - tall)).round()
	if covered >= 0.0:
		origin.y = roundf(maxf(4.0, box.y - covered * f * 0.7 - tall))
	var k: float = n / float(info["scale"])                                     # screen pixels to one pixel of the atlas in use
	for i: int in _parts.size():
		var at: Array = info["parts"][_layers[i]]
		(_parts[i].texture as AtlasTexture).region = Rect2(at[0], at[1], at[2], at[3])
		_parts[i].size = Vector2(at[2], at[3]) * k / f
		_parts[i].position = (origin + Vector2(at[4], at[5]) * k) / f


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
