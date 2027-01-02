class_name DayTwelve extends RefCounted
## A house to begin with for testers: eleven days lived by the rules themselves, eight people, and one who will not get better alone.
## Nothing in it is written by hand but the wound, so whoever plays on finds an account like any other.

const DAY: int = 12
const PEOPLE: int = 8
const FLOORS: int = 4
const ASKS: int = 8                 # o'clock on the last morning


static func make(root: int) -> GameSession:
	var s: GameSession = GameSession.begin(root, "Standard")
	s.greeted = true
	var due: Dictionary = {1: 4, 3: 5, 6: 7, 9: PEOPLE}          # day -> how many live here from then on
	for day: int in range(1, DAY):
		if due.has(day):
			_call(s, due[day])
		if day % 2 == 0 and s.floors_cleared < FLOORS:
			_go_up(s)
		while s.clock.day() == day:
			s.advance_hour()
			_answer(s)
	_call(s, PEOPLE)
	while s.clock.hour_of_day() < ASKS:
		s.advance_hour()
		_answer(s)
	_hurt_one(s)
	s.report = {}
	s.citadel.gems = maxi(s.citadel.gems, 300)
	return s


static func _call(s: GameSession, many: int) -> void:
	for i: int in 20:
		if s.heroes.size() >= many:
			return
		s.citadel.gems = maxi(s.citadel.gems, 500)
		s.citadel.gold = maxi(s.citadel.gold, 2500)
		if not s.summon("normal")["ok"]:
			s.advance_hour()
		_answer(s)


static func _go_up(s: GameSession) -> void:
	var squad: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return h.worst_wound() < Wounds.SERIOUS)
	squad.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.max_hp() + a.level * 10.0 > b.max_hp() + b.level * 10.0)
	var ids: Array[String] = []
	for h: HeroData in squad.slice(0, 5):
		ids.append(h.hero_id)
	if ids.size() < 3 or not s.start_expedition(s.floors_cleared + 1, ids, ids[0])["ok"]:
		return
	while s.raid.outcome == "" and s.raid.ticks < 12000:
		if s.raid.units.any(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead) and not s.raid.ctl.evac_called:
			s.raid.emergency_evacuate()          # a careful Master: one is enough
		s.raid.tick()
	s.finish_expedition()
	_answer(s)


## Whatever is asked on the way is answered with the first thing that can be done.
static func _answer(s: GameSession) -> void:
	if s.decision.is_empty():
		return
	for c: Dictionary in s.decision_choices():
		if s.choice_problem(c) == "" and s.resolve_decision(c["id"])["ok"]:
			return
	s.decision = {}


## Whoever has been here longest and does not lead: a grave wound that nobody has looked at, and a bad night behind them.
static func _hurt_one(s: GameSession) -> void:
	var them: HeroData = s.heroes[mini(1, s.heroes.size() - 1)]
	them.add_injury("deep_gash", Wounds.GRAVE)
	them.stress = maxf(them.stress, 78.0)         # set, not added: somebody calm would shrug most of it off
	s.say("%s did not get up this morning. Somebody has to look at that wound today." % them.given_name(), "bad", true)
