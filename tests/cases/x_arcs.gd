extends TestCase
## Which of the things that happened belong together, and how they come out. See core/mesh/Arcs.gd. And what a life leaves on a body.


func title() -> String:
	return "Arcs: what happened to somebody, told as one thing"


func run() -> void:
	_found()
	_one_each()
	_followed()
	_saved()
	_shown_only()
	_bodies()
	finished = true


func _house(seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 8)
	calm(s)
	s.floors_cleared = 5
	s.bonds.ties.clear()
	s.mesh = {}
	for h: HeroData in s.heroes:
		h.memories.clear()
	return s


func _later(s: GameSession, days: int = 1) -> void:
	s.clock.hours += 24 * days


func _dies(s: GameSession, h: HeroData, floor_num: int, saw: Array = []) -> void:
	s.memorial.record_death(h, "x", s.clock.day(), "Killed", floor_num, {"spot": [6.0, 4.0]})
	Deeds.note(s, "death", [h.hero_id], {"floor": floor_num, "by": "A raider", "saw": saw})
	s.heroes.erase(h)


func _trip(s: GameSession, kind: String, who: Array, floor_num: int, home: Array, unhurt: float = 1.0) -> void:
	Deeds.note(s, kind, who, {"floor": floor_num, "saw": home, "facts": {"dead": who.size() - home.size(), "unhurt": unhurt}})


## Sets up what one arc needs. without: leave the one thing out that makes it one.
func _begin(s: GameSession, id: String, without: bool) -> void:
	var h: Array[HeroData] = s.heroes.duplicate()
	var a: HeroData = h[0]
	var b: HeroData = h[1]
	match id:
		"their_weapon":
			if not without:
				a.weapon = s.memorial.recover(b, "x")
			_dies(s, b, 3)
		"back_there":
			a.remember({"kind": "saw_die", "day": s.clock.day(), "floor": 3, "who": b.given_name(), "who_id": b.hero_id, "faced": without})
			_dies(s, b, 3, [a.hero_id])
		"only_one":
			_trip(s, "lost", ids(s, 4), 4, [a.hero_id, h[5].hero_id] if without else [a.hero_id])
		"lie":
			s.accounts = {"list": [{"kind": "ran", "day": s.clock.day(), "floor": 2, "teller": a.hero_id, "dead": "", "friend": b.hero_id, "state": "truth" if without else "stands", "due": 0}]}
			Deeds.note(s, "retired", [h[6].hero_id])
		"life_owed":
			Deeds.note(s, "rescue", [b.hero_id], {"to": [a.hero_id], "floor": 2})
			if without:
				Deeds.note(s, "rescue", [a.hero_id], {"to": [b.hero_id], "floor": 2})
		"broken_word":
			Deeds.note(s, "word_broken", [])
			if not without:
				a.remember({"kind": "broke_word", "day": s.clock.day(), "what": "the food", "who_id": "strike"})
		"needed":
			s.bonds.bind(a, b, "sworn_enemies", "Old War", "x")
			_trip(s, "won", ids(s, 4), 4, ids(s, 4), 1.0 if without else 0.25)
		"outgrew":
			a.lessons = {"id": b.hero_id, "name": b.given_name(), "day": s.clock.day(), "past": false, "what": "basic_swordsmanship", "hours": 0, "art": ""}
			if not without:
				Masters._past(s, b, a)
			Deeds.note(s, "retired", [h[6].hero_id])


func _finish(s: GameSession, id: String) -> void:
	var x: Dictionary = Arcs.open(s)[0]
	var a: HeroData = s.hero(x["a"])
	match id:
		"their_weapon": Deeds.note(s, "avenged", [a.hero_id], {"floor": 4, "by": "The raider", "what": x["names"]["b"]})
		"back_there": _trip(s, "won", [a.hero_id, s.heroes[2].hero_id], 3, [a.hero_id, s.heroes[2].hero_id])
		"only_one": _trip(s, "won", ids(s, 4), 5, ids(s, 4))
		"lie": s.accounts["list"][0]["state"] = "confessed"
		"life_owed": Deeds.note(s, "rescue", [a.hero_id], {"to": [x["b"]], "floor": 4})
		"broken_word":
			Deeds.note(s, "word_kept", [])
			a.remember({"kind": "kept_word", "day": s.clock.day(), "what": "the food", "who_id": "strike"})
		"needed": s.bonds.settle(x["a"], x["b"])
		"outgrew": _dies(s, s.hero(x["b"]), 4)


func _found() -> void:
	var bad: Array[String] = []
	var kinds: Array = Arcs.table()["arcs"].keys()
	for id: String in kinds:
		var s: GameSession = _house(8100)
		_begin(s, id, true)
		Arcs.look(s)
		if Arcs.open(s).any(func(x: Dictionary) -> bool: return x["id"] == id):
			bad.append(id + " is found although one thing is missing")
		s = _house(8100)
		_begin(s, id, false)
		Arcs.look(s)
		if Arcs.open(s).size() != 1 or Arcs.open(s)[0]["id"] != id:
			bad.append("%s is not found: %s" % [id, Arcs.open(s)])
			continue
		if Arcs.sound(s) != "":
			bad.append(Arcs.sound(s))
		var x: Dictionary = Arcs.open(s)[0]
		print("      %s: %s | %s" % [id, Arcs.page(s, x["a"]), Arcs.door(s, s.heroes.map(func(h: HeroData) -> String: return h.hero_id), int(x["floor"])).get("text", "-")])
		for d: int in x["deeds"]:
			if Deeds.of(s, d).is_empty():
				bad.append("%s stands on a deed that is not there" % id)
		_later(s)
		_finish(s, id)
		Arcs.look(s)
		if Arcs.open(s).any(func(o: Dictionary) -> bool: return o["id"] == id) or Arcs.done(s).is_empty() or Arcs.done(s)[-1]["end"] == "" or Arcs.ending(Arcs.done(s)[-1]).contains("{"):
			bad.append("%s does not end: %s" % [id, Arcs.done(s)])
		else:
			print("         ends: ", Arcs.ending(Arcs.done(s)[-1]))
		_later(s)
		Arcs.look(s)
		if Arcs.open(s).any(func(o: Dictionary) -> bool: return o["id"] == id):
			bad.append(id + " begins again")
		# and when whoever it is about dies
		s = _house(8100)
		_begin(s, id, false)
		Arcs.look(s)
		_later(s)
		_dies(s, s.hero(Arcs.open(s)[0]["a"]), 3)
		Arcs.look(s)
		if Arcs.done(s).is_empty() or Arcs.done(s)[0]["end"] != "twice" or Arcs.ending(Arcs.done(s)[0]) == "":
			bad.append("%s does not end with them: %s" % [id, Arcs.done(s)])
		# or nothing comes of it
		s = _house(8100)
		_begin(s, id, false)
		Arcs.look(s)
		_later(s, int(Arcs.table()["arcs"][id]["days"]) + 2)
		Arcs.look(s)
		if not Arcs.open(s).is_empty() or Arcs.done(s)[0]["end"] != "":
			bad.append(id + " does not fade")
	check(kinds.size() == 8 and bad.is_empty(), "eight arcs: each is found, not without the one thing that makes it one, ends, ends with them, and fades", str(bad))


func _one_each() -> void:
	var s: GameSession = _house(8101)
	var h: Array[HeroData] = s.heroes.duplicate()
	for i: int in 4:
		Deeds.note(s, "rescue", [h[i + 1].hero_id], {"to": [h[i].hero_id], "floor": 2})
		s.clock.hours += 24 * (8 if i == 1 else 1)
	h[0].weapon = s.memorial.recover(h[7], "x")
	_dies(s, h[7], 3)
	Arcs.look(s)
	check(Arcs.open(s).size() == 3 and Arcs.open(s)[0]["id"] == "their_weapon" and Arcs.sound(s) == "", "three at once at most, one to a person, the heaviest first", Arcs.sound(s))
	for one: HeroData in h.slice(0, 4):
		one.remember({"kind": "saw_die", "day": s.clock.day(), "floor": 3, "who": h[7].given_name(), "who_id": h[7].hero_id, "faced": false})
	(s.mesh["arcs"]["open"] as Array).clear()
	Arcs.look(s)
	check(Arcs.open(s).filter(func(x: Dictionary) -> bool: return x["id"] == "back_there").size() == 1, "one of those who saw it carries it, not all of them")


func _followed() -> void:
	var s: GameSession = _house(8102)
	var h: Array[HeroData] = s.heroes.duplicate()
	for i: int in 5:
		Deeds.note(s, "rescue", [h[i + 1].hero_id], {"to": [h[i].hero_id], "floor": 2})
	Arcs.look(s)
	var out: HeroData = h.filter(func(x: HeroData) -> bool: return x != h[5] and h.find(x) < 5 and Arcs.of(s, x.hero_id).is_empty())[0]
	check(s.follow(out.hero_id)["ok"] and Arcs.open(s)[0]["a"] == out.hero_id and Arcs.open(s).size() == 2, "whoever is followed comes first, even where the same thing was told of somebody that day")
	s.follow(out.hero_id)
	check(Arcs.followed(s) == "" and not s.follow("nobody")["ok"], "and can be let go again")


func _saved() -> void:
	var s: GameSession = _house(8103)
	_begin(s, "life_owed", false)
	Arcs.look(s)
	s.heroes[3].weapon = s.memorial.recover(s.heroes[4], "x")
	var back: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	check(Arcs.page(back, s.heroes[0].hero_id) == Arcs.page(s, s.heroes[0].hero_id) and Arcs.page(back, s.heroes[0].hero_id) != "", "an arc survives saving")
	check(Carriage.keep_colour(back.heroes[3]) == Carriage.colour(s.heroes[4].visual), "and so does the colour of whoever had the weapon before")
	var d: Dictionary = bytes_to_var(bytes(s))
	(d["mesh"] as Dictionary).erase("arcs")
	for f: Dictionary in d.get("memorial", {}).get("fallen", []):
		f.erase("spot")
	var old: GameSession = GameSession.from_dict(d)
	check(Arcs.open(old).is_empty() and Arcs.page(old, old.heroes[0].hero_id) == "", "an account from before there were any loads")


## The same fight, with arcs and without: blow for blow.
func _shown_only() -> void:
	var said: Array[PackedByteArray] = []
	for with: bool in [true, false]:
		var s: GameSession = account(8104)
		calm(s)
		Deeds.note(s, "rescue", [s.heroes[1].hero_id], {"to": [s.heroes[0].hero_id], "floor": 1})
		if with:
			Arcs.look(s)
			s.follow(s.heroes[0].hero_id)
		s.start_expedition(1, ids(s), s.heroes[0].hero_id)
		if with:
			check(not Arcs.in_fight(s, ids(s), 1).is_empty(), "two of them have something between them in this fight")
		for i: int in 60 * 25:
			s.raid.tick()
		said.append(var_to_bytes(s.raid.units.map(func(u: CombatUnit) -> Array: return [u.uid, u.pos, u.hp, u.state])))
	check(said[0] == said[1], "a fight is blow for blow the same with arcs and without")


func _bodies() -> void:
	var s: GameSession = _house(8105)
	var h: HeroData = s.heroes[0]
	check(Carriage.marks(h).is_empty() and Carriage.cut(h) == LiveFigures.cut_of(h.visual) + LiveFace.FIRST + Carriage.odd(h), "nothing has happened to them, and nothing shows")
	h.lasting_marks.assign(["old_scar", "burn_scars", "limp"])
	check(Carriage.marks(h) == (["leg", "arm"] as Array[String]), "two marks at most, the latest", str(Carriage.marks(h)))
	h.weapon = s.memorial.recover(s.heroes[1], "x")
	check(Carriage.marks(h)[0] == "keep" and Carriage.marks(h).size() == 2, "a dead friend's weapon comes before scars")
	var bad: Array[String] = []
	for visual_of: HeroData in s.heroes:
		var layers: Array[String] = ModularSpriteAssembler.hero_layers(visual_of.visual, 1, false, false)
		var kind: String = LiveFigures.kind_of(layers)
		var plain: int = (LiveFigures._dress(LiveFigures._kind(kind), LiveFigures.pieces_of(kind, layers, LiveFigures.cut_of(visual_of.visual)))[0] as ArrayMesh).surface_get_array_len(0)
		for mark: String in ["hand", "arm", "leg", "chest", "scar", "keep", "band"]:
			var cut: String = LiveFigures.cut_of(visual_of.visual) + LiveFace.FIRST + mark
			var mesh: ArrayMesh = LiveFigures._dress(LiveFigures._kind(kind), LiveFigures.pieces_of(kind, layers, cut))[0]
			if mesh.surface_get_array_len(0) <= plain:
				bad.append("%s %s" % [kind, mark])
	check(bad.is_empty(), "every mark there is can be worn by everybody", str(bad))
	var temper: Dictionary = {}
	for t: String in Tables.table("traits")["traits"]:
		h.personality_traits.assign([t])
		temper[Carriage.temper(h)] = true
	check(temper.size() == Carriage.STANDS.size(), "seven ways to stand, and somebody for each", str(temper.keys()))
	_dies(s, s.heroes[2], 3)
	var bp: FloorBlueprint = TowerGenerator.blueprint(s.root, 3, "Standard", false)
	check(OldPlaces.here(s, bp).size() == 1 and OldPlaces.here(s, TowerGenerator.blueprint(s.root, 4, "Standard", false)).is_empty(), "the place somebody died is marked on that floor and no other")
