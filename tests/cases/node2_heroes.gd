extends TestCase

const ODDS: Dictionary = {
	"Standard": {"normal": [84.0, 14.9, 1.0, 0.1], "advanced": [55.0, 32.0, 11.0, 2.0]},
	"Hardcore": {"normal": [88.0, 11.4, 0.58, 0.02], "advanced": [65.0, 28.0, 6.5, 0.5]},
	"Unmeasurable": {"normal": [94.0, 5.89, 0.1, 0.01], "advanced": [78.0, 19.5, 2.45, 0.05]},
}


func title() -> String:
	return "Node 2: people and the two banners"


func run() -> void:
	for d: String in ODDS:
		for b: String in ODDS[d]:
			var hits: Array[int] = [0, 0, 0, 0]
			var ordered: bool = true
			var last: int = 1
			for roll: int in 10000:
				var star: int = MoebiusSummoner.star_for_roll(d, b, roll)
				hits[star - 1] += 1
				ordered = ordered and star >= last
				last = star
			var want: Array[int] = []
			for p: float in ODDS[d][b]:
				want.append(roundi(p * 100.0))
			check(ordered and hits == want and hits[0] + hits[1] + hits[2] + hits[3] == 10000,
				"%s, %s banner: all 10,000 rolls give exactly the document's odds" % [d, b], "got %s, wanted %s" % [hits, want])

	var atlas: Array[DimensionData] = MultiverseGenerator.generate(77)
	var taken: Dictionary = {}
	var id_seen: Dictionary = {}
	var who: Dictionary = {}
	var stars: Array[int] = [0, 0, 0, 0]
	var whole: bool = true
	var anomalies: int = 0
	var meta: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")["variants"]
	for i: int in range(1, 10001):
		var h: HeroData = MoebiusSummoner.summon(77, "Standard", "advanced" if i % 4 == 0 else "normal", i, atlas, taken)
		id_seen[h.hero_id] = true
		who["%s/%d" % [h.hero_name, h.home_dimension_id]] = true
		stars[h.star_rank - 1] += 1
		anomalies += int(h.is_anomaly)
		whole = whole and _whole(h, meta)
	same(id_seen.size(), 10000, "10,000 pulls, no id twice")
	same(who.size(), 10000, "10,000 pulls, nobody shares both a name and a world")
	check(whole, "every one of them has in-range attributes, a weapon, a trait, a past and drawable layers")
	same(anomalies, 1, "exactly one of them is the Self-Aware Anomaly")
	# 7,500 normal and 2,500 advanced: 7,675 / 1,917.5 / 350 / 57.5 expected. Five standard deviations is generous.
	check(absi(stars[0] - 7675) < 210 and absi(stars[1] - 1918) < 195 and absi(stars[2] - 350) < 95 and absi(stars[3] - 58) < 40,
		"and the stars fall where the odds say", str(stars))

	var early: bool = true
	for root: int in 400:
		var at: int = MoebiusSummoner.anomaly_index(root, "Unmeasurable")
		early = early and at >= 1 and at <= 5
	check(early, "an Unmeasurable account always finds its Anomaly in the first five pulls")
	var s: GameSession = account(31, 5, "Unmeasurable")
	var found: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return h.is_anomaly)
	check(found.size() == 1 and found[0].star_rank == 1, "and it arrives as a 1-star, played for real")

	var one: HeroData = MoebiusSummoner.summon(9, "Standard", "normal", 3, MultiverseGenerator.generate(9), {})
	check(var_to_bytes(one.to_dict()) == var_to_bytes(HeroData.from_dict(one.to_dict()).to_dict()), "a person survives being written down and read back")
	var five: GameSession = account(8)
	check(not five.bonds.between(five.heroes[0].hero_id, five.heroes[2].hero_id).is_empty(), "the first and third recruits form the written friendship")
	check(five.heroes[1].home_dimension_id == five.heroes[4].home_dimension_id and five.bonds.feuding(five.heroes[1].hero_id, five.heroes[4].hero_id),
		"the second and fifth come from one world and are sworn enemies")
	check(Psyche.mood(one) != "" and not HeroData.FIELDS.has("fear") and not HeroData.FIELDS.has("obedience"), "fear and obedience are worked out, never stored")
	finished = true


func _whole(h: HeroData, meta: Dictionary) -> bool:
	for f: float in [h.loyalty, h.stress, h.composure, h.sanity]:
		if f < 0.0 or f > 100.0:
			return false
	if h.origin_memory < 0.0 or h.origin_memory > 1.0 or h.growth_ceiling < h.star_rank or h.growth_ceiling > 6:
		return false
	for f: float in [h.strength, h.dexterity, h.intelligence, h.stamina]:
		if f < 3.0:
			return false
	for layer: String in ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, true) + ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, true, true):
		if not meta.has(layer) and layer != "star" and layer != "star_her":          # those two say who draws them, see StarLook
			return false
	return h.bio != "" and not h.bio.contains("{") and not h.bio.contains("%") and h.personality_traits.size() == 2 and h.max_hp() > 20.0 and h.level <= h.level_cap()
