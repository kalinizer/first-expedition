class_name PersonLook extends RefCounted
## Who somebody is, in the terms of PersonParts: which shapes and how much, which parts, which colours. Only reads what a save already
## holds (HeroData.visual), so people from old saves get a face as well, and the same person always gets the same one.

## What the muscles do in each mood. Names are the shapes in the library.
const MOODS: Dictionary = {
	"neutral": {"m:eyebrows-down": 0.42, "m:eye-slit": 0.46},
	"happy": {"m:mouth-corner-puller": 0.42, "m:eye-slit": 0.62, "m:eyebrows-up": 0.10},         # a smile is mostly in the eyes: a wide mouth under calm eyes is a mask
	"angry": {"m:eyebrows-down": 1.0, "m:nose-compression": 0.55, "m:mouth-compression": 0.45, "m:eye-slit": 0.25, "m:mouth-depression": 0.35, "m:nose-elevation": 0.35},
	"sad": {"m:eyebrows-inner-up": 1.0, "m:mouth-depression": 0.75, "m:eye-slit": 0.38, "m:mouth-elevation": 0.25},
	"afraid": {"m:eyebrows-inner-up": 0.9, "m:eyebrows-up": 0.55, "m:eye-opened-up": 0.95, "m:mouth-open": 0.22, "m:mouth-retraction": 0.50, "m:neck-platysma": 0.4},
	"exhausted": {"m:eye-slit": 0.95, "m:eyebrows-inner-up": 0.35, "m:mouth-open": 0.10, "m:mouth-depression": 0.40},
	"hurt": {"m:eye-left-closure": 0.92, "m:eye-slit": 0.45, "m:eyebrows-down": 0.75, "m:mouth-retraction": 0.35, "m:mouth-depression": 0.8, "m:mouth-open": 0.14, "m:nose-compression": 0.5},
	"determined": {"m:eyebrows-down": 0.55, "m:mouth-compression": 0.35, "m:eye-slit": 0.34},
}
const BROWS: Dictionary = {"neutral": -0.022, "sad": 0.085, "afraid": 0.075, "exhausted": 0.045, "angry": -0.055, "hurt": -0.03, "determined": -0.03}          # how far the inner end goes up
const NOD: Dictionary = {"sad": 0.10, "exhausted": 0.13, "angry": 0.06, "determined": 0.05, "afraid": -0.05, "hurt": 0.08, "happy": -0.03}
const IRIS: Array[Color] = [Color("5d3a1c"), Color("3a2416"), Color("8a5a22"), Color("5f6b34"), Color("3f5f7d"), Color("6d7d86"), Color("2c1c16"), Color("a4752c")]
const FIXED: Dictionary = {"linen": [Color("d6cbb4"), Color("8d7c70"), Color("efe7d4")], "leather": [Color("6b452e"), Color("38211c"), Color("9a6b46")], "steel": [Color("8b919e"), Color("414656"), Color("e4e8ee")], "fur": [Color("8a7763"), Color("4b3c37"), Color("bda98d")]}

var weights: Dictionary = {}
var parts: Array = []                    # [kind, name]
var colors: Dictionary = {}              # slot -> [lit, dark, glint]
var ink: Color
var iris: Color
var turn: float = 0.45                   # which way the body faces
var head_turn: float = 0.0               # and the head from there
var nod: float = 0.0
var lean: float = 0.0
var gaze: Vector2 = Vector2.ZERO
var small_iris: float = 0.0
var age: float = 0.0
var stubble: float = 0.0
var grown_beard: int = 0                 # short hair painted on the skin: 1 moustache, 2 and the chin, 3 the whole jaw
var scalp: float = 0.0                   # how much of the hair's colour shows on the skin under it, and how far back it starts
var scalp_up: float = 0.0
var mark: String = ""
var mark_side: float = 1.0
var scars: int = 0
var brows: float = 0.0
var pale: float = 0.0
var tired: float = 0.0
var flush: float = 0.0
var seed: float = 0.0


static func of(visual: Dictionary, star: int, mood: String, worn: Dictionary = {}) -> PersonLook:
	return grown(Dna.of(visual), visual, star, mood, worn)


## From genes to a face. Everything a person is born with comes from d; clothes, marks and what life did to them from the rest.
static func grown(d: PackedByteArray, visual: Dictionary, _star: int, mood: String, worn: Dictionary = {}) -> PersonLook:
	var l: PersonLook = PersonLook.new()
	var number: int = FaceGenes.seed_of(visual)
	var rng: DeterministicStream = DeterministicStream.derive(number, "FACE", 22)
	l.seed = float(number % 997)
	var worlds: Dictionary = Tables.table("worlds")
	var skin: Array = _row(worlds["skins"], d[Dna.place("skin")])
	var hair: Array = _row(worlds["hairs"], d[Dna.place("hair_color")])
	var cloth: Array = _row(worlds["cloths"], visual.get("cloth", 0))
	var trim: Dictionary = _row(worlds["trims"], visual.get("trim", 0))
	l.age = Dna.much(d, "age")
	if int(worn.get("years", 0)) > 0 and not visual.has("dna"):
		l.age = maxf(l.age * 0.6, clampf((float(worn["years"]) - 26.0) / 44.0, 0.0, 1.0))
	var toll: float = float(worn.get("toll", 0.0))          # what they went through: lines and grey, never another skull
	l._bones(d)
	l.age = minf(1.0, l.age + toll * 0.35)
	for m: String in MOODS.get(mood, MOODS["neutral"]):
		l.weights[m] = float(MOODS.get(mood, MOODS["neutral"])[m])
	l._pose(d, mood)
	l._dress(visual, d, rng)

	l.colors = FIXED.duplicate()
	l.colors["skin"] = [_c(skin, 2).lerp(_c(skin, 3), 0.45), _c(skin, 1).lerp(_c(skin, 2), 0.25), _c(skin, 3)]          # the figures' own steps, a little lighter
	var grey: float = maxf(smoothstep(0.70, 1.0, l.age) * 0.55, toll * 0.8)
	var ash: Color = Color("b9b4b0")
	l.colors["hair"] = [_c(hair, 2).lerp(ash, grey), _c(hair, 1).lerp(ash * 0.55, grey), _c(hair, 4).lerp(Color("eeeae6"), grey)]
	l.colors["stubble"] = [_c(skin, 2).lerp(_c(hair, 2), 0.55), _c(skin, 1).lerp(_c(hair, 1), 0.55), _c(skin, 3)]
	l.colors["cloth"] = [_c(cloth, 2), _c(cloth, 1), _c(cloth, 3)]
	l.colors["under"] = [_c(trim["under"], 3), _c(trim["under"], 1), _c(trim["under"], 4)]
	l.colors["accent"] = [_c(trim["accent"], 2), _c(trim["accent"], 1), _c(trim["accent"], 3)]
	l.ink = _c(skin, 0).lerp(Color("140c12"), 0.55)
	l.colors["ink"] = [l.ink, l.ink, l.ink]
	l.colors["brow"] = [(l.colors["hair"][0] as Color).lerp(_c(skin, 2), 0.12), (l.colors["hair"][1] as Color).lerp(_c(skin, 1), 0.15), l.colors["hair"][0]]
	l.colors["crease"] = [_c(skin, 1).lerp(_c(skin, 2), 0.62), _c(skin, 1), _c(skin, 1)]
	l.iris = IRIS[d[Dna.place("iris")] % IRIS.size()]
	l.mark = str(visual.get("mark", ""))
	l.mark_side = -1.0 if rng.chance(0.5) else 1.0
	l.scars = int(worn.get("scars", 0))
	if bool(worn.get("bandage", false)):
		l.parts.append(["worn", "bandage"])
	if l.mark == "mark_patch":
		l.parts.append(["worn", "patch"])
	return l


static func _row(rows: Array, i: Variant) -> Variant:
	return rows[posmod(int(i), rows.size())]


static func _c(ramp: Array, i: int) -> Color:
	return Color(str(ramp[i]))


func _pair(name: String, amount: float) -> void:
	weights[name + ("+" if amount > 0.0 else "-")] = absf(amount)


func _bones(d: PackedByteArray) -> void:
	var man: float = Dna.much(d, "man")
	var soft: float = 1.0 - smoothstep(0.15, 0.6, man)          # the same genes show softer on a woman
	var old: float = age * 0.45          # years are drawn more than modelled: a real old skull with drawn eyes in it looks like a mask
	var heavy: float = Dna.slide(d, "heavy")
	var strong: float = Dna.much(d, "strong") * lerpf(1.0, 0.25, soft)
	var kin: Array[float] = [Dna.much(d, "african"), Dna.much(d, "asian"), Dna.much(d, "caucasian")]
	var sum: float = kin[0] + kin[1] + kin[2]
	if sum < 0.01:
		kin = [1.0, 1.0, 1.0]
		sum = 3.0
	var peoples: Array[String] = ["african", "asian", "caucasian"]
	for s: String in ["female", "male"]:
		var ws: float = man if s == "male" else 1.0 - man
		for a: String in ["young", "old"]:
			var wa: float = ws * (old if a == "old" else 1.0 - old)
			for i: int in 3:
				weights["%s/%s/%s" % [peoples[i], s, a]] = wa * kin[i] / sum
			for m: String in ["average", "max"]:
				var wm: float = wa * (strong if m == "max" else 1.0 - strong)
				weights["%s/%s/%s/average" % [s, a, m]] = wm * (1.0 - absf(heavy) * 0.7)
				weights["%s/%s/%s/%s" % [s, a, m, "max" if heavy > 0.0 else "min"]] = wm * absf(heavy) * 0.7
	# What fine features have in common, on top of whatever kind of face it is. A man's differ more from his middle than a woman's
	var grace: float = lerpf(0.75, 1.10, Dna.much(d, "grace"))      # everybody is drawn, so nobody is without it
	var fine: Dictionary = {"eyes": lerpf(0.35, 0.60, soft), "eyes_open": 0.05, "jaw": lerpf(-0.45, -0.15, soft), "wide": -0.22, "fore": -0.30, "neck": -0.25, "nose": -0.36, "nose_wide": -0.45,
		"chin_wide": lerpf(-0.30, -0.10, soft), "cheek_full": 0.34, "chin": -0.42, "lips": 0.22, "mouth": -0.20, "mouth_high": 0.34, "nose_tip": 0.12, "ears": -0.32, "ears_out": -0.35, "long": -0.50}
	# gene, how far it can go, where a woman's middle is, how much of its range a woman uses
	for k: Array in [["long", 0.55, -0.15, 0.8], ["wide", 0.5, -0.10, 0.8], ["fore", 0.5, 0.05, 1.0], ["cheek", 0.9, 0.15, 0.8], ["cheek_full", 0.6, 0.0, 0.8], ["ears", 0.5, -0.1, 1.0], ["ears_out", 0.5, -0.1, 1.0], ["neck", 0.4, -0.40, 0.6],
			["jaw", 0.75, -0.80, 0.55], ["chin", 0.6, -0.20, 0.6], ["chin_wide", 0.5, -0.70, 0.5], ["chin_out", 0.55, 0.05, 0.7], ["eyes", 0.55, 0.45, 0.8], ["eyes_open", 0.45, 0.12, 1.0], ["gap", 0.45, 0.0, 1.0], ["tilt", 0.7, 0.10, 1.0],
			["fold", 0.7, 0.0, 1.0], ["brow", 0.42, 0.06, 1.0], ["brow_tilt", 0.34, 0.0, 1.0], ["nose", 0.6, -0.20, 0.8], ["nose_wide", 0.7, -0.30, 0.7], ["nose_out", 0.6, -0.15, 0.8], ["nose_hump", 0.75, -0.25, 0.6], ["nose_tip", 0.6, 0.15, 1.0],
			["mouth", 0.6, -0.50, 0.6], ["lips", 0.6, 0.10, 1.0], ["mouth_high", 0.4, 0.10, 1.0]]:
		_pair(k[0], Dna.slide(d, k[0]) / Dna.BORN * float(k[1]) * lerpf(1.0, k[3], soft) + float(k[2]) * soft + float(fine.get(k[0], 0.0)) * grace)
	_pair("bags", Dna.slide(d, "bags") * 0.8 + age * 0.8)
	weights["ears_pointed"] = Dna.much(d, "ears_pointed")
	weights["chin_point"] = Dna.much(d, "chin_point") + 0.55 * soft + lerpf(0.25, -0.20, soft) * grace
	var frame: String = Dna.pick(d, "frame")
	if soft > 0.5:
		frame = {"square": "heart", "box": "oval"}.get(frame, frame)
	weights[frame] = Dna.much(d, "frame_much")


func _pose(d: PackedByteArray, mood: String) -> void:
	var way: float = -1.0 if Dna.pick(d, "side") == "right" else 1.0
	turn = -way * 0.62
	head_turn = way * (0.16 + 0.11 * Dna.much(d, "turn"))
	brows = float(BROWS.get(mood, 0.0))
	nod = float(NOD.get(mood, 0.0)) + Dna.slide(d, "nod") * 0.05
	lean = Dna.slide(d, "lean") * 0.05
	gaze = Vector2(way * 0.16, 0.0)
	match mood:
		"sad": gaze = Vector2(-way * 0.10, -0.26)
		"afraid":
			gaze = Vector2(way * 0.34, 0.04)
			small_iris = 0.22
			pale = 0.45
		"exhausted":
			gaze = Vector2(0.0, -0.18)
			tired = 1.0
		"hurt": pale = 0.25
		"angry": flush = 0.5
		"happy": flush = 0.35


func _dress(visual: Dictionary, d: PackedByteArray, rng: DeterministicStream) -> void:
	var lib: PersonParts = PersonParts.get_one()
	var hair: String = Dna.pick(d, "hair")
	if hair in ["hood", "bandana"]:
		parts.append(["hat", hair])
		hair = "under" if hair == "bandana" else "shag"          # a hood is wide enough for a whole head of hair
	if hair != "bald":
		parts.append(["hair", hair])
	scalp = {"bald": 0.0, "undercut": 0.80, "receding": 0.7}.get(hair, 0.94)
	scalp_up = 20.0 if hair == "receding" else 0.0
	parts.append(["brow", Dna.pick(d, "brow_kind")])
	parts.append(["shut" if weights.has("m:eye-left-closure") else "lash", Dna.pick(d, "lash")])
	parts.append(["lid", "low"])
	parts.append(["crease", Dna.pick(d, "crease")])
	parts.append(["mouth", "line"])
	var beard: String = Dna.pick(d, "beard")
	if beard == "stubble":
		stubble = 0.55
	elif beard != "none":
		grown_beard = {"goatee": 2, "short": 3, "full": 3}.get(beard, 0)
		parts.append(["beard", beard])
		stubble = 0.25
	var body: String = str(visual.get("body", "body_tunic")).trim_prefix("body_").trim_suffix("_slim")
	parts.append(["body", body if lib != null and lib.has("body", body) else "tunic"])
	var over: float = rng.randf01()
	if body in ["tunic", "leather", "mail", "rags"] and over < 0.30:
		parts.append(["extra", "scarf"])
	elif body in ["leather", "mail", "tunic"] and over < 0.45:
		parts.append(["extra", "fur"])
	elif body in ["robe", "dress", "vest"] and over < 0.25:
		parts.append(["extra", "mantle"])


## Everything to put on a stage: [{slot, line, arrays}] and the two eyes. Slow, so call it off the main thread.
func made() -> Dictionary:
	var lib: PersonParts = PersonParts.get_one()
	var points: PackedVector3Array = lib.shaped(weights)
	var pieces: Array[Dictionary] = [{"slot": "skin", "line": 1.0, "arrays": lib.skin_arrays(points)}]
	for p: Array in parts:
		var got: Array[Dictionary] = lib.fitted(p[0], p[1], points)
		if p[0] == "brow" and brows != 0.0:
			for piece: Dictionary in got:
				var at: PackedVector3Array = piece["arrays"][Mesh.ARRAY_VERTEX]
				var uv: PackedVector2Array = piece["arrays"][Mesh.ARRAY_TEX_UV]
				for i: int in at.size():
					at[i].y += brows * (0.72 - uv[i].x) if uv[i].x < 0.72 else brows * 0.8 * (0.72 - uv[i].x)
				piece["arrays"][Mesh.ARRAY_VERTEX] = at
		pieces.append_array(got)
	return {"pieces": pieces, "eyes": [lib.eyeball(points, 0), lib.eyeball(points, 1)]}
