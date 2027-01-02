class_name StarLook extends RefCounted
## What somebody of the finely made kind wears and looks like, as numbers: one byte each in a fixed order, written as a short text that can be
## copied and pasted, like Dna. It is kept in HeroData.visual["wardrobe"], and only pictures read it: no rule of a fight or of the base does.
## New fields go at the END and nothing is ever taken out, or old texts would mean something else.

const MARK: String = "FW1-"
const AT: String = "res://assets/star/"
## [name, page, words, kind, choices]. slide: 128 is the middle of everybody. pick: one of the choices. color: one of a list of colours.
const FIELDS: Array = [
	["hair", "Hair", "Style", "pick", ["fringe", "shag", "wolf", "tied", "long", "bob", "parted", "cropped", "swept", "rounded", "queue", "flicked"]], ["hair_color", "Hair", "Colour", "color", "HAIRS"], ["tips", "Hair", "Tips", "color", "HAIRS"],
	["skin", "Face", "Skin", "color", "SKINS"], ["eyes", "Face", "Eyes", "color", "EYES"],
	["jaw_wide", "Face", "Jaw", "slide"], ["jaw_long", "Face", "Length of face", "slide"], ["chin_sharp", "Face", "Chin", "slide"], ["cheek_lean", "Face", "Cheeks", "slide"], ["face_slim", "Face", "Width", "slide"],
	["eye_big", "Face", "Size of eyes", "slide"], ["eye_narrow", "Face", "Lids", "slide"], ["eye_tilt", "Face", "Slant", "slide"], ["eye_apart", "Face", "Distance", "slide"], ["eye_high", "Face", "Height of eyes", "slide"],
	["brow_high", "Face", "Brow height", "slide"], ["brow_tilt", "Face", "Brow slant", "slide"], ["nose_long", "Face", "Nose", "slide"], ["nose_high", "Face", "Bridge", "slide"], ["mouth_wide", "Face", "Mouth", "slide"], ["mouth_high", "Face", "Height of mouth", "slide"],
	["top", "Outfit", "Top", "pick", ["coat", "vest"]], ["tails", "Outfit", "Coat tails", "pick", ["none", "long"]], ["cape", "Outfit", "Cape", "pick", ["none", "half"]], ["shoulders", "Outfit", "Shoulder armour", "pick", ["none", "left", "right", "both"]],
	["bracers", "Outfit", "Bracers", "pick", ["none", "left", "right", "both"]], ["harness", "Outfit", "Strap and stone", "pick", ["none", "worn"]], ["knees", "Outfit", "Leg plates", "pick", ["none", "worn"]], ["gloves", "Outfit", "Gloves", "pick", ["none", "worn"]], ["belt", "Outfit", "Belt", "pick", ["none", "worn"]],
	["main", "Dyes", "Main cloth", "color", "CLOTHS"], ["second", "Dyes", "Borders", "color", "CLOTHS"], ["lining", "Dyes", "Lining", "color", "CLOTHS"], ["leather", "Dyes", "Leather", "color", "LEATHERS"],
	["metal", "Dyes", "Trim", "color", "METALS"], ["under", "Dyes", "Shirt, trousers", "color", "CLOTHS"], ["steel", "Dyes", "Plates", "color", "METALS"], ["finish", "Dyes", "Cloth", "pick", ["wool", "satin", "silk"]],
	["sword", "Extras", "Sword", "pick", ["vigil", "ember", "reed"]], ["glow", "Extras", "Stone and runes", "color", "GLOWS"], ["ears", "Extras", "Earrings", "pick", ["none", "drops"]], ["circlet", "Extras", "Circlet", "pick", ["none", "worn"]], ["patch", "Extras", "Eyepatch", "pick", ["none", "worn"]],
	["kind", "Face", "Kind of face", "pick", ["classic", "cool", "fierce", "gentle", "mature"]],          # a whole face to start from, see KINDS in tools/hero/face.py. New fields come last, so that older texts still read
	["body", "", "", "pick", ["man", "woman"]],          # belongs to who they are, so no page offers it
	["beard", "Face", "Beard", "pick", ["none", "stubble", "tache", "goatee", "short", "full"]], ["years", "Face", "Years", "pick", ["young", "grown", "old"]], ["skin_mark", "Face", "On the skin", "pick", ["nothing", "freckles", "burn"]],
	["grey", "", "", "pick", ["0", "1", "2", "3", "4"]],          # what life took, see Toll. No page offers it either
	["folk", "Outfit", "From home", "pick", ["none", "robe", "kimono", "barong", "norse", "deel", "linen", "plaid", "toga", "poncho", "kaftan"]],          # what is worn where they come from, instead of a coat or a vest. See FOLK and tools/hero/folkwear.py
	["headgear", "Outfit", "On the head", "pick", Worn.HEADS], ["plates", "Outfit", "Kind of plates", "pick", Worn.PLATES], ["token", "Outfit", "Ornament", "pick", Worn.TOKENS],          # carved things from home, see Worn
]
## What somebody in clothes from home still wears of the rest. Those clothes are whole: they bring their own sleeves, and whatever would lie inside of them is left out.
const FOLK: Dictionary = {
	"robe": ["under", "trousers", "boots", "shoulders", "cape", "gloves"],
	"kimono": ["boots", "shoulders", "cape", "gloves"],
	"barong": ["trousers", "boots", "shoulders", "cape", "gloves"],
	"norse": ["under", "trousers", "boots", "sleeves", "bracers", "belt", "gloves"],
	"deel": ["under", "trousers", "boots", "shoulders", "cape", "gloves"],
	"linen": ["cape"],
	"plaid": ["under", "trousers", "boots", "belt", "gloves"],
	"toga": [],
	"poncho": ["belt"],
	"kaftan": ["under", "boots", "shoulders", "gloves"],
}
const FOLK_PARTS: Dictionary = {"robe": ["folk_robe", "folk_robe_sleeve_l", "folk_robe_sleeve_r"], "kimono": ["folk_kimono", "folk_kimono_sleeve_l", "folk_kimono_sleeve_r", "folk_kimono_legs"], "barong": ["folk_barong", "folk_barong_wrap", "skin_chest"], "norse": ["folk_norse", "folk_norse_fur"],
	"deel": ["folk_deel"], "linen": ["folk_linen", "folk_linen_feet", "skin_legs", "skin_chest", "skin_arms"],
	"plaid": ["folk_plaid", "folk_plaid_cloak"], "toga": ["folk_toga", "folk_toga_drape", "folk_toga_feet", "skin_legs", "skin_chest", "skin_arms"],
	"poncho": ["folk_poncho", "folk_poncho_legs", "folk_poncho_feet", "skin_legs", "skin_chest", "skin_arms"], "kaftan": ["folk_kaftan", "folk_kaftan_legs"]}
const HAIRS: Array = ["17161d", "2a2530", "3d2a22", "6b452c", "a8743c", "dcb878", "ece6da", "b9c2d6", "8a1f2a", "c4523a", "26335f", "4a6fb4", "2f6a68", "5b3a82", "c98aa8", "6c7a4a"]
const SKINS: Array = ["ffffff", "fff0e2", "f6dcc4", "e6bf9c", "c99672", "9c6a4e", "734a3a"]
const EYES: Array = ["5a9be0", "3fae9c", "6fb04a", "d9a23a", "a8623a", "c63a42", "9a6ad8", "8c98a8", "3a3a46", "e88ab0"]
const CLOTHS: Array = ["2b3350", "1d1c24", "4a4a55", "8c8f9c", "e6e0d4", "cfc3a8", "7a1f2b", "a8402c", "c98a3a", "5a4030", "4c5a38", "24463c", "2f6f78", "4a78b0", "4c3470", "8c4a78"]
const LEATHERS: Array = ["3a2c28", "1e1b20", "5c3a26", "84593a", "6a6258", "4a2024"]
const METALS: Array = ["cda467", "b8c0cc", "6c7486", "3a3c48", "c08468", "e4d8b8", "8a5a34"]
const GLOWS: Array = ["58d8ff", "ff5a3c", "ffc65a", "7cf08a", "b47cff", "ff7ac0", "f4f4ff"]
const DYES: Array[String] = ["main", "second", "lining", "leather", "metal", "under", "glow", "steel"]          # in the order in which a corner of the clothes names them
const EASY: Array[String] = ["angry", "sad", "wide", "smile", "grim"]           # faces the lighter copy can make
const FEELS: Dictionary = {"smile": "smile", "angry": "angry", "sad": "sad", "wide_half": "wide", "blink_half": "blink", "grim": "grim"}          # what a portrait asks for, see FigureStage
const OPENS: Array[String] = ["open", "joy", "angry", "wide"]          # the faces with parted lips. With any other the teeth are not drawn: they would come through lips that somebody has higher or lower
## Whole outfits to begin from. Only what they name changes, so a face stays the face it was.
const SETS: Dictionary = {
	"Vanguard": {"top": 0, "tails": 1, "cape": 1, "shoulders": 1, "bracers": 2, "harness": 1, "knees": 1, "gloves": 1, "belt": 1, "main": 11, "second": 1, "lining": 8, "leather": 0, "metal": 4, "under": 2, "steel": 3, "finish": 0, "sword": 0, "glow": 2, "ears": 1, "circlet": 0, "patch": 0, "folk": 0, "headgear": 0, "plates": 0, "token": 0},
	"Ashen": {"top": 0, "tails": 1, "cape": 0, "shoulders": 3, "bracers": 3, "harness": 0, "knees": 1, "gloves": 1, "belt": 1, "main": 1, "second": 6, "lining": 7, "leather": 1, "metal": 1, "under": 1, "steel": 3, "finish": 1, "sword": 1, "glow": 1, "ears": 0, "circlet": 0, "patch": 1, "folk": 0, "headgear": 0, "plates": 0, "token": 0},
	"Dawn": {"top": 0, "tails": 1, "cape": 1, "shoulders": 3, "bracers": 3, "harness": 1, "knees": 1, "gloves": 1, "belt": 1, "main": 4, "second": 13, "lining": 12, "leather": 3, "metal": 0, "under": 3, "steel": 5, "finish": 2, "sword": 0, "glow": 2, "ears": 1, "circlet": 1, "patch": 0, "folk": 0, "headgear": 0, "plates": 0, "token": 0},
	"Wayfarer": {"top": 1, "tails": 0, "cape": 0, "shoulders": 0, "bracers": 2, "harness": 1, "knees": 0, "gloves": 1, "belt": 1, "main": 10, "second": 5, "lining": 8, "leather": 2, "metal": 6, "under": 11, "steel": 2, "finish": 0, "sword": 2, "glow": 3, "ears": 0, "circlet": 0, "patch": 0, "folk": 0, "headgear": 0, "plates": 0, "token": 0},
	"Masque": {"top": 1, "tails": 1, "cape": 1, "shoulders": 0, "bracers": 0, "harness": 0, "knees": 0, "gloves": 1, "belt": 1, "main": 14, "second": 1, "lining": 15, "leather": 1, "metal": 4, "under": 1, "steel": 1, "finish": 2, "sword": 2, "glow": 4, "ears": 1, "circlet": 1, "patch": 0, "folk": 0, "headgear": 0, "plates": 0, "token": 0},
}

static var _place: Dictionary = {}


static func place(field: String) -> int:
	if _place.is_empty():
		var made: Dictionary = {}
		for i: int in FIELDS.size():
			made[FIELDS[i][0]] = i
		_place = made
	return _place.get(field, -1)


## Where the models and pictures of this body are.
static func home(d: PackedByteArray) -> String:
	return AT + ("her/" if hers(d) else "")


static func hers(d: PackedByteArray) -> bool:
	return not d.is_empty() and pick(d, "body") == "woman"


static func plain() -> PackedByteArray:
	var d: PackedByteArray = []
	for f: Array in FIELDS:
		d.append(128 if f[3] == "slide" else 0)
	d[place("hair")] = 2
	d[place("hair_color")] = 1
	d[place("tips")] = 4
	return dressed(d, SETS["Vanguard"])


static func list_of(field: String) -> Array:
	match FIELDS[place(field)][3]:
		"pick": return FIELDS[place(field)][4]
		"color": return {"HAIRS": HAIRS, "SKINS": SKINS, "EYES": EYES, "CLOTHS": CLOTHS, "LEATHERS": LEATHERS, "METALS": METALS, "GLOWS": GLOWS}[FIELDS[place(field)][4]]
	return []


static func pick(d: PackedByteArray, field: String) -> String:
	var all: Array = list_of(field)
	return all[d[place(field)] % all.size()]


static func color(d: PackedByteArray, field: String) -> Color:
	var c: Color = Color(pick(d, field))
	var grey: int = int(d[place("grey")]) if field in ["hair_color", "tips"] else 0
	return Palettes.ashen(c, grey) if grey > 0 else c


static func slide(d: PackedByteArray, field: String) -> float:
	return clampf((d[place(field)] - 128) / 127.0, -1.0, 1.0)


static func put(d: PackedByteArray, field: String, v: int) -> void:
	d[place(field)] = clampi(v, 0, 255)


## The same person in these clothes.
static func dressed(d: PackedByteArray, outfit: Dictionary) -> PackedByteArray:
	var out: PackedByteArray = d.duplicate()
	for f: String in outfit:
		put(out, f, outfit[f])
	return out


## Only the clothes of a look, as an outfit that anybody can put on.
static func outfit_of(d: PackedByteArray) -> Dictionary:
	var out: Dictionary = {}
	for i: int in FIELDS.size():
		if FIELDS[i][1] in ["Outfit", "Dyes", "Extras"]:
			out[FIELDS[i][0]] = int(d[i])
	return out


static func text(d: PackedByteArray) -> String:
	var all: PackedByteArray = d.duplicate()
	all.append(_check(d))
	return MARK + Marshalls.raw_to_base64(all).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


## Empty when it is not one.
static func read(t: String) -> PackedByteArray:
	t = t.strip_edges()
	if not t.begins_with(MARK) or t.length() > 200:
		return []
	t = t.trim_prefix(MARK)
	for c: String in t:
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "-" or c == "_"):
			return []
	if t.length() % 4 == 1 or t.length() < 8:
		return []
	var d: PackedByteArray = Marshalls.base64_to_raw(t.replace("-", "+").replace("_", "/") + "=".repeat((4 - t.length() % 4) % 4))
	if d.size() < 2 or d.size() > FIELDS.size() + 1:
		return []
	var sum: int = d[d.size() - 1]
	d.resize(d.size() - 1)
	if _check(d) != sum:
		return []
	var base: PackedByteArray = plain()          # a text from before there were more fields
	for i: int in range(d.size(), FIELDS.size()):
		d.append(base[i])
	for i: int in FIELDS.size():
		if FIELDS[i][3] != "slide" and d[i] >= list_of(FIELDS[i][0]).size():
			return []
	return d


static func _check(d: PackedByteArray) -> int:
	var sum: int = 7
	for b: int in d:
		sum = (sum * 31 + b) & 0xff
	return sum


## Who can be made this way: whoever has the body of a man or of a woman. Not asked of hero_layers, which asks this.
static func fits(visual: Dictionary) -> bool:
	if not visual.has("body") or not visual.has("head") or not ResourceLoader.exists(AT + "star.glb"):
		return false
	return LiveFigures.kind_of([str(visual["body"]), str(visual["head"])] as Array[String]) in ["man", "woman"]


## The name their layers carry for LiveFigures.
static func layer_of(visual: Dictionary) -> String:
	return "star_her" if hers(of(visual)) else "star"


static func has(visual: Dictionary) -> bool:
	return fits(visual)


## What somebody looks like now: what was chosen for them, or, when nothing was, what they were born to. star: their rank.
## grey: 0 to 4, see Toll. From 2 on there are lines in their face as well.
static func aged(d: PackedByteArray, grey: int) -> PackedByteArray:
	put(d, "grey", clampi(grey, 0, 4))
	if grey >= 2:
		put(d, "years", maxi(int(d[place("years")]), 1 if grey < 4 else 2))
	return d


static func of(visual: Dictionary, star: int = 1) -> PackedByteArray:
	var chosen: PackedByteArray = read(str(visual.get("wardrobe", "")))
	if chosen.is_empty():
		return born(visual, star)
	put(chosen, "body", int(ModularSpriteAssembler.SLIGHT_HEADS.has(visual.get("head", ""))))          # a pasted look changes nobody's body
	return chosen


## The face and hair their genes give, and clothes that go by their trade (the weapon), their rank and what they have on. Nothing is kept:
## the same visual and rank give the same look in every run. A promotion adds to it and repaints nothing.
static func born(visual: Dictionary, star: int = 1) -> PackedByteArray:
	var out: PackedByteArray = plain()
	if visual.is_empty():
		return out
	var g: PackedByteArray = Dna.of(visual)
	put(out, "body", int(ModularSpriteAssembler.SLIGHT_HEADS.has(visual.get("head", ""))))
	for w: Array in [["jaw_wide", "jaw", 0.6], ["jaw_long", "long", 0.6], ["chin_sharp", "chin_wide", -0.5], ["cheek_lean", "cheek_full", -0.6], ["face_slim", "wide", -0.6], ["eye_big", "eyes", 0.5], ["eye_narrow", "eyes_open", -0.5], ["eye_tilt", "tilt", 0.6],
			["eye_apart", "gap", 0.5], ["brow_high", "brow", 0.5], ["brow_tilt", "brow_tilt", 0.5], ["nose_long", "nose", 0.5], ["nose_high", "nose_out", 0.5], ["mouth_wide", "mouth", 0.5], ["mouth_high", "mouth_high", 0.5]]:
		put(out, w[0], 128 + roundi(127.0 * clampf(Dna.slide(g, w[1]) * float(w[2]), -1.0, 1.0)))
	put(out, "kind", int(g[Dna.place("seed")]) % list_of("kind").size())          # which of the whole faces. By the seed of their face alone, so that a haircut makes nobody else of them
	var cut: String = Dna.pick(g, "hair")
	put(out, "hair", (list_of("hair") as Array).find({"crop": "fringe", "spiky": "shag", "shag": "shag", "open": "parted", "curtains": "parted", "swept": "parted", "undercut": "parted", "receding": "parted", "curly": "shag", "pony": "tied", "bun": "tied", "topknot": "tied",
		"braid": "tied", "half": "tied", "long": "long", "waves": "long", "hime": "long", "bob": "bob", "lob": "bob"}.get(cut, "wolf")))
	if int(visual.get("cuts", 1)) >= 2 and CUTS.has(cut):          # called since there were more cuts. Whoever is older keeps the one they have
		var of_these: Array = CUTS[cut]
		var by: float = DeterministicStream.derive(FaceGenes.seed_of(visual), "WEARING", 2).randf01()
		put(out, "hair", (list_of("hair") as Array).find(of_these[mini(int(by * of_these.size()), of_these.size() - 1)]))
	var hair: int = {"black": 0, "brown": 2, "red": 9, "blond": 5, "white": 6, "violet": 13}[Dna.pick(g, "hair_color")]
	var more: DeterministicStream = DeterministicStream.derive(FaceGenes.seed_of(visual), "WEARING", 1)
	hair = _one(SHADES[hair], more.randf01())
	if Dna.much(g, "age") > 0.78 and not hair in [6, 7]:          # grey comes with the years, for some all over and for others at the ends
		if more.randf01() < 0.5:
			hair = 7
	put(out, "hair_color", hair)
	put(out, "tips", {0: 1, 1: 7, 10: 0, 2: 3, 3: 4, 4: 5, 9: 4, 8: 9, 5: 6, 6: 7, 7: 6, 13: 14, 14: 13}[hair] if more.randf01() < 0.6 else hair)
	if hers(out):                          # whatever the genes say, a grown woman: no large eyes in a short round face, see HERS in tools/hero/face.py
		for w: Array in GROWN:
			out[place(w[0])] = clampi(out[place(w[0])], w[1], w[2])
	put(out, "skin", [6, 5, 4, 3, 2, 0][int(Dna.pick(g, "skin")) - 1])
	put(out, "eyes", {"brown": 4, "dark": 8, "amber": 3, "olive": 2, "blue": 0, "grey": 7, "black": 8, "gold": 3}[Dna.pick(g, "iris")])
	put(out, "beard", 0 if hers(out) else maxi(0, list_of("beard").find(Dna.pick(g, "beard"))))
	var old: float = Dna.much(g, "age")
	put(out, "years", 2 if old > 0.8 else 1 if old > 0.3 else 0)
	put(out, "skin_mark", maxi(0, ["", "mark_freckles", "mark_burn"].find(str(visual.get("mark", "")))))
	put(out, "folk", maxi(0, list_of("folk").find(str(visual.get("folk", "none")))))          # written down when they came, see Peoples.wears. Whoever came before has none
	for f: String in ["headgear", "plates", "token"]:
		put(out, f, maxi(0, list_of(f).find(str(visual.get(f, "none")))))
	out = dressed(out, _clothes(visual, clampi(star, 1, 7), hers(out), cut in ["hood", "bandana", "bald"]))
	if pick(out, "folk") in ["barong", "linen", "toga"]:          # pale cloth, and the colour they have always worn is in what goes round their hips
		if not out[place("main")] in [4, 5]:
			put(out, "second", out[place("main")])
		elif out[place("second")] in [4, 5]:
			put(out, "second", 11)
		put(out, "main", 4)
	return out


# which cuts go by one name among the genes, for those born since there are twelve. A name that is not here keeps the one above
const CUTS: Dictionary = {"crop": ["fringe", "cropped"], "spiky": ["shag", "cropped"], "shag": ["shag", "flicked", "wolf"], "wolf": ["wolf", "flicked"], "curly": ["shag", "rounded"],
	"open": ["parted", "swept"], "curtains": ["parted", "flicked"], "swept": ["swept", "parted"], "undercut": ["swept", "cropped"], "receding": ["swept", "cropped"],
	"pony": ["tied", "queue"], "bun": ["tied", "queue"], "topknot": ["tied", "swept"], "braid": ["tied", "queue"], "half": ["tied", "queue", "long"],
	"long": ["long", "queue", "flicked"], "waves": ["long", "flicked"], "hime": ["long", "rounded"], "bob": ["bob", "rounded"], "lob": ["bob", "rounded", "flicked"]}
# the colours that go by one name among the genes
const SHADES: Dictionary = {0: [0, 1, 0, 1, 10], 2: [2, 3, 2, 4], 9: [9, 8], 5: [5, 4, 5], 6: [6, 7], 13: [13, 14]}
# [field, least, most] for her
const GROWN: Array = [["eye_big", 0, 116], ["jaw_long", 142, 255], ["cheek_lean", 134, 255], ["eye_narrow", 124, 255]]
# what a weapon says about the trade: [sword of theirs, how likely a strap and stone, how likely gloves, how likely a single arm is the left one]
const TRADES: Dictionary = {"sword": [0, 0.3, 0.4, 0.5], "greatsword": [1, 0.3, 0.8, 0.5], "sabre": [2, 0.4, 0.6, 0.5], "knife": [2, 0.7, 0.5, 0.5], "spear": [0, 0.3, 0.5, 0.5],
	"fork": [2, 0.5, 0.3, 0.5], "axe": [1, 0.4, 0.8, 0.5], "pick": [1, 0.7, 0.9, 0.5], "hammer": [1, 0.5, 0.9, 0.5], "bow": [2, 0.9, 0.7, 1.0], "crossbow": [1, 0.9, 0.7, 1.0],
	"staff": [0, 0.3, 0.1, 0.5], "wand": [0, 0.2, 0.2, 0.5], "wraps": [1, 0.1, 0.2, 0.5], "flask": [0, 0.9, 0.4, 0.5], "club": [1, 0.4, 0.7, 0.5], "standard": [0, 0.5, 0.8, 0.5]}
## Where in CLOTHS the dyes of each cloth of data/worlds.json are, so that somebody keeps the colour they have always worn.
const WORLD_CLOTHS: Array = [[0, 13], [6, 7], [11, 10], [2, 3, 1], [8, 9], [14, 15], [5, 4, 9], [12, 11]]
const BORDERS: Array = [1, 2, 3, 4, 5, 8, 9, 6, 11]
const LININGS: Array = [1, 6, 7, 8, 12, 14, 15, 5, 11]
const UNDERS: Array = [1, 2, 5, 9, 4, 10, 3]


## covered: their genes say no hair to be seen, and there are no hats here: any of four short cuts, or they would all have the same one.
static func _clothes(visual: Dictionary, star: int, her: bool, covered: bool) -> Dictionary:
	var rng: DeterministicStream = DeterministicStream.derive(FaceGenes.seed_of(visual), "WEARING", 0)
	var r: PackedFloat32Array = []          # all thrown before any is used, so that rank and clothes move nothing else
	for i: int in 20:
		r.append(rng.randf01())
	var body: String = str(visual.get("body", "body_tunic")).trim_prefix("body_")
	var trade: Array = TRADES.get(str(visual.get("main", "")).trim_prefix("main_"), TRADES["sword"])
	var armoured: bool = body in ["leather", "mail", "plate"]
	var metal_worn: bool = body in ["mail", "plate"]
	var coat: bool = body in ["coat", "robe", "mail", "plate"] or body == "tunic" and r[0] < 0.35 or body == "leather" and r[0] < 0.5
	var side: int = 1 if r[1] < float(trade[3]) else 2          # left or right, see the choices of "shoulders" and "bracers"
	var worn: Callable = func(yes: bool) -> int: return 1 if yes else 0
	var shoulders: int = 3 if body == "plate" or star >= 5 else side if body == "mail" or body == "leather" and star >= 2 or star >= 3 else 0
	var bracers: int = 3 if armoured or star >= 4 else side if star >= 2 or trade[3] == 1.0 else 0
	var main: int = _one(WORLD_CLOTHS[posmod(int(visual.get("cloth", 0)), WORLD_CLOTHS.size())], r[2])
	var second: int = _one(BORDERS.filter(func(c: int) -> bool: return c != main), r[3])
	# iron, then steel and bronze, then bright metal: rank can be read from across a field
	var metal: int = _one([2, 3, 6] if star <= 2 else [1, 6, 4] if star == 3 else [1, 4, 0] if star <= 5 else [0, 5], r[4])
	var magic: bool = str(visual.get("main", "")) in ["main_staff", "main_wand"]
	var glow: int = _one([0, 3, 4, 5] if magic else [2, 1, 6], r[5])
	var steel: int = _one([2, 3] if star <= 2 else [1, 2] if star <= 4 else [1, 5], r[6])
	if main in [0, 13] or second in [0, 13]:          # no blue with gold: it looked borrowed
		metal = 1 if metal in [0, 5] else metal
		steel = 1 if steel == 5 else steel
		glow = 6 if glow == 2 else glow
	var out: Dictionary = {"top": 0 if coat else 1, "tails": worn.call(body == "robe" or coat and (r[7] < 0.5 or star >= 4)), "cape": worn.call(star >= 4),
		"shoulders": shoulders, "bracers": bracers, "harness": worn.call(body == "leather" or r[8] < float(trade[1])),
		"knees": worn.call(metal_worn or body == "leather" and star >= 3), "gloves": worn.call(r[9] < float(trade[2])), "belt": worn.call(body != "robe" or r[10] < 0.5),
		"main": main, "second": second, "lining": _one(LININGS, r[11]), "leather": _one(range(LEATHERS.size()), r[12]), "metal": metal,
		"under": _one(UNDERS, r[13]), "steel": steel, "finish": 2 if star >= 6 else 1 if star >= 4 else 0,
		"sword": trade[0] if r[14] < 0.75 else _one([0, 1, 2], r[15]), "glow": glow,
		"ears": worn.call(r[16] < (0.45 if her else 0.15)), "circlet": worn.call(star >= 5 and r[17] < 0.6), "patch": worn.call(str(visual.get("mark", "")) == "mark_patch")}
	if covered:
		out["hair"] = _one([0, 1, 2, 6], r[18])
	return out


static func _one(of_these: Array, by: float) -> int:
	return of_these[mini(int(by * of_these.size()), of_these.size() - 1)]


## Anybody at all. amount below 1: somebody near to this one.
static func shaken(d: PackedByteArray, amount: float, rng: RandomNumberGenerator) -> PackedByteArray:
	var out: PackedByteArray = d.duplicate()
	for i: int in FIELDS.size():
		if FIELDS[i][3] == "slide":
			out[i] = clampi(roundi(lerpf(d[i], 128 + rng.randfn(0.0, 42.0), amount)), 20, 236)
		elif not FIELDS[i][0] in ["body", "grey"] and rng.randf() < amount:
			out[i] = rng.randi() % list_of(FIELDS[i][0]).size()
	return out


## The pieces of the model that somebody is made of.
static func pieces(d: PackedByteArray) -> Array[String]:
	if pick(d, "folk") != "none":
		return _from_home(d)
	var out: Array[String] = ["face", "white", "iris", "lash", "line", "brow", "mouth", "cap", "skin_neck", "hair_" + pick(d, "hair"), "wear_under", "wear_trousers", "wear_boots", "wear_sleeve_l", "wear_sleeve_r", "wear_" + pick(d, "top")]
	if pick(d, "top") == "coat": out.append("wear_collar")
	if pick(d, "tails") == "long": out.append("wear_tails")
	if pick(d, "cape") == "half": out.append("wear_cape")
	for side: String in ["left", "right"]:
		if pick(d, "shoulders") in [side, "both"] and pick(d, "plates") == "none": out.append("wear_shoulder_" + side[0])
		if pick(d, "bracers") in [side, "both"]: out.append("wear_bracer_" + side[0])
	for one: String in ["harness", "knees", "belt"]:
		if pick(d, one) == "worn": out.append("wear_" + one)
	out.append("wear_gloves" if pick(d, "gloves") == "worn" else "skin_hands")
	if pick(d, "ears") == "drops": out.append("wear_earrings")
	if pick(d, "circlet") == "worn" and pick(d, "headgear") == "none": out.append("wear_circlet")
	if pick(d, "patch") == "worn": out.append("wear_eyepatch")
	out.append_array(Worn.pieces(d))
	return out


static func _from_home(d: PackedByteArray) -> Array[String]:
	var plain_look: PackedByteArray = d.duplicate()
	put(plain_look, "folk", 0)
	put(plain_look, "top", 1)          # no collar
	var with: Array = FOLK[pick(d, "folk")]
	if not with.has("gloves"): put(plain_look, "gloves", 0)          # or they would have no hands
	var out: Array[String] = pieces(plain_look).filter(func(p: String) -> bool:
		if p == "wear_vest" or not p.begins_with("wear_") or p in ["wear_earrings", "wear_circlet", "wear_eyepatch"]:
			return p != "wear_vest"
		return with.any(func(w: String) -> bool: return p.begins_with("wear_" + w.trim_suffix("s"))))
	if not "shoulders" in with:
		out = out.filter(func(p: String) -> bool: return not Worn.bone_of(p).begins_with("upperarm_"))
	out.append_array(FOLK_PARTS[pick(d, "folk")])
	return out


## Where the clothes from home of this body are: files of their own, so that the rest need not know them.
static func folk_file(her: bool, light: bool) -> String:
	return AT + ("her/" if her else "") + ("folk_light.glb" if light else "folk.glb")


## What a colour turns to where no light falls: deeper, and towards the violet of the evening.
static func shade(c: Color) -> Color:
	return Color(c.r * 0.50 + 0.01, c.g * 0.40 + 0.005, c.b * 0.62 + 0.03)


## Dyes and the rest, for any of the shaders of render/star.
static func dye(m: ShaderMaterial, d: PackedByteArray) -> void:
	var lit: PackedColorArray = []
	var dark: PackedColorArray = []
	for f: String in DYES:
		lit.append(color(d, f))
		dark.append(shade(color(d, f)) if f != "glow" else color(d, f))
	m.set_shader_parameter("dye", lit)
	m.set_shader_parameter("dye_dark", dark)
	var silk: float = [0.12, 0.45, 0.95][d[place("finish")] % 3]
	m.set_shader_parameter("sheen", PackedFloat32Array([silk, silk * 0.8, 0.9, 0.0, 0.0, 0.08, 0.0, 0.0]))


## Beard, lines and marks, for the two shaders that draw a face.
static func signs(m: ShaderMaterial, d: PackedByteArray) -> void:
	m.set_shader_parameter("signs", load(AT + "signs.png"))
	m.set_shader_parameter("signs2", load(AT + "signs2.png"))
	m.set_shader_parameter("beard", Vector3.ZERO if hers(d) else {"none": Vector3.ZERO, "stubble": Vector3(0.24, 0.24, 0.24), "tache": Vector3(0, 1, 0), "goatee": Vector3(0, 1, 1), "short": Vector3(0.8, 0.85, 0.85), "full": Vector3.ONE}[pick(d, "beard")])
	m.set_shader_parameter("years", Vector3({"young": 0.0, "grown": 0.38, "old": 0.9}[pick(d, "years")] * (0.75 if hers(d) else 1.0), float(pick(d, "skin_mark") == "freckles"), float(pick(d, "skin_mark") == "burn") * 0.85))
	m.set_shader_parameter("beard_color", color(d, "hair_color").darkened(0.35))


# ------------------------------------------------------------------ the lighter copy, for fights and the base

## Swords of these kinds show the chosen one. Everything else is carried as what it is, or nobody could tell what somebody fights with.
const SWORDS: Array[String] = ["main_sword", "main_sabre", "main_greatsword"]


## The look written into a "cut" of LiveFigures.cut_of, without the marks that Carriage.cut puts after it.
static func code_of(cut: String) -> String:
	return cut.get_slice("!", 1).get_slice(LiveFace.FIRST, 0) if cut.contains("!") else ""


## What a life has left on them, as Carriage.marks names it.
static func marks_of(cut: String) -> PackedStringArray:
	return cut.get_slice("!", 1).get_slice(LiveFace.FIRST, 1).split(",", false) if cut.contains("!") else PackedStringArray()


## What to sew, as names for LiveFigures: the first one carries the look itself. Only a head in the layers: somebody in bed.
## Nothing is made for hats: nobody of this kind wears a helmet or a hood yet, their own hair shows.
static func to_sew(layers: Array[String], code: String, feel: String, man: LiveFigures.Kind, marks: PackedStringArray = []) -> Array[String]:
	var out: Array[String] = []
	var whole: bool = layers.any(func(l: String) -> bool: return l.begins_with("body_"))
	var head: bool = layers.any(func(l: String) -> bool: return l.begins_with("head_"))
	if whole or head:
		out.assign(pieces(_look(code)))
		if not whole:
			out.assign(out.filter(func(p: String) -> bool: return not (p.begins_with("wear_") and not p in ["wear_earrings", "wear_circlet", "wear_eyepatch"]) and p != "skin_hands" and not p.begins_with("skin_chest") and not p.begins_with("folk_") and not (p.begins_with("worn:") and Worn.bone_of(p) != "head")))
		if not feel in OPENS and feel != "":          # with no face sewn in, the shader opens and shuts it, see star_feel
			out.erase("mouth")
		out[0] = "face:%s:%s" % [code, feel]
	for l: String in layers:
		var plain: String = l.trim_suffix("_slim")
		if plain.begins_with("hat_"):
			continue
		if SWORDS.has(plain):
			out.append("main_star_" + pick(_look(code), "sword") + ("_great" if plain == "main_greatsword" else ""))
		elif plain.begins_with("main_") or plain.begins_with("off_"):
			for p: String in LiveFigures.PIECES.get(plain, [plain]):
				if man.pieces.has(p):
					out.append("other:" + p if not p.begins_with("main_") else "main_other:" + p)
	if whole:
		for m: String in marks:          # last, so that linen goes over the clothes and a ribbon finds the weapon
			out.append("mark_" + m)
	return out


static func _look(code: String) -> PackedByteArray:
	var d: PackedByteArray = read(code)
	return d if not d.is_empty() else plain()


## The corners of each of those pieces: faces with their sliders moved, sleeves in the colour of the shirt under a vest, and what the others carry.
static func own(k: LiveFigures.Kind, man: LiveFigures.Kind, names: Array[String]) -> Dictionary:
	var out: Dictionary = {}
	var with: PackedStringArray = names[0].split(":")
	var d: PackedByteArray = _look(with[1] if with.size() > 1 else "")
	var vest: bool = pick(d, "top") == "vest" and pick(d, "folk") == "none"          # what comes from home and has no sleeves of its own wears those of the coat
	var head: String = pick(d, "headgear")
	for p: String in names:
		if p.begins_with("mark_"):
			continue                     # made by LiveMarks, once the rest is there to go round
		elif p.begins_with("worn:"):
			out[p] = Worn.sewn(k, p, Worn.under(k, names, p))
		elif head != "none" and (p.begins_with("hair_") or p == "cap") and Worn.here():
			out[p] = Worn.pressed(k, k.pieces[p], head)
		elif p.begins_with("main_star_"):
			var blade: Array = (k.pieces["wear_sword_" + p.get_slice("_", 2)] as Array)
			out[p] = broader(k, blade)
		elif p.contains("other:"):
			out[p] = _borrowed(man, k, p.get_slice(":", 1))
			if p.begins_with("main_") and not ["bow", "crossbow", "wraps", "flask"].any(func(w: String) -> bool: return p.contains(w)):
				out[p] = broader(k, out[p])
		else:
			var plain: String = p.get_slice(":", 0)
			var a: Array = k.pieces[plain]
			if k.shapes.has(plain) and not (k.shapes[plain] as Dictionary).is_empty():
				a = _moved(a, k.shapes[plain], d, with[2] if with.size() > 2 else "")
				if plain == "mouth" and with.size() > 2 and with[2] in OPENS:          # sewn open: it stays
					a[Mesh.ARRAY_CUSTOM1] = null
			elif plain.begins_with("wear_sleeve") and vest:
				a = a.duplicate()
				var c: PackedColorArray = (a[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
				for i: int in c.size():
					if c[i].r * 16.0 < 3.0:
						c[i].r = 5.5 / 16.0
				a[Mesh.ARRAY_COLOR] = c
			out[p] = a
	return out


const BROADER: float = 1.32           # across the blade
const THICKER: float = 1.18          # and through it


## A weapon drawn for a portrait is a line from above. Past the hand it is made broader, never longer: reach is a matter of the rules.
static func broader(k: LiveFigures.Kind, a: Array) -> Array:
	var bind: int = LiveMarks._bone(k, "hand_r")
	var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	if bind < 0 or at.size() < 8:
		return a
	var hand: Vector3 = k.skin.get_bind_pose(bind).affine_inverse().origin
	var mid: Vector3 = Vector3.ZERO
	for v: Vector3 in at:
		mid += v
	mid /= at.size()
	var far: Vector3 = Vector3.ZERO
	for v: Vector3 in at:                    # the way it is long: to the corner farthest from its middle
		if (v - mid).length_squared() > far.length_squared():
			far = v - mid
	var along: Vector3 = far.normalized()
	var flat: Vector3 = Vector3.ZERO
	for v: Vector3 in at:
		var off: Vector3 = (v - mid) - along * (v - mid).dot(along)
		if off.length_squared() > flat.length_squared():
			flat = off
	if flat.length() < 0.004:
		return a
	flat = flat.normalized()
	var thin: Vector3 = along.cross(flat).normalized()
	# the line it is broadened from goes through the hand, or the grip would wander out of the fist
	for i: int in at.size():
		var off: Vector3 = at[i] - hand
		var much: float = smoothstep(0.07, 0.20, absf(off.dot(along)))
		at[i] += flat * off.dot(flat) * (BROADER - 1.0) * much + thin * off.dot(thin) * (THICKER - 1.0) * much
	a = a.duplicate()
	a[Mesh.ARRAY_VERTEX] = at
	return a


static func _moved(a: Array, by: Dictionary, d: PackedByteArray, feel: String) -> Array:
	var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	for shape: String in by:
		var much: float = float(shape == "kind_" + pick(d, "kind")) if shape.begins_with("kind_") else float(feel == "blink" and shape == "shut_" + pick(d, "kind")) if shape.begins_with("shut_") else slide(d, shape) if place(shape) >= 0 else 1.0 if shape == feel and shape != "" else 0.0
		if absf(much) > 0.004:
			var to: PackedVector3Array = by[shape]
			for i: int in at.size():
				at[i] += to[i] * much
	a = a.duplicate()
	a[Mesh.ARRAY_VERTEX] = at
	var lids: String = "shut_" + pick(d, "kind")
	if by.has(lids) and a[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array:          # how far each corner goes when they blink
		var down: PackedFloat32Array = (a[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).duplicate()
		var more: PackedVector3Array = by[lids]
		for i: int in more.size():
			down[i * 3] += more[i].x
			down[i * 3 + 1] += more[i].y
			down[i * 3 + 2] += more[i].z
		a[Mesh.ARRAY_CUSTOM0] = down
	return a


## A piece of the other people, in the dyes of this one. Ramps of theirs: 2 wood, 3 to 5 cloth, 6 leather, 7 steel, 8 gold, 9 and more light.
static func _borrowed(man: LiveFigures.Kind, k: LiveFigures.Kind, p: String) -> Array:
	var a: Array = (man.pieces[p] as Array).duplicate()
	var c: PackedColorArray = (a[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	var uv: PackedVector2Array = PackedVector2Array()
	for i: int in c.size():
		var ramp: int = roundi(c[i].r * 16.0)
		var to: int = {1: 5, 2: 3, 3: 0, 4: 1, 5: 2, 6: 3, 7: 7, 8: 4}.get(ramp, 6 if ramp > 8 else 3)
		c[i] = Color((to + 0.5) / 16.0, (to + 0.5) / 16.0, 0.5 / 16.0, c[i].a)
		uv.append(Vector2(-1, -1))
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = null
	a[Mesh.ARRAY_CUSTOM1] = null
	var bones: PackedInt32Array = (a[Mesh.ARRAY_BONES] as PackedInt32Array).duplicate()
	var to_mine: Dictionary = {}
	for i: int in bones.size():
		if not to_mine.has(bones[i]):
			to_mine[bones[i]] = 0
			for j: int in k.skin.get_bind_count():
				if k.skin.get_bind_name(j) == man.skin.get_bind_name(bones[i]):
					to_mine[bones[i]] = j
		bones[i] = to_mine[bones[i]]
	# The finely made stand on longer legs: everything above the feet is some 5 cm higher at rest than on the others, and what is left
	# where it was hangs that far under the hand. So each corner is carried from where its bone was to where that bone is now.
	var from: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var carried: Dictionary = {}
	for i: int in bones.size():
		if not carried.has(from[i]):
			carried[from[i]] = k.skin.get_bind_pose(bones[i]).affine_inverse() * man.skin.get_bind_pose(from[i])
	var each: int = bones.size() / at.size()
	for i: int in at.size():
		var moved: Vector3 = Vector3.ZERO
		var all: float = 0.0
		for j: int in each:
			var w: float = weights[i * each + j]
			if w > 0.0:
				moved += (carried[from[i * each + j]] as Transform3D) * at[i] * w
				all += w
		if all > 0.0:
			at[i] = moved / all
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_BONES] = bones
	if p.begins_with("wraps") or p == "satchel" or p == "quiver" or p == "arrow" or not man.palms.has("r") or not k.palms.has("r"):
		return a
	var side: String = "l" if p in ["main_bow", "off_sabre"] else "r"          # her hand is smaller than his: what lay in his has to go into hers
	var bind: int = LiveMarks._bone(k, "hand_" + side)
	if p.begins_with("off_") and p != "off_sabre" or bind < 0:
		return a
	var his: Hands.Palm = man.palms[side]
	var hers: Hands.Palm = k.palms[side]
	var rest: Transform3D = k.skin.get_bind_pose(bind).affine_inverse()
	return LiveFigures._carried(k, a, "hand_" + side, rest * Hands.into_fist(hers, his.at, his.along) * rest.affine_inverse())


## The colours of one look on the materials of the lighter copy.
static func paint(skin: ShaderMaterial, ink: ShaderMaterial, code: String) -> void:
	var d: PackedByteArray = _look(code)
	dye(skin, d)
	skin.set_shader_parameter("clothes", load(home(d) + "small_wear.png"))
	if pick(d, "folk") != "none":
		skin.set_shader_parameter("clothes_home", load(home(d) + "folk_small.png"))
	skin.set_shader_parameter("face_art", load(home(d) + "small_face.png"))
	skin.set_shader_parameter("hair", color(d, "hair_color"))
	skin.set_shader_parameter("tips", color(d, "tips"))
	skin.set_shader_parameter("skin", color(d, "skin"))
	skin.set_shader_parameter("eye", color(d, "eyes"))
	signs(skin, d)
	ink.set_shader_parameter("dye_dark", skin.get_shader_parameter("dye_dark"))
	ink.set_shader_parameter("hair", color(d, "hair_color"))
