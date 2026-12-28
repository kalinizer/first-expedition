class_name Portrait extends Control
## The same paper-doll layers as the 3D world, drawn flat. A bust fills its box; a whole figure stands on its lower edge.

## Windows onto the cell, in halves of a sprite pixel's old size: the art has twice the detail it had when the screens were laid out.
const BUST: Rect2 = Rect2(100, 88, 56, 52)        # head and shoulders
const WHOLE: Rect2 = Rect2(74, 88, 104, 144)

var visual: Dictionary = {}
var star: int = 1
var awake: bool = false
var broken: bool = false
var state: String = "idle"
var zoom: int = 2
var bust: bool = false          # head and shoulders only
var dim: float = 0.0
var _t: float = 0.0
var _parts: Array[TextureRect] = []
var _layers: Array[String] = []


static func make(v: Dictionary, star_rank: int, is_awake: bool, scale_by: int = 2, only_bust: bool = false, is_dim: bool = false) -> Portrait:
	var p: Portrait = Portrait.new()
	p.visual = v
	p.star = star_rank
	p.awake = is_awake
	p.zoom = scale_by
	p.bust = only_bust
	p.dim = 1.0 if is_dim else 0.0
	p.custom_minimum_size = (Vector2(28, 26) if only_bust else Vector2(50, 56)) * scale_by
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.clip_contents = true
	return p


static func of(h: HeroData, scale_by: int = 2, only_bust: bool = false) -> Portrait:
	var p: Portrait = make(h.visual, h.star_rank, h.engraving_awake, scale_by, only_bust)
	p.broken = h.weapon_broken()
	return p


func _ready() -> void:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_palette.gdshader")
	m.set_shader_parameter("palette_lut", Palettes.texture())
	m.set_shader_parameter("palette_row", float(Palettes.hero_row(visual)))
	m.set_shader_parameter("dim", dim)
	for layer: String in ModularSpriteAssembler.hero_layers(visual, star, awake, broken):
		if ModularSpriteAssembler.sheet_meta("sprites")["variants"].has(layer) and not (bust and (layer.begins_with("main_") or layer.begins_with("off_"))):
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
	_show_frame()


func _process(delta: float) -> void:
	_t += delta
	if not bust:
		_show_frame()


func _show_frame() -> void:
	var info: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")
	var f: int = ModularSpriteAssembler.frame_of(info, ModularSpriteAssembler.act(state, _layers), _t)
	for i: int in _parts.size():
		var where: Dictionary = ModularSpriteAssembler.frame_rect(info, _layers[i], f)
		(_parts[i].texture as AtlasTexture).region = where["region"]
		var window: Rect2 = BUST if bust else WHOLE
		var k: float = minf(custom_minimum_size.x / window.size.x, custom_minimum_size.y / window.size.y)
		_parts[i].size = Vector2((where["region"] as Rect2i).size) * k
		_parts[i].position = (Vector2(where["at"] as Vector2i) - window.position) * k + Vector2((custom_minimum_size.x - window.size.x * k) / 2.0, 0.0)
