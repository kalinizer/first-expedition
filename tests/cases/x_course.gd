extends TestCase
## The island moves: what it costs, who is called there, who gets up the ladder, and that nothing changes for whoever leaves it where it is.


func title() -> String:
	return "The island can be taken over another land"


func run() -> void:
	_going()
	_calls()
	_ladder()
	_saved()
	finished = true


func _account(seed_value: int = 81) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.floors_cleared = 12
	s.citadel.gold = 9000
	s.citadel.rations = 500.0
	return s


func _there(s: GameSession, land: int) -> void:
	check(s.steer(land)["ok"], "it sets out", Course.problem(s, land))
	s.clock.hours = (int(s.course["day"]) - 1) * 24 + 6
	Course.dawn(s)


func _going() -> void:
	var s: GameSession = _account()
	check(s.one_world and Course.line(s) != "" and Course.sky(s) == str(s.home["sky"]), "it starts over nothing, under the sky it had")
	s.floors_cleared = 5
	check(not s.steer(1)["ok"], "not before Floor 10")
	s.floors_cleared = 12
	s.citadel.gold = 10
	check(not s.steer(1)["ok"], "not without the gold")
	s.citadel.gold = 9000
	check(s.steer(1)["ok"] and s.citadel.gold < 9000 and s.citadel.rations < 500.0, "it costs gold and bread")
	check(not s.steer(2)["ok"] and Course.over(s) == -1, "one journey at a time")
	Course.dawn(s)
	check(Course.over(s) == -1, "it is not there the same day")
	s.clock.hours = (int(s.course["day"]) - 1) * 24 + 6
	Course.dawn(s)
	check(Course.over(s) == 1 and Course.sky(s) != str(s.home["sky"]) or Course.sky(s) in Course.table()["skies"], "then it is, and the sky is another")
	check(not s.steer(1)["ok"] and not s.steer(99)["ok"], "nowhere is not a place, and neither is here")
	var h: HeroData = s.heroes[0]
	h.home_dimension_id = (s.world["lands"][1]["towns"][0] as DimensionData).dimension_id
	h.stress = 50.0
	Course.dawn(s)
	check(h.stress < 50.0, "whoever was born below sleeps better")


func _calls() -> void:
	var s: GameSession = _account(82)
	var twin: GameSession = _account(82)
	_there(s, 2)
	var from: Array[int] = [0, 0]
	for i: int in 60:
		for k: int in 2:
			var one: GameSession = [s, twin][k]
			var h: HeroData = MoebiusSummoner.summon(one.root, one.difficulty, "normal", 200 + i, one.atlas, {}, false, Course.calls(one, 200 + i))
			from[k] += int((s.world["lands"][2]["towns"] as Array).any(func(d: DimensionData) -> bool: return d.dimension_id == h.home_dimension_id))
	check(from[0] >= 30 and from[1] < 25, "over a land most of those called are from there, and before they were not", str(from))
	check(Course.calls(twin, 5) == null, "nothing is different for whoever stays")


func _ladder() -> void:
	var s: GameSession = _account(83)
	s.citadel.levels["quarters"] = 5
	var lands: Array = s.world["lands"]
	var at: int = 1
	for d: DimensionData in lands[at]["towns"]:
		d.collapse_clock_ticks = 24 * 900
	var last: DimensionData = lands[at]["towns"][0]
	_there(s, at)
	var people: int = s.heroes.size()
	var room: int = s.beds_left()
	Course.town_lost(s, lands[2]["towns"][0])
	check(s.heroes.size() == people, "a town somewhere else is too far away")
	Course.town_lost(s, last)
	check(room > 0 and s.heroes.size() == people + 1 and s.heroes[-1].home_dimension_id == last.dimension_id, "one gets up the ladder out of the town below", "%d beds" % room)
	for d: DimensionData in lands[at]["towns"]:
		s.collapsed[d.dimension_id] = true
	Course.dawn(s)
	check(Course.over(s) == -1 and not s.steer(at)["ok"], "once nothing is left there, the island drifts")


func _saved() -> void:
	var s: GameSession = _account(84)
	s.steer(1)
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	for one: GameSession in [s, t]:
		one.clock.hours += 24 * 9
		Course.dawn(one)
	check(Course.over(t) == 1 and bytes(t) == bytes(s), "a journey goes on out of a save")
	var d: Dictionary = s.to_dict()
	d.erase("course")
	var old: GameSession = GameSession.from_dict(d)
	Course.dawn(old)
	check(Course.over(old) == -1, "an account from before hangs where it hung")
