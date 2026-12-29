extends "res://tests/cases/TestCase.gd"
## The goal line when too few are left to fight: it names a step the rules allow, and its times come true.


func title() -> String:
	return "Short of hands: the next real step, and how long"


func run() -> void:
	_broke_with_a_bed()
	_house_full()
	_other_states()
	finished = true


## Past the tour, broke, and only the first of them unhurt.
func _hurt_house(seed_value: int, people: int) -> GameSession:
	var s: GameSession = account(seed_value, people)
	calm(s)
	s.floors_cleared = 2
	s.citadel.gold = 0
	s.citadel.gems = 0
	for i: int in range(1, s.heroes.size()):
		s.heroes[i].add_injury("fractured_rib", Wounds.GRAVE)
		s.assign_hero_to_station(s.heroes[i].hero_id, "barracks")
	s.heroes[1].injury_hours["fractured_rib"] = 40.0
	return s


func _broke_with_a_bed() -> void:
	var s: GameSession = _hurt_house(911, 3)
	var line: String = Onboarding.goal(s)
	var want: String = "%s heals in %s" % [s.heroes[1].given_name(), Wounds.span(s.recovery_hours(s.heroes[1]))]
	same(line, "Levy, or wait: " + want, "broke with a bed free: the levy, and who heals first")
	check(s.emergency_levy()["ok"], "and the levy it names is really on offer")
	s.floors_cleared = 3
	check(Onboarding.goal(s).begins_with("Levy"), "past Floor 3 there is still a next step", Onboarding.goal(s))


func _house_full() -> void:
	var s: GameSession = _hurt_house(912, 3)
	while s.beds_left() > 0:
		s.citadel.gold = 1000
		var h: HeroData = s.summon("normal")["hero"]
		h.add_injury("fractured_rib", Wounds.GRAVE)
	s.citadel.gold = 0
	var first: HeroData = s.heroes[1]
	var hours: int = ceili(s.recovery_hours(first))
	same(Onboarding.goal(s), "Wait: %s heals in %s" % [first.given_name(), Wounds.span(s.recovery_hours(first))], "no bed, no gold: wait, for a named person and a time")
	var early: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in hours - 1:
		early.advance_hour()
	check(not early.hero(first.hero_id).persistent_injuries.is_empty(), "an hour short of the time, still hurt")
	early.advance_hour()
	check(early.hero(first.hero_id).persistent_injuries.is_empty(), "at the time given, healed", str(early.hero(first.hero_id).injury_hours))

	s.citadel.rations = 0.0
	s.citadel.gold = 100
	for h: HeroData in s.heroes:
		h.station = "barracks"
	same(Onboarding.goal(s), "Give the Mess Hall a cook", "an empty larder is dealt with before waiting")
	s.citadel.gold = 0
	check(Onboarding.goal(s).begins_with("Wait:"), "but not when a cook would have nothing to buy with")


func _other_states() -> void:
	var s: GameSession = _hurt_house(913, 3)
	s.citadel.gold = 5000
	same(Onboarding.goal(s), "Summon someone at the Plaza", "with the gold for it: summon")
	s.citadel.gold = 0
	s.heroes.clear()
	s.memorial.fallen.append({"visual": {}})
	same(Onboarding.goal(s), "Take the Emergency levy", "nobody left at all: the levy, so no dead end")

	var whole: GameSession = account(914)
	calm(whole)
	whole.floors_cleared = 2
	for h: HeroData in whole.heroes:
		h.station = "smithy"
	same(Onboarding.goal(whole), "Drill for a day or two, then Floor 3", "with a squad still standing, nothing changes")
