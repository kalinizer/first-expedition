extends TestCase
## Side rooms: that the number is the sum of what is listed, that who goes matters, that it is what is thrown for, and that nobody comes to
## more harm in there than it says.


func title() -> String:
	return "Side rooms that ask something of people"


func _with(id: String, seed_value: int = 500) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.floors_cleared = 5
	for h: HeroData in s.heroes:         # nobody stands out until a test says so
		h.personality_traits.clear()
		h.trait_known = true
		h.trauma = "Orphaned"
		h.composure = 50.0
		h.stress = 10.0
		h.strength = 14.0
		h.memories.clear()
	s.bonds.ties.clear()
	for a: HeroData in s.heroes:
		for b: HeroData in s.heroes:
			if a != b:
				s.bonds.closeness[SocialBondManager._key(a.hero_id, b.hero_id)] = 20.0
	TestRooms.unlock(s, id, 4)
	return s


func _ids(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for h: HeroData in s.heroes.slice(0, TestRooms.roles(s).size()):
		out.append(h.hero_id)
	return out


func _first(s: GameSession) -> Array:
	return s.heroes.slice(0, TestRooms.roles(s).size())


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func run() -> void:
	_numbers()
	_who_matters()
	_going_in()
	_refused()
	_days()
	_words()
	await _screen()
	finished = true


## Picked by hand on the screen: one tap for each role, the reasons, and what came of it.
func _screen() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: Array = [g.autosave, g.session]
	g.autosave = false
	for id: String in TestRooms.table()["rooms"]:
		var s: GameSession = _with(id)
		s.heroes[0].stress = 70.0
		g.session = s
		var port: SubViewport = SubViewport.new()
		port.size = Vector2i(747, 420)
		suite.root.add_child(port)
		var page: TestRoomOverlay = TestRoomOverlay.new()
		port.add_child(page)
		for h: HeroData in _first(s):
			page._pick(h.hero_id)
		for i: int in 6:
			await suite.process_frame
		var said: Array = page.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
		check(page.picked == _ids(s) and TestRooms.lines(s, _first(s)).all(func(t: String) -> bool: return said.has(t)), "%s: a tap for each, and every reason is on the screen" % id)
		var wide: bool = page.find_children("*", "Button", true, false).all(func(b: Node) -> bool: return (b as Control).get_global_rect().end.x < 748.0)
		check(wide and said.has("%d%%" % TestRooms.chance(s, _first(s), true)), "%s: with the number, and nothing off the side" % id)
		page._enter()
		await suite.process_frame
		check(TestRooms.open(s).is_empty(), "%s: and in they go" % id)
		port.queue_free()
		await suite.process_frame
	g.autosave = kept[0]
	g.session = kept[1]


func _numbers() -> void:
	for id: String in TestRooms.table()["rooms"]:
		var s: GameSession = _with(id)
		same(TestRooms.chance(s, _first(s)), int(TestRooms.row(s)["base"]), "%s: nothing for it and nothing against it is the number to begin with" % id)
		var sums: bool = true
		for n: int in 20:
			var c: GameSession = account(520 + n, 5)
			c.floors_cleared = 5
			TestRooms.unlock(c, id, 4)
			var sum: int = int(TestRooms.row(c)["base"])
			for r: Dictionary in TestRooms.reasons(c, _first(c)):
				sum += int(r["n"])
			sums = sums and TestRooms.chance(c, _first(c)) == clampi(sum, int(TestRooms.table()["least"]), int(TestRooms.table()["most"]))
		check(sums, "%s: the number is the sum of the reasons, for twenty houses" % id)
	var luck: GameSession = _with("dark")
	var kept: Dictionary = luck.to_dict()
	var held: int = 0
	for n: int in 300:
		var c: GameSession = GameSession.from_dict(kept)
		c.cursors["TESTROOM"] = n * 7
		held += int(c.enter_test_room(_ids(c))["held"])
	near(held / 300.0, TestRooms.chance(luck, _first(luck)) / 100.0, "and it is what is thrown for: %d of 300" % held, 0.09)


## The same room with other people is another number, and every reason says why.
func _who_matters() -> void:
	var s: GameSession = _with("weight")
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	var base: int = TestRooms.chance(s, [a, b])
	b.trauma = "Buried"
	check(TestRooms.chance(s, [a, b]) < base and TestRooms.chance(s, [b, a]) == base, "whoever was buried should not go under it, and can well hold it")
	b.trauma = "Orphaned"
	a.strength = 22.0
	check(TestRooms.chance(s, [a, b]) > base and TestRooms.chance(s, [b, a]) == base, "the strong one holds it")
	a.strength = 14.0
	s.bonds.bind(a, b, "bonded", "", "")
	check(TestRooms.chance(s, [a, b]) > base, "friends do it better")
	s.bonds.ties[0]["type"] = "sworn_enemies"
	check(TestRooms.chance(s, [a, b]) < base, "enemies do not")
	s.bonds.ties.clear()
	s.bonds.closeness.clear()
	check(TestRooms.chance(s, [a, b]) < base, "nor do strangers")
	s = _with("dark")
	var h: HeroData = s.heroes[0]
	base = TestRooms.chance(s, [h])
	h.remember({"kind": "saw_die", "day": 1, "floor": 4, "who": "Somebody", "who_id": "x"})
	check(TestRooms.chance(s, [h]) < base and TestRooms.lines(s, [h])[0].contains("Somebody"), "what they saw on that floor goes in with them")
	h.memories.clear()
	h.personality_traits.assign(["Timid"])
	h.trait_known = false
	check(TestRooms.chance(s, [h]) < base and TestRooms.chance(s, [h], true) == base, "what the Master does not know counts, and is not in the number shown")
	check(TestRooms.lines(s, [h]).size() == 1 and TestRooms.lines(s, [h])[0].contains(h.given_name()), "but that they do not know is", str(TestRooms.lines(s, [h])))
	s.enter_test_room(_ids(s))
	check(h.trait_known, "afterwards they do")


func _going_in() -> void:
	for id: String in TestRooms.table()["rooms"]:
		for yes: bool in [true, false]:
			var s: GameSession = _with(id)
			for n: int in 400:
				s.cursors["TESTROOM"] = n
				if _again(s).enter_test_room(_ids(s))["held"] == yes:
					break
			var twin: GameSession = _again(s)
			var prize: Dictionary = TestRooms.prize(s)
			var had: Dictionary = {}
			for k: String in prize:
				had[k] = int(s.citadel.get(k))
			var people: int = s.heroes.size()
			var r: Dictionary = s.enter_test_room(_ids(s))
			var paid: bool = prize.keys().all(func(k: String) -> bool: return int(s.citadel.get(k)) - int(had[k]) == (int(prize[k]) if yes else 0))
			var h: HeroData = s.heroes[0]
			check(r["held"] == yes and paid and s.heroes.size() == people and h.persistent_injuries.is_empty(), "%s: %s" % [id, "held, and the prize is what was shown" if yes else "not held, no prize and nobody hurt"])
			check((h.stress < 10.0) == yes and h.memories[-1]["kind"] == ("test_held" if yes else "test_failed") and TestRooms.open(s).is_empty(), "%s: they remember it, and the room is shut" % id)
			if (TestRooms.table()["rooms"][id]["roles"] as Array).size() > 1:
				var key: String = SocialBondManager._key(h.hero_id, s.heroes[1].hero_id)
				check((float(s.bonds.closeness[key]) > 20.0) == yes, "%s: and it lies between them" % id)
			same(str(twin.enter_test_room(_ids(twin))), str(r), "%s: the same after a save" % id)


func _refused() -> void:
	var s: GameSession = _with("door")
	var two: Array[String] = _ids(s)
	check(not s.enter_test_room([two[0]] as Array[String])["ok"], "one is not enough")
	check(not s.enter_test_room([two[0], two[0]] as Array[String])["ok"], "nobody does two things")
	check(not s.enter_test_room([two[0], "nobody"] as Array[String])["ok"], "somebody who is not here cannot go")
	s.heroes[0].fatigue = 95.0
	check(not s.enter_test_room(two)["ok"], "nor somebody who cannot stand")
	s.heroes[0].fatigue = 10.0
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	check(not s.enter_test_room(two)["ok"], "nor anybody while a squad is up")
	s = _with("door")
	s.testroom.erase("open")
	check(not s.enter_test_room(two)["ok"], "and nobody when there is no room")


func _days() -> void:
	var s: GameSession = account(530, 5)
	s.floors_cleared = 5
	var opened: Array[int] = []
	var seen: Dictionary = {}
	var fits: bool = true
	for i: int in 200:
		s.clock.hours += 24
		var had: int = int(s.testroom.get("day", 0))
		TestRooms.dawn(s)
		if int(s.testroom.get("day", 0)) != had:
			opened.append(s.clock.day())
			seen[TestRooms.open(s)["id"]] = true
			fits = fits and int(TestRooms.open(s)["floor"]) <= 5
	var gaps: Array = range(1, opened.size()).map(func(i: int) -> int: return opened[i] - opened[i - 1])
	check(opened.size() >= 5 and gaps.min() >= int(TestRooms.table()["rest"]) and fits, "a room now and then, on floors they have won: %d in 200 days" % opened.size())
	same(seen.size(), (TestRooms.table()["rooms"] as Dictionary).size(), "each of them in turn")
	var old: Dictionary = s.to_dict()
	old.erase("testroom")
	check(GameSession.from_dict(old).testroom.is_empty(), "a save from before loads")


func _words() -> void:
	var known: Dictionary = Tables.table("traits").get("traits", Tables.table("traits"))
	var pasts: Dictionary = Tables.table("heroes")["traumas"]
	var bad: Array[String] = []
	for id: String in TestRooms.table()["rooms"]:
		for r: Dictionary in TestRooms.table()["rooms"][id]["roles"]:
			for t: String in r["traits"]:
				if not known.has(t):
					bad.append(t)
			for t: String in r["traumas"]:
				if not pasts.has(t):
					bad.append(t)
	check(bad.is_empty(), "every trait and past in there exists", str(bad))
	var s: GameSession = _with("cup")
	check(TestRooms.line(s, 4).contains("One Cup") and TestRooms.line(s, 3) == "" and not TestRooms.line(s, 4).contains("{"), "the floor says so, and only that floor")
