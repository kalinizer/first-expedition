class_name SynthesisEngine extends RefCounted
## One person, or several one after the other, is spent on another. forecast() is what the screen shows; commit() is what happens.
## Both use the same numbers, so the forecast is never a lie. Only the exact share and the skill are rolled.

const STATS: Array[String] = ["strength", "dexterity", "intelligence", "stamina"]
const SHARE_MIN: float = 0.35
const SHARE_MAX: float = 0.60
const TRAIT_CHANCE: float = 0.40        # that a habit of theirs comes through as well
const MOST_TRAITS: int = 4
const AT_ONCE: int = 5                 # how many can go in together


static func sanity_cost(host: HeroData, fodder: HeroData, bonds: SocialBondManager) -> float:
	var cost: float = 12.0 + fodder.star_rank * 4.0
	if fodder.home_dimension_id != host.home_dimension_id:
		cost += 6.0      # mismatched souls
	if bonds.bonded_partners(host.hero_id).has(fodder.hero_id):
		cost += 20.0
	return cost


static func panic_cost(fodder: HeroData) -> float:
	return 16.0 + fodder.star_rank * 5.0


static func forecast(host: HeroData, fodder: HeroData, bonds: SocialBondManager) -> Dictionary:
	var gains: Dictionary = {}
	for s: String in STATS:
		gains[s] = [float(fodder.get(s)) * SHARE_MIN * 0.5, float(fodder.get(s)) * SHARE_MAX * 0.5]
	return {
		"stats": gains, "xp": 0 if host.at_level_cap() else _xp(fodder), "sanity": sanity_cost(host, fodder, bonds), "panic": panic_cost(fodder),
		"harmonised": fodder.home_dimension_id == host.home_dimension_id,
		"traits": _new_traits(host, fodder), "trait_chance": TRAIT_CHANCE,
	}


static func _new_traits(host: HeroData, fodder: HeroData) -> Array:
	return fodder.personality_traits.filter(func(t: String) -> bool: return Traits.fits(host, t)) if host.personality_traits.size() < MOST_TRAITS else []


static func _xp(fodder: HeroData) -> int:
	return 140 * fodder.star_rank + 35 * fodder.level


## Changes the host only. Removing the fodder and telling the lobby is GameSession's job.
static func commit(host: HeroData, fodder: HeroData, bonds: SocialBondManager, rng: DeterministicStream, panic_scale: float) -> Dictionary:
	var f: Dictionary = forecast(host, fodder, bonds)
	var share: float = rng.range_f(SHARE_MIN, SHARE_MAX)
	var gained: Dictionary = {}
	for s: String in STATS:
		gained[s] = float(fodder.get(s)) * share * 0.5
		host.set(s, float(host.get(s)) + gained[s])
	var levels: int = host.gain_xp(int(f["xp"]))
	var fragment: String = ""
	var known: Array = fodder.skill_proficiencies.keys()
	if not known.is_empty():
		fragment = rng.pick(known)
		SkillFusionGraph.practise(host, fragment, roundi(int(fodder.skill_proficiencies[fragment]) * share) + 20)
	host.add_sanity(-float(f["sanity"]))
	host.add_stress(18.0)
	var note: String = ""
	if f["harmonised"]:
		note = "Inherited Will"
		host.add_composure(6.0)
	elif rng.chance(0.25 + (100.0 - host.sanity) / 200.0):
		note = "Ego Fracture"
		host.add_composure(-10.0)
	var habit: String = ""
	if not (f["traits"] as Array).is_empty() and rng.chance(TRAIT_CHANCE):
		habit = rng.pick(f["traits"])
		host.personality_traits.append(habit)
	# They remember a childhood that was not theirs
	host.origin_memory = clampf(host.origin_memory + 0.05 * fodder.star_rank, 0.0, 1.0)
	return {"share": share, "trait": habit, "stats": gained, "xp": f["xp"], "levels": levels, "fragment": fragment, "note": note,
		"sanity": f["sanity"], "panic": float(f["panic"]) * panic_scale}
