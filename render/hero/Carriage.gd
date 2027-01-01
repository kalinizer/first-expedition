class_name Carriage extends RefCounted
## How somebody carries themselves, and what a life has left on their body: read off who they are, never rolled, and only shown. Nothing in
## core/ asks for it. LiveFigures takes stand and tall through its opts, and the marks as the last part of "cut".

## lean: forward, radians. side: to their left. turn: chest turned away from where they look. chin: head down. arm: weapon arm lowered.
## wide and step: feet further apart sideways and front to back, metres. low: knees bent, metres.
const STANDS: Dictionary = {
	"Reckless":   {"lean": 0.16, "side": 0.00, "turn": 0.30, "chin": -0.12, "arm": 0.35, "wide": 0.06, "step": 0.10, "low": 0.07},
	"Cautious":   {"lean": -0.14, "side": 0.08, "turn": -0.45, "chin": 0.12, "arm": -0.30, "wide": 0.00, "step": 0.04, "low": 0.05},
	"Proud":      {"lean": -0.20, "side": 0.00, "turn": 0.15, "chin": -0.16, "arm": 0.55, "wide": -0.02, "step": -0.19, "low": -0.085},
	"Timid":      {"lean": 0.11, "side": -0.08, "turn": -0.30, "chin": 0.18, "arm": -0.40, "wide": -0.06, "step": -0.13, "low": 0.03},
	"Stoic":      {"lean": -0.08, "side": 0.00, "turn": 0.00, "chin": 0.06, "arm": 0.60, "wide": 0.12, "step": -0.20, "low": -0.075},
	"Protective": {"lean": 0.10, "side": 0.08, "turn": -0.15, "chin": 0.02, "arm": 0.15, "wide": 0.16, "step": -0.03, "low": 0.07},
	"":           {"lean": -0.04, "side": -0.03, "turn": 0.06, "chin": 0.00, "arm": 0.20, "wide": 0.03, "step": -0.09, "low": -0.03}}
const TALL: Vector2 = Vector2(0.94, 1.07)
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
	return STANDS[temper(h)]


## Nobody in a house is exactly as tall as the next.
static func tall(visual: Dictionary) -> float:
	return lerpf(TALL.x, TALL.y, (absi(str(visual.get("dna", visual.get("face", ""))).hash()) % 101) / 100.0) if not visual.is_empty() else 1.0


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


## Haircut, face and marks, in the one word LiveFigures dresses somebody by.
static func cut(h: HeroData) -> String:
	var m: Array[String] = marks(h)
	var plain: String = LiveFigures.cut_of(h.visual)
	return plain if m.is_empty() or plain == "" else plain + LiveFace.FIRST + ",".join(m)


## Everything about a person that a picture of them needs, for LiveFigures.add.
static func opts(h: HeroData) -> Dictionary:
	var out: Dictionary = {"cut": cut(h), "stand": stand(h), "tall": tall(h.visual)}
	var hurts: Dictionary = Wounds.parts_of(h)
	if not hurts.is_empty():
		out["harm"] = hurts
	if keepsake(h) != "":
		out["keep"] = keep_colour(h)
	return out
