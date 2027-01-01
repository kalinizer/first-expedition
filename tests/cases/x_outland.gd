extends TestCase
## Land won outside the old wall, what is made of it, and ground that is cleared. Nothing else in the world may move for it.


func title() -> String:
	return "More land, ground cleared, and furniture moved"


func run() -> void:
	_won()
	_many()
	_uses()
	_clearing()
	_kept()
	_drawn()
	_inside()
	_finger()
	finished = true


func _base(root: int) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.summon("normal")
	s.citadel.gold = 50000
	return s


func _take(s: GameSession, which: int = 0) -> int:
	var way: int = Outland.sides(s.citadel)[which]
	s.take_land(way)
	for i: int in 200:
		if Outland.site(s.citadel).is_empty():
			break
		Outland.work(s)
	return way


func _won() -> void:
	var s: GameSession = _base(71)
	check(not s.take_land(Outland.sides(s.citadel)[0])["ok"], "nobody goes outside before the fifth floor")
	s.floors_cleared = 5
	check(not s.assign_hero_to_station(s.heroes[0].hero_id, "dig")["ok"], "and there is nothing to dig")
	s.citadel.gold = 10
	check(not s.take_land(Outland.sides(s.citadel)[0])["ok"], "nor without Gold")
	s.citadel.gold = 1000
	check(not s.take_land(-1)["ok"], "nor just anywhere")
	var was: Dictionary = s.citadel.plan()
	var way: int = Outland.sides(s.citadel)[0]
	check(s.take_land(way)["ok"], "then they may")
	same(s.citadel.gold, 1000 - int(Outland.table()["gold"][0]), "it is paid")
	same(s.crew_job(), "land", "the crew has work")
	check(s.assign_hero_to_station(s.heroes[0].hero_id, "dig")["ok"], "somebody goes")
	same(s.citadel.plan()["outlines"][0], was["outlines"][0], "the wall stands where it stood until it is done")
	check(not s.take_land(Outland.sides(s.citadel)[0])["ok"], "one piece at a time")
	for i: int in int(Outland.table()["hours"][0]):
		Outland.work(s)
	check(s.citadel.land[0]["done"], "after so many hours it is done")
	same(s.heroes[0].station, "barracks", "and the shovel is put down")
	var now: Dictionary = s.citadel.plan()
	var old: PackedVector2Array = was["outlines"][0]
	var new: PackedVector2Array = now["outlines"][0]
	check(old[way].distance_to(new[way]) > 8.0, "the wall is farther out there")
	same(new[posmod(way + 24, 48)], old[posmod(way + 24, 48)], "and nowhere else")
	same(now["cells"], was["cells"], "no building has moved")
	same(Layout.ward_at(was, new[way].lerp(was["middles"][0], 0.1)), -1, "what was outside")
	same(Layout.ward_at(now, new[way].lerp(was["middles"][0], 0.1)), 0, "is inside")
	check(not s.take_land(Outland.sides(s.citadel)[0])["ok"], "the next piece waits for the tenth floor")


## On many worlds there is room for all four, clear of the other wards and the ways.
func _many() -> void:
	var least: int = 99
	for root: int in range(1, 41):
		var s: GameSession = GameSession.create(root, "Standard")
		HomeDimension.begin(s)
		s.floors_cleared = 30
		s.citadel.gold = 100000
		if not HomeDimension.planned(s.citadel.dimension):
			continue
		var n: int = 0
		while n < 4 and not Outland.sides(s.citadel).is_empty():
			_take(s)
			n += 1
		least = mini(least, n)
		var plan: Dictionary = s.citadel.plan()
		for t: int in [1, 2]:
			if not Geometry2D.intersect_polygons(plan["outlines"][0], plan["outlines"][t]).is_empty():
				check(false, "the new ground keeps clear of ward %d" % t, str(root))
		for p: Vector2 in plan["outlines"][0]:
			if not Rect2(plan["island"]["limits"][0], plan["island"]["limits"][1], plan["island"]["limits"][2], plan["island"]["limits"][3]).grow(0.1).has_point(p) and not (s.citadel.seed_plan()["outlines"][0] as PackedVector2Array).has(p):
				check(false, "the view reaches it", str(root))
	check(least >= 2, "every one of 40 worlds has room for two pieces at least", str(least))


## Whatever side it is on, everything that can be made of a piece has room on it.
func _uses() -> void:
	for root: int in range(1, 25):
		var any: GameSession = GameSession.create(root, "Standard")
		HomeDimension.begin(any)
		for way: int in Outland.sides(any.citadel):
			for use: String in Outland.uses():
				var plan: Dictionary = Outland.over(any.citadel.seed_plan(), [{"way": way, "hours": 0.0, "done": true, "use": use}])
				var bad: String = Layout.problem(any.citadel, plan, "0/" + use)
				if bad.contains("edge"):                 # a building close to the wall may be in the way, and the Master is told
					check(false, "%s on world %d at %d" % [use, root, way], bad)
	var s: GameSession = _base(72)
	s.floors_cleared = 30
	check(not s.use_land(0, "field")["ok"], "nothing is made of land nobody has")
	_take(s)
	_take(s)
	check(not s.use_land(0, "palace")["ok"], "nor something nobody knows")
	check(s.use_land(0, "field")["ok"], "a field", str(Outland.use_problem(s, 0, "field")))
	check(s.citadel.plan()["cells"].has("0/field"), "has a place of its own")
	check(not s.use_land(1, "field")["ok"], "one is enough")
	check(s.use_land(1, "graves")["ok"], "a graveyard")
	check(Neighbours.gives(s.citadel, "grief") < 0.0, "grief passes sooner", str(Neighbours.gives(s.citadel, "grief")))
	s.citadel.rations = 5.0
	Outland.dawn(s)
	check(Household.lying(s, "sacks") > 0.0, "the field feeds somebody, once it is carried in")
	check(Layout.problem(s.citadel, s.citadel.plan(), "0/field") == "", "it lies as it should")
	check(s.use_land(0, "open")["ok"] and not s.citadel.plan()["cells"].has("0/field"), "and it can be open ground again")
	var wet: bool = Outland.water(s.citadel)
	check(not s.use_land(0, "lookout" if wet else "jetty")["ok"], "a jetty wants water, a lookout a drop")
	check(s.use_land(0, "jetty" if wet else "lookout")["ok"], "the other one may be built")


func _clearing() -> void:
	var s: GameSession = _base(73)
	var plan: Dictionary = s.citadel.plan()
	var spot: Vector2 = Vector2.INF
	for i: int in 600:
		var p: Vector2 = (plan["middles"][0] as Vector2) + Vector2.from_angle(i * 2.4) * (i * 0.04)
		if Garden.at_fault(s.citadel, plan, "mark", 0, p) == "":
			spot = p
			break
	check(spot != Vector2.INF, "there is ground to clear")
	var one: Dictionary = Garden.thing("bare", 0, [spot])
	check(not s.lay_garden([one])["ok"], "nobody can say that it is clear already")
	check(s.lay_garden([Garden.thing("mark", 0, [spot])])["ok"], "it is marked")
	same(s.crew_job(), "clear", "and the crew has work")
	check(not Garden.lies(s.citadel.garden, 0, spot, 0.5), "what grows there still does")
	var scrap: int = s.citadel.scrap
	check(s.assign_hero_to_station(s.heroes[0].hero_id, "dig")["ok"], "somebody goes")
	for i: int in int(Garden.table()["clear"]["hours"]):
		Garden.work(s)
	same(s.citadel.garden[0]["kind"], "bare", "then it is clear")
	check(s.citadel.scrap > scrap, "some of it was of use")
	check(Garden.lies(s.citadel.garden, 0, spot, 0.5), "nothing grows there again")
	same(s.crew_job(), "", "the work is done")
	check(Garden.at_fault(s.citadel, s.citadel.plan(), "bench", 0, spot) == "", "and something can be put there")


func _kept() -> void:
	var s: GameSession = _base(74)
	s.floors_cleared = 10
	_take(s)
	s.use_land(0, "field")
	s.take_land(Outland.sides(s.citadel)[0])
	Outland.work(s)
	var back: CitadelState = CitadelState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(s.citadel.to_dict())))
	same(back.land, s.citadel.land, "saved and read again")
	same(back.plan()["outlines"], s.citadel.plan()["outlines"], "with the same wall")
	same(Outland.read_all([{"way": 3, "use": "palace"}, 7, {"way": 61, "use": ""}]).size(), 1, "nonsense is not read")


## The same world with and without: everything by chance stands where it stood.
func _drawn() -> void:
	var s: GameSession = _base(75)
	s.floors_cleared = 30
	ThreeTerraceCitadel.apply_layout(s.citadel.dimension, s.root, false, {}, [], [])
	var before: Array = []
	for i: int in 60:
		before.append(ThreeTerraceCitadel.seed_edge(0, Vector2.from_angle(i * 0.1)))
	_take(s)
	_take(s)
	s.use_land(0, "graves")
	s.use_land(1, "jetty" if Outland.water(s.citadel) else "lookout")
	ThreeTerraceCitadel.apply_layout(s.citadel.dimension, s.root, false, {}, [], s.citadel.land)
	var after: Array = []
	for i: int in 60:
		after.append(ThreeTerraceCitadel.seed_edge(0, Vector2.from_angle(i * 0.1)))
	same(after, before, "what is scattered by chance follows the old wall")
	for wish: String in ["Mourn", "Lounge"]:
		var at: Array = OutlandBuilder.spots(wish)
		check(not at.is_empty(), "people go there", wish)
		for p: Array in at:
			check(ThreeTerraceCitadel.on_ward(p[0], 0), "and stand inside the wall", wish)
	var k: CitadelKit = CitadelKit.new()
	OutlandBuilder.build(k, HomeDimension.row(s.citadel.dimension)["look"], Color.WHITE)
	check(k._points.size() > 100, "and it is there to be seen")
	ThreeTerraceCitadel.apply_layout("", 0)


## Furniture: as it was it is right, what is moved takes its seats along, and nobody is shut off from anything.
func _inside() -> void:
	for id: String in Inside.table():
		if id == "_note":
			continue
		same(Inside.shut_off({}, id), "", "one gets to everything in the %s" % id)
		for thing: String in Inside.things(id):
			var bad: String = Inside.problem({}, id, thing)
			if bad != "":
				check(false, "%s in the %s stands right as it was built" % [thing, id], bad)
	var s: GameSession = _base(4812)
	check(not s.move_inside("workshop", "stool", 100, 100, 0)["ok"], "nothing is moved in a house that is not there")
	check(not s.move_inside("mess", "table0", 10, 10, 0)["ok"], "nor through a wall")
	check(not s.move_inside("mess", "table0", 495, 355, 0)["ok"], "nor onto the other table")
	check(s.move_inside("mess", "table0", 165, 380, 0)["ok"], "a little to the front", str(s.move_inside("mess", "table0", 165, 380, 0).get("reason")))
	check(not s.move_inside("mess", "table0", 165, 380, 45)["ok"], "only by quarters")
	var back: CitadelState = CitadelState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(s.citadel.to_dict())))
	same(back.inside, s.citadel.inside, "saved and read again")
	same(Inside.read_all({"mess": {"table0": [1, 2], "throne": [1, 2, 0]}, "moon": {}}), {}, "nonsense is not read")
	ThreeTerraceCitadel.inside = {}
	ThreeTerraceCitadel.apply_layout(s.citadel.dimension, s.root)
	var was: Array = CitadelCrowd.moved(CitadelCrowd.SPOTS, "Eat")
	ThreeTerraceCitadel.inside = s.citadel.inside
	ThreeTerraceCitadel.apply_layout(s.citadel.dimension, s.root)
	var now: Array = CitadelCrowd.moved(CitadelCrowd.SPOTS, "Eat")
	var gone: int = 0
	for i: int in was.size():
		gone += int((was[i][0] as Vector3).distance_to(now[i][0]) > 0.2)
	same(gone, 4, "the four seats of that table went with it, the others stayed")
	var k: CitadelKit = CitadelKit.new()
	FacilityBuilder.build(k, "smithy", 1)
	check(not k.fires.is_empty() and k.fires.all(func(f: Dictionary) -> bool: return Vector2(f["at"].x, f["at"].z).distance_to(Vector2(ThreeTerraceCitadel.PADS["smithy"]["at"].x, ThreeTerraceCitadel.PADS["smithy"]["at"].z)) < 6.0),
		"the forge smokes where it stands, not where the first one stood")
	# A table turned by a quarter: whoever sat in front of it looks along
	var turned: Dictionary = {"mess": {"table0": [165, 380, 90]}}
	ThreeTerraceCitadel.inside = turned
	var home: Vector3 = CitadelCrowd.SPOTS["Eat"][0][0]
	check(ThreeTerraceCitadel.within(home).basis.z.dot(Vector3.RIGHT) > 0.9, "and turns with it")
	check(s.move_inside("mess", "all", 0, 0, 0)["ok"] and s.citadel.inside.is_empty(), "all as it was")
	ThreeTerraceCitadel.inside = {}
	ThreeTerraceCitadel.apply_layout("", 0)


## A finger on the drawing: taken where it is, put down where there is room, and held back by the wall.
func _finger() -> void:
	var f: InsideOverlay.FloorPlan = InsideOverlay.FloorPlan.new()
	f.id = "mess"
	f.size = Vector2(700, 540)
	var got: Array = []
	f.dropped.connect(func(thing: String, to: Vector2) -> void: got.append([thing, to]))
	var send: Callable = func(p: Vector2, press: int) -> void:
		var e: InputEventMouse = InputEventMouseMotion.new() if press == 2 else InputEventMouseButton.new()
		e.position = f._seen(Rect2(p, Vector2.ZERO)).position
		if press != 2:
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = press == 1
		f._gui_input(e)
	send.call(Vector2(1.5, 0.95), 1)
	send.call(Vector2(1.6, 1.2), 2)
	send.call(Vector2(1.6, 1.2), 0)
	check(got.size() == 1 and got[0][0] == "table1" and (got[0][1] as Vector2).distance_to(Vector2(1.6, 1.2)) < 0.04, "a table follows the finger", str(got))
	send.call(Vector2(1.5, 0.95), 1)
	send.call(Vector2(9.0, 0.95), 2)
	check(f._at.x < 2.3 and f._at.x > 2.1, "and stops at the wall", str(f._at))
	send.call(Vector2(9.0, 0.95), 0)
	got.clear()
	send.call(Vector2(0.0, 2.5), 1)
	send.call(Vector2(1.0, 2.5), 0)
	check(got.is_empty(), "bare floor is not moved")
	f.free()
