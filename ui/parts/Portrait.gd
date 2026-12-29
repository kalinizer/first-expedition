class_name Portrait extends Control
## The same paper-doll layers as the 3D world, drawn flat. A whole figure stands on the lower edge of its box. A bust fills its box:
## with the large painted portrait (assets/portraits.png) where there is room, with the head of the figure where there is not.

## Windows onto the cell, in halves of a sprite pixel's old size: the art has twice the detail it had when the screens were laid out.
const BUST: Rect2 = Rect2(100, 88, 56, 52)        # head and shoulders
const WHOLE: Rect2 = Rect2(74, 88, 104, 144)
const ROOM: float = 70.0                          # a box lower than this keeps the small head, which stays readable
const MOODS: Array[String] = ["calm", "worried", "hurt"]
const COVERED: Array[String] = ["hood", "helm", "bandana"]        # a bandage round the head would lie on top of these

var visual: Dictionary = {}
var star: int = 1
var awake: bool = false
var broken: bool = false
var state: String = "idle"
var zoom: int = 2
var bust: bool = false          # head and shoulders only
var dim: float = 0.0
var mood: String = "calm":      # calm, worried or hurt; only the large portrait shows it
	set(value):
		mood = value
		_rebuild()
var wounds: Array = []:         # kinds such as "head", "face", "arm"; only the large portrait shows them
	set(value):
		wounds = value
		_rebuild()
var _t: float = 0.0
var _parts: Array[TextureRect] = []
var _layers: Array[String] = []
var _large: bool = false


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


## The layers of the large portrait, from the bottom up. Names that the sheet lacks are left out.
static func large_layers(v: Dictionary, star_rank: int, is_awake: bool, how: String = "calm", hurt: Array = []) -> Array[String]:
	var info: Dictionary = ModularSpriteAssembler.sheet_meta("portraits")
	var head: String = str(v["head"]).trim_prefix("head_")
	var slim: String = "_slim" if ModularSpriteAssembler.SLIGHT_HEADS.has(v["head"]) else ""
	var body: String = "cloth"
	var mark: String = ""
	for l: String in ModularSpriteAssembler.hero_layers(v, star_rank, is_awake):
		if l.begins_with("body_"):
			body = str(info["outfits"].get(l.trim_prefix("body_").trim_suffix("_slim"), "cloth"))
		elif l.begins_with("mark_"):
			mark = l.trim_suffix("_slim")
	var on_head: bool = false
	var on_arm: bool = false
	for w: Variant in hurt:
		on_head = on_head or str(w).contains("head") or str(w).contains("face") or str(w).contains("eye")
		on_arm = on_arm or str(w).contains("arm") or str(w).contains("shoulder") or str(w).contains("hand")
	var want: Array[String] = ["back_" + head, "bust_" + body + slim]
	if on_arm:
		want.append("wound_arm" + slim)
	want.append("head_%s_%s" % [head, how if MOODS.has(how) else "calm"])
	if mark != "":
		want.append(mark + slim)
	if on_head:
		want.append(("wound_face" if COVERED.has(head) else "wound_head") + slim)
	return want.filter(func(k: String) -> bool: return (info["parts"] as Dictionary).has(k))


func _ready() -> void:
	resized.connect(_place_large)
	_build()


func _rebuild() -> void:
	if is_node_ready():
		_build()


func _build() -> void:
	for r: TextureRect in _parts:
		r.queue_free()
	_parts.clear()
	_layers.clear()
	_large = bust and maxf(size.y, custom_minimum_size.y) >= ROOM and ModularSpriteAssembler.sheet_meta("portraits")["parts"].has("head_%s_calm" % str(visual["head"]).trim_prefix("head_"))
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/portrait_palette.gdshader")
	m.set_shader_parameter("palette_lut", Palettes.texture())
	m.set_shader_parameter("palette_row", float(Palettes.hero_row(visual)))
	m.set_shader_parameter("dim", dim)
	if _large:
		_layers = large_layers(visual, star, awake, mood, wounds)
	else:
		for layer: String in ModularSpriteAssembler.hero_layers(visual, star, awake, broken):
			if ModularSpriteAssembler.sheet_meta("sprites")["variants"].has(layer) and not (bust and (layer.begins_with("main_") or layer.begins_with("off_"))):
				_layers.append(layer)
		_layers.sort_custom(func(a: String, b: String) -> bool: return ModularSpriteAssembler.order_of(a, false) < ModularSpriteAssembler.order_of(b, false))
	for layer: String in _layers:
		var r: TextureRect = TextureRect.new()
		var a: AtlasTexture = AtlasTexture.new()
		a.atlas = load("res://assets/portraits.png") if _large else load("res://assets/sprites.png")
		r.texture = a
		r.material = m
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_parts.append(r)
	if _large:
		_place_large()
	else:
		_show_frame()


func _process(delta: float) -> void:
	_t += delta
	if not bust:
		_show_frame()


## Whole pixels only: the smallest whole step at which the shoulders reach the lower edge and the picture is about as tall as its box. What
## does not fit is cut off round the eyes.
func _place_large() -> void:
	if not _large:
		return
	var info: Dictionary = ModularSpriteAssembler.sheet_meta("portraits")
	var cell: Vector2 = Vector2(info["cell"][0], info["cell"][1])
	var box: Vector2 = size.max(custom_minimum_size)
	var k: float = maxf(1.0, ceilf(box.y / cell.y - 0.25))
	var top: float = box.y - cell.y * k
	if top < 0.0:
		top = clampf(box.y * 0.47 - float(info["eyes"][1]) * k, top, 0.0)
	var from: Vector2 = Vector2((box.x - cell.x * k) / 2.0, top).round()
	for i: int in _parts.size():
		var r: Array = info["parts"][_layers[i]]
		(_parts[i].texture as AtlasTexture).region = Rect2(r[0], r[1], r[2], r[3])
		_parts[i].size = Vector2(r[2], r[3]) * k
		_parts[i].position = from + Vector2(r[4], r[5]) * k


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
