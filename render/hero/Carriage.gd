class_name Carriage extends RefCounted
## How somebody carries themselves, and what a life has left on their body: read off who they are, never rolled, and only shown. Nothing in
## core/ asks for it. LiveFigures takes stand and tall through its opts, and the marks as the last part of "cut".

## lean: forward, radians. side: to their left. turn: chest turned away from where they look. chin: head down. arm: weapon arm lowered.
## wide and step: feet further apart sideways and front to back, metres. low: knees bent, metres.
## When a blow lands everybody looks the same; who they are shows afterwards. carry: how much further the blow takes their shoulders round.
## falls: the same forward, or back. hangs: how long they stay out there, up to 1. home: how soon the arms are back on guard, up to 1.
const STANDS: Dictionary = {
	"Reckless":   {"lean": 0.16, "side": 0.00, "turn": 0.30, "chin": -0.12, "arm": 0.35, "wide": 0.06, "step": 0.10, "low": 0.07, "carry": 0.75, "falls": 0.38, "hangs": 0.85, "home": 0.00},
	"Cautious":   {"lean": -0.14, "side": 0.08, "turn": -0.45, "chin": 0.12, "arm": -0.30, "wide": 0.00, "step": 0.04, "low": 0.05, "carry": 0.00, "falls": -0.12, "hangs": 0.00, "home": 0.85},
	"Proud":      {"lean": -0.20, "side": 0.00, "turn": 0.15, "chin": -0.16, "arm": 0.55, "wide": -0.02, "step": -0.19, "low": -0.085, "carry": 0.15, "falls": -0.26, "hangs": 0.75, "home": 0.00},
	"Timid":      {"lean": 0.11, "side": -0.08, "turn": -0.30, "chin": 0.18, "arm": -0.40, "wide": -0.06, "step": -0.13, "low": 0.03, "carry": -0.25, "falls": -0.32, "hangs": 0.00, "home": 1.00},
	"Stoic":      {"lean": -0.08, "side": 0.00, "turn": 0.00, "chin": 0.06, "arm": 0.60, "wide": 0.12, "step": -0.20, "low": -0.075, "carry": 0.00, "falls": 0.00, "hangs": 0.00, "home": 0.45},
	"Protective": {"lean": 0.10, "side": 0.08, "turn": -0.15, "chin": 0.02, "arm": 0.15, "wide": 0.16, "step": -0.03, "low": 0.07, "carry": 0.00, "falls": 0.08, "hangs": 0.00, "home": 0.70},
	"":           {"lean": -0.04, "side": -0.03, "turn": 0.06, "chin": 0.00, "arm": 0.20, "wide": 0.03, "step": -0.09, "low": -0.03, "carry": 0.18, "falls": 0.07, "hangs": 0.20, "home": 0.15}}
const OWN_WAY: float = 0.06
const TALL: Vector2 = Vector2(0.94, 1.07)
const HER_TALL: Vector2 = Vector2(0.985, 1.06)      # her body is smaller to begin with, and below this she would look like a girl
const MARKS: Dictionary = {"weak_grip": "hand", "burn_scars": "arm", "short_breath": "chest", "limp": "leg", "old_scar": "scar"}
const MOST: int = 2                    # more than that and somebody is a mummy, not a person


## The temper that shows: a trait, or the one of the first eight it is a kind of.
static func temper(h: HeroData) -> String:
	for t: String in h.personality_traits:
		var like: String = t if STANDS.has(t) else str(Traits.row(t).get("like", ""))
		if STANDS.has(like):
			return like
	return ""


static func stand(h: HeroData) -> Dictionary:
	var out: Dictionary = (STANDS[temper(h)] as Dictionary).duplicate()
	if not h.visual.is_empty():           # two of a kind are still two people
		var n: int = absi((str(h.visual.get("dna", h.visual.get("face", ""))) + "blow").hash())
		out["carry"] = float(out["carry"]) + OWN_WAY * ((n % 101) / 50.0 - 1.0)
		if float(out["home"]) > 0.0:
			out["home"] = clampf(float(out["home"]) + 2.0 * OWN_WAY * ((n / 101 % 101) / 50.0 - 1.0), 0.05, 1.0)
	return out


## Nobody in a house is exactly as tall as the next.
static func tall(visual: Dictionary) -> float:
	var span: Vector2 = HER_TALL if ModularSpriteAssembler.SLIGHT_HEADS.has(visual.get("head", "")) else TALL
	return lerpf(span.x, span.y, (absi(str(visual.get("dna", visual.get("face", ""))).hash()) % 101) / 100.0) if not visual.is_empty() else 1.0


## What is seen of what never healed, and whose things they carry. At most MOST: a keepsake first, then the latest.
static func marks(h: HeroData) -> Array[String]:
	var out: Array[String] = []
	if h.inherited() and h.weapon.has("owner"):
		out.append("keep")                 # on the weapon
	elif h.armour.has("owner"):
		out.append("band")                 # on the arm
	for i: int in range(h.lasting_marks.size() - 1, -1, -1):
		if out.size() < MOST and MARKS.has(h.lasting_marks[i]):
			out.append(MARKS[h.lasting_marks[i]])
	return out


## Whose weapon or armour it was, or "".
static func keepsake(h: HeroData) -> String:
	return str(h.weapon["owner"]) if h.inherited() and h.weapon.has("owner") else str(h.armour.get("owner", ""))


## The colour that somebody wore, for a strip of cloth and for their grave.
static func colour(visual: Dictionary) -> Color:
	if visual.is_empty():
		return Color("b0443c")
	var trim: Dictionary = Tables.table("worlds")["trims"][int(visual["trim"])]
	return Palettes.lifted(str(trim["accent"][3]), 3)


## The colour of the keepsake: it is written on the thing. What was handed on before that was done is known by its name.
static func keep_colour(h: HeroData) -> Color:
	var thing: Dictionary = h.weapon if h.inherited() and h.weapon.has("owner") else h.armour
	if thing.has("worn_by"):
		return colour(thing["worn_by"])
	var trims: Array = Tables.table("worlds")["trims"]
	return colour({"trim": absi(str(thing.get("owner", "")).hash()) % trims.size()})


const ODD: Array[String] = ["odd_scarf", "odd_roll", "odd_plume", "odd_sash", "odd_sleeve"]


## The one odd thing of theirs, by their face and so for life. "" while they carry something of a dead friend: that is thing enough,
## and both are in the one colour a figure has for such things.
static func odd(h: HeroData) -> String:
	if h.visual.is_empty() or keepsake(h) != "":
		return ""
	return ODD[absi(("odd %s" % str(h.visual.get("dna", h.visual.get("face", "")))).hash()) % ODD.size()]


## A colour that is not in their clothes already, so that it is seen.
static func odd_colour(h: HeroData) -> Color:
	return ODD_DYES[absi(("dye %s" % str(h.visual.get("dna", h.visual.get("face", "")))).hash()) % ODD_DYES.size()]


const ODD_DYES: Array[Color] = [Color("b8402e"), Color("d09a2c"), Color("e4dcc8"), Color("3f8a86"), Color("7f9a3a"), Color("c9693a"), Color("7d5aa0")]


## Haircut, face and marks, in the one word LiveFigures dresses somebody by.
static func cut(h: HeroData) -> String:
	var m: Array[String] = marks(h)
	if int(h.selves.get("patches", 0)) > 0:           # over and above the two of the body: these are only cloth
		m.append("patch%d" % mini(int(h.selves["patches"]), 3))
	if odd(h) != "":
		m.append(odd(h))
	var plain: String = LiveFigures.cut_of(h.visual, h.star_rank, Toll.step(h))
	return plain if m.is_empty() or plain == "" else plain + LiveFace.FIRST + ",".join(m)


## What is on somebody's boots until they are washed.
static func soil(what: String) -> Color:
	return {"mud": Color(0.26, 0.15, 0.055, 0.92), "blood": Color(0.33, 0.006, 0.01, 0.9), "bloody": Color(0.33, 0.006, 0.01, 2.0), "snow": Color(0.80, 0.86, 0.95, 0.90)}.get(what, Color(0, 0, 0, 0))


static func row(h: HeroData) -> int:
	return Palettes.hero_row(h.visual, Toll.step(h))


## Everything about a person that a picture of them needs, for LiveFigures.add.
static func opts(h: HeroData) -> Dictionary:
	var out: Dictionary = {"cut": cut(h), "stand": stand(h), "tall": tall(h.visual)}
	if h.visual.get("left", false):
		out["left"] = true
	var hurts: Dictionary = Wounds.parts_of(h)
	if not hurts.is_empty():
		out["harm"] = hurts
	if keepsake(h) != "":
		out["keep"] = keep_colour(h)
	elif odd(h) != "":
		out["keep"] = odd_colour(h)
	if h.boots != "":
		out["boots"] = soil(h.boots)
	return out
