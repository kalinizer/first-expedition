extends TestCase
## Bases with a plan of their own (HomeMaker version 2): five hundred seeds in a row, over every land and every ending. No
## two buildings touch, everything can be walked to, every doorway can be seen, and no two bases have the same outline.

const FROM: int = 0
const COUNT: int = 100              # and x_plans_b to e have the other four hundred


func title() -> String:
	return "Base plans: seeds %d to %d, their wards, ways and plots" % [_from(), _from() + COUNT - 1]


func _from() -> int:
	return FROM


func run() -> void:
	_plans()
	_laid()
	_chosen()
	finished = true


func _plans() -> void:
	var ends: Array = Tables.table("one_world")["ends"].keys()
	var lands: Array = (Tables.table("one_world")["lands"] as Array).map(func(l: Dictionary) -> String: return l["kind"])
	var ways: Dictionary = {}
	var by_land: Dictionary = {}
	var shapes: Dictionary = {}
	var bad: Array[String] = []
	var late: int = 0
	var steps: Array[float] = []
	var turned: int = 0
	var things: int = 0
	for i: int in COUNT:
		var root: int = _from() + i
		var kind: String = lands[i % lands.size()]
		var plan: Dictionary = HomePlan.make(root, kind)
		for f: String in HomePlan.faults(plan):
			bad.append("%d: %s" % [root, f])
		late += int(int(plan["tries"]) > 40)
		ways[plan["archetype"]] = int(ways.get(plan["archetype"], 0)) + 1
		by_land[kind + plan["archetype"]] = true
		shapes[var_to_str([plan["middles"], plan["radii"]]).hash()] = true
		steps.append(float(plan["heights"][1]))
		steps.append(float(plan["heights"][2]) - float(plan["heights"][1]))
		if plan["plots"].size() != 8:
			bad.append("%d: %d plots" % [root, plan["plots"].size()])
		if HomePlan.share_out(plan, HomePlan.buildings()).size() != HomePlan.buildings().size():
			bad.append("%d: no plot for every building" % root)
		for id: String in plan["cells"]:
			things += 1
			turned += int(absf(plan["cells"][id]["yaw"]) > 0.05)
	check(bad.is_empty(), "%d plans without one fault: nothing overlaps, everything is reached, every doorway is seen" % COUNT, "%d: %s" % [bad.size(), ", ".join(bad.slice(0, 5))])
	same(lands.size(), 18, "made for all eighteen lands")
	same(ends.size(), 14, "and there are fourteen endings to lay over them")
	same(ways.size(), 6, "all six ways to lie turn up: %s" % str(ways))
	check(by_land.size() > 40, "and one land lies in several of them", str(by_land.size()))
	same(shapes.size(), COUNT, "no two have the same outline")
	check(steps.min() >= 2.5 - 0.001 and steps.max() <= 5.5 + 0.001 and steps.max() - steps.min() > 2.0, "a ward lies 2.5 to 5.5 m above the last", "%.2f to %.2f" % [steps.min(), steps.max()])
	check(turned > things * 0.6, "most buildings are turned to what lies in front of them", "%d of %d" % [turned, things])
	check(late <= 3, "and hardly any seed needs another's plan", str(late))


## The same ground as the rest of the game sees it: people, beds, lanterns, and the way between any two buildings.
func _laid() -> void:
	var walks: TestCase = (load("res://tests/cases/x_lobby.gd") as GDScript).new()
	walks.suite = suite
	var bad: Array[String] = []
	var ends: Dictionary = {}
	for i: int in 16:
		var root: int = _from() + i * 6
		var id: String = HomeDimension.roll(root)
		ends[HomeDimension.row(id)["end"] if HomeDimension.row(id).has("end") else ""] = true
		ThreeTerraceCitadel.apply_layout(id, root)
		ThreeTerraceCitadel.apply_plots({})
		for b: String in HomePlan.buildings():
			if ThreeTerraceCitadel.PADS[b]["at"].y > -10.0:
				bad.append("%d: %s stands before it has a plot" % [root, b])
		ThreeTerraceCitadel.apply_plots(HomePlan.share_out(HomeDimension.row(id)["plan"], HomePlan.buildings()))
		for p: Vector3 in _spots():
			var ward: int = ThreeTerraceCitadel.terrace_of(p)
			var g: Vector3 = ThreeTerraceCitadel.RING[ward]
			var by: Vector2 = Vector2(p.x - g.x, p.z - g.y)
			var floor_y: float = ThreeTerraceCitadel.FLOOR[ward]
			if by.length() > ThreeTerraceCitadel.edge(ward, by) - 0.8 or p.y < floor_y - 0.01 or p.y > floor_y + 1.8:
				bad.append("%d: off the floor %s" % [root, p])
			elif absf(ThreeTerraceCitadel.height_at(p.x, p.z) - floor_y) > 0.01:
				bad.append("%d: under a way up %s" % [root, p])
		if i % 4 == 0:
			walks._ways()
	check(bad.is_empty(), "in 16 of them every station, seat, bed and lantern is on a floor, clear of the ways up", "%d: %s" % [bad.size(), ", ".join(bad.slice(0, 6))])
	ThreeTerraceCitadel.apply_layout("", 0)


## Building on a plan: any plot with the room, never one that would leave a later building without ground, and it is paid for.
func _chosen() -> void:
	var stuck: Array[String] = []
	var near: int = 0
	var rng: DeterministicStream = DeterministicStream.derive(_from(), "TEST", 0)
	for i: int in 10:
		var s: GameSession = account(_from() + i, 3)
		s.citadel.dimension = HomeDimension.roll(_from() + i)
		s.citadel.levels["barracks"] = 1
		var order: Array = rng.shuffled(HomePlan.buildings())
		for id: String in order:
			s.opened.append(id)
			var open: Array[String] = s.citadel.spots_for(id)
			if open.is_empty():
				stuck.append("%d: nowhere for %s" % [_from() + i, id])
				continue
			var plot: String = rng.pick(open)
			s.citadel.gold = 100000
			var cost: int = s.build_cost(id, plot)
			var plain: int = 0
			for other: String in open:
				if s.citadel.side_at(other) != "stairs":
					plain = s.build_cost(id, other)
			if s.citadel.side_at(plot) == "stairs" and plain > 0:
				near += 1
				if cost >= plain:
					stuck.append("%d: %s is no cheaper by the stairs" % [_from() + i, id])
			if not s.upgrade_facility(id, plot)["ok"] or s.citadel.gold != 100000 - cost or s.citadel.spot_of(id) != plot:
				stuck.append("%d: %s not built as agreed" % [_from() + i, id])
			if s.citadel.level(id) != 1 or not s.citadel.spots_for(id).is_empty():
				stuck.append("%d: %s can be built twice" % [_from() + i, id])
		var back: GameSession = GameSession.from_dict(s.to_dict())
		if back.citadel.plots != s.citadel.plots:
			stuck.append("%d: the choice is not saved" % (_from() + i))
	check(stuck.is_empty(), "in any order, on any plot offered, all six find ground and cost what was said", ", ".join(stuck.slice(0, 5)))
	check(near > 2, "and by the stairs is cheaper", str(near))
	var auto: GameSession = account(_from() + 3, 3)
	auto.citadel.dimension = HomeDimension.roll(_from() + 3)
	for id: String in HomePlan.buildings():
		auto.opened.append(id)
		auto.citadel.gold = 100000
		auto.upgrade_facility(id)
	same(auto.citadel.plots.size(), HomePlan.buildings().size(), "whoever does not choose gets a plot all the same")


func _spots() -> Array[Vector3]:
	return ((load("res://tests/cases/x_dimensions.gd") as GDScript).new())._spots()
