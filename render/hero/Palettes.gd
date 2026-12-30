class_name Palettes extends RefCounted
## The colours of every person. The document asks for a 16 colour strip each; the richer art uses three strips a person
## (48 materials, see tools/art/mats.py), stacked in one texture, which is what lets a whole crowd share a single draw call.

const ROWS: int = 200
const STRIPS: int = 3
const INK: String = "0e0b14"
const BLOOD: Array = ["8a1420", "4a0a14"]
const LEATHER: Array = ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"]
const STEEL: Array = ["20243a", "4c5570", "7f8ba5", "b7c4d6", "eef6ff"]
const WET: Array = ["0c1416", "1a2a2c", "2e4240", "486058", "6e8a7c"]          # leather and iron that lay in water
const TARNISH: Array = ["182626", "38504c", "5a786e", "86a494", "bcd4c2"]
const GOLD: Array = ["4a3020", "7a5530", "b08a4a", "e0bc6c", "fdeab0"]
const BLUE: Array = ["1f4fae", "3f8ce8", "6cc0ff", "b4e4ff", "f6fdff"]
const FIRE: Array = ["7a1c14", "d8481c", "ffa032", "ffd678", "fffbe0"]
const VIOLET: Array = ["3a1f78", "7a48d8", "ae86ff", "d9c4ff", "fbf6ff"]
const COLD: Array = ["0e4a50", "1c8c8c", "4ed0c0", "a6f4e0", "f2fffa"]
const VENOM: Array = ["2c4a0c", "5c9418", "a4dc38", "d8f88a", "fbffe4"]
## Monsters: skin, hair, cloth, under, accent, glow.
const MONSTERS: Dictionary = {
	"goblin": [["10190f", "27402b", "4a6b3c", "7d9c4e", "b6c76c"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["1f1218", "3b2224", "61392e", "9a8a78", "d9cdbf"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"slinger": [["14201a", "2f4430", "557048", "83985a", "b4bf74"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1c1a14", "363322", "585234", "7f774a", "aca26c"], ["1c1712", "3a2f22", "5c4a32", "96866a", "d9cdb0"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"raider": [["1a1a10", "3c3a20", "67602e", "968a42", "c6b866"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1e0f16", "421a22", "722a2c", "9e483a", "c97858"], ["1e0f16", "421a22", "722a2c", "a08a78", "dccfbc"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"shaman": [["141c20", "2c3f40", "4c6660", "769080", "a8bc9c"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["18112a", "2e2148", "4c386c", "715a94", "a08cc0"], ["18112a", "2e2148", "4c386c", "988ca0", "dcd2dc"], ["12202a", "1c3c48", "2c6468", "4a9690", "86ccb8"], VIOLET],
	"chieftain": [],
	"chief": [["2a120e", "6b2f22", "a34d2e", "cf7a45", "eeb27a"], ["1a1420", "3a2c3f", "5b4159", "83637c", "ac8ca4"], ["18141c", "312a34", "50464e", "766a6c", "a29690"], ["241c18", "5a4d3a", "93815f", "d8c9a0", "f2e9cc"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"spearman": [["12190c", "2f4022", "56702f", "8aa043", "c3cd6c"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["141a20", "28343c", "42525a", "667a7e", "93a6a4"], ["1c1712", "3a2f22", "5c4a32", "96866a", "d9cdb0"], ["2a1a0c", "5a3a14", "94641e", "c8963a", "ecc86e"], FIRE],
	"shieldbearer": [["10190f", "27402b", "4a6b3c", "7d9c4e", "b6c76c"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["20140e", "442a1a", "70482a", "a07446", "d0aa74"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"cutpurse": [["101a1e", "26403e", "44645a", "6c8c74", "a4b892"], ["0e0b14", "1c1824", "302a3c", "4c4458", "746a80"], ["100e16", "211d2c", "363044", "524a62", "766c86"], ["151019", "2a2132", "43364a", "7e7084", "c4b8c4"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"standard": [["1a1a10", "3c3a20", "67602e", "968a42", "c6b866"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], ["1e0f16", "421a22", "722a2c", "a08a78", "dccfbc"], ["3a0f18", "701c26", "ae2c30", "dc5040", "f48a68"], FIRE],
	"firebrand": [["1c1810", "40381e", "6c5c2c", "9c8440", "ccb468"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1e1410", "40281a", "6c4426", "9c683a", "cc9858"], ["241510", "4c2a1a", "7c4826", "ac7844", "dcb27c"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"warg": [["14121a", "2a2630", "463e48", "6a5e64", "948684"], ["0e0b14", "1a1620", "2c2630", "4a4048", "70646a"], ["18141c", "312a34", "50464e", "766a6c", "a29690"], ["1e1a1c", "3c3434", "645650", "9c8c7c", "d8ccb8"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"warg_rider": [["10190f", "27402b", "4a6b3c", "7d9c4e", "b6c76c"], ["0e0b14", "1a1620", "2c2630", "4a4048", "70646a"], ["1c1210", "38241c", "5c3e2c", "866044", "b48c66"], ["1e1a1c", "3c3434", "645650", "9c8c7c", "d8ccb8"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"toad": [["141a10", "2c3a20", "4e5e2e", "7a8644", "aab06a"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["2a2016", "544228", "8a7244", "bca468", "e2d29a"], ["2c1410", "5a2a1c", "8e4a2a", "bc7640", "e0a868"], ["5a3a0c", "b07c18", "f0c038", "ffe07a", "fffbe0"]],
	"hobgoblin": [["24120e", "54281c", "8c4a2c", "b87644", "dea86c"], ["0e0b14", "1a1620", "2c2630", "4a4048", "70646a"], ["141820", "28303c", "414c5a", "627080", "8c9aa6"], ["1f1218", "3b2224", "61392e", "9a8a78", "d9cdbf"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"warlord": [["2a120e", "602a1c", "9c4c2a", "c87a42", "eab070"], ["0e0b14", "1a1620", "2c2630", "4a4048", "70646a"], ["1e0f16", "421a22", "722a2c", "9e483a", "c97858"], ["1f1218", "3b2224", "61392e", "9a8a78", "d9cdbf"], ["2a0a14", "5a1220", "981e2a", "cc3834", "ee6a54"], FIRE],
	"drowned": [["10181e", "2a4046", "50706e", "7c9c90", "b0c8b4"], ["0c1614", "1a2e26", "2e4a38", "4c6e4c", "7a9a66"], ["10181c", "223238", "3c5254", "5c7672", "8aa49a"], ["1c1c18", "3c3c30", "66664e", "a4a486", "dcdcc0"], ["1a1018", "3a2028", "623640", "8e5a56", "bc8a7a"], COLD],
	"drowned_bow": [["10181e", "2a4046", "50706e", "7c9c90", "b0c8b4"], ["0c1614", "1a2e26", "2e4a38", "4c6e4c", "7a9a66"], ["18160e", "363220", "5a5438", "807a56", "aca680"], ["1c1c18", "3c3c30", "66664e", "a4a486", "dcdcc0"], ["1a1018", "3a2028", "623640", "8e5a56", "bc8a7a"], COLD],
	"drowned_guard": [["10181e", "2a4046", "50706e", "7c9c90", "b0c8b4"], ["0c1614", "1a2e26", "2e4a38", "4c6e4c", "7a9a66"], ["0e1420", "1e2a40", "344a64", "546e86", "8298a8"], ["1c1c18", "3c3c30", "66664e", "a4a486", "dcdcc0"], ["12202a", "1c3c48", "2c6468", "4a9690", "86ccb8"], COLD],
	"drowned_cantor": [["121a22", "304650", "5a7a7e", "88a89e", "bcd2c0"], ["0c1614", "1a2e26", "2e4a38", "4c6e4c", "7a9a66"], ["161226", "2a2444", "443e66", "686290", "9a94ba"], ["1c1c18", "3c3c30", "66664e", "a4a486", "dcdcc0"], ["2a200c", "5a4414", "94761e", "c8a63a", "ecd06e"], COLD],
	"hatchling": [["0e1a1a", "1e3e3a", "35685a", "5c9676", "9cc894"], ["1a1410", "3a2c1c", "64502e", "907848", "c0a878"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["2a2414", "5c5030", "948654", "c8bc84", "ece4b8"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], VENOM],
	"spitter": [["1a1226", "382a50", "5c4a7c", "8872a8", "bca8d0"], ["1c1018", "3c2234", "643c54", "925e78", "c08ea2"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["2a2414", "5c5030", "948654", "c8bc84", "ece4b8"], ["1a2a0c", "38581a", "64902a", "9ac83e", "d4f27a"], VENOM],
	"drake": [["101820", "223648", "3a5a70", "5e8494", "98b8ba"], ["14121a", "2c2834", "4a4452", "6e6676", "9c94a0"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["2a2414", "5c5030", "948654", "c8bc84", "ece4b8"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"brood_mother": [["161a10", "343c20", "5a6430", "86904a", "bac07c"], ["1c1210", "3e2620", "6a4434", "986a50", "c89a7a"], ["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["2e2010", "64482a", "a07c4a", "d2b27a", "f0dcb0"], ["241430", "4a2862", "7a469a", "aa72c8", "d8a8ec"], VENOM],
	"black_dragon": [["08080e", "14141e", "242430", "3c3c4c", "62627a"], ["3c3c4a", "74747e", "aeaeb0", "d6d6d2", "fafaf4"], ["0c0a12", "1c1824", "302a3a", "4a4254", "6e6478"], ["2a2630", "56505c", "8a8488", "bcb6b2", "ece8e0"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"overlord": [["1c1418", "40302e", "6a5048", "947466", "c0a08a"], ["100e14", "28242c", "4a444e", "7a727a", "b0a8a8"], ["0e0c14", "1c1a26", "302c3c", "4c4658", "706a7e"], ["1f1218", "3b2224", "61392e", "9a8a78", "d9cdbf"], ["240812", "4c0e1c", "801824", "b42c2c", "dc584a"], FIRE],
}
## Other skins and coats for the same trade. The first of each kind keeps the colours above, so a trade can still be told by them.
const SKINS: Array = [["1c1a0e", "423c1c", "6e6228", "9e8c3c", "ccb862"], ["0e1a18", "203e38", "3a6458", "609076", "9cbc98"], ["1e1612", "443026", "705040", "9c7860", "c8a88a"]]
const SCALES: Array = [["181410", "3a2e20", "645036", "947c56", "c8b088"], ["12161a", "2a343a", "4c5a5c", "768684", "a8b8b0"], ["1a0f10", "40221e", "6e3e30", "9c6448", "cc986c"]]
const DEAD: Array = [["161620", "36384a", "5e6274", "8a909a", "bcc2c2"], ["161a10", "363e28", "606a46", "8e986a", "c0c698"], ["0e1a1e", "22444a", "407272", "6ca296", "a6cebc"]]
const FURS: Array = [["1c1210", "38241c", "5c3e2c", "866044", "b48c66"], ["1a1c22", "363a44", "5a606a", "888e94", "bcc0be"], ["100e14", "201c26", "342e3a", "524a56", "7a707a"]]
const COATS: Array = [["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["12201c", "24403a", "3c625a", "5e8a7c", "8eb4a2"], ["221a10", "46361e", "725a30", "a08248", "ccae70"]]
const KINDS: int = 4             # how many colourings of each trade there are
const CHIEF: Array[String] = ["1a1420", "6b2f22", "a34d2e", "cf7a45", "6b2f22", "a34d2e", "cf7a45", "3a2c3f", "5b4159", "83637c", "5a4d3a", "d8c9a0", "525b68", "a9b4bf", "6b4a2f", "ffd23f"]

static var _image: Image
static var _texture: ImageTexture
static var _rows: Dictionary = {}
static var _fixed: int = 0        # the first rows belong to the enemies and are never given away


static func texture() -> ImageTexture:
	if _texture == null:
		_image = Image.create_empty(16, ROWS * STRIPS, false, Image.FORMAT_RGBA8)
		_texture = ImageTexture.create_from_image(_image)
		for kind: String in MONSTERS:
			if kind == "chieftain":
				_store(kind, CHIEF)
				continue
			var m: Array = MONSTERS[kind]
			_store(kind, strip(m[0], m[1], m[2], m[3], m[4], m[5]))
			if kind in ["warlord", "overlord", "chief", "brood_mother", "black_dragon"]:
				continue
			for i: int in KINDS - 1:
				var beast: bool = kind in ["warg", "warg_rider"]
				var skin: Array = m[0] if kind == "hobgoblin" and i == 0 else SCALES[i] if kind in ["hatchling", "drake"] else DEAD[i] if kind.begins_with("drowned") else m[0] if kind == "spitter" else SKINS[i]
				_store("%s#%d" % [kind, i + 1], strip(skin, m[1], FURS[i] if beast else COATS[i] if kind in ["goblin", "spearman", "shieldbearer", "hobgoblin"] else m[2], m[3], m[4], m[5]))
		_fixed = _rows.size()
	return _texture


## The colours of one particular enemy. who: anything that stays the same for it.
static func foe_row(kind: String, who: int) -> int:
	var i: int = posmod(who * 5 + who / 4, KINDS)
	var key: String = "%s#%d" % [kind, i]
	return row_for(key if i > 0 and _rows.has(key) else kind)


## The 48 materials in the order tools/art/mats.py numbers them.
static func strip(skin: Array, hair: Array, cloth: Array, under: Array, accent: Array, glow: Array) -> Array:
	return [INK] + skin + hair + cloth + under + accent + LEATHER + STEEL + GOLD + glow + BLOOD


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
	if key.begins_with("drowned"):
		colors = colors.slice(0, 26) + WET + TARNISH + colors.slice(36)
	var row: int = _rows.size()
	if row >= ROWS:                    # a very long account: reuse the oldest hero rows
		row = _fixed + posmod(hash(key), ROWS - _fixed)
	_rows[key] = row
	for i: int in colors.size():
		_image.set_pixel(i % 16, row * STRIPS + i / 16, Color(str(colors[i])))
	_texture.update(_image)
	return row
