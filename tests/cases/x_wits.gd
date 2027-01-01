extends TestCase
## That people do not look stupid. The limits lie between how often it happened before somebody complained and how often it does now,
## so this fails when it gets as bad again. What each word counts is in tests/DumbRun.gd.


func title() -> String:
	return "Nobody is that stupid"


func run() -> void:
	_fights()
	_saved()
	_days()
	_goals()
	_help()
	_refused()
	_squares()
	finished = true


func _in(f: int, seed_value: int, stage: int, star: int) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, stage, star)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	return s


func _fights() -> void:
	var sum: Dictionary = {}
	for row: Array in [[4, 10, 1], [10, 23, 2], [17, 35, 3], [22, 44, 4]]:
		for i: int in 4:                 # with two, one cold night on Floor 22 decided it
			var got: Dictionary = DumbRun.new().watch(_in(row[0], 4000 + i * 101, row[1], row[2]).raid, row[0])["us"]
			for k: String in got:
				sum[k] = float(sum.get(k, 0.0)) + float(got[k])
	var minutes: float = sum["man"] / 60.0
	for row: Array in [["turns", 8.0, "nobody turns on their heel all the time"], ["gaze", 1.4, "nobody watches a fight they could be in"],
			["stuck", 1.9, "nobody walks against a wall"], ["swarm", 18.0, "they do not all run at the same one"]]:
		check(sum[row[0]] / minutes < row[1], row[2], "%.2f a minute" % (sum[row[0]] / minutes))
	check(sum["struck"] < sum["seen"] * 0.27, "most get out of a blow they can see coming", "%d of %d" % [sum["struck"], sum["seen"]])


## Whatever they have made up their minds about is in the save.
func _saved() -> void:
	var s: GameSession = _in(10, 4000, 23, 2)
	for i: int in 900:
		s.raid.tick()
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	for i: int in 900:
		s.raid.tick()
		back.raid.tick()
	check(s.raid.units.map(func(u: CombatUnit) -> Array: return [u.pos, u.hp, u.target]) == back.raid.units.map(func(u: CombatUnit) -> Array: return [u.pos, u.hp, u.target]),
		"a fight goes on the same after loading")
	var old: Dictionary = s.raid.units[0].to_dict()
	old.erase("way_on")
	old.erase("way_left")
	same(CombatUnit.from_dict(old, {}).way_left, 0.0, "a fight from before this loads")


func _days() -> void:
	var s: GameSession = account(7, 9)
	calm(s)
	s.citadel.gold = 20000
	var longest: int = 0
	var what: String = ""
	var hours: Dictionary = {}
	var run_of: Dictionary = {}
	for i: int in 24 * 4:
		s.advance_hour()
		s.decision = {}
		var hour: int = s.clock.hour_of_day()
		for h: HeroData in s.heroes:
			if h.station != "barracks" or LobbyLife.night(hour):
				run_of[h.hero_id] = ["", 0]
				continue
			var r: Array = run_of.get(h.hero_id, ["", 0])
			run_of[h.hero_id] = [h.activity, int(r[1]) + 1 if r[0] == h.activity else 1]
			if int(run_of[h.hero_id][1]) > longest:
				longest = int(run_of[h.hero_id][1])
				what = "%s, %s" % [h.activity, LobbyLife.now(s, h)["why"]]
			hours[h.activity] = int(hours.get(h.activity, 0)) + 1
	check(longest <= 8, "nobody free does one thing all day", "%d hours of %s" % [longest, what])
	for act: String in ["Own", "Help", "Stroll", "Talk", "Train"]:
		check(int(hours.get(act, 0)) > 0 or act == "Help", "%s happens" % act)
	var all: int = 0
	for act: String in hours:
		all += int(hours[act])
	check(int(hours.get("Talk", 0)) < all * 0.45, "and they do not only talk", str(hours))


func _goals() -> void:
	var s: GameSession = account(31, 1)
	var h: HeroData = s.heroes[0]
	h.activity = "Own"
	var seen: Dictionary = {}
	for i: int in 200:
		Nature.work_on_goal(h)
		seen[Nature.goal(h)["id"]] = true
	same(seen.size(), (Nature.table()["goals"] as Array).size(), "whoever finishes something starts something else")
	check(Nature.nothing_left(h), "until there is nothing left")
	check(LobbyUtilityAI.scores(h, _noon())["Own"] < 0.3, "and then it is less of a reason to stay in")


func _noon() -> Dictionary:
	return {"hour": 13, "panic": 0.0, "rations": 20.0, "overcrowded": false, "has_friend": false, "has_feud": false, "grieving": false, "order": ""}


func _help() -> void:
	var s: GameSession = account(32, 3)
	var h: HeroData = s.heroes[0]
	h.fatigue = 0.0
	for o: HeroData in s.heroes:
		o.station = "barracks"
		o.activity = "Rest"
	same(float(LobbyLife.weigh(s, h, _noon())["scores"]["Help"]), 0.0, "there is nobody to help when nobody works")
	s.heroes[1].station = "smithy"
	s.heroes[1].activity = "Craft"
	var w: Dictionary = LobbyLife.weigh(s, h, _noon())
	check(float(w["scores"]["Help"]) > 0.0 and w["with"] == s.heroes[1].hero_id and w["who"]["Help"] == s.heroes[1].given_name(), "whoever works can be helped, by name")
	s.bonds.bind(h, s.heroes[1], "sworn_enemies", "x", "x")
	same(float(LobbyLife.weigh(s, h, _noon())["scores"]["Help"]), 0.0, "not by somebody who cannot stand them")


## Whoever will not work does not go and do somebody else's.
func _refused() -> void:
	var s: GameSession = account(33, 3)
	var h: HeroData = s.heroes[0]
	s.heroes[1].station = "smithy"
	s.heroes[1].activity = "Craft"
	h.fatigue = 0.0
	h.no_until = s.clock.hours + 5
	same(float(LobbyLife.weigh(s, h, _noon())["scores"]["Help"]), 0.0, "whoever refuses to work does not lend a hand either")


func _squares() -> void:
	var ways: Array = LobbyLife.rules()["squares"]
	check(ways.size() >= 5 and ways.all(func(t: String) -> bool: return t.contains("{a}") and t.contains("{b}")), "two enemies are told about in more than one way")
	for act: String in LobbyUtilityAI.ACTIONS:
		check(LobbyLife.name_of(act) != act and LobbyLife.rules()["least"].has(act), "%s has a name and a length" % act)
