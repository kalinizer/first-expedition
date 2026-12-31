extends TestCase
## What the sides of a world live on. See Holdings.gd.


func title() -> String:
	return "Every side has people, and they eat"


func run() -> void:
	_long()
	_bread()
	_war()
	_sent()
	_older()
	finished = true


func _account(root: int, floors: int) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.levels["barracks"] = 3
	s.citadel.gems = 90000
	for i: int in 5:
		s.summon("normal")
	calm(s)
	s.floors_cleared = floors
	s.decision = {}
	return s


func _day(s: GameSession) -> void:
	s.clock.hours += 24
	s.citadel.rations = 40.0
	Moves.dawn(s)


## 200 days in twelve worlds: nobody dies out, nobody swallows everything, and hunger comes and goes.
func _long() -> void:
	var people: Array[float] = [0.0, 0.0, 0.0]
	var starving: int = 0
	var of_all: int = 0
	var longest: int = 0
	var swallowed: int = 0
	var never: int = 0
	var bad: Array[String] = []
	for i: int in 12:
		var s: GameSession = _account(8700 + i, 4 + i * 2)
		var sides: Array = (Lore.annals(s)["sides"] as Dictionary).keys()
		var was: bool = false
		for day: int in 200:
			_day(s)
			var sum: int = 0
			var top: int = 0
			for side: String in sides:
				var has: Dictionary = Holdings.of(s, side)
				sum += int(has["men"])
				top = maxi(top, int(has["men"]))
				of_all += 1
				starving += int(int(has["hungry"]) > 0)
				longest = maxi(longest, int(has["hungry"]))
				was = was or int(has["hungry"]) > 0
				if int(has["men"]) < 5 or int(has["store"]) < 0 or Holdings.about(s, side).contains("{") or Moves.power(s, side) < 1 or Moves.power(s, side) > 8:
					bad.append("%s %s" % [side, has])
			swallowed += int(sum > 0 and top > sum * 0.8)
			if day in [0, 99, 199]:
				people[[0, 99, 199].find(day)] += sum / 12.0
		never += int(not was)
	check(bad.is_empty(), "nobody has fewer than nothing", str(bad.slice(0, 3)))
	check(people[2] > people[0] * 0.5 and people[2] < people[0] * 2.0, "a world neither empties nor fills up: %.0f people on day 1, %.0f on day 100, %.0f on day 200" % people)
	check(starving > 0 and starving < of_all * 0.3, "hunger comes, and is not how everybody lives: %.1f%% of the days, at most %d on end, never in %d of 12 worlds" % [100.0 * starving / of_all, longest, never])
	check(swallowed < 12 * 200 * 0.2, "no side swallows the world: %d of 2400 days" % swallowed)


func _two(s: GameSession) -> Array:
	s.lore["moves"] = {"n": 0, "last": s.clock.day() + 900, "plan": {}, "keep": {}}
	var sides: Array = (Lore.annals(s)["sides"] as Dictionary).keys()
	for side: String in sides:
		s.lore["moves"]["keep"][side] = {"men": 24, "store": 0, "home": 24, "hungry": 0}
	return sides


func _bread() -> void:
	var s: GameSession = _account(8720, 1)
	var sides: Array = _two(s)
	var keep: Dictionary = s.lore["moves"]["keep"]
	keep[sides[0]] = {"men": 40, "store": 0, "home": 4, "hungry": 0}
	keep[sides[1]] = {"men": 20, "store": 200, "home": 20, "hungry": 0}
	s.lore["moves"]["pacts"] = [[sides[0], sides[1]]]
	Holdings.dawn(s)
	check(not Holdings.hungry(s, sides[0]) and int(keep[sides[1]]["store"]) < 200, "a friend with stores shares them")
	s.lore["moves"]["pacts"] = []
	keep[sides[0]]["store"] = 0
	var others: int = 0
	for side: String in sides.slice(1):
		others += int(keep[side]["men"])
	Holdings.dawn(s)
	check(Holdings.hungry(s, sides[0]) and int(keep[sides[0]]["men"]) < 40, "without one they go hungry, and some leave")
	for i: int in 60:
		Holdings.dawn(s)
	check(Holdings.floors(s, sides[0]) > 2 or int(keep[sides[0]]["men"]) < 30, "until there are as many as the place feeds", str(keep[sides[0]]))


func _war() -> void:
	var s: GameSession = _account(8730, 6)
	var sides: Array = _two(s)
	s.lore["moves"]["keep"][sides[1]]["store"] = 90
	Holdings.fought(s, sides[0], sides[1], true)
	var keep: Dictionary = s.lore["moves"]["keep"]
	check(int(keep[sides[0]]["men"]) < 24 and int(keep[sides[1]]["men"]) < int(keep[sides[0]]["men"]), "a war costs both, and the loser more")
	same([int(keep[sides[0]]["store"]), int(keep[sides[1]]["store"])], [30, 60], "a third of the stores goes with the floor")
	keep[sides[0]] = {"men": 64, "store": 0, "home": 24, "hungry": 0}
	same(Moves.power(s, sides[0]), 8, "how strong they are is how many they are")
	var calm_worth: float = _worth(s, sides[0], 700)
	check(_worth(s, sides[0], 0) > calm_worth, "the hungry are quicker to take a floor")


func _worth(s: GameSession, side: String, store: int) -> float:
	s.lore["moves"]["keep"][side]["store"] = store
	var sum: float = 0.0
	for m: Dictionary in Moves.able(s):
		sum += float(m["worth"]) if m["id"] == "take" and m["a"] == side else 0.0
	return sum


func _sent() -> void:
	var s: GameSession = _account(8740, 4)
	var sides: Array = _two(s)
	s.citadel.rations = 100.0
	s.lore["moves"]["keep"][sides[0]]["hungry"] = 4
	var before: int = Lore.standing(s, sides[0])
	check(s.send_food(sides[0])["ok"] and s.citadel.rations == 80.0 and not Holdings.hungry(s, sides[0]), "the Master can send food")
	same(Lore.standing(s, sides[0]), before + 2, "and the hungry remember who did")
	var was: String = var_to_str(s.to_dict())
	check(not s.send_food(sides[1])["ok"] and not s.send_food("nobody")["ok"] and var_to_str(s.to_dict()) == was, "not every day, not to nobody, and a no changes nothing")
	s.clock.hours += 24 * 4
	s.citadel.rations = 21.0
	check(not s.send_food(sides[1])["ok"], "nor when people at home would go without")


## A save from before this has strengths and no people. It goes on from the strength it had.
func _older() -> void:
	var s: GameSession = _account(8750, 6)
	var side: String = (Lore.annals(s)["sides"] as Dictionary).keys()[0]
	var base: int = Lore.annals(s)["sides"][side]["power"]
	s.lore["moves"] = {"n": 3, "last": s.clock.day(), "plan": {}, "power": {side: 2}}
	var strong: int = clampi(base + 2, 1, 8)
	same(Moves.power(s, side), strong, "an older save keeps how strong they were")
	_day(s)
	check(absi(Moves.power(s, side) - strong) <= 1 and s.lore["moves"].has("keep"), "and goes on from there")
	var back: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
	for i: int in 30:
		_day(s)
		_day(back)
	same(var_to_str(back.lore), var_to_str(s.lore), "the same after loading")
