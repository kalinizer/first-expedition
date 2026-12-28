class_name Palettes extends RefCounted
## The colour strips: 16 colours wide, one row per person. The document asks for a 16x1 strip each;
## stacking them in one texture is what lets a whole crowd share a single draw call.

const ROWS: int = 64
## Slot 0 is the colour of the eyes. The dark line round everybody is the same for all and stands in the shaders.
const EYES: Array[String] = ["3f7fd0", "7a4a2a", "4fa05a", "c98a2c", "7d6bd6", "2f9c98", "8a94a6", "c0443f", "a05a34", "5aa7d8", "b8587f", "8a9a3a"]
const IRON: Array[String] = ["5a6472", "b9c4cf"]
const GOBLIN: Array[String] = ["f7d046", "38502a", "5f8436", "93b14c", "38502a", "5f8436", "93b14c", "4a2f28", "75493a", "9c6a4d", "5a4d3a", "c7b98f", "4f5661", "a7b0ba", "5e432c", "f7d046"]
const SHAMAN: Array[String] = ["b79bf5", "3a4a34", "5d7a4a", "8ba568", "3a4a34", "5d7a4a", "8ba568", "36284a", "56407a", "7f64a6", "5a4d3a", "d9cfae", "4f5661", "a7b0ba", "4a3a30", "b79bf5"]
const RAIDER: Array[String] = ["ff9d3d", "4a4a22", "7d7a30", "b0a548", "4a4a22", "7d7a30", "b0a548", "4d1f22", "7f3230", "ad5444", "5a4d3a", "c7b98f", "4f5661", "a7b0ba", "4a3324", "ff9d3d"]
const CHIEF: Array[String] = ["ffd23f", "6b2f22", "a34d2e", "cf7a45", "6b2f22", "a34d2e", "cf7a45", "3a2c3f", "5b4159", "83637c", "5a4d3a", "d8c9a0", "525b68", "a9b4bf", "6b4a2f", "ffd23f"]

static var _image: Image
static var _texture: ImageTexture
static var _rows: Dictionary = {}


static func texture() -> ImageTexture:
	if _texture == null:
		_image = Image.create_empty(16, ROWS, false, Image.FORMAT_RGBA8)
		_texture = ImageTexture.create_from_image(_image)
		for row: Array in [["goblin", GOBLIN], ["slinger", GOBLIN], ["raider", RAIDER], ["shaman", SHAMAN], ["chieftain", CHIEF]]:
			_store(row[0], row[1])
	return _texture


static func row_for(key: String) -> int:
	texture()
	return int(_rows.get(key, 0))


static func hero_row(visual: Dictionary) -> int:
	texture()
	var eye: int = int(visual.get("eye", trait_of(visual, "eyes", EYES.size())))
	var key: String = "%s/%s/%s/%s/%s" % [visual["skin"], visual["hair"], visual["cloth"], visual["trim"], eye]
	if _rows.has(key):
		return _rows[key]
	var t: Dictionary = Tables.table("worlds")
	var c: Array = [EYES[eye]]
	c.append_array(t["skins"][int(visual["skin"])])
	c.append_array(t["hairs"][int(visual["hair"])])
	c.append_array(t["cloths"][int(visual["cloth"])])
	c.append_array(t["trims"][int(visual["trim"])])
	c.append_array(IRON)
	c.append_array(["6b4a2f", "fbbf24"])
	return _store(key, c)


## A number that belongs to somebody for life, read from what never changes about them. Old saves have no field for eyes or scars.
static func trait_of(visual: Dictionary, what: String, among: int) -> int:
	return posmod(hash("%s/%s/%s/%s/%s/%s" % [what, visual["head"], int(visual["skin"]), int(visual["hair"]), int(visual["cloth"]), int(visual["trim"])]), among)


static func _store(key: String, colors: Array) -> int:
	var row: int = _rows.size()
	if row >= ROWS:                    # a very long account: reuse the oldest hero rows
		row = 5 + posmod(hash(key), ROWS - 5)
	_rows[key] = row
	for i: int in 16:
		_image.set_pixel(i, row, Color(str(colors[i])))
	_texture.update(_image)
	return row
