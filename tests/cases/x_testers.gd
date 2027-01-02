extends TestCase
## What is there for friends who try it: a house on day 12, four questions, a fight to go on with from any moment, and the life and
## the last moment of somebody who is dead.


func title() -> String:
	return "For those who try it"


func run() -> void:
	_late()
	_asked()
	_again()
	_life()
	_drawing()
	finished = true


func _late() -> void:
	var t: int = Time.get_ticks_msec()
	var s: GameSession = DayTwelve.make(5150)
	print("      a house on day 12 takes %d ms" % (Time.get_ticks_msec() - t))
	same(s.clock.day(), DayTwelve.DAY, "it is day 12")
	same(s.heroes.size(), DayTwelve.PEOPLE, "eight people live there (%s, %d dead, floor %d)" % [s.can_summon("normal"), s.memorial.fallen.size(), s.floors_cleared])
	check(s.floors_cleared >= 1, "they have been up", str(s.floors_cleared))
	same(s.heroes.filter(func(h: HeroData) -> bool: return h.worst_wound() == Wounds.GRAVE and h.stress >= 70.0).size(), 1, "one of them is in danger")
	check(s.busy() == "" and s.decision.is_empty() and s.raid == null, "nothing stands in the way", s.busy())
	check(s.heroes.any(func(h: HeroData) -> bool: return not h.memories.is_empty()), "they remember something of it")
	same(bytes(DayTwelve.make(5150)), bytes(s), "the same seed is the same house")
	var d: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(bytes(d), bytes(s), "and it can be saved")


func _asked() -> void:
	FourQuestions.file = "user://answers_test.cfg"
	DirAccess.remove_absolute(FourQuestions.file)
	check(not FourQuestions.due(FourQuestions.AFTER - 1.0) and FourQuestions.due(FourQuestions.AFTER), "asked after twenty minutes")
	var was: GameSession = GameState.session
	GameState.session = account(8301, 2)
	var q: FourQuestions = FourQuestions.new()
	suite.root.add_child(q)
	same(q._lines.size(), 4, "four of them")
	q._lines[1].text = "Mara, who sang"
	check(q.text().contains("Mara, who sang") and q.text().contains(FourQuestions.ASKS[0]), "what is sent has the questions in it")
	check(q.keep(), "kept on the device")
	same(FourQuestions.kept()[1], "Mara, who sang", "and there again")
	check(not FourQuestions.due(99999.0), "nobody is asked twice")
	q.free()
	GameState.session = was
	DirAccess.remove_absolute(FourQuestions.file)
	FourQuestions.file = FourQuestions.FILE


func _again() -> void:
	var s: GameSession = account(8302, 4)
	calm(s)
	for h: HeroData in s.heroes:
		raise_to(h, 5)
	s.bonds.ties.clear()
	s.floors_cleared = 2
	check(s.start_expedition(2, ids(s), s.heroes[0].hero_id)["ok"], "up they go")
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
	s.finish_expedition()
	var people: Array = s.heroes.map(func(h: HeroData) -> Dictionary: return h.to_dict())
	var gold: int = s.citadel.gold
	var hours: int = s.clock.hours
	check(not s.fight_from(int(s.last_fight["end"]["ticks"]))["ok"], "not from its end")
	s.decision = {}                      # somebody may have come with a question meanwhile, and they go first
	var back: Dictionary = s.fight_from(200)
	check(back["ok"], "but from the middle", str(back.get("reason", "")))
	same(s.raid.ticks, 200, "it stands at that very moment")
	check(s.raid.mock and not s.raid.replaying, "as practice, with the Master in charge")
	s = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
	check(s.finish_expedition()["ok"], "it ends")
	same([s.citadel.gold, s.clock.hours], [gold, hours], "it costs nothing and gives nothing")
	same(JSON.stringify(s.heroes.map(func(h: HeroData) -> Dictionary: return h.to_dict())), JSON.stringify(people), "and nobody is any different for it")
	check(Rewatch.ready(s), "the real one can still be looked at")


func _life() -> void:
	for n: int in 8:
		var s: GameSession = account(8320 + n, 5)
		calm(s)
		s.floors_cleared = 8
		for h: HeroData in s.heroes:
			h.first_words = "Is this a dream?"
			h.remember({"kind": "first_kill", "day": 1, "floor": 1, "who": "", "foe": ""})
		s.bonds.ties.clear()
		s.start_expedition(7, ids(s), s.heroes[0].hero_id)
		while s.raid.outcome == "" and s.raid.ticks < 9000:
			s.raid.tick()
		s.finish_expedition()
		if s.memorial.fallen.is_empty():
			continue
		var f: Dictionary = s.memorial.fallen[0]
		var all: Array = LifeStory.film(f)
		check(all.size() >= 4, "a life has scenes", str(all.size()))
		var day: int = 0
		for c: Dictionary in all:
			check(int(c["day"]) >= day and str(c["line"]) != "" and not str(c["line"]).contains("{"), "in order, and every line is whole", str(c))
			day = int(c["day"])
		same(all[-1]["face"], "", "at the end the place is there and they are not")
		check(LifeStory.film({"name": "Old Bram", "day": 9, "days": 4, "cause": "Killed by a wolf"}).size() >= 3, "an older death has a short one")
		return
	check(false, "nobody fell in eight fights")


func _drawing() -> void:
	LastBlow.folder = "user://lost_test"
	var all: Image = Image.create(1280, 720, false, Image.FORMAT_RGB8)
	all.fill_rect(Rect2i(600, 300, 60, 160), Color.WHITE)
	check(LastBlow.keep(all, Vector2(630, 380), 160.0, 7, "H1"), "the moment is kept")
	var r: TextureRect = LastBlow.drawing(7, "H1")
	check(r != null and r.texture.get_size() == Vector2(LastBlow.WIDE, LastBlow.HIGH), "and can be drawn")
	var presets: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	if presets != "":                     # a report with the number of another build sends whoever reads it looking in the wrong place
		var code: int = int(presets.get_slice("version/code=", 1).get_slice("\n", 0))
		check(int(Report.build()) >= code, "a report carries the number of this build", "%s, the presets say %d" % [Report.build(), code])
	check(FileAccess.get_file_as_bytes(LastBlow.path_of(7, "H1")).size() < 40000, "it is small")
	check(LastBlow.drawing(7, "H2") == null, "nobody else has one")
	r.free()
	DirAccess.remove_absolute(LastBlow.path_of(7, "H1"))
	DirAccess.remove_absolute(LastBlow.folder)
	LastBlow.folder = "user://lost"
