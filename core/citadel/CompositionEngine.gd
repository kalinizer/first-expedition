class_name CompositionEngine extends RefCounted
## Fire, water and wind make one Attribute Stone, 87 times in 100 before anyone helps.

const ELEMENTS: Array[String] = ["fire", "water", "wind"]


static func chance(alchemist: HeroData, altar_level: int) -> float:
	var p: float = Tables.economy("compose_base") + 0.01 * maxi(0, altar_level - 1)
	if alchemist != null:
		p += float(alchemist.artisan_aptitudes.get("alchemy", 0)) * 0.0004 + alchemist.intelligence * 0.0005
		p += alchemist.effect("compose_bonus")
	return minf(p, Tables.economy("compose_max"))


## What a cleared floor or a patrol leaves lying about.
static func spoils(floor_num: int, first_clear: bool, rng: DeterministicStream) -> Dictionary:
	var out: Dictionary = {"fire": 0, "water": 0, "wind": 0}
	if first_clear:
		for i: int in 2 + mini(4, floor_num):
			out[rng.pick(ELEMENTS)] += 1
	elif rng.chance(Tables.economy("element_patrol_chance")):
		out[rng.pick(ELEMENTS)] += 1
	return out
