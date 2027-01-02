class_name HeroCaller extends RefCounted
## Turns (seed, banner, summon number) into one person. Nothing else is read, so the hundredth pull is
## the same whether or not the player has been up the Tower in between.

const CAPTIVES: int = 90000              # their numbers never meet those of a summons
const SUPPORT: Array[String] = ["satchel", "bulwark", "banner"]      # what people carry who fight for the others
const HOMETOWN: float = 0.15
const BANNERS: Array[String] = ["normal", "advanced"]
const DIFFICULTIES: Array[String] = ["Standard", "Hardcore", "Unmeasurable"]


## roll is 0 to 9999. Kept apart from the random part so tests can check every boundary exactly.
static func star_for_roll(difficulty: String, banner: String, roll: int) -> int:
	var odds: Array = Tables.table("banners")["rates"][difficulty][banner]
	var top: int = 0
	for i: int in odds.size():
		top += int(odds[i])
		if roll < top:
			return i + 1
	return 1


## Where recruit number index comes from, from the seed alone: 15 in 100 come from the town of one of the last dozen before them.
## Whoever was levied or came through the other banner is counted as if they had not, so it is a little less exact for those.
static func home_of(root: int, index: int, atlas: Array[DimensionData]) -> DimensionData:
	var authored: Dictionary = _authored_for(index)
	if authored.has("share_world"):
		return DeterministicStream.derive(root, "HERO", -100 - int(authored["first"])).pick(atlas)
	var kin: DeterministicStream = DeterministicStream.derive(root, "KIN", index)
	if index > 0 and kin.chance(HOMETOWN):
		return home_of(root, index - kin.range_i(1, mini(index, 12)), atlas)
	var rng: DeterministicStream = DeterministicStream.derive(root, "HERO", index * 2)
	rng.range_i(0, 9999)
	return rng.pick(atlas)


## The one recruit per account who remembers being a Master.
static func anomaly_index(root: int, difficulty: String) -> int:
	var rng: DeterministicStream = DeterministicStream.derive(root, "HERO", -1)
	return rng.range_i(1, 5) if difficulty == "Unmeasurable" else rng.range_i(4, 40)


static func summon(root: int, difficulty: String, banner: String, index: int, atlas: Array[DimensionData],
		taken_names: Dictionary = {}, carers: bool = false, below: DimensionData = null, least: int = 1) -> HeroData:
	var rng: DeterministicStream = DeterministicStream.derive(root, "HERO", index * 2 + BANNERS.find(banner))
	var star: int = maxi(least, star_for_roll(difficulty, banner, rng.range_i(0, 9999)))      # least: see StarRoad
	var anomaly: bool = index == anomaly_index(root, difficulty)
	var world: DimensionData = rng.pick(atlas)
	if index > 0 and DeterministicStream.derive(root, "KIN", index).chance(HOMETOWN):
		world = home_of(root, index, atlas)
	if below != null:                      # see Course
		world = below
	var authored: Dictionary = _authored_for(index)
	if authored.has("share_world"):
		# Both halves of a hand-written rivalry come from one world, chosen by the seed alone.
		world = DeterministicStream.derive(root, "HERO", -100 - int(authored["first"])).pick(atlas)
	return build(rng, 1 if anomaly else star, world, index, anomaly, authored, taken_names, carers)


## Somebody from a house round the base: a normal summon, only that the world is known.
static func villager(root: int, difficulty: String, index: int, atlas: Array[DimensionData], world_id: int, taken_names: Dictionary) -> HeroData:
	var rng: DeterministicStream = DeterministicStream.derive(root, "HERO", index * 2)
	var star: int = star_for_roll(difficulty, "normal", rng.range_i(0, 9999))
	var from: DimensionData = rng.pick(atlas)              # drawn also when the world is known
	for w: DimensionData in atlas:
		if w.dimension_id == world_id:
			from = w
	return build(rng, star, from, index, false, {}, taken_names)


static func levy(root: int, difficulty: String, index: int, atlas: Array[DimensionData], taken_names: Dictionary) -> HeroData:
	var rng: DeterministicStream = DeterministicStream.derive(root, "HERO", index * 2)
	var h: HeroData = build(rng, 1, rng.pick(atlas), index, index == anomaly_index(root, difficulty), {}, taken_names)
	h.add_feat("levied")
	h.loyalty = 18.0
	h.equipped_weapon_durability = 45.0
	h.weapon["name"] = "Ragged " + str(h.weapon["name"])
	h.weapon["quality"] = 0.85
	return h


## Someone who has been asleep under the citadel since the home world ended. Three stars, rarely four.
static func sleeper(root: int, pod: int, index: int, home: DimensionData, taken_names: Dictionary) -> HeroData:
	var rng: DeterministicStream = DeterministicStream.derive(root, "DIG", 100 + pod)
	var star: int = 4 if rng.chance(float(Tables.table("ruins")["legend_chance"])) else 3
	var h: HeroData = build(rng, star, home, index, false, {}, taken_names)
	h.add_feat("sleeper")
	h.origin_memory = 1.0
	h.loyalty = minf(100.0, h.loyalty + 12.0)       # you opened the door
	h.stress = 45.0
	return h


## Somebody of this world who is in a cage and not in the client's list. Their name is not taken until they stay.
static func captive(rng: DeterministicStream, atlas: Array[DimensionData], nth: int, taken_names: Dictionary) -> HeroData:
	var h: HeroData = build(rng, 1, rng.pick(atlas), CAPTIVES + nth, false, {}, taken_names.duplicate())
	h.add_feat("freed")
	h.loyalty = 78.0                               # you came for them
	h.stress = 55.0
	return h


static func _authored_for(index: int) -> Dictionary:
	for b: Dictionary in Tables.table("bonds")["authored"]:
		if index == int(b["first"]) or index == int(b["second"]):
			return b
	return {}


static func build(rng: DeterministicStream, star: int, world: DimensionData, index: int, anomaly: bool,
		authored: Dictionary, taken_names: Dictionary, carers: bool = false) -> HeroData:
	var t: Dictionary = Tables.table("heroes")
	var h: HeroData = HeroData.new()
	h.summon_index = index
	h.hero_id = "H%05d-%04d" % [index, world.dimension_id]
	h.star_rank = star
	h.is_anomaly = anomaly
	h.home_dimension_id = world.dimension_id
	h.faction_polarity = rng.pick(Tables.table("worlds")["polarities"])
	h.hero_name = MultiverseGenerator.person_name(world, rng)
	var key: String = h.hero_name + "@" + str(world.dimension_id)
	while taken_names.has(key):
		h.hero_name = MultiverseGenerator.person_name(world, rng)
		key = h.hero_name + "@" + str(world.dimension_id)
	taken_names[key] = true

	# Body: profession, weapon, stats, hidden ceiling
	var jobs: Array = t["professions"][star - 1]
	if carers:                           # only trades that look after the others, where that star has any
		for row: int in range(star - 1, -1, -1):           # four stars have no such trade, so they come from the one below
			var some: Array = t["professions"][row].filter(func(j: Dictionary) -> bool: return SUPPORT.has(j["weapon"]))
			if not some.is_empty():
				jobs = some
				break
	if world.whole != "":                # some trades and arms are commoner where they come from
		jobs = jobs + jobs.filter(func(j: Dictionary) -> bool: return world.jobs.has(j["name"])) + jobs.filter(func(j: Dictionary) -> bool: return world.arms.has(j["weapon"]))
	var job: Dictionary = rng.pick(jobs)
	h.profession = job["name"]
	var span: Array = t["stat_base"][star - 1]
	var stats: Array[String] = ["strength", "dexterity", "intelligence", "stamina"]
	for i: int in 4:
		h.set(stats[i], maxf(3.0, rng.range_f(float(span[0]), float(span[1])) + float(job["stats"][i])))
	h.weapon = {
		"name": job["weapon_name"], "kind": job["weapon"], "look": job["look"], "quality": 1.0,
		"maker": "", "history": "", "bosses": 0,
	}
	h.growth_ceiling = clampi(star + [0, 1, 1, 2, 2, 3, 4, 5][rng.range_i(0, 7)], star, 6)
	var skill: String = h.main_skill()
	h.skill_proficiencies = {skill: [0, 60, 330, 700][star - 1] + rng.range_i(0, 25)}
	if bool(h.weapon_row().get("shield", false)):
		h.skill_proficiencies["basic_shield"] = [0, 40, 260, 600][star - 1]
	if star >= 2:
		h.skill_proficiencies["combat_instinct"] = [0, 20, 150, 400][star - 1]
		h.skill_proficiencies["focus"] = [0, 12, 120, 400][star - 1]
	h.level = [1, 3, 10, 20][star - 1]
	SkillFusionGraph.update_class(h)

	# Hands: every recruit is good at something that is not fighting
	for a: String in ["blacksmithing", "carpentry", "alchemy", "cooking", "tactics"]:
		h.artisan_aptitudes[a] = clampi(rng.range_i(2, 45) + (rng.range_i(18, 50) if a == job["aptitude"] else 0), 0, 100)

	# Mind
	h.loyalty = rng.range_f(38.0, 60.0)
	h.composure = clampf(rng.range_f(28.0, 56.0) + star * 6.0, 0.0, 95.0)
	h.stress = rng.range_f(6.0, 22.0)
	h.origin_memory = [0.0, 0.1, 0.6, 0.9][star - 1]
	h.personality_traits.assign([rng.pick(Traits.common() + world.ways + world.ways + world.ways)])
	h.trauma = rng.pick((t["traumas"] as Dictionary).keys())
	if rng.chance(float(Tables.table("engravings")["dormant_chance_by_star"][star - 1])):
		h.dormant_engraving = EngravingData.choose(h, EngravingData.dormant_shares(), rng)
		h.engraving_awake = star == 4
	if rng.chance(0.35):
		var fits: Array = (t["secrets"] as Array).filter(func(it: Dictionary) -> bool: return star >= int(it["min_star"]))
		var hook: Dictionary = rng.pick(fits)
		h.artisan_lineage_hook = hook["id"]
		h.secret = hook["text"]
	if anomaly:
		h.trauma = "Sole Survivor"
		h.composure = 78.0
		h.growth_ceiling = 6
		h.origin_memory = 1.0
		h.artisan_aptitudes["tactics"] = 95
		h.secret = "Knows what the screen looks like from your side."

	# Hand-written ties for the first few recruits
	if not authored.is_empty():
		var slot: int = 0 if index == int(authored["first"]) else 1
		if authored.has("polarities"):
			h.faction_polarity = authored["polarities"][slot]
		if authored.has("traumas") and not anomaly:
			h.trauma = authored["traumas"][slot]
		if authored.has("traits") and authored["traits"][slot] != null:
			h.personality_traits.assign([authored["traits"][slot]])

	h.bio = "%s from %s, %s. %s %s." % [
		h.profession, world.world_name, job["line"], h.given_name(), t["traumas"][h.trauma]]

	# Face and clothes. People from one world share dyes and colouring.
	var c: Dictionary = MultiverseGenerator.culture_of(world)
	h.visual = {
		"body": "body_" + str(job["body"]),
		"head": "head_" + str(rng.pick(t["heads"])),
		"main": "main_" + str(job["look"]),
		"off": h.off_hand("off_" + str(job.get("off", "round"))),
		"skin": rng.pick(c["skins"]), "hair": rng.pick(c["hairs"]), "cloth": rng.pick(c["cloths"]),
		"trim": rng.range_i(0, 3), "cuts": 2,          # born to any of the cuts there are now, see CUTS in render/star/StarLook.gd
	}
	h.taste = rng.pick(Tables.table("gifts")["tags"])     # rolled last, so nothing above it moved
	_other_side(h, rng)                  # drawn last, so that nothing else about anybody has moved
	return h


## How they are in a fight and how they are at home: one of each. Whichever they have, this adds the other.
static func _other_side(h: HeroData, rng: DeterministicStream) -> void:
	var at_home: bool = h.personality_traits.any(func(t: String) -> bool: return Traits.row(t).has("side"))
	h.personality_traits.append(rng.pick(Traits.common().filter(func(t: String) -> bool:
		return Traits.row(t).has("side") != at_home and Traits.fits(h, t))))
