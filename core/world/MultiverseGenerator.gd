class_name MultiverseGenerator extends RefCounted
## Builds the account's 32 to 64 dying worlds from Stream 1. The same seed gives the same atlas, so
## the atlas is rebuilt on load and never saved.


static func generate(root: int) -> Array[DimensionData]:
	var rng: DeterministicStream = DeterministicStream.derive(root, "MULTIVERSE_ATLAS")
	var t: Dictionary = Tables.table("worlds")
	var worlds: Array[DimensionData] = []
	var ids: Dictionary = {}
	var names: Dictionary = {}
	var cultures: Array = t["cultures"]
	var ends: Array = (t["catastrophes"] as Dictionary).keys()
	for i: int in rng.range_i(32, 64):
		var d: DimensionData = DimensionData.new()
		while d.dimension_id == 0 or ids.has(d.dimension_id):
			d.dimension_id = rng.range_i(104, 9999)
		ids[d.dimension_id] = true
		var c: Dictionary = rng.pick(cultures)
		d.culture = c["id"]
		var starts: Array = c["w1"]
		var finals: Array = c["w2"]
		while d.world_name.is_empty() or names.has(d.world_name):
			d.world_name = str(rng.pick(starts)) + str(rng.pick(finals))
			if names.has(d.world_name):   # a full culture gets a second word instead of a clash
				d.world_name = str(rng.pick(starts)) + " " + str(rng.pick(starts)) + str(rng.pick(finals))
		names[d.world_name] = true
		d.magic_system = rng.pick(t["magic_systems"])
		d.catastrophe_type = rng.pick(ends)
		d.catastrophe_text = t["catastrophes"][d.catastrophe_type]
		d.collapse_clock_ticks = rng.range_i(20, 400) * 24
		d.naming_phonemes = PackedStringArray(c["a"])
		d.palette_lut_seed = rng.next_u64()
		worlds.append(d)
	return worlds


static func culture_of(world: DimensionData) -> Dictionary:
	if not world.speech.is_empty():
		return world.speech
	for c: Dictionary in Tables.table("worlds")["cultures"]:
		if c["id"] == world.culture:
			return c
	return {}


static func person_name(world: DimensionData, rng: DeterministicStream) -> String:
	var c: Dictionary = culture_of(world)
	for i: int in 200 if not world.speech.is_empty() else 0:
		var first: String = str(rng.pick(c["a"])) + str(rng.pick(c["m"])) + str(rng.pick(c["b"]))
		var last: String = str(rng.pick(c["f1"])) + str(rng.pick(c["f2"]))
		if OneWorld.clean(first) and OneWorld.clean(last) or i == 199:
			return first + " " + last
	var given: String = str(rng.pick(c["a"])) + str(rng.pick(c["m"])) + str(rng.pick(c["b"]))
	return "%s %s%s" % [given, rng.pick(c["f1"]), rng.pick(c["f2"])]
