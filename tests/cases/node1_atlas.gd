extends TestCase


func title() -> String:
	return "Node 1: the atlas of dying worlds"


func run() -> void:
	var sizes: Dictionary = {}
	var ids_ok: bool = true
	var names_ok: bool = true
	var filled: bool = true
	var clocks: bool = true
	for root: int in 300:
		var ids_seen: Dictionary = {}
		var names: Dictionary = {}
		var atlas: Array[DimensionData] = MultiverseGenerator.generate(root * 7919)
		sizes[atlas.size()] = true
		for w: DimensionData in atlas:
			ids_ok = ids_ok and not ids_seen.has(w.dimension_id) and w.dimension_id >= 104 and w.dimension_id <= 9999
			names_ok = names_ok and not names.has(w.world_name)
			ids_seen[w.dimension_id] = true
			names[w.world_name] = true
			filled = filled and w.world_name.strip_edges().length() >= 4 and w.magic_system != "" and w.catastrophe_text != "" and not w.naming_phonemes.is_empty()
			clocks = clocks and w.collapse_clock_ticks > 0
	check(sizes.keys().min() >= 32 and sizes.keys().max() <= 64, "300 accounts all have 32 to 64 worlds", str(sizes.keys()))
	check(sizes.size() > 20, "and not always the same number")
	check(ids_ok, "dimension numbers never repeat inside an account")
	check(names_ok, "world names never repeat inside an account")
	check(filled, "no world is missing a name, a magic, an ending or name sounds")
	check(clocks, "every collapse clock starts above zero")
	var a: Array[DimensionData] = MultiverseGenerator.generate(5)
	var b: Array[DimensionData] = MultiverseGenerator.generate(5)
	var equal: bool = a.size() == b.size()
	for i: int in a.size():
		equal = equal and a[i].world_name == b[i].world_name and a[i].dimension_id == b[i].dimension_id and a[i].collapse_clock_ticks == b[i].collapse_clock_ticks
	check(equal, "the same seed rebuilds the same atlas, so it never needs saving")
	var s: GameSession = account(12)
	var w: DimensionData = s.world_of(s.heroes[0])
	w.collapse_clock_ticks = s.clock.hours + 1
	s.heroes[0].stress = 0.0
	s.heroes[0].composure = 50.0
	s.heroes[0].personality_traits.assign(["Loyal"])
	while s.clock.hour_of_day() != 5:
		s.advance_hour()
	s.heroes[0].stress = 0.0
	s.advance_hour()
	check(s.collapsed.has(w.dimension_id) and s.heroes[0].stress >= 30.0, "when a world ends, its survivors take the shock (+35 before composure)", str(s.heroes[0].stress))
	finished = true
