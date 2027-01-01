class_name Surfaces extends RefCounted
## The materials of the world by name, and the ShaderMaterials that draw them all: one for what opens round people, one for the rest.

## The pictures of assets/world/world_color.png and world_shape.png in their order. tools/world/bake_textures.py has the same list.
const LAYERS: Array[String] = ["ashlar", "masonry", "cobble", "flag", "mossy", "rock", "cracked", "blocks", "brick", "brick_fine", "plaster", "plaster_worn",
	"beam", "planks", "boards", "polished", "painted", "bark", "nailed", "metal", "rust", "tile", "slate", "thatch", "grass", "meadow", "dirt", "mud", "gravel", "sand",
	"snow", "leaves", "hessian", "linen", "leather", "window", "books", "banner", "rune", "crystal"]
const FOLDER: String = "res://assets/world/surfaces"
const MOST: int = 100
## What turns with the year, and how much of it: leaves all, grass most, straw hardly. Needles and the pads of a cactus do not.
const TURNS: Dictionary = {"leaf": 1.0, "leaf_deep": 0.95, "leaf_gold": 1.0, "ivy": 0.9, "grass_blade": 0.75, "petal": 0.35, "grass": 0.7, "meadow": 0.7, "forest": 0.6, "field_green": 0.7, "moss_wall": 0.4}

static var _ids: Dictionary = {}
static var _all: Array[SurfacePreset] = []
static var _material: ShaderMaterial
static var _solid: ShaderMaterial


static func _read() -> void:
	if not _all.is_empty():
		return
	for file: String in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".tres"):
			_ids[file.get_basename()] = _all.size()
			_all.append(load(FOLDER.path_join(file)))
	assert(_all.size() <= MOST)


static func has(name: String) -> bool:
	_read()
	return _ids.has(name)


static func id(name: String) -> int:
	_read()
	assert(_ids.has(name), "no surface " + name)
	return int(_ids.get(name, 0))


static func names() -> Array:
	_read()
	return _ids.keys()


static func preset(name: String) -> SurfacePreset:
	return _all[id(name)]


static func material() -> ShaderMaterial:
	if _material == null:
		_material = dressed(preload("res://render/shaders/world.gdshader"))
		_material.set_shader_parameter("water", id("water"))
	return _material


## The same without the opening, which costs the card much less. See world.gdshader.
static func solid() -> ShaderMaterial:
	if _solid == null:
		_solid = dressed(preload("res://render/shaders/world_solid.gdshader"))
		_solid.set_shader_parameter("water", id("water"))
	return _solid


## A material with that shader that knows every preset.
static func dressed(shader: Shader) -> ShaderMaterial:
	_read()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("colors", load("res://assets/world/world_color.png"))
	m.set_shader_parameter("shapes", load("res://assets/world/world_shape.png"))
	m.set_shader_parameter("noise", load("res://assets/noise.png"))
	var tint: PackedVector4Array = []
	var form: PackedVector4Array = []
	var feel: PackedVector4Array = []
	var more: PackedVector4Array = []
	for i: int in MOST:
		var p: SurfacePreset = _all[mini(i, _all.size() - 1)]
		var c: Color = p.tint.srgb_to_linear()
		tint.append(Vector4(c.r, c.g, c.b, p.dirt))
		form.append(Vector4(LAYERS.find(p.layer), 1.0 / p.metres, p.relief, 1.0 if p.picture else 0.0))
		feel.append(Vector4(p.rough, p.metal, p.wear, p.moss))
		more.append(Vector4(p.vary, p.glow, 1.0 if p.layer in ["linen", "hessian", "banner"] else 0.0, TURNS.get(_ids.find_key(i), 0.0)))
	m.set_shader_parameter("s_tint", tint)
	m.set_shader_parameter("s_form", form)
	m.set_shader_parameter("s_feel", feel)
	m.set_shader_parameter("s_more", more)
	var dyes: PackedVector4Array = [Vector4.ONE]
	for row: Dictionary in (Dress.rows("colour") as Dictionary).values():
		var c: Color = Color(row["tint"]).srgb_to_linear()
		dyes.append(Vector4(c.r, c.g, c.b, 1.0))
	dyes.resize(16)
	m.set_shader_parameter("s_dye", dyes)
	return m
