extends TestCase
## Where the settlement stands: a new account gets ground made for it alone, old accounts keep what they had, all of it
## is walkable and keeps its one rule, and laying one out leaves nothing behind.


func title() -> String:
	return "Dimensions: every account its own settlement, its ground and its rule"


func run() -> void:
	_which()
	_old()
	_made()
	_gives()
	_ground()
	_vigil()
	_morning()
	await _stands()
	finished = true


func _which() -> void:
	var seen: Dictionary = {}
	for seed_value: int in 40:
		seen[HomeDimension.roll(seed_value)] = true
	same(seen.size(), 40, "forty accounts stand on forty different grounds")
	var s: GameSession = GameSession.create(4812, "Standard")
	same(s.citadel.dimension, "", "a session on its own is the first settlement")
	HomeDimension.begin(s)
	same(s.citadel.dimension, HomeDimension.roll(4812), "a new account gets the one its seed gives")
	check(str(s.notes[-2]["text"]).contains(HomeDimension.row(s.citadel.dimension)["name"]) and s.notes[-1]["text"] == HomeDimension.row(s.citadel.dimension)["gives_text"],
		"and is told where it is, and what the ground gives and takes")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	check(back.citadel.dimension == s.citadel.dimension and bytes(back) == bytes(s), "which is saved")
	same(HomeDimension.variant(4812, "cinder"), HomeDimension.variant(4812, "cinder"), "the small changes inside it come from the seed")
	check(HomeDimension.variant(4812, "cinder") != HomeDimension.variant(4813, "cinder"), "and differ from seed to seed")


func _old() -> void:
	for f: String in ["base", "raid"]:
		var r: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_%s.sav" % f)
		var s: GameSession = GameSession.from_dict(r["data"])
		same(s.citadel.dimension, "", "the 0.1 %s save keeps the first settlement" % f)
		for i: int in 30:
			s.advance_hour()
		same(GameSession.from_dict(s.to_dict()).citadel.dimension, "", "and still does after being saved again")


## Every place anybody stands, in the layout as it is now.
func _spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for id: String in ThreeTerraceCitadel.PADS:
		if id != "dig":
			out.append(ThreeTerraceCitadel.PADS[id]["at"])
	out.append_array(ThreeTerraceCitadel.RUINS.values())
	for table: Dictionary in [CitadelCrowd.SPOTS, CitadelCrowd.KEEP_SPOTS]:
		for wish: String in table:
			if wish != "Dig":
				for spot: Array in CitadelCrowd.moved(table, wish):
					out.append(spot[0])
	for i: int in 20:
		out.append(FacilityBuilder.bed_at(i))
	for i: int in 10:
		out.append(FacilityBuilder.suite_at(i))
	out.append_array(ThreeTerraceCitadel.EMPTY_BEDS)
	for i: int in ThreeTerraceCitadel.LANTERNS:
		out.append(ThreeTerraceCitadel.lantern_at(i))
	return out


func _picture() -> String:
	return var_to_str([ThreeTerraceCitadel.RING, ThreeTerraceCitadel.FLIGHTS, ThreeTerraceCitadel.PADS, ThreeTerraceCitadel.ROOMS, ThreeTerraceCitadel.ROUND,
		ThreeTerraceCitadel.RUINS, ThreeTerraceCitadel.GROUND, _spots(), ThreeTerraceCitadel.ISLAND_FOCUS, ThreeTerraceCitadel.CAMERA_LIMITS])


func _ground() -> void:
	ThreeTerraceCitadel.apply_layout("", 0)
	var home: String = _picture()
	var walks: TestCase = (load("res://tests/cases/x_lobby.gd") as GDScript).new()
	walks.suite = suite
	for id: String in HomeDimension.ids() + ["own"]:
		for seed_value: int in [1, 4812, 77, 90210] if id != "own" else [1, 2, 3, 4812, 77, 90210]:
			if id.begins_with("own"):
				id = "own:1:%d" % seed_value           # plans of their own (version 2) have x_base_plan
			ThreeTerraceCitadel.apply_layout(id, seed_value)
			var bad: Array[String] = []
			for i: int in 3:
				for j: int in range(i + 1, 3):
					var a: Vector3 = ThreeTerraceCitadel.RING[i]
					var b: Vector3 = ThreeTerraceCitadel.RING[j]
					if Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) < a.z + b.z:
						bad.append("wards %d and %d overlap" % [i, j])
			for p: Vector3 in _spots():
				var ward: int = ThreeTerraceCitadel.terrace_of(p)
				var g: Vector3 = ThreeTerraceCitadel.RING[ward]
				var floor_y: float = [ThreeTerraceCitadel.LOW, ThreeTerraceCitadel.MID, ThreeTerraceCitadel.HIGH][ward]
				if Vector2(p.x - g.x, p.z - g.y).length() > g.z - 0.8 or p.y < floor_y - 0.01 or p.y > floor_y + 1.8:
					bad.append("off the floor %s" % p)
				elif absf(ThreeTerraceCitadel.height_at(p.x, p.z) - floor_y) > 0.01:
					bad.append("under a stair %s" % p)
			check(bad.is_empty(), "%s, seed %d: every station, seat, bed and lantern is on a ward's floor, clear of the stairs" % [id, seed_value], ", ".join(bad.slice(0, 5)))
			walks._ways()
		ThreeTerraceCitadel.apply_plots({"altar": "workshop", "workshop": "altar", "arena": "quarters", "quarters": "arena", "gifts": "tactics", "tactics": "gifts"})
		check(ThreeTerraceCitadel.PADS["workshop"]["at"] == ThreeTerraceCitadel.GROUND["altar"], "%s: traded ground still trades" % id)
		walks._ways()
	ThreeTerraceCitadel.apply_layout("", 0)
	check(_picture() == home, "and the first settlement comes back exactly as it was")
	check(ThreeTerraceCitadel.PADS["smithy"]["at"] == Vector3(33.4, 5.0, -22.0) and ThreeTerraceCitadel.RING[2] == Vector3(-19, -24, 17.5), "with its ground where it always was")


## Thousands of made grounds: no two alike, nobody in a wall or under a stair, and all of it fits the screen and the map.
func _made() -> void:
	var looks: Dictionary = {}
	var names: Dictionary = {}
	var axes: Dictionary = {}
	var plans: Dictionary = {}
	var plain: int = 0
	for i: int in 1200:
		var row: Dictionary = HomeMaker.row(i * 7919 - 9000, 1)
		looks[var_to_str([row["rings"], row["places"], row["look"]]).hash()] = true
		names[row["name"]] = true
		plans[var_to_str([row["rings"], row["places"]]).hash()] = true
		plain += int((row["places"][0] as Dictionary).is_empty())
		for axis: String in ["hold", "heart", "well", "head", "around", "mark", "air", "edge", "lie"]:
			axes[axis + str(row["look"][axis])] = true
		axes["below" + str(row["below"]["mode"])] = true
	same(looks.size(), 1200, "twelve hundred seeds, twelve hundred grounds")
	check(plain < 12 and plans.size() >= 1200 - plain, "and twelve hundred floor plans, colours and names not counted", "%d plans, %d fell back to the old one" % [plans.size(), plain])
	check(names.size() > 1120, "and hardly two with the same name", str(names.size()))
	same(axes.size(), 6 + 6 + 5 + 7 + 12 + 12 + 8 + 7 + 5 + 8, "every part there is turns up somewhere")
	HomeMaker._made.clear()
	var again: String = var_to_str(HomeMaker.row(4812, 1))
	HomeMaker._made.clear()
	same(var_to_str(HomeMaker.row(4812, 1)), again, "the same seed makes the same ground again")
	var bad: Array[String] = []
	var small: Array[String] = []
	for i: int in 250:
		var root: int = i * 104729 + 13
		ThreeTerraceCitadel.apply_layout("own:1:%d" % root, root)
		var wrong: String = _wrong()
		if wrong != "":
			bad.append("%d %s" % [root, wrong])
		for t: int in 3:
			if WardMap.ring(t).z * 2.0 < 47.0:
				small.append("%d ward %d %.1f" % [root, t, WardMap.ring(t).z * 2.0])
	check(bad.is_empty(), "in 250 of them every station, seat, bed and lantern is on a floor, clear of the stairs", ", ".join(bad.slice(0, 5)))
	check(small.is_empty(), "and every ward on the map is as wide as a fingertip", "%d: %s" % [small.size(), ", ".join(small.slice(0, 5))])
	ThreeTerraceCitadel.apply_layout("", 0)


## What is wrong with the layout as it is now, or "".
func _wrong() -> String:
	for i: int in 3:
		for j: int in range(i + 1, 3):
			var a: Vector3 = ThreeTerraceCitadel.RING[i]
			var b: Vector3 = ThreeTerraceCitadel.RING[j]
			if Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) < a.z + b.z + 4.0:
				return "wards %d and %d touch" % [i, j]
	for p: Vector3 in _spots():
		var ward: int = ThreeTerraceCitadel.terrace_of(p)
		var g: Vector3 = ThreeTerraceCitadel.RING[ward]
		var floor_y: float = [ThreeTerraceCitadel.LOW, ThreeTerraceCitadel.MID, ThreeTerraceCitadel.HIGH][ward]
		if Vector2(p.x - g.x, p.z - g.y).length() > g.z - 0.8 or p.y < floor_y - 0.01 or p.y > floor_y + 1.8:
			return "off the floor %s" % p
		if absf(ThreeTerraceCitadel.height_at(p.x, p.z) - floor_y) > 0.01:
			return "under a stair %s" % p
	return ""


## The first seed whose ground keeps this rule.
static func _own(rule: String) -> String:
	var i: int = 1
	while HomeMaker.row(i)["rule"] != rule:
		i += 1
	return HomeDimension.roll(i)


## The land gives one thing and the ending takes another, and both can be felt.
func _gives() -> void:
	var seen: Dictionary = {}
	for i: int in 400:
		var g: Dictionary = HomeMaker.row(i)["gives"]
		if g.size() != 2:
			seen["one of a kind"] = i
		for work: String in g:
			seen["%s %s" % [work, "costs" if (float(g[work]) > 1.0) == (work == "build") else "gives"]] = true
	check(not seen.has("one of a kind") and seen.size() == 14, "every ground gives one thing and takes another, and all seven come up both ways", str(seen.keys()))
	for work: String in ["build", "heal"]:
		var i: int = 0
		while float((HomeMaker.row(i)["gives"] as Dictionary).get(work, 1.0)) <= 1.0:
			i += 1
		var s: GameSession = account(5160, 2)
		var before: float = float(s.build_cost("mess")) if work == "build" else s.healing_rate(s.heroes[0], "infirmary")
		s.citadel.dimension = HomeDimension.roll(i)
		var after: float = float(s.build_cost("mess")) if work == "build" else s.healing_rate(s.heroes[0], "infirmary")
		check(after > before * 1.05, "%s: the number itself changes" % work, "%.2f to %.2f" % [before, after])


func _mourners(dimension: String) -> GameSession:
	var s: GameSession = account(5150, 4)
	s.citadel.dimension = dimension
	calm(s)
	for h: HeroData in s.heroes.slice(0, 2):
		s.mourning[h.hero_id] = 200
		s.grief_for[h.hero_id] = {"id": "gone", "name": "Ada", "kind": "comrade", "weight": 1.0}
	while s.clock.hour_of_day() != int(Tables.table("bonds")["company"]["supper_hour"]) - 1:
		s.clock.hours += 1
	return s


func _vigil() -> void:
	var gained: Array[float] = []
	for id: String in ["", "stillwater", _own("vigil")]:
		var s: GameSession = _mourners(id)
		var k: String = s.bonds._key(s.heroes[0].hero_id, s.heroes[1].hero_id)
		s.advance_hour()
		gained.append(float(s.bonds.closeness.get(k, 0.0)))
		check(s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains("Ada")) == (id != ""), "%s: the two are %stold of at supper" % [id if id != "" else "first settlement", "" if id != "" else "not "])
	check(minf(gained[1], gained[2]) >= gained[0] + float(HomeDimension.row("stillwater")["vigil_hours"]) - 0.001, "on the Stillwater, grieving for the same one brings two people closer", str(gained))


func _morning() -> void:
	for id: String in ["", "cinder", _own("morning")]:
		var s: GameSession = account(5151, 3)
		s.citadel.dimension = id
		check(not s.heroes[0].trait_known and not s.heroes[0].taste_known, "nobody is known on arrival")
		while s.clock.day() == 1 or s.clock.hour_of_day() < DilationClock.DAWN_HOUR:
			s.advance_hour()
		check(s.heroes.all(func(h: HeroData) -> bool: return h.trait_known == (id != "") and h.taste_known == (id != "")),
			"by the next dawn everybody is known: %s" % id if id != "" else "and in the first settlement they stay unknown")


## The island itself follows the account that is open, and rebuilds when that changes under it.
func _stands() -> void:
	var g: Node = suite.root.get_node("GameState")
	var before: Variant = g.session
	g.session = null
	var c: ThreeTerraceCitadel = (load("res://render/citadel/ThreeTerraceCitadel.tscn") as PackedScene).instantiate()
	suite.root.add_child(c)
	await suite.process_frame
	same(ThreeTerraceCitadel.dimension, "", "with nobody's account open the title stands on the first settlement")
	for id: String in ["stillwater", "cinder", "own:1:5152", "own:1:77", "own:1:-3", ""]:
		var s: GameSession = account(5152, 6)
		s.citadel.dimension = id
		g.session = s
		c.fit_layout()
		c.show_built(s.citadel.levels)
		c.show_lost(3)
		c.set_hour(21.0)
		await suite.process_frame
		check(ThreeTerraceCitadel.dimension == id and c.get_child_count() > 6, "%s is built when its account is opened" % (id if id != "" else "the first settlement"))
	var s: GameSession = account(5153, 1)
	s.citadel.dimension = "cinder"
	g.session = s
	c.fit_layout()
	c.queue_free()
	await suite.process_frame
	await suite.process_frame
	same(ThreeTerraceCitadel.dimension, "", "and leaving the island puts the ground back")
	g.session = before
