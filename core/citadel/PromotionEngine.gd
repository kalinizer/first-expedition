class_name PromotionEngine extends RefCounted
## The blind trial. The whole fight is worked out before the doors close, and the outcome is saved at
## once, so closing the app cannot change it. What the Master then watches is the real fight's vital
## signs, not a made-up animation: a careful reader can tell how it is going.

const BEATS: int = 9
const SECONDS_PER_BEAT: float = 2.6

const FLAWS: Dictionary = {
	"Orphaned": "a house with the lights still on", "Mentor": "a schoolroom, all the seats taken",
	"Deserter": "the road they ran down", "Buried": "the dark under the stones",
	"Sole Survivor": "their own village, before", "Oathbroken": "the gate, still standing",
	"Plague-marked": "a ward with forty beds",
}


static func problem(h: HeroData, stones: int) -> String:
	if h.star_rank >= 6:
		return "Six stars is the most the chamber can give" if h.star_rank == 6 else "Nobody rises higher than this"
	if h.level < h.promotion_level():
		return "Needs level %d (now %d)" % [h.promotion_level(), h.level]
	if h.skill_level(h.main_skill()) < 5:
		return "Needs %s 5 (now %d)" % [SkillFusionGraph.skill_name(h.main_skill()), h.skill_level(h.main_skill())]
	if stones < StarRoad.price(h):
		return "Needs %d Attribute Stones (have %d)" % [StarRoad.price(h), stones]
	return ""


## 0 to 1, how hard this person is to break. Each beat of the trial leans on it.
static func grit(h: HeroData) -> float:
	var g: float = 0.16 + h.composure * 0.0030 + h.sanity * 0.0022 + h.loyalty * 0.0008 - h.stress * 0.0022
	g += (h.skill_level(h.main_skill()) - 5) * 0.02 + h.skill_level("focus") * 0.01
	g -= h.persistent_injuries.size() * 0.09
	g += clampf((h.growth_ceiling - h.star_rank) * 0.035, 0.0, 0.10)
	if h.growth_ceiling <= h.star_rank:
		g -= 0.30           # the ceiling is real, see StarRoad for the way past it
	return clampf(g, 0.05, 0.97)


## What the fairy will say. She has seen enough people go in to know one who has stopped climbing. along: see StarRoad.
static func counsel(h: HeroData, along: PackedStringArray = []) -> String:
	var g: float = grit(h) + StarRoad.steadier(along)
	if StarRoad.at_limit(h):
		if not along.has(StarRoad.BLANK):
			return StarRoad.words("limit")
		g += 0.30
	if g >= 0.76:
		return "Steady hands, clear eyes. If anyone comes back out, it is this one."
	if g >= 0.62:
		return "It could go either way. I would not send them today if you like them."
	return "Please don't. Look at them."


static func run(h: HeroData, world: DimensionData, rng: DeterministicStream, steadier: float = 0.0) -> Dictionary:
	var g: float = clampf(grit(h) + steadier, 0.05, 0.97)
	var will: float = 100.0
	var foe: float = 100.0
	var beats: Array[Dictionary] = []
	var place: String = FLAWS.get(h.trauma, "somewhere they know")
	for i: int in BEATS:
		var hard: float = 1.0 + i * 0.09
		var fought_well: bool = rng.chance(g)
		if fought_well:
			foe -= rng.range_f(12.0, 21.0)
			will -= rng.range_f(1.0, 8.0) * hard
		else:
			foe -= rng.range_f(2.0, 8.0)
			will -= rng.range_f(12.0, 25.0) * hard
		will = clampf(will, 0.0, 100.0)
		foe = clampf(foe, 0.0, 100.0)
		beats.append({
			"will": will, "foe": foe,
			"bpm": roundi(88.0 + (100.0 - will) * 0.85 + rng.range_f(-6.0, 6.0)),
			"mana": clampf(0.25 + (100.0 - foe) * 0.006 + rng.range_f(0.0, 0.2), 0.0, 1.0),
			"impact": not fought_well or rng.chance(0.4),
			"text": _line(i, fought_well, will, foe, h, world, place, rng),
		})
		if will <= 0.0 or foe <= 0.0:
			break
	var success: bool = will > 0.0 and foe < 40.0
	return {"hero_id": h.hero_id, "success": success, "beats": beats, "seconds": beats.size() * SECONDS_PER_BEAT}


static func _line(i: int, well: bool, will: float, foe: float, h: HeroData, world: DimensionData, place: String, rng: DeterministicStream) -> String:
	if i == 0:
		return "Seal confirmed. Subject has found %s." % place
	if will <= 0.0:
		return "No pulse."
	if foe <= 0.0:
		return "Contact lost. Something in there has stopped moving."
	if will < 25.0:
		return rng.pick(["Pulse irregular. Subject is on the floor.", "Heart rate critical. Refusing to yield.", "Speech detected. It is a name, repeated."])
	if well:
		return rng.pick(["Mana spike. Subject is pressing forward.", "Three impacts, close together.", "Breathing has slowed. That is good, I think.",
			"%s pattern matches records from %s." % [world.magic_system, world.of_world()]])
	return rng.pick(["Heavy impact against the north wall.", "Subject is reliving the %s." % world.catastrophe_type,
		"Blood pressure falling.", "%s has stopped answering the chamber." % h.given_name()])


## Applies the result to a survivor.
static func ascend(h: HeroData) -> void:
	h.star_rank += 1
	h.origin_memory = clampf(h.origin_memory + 0.3, 0.0, 1.0)
	for s: String in ["strength", "dexterity", "intelligence", "stamina"]:
		h.set(s, float(h.get(s)) + 3.0)
	h.add_stress(20.0)
	h.add_composure(8.0)
	if h.dormant_engraving != "" and not h.engraving_awake and h.star_rank >= 2:
		h.engraving_awake = true
		EventBus.engraving_awakened.emit(h, EngravingData.find(h.dormant_engraving).display_name)
	if h.armour.is_empty():                # what was made for them stays on
		h.visual["body"] = "body_robe" if h.weapon["kind"] in ["staff", "wand"] else "body_plate" if h.star_rank >= 4 else "body_mail" if h.star_rank == 3 else "body_leather"
	h.visual["off"] = h.off_hand("off_kite" if h.star_rank < 5 else "off_tower")
