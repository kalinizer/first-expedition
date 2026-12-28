extends TestCase
## Which dimension the settlement is in: old accounts keep the first one, each of the others is walkable and
## keeps its one rule, and laying one out leaves nothing behind.


func title() -> String:
	return "Dimensions: two other settlements, their ground and their rules"


func run() -> void:
	_which()
	_old()
	_ground()
	_vigil()
	_morning()
	await _stands()
	finished = true


func _which() -> void:
	var seen: Dictionary = {}
	for seed_value: int in 40:
		seen[HomeDimension.roll(seed_value)] = true
	same(seen.size(), 2, "both dimensions turn up")
	var s: GameSession = GameSession.create(4812, "Standard")
	same(s.citadel.dimension, "", "a session on its own is the first settlement")
	HomeDimension.begin(s)
	same(s.citadel.dimension, HomeDimension.roll(4812), "a new account gets the one its seed gives")
	check(str(s.notes[-1]["text"]).contains(HomeDimension.row(s.citadel.dimension)["name"]), "and is told where it is")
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
	for id: String in HomeDimension.ids():
		for seed_value: int in [1, 4812, 77, 90210]:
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
	for id: String in ["", "stillwater"]:
		var s: GameSession = _mourners(id)
		var k: String = s.bonds._key(s.heroes[0].hero_id, s.heroes[1].hero_id)
		s.advance_hour()
		gained.append(float(s.bonds.closeness.get(k, 0.0)))
		check(s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains("Ada")) == (id != ""), "%s: the two are %stold of at supper" % [id if id != "" else "first settlement", "" if id != "" else "not "])
	check(gained[1] >= gained[0] + float(HomeDimension.row("stillwater")["vigil_hours"]) - 0.001, "on the Stillwater, grieving for the same one brings two people closer", str(gained))


func _morning() -> void:
	for id: String in ["", "cinder"]:
		var s: GameSession = account(5151, 3)
		s.citadel.dimension = id
		check(not s.heroes[0].trait_known and not s.heroes[0].taste_known, "nobody is known on arrival")
		while s.clock.day() == 1 or s.clock.hour_of_day() < DilationClock.DAWN_HOUR:
			s.advance_hour()
		check(s.heroes.all(func(h: HeroData) -> bool: return h.trait_known == (id == "cinder") and h.taste_known == (id == "cinder")),
			"by the next dawn everybody on the Cinder Shelf is known" if id == "cinder" else "and in the first settlement they stay unknown")


## The island itself follows the account that is open, and rebuilds when that changes under it.
func _stands() -> void:
	var g: Node = suite.root.get_node("GameState")
	var before: Variant = g.session
	g.session = null
	var c: ThreeTerraceCitadel = (load("res://render/citadel/ThreeTerraceCitadel.tscn") as PackedScene).instantiate()
	suite.root.add_child(c)
	await suite.process_frame
	same(ThreeTerraceCitadel.dimension, "", "with nobody's account open the title stands on the first settlement")
	for id: String in ["stillwater", "cinder", ""]:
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
