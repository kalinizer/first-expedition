extends TestCase
## The look of the world: every name in the data is a surface or a piece there is, every building stands at every level, homes and
## weather come out of the seed alone, and each effect has its switch.


func title() -> String:
	return "World looks: pieces, surfaces, buildings, weather and switches"


func run() -> void:
	_names()
	_weather()
	_year()
	_land()
	_switches()
	await _stands()
	finished = true


func _names() -> void:
	check(Surfaces.names().size() <= 100, "no more surfaces than the shader has room for", str(Surfaces.names().size()))
	var full: Array = Pieces.names()
	check(full.size() > 100, "the kit of pieces is there", str(full.size()))
	var strange: Array[String] = []
	for name: String in full:
		for part: Dictionary in Pieces.parts(name):
			if not Surfaces.has(part["surface"]):
				strange.append("%s: %s" % [name, part["surface"]])
	same(strange, [] as Array[String], "every piece is made of surfaces there are")
	var kept: Array = []
	for file: String in ["pieces_plain", "carved_plain"]:
		var plain: Node = (load("res://assets/world/%s.glb" % file) as PackedScene).instantiate()
		kept.append_array(plain.find_children("*", "MeshInstance3D", true, false).map(func(n: Node) -> String: return str(n.name)))
		plain.free()
	same(full.filter(func(n: String) -> bool: return not kept.has(n)), [], "the plain kit for weaker machines has every piece too")
	var marks: Dictionary = Places.table()["landmarks"]
	same(marks.keys().filter(func(kind: String) -> bool: return not full.has("mark_" + str(marks[kind]["form"]))), [], "every landmark has its carved piece")
	var ways: Dictionary = Architecture.table()["ways"]
	check(ways.size() >= 3, "people build in at least three ways")
	for way: String in ways:
		var s: Dictionary = ways[way]
		check(["wall", "low", "post", "post_low", "roof", "ridge"].all(func(k: String) -> bool: return Pieces.has(s[k])), "%s: walls, posts and roofs are pieces of the kit" % way)
		check(Surfaces.has(s["gable"]) and Surfaces.has(s["floor"]) and (s["grades"] as Array).size() == 3, "%s: gable, floor and three grades" % way)
	var lands: Dictionary = Tables.table("home_ground")["lands"]
	for land: String in lands:
		var look: Dictionary = lands[land]
		check(ways.has(Architecture.table()["by_wall"].get(look["house"][0], "highland")) and (look["floor"] as Array).all(func(f: String) -> bool: return Surfaces.has(f)),
			"%s has a way to build and floors to stand on" % land)


func _weather() -> void:
	var wet: int = 0
	var white: int = 0
	var clear: int = 0
	for h: int in 600:
		var a: Dictionary = Weather.at(4812, h, "")
		if a != Weather.at(4812, h, ""):
			check(false, "the same hour has the same weather")
			return
		wet += int(a["rain"] > 0.3)
		clear += int(a["dull"] < 0.2)
		white += int(Weather.at(4812, h, "snow")["snow"] > 0.3)
	check(wet > 30 and clear > 200, "it rains now and then and is mostly fair", "%d wet, %d clear of 600" % [wet, clear])
	check(white > 30 and Weather.at(4812, 10.0, "dust")["rain"] == 0.0, "cold lands get snow, dry ones no rain")
	check(range(0, 200, 7).any(func(h: int) -> bool: return Weather.at(1, h, "") != Weather.at(2, h, "")), "another world has other weather")
	var s: GameSession = account(4812, 4)
	var back: GameSession = GameSession.from_dict(s.to_dict())
	same(Weather.at(back.root, back.clock.hours, ""), Weather.at(s.root, s.clock.hours, ""), "and saving does not change it")


## Heights of the country round a home, asked twice with another home in between.
func _heights(id: String, c: ThreeTerraceCitadel, s: GameSession) -> Array[float]:
	s.citadel.dimension = id
	c.fit_layout()
	Surroundings._prepare()
	var out: Array[float] = []
	for i: int in 24:
		out.append(Surroundings.height(Vector2(-150 + i * 13, -120 + (i * 37) % 230)))
	return out


func _land() -> void:
	var g: Node = suite.root.get_node("GameState")
	var before: Variant = g.session
	var s: GameSession = account(5152, 4)
	g.session = s
	var c: ThreeTerraceCitadel = (load("res://render/citadel/ThreeTerraceCitadel.tscn") as PackedScene).instantiate()
	suite.root.add_child(c)
	var a: Array[float] = _heights("own:2:101", c, s)
	var b: Array[float] = _heights("own:2:202", c, s)
	check(a != b, "two homes lie in different country")
	same(_heights("own:2:101", c, s), a, "and the first is the same when it is seen again")
	c.free()
	g.session = before


func _switches() -> void:
	var was: String = Quality.level
	for l: String in Quality.LEVELS:
		check(Quality.TABLE[l].keys() == Quality.TABLE["high"].keys() and Quality.LABELS.has(l), "%s sets everything the others set" % l)
	for e: String in Quality.EFFECTS:
		Quality.set_effect(e, false)
		var off: bool = not Quality.effect(e)
		Quality.set_effect(e, true)
		check(off and Quality.effect(e), "%s can be switched off and on" % e)
	Quality.level = was


## Every building at every level in all three ways of building, and no two of them in each other's way.
func _stands() -> void:
	var g: Node = suite.root.get_node("GameState")
	var before: Variant = g.session
	var seen: Dictionary = {}
	for seed_value: int in [101, 202, 303, 404, 505, 606, 4812]:
		g.new_account(seed_value, "Standard")
		var s: GameSession = g.session
		for id: String in HomePlan.buildings():
			var free: String = s.ground_for(id)
			if free != "":
				s.citadel.plots[id] = free
		var c: ThreeTerraceCitadel = (load("res://render/citadel/ThreeTerraceCitadel.tscn") as PackedScene).instantiate()
		suite.root.add_child(c)
		c.fit_layout()
		c.show_built({}, s.citadel.plots)
		var way: String = Architecture.way()
		var stands: Dictionary = {}
		var empty: Array[String] = []
		for id: String in CitadelState.rows():
			if not ThreeTerraceCitadel.PADS.has(id) or (HomePlan.buildings().has(id) and not s.citadel.plots.has(id)):
				continue
			var most: int = int(CitadelState.rows()[id]["max_level"])
			var sizes: Array[int] = []
			for level: int in range(0 if int(CitadelState.rows()[id]["build_cost"]) > 0 else 1, most + 1):      # what costs nothing stands from the start
				if seen.has(way) and level < most:
					continue
				var k: CitadelKit = CitadelKit.new()
				FacilityBuilder.build(k, id, level)
				var mesh: Mesh = k.node().mesh
				sizes.append(0 if mesh == null else range(mesh.get_surface_count()).reduce(func(n: int, i: int) -> int: return n + mesh.surface_get_array_len(i), 0))
				if level == most and sizes[-1] > 0:
					stands[id] = _foot(mesh, ThreeTerraceCitadel.PADS[id]["at"])
			if sizes.has(0) or (most > 1 and range(1, sizes.size()).any(func(i: int) -> bool: return sizes[i] == sizes[i - 1])):
				empty.append("%s %s" % [id, sizes])
		same(empty, [] as Array[String], "seed %d, %s: every building stands at every level and grows" % [seed_value, way])
		var clash: Array[String] = []
		for a: String in stands:
			for b: String in stands:
				if a < b and ThreeTerraceCitadel.terrace_of(ThreeTerraceCitadel.PADS[a]["at"]) == ThreeTerraceCitadel.terrace_of(ThreeTerraceCitadel.PADS[b]["at"]) and not Geometry2D.intersect_polygons(stands[a], stands[b]).is_empty():
					clash.append(a + " and " + b)
		same(clash, [] as Array[String], "seed %d: none stands in another" % seed_value)
		seen[way] = true
		c.queue_free()
		await suite.process_frame
	check(seen.size() >= 3, "all three ways of building came up", str(seen.keys()))
	g.session = before


func _foot(mesh: Mesh, pad: Vector3) -> PackedVector2Array:
	var low: PackedVector2Array = []
	for i: int in mesh.get_surface_count():
		for p: Vector3 in (mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if p.y > pad.y + 0.15 and p.y < pad.y + 2.2 and Vector2(p.x - pad.x, p.z - pad.z).length() < 6.6:
				low.append(Vector2(p.x, p.z))
	return Geometry2D.convex_hull(low)


func _year() -> void:
	var seen: Dictionary = {}
	for day: int in range(0, 28):
		var of: Vector3 = Year.at(4812, day * 24.0 + 20.0)
		if of.x + of.y + of.z > 1.001 or minf(of.x, minf(of.y, of.z)) < 0.0:
			check(false, "one season at a time", str(of))
		seen[Year.name_at(4812, day * 24.0)] = seen.get(Year.name_at(4812, day * 24.0), 0) + 1
	check(Year.NAMES.all(func(n: String) -> bool: return seen.get(n, 0) == 7), "four seasons, seven days each", str(seen))
	same(Year.at(4812, 30.0), Year.at(4812, 30.0 + 28 * 24.0), "and round again")
	check(range(1, 30).map(func(r: int) -> String: return Year.name_at(r, 0.0)).any(func(n: String) -> bool: return n != Year.name_at(1, 0.0)), "not every world begins in the same one")
	for h: int in range(0, 400, 3):
		var w: Dictionary = Weather.at(4812, h, "", 1.0)
		if w["rain"] > 0.0:
			check(false, "in winter it snows")
			return
	check(range(0, 400, 3).any(func(h: int) -> bool: return Weather.at(4812, h, "", 1.0)["snow"] > 0.3), "in winter rain falls as snow")
