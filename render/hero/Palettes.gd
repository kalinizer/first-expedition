class_name Palettes extends RefCounted
## The colours of every person. The document asks for a 16 colour strip each; the richer art uses three strips a person
## (48 materials, see tools/art/mats.py), stacked in one texture, which is what lets a whole crowd share a single draw call.

const ROWS: int = 64
const STRIPS: int = 3
const INK: String = "0e0b14"
const BLOOD: Array = ["8a1420", "4a0a14"]
const LEATHER: Array = ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"]
const STEEL: Array = ["20243a", "4c5570", "7f8ba5", "b7c4d6", "eef6ff"]
const GOLD: Array = ["4a3020", "7a5530", "b08a4a", "e0bc6c", "fdeab0"]
const BLUE: Array = ["1f4fae", "3f8ce8", "6cc0ff", "b4e4ff", "f6fdff"]
const FIRE: Array = ["7a1c14", "d8481c", "ffa032", "ffd678", "fffbe0"]
const VIOLET: Array = ["3a1f78", "7a48d8", "ae86ff", "d9c4ff", "fbf6ff"]
const IRON: Array = ["12131b", "2c303c", "4d5463", "7e8795", "c6ced6"]
## Monsters: skin, hair, cloth, under, accent, glow, and steel when it is not the usual one.
const MONSTERS: Dictionary = {
	"goblin": [["10190f", "27402b", "4a6b3c", "7d9c4e", "b6c76c"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["1f1218", "3b2224", "61392e", "9a8a78", "d9cdbf"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"slinger": [["14201a", "2f4430", "557048", "83985a", "b4bf74"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1c1a14", "363322", "585234", "7f774a", "aca26c"], ["1c1712", "3a2f22", "5c4a32", "96866a", "d9cdb0"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"raider": [["1a1a10", "3c3a20", "67602e", "968a42", "c6b866"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1e0f16", "421a22", "722a2c", "9e483a", "c97858"], ["1e0f16", "421a22", "722a2c", "a08a78", "dccfbc"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"shaman": [["141c20", "2c3f40", "4c6660", "769080", "a8bc9c"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["18112a", "2e2148", "4c386c", "715a94", "a08cc0"], ["18112a", "2e2148", "4c386c", "988ca0", "dcd2dc"], ["12202a", "1c3c48", "2c6468", "4a9690", "86ccb8"], VIOLET],
	"chieftain": [["1f0f14", "4a2324", "80402e", "b06a42", "dda06a"], ["100d14", "241d28", "3c3139", "5f4e4c", "8f776a"], ["14101a", "251e2c", "3a3040", "57485a", "7f6d80"], ["2a1c1c", "5a4536", "93805f", "c9b98e", "f0e6c0"], ["220c14", "431520", "6e2028", "9c3a32", "cf6a4c"], FIRE, IRON],
}

static var _image: Image
static var _texture: ImageTexture
static var _rows: Dictionary = {}


static func texture() -> ImageTexture:
	if _texture == null:
		_image = Image.create_empty(16, ROWS * STRIPS, false, Image.FORMAT_RGBA8)
		_texture = ImageTexture.create_from_image(_image)
		for kind: String in MONSTERS:
			var m: Array = MONSTERS[kind]
			_store(kind, strip(m[0], m[1], m[2], m[3], m[4], m[5], m[6] if m.size() > 6 else STEEL))
	return _texture


## The 48 materials in the order tools/art/mats.py numbers them.
static func strip(skin: Array, hair: Array, cloth: Array, under: Array, accent: Array, glow: Array, steel: Array = STEEL) -> Array:
	return [INK] + skin + hair + cloth + under + accent + LEATHER + steel + GOLD + glow + BLOOD


static func row_for(key: String) -> int:
	texture()
	return int(_rows.get(key, 0))


static func hero_row(visual: Dictionary) -> int:
	texture()
	var key: String = "%s/%s/%s/%s/%s" % [visual["skin"], visual["hair"], visual["cloth"], visual["trim"], visual["body"]]
	if _rows.has(key):
		return _rows[key]
	var t: Dictionary = Tables.table("worlds")
	var trim: Dictionary = t["trims"][int(visual["trim"])]
	return _store(key, strip(t["skins"][int(visual["skin"])], t["hairs"][int(visual["hair"])], t["cloths"][int(visual["cloth"])],
		trim["under"], trim["accent"], BLUE))


static func _store(key: String, colors: Array) -> int:
	var row: int = _rows.size()
	if row >= ROWS:                    # a very long account: reuse the oldest hero rows
		row = 5 + posmod(hash(key), ROWS - 5)
	_rows[key] = row
	for i: int in colors.size():
		_image.set_pixel(i % 16, row * STRIPS + i / 16, Color(str(colors[i])))
	_texture.update(_image)
	return row
