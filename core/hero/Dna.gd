class_name Dna extends RefCounted
## What somebody looks like, as genes: one number from 0 to 255 each, in a fixed order, written as a short text that can be copied,
## sent to a friend and pasted. 128 is the middle of everybody. The game reads it from HeroData.visual["dna"]; people without one (every
## old save, every ordinary recruit) get theirs worked out from the face seed, so nothing has to be stored for them.
## New genes go at the END of GENES and nothing is ever taken out, or old texts would mean somebody else.

const MARK: String = "FE1-"
## [name, page, words, kind]. slide: from less to more. much: from none to all. pick: one of a list.
const GENES: Array = [
	["african", "Build", "African bones", "much"], ["asian", "Build", "Asian bones", "much"], ["caucasian", "Build", "European bones", "much"], ["man", "Build", "Woman to man", "much"],
	["age", "Build", "Age", "much"], ["heavy", "Build", "Thin to heavy", "slide"], ["strong", "Build", "Muscle", "much"], ["neck", "Build", "Neck", "slide"],
	["frame", "Head", "Shape of face", "pick"], ["frame_much", "Head", "How much of it", "much"], ["long", "Head", "Length", "slide"], ["wide", "Head", "Width", "slide"], ["fore", "Head", "Forehead", "slide"],
	["cheek", "Head", "Cheekbones", "slide"], ["cheek_full", "Head", "Cheeks", "slide"], ["ears", "Head", "Ears", "slide"], ["ears_out", "Head", "Ears stick out", "slide"], ["ears_pointed", "Head", "Pointed ears", "much"],
	["jaw", "Jaw", "Jaw", "slide"], ["chin", "Jaw", "Chin length", "slide"], ["chin_wide", "Jaw", "Chin width", "slide"], ["chin_out", "Jaw", "Chin forward", "slide"], ["chin_point", "Jaw", "Pointed chin", "much"],
	["eyes", "Eyes", "Size", "slide"], ["eyes_open", "Eyes", "Openness", "slide"], ["gap", "Eyes", "Distance", "slide"], ["tilt", "Eyes", "Slant", "slide"], ["fold", "Eyes", "Inner fold", "slide"], ["bags", "Eyes", "Bags", "slide"],
	["iris", "Eyes", "Colour", "pick"], ["crease", "Eyes", "Lid", "pick"], ["lash", "Eyes", "Lashes", "pick"], ["brow_kind", "Eyes", "Brows", "pick"], ["brow", "Eyes", "Brow height", "slide"], ["brow_tilt", "Eyes", "Brow slant", "slide"],
	["nose", "Nose", "Length", "slide"], ["nose_wide", "Nose", "Width", "slide"], ["nose_out", "Nose", "How far out", "slide"], ["nose_hump", "Nose", "Bridge", "slide"], ["nose_tip", "Nose", "Tip", "slide"],
	["mouth", "Mouth", "Width", "slide"], ["lips", "Mouth", "Lips", "slide"], ["mouth_high", "Mouth", "Height", "slide"],
	["hair", "Hair", "Style", "pick"], ["hair_color", "Hair", "Colour", "pick"], ["beard", "Hair", "Beard", "pick"], ["skin", "Build", "Skin", "pick"],
	["side", "Pose", "Which side", "pick"], ["turn", "Pose", "Turn", "much"], ["nod", "Pose", "Nod", "slide"], ["lean", "Pose", "Lean", "slide"], ["seed", "Pose", "Small things", "much"],
	["grace", "Head", "Fine features", "much"],
]
const PICKS: Dictionary = {
	"frame": ["oval", "round", "square", "heart", "box", "diamond"], "crease": ["deep", "near"], "lash": ["fine", "heavy"], "brow_kind": ["thin", "high", "plain", "thick"],
	"iris": ["brown", "dark", "amber", "olive", "blue", "grey", "black", "gold"],
	"hair": ["crop", "shag", "open", "spiky", "long", "half", "pony", "bun", "bald", "bob", "braid", "hood", "curly", "topknot", "undercut", "receding", "bandana", "curtains", "wolf", "swept", "waves", "hime", "lob"],
	"beard": ["none", "stubble", "tache", "goatee", "short", "full"], "side": ["left", "right"], "skin": ["1", "2", "3", "4", "5", "6"], "hair_color": ["black", "brown", "red", "blond", "white", "violet"],
}
## Which head of the sprite sheet goes with a hairstyle, so the figure in the field is the same person.
const BORN: float = 0.6                # how far from the middle nature goes; the rest is for whoever designs a face
const SPRITE: Dictionary = {"crop": "crop", "shag": "crop", "open": "crop", "spiky": "spiky", "long": "long", "half": "long", "pony": "pony", "bun": "bun", "bald": "bald", "bob": "bob", "braid": "braid",
	"hood": "hood", "curly": "curly", "topknot": "topknot", "undercut": "undercut", "receding": "beard", "bandana": "bandana", "curtains": "crop", "wolf": "crop", "swept": "crop", "waves": "long", "hime": "long", "lob": "bob"}

static var _place: Dictionary = {}


static func place(gene: String) -> int:
	if _place.is_empty():
		var made: Dictionary = {}
		for i: int in GENES.size():
			made[GENES[i][0]] = i
		_place = made
	return int(_place.get(gene, -1))


static func plain() -> PackedByteArray:
	var d: PackedByteArray = []
	d.resize(GENES.size())
	for i: int in GENES.size():
		d[i] = 128 if GENES[i][3] == "slide" else 0
	return d


## -1 to 1.
static func slide(d: PackedByteArray, gene: String) -> float:
	return clampf((float(d[place(gene)]) - 128.0) / 127.0, -1.0, 1.0)


## 0 to 1.
static func much(d: PackedByteArray, gene: String) -> float:
	return float(d[place(gene)]) / 255.0


static func pick(d: PackedByteArray, gene: String) -> String:
	var all: Array = PICKS[gene]
	return all[int(d[place(gene)]) % all.size()]


static func put_slide(d: PackedByteArray, gene: String, v: float) -> void:
	d[place(gene)] = clampi(roundi(128.0 + v * 127.0), 1, 255)


static func put_much(d: PackedByteArray, gene: String, v: float) -> void:
	d[place(gene)] = clampi(roundi(v * 255.0), 0, 255)


static func put_pick(d: PackedByteArray, gene: String, name: String) -> void:
	d[place(gene)] = maxi(0, (PICKS[gene] as Array).find(name))


static func text(d: PackedByteArray) -> String:
	var whole: PackedByteArray = d.duplicate()
	whole.append(_check(d))
	return MARK + Marshalls.raw_to_base64(whole).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


## Empty when the text is not DNA, was cut short or mistyped. Shorter texts from older versions are filled up with the middle.
static func read(t: String) -> PackedByteArray:
	t = t.strip_edges()
	if not t.begins_with(MARK) or t.length() > 400:
		return PackedByteArray()
	var b: String = t.substr(MARK.length()).replace("-", "+").replace("_", "/")
	for c: String in b:
		if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/":
			return PackedByteArray()
	if b.length() % 4 == 1:
		return PackedByteArray()
	while b.length() % 4 != 0:
		b += "="
	var got: PackedByteArray = Marshalls.base64_to_raw(b)
	if got.size() < 9 or got.size() > GENES.size() + 1:
		return PackedByteArray()
	var sum: int = got[got.size() - 1]
	got.resize(got.size() - 1)
	if sum != _check(got):
		return PackedByteArray()
	var whole: PackedByteArray = plain()
	for i: int in got.size():
		whole[i] = got[i]
	return whole


static func _check(d: PackedByteArray) -> int:
	var n: int = 17
	for b: int in d:
		n = (n * 31 + b + 7) & 0xffff
	return (n ^ (n >> 8)) & 0xff


## The genes of anybody: written down if somebody designed them, otherwise worked out from their face seed and their people.
static func of(visual: Dictionary) -> PackedByteArray:
	var d: PackedByteArray = read(str(visual.get("dna", ""))) if str(visual.get("dna", "")) != "" else PackedByteArray()
	return d if not d.is_empty() else born(visual)


static func born(visual: Dictionary) -> PackedByteArray:
	var g: Dictionary = FaceGenes.of(visual)
	var rng: DeterministicStream = DeterministicStream.derive(int(g["seed"]), "FACE", 21)
	var worlds: Dictionary = Tables.table("worlds")
	var d: PackedByteArray = plain()
	var skin: int = posmod(int(visual.get("skin", 3)), 6)
	var kin: Dictionary = {}
	for c: Dictionary in worlds["cultures"]:
		if c["id"] == visual.get("people", ""):
			kin = c.get("face", {})
	var slight: bool = g["slight"]
	var bones: Array = kin.get("bones", worlds["bones_by_skin"][skin])
	for i: int in 3:
		put_much(d, ["african", "asian", "caucasian"][i], clampf(float(bones[i]) + rng.range_f(-0.2, 0.2) * float(float(bones[i]) > 0.0), 0.0, 1.0))
	put_much(d, "man", clampf(0.03 + 0.08 * float(g["jaw"]), 0.0, 0.10) if slight else clampf(0.84 + 0.15 * float(g["jaw"]), 0.65, 1.0))
	put_much(d, "age", clampf(float(g["age"]), 0.0, 1.0))
	put_slide(d, "heavy", float(g["build"]))
	put_much(d, "strong", clampf(0.35 + 0.35 * float(g["jaw"]), 0.0, 1.0))
	put_pick(d, "frame", rng.pick(["oval", "oval", "round", "square", "heart", "box", "diamond"]))
	put_much(d, "frame_much", rng.range_f(0.25, 0.75))
	# the features that keep two people apart (FaceGenes.apart), then the ones only a sculpted head has room for
	for k: String in ["long", "jaw", "chin", "cheek", "nose", "nose_wide", "mouth", "lips", "eyes", "gap", "tilt", "brow", "wide", "fore"]:
		put_slide(d, k, (float(g[k]) + float(kin.get(k, 0.0))) * BORN)
	for k: String in ["nose_out", "nose_hump", "nose_tip", "chin_out", "chin_wide", "cheek_full", "eyes_open", "fold", "brow_tilt", "ears", "ears_out", "neck", "mouth_high"]:
		put_slide(d, k, (FaceGenes._bell(rng) * 0.9 + float(kin.get(k, 0.0))) * BORN)
	d[place("iris")] = int(g["iris"]) % 8
	put_pick(d, "crease", "deep" if rng.chance(0.55) else "near")
	put_pick(d, "lash", "heavy" if slight else "fine")
	var thick: float = g["brow_thick"]
	put_pick(d, "brow_kind", "thin" if thick < -0.35 else "high" if thick < -0.05 and slight else "plain" if thick < 0.45 else "thick")
	var head: String = str(visual.get("head", "head_crop")).trim_prefix("head_")
	put_pick(d, "hair", rng.pick({"crop": ["crop", "crop", "shag", "shag", "open"], "long": ["long", "half"], "beard": ["receding"]}.get(head, [head if (PICKS["hair"] as Array).has(head) else "crop"])))
	if (PICKS["hair"] as Array).has(visual.get("cut", "")):          # after the roll above, so everything rolled later stays the same
		put_pick(d, "hair", visual["cut"])
	d[place("hair_color")] = posmod(int(visual.get("hair", 0)), 6)
	d[place("skin")] = skin
	put_pick(d, "beard", {"": "none"}.get(g["beard"], g["beard"]))
	d[place("side")] = 1 if g["flip"] else 0
	put_much(d, "turn", absf(float(g["turn"])) / 0.36)
	put_slide(d, "nod", float(g["nod"]))
	put_slide(d, "lean", float(g["lean"]) / 4.0)
	d[place("seed")] = int(g["seed"]) % 256
	if visual.has("look"):
		Looks.shape(d, visual["look"], slight, elder(visual), DeterministicStream.derive(int(g["seed"]), "LOOK", 0))
	return d


static func elder(visual: Dictionary) -> bool:
	return bool(visual.get("elder", str(visual.get("head", "")) in ["head_beard", "head_bald"]))


## Writes a designed face onto somebody, and what the figure in the field needs to match it.
static func give(visual: Dictionary, d: PackedByteArray) -> void:
	visual["face"] = FaceGenes.seed_of(visual)           # held still, or the marks on their skin would change with their hair
	visual["elder"] = elder(visual)                      # how old they are is not a matter of looks
	visual["dna"] = text(d)
	visual["head"] = "head_" + str(SPRITE[pick(d, "hair")])
	visual["skin"] = int(d[place("skin")]) % 6
	visual["hair"] = int(d[place("hair_color")]) % 6


## Somebody much like this one: every gene moves a little, and now and then a choice changes.
static func near(d: PackedByteArray, amount: float, rng: DeterministicStream) -> PackedByteArray:
	var out: PackedByteArray = d.duplicate()
	for i: int in GENES.size():
		match GENES[i][3]:
			"pick":
				if GENES[i][1] != "Pose" and GENES[i][0] != "skin" and rng.chance(amount * 0.5):
					out[i] = rng.range_i(0, (PICKS[GENES[i][0]] as Array).size() - 1)
			"slide": out[i] = clampi(d[i] + roundi(rng.range_f(-255.0, 255.0) * amount), 1, 255)
			_:
				if GENES[i][1] != "Build" and d[i] > 0:
					out[i] = clampi(d[i] + roundi(rng.range_f(-255.0, 255.0) * amount), 0, 255)
	return out
