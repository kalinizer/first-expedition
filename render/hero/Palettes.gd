class_name Palettes extends RefCounted
## The colours of every person. The document asks for a 16 colour strip each; the richer art uses three strips a person
## (48 materials, see tools/art/mats.py), stacked in one texture, which is what lets a whole crowd share a single draw call.

const ROWS: int = 176
const STRIPS: int = 3
const INK: String = "0e0b14"
const BLOOD: Array = ["8a1420", "4a0a14"]
const LEATHER: Array = ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"]
## What straps, vests and boots are made of. One brown for everybody made a squad look like one person five times.
const LEATHERS: Array = [LEATHER, ["120f16", "241f29", "3a333e", "574d57", "80747a"], ["24161a", "4a2e24", "7a5234", "a87c4e", "d2ae7c"],
	["1c1014", "38201f", "573230", "7c4e46", "a87c6a"], ["181a1e", "30322f", "504f45", "77725f", "a59d84"]]
const STEEL: Array = ["20243a", "4c5570", "7f8ba5", "b7c4d6", "eef6ff"]
const GOLD: Array = ["4a3020", "7a5530", "b08a4a", "e0bc6c", "fdeab0"]
const BLUE: Array = ["1f4fae", "3f8ce8", "6cc0ff", "b4e4ff", "f6fdff"]
const FIRE: Array = ["7a1c14", "d8481c", "ffa032", "ffd678", "fffbe0"]
const GREEN: Array = ["0c2a1c", "1c6a44", "46c078", "9cf0ac", "eafff0"]
const VIOLET: Array = ["3a1f78", "7a48d8", "ae86ff", "d9c4ff", "fbf6ff"]
const ICE: Array = ["1c3c5c", "3f7fae", "7cc4e6", "bfeaf8", "f6feff"]
## The people and beasts of the snow have one coat each: it is what somebody looks for in a gust.
const WINTER: Array[String] = ["stray", "rimewolf", "icemoth", "driftworm", "driftstag", "whitehart", "frosttusk", "hallstatue", "castellan", "whitebow", "windcaller", "lamplighter", "rimeguard", "icemason", "skater"]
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
	"overlord": [["1c1418", "40302e", "6a5048", "947466", "c0a08a"], ["100e14", "28242c", "4a444e", "7a727a", "b0a8a8"], ["0e0c14", "1c1a26", "302c3c", "4c4658", "706a7e"], ["1f1218", "3b2224", "61392e", "9a8a78", "d9cdbf"], ["240812", "4c0e1c", "801824", "b42c2c", "dc584a"], FIRE],
	"drowned": [["1a2226", "3c4a4a", "66777a", "93a3a0", "c2ccc4"], ["10161a", "202c30", "38484a", "566868", "809090"], ["0e181c", "1c3036", "2f4c52", "4c6e70", "7a9a96"], ["161c1c", "303a36", "4e5a50", "78826e", "aab096"], ["18201c", "2e4038", "4a6650", "748e66", "a4b884"], GREEN],
	"drowned_bow": [["1a2226", "3c4a4a", "66777a", "93a3a0", "c2ccc4"], ["10161a", "202c30", "38484a", "566868", "809090"], ["0e181c", "1c3036", "2f4c52", "4c6e70", "7a9a96"], ["161c1c", "303a36", "4e5a50", "78826e", "aab096"], ["18201c", "2e4038", "4a6650", "748e66", "a4b884"], GREEN],
	"drowned_guard": [["1a2226", "3c4a4a", "66777a", "93a3a0", "c2ccc4"], ["10161a", "202c30", "38484a", "566868", "809090"], ["12161c", "242c36", "3e4854", "5e6c78", "8c9aa4"], ["161c1c", "303a36", "4e5a50", "78826e", "aab096"], ["18201c", "2e4038", "4a6650", "748e66", "a4b884"], GREEN],
	"ringer": [["1a2226", "3c4a4a", "66777a", "93a3a0", "c2ccc4"], ["10161a", "202c30", "38484a", "566868", "809090"], ["0e1014", "1e2228", "343a42", "525a62", "7e868c"], ["161c1c", "303a36", "4e5a50", "78826e", "aab096"], ["18201c", "2e4038", "4a6650", "748e66", "a4b884"], GREEN],
	"harbourmaster": [["1a2226", "3c4a4a", "66777a", "93a3a0", "c2ccc4"], ["10161a", "202c30", "38484a", "566868", "809090"], ["10141c", "20283a", "36425c", "56667e", "8496a6"], ["161c1c", "303a36", "4e5a50", "78826e", "aab096"], ["18201c", "2e4038", "4a6650", "748e66", "a4b884"], GREEN],
	"hatchling": [["1c1410", "46301c", "7a5428", "b0843c", "dcb868"], ["1a0c0c", "3e1a16", "6c2e20", "a04c2c", "d07c44"], ["200e12", "481c22", "762f30", "a85046", "d88468"], ["2a2016", "5a4a2c", "8e7a4c", "c0ae7a", "ece2b8"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"drake": [["1a100e", "3e2220", "6c3a2e", "a05c40", "cc8c60"], ["1a0c0c", "3e1a16", "6c2e20", "a04c2c", "d07c44"], ["200e12", "481c22", "762f30", "a85046", "d88468"], ["2a2016", "5a4a2c", "8e7a4c", "c0ae7a", "ece2b8"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"egg": [["241c18", "5a4a3c", "94806a", "c8b698", "f0e6cc"], ["1a0c0c", "3e1a16", "6c2e20", "a04c2c", "d07c44"], ["200e12", "481c22", "762f30", "a85046", "d88468"], ["2a2016", "5a4a2c", "8e7a4c", "c0ae7a", "ece2b8"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"warden": [["1c1210", "4a2e22", "8a5a3e", "b98058", "deb08a"], ["100c0c", "241c1a", "40322c", "64524a", "907c70"], ["1e0e0e", "42201a", "703626", "9c5434", "c88452"], ["1a1614", "3a302a", "5e5044", "8c7c6a", "c0b09a"], ["2a1a0c", "5a3a14", "94641e", "c8963a", "ecc86e"], FIRE],
	"shellspear": [["1c1210", "4a2e22", "8a5a3e", "b98058", "deb08a"], ["100c0c", "241c1a", "40322c", "64524a", "907c70"], ["14100e", "302622", "52423a", "7c665a", "aa9484"], ["1a1614", "3a302a", "5e5044", "8c7c6a", "c0b09a"], ["2a1a0c", "5a3a14", "94641e", "c8963a", "ecc86e"], FIRE],
	"dragon": [["14121a", "302e3a", "565262", "827c8c", "b4acb8"], ["100a0c", "2c1618", "54282a", "88443c", "bc7058"], ["14080c", "34121a", "5e2028", "8e3638", "bc5c50"], ["1c1612", "42342a", "6e5a44", "a08a68", "d2c09a"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"stray": [["1c130e", "3a281c", "6b4a30", "94704a", "c4a27a"], ["140e0c", "2a1d16", "4c3524", "6e5038", "94724e"], ["1c130e", "3a281c", "6b4a30", "94704a", "c4a27a"], ["3a2c20", "6e583e", "a89070", "d0bd9c", "efe4cc"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"rimewolf": [["2a3040", "505c74", "808ea4", "b0bcca", "dce4ec"], ["222838", "3e485e", "66748c", "96a4b6", "c4ced8"], ["323a4c", "5a6880", "8898ae", "b8c4d2", "e2e8ee"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], ICE],
	"icemoth": [["343244", "625e78", "9a94a8", "ccc6d0", "f0ecee"], ["241c2c", "443650", "6c587a", "9a84a4", "ccbacc"], ["2e3450", "545e88", "8892b8", "bcc4dc", "e6eaf4"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], FIRE],
	"driftworm": [["3a2c3c", "6e566a", "a48898", "d0b8c0", "f0e0e0"], ["242438", "444660", "6c7090", "a0a4bc", "d0d2de"], ["0e1626", "1c2c46", "304a6a", "507296", "86a6c2"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["3a0f1c", "701c2c", "a82c3c", "dc5a5a", "f49a8a"], ICE],
	"driftstag": [["241e26", "4a3e48", "786870", "a8969a", "d6c8c6"], ["1a1014", "2f1c20", "4a2f2c", "6d4a3c", "9a7056"], ["0e1626", "1c2c46", "304a6a", "507296", "86a6c2"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], ICE],
	"whitehart": [["4a4e64", "8088a0", "b4bccc", "dce2ea", "fafcff"], ["5a6076", "8c94a8", "bcc4d0", "e0e4ea", "ffffff"], ["0e1626", "1c2c46", "304a6a", "507296", "86a6c2"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], ICE],
	"frosttusk": [["1c2434", "38465e", "5c6e88", "8a9cb0", "bccad4"], ["1c3c5c", "3f7fae", "7cc4e6", "bfeaf8", "f6feff"], ["0e1626", "1c2c46", "304a6a", "507296", "86a6c2"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], ICE],
	"hallstatue": [["20405c", "44789c", "7cb0cc", "b4dae8", "e8f8fc"], ["18304a", "305878", "5488a8", "88b4cc", "c0dce8"], ["0e1626", "1c2c46", "304a6a", "507296", "86a6c2"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["2a0f1c", "521a28", "86282f", "b8443a", "e0705a"], ICE],
	"castellan": [["20405c", "44789c", "7cb0cc", "b4dae8", "e8f8fc"], ["18304a", "305878", "5488a8", "88b4cc", "c0dce8"], ["120e1c", "28203a", "443656", "6a5678", "9c86a0"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["3a3440", "74687a", "ac9ca4", "d6c8c8", "f4eae6"], ICE],
	"whitebow": [["2c2a3a", "5c5870", "948ea0", "c4bcc4", "ece4e6"], ["20222e", "42465a", "6c7288", "9ca2b2", "ccd0d8"], ["5a6680", "8c9ab0", "bccad6", "e2eaf0", "ffffff"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["0e1626", "1c2c46", "304a6a", "507296", "86a6c2"], ICE],
	"windcaller": [["2c2a3a", "5c5870", "948ea0", "c4bcc4", "ece4e6"], ["707a90", "a0aabc", "c8d0dc", "e6eaf0", "ffffff"], ["1a1c3a", "30345e", "4e5688", "7c86b0", "b0b8d4"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["1c3c5c", "3f7fae", "7cc4e6", "bfeaf8", "f6feff"], ICE],
	"lamplighter": [["2c2a3a", "5c5870", "948ea0", "c4bcc4", "ece4e6"], ["16141c", "2a2632", "443e4e", "6a6272", "9a92a0"], ["1e1a24", "38323e", "5a525c", "847a80", "b4aaaa"], ["2a2430", "4c4450", "766c74", "a49a9c", "d2caca"], ["3a2410", "7a4a18", "bc7c28", "ecb048", "fcdc8c"], FIRE],
	"rimeguard": [["2c2a3a", "5c5870", "948ea0", "c4bcc4", "ece4e6"], ["20222e", "42465a", "6c7288", "9ca2b2", "ccd0d8"], ["1c3048", "385c80", "6090b4", "9cc4da", "d6ecf4"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["1c3c5c", "3f7fae", "7cc4e6", "bfeaf8", "f6feff"], ICE],
	"icemason": [["2c2430", "6a5058", "a8848a", "d4b4b0", "f0dcd4"], ["5a6076", "8c94a8", "bcc4d0", "e0e4ea", "ffffff"], ["1e2836", "3a4a60", "62748c", "94a4b6", "c8d2da"], ["2a2430", "4c4450", "766c74", "a49a9c", "d2caca"], ["1c3c5c", "3f7fae", "7cc4e6", "bfeaf8", "f6feff"], ICE],
	"skater": [["2c2a3a", "5c5870", "948ea0", "c4bcc4", "ece4e6"], ["16141c", "2a2632", "443e4e", "6a6272", "9a92a0"], ["2a1424", "541e3a", "8a2c50", "bc4c6c", "e48896"], ["46546c", "7c90ac", "b4c6d8", "dfeaf2", "fbfdff"], ["0e1626", "1c2c46", "304a6a", "507296", "86a6c2"], ICE],
}
## Other skins and coats for the same trade. The first of each kind keeps the colours above, so a trade can still be told by them.
const PEOPLE_OF: Array[String] = ["drowned", "drowned_bow", "drowned_guard", "ringer", "warden", "shellspear"]      # people keep a person's skin
const SCALES: Array = [["141a14", "2e3c26", "50663a", "7c9450", "b0c478"], ["181420", "382c44", "5c4668", "886c8c", "b49cb0"], ["201814", "4c3c30", "7c664e", "ac9470", "dcc8a0"]]
const SKINS: Array = [["1c1a0e", "423c1c", "6e6228", "9e8c3c", "ccb862"], ["0e1a18", "203e38", "3a6458", "609076", "9cbc98"], ["1e1612", "443026", "705040", "9c7860", "c8a88a"]]
const FURS: Array = [["1c1210", "38241c", "5c3e2c", "866044", "b48c66"], ["1a1c22", "363a44", "5a606a", "888e94", "bcc0be"], ["100e14", "201c26", "342e3a", "524a56", "7a707a"]]
const COATS: Array = [["1a1318", "33262a", "52403a", "76604c", "a08a64"], ["12201c", "24403a", "3c625a", "5e8a7c", "8eb4a2"], ["221a10", "46361e", "725a30", "a08248", "ccae70"]]
const KINDS: int = 4             # how many colourings of each trade there are
const CHIEF: Array[String] = ["1a1420", "6b2f22", "a34d2e", "cf7a45", "6b2f22", "a34d2e", "cf7a45", "3a2c3f", "5b4159", "83637c", "5a4d3a", "d8c9a0", "525b68", "a9b4bf", "6b4a2f", "ffd23f"]

## On the field somebody is fifty pixels tall. The colours of the portraits are so dark there that everybody is a black shape on light ground,
## so the dark steps are lifted: no darker than this, 0 to 255 as the eye weighs it. Who was darker than somebody else still is.
## Cloth, what is under it, hair and leather. Skin, steel, gold and light are bright enough, and the deepest step stays ink.
const FLOOR: Array[float] = [0.0, 62.0, 96.0, 134.0, 172.0]
const KEEP: float = 0.38                # how much of the old darkness is kept below that
const LIFTED: Array[int] = [1, 2, 3, 4, 5]      # hair, cloth, under, accent, leather, in the order of strip()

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
			if kind in ["warlord", "overlord", "chief", "harbourmaster", "dragon"] or kind in WINTER:
				continue
			for i: int in KINDS - 1:
				var beast: bool = kind in ["warg", "warg_rider"]
				var skin: Array = m[0] if kind == "hobgoblin" and i == 0 or kind in PEOPLE_OF or kind == "egg" else SCALES[i] if kind in ["hatchling", "drake"] else SKINS[i]
				_store("%s#%d" % [kind, i + 1], strip(skin, m[1], FURS[i] if beast else COATS[i] if kind in ["drowned", "drowned_bow", "warden", "goblin", "spearman", "shieldbearer", "hobgoblin"] else m[2], m[3], m[4], m[5]))
		_fixed = _rows.size()
	return _texture


## The colours of one particular enemy. who: anything that stays the same for it.
static func foe_row(kind: String, who: int) -> int:
	var i: int = posmod(who * 5 + who / 4, KINDS)
	var key: String = "%s#%d" % [kind, i]
	return row_for(key if i > 0 and _rows.has(key) else kind)


## The 48 materials in the order tools/art/mats.py numbers them.
static func strip(skin: Array, hair: Array, cloth: Array, under: Array, accent: Array, glow: Array, leather: Array = LEATHER) -> Array:
	return [INK] + skin + hair + cloth + under + accent + leather + STEEL + GOLD + glow + BLOOD


static func row_for(key: String) -> int:
	texture()
	return int(_rows.get(key, 0))


## grey: 0 to 4, see Toll.
static func hero_row(visual: Dictionary, grey: int = 0) -> int:
	texture()
	var key: String = "%s/%s/%s/%s/%s" % [visual["skin"], visual["hair"], visual["cloth"], visual["trim"], visual["body"]] + ("" if grey == 0 else "/g%d" % grey)
	if _rows.has(key):
		return _rows[key]
	var t: Dictionary = Tables.table("worlds")
	var trim: Dictionary = t["trims"][int(visual["trim"])]
	return _store(key, strip(t["skins"][int(visual["skin"])], greyed(t["hairs"][int(visual["hair"])], grey), t["cloths"][int(visual["cloth"])],
		trim["under"], trim["accent"], BLUE, LEATHERS[leather_of(visual)]))


## A hair colour with so much grey in it. Dark stays darker than light: it goes ashen, not white.
static func greyed(hair: Array, grey: int) -> Array:
	if grey == 0:
		return hair
	return hair.map(func(c: String) -> String:
		return "#" + ashen(Color(c), grey).to_html(false))


static func ashen(was: Color, grey: int) -> Color:
	var ash: float = lerpf(was.get_luminance(), 0.78, 0.5)
	return was.lerp(Color(ash, ash * 0.985, ash * 0.97), 0.22 * grey)


## Which leather somebody wears: always the same for the same looks, and one of the three that are furthest from the colours of their clothes.
static func leather_of(visual: Dictionary) -> int:
	var t: Dictionary = Tables.table("worlds")
	var worn: Array[Color] = [lifted(t["cloths"][int(visual["cloth"])][2], 2), lifted(t["trims"][int(visual["trim"])]["under"][2], 2)]
	var far: Array = []
	for i: int in LEATHERS.size():
		var c: Color = lifted(LEATHERS[i][2], 2)
		var least: float = INF
		for w: Color in worn:
			least = minf(least, Vector3(c.r - w.r, c.g - w.g, c.b - w.b).length())
		far.append([-least, i])
	far.sort()
	return far[(int(visual["skin"]) * 2 + int(visual["hair"]) + int(visual["cloth"])) % 3][1]


## One colour as it is on the field.
static func lifted(hex: String, step: int) -> Color:
	var c: Color = Color(hex)
	var light: float = (c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722) * 255.0
	if light >= FLOOR[step] or light < 1.0:
		return c
	var more: float = lerpf(FLOOR[step], light, KEEP) / light
	return Color(minf(1.0, c.r * more), minf(1.0, c.g * more), minf(1.0, c.b * more))


static func _store(key: String, colors: Array) -> int:
	var row: int = _rows.size()
	if row >= ROWS:                    # a very long account: reuse the oldest hero rows
		row = _fixed + posmod(hash(key), ROWS - _fixed)
	_rows[key] = row
	for i: int in colors.size():
		var ramp: int = (i - 1) / 5
		_image.set_pixel(i % 16, row * STRIPS + i / 16, lifted(str(colors[i]), (i - 1) % 5) if i > 0 and ramp in LIFTED and colors.size() > 16 else Color(str(colors[i])))
	_texture.update(_image)
	return row
