extends TestCase


func title() -> String:
	return "One seed is one whole world"


func run() -> void:
	_everybody()
	_variety()
	_words()
	_end()
	_old()
	finished = true


func _everybody() -> void:
	var s: GameSession = account(4812, 5)
	var w: Dictionary = s.world
	var taken: Dictionary = {}
	var strangers: Array[String] = []
	var towns: Dictionary = {}
	var jobs: Dictionary = {}
	var arms: int = 0
	var ways: int = 0
	var clear: bool = true
	var numbers: Dictionary = {}
	for i: int in range(1, 4001):
		var h: HeroData = MoebiusSummoner.summon(s.root, "Standard", "normal", i, s.atlas, taken)
		var from: DimensionData = s.worlds.get(h.home_dimension_id)
		if from == null or from.whole != w["name"] or from.number != w["number"]:
			strangers.append(h.hero_name)
		towns[h.home_dimension_id] = int(towns.get(h.home_dimension_id, 0)) + 1
		jobs[h.profession] = true
		arms += int((w["arms"] as Array).has(h.weapon["kind"]))
		ways += int((w["ways"] as Array).has(h.personality_traits[0]))
		clear = clear and OneWorld.clean(h.hero_name.get_slice(" ", 0))
		numbers[h.hero_id] = true
	same(strangers, [] as Array[String], "4,000 pulls, and every one of them is from the seed's own world")
	same(numbers.size(), 4000, "no two share an id")
	same(taken.size(), 4000, "nor a name and a town")
	same(towns.size(), s.atlas.size(), "every town sends somebody")
	check((towns.values().max() as int) < 4000 * 2 / s.atlas.size(), "and none of them most of the people", str(towns.values().max()))
	check(jobs.size() >= 25, "all trades still turn up", str(jobs.size()))
	check(ways > 700 and ways < 1600, "the habits of the world are commoner, not everybody's", str(ways))
	check(arms > 500 and arms < 2800, "and so are its weapons", str(arms))
	check(clear, "names can be said")
	var levy: HeroData = MoebiusSummoner.levy(s.root, "Standard", 5000, s.atlas, taken)
	same(s.world_of(levy).whole, w["name"], "somebody sent by the client is from there too")
	var woken: HeroData = MoebiusSummoner.sleeper(s.root, 1, 5001, s.home["world"], taken)
	check(s.world_of(woken).whole == w["name"] and s.world_of(woken).world_name == w["capital"], "and whoever sleeps under the ground is from its capital")
	same(s.home["dimension"], w["number"], "the settlement has the world's number")


func _variety() -> void:
	var names: Dictionary = {}
	var whole: Dictionary = {}
	var ends: Dictionary = {}
	var again: bool = true
	var shape: bool = true
	for i: int in 600:
		var w: Dictionary = OneWorld.generate(i * 104729 + 7)
		names[w["name"]] = true
		ends[w["end"]] = true
		whole["%s|%s|%s|%s|%s|%s|%s" % [w["end_text"], w["blame"], w["magic"], w["greeting"], w["dead"], w["never"], w["arms"]]] = true
		var n: int = (w["towns"] as Array).size()
		var seen: Dictionary = {}
		for d: DimensionData in w["towns"]:
			seen[d.world_name] = true
			seen[d.dimension_id] = true
			shape = shape and d.collapse_clock_ticks >= OneWorld.FIRST_DAY * 24 and d.collapse_clock_ticks <= OneWorld.LAST_DAY * 24 and d.speech["a"].size() >= 6 and d.dimension_id != w["number"]
		shape = shape and seen.size() == n * 2 and n >= OneWorld.TOWNS_MIN and n <= OneWorld.TOWNS_MAX and not str(w["end_text"]).contains("{")
		if i % 60 == 0:
			again = again and var_to_str(_flat(OneWorld.generate(i * 104729 + 7))) == var_to_str(_flat(w))
	check(names.size() >= 585, "600 seeds, hardly a world's name twice", str(names.size()))
	same(whole.size(), 600, "and no two worlds alike")
	same(ends.size(), (Tables.table("one_world")["ends"] as Dictionary).size(), "every way to end turns up")
	var fast: Dictionary = {}
	var numbered: Dictionary = {}
	for i: int in 20000:                 # seeds side by side, which is where a weak generator repeats itself
		var g: Dictionary = OneWorld.glimpse(i)
		fast[g["name"]] = true
		numbered["%s %d" % [g["name"], g["number"]]] = true
	same(numbered.size(), 20000, "20,000 seeds in a row, 20,000 worlds")
	check(fast.size() > 19000, "and few of them even share a name", str(fast.size()))
	check(shape, "each has 34 to 60 towns with names of their own, a day each, and nothing left unfilled")
	check(again, "the same seed gives the same world again")
	same(OneWorld.glimpse(99)["name"], OneWorld.generate(99)["name"], "another Master's world is a whole one, only not looked at")


func _flat(w: Dictionary) -> Array:
	return [w["name"], w["number"], w["end_text"], w["dead"], (w["towns"] as Array).map(func(d: DimensionData) -> Array: return [d.dimension_id, d.world_name, d.land, d.collapse_clock_ticks, d.speech])]


func _words() -> void:
	var s: GameSession = account(77, 3)
	var bad: Array[String] = []
	var h: HeroData = s.heroes[0]
	var from: DimensionData = s.world_of(h)
	for end: String in Tables.table("one_world")["ends"]:
		from.catastrophe_type = end
		var line: String = Recollection.line(h, from, 0)
		if line.contains("{") or line == str(Tables.table("recollections")["home_other"][0]).format({"world": from.whole}):
			bad.append(end)
	same(bad, [] as Array[String], "every end of a world is remembered in its own words")
	for kind: String in Tables.table("heroes")["weapons"]:
		if not (Tables.table("one_world")["arms"] as Dictionary).has(kind):
			bad.append(kind)
	var trades: Array = []
	for row: Array in Tables.table("heroes")["professions"]:
		trades.append_array(row.map(func(j: Dictionary) -> String: return j["name"]))
	for l: Dictionary in Tables.table("one_world")["lands"]:
		bad.append_array((l["jobs"] as Array).filter(func(j: String) -> bool: return not trades.has(j)))
	same(bad, [] as Array[String], "every weapon has a word, and every trade of a land exists")


func _end() -> void:
	var s: GameSession = account(12, 6)
	var first: Array = s.world["lands"][0]["towns"]
	for d: DimensionData in s.atlas:
		d.collapse_clock_ticks = 99999 * 24
	for d: DimensionData in first:
		d.collapse_clock_ticks = 0
	(first[0] as DimensionData).collapse_clock_ticks = 48
	var said: Callable = func() -> int: return s.notes.filter(func(n: Dictionary) -> bool: return str(n["text"]).contains("The last lights in")).size()
	for i: int in 30:
		s.advance_hour()
	same(said.call(), 0, "one town still stands, so the land is not lost")
	for i: int in 48:
		s.advance_hour()
	same(said.call(), 1, "when the last town of a land goes everybody hears it, once")
	same(OneWorld.standing(s), (s.world["lands"] as Array).size() - 1, "and one land fewer is standing")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	check(back.one_world and back.world["name"] == s.world["name"] and bytes(back) == bytes(s) and OneWorld.standing(back) == OneWorld.standing(s), "all of it is there after loading")


func _old() -> void:
	for f: String in ["base", "raid"]:
		var s: GameSession = GameSession.from_dict(IronmanSerializer.read("res://tests/fixtures/save_0_1_%s.sav" % f)["data"])
		check(not s.one_world and s.world.is_empty() and s.atlas.size() == MultiverseGenerator.generate(s.root).size(), "the 0.1 %s save keeps its many worlds" % f)
		check(s.heroes.all(func(h: HeroData) -> bool: return s.worlds.has(h.home_dimension_id) and s.world_of(h).whole == ""), "and its people the ones they came from")
		check(not GameSession.from_dict(s.to_dict()).one_world, "also after being saved again")
	var fresh: GameSession = GameSession.create(5, "Standard")
	OneWorld.begin(fresh)
	check(str(fresh.notes[-1]["text"]).contains(fresh.world["name"]), "a new account is told where everybody will be from")
