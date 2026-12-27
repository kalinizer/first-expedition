class_name HomeWorld extends RefCounted
## Stream 0: the world the citadel stands in. Rebuilt from the seed, never saved.


## {dimension, name, sky, seal, fairy_quirk, fairy_lines, world: DimensionData}
static func generate(root: int, taken: Dictionary) -> Dictionary:
	var rng: DeterministicStream = DeterministicStream.derive(root, "HOME_WORLD")
	var t: Dictionary = Tables.table("home")
	var w: Dictionary = Tables.table("worlds")
	var d: DimensionData = DimensionData.new()
	while d.dimension_id == 0 or taken.has(d.dimension_id):
		d.dimension_id = rng.range_i(104, 9999)
	d.world_name = Tables.word("settlement")
	var c: Dictionary = rng.pick(w["cultures"])
	d.culture = c["id"]
	d.naming_phonemes = PackedStringArray(c["a"])
	d.magic_system = rng.pick(w["magic_systems"])
	d.catastrophe_type = rng.pick((w["catastrophes"] as Dictionary).keys())
	d.catastrophe_text = w["catastrophes"][d.catastrophe_type]
	d.collapse_clock_ticks = 0            # it is already over here
	d.palette_lut_seed = rng.next_u64()
	var quirk: String = rng.pick((t["quirks"] as Dictionary).keys())
	return {
		"dimension": d.dimension_id, "name": d.world_name, "sky": rng.pick(t["skies"]), "seal": rng.pick(t["seals"]),
		"fairy_quirk": quirk, "fairy_lines": t["quirks"][quirk], "world": d,
	}
