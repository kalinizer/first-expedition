extends TestCase
## The Master gets better at what they do, slowly, and everybody takes it in their own way.


func title() -> String:
	return "The Master becomes good at what they do often"


func run() -> void:
	_grows()
	_people()
	_does()
	_saved()
	finished = true


func _account() -> GameSession:
	var s: GameSession = account(33)
	calm(s)
	s.citadel.gold = 100000
	return s


func _practise(s: GameSession, craft: String, days: int) -> void:
	for i: int in days:
		s.clock.hours += 24
		for k: int in 10:
			Mastery.did(s, craft)
		Mastery.dawn(s)


func _grows() -> void:
	var s: GameSession = _account()
	check(Mastery.lines(s).all(func(l: Dictionary) -> bool: return l["level"] == 0) and Mastery.gives(s, "command") == 0.0, "nobody starts as anything")
	_practise(s, "command", 1)
	check(float(s.mastery["done"]["command"]["n"]) == 3.0, "a day counts for only so much, however often it is done")
	_practise(s, "command", 40)
	check(Mastery.level(s, "command") == 3 and (s.mastery["log"] as Array).size() == 3, "it takes weeks, and each step is told once")
	check(Mastery.level(s, "building") == 0, "and it is only what was practised")
	for i: int in 400:
		s.clock.hours += 24
		Mastery.dawn(s)
	check(Mastery.level(s, "command") == 2, "out of practice is not all forgotten", str(s.mastery["done"]["command"]["n"]))
	check(Mastery.lines(s).any(func(l: Dictionary) -> bool: return l["out"] != ""), "and it says so")
	_practise(s, "command", 30)
	check((s.mastery["log"] as Array).size() == 3 and Mastery.level(s, "command") == 3, "coming back is not news a second time")


func _people() -> void:
	var s: GameSession = _account()
	while s.heroes.size() < 3:
		s.citadel.gems = 100000
		s.summon("normal")
	var proud: HeroData = s.heroes[0]
	var plain: HeroData = s.heroes[1]
	proud.personality_traits.assign(["Proud"])
	plain.personality_traits.assign(["Loyal"])
	proud.loyalty = 50.0
	plain.loyalty = 50.0
	_practise(s, "command", 14)
	check(plain.loyalty > 50.0 and proud.loyalty < 50.0, "the same Master, liked by one and minded by the other", "%s %s" % [plain.loyalty, proud.loyalty])
	check(float(Mastery.parts(s, plain, 1)[0]["obey"]) > 0.0 and float(Mastery.parts(s, proud, 1)[0]["obey"]) < 0.0, "one listens more readily, the proud one less")
	check(not (Mastery.crafts() as Dictionary).values().any(func(c: Dictionary) -> bool:
		return (c["like"] as Array).any(func(t: String) -> bool: return (c["minds"] as Array).has(t))), "nobody both likes and minds the same thing")
	for c: String in Mastery.crafts():
		for t: String in Mastery.crafts()[c]["like"] + Mastery.crafts()[c]["minds"]:
			check((Tables.table("traits")["traits"] as Dictionary).has(t), "%s: %s is something people can be" % [c, t])


func _does() -> void:
	var s: GameSession = _account()
	var other: GameSession = _account()
	var site: String = ""
	for id: String in CitadelState.rows():
		if site == "" and s.build_cost(id) > 500:
			site = id
	for i: int in 40:
		s.clock.hours += 24
		for craft: String in ["building", "talking", "digging", "table", "welcome", "training"]:
			Mastery.did(s, craft, 3.0)
	check(s.build_cost(site) < other.build_cost(site) and s.build_cost(site) > other.build_cost(site) * 0.85, "building costs a little less", "%d, %d" % [s.build_cost(site), other.build_cost(site)])
	check(Inquiry.talks_left(s) == Inquiry.talks_left(other) + 2, "two more talks a day")
	var h: HeroData = s.heroes[0]
	check(not Mastery.parts(s, h, 2).any(func(p: Dictionary) -> bool: return p.has("fear")), "no floor is less frightening by itself")
	Mastery.rehearsed(s, 2)
	check(Mastery.parts(s, h, 2).any(func(p: Dictionary) -> bool: return float(p.get("fear", 0.0)) < 0.0), "one you went through at the table is")
	check(not Mastery.parts(s, h, 3).any(func(p: Dictionary) -> bool: return p.has("fear")), "and only that one")
	s.clock.hours += 24 * 6
	Mastery.dawn(s)
	check(not Mastery.parts(s, h, 2).any(func(p: Dictionary) -> bool: return p.has("fear")), "for five days")
	for order: String in ["arrow", "camp", "arrow"]:
		Mastery.called(s, order)
	Mastery.fought(s)
	check(float(s.mastery["done"]["command"]["n"]) == 1.0, "two calls in a fight are practice, a camp is not")
	for l: Dictionary in Mastery.lines(s):
		check(not str(l["does"]).contains("{") and float(l["share"]) >= 0.0 and float(l["share"]) <= 1.0, "%s reads well" % l["name"], str(l["does"]))


func _saved() -> void:
	var s: GameSession = _account()
	_practise(s, "table", 8)
	Mastery.rehearsed(s, 2)
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(t.mastery, s.mastery, "it goes into a save")
	check(Mastery.parts(t, t.heroes[0], 2).size() == Mastery.parts(s, s.heroes[0], 2).size(), "and does the same after it")
	var d: Dictionary = s.to_dict()
	d.erase("mastery")
	var old: GameSession = GameSession.from_dict(d)
	Mastery.dawn(old)
	check(old.mastery.is_empty() and Mastery.lines(old).is_empty(), "an account from before starts with nothing")
