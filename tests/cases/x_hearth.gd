extends TestCase
## Evenings at the fire, roofs, snow, the watch, the bath, the feast: everything is said of people who are there, and nothing twice.


func run() -> void:
	_evenings()
	_debts()
	_music()
	_song()
	_roofs()
	_snow()
	_watch()
	_mornings()
	_after()
	_kept()
	finished = true


func _home(root: int, people: int = 8) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gems = 99999
	s.citadel.gold = 99999
	s.citadel.levels["barracks"] = 4
	while s.heroes.size() < people:
		if not s.summon("normal")["ok"]:
			break
	for h: HeroData in s.heroes:
		h.activity = "Talk"
		h.stress = 20.0
		h.fatigue = 10.0
	s.citadel.rations = 50.0
	return s


func _at(s: GameSession, day: int, hour: int) -> void:
	s.clock.hours = (day - 1) * 24 + hour


## The first day from "from" on whose hour is as dry, wet or white as wanted.
func _day(s: GameSession, hour: int, sky: Callable, from: int = 1) -> int:
	for d: int in range(from, from + 400):
		_at(s, d, hour)
		if sky.call(SkyOver.over(s)):
			return d
	return -1


func _dry(w: Dictionary) -> bool:
	return float(w["rain"]) < 0.1 and float(w["snow"]) < 0.1


func _evenings() -> void:
	var s: GameSession = _home(401)
	var kinds: Dictionary = {}
	for d: int in range(1, 60):
		_at(s, d, 20)
		if not _dry(SkyOver.over(s)):
			continue
		Hearth.hour(s)
		var night: Dictionary = s.hearth["night"]
		kinds[night["kind"]] = true
		var seen: Dictionary = Hearth.seen(s)
		check(seen.size() >= 2 and seen.size() <= int(Hearth.rule("most")), "a handful at the fire", str(seen.size())) if d < 4 else null
		if (night["lines"] as Array).any(func(l: Dictionary) -> bool: return s.hero(l["who"]) == null or str(l["text"]).contains("{")):
			check(false, "every line has somebody to say it, and no gaps", str(night["lines"]))
	check(kinds.has("dice") and kinds.has("music"), "not every evening is the same", str(kinds.keys()))
	for h: HeroData in s.heroes:
		h.activity = "Mourn"
	check(Hearth.seen(s).is_empty(), "whoever mourns is left alone")


func _debts() -> void:
	var s: GameSession = _home(402, 3)
	var a: String = s.heroes[0].hero_id
	var b: String = s.heroes[1].hero_id
	_at(s, 2, 20)
	var rng: DeterministicStream = DeterministicStream.new(1)
	Hearth._owe(s, a, b, rng)
	Hearth._owe(s, a, b, rng)
	same(Hearth.owed(s, a, b), 2, "two games lost, two turns at the pots")
	Hearth._owe(s, b, a, rng)
	same([Hearth.owed(s, a, b), Hearth.owed(s, b, a)], [1, 0], "what comes back goes against it")
	for i: int in int(Hearth.rule("settle")) - 1:
		Hearth._owe(s, a, b, rng)
	same(Hearth.owed(s, a, b), 0, "at five it is worked off")
	Hearth._owe(s, a, b, rng)
	var them: HeroData = s.heroes[1]
	s.memorial.record_death(them, "w", 2, "x", 3)
	s.heroes.erase(them)
	_at(s, 3, DilationClock.DAWN_HOUR)
	Hearth._who_is_gone(s)
	check(str(s.notes[-1]["text"]).contains(them.given_name()) and (s.hearth["owes"] as Dictionary).is_empty(), "a debt to the dead is paid all the same", str(s.notes[-1]["text"]))


func _music() -> void:
	var s: GameSession = _home(403, 5)
	s.hearth["music"] = {"id": s.heroes[0].hero_id, "name": s.heroes[0].given_name(), "full": s.heroes[0].hero_name, "thing": "chimes", "hours": 0, "tune": [s.heroes[0].hero_id, s.heroes[0].hero_name]}
	_at(s, 9, 20)
	var right: Array[Dictionary] = Tune.of(s.heroes[0].hero_id, s.heroes[0].hero_name)
	var wrong: Callable = func() -> int:
		var n: int = 0
		for d: int in range(1, 40):
			_at(s, d, 20)
			var m: Array[Dictionary] = Hearth.melody(s)
			for i: int in right.size():
				n += int(m[i]["n"] != right[i]["n"])
		return n
	var first: int = wrong.call()
	s.hearth["music"]["hours"] = 18
	var later: int = wrong.call()
	s.hearth["music"]["hours"] = 30
	check(first > later and later > 0 and wrong.call() == 0, "badly at first, better after weeks, in the end without a wrong note", "%d %d" % [first, later])
	var who: HeroData = s.heroes[0]
	s.memorial.record_death(who, "w", 9, "x", 3)
	s.heroes.erase(who)
	_at(s, 9, 20)
	Hearth._who_is_gone(s)
	check(s.hearth.has("left") and not s.hearth.has("music"), "the instrument stays behind")
	_at(s, 10, 20)
	var here: Array[HeroData] = Hearth.idle(s)
	Hearth._finds_music(s, here, DeterministicStream.new(1))
	check(s.hearth.has("left"), "nobody touches it the next day")
	_at(s, 14, 20)
	here[2].last_lost = who.given_name()
	Hearth._finds_music(s, here, DeterministicStream.new(1))
	check(s.hearth["music"]["id"] == here[2].hero_id and s.hearth["music"]["tune"][0] == who.hero_id, "then whoever lost them takes it up, and plays their tune")


func _song() -> void:
	var s: GameSession = _home(404, 5)
	_at(s, 6, 20)
	var rng: DeterministicStream = DeterministicStream.new(3)
	check(Hearth._song(s, Hearth.idle(s), rng).is_empty(), "nothing has happened yet: no song")
	Deeds.note(s, "won", [s.heroes[0].hero_id, s.heroes[1].hero_id], {"floor": 4})
	var song: Dictionary = Hearth._song(s, Hearth.idle(s), rng)
	check(" ".join(song["lines"]).contains(s.heroes[0].given_name()) and " ".join(song["lines"]).contains("4"), "a song about a real floor, with the real names", str(song["lines"]))
	check(not " ".join(song["lines"]).contains("{"), "without gaps")
	same(Hearth._song(s, Hearth.idle(s), rng)["deed"], song["deed"], "the old one is sung until there is something new")
	Deeds.note(s, "rescue", [s.heroes[2].hero_id], {"floor": 5, "to": [s.heroes[3].hero_id]})
	check(Hearth._song(s, Hearth.idle(s), rng)["deed"] != song["deed"], "and then there is a new one")


func _roofs() -> void:
	var s: GameSession = _home(405, 6)
	var wet: Callable = func(w: Dictionary) -> bool: return float(w["rain"]) > 0.5
	var d: int = _day(s, 12, wet)
	Hearth.hour(s)
	var first: Dictionary = (s.hearth["rain"]["who"] as Dictionary).duplicate()
	check(first.size() >= 4, "rain sends them under a roof", str(first))
	d = _day(s, 12, _dry, d)
	Hearth.hour(s)
	check(not s.hearth.has("rain") and Hearth.seen(s).is_empty(), "and when it is dry they go about")
	d = _day(s, 12, wet, d)
	Hearth.hour(s)
	same(s.hearth["rain"]["who"], first, "next time the same two stand under the same one")
	var two: Array = s.hearth["roofs"][0]
	var gone: HeroData = s.hero(two[1])
	s.memorial.record_death(gone, "w", d, "x", 2)
	s.heroes.erase(gone)
	Hearth.hour(s)
	var left: Dictionary = Hearth.seen(s)[two[0]]
	check(left["what"] == "roof_alone" and str(left["why"]).contains(gone.given_name()), "and when one of them is dead the other stands there alone", str(left))


func _snow() -> void:
	var s: GameSession = _home(406, 4)
	for root: int in range(406, 460):            # a land that has a winter
		s = _home(root, 4)
		if Year.turns(s.citadel.dimension) and not HomeDimension.row(s.citadel.dimension)["look"]["air"] in ["ash", "embers", "dust"]:
			break
	var white: Callable = func(w: Dictionary) -> bool: return float(w["snowed"]) > Hearth.rule("snowed")
	var d: int = _day(s, 7, white)
	check(d > 0, "it snows some day")
	Hearth.hour(s)
	same(s.hearth["snow"]["id"], "", "nobody is sorry: the snow stays")
	Hearth.sorry(s, s.heroes[1].hero_id, "ran", 3)
	Hearth.hour(s)
	check(Hearth.seen(s)[s.heroes[1].hero_id]["at"] == "snow" and (s.hearth["sorry"] as Array).is_empty(), "whoever ran shovels it, once")


func _watch() -> void:
	var s: GameSession = _home(407, 6)
	for h: HeroData in s.heroes:
		h.activity = "Rest"
	var times: Dictionary = {}
	for d: int in range(1, 10):
		_at(s, d, 22)
		Hearth.hour(s)
		for id: String in s.hearth["watch"]["who"]:
			times[id] = int(times.get(id, 0)) + 1
	same(times.size(), 6, "everybody takes a turn")
	check(times.values().max() - times.values().min() <= 1, "and nobody more often than the others", str(times))
	_at(s, 10, 3)
	var seen: Dictionary = Hearth.seen(s)
	same(seen.size(), 2, "two people, still there at three in the morning")
	same((s.hearth["watch"]["lines"] as Array).map(func(l: Dictionary) -> String: return l["who"]).slice(0, 2), s.hearth["watch"]["who"], "one conversation")


func _mornings() -> void:
	var early: int = 0
	var late: int = 0
	for root: int in range(408, 414):
		var s: GameSession = _home(root, 8)
		for h: HeroData in s.heroes:
			h.activity = "Rest"
			same(Hearth.rises(s, h), Hearth.rises(s, h), "that is how they are made") if root == 408 else null
		_at(s, 3, 5)
		Hearth.hour(s)
		early += Hearth.seen(s).size()
		_at(s, 3, 7)
		for id: String in Hearth.seen(s):
			var row: Dictionary = Hearth.seen(s)[id]
			late += int(row["at"] == "bed")
			if row["at"] == "bed":
				same(Hearth.seen(s)[row["with"]]["at"], "fetch", "whoever lies in is fetched by somebody")
	check(early > 2 and late > 2, "some are up before the light and some are not", "%d %d" % [early, late])


func _after() -> void:
	var s: GameSession = _home(415, 5)
	_at(s, 4, 15)
	s.hearth["bath"] = {"floor": 7, "day": 4, "who": [s.heroes[0].hero_id, s.heroes[1].hero_id]}
	_at(s, 4, 20)
	s.heroes[0].stress = 50.0
	Hearth.hour(s)
	check(s.heroes[0].stress <= 42.0 and Hearth.seen(s)[s.heroes[0].hero_id]["at"] == "bath", "hot water after a bad floor")
	_at(s, 4, 21)
	same(Hearth.seen(s)[s.heroes[1].hero_id]["at"], "bath", "one after the other")
	# Ten floors
	var dead: HeroData = s.heroes[4]
	s.memorial.record_death(dead, "w", 5, "x", 9)
	s.heroes.erase(dead)
	s.hearth["feast"] = {"floor": 10, "day": 6, "lines": []}
	_at(s, 6, 18)
	Hearth.hour(s)
	check(str(s.hearth["feast"]["lines"][0]["text"]).contains(dead.hero_name) and str(s.notes[-1]["text"]).contains(dead.hero_name), "the missing are named before anybody eats")
	_at(s, 7, 18)
	Hearth.hour(s)
	check(not s.hearth.has("feast"), "one evening, and it is over")


func _kept() -> void:
	var a: GameSession = _home(416, 6)
	for i: int in 24 * 6:
		a.advance_hour()
		if i == 70:
			var b: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(a.to_dict())))
			same(Hearth.seen(b), Hearth.seen(a), "a saved home goes on with the same evening")
	var c: GameSession = _home(416, 6)
	for i: int in 24 * 6:
		c.advance_hour()
	check(var_to_bytes(a.hearth) == var_to_bytes(c.hearth), "and the same seed lives the same days")
	check(a.hearth.has("dawn") and a.hearth.has("watch"), "days go by with all of it")
