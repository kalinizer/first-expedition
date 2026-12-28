class_name Portrait extends Control
## The same paper-doll layers as the 3D world, drawn flat. Crisp at any size: the shader samples every screen pixel nine times.
## Faces blink, and show how the person feels.

const UNIT: Vector2 = Vector2(80, 80)            # the cell in portrait units; zoom is screen pixels per unit
const BUST: Rect2 = Rect2(26.5, 20, 28, 26)      # head and shoulders
const WHOLE: Rect2 = Rect2(16, 22, 50, 56)

var visual: Dictionary = {}
var star: int = 1
var awake: bool = false
var broken: bool = false
var state: String = "idle"
var mood: String = ""           # one of ModularSpriteAssembler.MOODS, or "" for a plain face
var zoom: float = 2.0
var bust: bool = false          # head and shoulders only
var dim: float = 0.0
var window: Rect2 = WHOLE       # the part of the cell that shows, in portrait units
var _t: float = 0.0
var _shown: int = -1
var _parts: Array[TextureRect] = []
var _layers: Array[String] = []


static func make(v: Dictionary, star_rank: int, is_awake: bool, scale_by: float = 2.0, only_bust: bool = false, is_dim: bool = false) -> Portrait:
	var p: Portrait = Portrait.new()
	p.visual = v
	p.star = star_rank
	p.awake = is_awake
	p.zoom = scale_by
	p.bust = only_bust
	p.window = BUST if only_bust else WHOLE
	p.dim = 1.0 if is_dim else 0.0
	p.custom_minimum_size = p.window.size * scale_by
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.clip_contents = true
	return p


static func of(h: HeroData, scale_by: float = 2.0, only_bust: bool = false) -> Portrait:
	var p: Portrait = make(h.visual, h.star_rank, h.engraving_awake, scale_by, only_bust)
	p.broken = h.weapon_broken()
	p.mood = feeling(h)
	return p


## A large bust that fills the given size: face, collar and shoulders. For the dossier and the summon reveal.
static func close_up(h: HeroData, at_size: Vector2) -> Portrait:
	var p: Portrait = of(h, 2.0, true)
	p.zoom = at_size.y / 34.0
	p.window = Rect2(Vector2(40.5 - at_size.x / p.zoom * 0.5, 17.5), at_size / p.zoom)
	p.custom_minimum_size = at_size
	return p


static func feeling(h: HeroData) -> String:
	if h.stress >= 90.0:
		return "shocked"
	if h.stress >= 65.0:
		return "worried"
	if h.loyalty < 25.0:
		return "angry"
	if h.sanity < 45.0 or h.fatigue >= 80.0:
		return "tired"
	return "glad" if h.loyalty >= 75.0 else ""


func _ready() -> void:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_palette.gdshader")
	m.set_shader_parameter("palette_lut", Palettes.texture())
	m.set_shader_parameter("palette_row", float(Palettes.hero_row(visual)))
	m.set_shader_parameter("dim", dim)
	for layer: String in ModularSpriteAssembler.hero_layers(visual, star, awake, broken):
		if not (bust and (layer.begins_with("main_") or layer.begins_with("off_"))):
			_layers.append(layer)
	_layers.sort_custom(func(a: String, b: String) -> bool: return ModularSpriteAssembler.order_of(a, false) < ModularSpriteAssembler.order_of(b, false))
	for layer: String in _layers:
		var r: TextureRect = TextureRect.new()
		var a: AtlasTexture = AtlasTexture.new()
		a.atlas = load("res://assets/sprites.png")
		r.texture = a
		r.material = m
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_parts.append(r)
	if dim > 0.0:
		set_process(false)            # the dead do not blink
	_t = fposmod(float(visual.get("skin", 0)) * 0.37 + float(visual.get("cloth", 0)) * 0.53, 1.2)      # or a whole list blinks at once
	_show_frame()


func _process(delta: float) -> void:
	_t += delta
	_show_frame()


func _show_frame() -> void:
	var info: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")
	var f: int = ModularSpriteAssembler.frame_of(info, ModularSpriteAssembler.act(state, _layers), _t)
	if bust and state == "idle":
		f = 4 if fposmod(_t, 3.6) > 3.45 else 0          # a still face that blinks now and then
	if f == _shown:
		return
	_shown = f
	var ppm: float = float(info["ppm"])
	var px: float = zoom * ModularSpriteAssembler.PIXELS_PER_METER / ppm
	var face: int = f
	if state == "idle" and f != 4 and ModularSpriteAssembler.MOODS.has(mood):
		face = int(info["states"]["mood"][0]) + ModularSpriteAssembler.MOODS.find(mood)
	for i: int in _parts.size():
		var looks: bool = _layers[i].begins_with("head_") or _layers[i].begins_with("mark_")
		var where: Dictionary = ModularSpriteAssembler.frame_rect(info, _layers[i], face if looks else f)
		(_parts[i].texture as AtlasTexture).region = where["region"]
		_parts[i].size = Vector2((where["region"] as Rect2i).size) * px
		_parts[i].position = Vector2(where["at"] as Vector2i) * px - window.position * zoom
