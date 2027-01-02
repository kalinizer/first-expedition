extends TestCase
## The Master puts buildings where they want them: what is allowed, what follows from it, and that it is kept.


func title() -> String:
	return "Layout: buildings anywhere"


func run() -> void:
	_moving()
	_refusals()
	_open_ground()
	_swaps()
	_kept()
	_many()
	_dress()
	_garden()
	_place()
	_picture()
	finished = true


func _base(root: int) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.wards["2"]["state"] = Wards.UNLOCKED
	s.citadel.wards["3"]["state"] = Wards.UNLOCKED
	return s


## The first spot on a fine net where this may stand, farther than `far` metres from where it is.
func _spot(s: GameSession, key: String, far: float) -> Dictionary:
	var from: Vector2 = Layout.spot(s.citadel.plan(), key)["at"]
	for y: int in range(-50, 50, 3):
		for x: int in range(-60, 60, 3):
			var at: Vector2 = Vector2(x, y)
			if at.distance_to(from) > far and Layout.ward_at(s.citadel.plan(), at) >= 0:
				var r: Dictionary = Layout.put(s.citadel, s.citadel.laid, key, at, 0.0)
				if r["problem"] == "":
					return r
	return {}


func _moving() -> void:
	var s: GameSession = _base(71)
	var c: CitadelState = s.citadel
	var base: Dictionary = HomeDimension.row(c.dimension)["plan"]
	var before: String = str(base)
	var r: Dictionary = _spot(s, "1/smithy", 6.0)
	check(not r.is_empty(), "there is room for the smithy somewhere else")
	check(s.lay_out(r["laid"])["ok"], "and it may go there")
	var now: Dictionary = Layout.spot(c.plan(), "1/smithy")
	check((now["at"] as Vector2).distance_to(base["cells"]["1/smithy"]["at"]) > 6.0, "that is where it is now")
	same(now["size"], base["cells"]["1/smithy"]["size"], "as large as it was")
	same(str(base), before, "the plan of the seed is as it was")
	same(c.plan()["cells"]["1/mess"], base["cells"]["1/mess"], "and so is everything else")
	check(HomePlan.walk(c.plan(), c.plots, "smithy", "mess") != HomePlan.walk(base, c.plots, "smithy", "mess"), "the way to the kitchen has another length, and neighbours go by that")
	var line: Array[Vector3] = Layout.way(c.plan(), "0/barracks", "1/smithy")
	check(line.size() >= 4 and Layout.metres(line) > 5.0, "there is a way there from the beds", "%d corners, %.0f m" % [line.size(), Layout.metres(line)])
	check(s.lay_out(c.laid_before)["ok"] and Layout.spot(c.plan(), "1/smithy")["at"] == base["cells"]["1/smithy"]["at"], "one step back and it is where it was")


func _refusals() -> void:
	var s: GameSession = _base(72)
	var c: CitadelState = s.citadel
	var p: Dictionary = c.plan()
	var mess: Dictionary = p["cells"]["1/mess"]
	check(str(Layout.put(c, {}, "1/smithy", (mess["at"] as Vector2) + Vector2(5.5, 0), 0.0)["problem"]) != "", "not half into the Mess Hall")
	same(Layout.put(c, {}, "1/smithy", Vector2(400, 400), 0.0)["problem"], "It would stand over the edge", "not into the air")
	same(Layout.put(c, {}, "1/smithy", p["lanterns"], 0.0)["problem"], "The lanterns of the dead stand there", "not among the lanterns")
	check(str(Layout.put(c, {}, "1/mess", p["links"][0]["from"], 0.0)["problem"]) != "", "not in front of the stairs")
	var raw: Dictionary = {"1/smithy": {"ward": 1, "at": mess["at"], "yaw": 0.0, "size": Vector2(0.1, 0.1)}}
	check(not s.lay_out(raw)["ok"] and c.laid.is_empty(), "nobody makes a house small to fit it in")
	check(not s.lay_out({"0/crypt": Layout.place(0, 0, 0, 0)})["ok"] and not s.lay_out({"nothing": Layout.place(0, 0, 0, 0)})["ok"], "ruins and things that are not there do not move")
	c.wards["3"]["state"] = Wards.LOCKED_RUIN
	var keep: Vector2 = p["middles"][2]
	check(str(Layout.put(c, {}, "1/smithy", keep, 0.0)["problem"]) == "That ward is still a ruin", "and not onto a ward nobody has won back")
	check(Layout.movable(c).all(func(k: String) -> bool: return int(Layout.spot(p, k)["ward"]) < 2), "what stands up there cannot be picked up either")


func _open_ground() -> void:
	var s: GameSession = _base(73)
	var c: CitadelState = s.citadel
	var moved: int = 0
	var refused: int = 0
	for plot: String in c.plan()["plots"]:
		var r: Dictionary = Layout.put(c, {}, "1/synthesis", c.plan()["plots"][plot]["at"], 0.0)
		if r["problem"] != "":
			refused += 1
			continue
		moved += int((r["laid"] as Dictionary).has(plot))
		check(s.lay_out(r["laid"])["ok"], "what put() proposes is accepted")
		check(HomePlan.share_out(c.plan(), HomePlan.buildings()).size() >= HomePlan.buildings().size() - 1, "there is still ground for what is not built yet")
		c.laid = {}
	check(moved >= 6, "open ground makes way for a building", "%d made way, %d could not" % [moved, refused])
	var gone: Dictionary = Layout.over(HomeDimension.row(c.dimension)["plan"], {"1/beds": Layout.place(Layout.AWAY, 0, 0, 0)})
	check(not (gone["cells"] as Dictionary).has("1/beds"), "flowers there is no room for are gone")
	check(not s.lay_out({"1/mess": Layout.place(Layout.AWAY, 0, 0, 0)})["ok"], "but a building is never thrown away")


## Dropped on another one they change places, when both can stand there.
func _swaps() -> void:
	var done: int = 0
	var tried: int = 0
	for root: int in range(80, 84):
		var s: GameSession = _base(root)
		var p: Dictionary = s.citadel.plan()
		for pair: Array in [["1/smithy", "1/mess"], ["1/infirmary", "0/memorial"], ["1/synthesis", "0/plaza"], ["1/synthesis", "1/infirmary"]]:
			tried += 1
			var r: Dictionary = Layout.put(s.citadel, {}, pair[0], Layout.spot(p, pair[1])["at"], 0.0)
			if r["problem"] == "" and r["with"] == pair[1]:
				done += 1
				check(s.lay_out(r["laid"])["ok"] and (Layout.spot(s.citadel.plan(), pair[1])["at"] as Vector2).distance_to(Layout.spot(p, pair[0])["at"]) < 0.01, "%d: %s and %s have changed places" % [root, pair[0], pair[1]])
				s.citadel.laid = {}
	check(done >= 4, "two buildings can change places", "%d of %d" % [done, tried])


func _kept() -> void:
	var s: GameSession = _base(74)
	var c: CitadelState = s.citadel
	check(s.keep_layout("As it came")["ok"] and not s.keep_layout("  ")["ok"], "a layout is kept under a name")
	check(s.lay_out(_spot(s, "1/smithy", 5.0)["laid"])["ok"] and s.keep_layout("Mine")["ok"], "and another")
	same(c.layouts.map(func(l: Dictionary) -> String: return l["name"]), ["As it came", "Mine"], "both are there")
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(back.citadel.laid == c.laid and back.citadel.layouts == c.layouts and back.citadel.laid_before == c.laid_before, "and after loading too")
	same(str(back.citadel.plan()), str(c.plan()), "with everything where it was")
	check(s.lay_out(c.layouts[0]["laid"])["ok"] and c.laid.is_empty(), "changing back to the first")
	check(s.lay_out(c.layouts[1]["laid"])["ok"] and not c.laid.is_empty(), "and again to the second")
	var sent: Variant = CommandGate.open("lay_out", JSON.parse_string(JSON.stringify(CommandGate.pack([c.laid]))))
	check(sent["why"] == "" and sent["args"][0] == c.laid, "it arrives at a server exactly as it was sent")
	for bad: Variant in [[{"1/smithy": [1, 0, 0]}], [{"1/smithy": [1, 1e12, 0, 0]}], [{"1/smithy": [7, 0, 0, 0]}], [{"1/smithy": {"size": 3}}], [[1]], [3]]:
		check(CommandGate.open("lay_out", bad)["why"] != "", "nonsense is turned away: %s" % str(bad))


## In many settlements: nearly every building can go somewhere else, and deciding it takes no time anybody would feel.
func _many() -> void:
	var stuck: Array[String] = []
	var slow: float = 0.0
	for root: int in range(300, 306):
		var s: GameSession = _base(root)
		for key: String in ["0/barracks", "1/mess", "1/smithy", "2/promotion", "0/yard"]:
			if _spot(s, key, 3.0).is_empty():
				stuck.append("%d %s" % [root, key])
		var t: int = Time.get_ticks_usec()
		for i: int in 5:
			Layout.put(s.citadel, {}, "1/smithy", (Layout.spot(s.citadel.plan(), "1/smithy")["at"] as Vector2) + Vector2(0.1 * i, 0), 0.0)
		slow = maxf(slow, (Time.get_ticks_usec() - t) / 5000.0)
	check(stuck.size() <= 6, "nearly everything can go somewhere else", ", ".join(stuck))
	print("      letting go of a building takes %.0f ms" % slow)


## What a building is made of: only what the place has, kept with the save, and no rule notices.
func _dress() -> void:
	var s: GameSession = _base(4812)
	var c: CitadelState = s.citadel
	var before: Dictionary = c.to_dict()
	var counts: Dictionary = {}
	for root: int in range(1, 60):
		var of: String = HomeDimension.roll(root)
		for part: String in Dress.WORDS:
			var has: Array[String] = Dress.offers(of, part)
			check(has.size() >= 2 and has == Dress.offers(of, part), "%d has a choice of %s, and always the same" % [root, part])
			counts[str(has)] = true
	check(counts.size() > 60, "and places differ in it: %d" % counts.size())
	for part: String in ["walls", "roof", "door", "colour"]:
		for choice: String in Dress.rows(part):
			check(s.dress_building("barracks", part, choice)["ok"] == Dress.offers(c.dimension, part).has(choice), "%s %s only if it is to be had" % [part, choice])
		for choice: String in Dress.rows(part):
			if Dress.rows(part)[choice].has("show"):
				check(Surfaces.has(Dress.rows(part)[choice]["show"]), choice + " is a real surface")
	check(not s.dress_building("yard", "roof", "slate")["ok"] and not s.dress_building("arena", "colour", "bone")["ok"], "no roof without a roof, and nothing that is not built")
	var kept: CitadelState = CitadelState.new()
	kept.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(kept.dress == c.dress and c.dress.size() == 1, "the save keeps it")
	var hue: String = Dress.offers(c.dimension, "colour")[0]
	check(s.dress_building(Dress.ALL, "colour", hue)["ok"] and c.dress["yard"]["colour"] == hue and c.dress["mess"]["colour"] == hue, "all at once")
	for part: String in Dress.WORDS:
		check(s.dress_building(Dress.ALL, part, "")["ok"], "and back")
	check(c.dress.is_empty() and c.to_dict() == before, "nothing else in the base changed")
	ThreeTerraceCitadel.apply_layout(c.dimension, s.root)
	for id: String in Dress.table()["parts"]:
		for part: String in Dress.parts(id):
			for choice: String in Dress.rows(part):
				if part == "stone" and not Dress.rows(part)[choice].get("stone", false):
					continue
				ThreeTerraceCitadel.dress = {}
				var plain: CitadelKit = CitadelKit.new()
				FacilityBuilder.build(plain, id, 3)
				ThreeTerraceCitadel.dress = {id: {part: choice}}
				var k: CitadelKit = CitadelKit.new()
				FacilityBuilder.build(k, id, 3)
				check(k._points.size() > 100 and k.swap == {} and k.dyed == 0 and (k._uv2 != plain._uv2 or part == "stone" and choice == "marble" or choice in ["slate", "shingle", "ashlar", "lime", "timber", "planks"]), "%s with %s %s is another picture" % [id, part, choice])
				check(k.lamps.size() > 0 or plain.lamps.is_empty(), "with its light")
	ThreeTerraceCitadel.dress = {}
	ThreeTerraceCitadel.apply_layout("", 0)


## Paths, fences and flowers: where they may lie, what they cost, that people walk round them and that nobody is shut in.
func _garden() -> void:
	var s: GameSession = _base(4812)
	var c: CitadelState = s.citadel
	c.gold = 100000
	var outline: PackedVector2Array = c.plan()["outlines"][0]
	var laid: Array = []
	var rng: DeterministicStream = DeterministicStream.new(7)
	for kind: String in Garden.kinds().keys().filter(func(k: String) -> bool: return not k in ["trophy", "bare"]):      # the one is won, the other dug: x_outland
		for i: int in 400:
			var p: Vector2 = Vector2(rng.range_f(-20, 20), rng.range_f(-4, 34))
			var draws: bool = Garden.kinds()[kind].has("draw")
			var it: Dictionary = Garden.thing(kind, 0, [p, p + Vector2(2.5, 0.0)] if draws else [p], i, "")
			if Garden.wrong(c, laid + [it], 0) == "":
				laid.append(it)
				break
	same(laid.size(), Garden.kinds().size() - 2, "there is room for one of each")
	var gold: int = c.gold
	var due: int = Garden.cost([], laid)
	check(s.lay_garden(laid)["ok"] and c.gold == gold - due and due > 100, "and it costs what it says: %d" % due)
	check(s.lay_garden(laid)["ok"] and c.gold == gold - due, "nothing is paid twice")
	var kept: CitadelState = CitadelState.new()
	kept.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(kept.garden == c.garden, "the save keeps it")
	check(CommandGate._read("garden", JSON.parse_string(JSON.stringify(laid))) == laid, "it goes over the wire as it is")
	for bad: Variant in [[{"kind": "moat", "ward": 0, "line": [0, 0]}], [{"kind": "lamp", "ward": 5, "line": [0, 0]}], [{"kind": "lamp", "ward": 0, "line": [0, 0, 1]}], [{"kind": "fence", "ward": 0, "line": ["a", 0, 1, 2]}], "x", [{"kind": "lamp", "ward": 0, "line": [0.5, 0]}], [{"kind": "lamp", "ward": 0, "line": [0, 0], "hue": "no"}]]:
		check(CommandGate._read("garden", bad) == null, "and nothing else does")
	var smithy: Vector2 = Layout.spot(c.plan(), "0/barracks")["at"]
	check(not s.lay_garden([Garden.thing("lamp", 0, [smithy])])["ok"] and not s.lay_garden([Garden.thing("lamp", 0, [outline[0]])])["ok"], "not in a house and not over the edge")
	# A fence all round a door
	var it: Dictionary = Layout.spot(c.plan(), "0/barracks")
	var q: PackedVector2Array = HomePlan.quad(it["at"], (it["size"] as Vector2) + Vector2.ONE * 6.0, it["yaw"])
	var ring: Dictionary = Garden.thing("fence", 0, [q[0], q[1], q[2], q[3], q[0]])
	var plan: Dictionary = c.plan().duplicate()
	plan["garden"] = [ring]
	check(Layout.cut_off(c, plan) != "", "a fence round a house with no way in is noticed")
	# One across a way: people go round it
	check(s.lay_garden([])["ok"] and c.garden.is_empty(), "all of it can go")
	ThreeTerraceCitadel.apply_layout(c.dimension, s.root)
	var found: int = 0
	for i: int in 300:
		var a: Vector2 = Vector2(rng.range_f(-18, 18), rng.range_f(-2, 30))
		var fence: Dictionary = Garden.thing("fence", 0, [a, a + Vector2(5.0, 0)])
		var from: Vector2 = a + Vector2(2.5, -2.0)
		var to: Vector2 = a + Vector2(2.5, 2.0)
		if Garden.wrong(c, [fence], 0) != "" or Garden.at_fault(c, c.plan(), "lamp", 0, from) != "" or Garden.at_fault(c, c.plan(), "lamp", 0, to) != "":
			continue
		ThreeTerraceCitadel.apply_layout(c.dimension, s.root, false, {}, [fence])
		var line: Array[Vector3] = ThreeTerraceCitadel.path(Vector3(from.x, ThreeTerraceCitadel.FLOOR[0], from.y), Vector3(to.x, ThreeTerraceCitadel.FLOOR[0], to.y))
		var was: Vector2 = from
		for p: Vector3 in line:
			check(Geometry2D.segment_intersects_segment(was, Vector2(p.x, p.z), a, a + Vector2(5.0, 0)) == null, "nobody walks through a fence")
			was = Vector2(p.x, p.z)
		check(was.distance_to(to) < 0.01, "and they get there")
		found += 1
		if found == 6:
			break
	check(found >= 3, "tried %d fences" % found)
	ThreeTerraceCitadel.apply_layout("", 0)
	# A house is put on a lamp
	var r: Dictionary = _spot(s, "0/yard", 4.0)
	if not r.is_empty():
		var there: Dictionary = Layout.spot(Layout.over(HomeDimension.row(c.dimension)["plan"], r["laid"]), "0/yard")
		var lamp: Dictionary = Garden.thing("lamp", 0, [there["at"]])
		if Garden.wrong(c, [lamp], 0) == "":
			check(s.lay_garden([lamp])["ok"] and s.lay_out(r["laid"])["ok"] and c.garden.is_empty(), "the lamp goes when the yard comes")
	# What came back from a floor
	var spot_for: Vector2 = Vector2.INF
	for i: int in 400:
		var p: Vector2 = Vector2(rng.range_f(-40, 0), rng.range_f(5, 34))
		if spot_for == Vector2.INF and Garden.wrong(c, [Garden.thing("lamp", 0, [p]), Garden.thing("bench", 0, [p + Vector2(0.4, 0)])], 0) == "":
			spot_for = p
	var axe: Dictionary = Garden.thing("trophy", 0, [spot_for], 0, "axe")
	check(not s.lay_garden([axe])["ok"] and Garden.trophies(2, []).is_empty(), "no axe before the Chieftain is dead")
	s.floors_cleared = 3
	check(s.lay_garden([axe])["ok"] and not s.lay_garden([axe, axe])["ok"] and Garden.trophies(3, c.garden).is_empty() and Garden.trophies(30, c.garden).size() == (Garden.table()["trophies"] as Dictionary).size() - 1, "one of each after that")
	check(Place.gives(c, "composure") == 3.0, "and it does something for whoever arrives")
	check(Garden.read(JSON.parse_string(JSON.stringify(axe))) == axe and Garden.read({"kind": "trophy", "ward": 0, "line": [0, 0], "hue": ""}).is_empty(), "kept as it is")
	ThreeTerraceCitadel.apply_layout(c.dimension, s.root)
	for id: String in Garden.table()["trophies"]:
		var k: CitadelKit = CitadelKit.new()
		GardenBuilder.build(k, [Garden.thing("trophy", 0, [spot_for], 0, id)], HomeDimension.row(c.dimension)["look"], Color.WHITE)
		check(k._points.size() > 60, "%s can be seen" % id)
	ThreeTerraceCitadel.apply_layout("", 0)
	check(Garden.tidied([], "fence", 0, PackedVector2Array([Vector2.ZERO, Vector2(1, 0.1), Vector2(2, -0.1), Vector2(3, 0), Vector2(3, 3)]))["line"].size() == 6, "a shaky line becomes two straight ones")


## Where things stand does something, and people say so, and only what is true.
func _place() -> void:
	var s: GameSession = _base(4812)
	var c: CitadelState = s.citadel
	c.gold = 100000
	for i: int in 4:
		s.summon("normal")
	check(s.lay_out(_spot(s, "1/smithy", 5.0)["laid"])["ok"], "the smithy is moved")
	same((s.told["moved"] as Dictionary)["day"], s.clock.day(), "somebody had something to say about it")
	var bed: Dictionary = Layout.spot(c.plan(), "0/barracks")
	c.laid = {"1/smithy": Layout.rounded(0, (bed["at"] as Vector2) + HomePlan.turned(Vector2(10.6, 0), bed["yaw"]), bed["yaw"])}
	same(Place.gives(c, "sleep", 1), -0.07, "and is heard")
	check(Place.gives(c, "sleep", 3) == 0.0 and Neighbours.words(c, "barracks").size() > 0 and Neighbours.words(c, "smithy").size() > 0, "by those who sleep there, and the page says so")
	var a: Vector2 = bed["at"]
	var b: Vector2 = Layout.spot(c.plan(), "1/smithy")["at"]
	var hedge: Array = []
	for part: float in [0.5, 0.45, 0.55, 0.4, 0.6, 0.35, 0.65]:
		for wide: float in [0.6, 1.2]:
			var side: Vector2 = (b - a).orthogonal().normalized() * wide
			var h: Dictionary = Garden.thing("hedge", 0, [a.lerp(b, part) - side, a.lerp(b, part) + side])
			if hedge.is_empty() and Garden.wrong(c, [h], 0) == "":
				hedge = [h]
	check(not hedge.is_empty() and s.lay_garden(hedge)["ok"] and Place.gives(c, "sleep", 1) == 0.0, "a hedge between the two ends it")
	var said: Dictionary = {}
	var rng: DeterministicStream = DeterministicStream.new(3)
	var garden: Array = hedge.duplicate()
	for i: int in 3000:
		var p: Vector2 = a + Vector2(rng.range_f(-9, 9), rng.range_f(-9, 9))
		var one: Dictionary = Garden.thing("flowers" if garden.size() < 4 else "bench", 0, [p])
		if garden.size() >= 6:
			break
		if HomePlan._apart(Layout.corners(bed), p) < (2.9 if garden.size() < 4 else 99.0) and Garden.wrong(c, garden + [one], 0) == "":
			garden.append(one)
	check(s.lay_garden(garden)["ok"], "a garden before the windows")
	check(Place.gives(c, "ease") > 0.1 and Place.facts(c).size() >= 1, "does them good")
	var lines: Array = []
	for f: Dictionary in Place.facts(c):
		lines.append_array(f["say"])
	for end: String in ["far", "near"]:
		lines.append_array((table_of(end)))
	for day: int in 60:
		s.clock.hours += 24
		for h: HeroData in s.heroes:
			h.activity = "Eat"
			var t: String = Place.over(s, h)
			if t != "":
				said[t] = true
				same(t, Place.over(s, h), "the same all day")
	check(said.size() >= 4, "they talk about it: %s" % [said.keys()])
	check(Place.facts(CitadelState.new()).is_empty(), "nothing of this in a base laid out by hand")
	var quiet: int = 0
	for root: int in range(1, 41):
		quiet += int(Place.gives(_base(root).citadel, "sleep", 1) == 0.0)
	check(quiet >= 25, "%d of 40 homes are quiet as they come" % quiet)


func table_of(end: String) -> Array:
	return Place.table()[end]["say"]


## The picture of the house: what it is called on the disk, and that it never goes over an older one.
func _picture() -> void:
	var s: GameSession = _base(3)
	same(HousePicture.file_name(s), "First-Expedition-day-%d" % s.clock.day(), "a house without a name")
	s.base_name = "../Nan's: End?"
	check(not HousePicture.file_name(s).contains("/") and not HousePicture.file_name(s).contains(".") and HousePicture.file_name(s).begins_with("Nan-s-End"), "a name no disk takes: %s" % HousePicture.file_name(s))
	var folder: String = "user://pictures_test"
	var dot: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	var first: String = HousePicture.keep(dot, "one", ["/nowhere/at/all", folder])
	var second: String = HousePicture.keep(dot, "one", [folder])
	same([first, second], [folder + "/one.png", folder + "/one-2.png"], "where it can be written, and beside the older one")
	same(HousePicture.keep(dot, "one", ["/nowhere/at/all"]), "", "said when it cannot be")
	for path: String in [first, second, folder]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
