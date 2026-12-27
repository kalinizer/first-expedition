class_name Portrait extends Control
## The same paper-doll layers as the 3D world, drawn flat. Always scaled by a whole number.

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
static var _meta: Dictionary = {}


static func make(v: Dictionary, star_rank: int, is_awake: bool, scale_by: int = 2, only_bust: bool = false, is_dim: bool = false) -> Portrait:
	var p: Portrait = Portrait.new()
	p.visual = v
	p.star = star_rank
	p.awake = is_awake
	p.zoom = scale_by
	p.bust = only_bust
	p.dim = 1.0 if is_dim else 0.0
	p.custom_minimum_size = Vector2(24, 22) * scale_by if only_bust else Vector2(44, 46) * scale_by
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.clip_contents = true
	return p


static func of(h: HeroData, scale_by: int = 2, only_bust: bool = false) -> Portrait:
	var p: Portrait = make(h.visual, h.star_rank, h.engraving_awake, scale_by, only_bust)
	p.broken = h.weapon_broken()
	return p


func _ready() -> void:
	if _meta.is_empty():
		_meta = ModularSpriteAssembler.sheet_meta("sprites")
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_palette.gdshader")
	m.set_shader_parameter("palette_lut", Palettes.texture())
	m.set_shader_parameter("palette_row", float(Palettes.hero_row(visual)))
	m.set_shader_parameter("dim", dim)
	for layer: String in ModularSpriteAssembler.hero_layers(visual, star, awake, broken):
		if bust and (layer.begins_with("main_") or layer.begins_with("off_")):
			continue
		var r: TextureRect = TextureRect.new()
		var a: AtlasTexture = AtlasTexture.new()
		a.atlas = load("res://assets/sprites.png")
		r.texture = a
		r.material = m
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.size = Vector2(48, 48) * zoom
		r.position = (Vector2(-12, -8) if bust else Vector2(-2, -2)) * zoom
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_meta("part", int(_meta["variants"][layer]))
		add_child(r)
		_parts.append(r)
	_show_frame()


func _process(delta: float) -> void:
	_t += delta
	if not bust:
		_show_frame()


func _show_frame() -> void:
	var f: int = ModularSpriteAssembler.frame_of(_meta, state, _t)
	for r: TextureRect in _parts:
		var i: int = int(r.get_meta("part")) * int(_meta["frames_per_view"]) * 2 + f
		(r.texture as AtlasTexture).region = Rect2(i % int(_meta["cols"]) * 48, i / int(_meta["cols"]) * 48, 48, 48)
