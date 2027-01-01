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
