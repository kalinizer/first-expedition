extends TestCase
## The two wards above the courtyard: ruins, then a building site, then open. What it costs, who does it, what stays shut
## until then, and that no older account loses anything.


func title() -> String:
	return "Wards: ruined, restored, open"


func run() -> void:
	_begins()
	_prices()
	_beds()
	_grudge()
	_old()
	_never_stuck()
	_close()
	finished = true


func _new(root: int, people: int = 6) -> GameSession:
	var s: GameSession = account(root, people)
	HomeDimension.begin(s)
	s.citadel.gold = 0
	s.citadel.scrap = 0
	return s


## Enough cleared and built for this level of the base.
func _raise(s: GameSession, level: int) -> void:
	while BaseLevel.level(s) < level:
		s.floors_cleared += 1
	s.note_level()
	s.note_openings()


func _begins() -> void:
	var s: GameSession = _new(11)
	same([1, 2, 3].map(func(w: int) -> String: return Wards.state(s.citadel, w)), ["UNLOCKED", "LOCKED_RUIN", "LOCKED_RUIN"], "a new settlement has its courtyard and two ruins above it")
	var low: Array = ["barracks", "plaza", "yard", "memorial", "mess", "smithy", "synthesis", "promotion"]
	check(low.all(func(id: String) -> bool: return s.citadel.built(id) and Wards.least_ward(s.citadel, id) == 1), "everything a first week needs is in the courtyard")
	check(s.citadel.terrace_beds(2) == 0 and not s.assign_terrace(s.heroes[0].hero_id, 2)["ok"], "nobody sleeps in a ruin")
	s.opened.assign(HomePlan.buildings())
	s.citadel.gold = 90000
	check(HomePlan.buildings().all(func(id: String) -> bool: return s.build_lock(id) != "" and not s.upgrade_facility(id)["ok"] and s.citadel.spots_for(id).is_empty()), "and nothing is built on one")
	check(not s.start_dig("lost_forge")["ok"] and s.start_dig("bloodline_altar")["ok"], "the forge lies behind the broken stairs, the altar does not")
	s.floors_cleared = 10
	s.citadel.scrap = 99
	check(Wards.problem(s, 2).contains("One site"), "one crew, one site")


func _prices() -> void:
	for c: Array in [[2, 3, 2500, 6, 24], [3, 6, 6000, 14, 48]]:
		var ward: int = c[0]
		var s: GameSession = _new(20 + ward)
		if ward == 3:
			check(Wards.problem(s, 3).contains("Middle Terrace"), "the keep waits for the terrace below it")
			s.citadel.wards["2"]["state"] = Wards.UNLOCKED
		s.citadel.gold = c[2]
		s.citadel.scrap = c[3]
		_raise(s, int(c[1]) - 1)
		check(not s.restore_ward(ward)["ok"] and s.citadel.gold == c[2], "ward %d needs base level %d" % [ward, c[1]], Wards.problem(s, ward))
		_raise(s, c[1])
		s.citadel.gold = int(c[2]) - 1
		check(Wards.problem(s, ward).contains("Gold"), "one gold short is short")
		s.citadel.gold = c[2]
		s.citadel.scrap = int(c[3]) - 1
		check(Wards.problem(s, ward).contains("Scrap"), "and so is one scrap")
		s.citadel.scrap = c[3]
		check(not s.assign_hero_to_station(s.heroes[0].hero_id, "dig")["ok"], "nobody shovels before it is decided")
		check(s.restore_ward(ward)["ok"], "then it starts")
		same([s.citadel.gold, s.citadel.scrap, Wards.state(s.citadel, ward)], [0, 0, "RESTORING"], "for exactly %d gold and %d scrap" % [c[2], c[3]])
		check(not s.restore_ward(ward)["ok"], "and only once")
		for i: int in 4:
			same(s.assign_hero_to_station(s.heroes[i].hero_id, "dig")["ok"], i < 3, "worker %d" % (i + 1))
		for i: int in int(c[4]) - 1:
			Wards.work(s)
		var saved: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		same(saved.citadel.wards, s.citadel.wards, "half-done work is saved")
		check(Wards.site(s.citadel) == ward, "one hour before the end it is not done")
		Wards.work(s)
		check(Wards.open(s.citadel, ward) and s.heroes.all(func(h: HeroData) -> bool: return h.station != "dig"), "%d hours of work and it is open, and the shovels are down" % c[4])
		if ward == 2:
			check(s.citadel.spots_for("workshop").size() > 0 and s.citadel.spots_for("quarters").is_empty(), "four plots of ground, but not for what belongs in the keep")
		var said: int = s.notes.size()
		s.clock.hours += 24
		Wards.dawn(s)
		Wards.dawn(s)
		same(s.notes.size(), said + 2, "two of them talk about it the next morning, once")
	# The same through the hours themselves
	var t: GameSession = _new(31, 6)
	_raise(t, 3)
	t.citadel.gold = 9000
	t.citadel.scrap = 6
	t.citadel.rations = 200.0
	t.restore_ward(2)
	for i: int in 3:
		t.assign_hero_to_station(t.heroes[i].hero_id, "dig")
	var hours: int = 0
	while Wards.site(t.citadel) == 2 and hours < 24 * 6:
		t.advance_hour()
		hours += 1
	check(Wards.open(t.citadel, 2) and hours >= 8, "three people do it by themselves", "%d hours" % hours)
	check(hours <= 48, "within two days", "%d hours" % hours)


func _beds() -> void:
	var s: GameSession = _new(41, 8)
	s.citadel.wards["2"]["state"] = Wards.UNLOCKED
	s.citadel.wards["3"]["state"] = Wards.UNLOCKED
	same(s.citadel.terrace_beds(2), 6, "six beds on the terrace")
	var before: int = s.daily_upkeep()
	check(s.assign_terrace(s.heroes[0].hero_id, 2)["ok"] and s.heroes[0].terrace == 2, "moving up counts at once")
	same(s.daily_upkeep(), before + 10, "for ten gold a day")
	check(not s.assign_terrace(s.heroes[1].hero_id, 3)["ok"], "the keep still needs its quarters")
	s.citadel.levels["quarters"] = 1
	check(s.citadel.terrace_beds(3) == 5 and s.assign_terrace(s.heroes[1].hero_id, 3)["ok"], "then it has five beds")


func _grudge() -> void:
	var s: GameSession = _new(51, 3)
	s.citadel.wards["2"]["state"] = Wards.UNLOCKED
	var low: HeroData = s.heroes[0]
	var high: HeroData = s.heroes[1]
	low.star_rank = 3
	high.star_rank = 1
	high.terrace = 2
	for t: String in ["Proud", "Ambitious", "Quarrelsome", "Grumbler", "Loyal", "Stoic", "Patient"]:
		low.personality_traits.assign([t])
		same(Wards.resents(s, low), t in ["Proud", "Ambitious", "Quarrelsome", "Grumbler"], "%s in the courtyard, one star above" % t)
	low.personality_traits.assign(["Proud"])
	high.star_rank = 3
	check(not Wards.resents(s, low), "nobody minds an equal")
	high.star_rank = 1
	low.terrace = 2
	check(not Wards.resents(s, low), "or minds once they are up there too")


func _old() -> void:
	for id: String in ["", "own:1:77", "own:2:77"]:
		var s: GameSession = account(77, 3)
		s.citadel.dimension = id
		var d: Dictionary = s.to_dict()
		same(d["base_generator_version"], HomeDimension.version(id), "the save says which way it was made (%s)" % id)
		d.erase("base_generator_version")
		d["citadel"].erase("wards")
		var back: GameSession = GameSession.from_dict(d)
		check(back.citadel.dimension == id and Wards.open(back.citadel, 2) and Wards.open(back.citadel, 3), "an account from before wards keeps its ground, and all of it is open")
	var s: GameSession = _new(78, 3)
	s.citadel.wards["2"]["state"] = Wards.UNLOCKED
	s.opened.assign(HomePlan.buildings())
	s.citadel.gold = 9000
	check(s.upgrade_facility("workshop")["ok"], "a workshop goes up")
	var d: Dictionary = s.to_dict()
	d["citadel"]["wards"]["2"] = {"state": Wards.LOCKED_RUIN, "hours": 0.0}
	check(Wards.open(GameSession.from_dict(d).citadel, 2), "a ward something stands in is open, whatever is written down")


## Nothing above is needed for the levels that open it: floors alone are enough, in time.
func _never_stuck() -> void:
	var s: GameSession = _new(91, 5)
	var at: Dictionary = {}
	for f: int in range(1, 11):
		s.floors_cleared = f
		for w: int in [2, 3]:
			if BaseLevel.level(s) >= int(Wards.row(w)["base_level"]) and not at.has(w):
				at[w] = f
	same(at, {2: 3, 3: 9}, "with nothing built or raised, Floor 3 is enough for the terrace and Floor 9 for the keep")


## Buildings that help each other: only close together, only both built, and with exactly what the table says.
func _close() -> void:
	var found: Dictionary = {}
	var choice: int = 0
	for i: int in 24:
		var s: GameSession = _new(300 + i, 4)
		s.citadel.wards["2"]["state"] = Wards.UNLOCKED
		s.citadel.wards["3"]["state"] = Wards.UNLOCKED
		check_quiet(Neighbours.active(s.citadel).all(func(p: Dictionary) -> bool: return s.citadel.built(p["a"]) and s.citadel.built(p["b"])))
		for id: String in ["workshop", "arena", "quarters"]:
			var good: Array = s.citadel.spots_for(id).filter(func(plot: String) -> bool: return not Neighbours.would(s.citadel, id, plot).is_empty())
			choice += int(not good.is_empty() and good.size() < s.citadel.spots_for(id).size())
			if not good.is_empty():
				var before: int = Neighbours.active(s.citadel).size()
				s.citadel.plots[id] = good[0]
				s.citadel.levels[id] = 1
				check_quiet(Neighbours.active(s.citadel).size() > before)
		for p: Dictionary in Neighbours.active(s.citadel):
			found[p["id"]] = s
	same(_wrong, 0, "what is promised before building is what counts after it")
	same(found.size(), Neighbours.pairs().size(), "all five pairs turn up within 24 bases")
	check(choice > 12, "and the plot decides it", str(choice))
	var f: GameSession = found["forge_row"]
	check(is_equal_approx(Neighbours.gives(f.citadel, "mend_time"), -0.15) and is_equal_approx(Neighbours.gives(f.citadel, "craft"), 0.10), "a forge and a workshop: 15% and 10%")
	var g: GameSession = found["seen_names"]
	var far: GameSession = account(int(g.root), 4)
	check(Neighbours.active(far.citadel).is_empty(), "nothing of it in the first settlement")
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(g.to_dict())))
	twin.citadel.levels["memorial"] = 0             # the same person, without the names beside the plaza
	for t: GameSession in [g, twin]:
		t.citadel.gold = 9000
		t.summon("normal")
	check(is_equal_approx(g.heroes[-1].composure, minf(100.0, twin.heroes[-1].composure + 5.0)), "whoever arrives by the names has 5 more composure", "%s, %s" % [g.heroes[-1].composure, twin.heroes[-1].composure])
	var d: GameSession = found["drill_ground"]
	check(is_equal_approx(Neighbours.gives(d.citadel, "drill"), 0.15), "the yard and the arena: 15%")
	var k: GameSession = found["keep_supper"]
	check(is_equal_approx(Neighbours.gives(k.citadel, "meal_rest", 3), 0.20) and Neighbours.gives(k.citadel, "meal_rest", 2) == 0.0, "supper is near for those in the keep, not for the terrace")


var _wrong: int = 0

func check_quiet(ok: bool) -> void:
	_wrong += int(not ok)
