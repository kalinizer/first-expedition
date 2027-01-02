class_name Crest extends RefCounted
## The crest of the house: a shape, a cloth and one sign. Two signs are there from the start, every other one has to be found: each stands
## for something that has happened here. It is looks and nothing else.

const SHAPES: int = 4
const CLOTHS: int = 8
## sign -> [the glyph, what it is called, what it takes]. At the end is the place for new ones.
const SIGNS: Dictionary = {
	"door": ["door", "The door", ""],
	"pot": ["pot", "The pot", ""],
	"tower": ["tower", "The Tower", "Clear Floor 5"],
	"crown": ["crown", "The crown", "Clear Floor 10"],
	"skull": ["skull", "The empty place", "Bury somebody"],
	"star": ["star", "The star", "Somebody with three stars"],
	"hand": ["hand", "Two hands", "Two people who are close"],
	"anvil": ["anvil", "The anvil", "Forge a masterwork"],
	"chain": ["chain", "The chain", "Somebody who went up ten times"],
	"flare": ["flare", "The flare", "Twenty people called"],
}


static func found(s: GameSession, sign: String) -> bool:
	match sign:
		"door", "pot":
			return true
		"tower":
			return s.floors_cleared >= 5
		"crown":
			return s.floors_cleared >= 10
		"skull":
			return not s.memorial.fallen.is_empty()
		"star":
			return s.heroes.any(func(h: HeroData) -> bool: return h.star_rank >= 3)
		"hand":
			return s.bonds.ties.any(func(t: Dictionary) -> bool: return t["type"] == "bonded")
		"anvil":
			return s.citadel.armory.any(_fine) or s.citadel.armours.any(_fine) or s.heroes.any(func(h: HeroData) -> bool: return _fine(h.weapon) or _fine(h.armour))
		"chain":
			return s.heroes.any(func(h: HeroData) -> bool: return h.expeditions >= 10)
		"flare":
			return s.heroes.size() + s.memorial.fallen.size() >= 20
	return false


static func _fine(w: Dictionary) -> bool:
	return bool(w.get("masterwork", false))


## Once it is on the cloth it stays, whatever happens to what it stood for.
static func put(s: GameSession, shape: int, cloth: int, sign: String) -> Dictionary:
	if s.busy() != "":
		return GameSession.no(s.busy())
	if not SIGNS.has(sign) or shape < 0 or shape >= SHAPES or cloth < 0 or cloth >= CLOTHS:
		return GameSession.no("There is no such crest")
	if not found(s, sign) and str(s.crest.get("sign", "")) != sign:
		return GameSession.no(str(SIGNS[sign][2]) + " first")
	var first: bool = s.crest.is_empty()
	s.crest = {"shape": shape, "cloth": cloth, "sign": sign}
	if first:
		s.say("The house has a crest now. Somebody is already sewing it onto a sleeve, crooked.", "good")
	return GameSession.OK


## A crest as it may stand in a save: whatever does not fit is none.
static func read(v: Variant) -> Dictionary:
	if not v is Dictionary or not SIGNS.has(v.get("sign", "")):
		return {}
	return {"shape": clampi(int(v.get("shape", 0)), 0, SHAPES - 1), "cloth": clampi(int(v.get("cloth", 0)), 0, CLOTHS - 1), "sign": str(v["sign"])}
