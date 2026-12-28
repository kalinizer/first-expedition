class_name Bearing extends RefCounted
## What somebody carries into the Tower because of what has happened to them. parts() is the one list: the
## fight adds up its numbers and the screens print its words, so the two can never disagree. Nothing is rolled:
## it follows from who they are and what they have been through.
##
## A part is {text, and any of: fear, obey, power, hunt}.
##   fear  added to what the battlefield frightens them with
##   obey  added to how readily they take an order (see Psyche.obedience)
##   power share added to how hard they hit
##   hunt  0 to 1, how much they go for the most dangerous enemy instead of the nearest

const NUMBERS: Array[String] = ["fear", "obey", "power", "hunt"]


static func rules() -> Dictionary:
	return Tables.table("farewell")["tower"]


## How this person takes a loss: "steady", "angry" or "shaken".
static func manner(h: HeroData) -> String:
	if h.has_trait("Stoic"):
		return "steady"
	if h.has_trait("Reckless") or h.has_trait("Proud"):
		return "angry"
	return "steady" if h.composure >= float(rules()["steady_composure"]) else "shaken"


## {} or {name, kind, manner, strength 0..1}. Strength is how close they were, fading as the mourning runs out.
static func grief(s: GameSession, h: HeroData) -> Dictionary:
	var hours: int = int(s.mourning.get(h.hero_id, 0))
	var g: Dictionary = s.grief_for.get(h.hero_id, {})
	if hours <= 0 or g.is_empty():
		return {}
	var strength: float = float(g["weight"]) * minf(1.0, hours / float(rules()["fade_hours"]))
	if strength < float(rules()["least"]):
		return {}
	return {"name": g["name"], "id": g["id"], "kind": g["kind"], "manner": manner(h), "strength": strength}


static func parts(s: GameSession, h: HeroData, _squad: Array = [], _floor: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var g: Dictionary = grief(s, h)
	if not g.is_empty():
		var row: Dictionary = rules()["manners"][g["manner"]]
		var part: Dictionary = {}
		for k: String in NUMBERS:
			if row.has(k):
				part[k] = float(row[k]) * float(g["strength"])
		part["text"] = "%s %s: %s" % ["Missing" if g["kind"] == "gone" else "Grieving", g["name"], words(part)]
		out.append(part)
	return out


## The effect of a part in plain words, read off its numbers.
static func words(part: Dictionary) -> String:
	var out: Array[String] = []
	var obey: float = float(part.get("obey", 0.0))
	var fear: float = float(part.get("fear", 0.0))
	if obey <= -0.5:
		out.append("slower to obey")
	elif obey >= 0.5:
		out.append("readier to obey")
	if fear >= 0.5:
		out.append("more afraid")
	elif fear <= -0.5:
		out.append("steadier")
	if float(part.get("power", 0.0)) >= 0.005:
		out.append("hits harder")
	if float(part.get("hunt", 0.0)) >= 0.05:
		out.append("goes for the worst enemy")
	return ", ".join(out) if not out.is_empty() else "much as usual"


## What the fight needs, added up, with the words kept beside the numbers.
static func sway(s: GameSession, h: HeroData, squad: Array, floor_num: int) -> Dictionary:
	var out: Dictionary = {"why": []}
	for part: Dictionary in parts(s, h, squad, floor_num):
		for k: String in NUMBERS:
			out[k] = float(out.get(k, 0.0)) + float(part.get(k, 0.0))
		out["why"].append(part["text"])
	return out
