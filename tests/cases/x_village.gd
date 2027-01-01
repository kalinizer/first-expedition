extends TestCase
## The village round the base: who founds a house, who moves in, and somebody who asks to come up.


func title() -> String:
	return "The village: houses of those who stopped, and the people in them"


func run() -> void:
	_founding()
	_good_and_bad()
	_what_it_gives()
	_somebody_asks()
	_gone()
	_saved()
	finished = true


func _base(people: int = 7) -> GameSession:
	var s: GameSession = account(8800, people)
	calm(s)
	s.decision = {}
	s.clock.hours += 24 * 15
	s.deeds.clear()
	return s


func _stop(s: GameSession, h: HeroData) -> void:
	Enough._stop(s, h, "{who} stops.")


func _founding() -> void:
	var s: GameSession = _base()
	check(s.village.is_empty() and Village.folk(s) == 0, "on the first day there is none")
	var h: HeroData = s.heroes[0]
	_stop(s, h)
	check(s.village.has(h.hero_id) and Village.folk(s) >= 1 and Village.folk(s) <= 3, "whoever stops founds a house, and one to three move in")
	same(s.village[h.hero_id]["name"], Before.family_name(h.hero_name) if h.hero_name.contains(" ") else h.given_name(), "it has their name")
	var before: int = Village.folk(s)
	Village.found(s, h)
	same(Village.folk(s), before, "only once")
	var old: GameSession = _base()
	old.heroes[2].feats["stopped"] = 1
	Village.dawn(old)
	check(old.village.has(old.heroes[2].hero_id), "somebody who stopped before there was a village has one the next morning")


func _after(s: GameSession, days: int) -> int:
	for i: int in days:
		s.clock.hours += 24
		Village.dawn(s)
	return Village.folk(s)


func _good_and_bad() -> void:
	var s: GameSession = _base()
	_stop(s, s.heroes[0])
	check(_after(s, 60) == 12, "with nothing told of the Master a house fills up, and not over its most", str(Village.folk(s)))
	for i: int in 6:
		Reputation.note(s, "gate")
		Reputation.note(s, "broke")
	check(Village.standing(s) < -8.0, "whoever puts people out and breaks their word is talked about", str(Village.standing(s)))
	check(_after(s, 12) < 12, "and they move away")


func _what_it_gives() -> void:
	var s: GameSession = _base()
	_stop(s, s.heroes[0])
	s.village[s.heroes[0].hero_id]["folk"] = 10
	s.village[s.heroes[0].hero_id]["name"] = "Test"
	var food: float = s.citadel.rations
	var gold: int = s.citadel.gold
	Village.dawn(s)
	near(s.citadel.rations - food + Household.lying(s, "sacks"), Village.folk(s) * 0.1, "a tenth of a meal a day for each of them")
	same(s.citadel.gold - gold, Village.folk(s), "and one gold")


func _somebody_asks() -> void:
	var s: GameSession = _base()
	var founder: HeroData = s.heroes[0]
	_stop(s, founder)
	s.village[founder.hero_id]["folk"] = 3
	check(Village.asks(s).is_empty(), "nobody asks out of a house of three")
	s.village[founder.hero_id]["folk"] = 8
	s.citadel.levels["barracks"] = 1
	s.citadel.extra_beds = -50
	check(Village.asks(s).is_empty(), "nor when there is no bed")
	s.citadel.extra_beds = 20
	var e: Dictionary = Village.asks(s)
	check(not e.is_empty(), "somebody asks when there is one")
	check(Village.asks(s).is_empty(), "and not again the next minute")
	s._ask(e)
	check(str(s.decision["title"]).contains(s.village[founder.hero_id]["name"]) and not str(s.decision["text"]).contains("{"), "the words say which house", str(s.decision["text"]))
	var gold: int = s.citadel.gold
	var people: int = s.heroes.size()
	check(s.resolve_decision("in")["ok"], "let them in")
	var h: HeroData = s.heroes[-1]
	same(s.heroes.size(), people + 1, "they are a person now")
	same(int(s.village[founder.hero_id]["folk"]), 7, "and one fewer in the house")
	same(s.citadel.gold, gold, "for nothing")
	check(h.hero_name.ends_with(s.village[founder.hero_id]["name"]), "with its name", h.hero_name)
	same(h.home_dimension_id, founder.home_dimension_id, "from its world")
	check(not s.bonds.between(founder.hero_id, h.hero_id).is_empty(), "and they know who founded it")
	check(Reputation.said(h) == "", "they have heard nothing on the road")
	var other: GameSession = _base()
	_stop(other, other.heroes[0])
	other.village[other.heroes[0].hero_id]["folk"] = 8
	other.citadel.extra_beds = 20
	other._ask(Village.asks(other))
	other.resolve_decision("stay")
	check(other.heroes.size() == people and int(other.village[other.heroes[0].hero_id]["folk"]) == 8, "sent back down, nothing changes")


func _gone() -> void:
	var s: GameSession = _base()
	var founder: HeroData = s.heroes[0]
	_stop(s, founder)
	s.village[founder.hero_id]["folk"] = 9
	s.citadel.extra_beds = 20
	var h: HeroData = s.come_in(founder.hero_id)
	s.village[founder.hero_id]["folk"] = 9
	s._remove(h)
	s.village_last = 0
	check(Village.asks(s).is_empty(), "a house that has lost somebody sends nobody for a while")
	s.clock.hours += 24 * 25
	check(not Village.asks(s).is_empty(), "and then somebody does again")
	s._remove(founder)
	same(int(s.village[founder.hero_id]["folk"]), 6, "when its founder is gone a third of them leave")
	check(Village.line(s, founder.hero_id)["text"].contains("founded"), "the house keeps the name")
	for d: int in 90:
		if d % 5 == 0:
			for deed: String in ["gate", "broke", "refused"]:
				Reputation.note(s, deed)
		_after(s, 1)
	check(Village.folk(s) == 0 and Village.lived_in(s).is_empty(), "a Master nobody would live near has an empty village", str(Village.folk(s)))


func _saved() -> void:
	var s: GameSession = _base()
	_stop(s, s.heroes[0])
	s.village_last = 11
	var again: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(again.village == s.village and again.village_last == 11, "it is in the save")
	Village.dawn(s)
	Village.dawn(again)
	check(again.village == s.village, "and goes on the same")
	var d: Dictionary = s.to_dict()
	d.erase("village")
	d.erase("village_last")
	var old: GameSession = GameSession.from_dict(d)
	check(old.village.is_empty(), "an older save has none")
	Village.dawn(old)
	check(not old.village.is_empty(), "until the next morning")
