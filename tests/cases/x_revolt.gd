extends TestCase
## Rebellion with a leader, somebody who knows what the Tower is, and an example made of somebody.


func title() -> String:
	return "Rebellion, truth, and an example"


func run() -> void:
	_quiet_house()
	_not_after_an_expedition()
	_begins()
	_won_back()
	_what_it_is_about()
	_granted()
	_word_broken()
	_sit_down()
	_strike()
	_leader_gone()
	_example()
	_who_cannot()
	_truth()
	_truth_told()
	_saved()
	finished = true


func _base(people: int = 9, angry: int = 4) -> GameSession:
	var s: GameSession = account(8100, people)
	calm(s)
	s.decision = {}
	s.clock.hours += 24 * 12
	s.citadel.rations = 60.0
	s.citadel.gold = 5000
	for i: int in s.heroes.size():
		var h: HeroData = s.heroes[i]
		h.personality_traits.assign(["Cautious"])
		h.faction_polarity = ""
		h.arrived_day = 1
		h.loyalty = 20.0 if i < angry else 60.0
		h.stress = 10.0
		h.fatigue = 10.0
		h.station = "barracks"
	raise_to(s.heroes[1], 9)
	s.heroes[1].loyalty = 20.0 if angry > 1 else 60.0
	return s


func _later(s: GameSession, days: int) -> Dictionary:
	s.clock.hours += 24 * days
	return Revolt.dawn(s)


## Up to the morning they come to the door.
func _at_the_door(s: GameSession) -> void:
	Revolt.dawn(s)
	s._ask(_later(s, 2))


func _answer(s: GameSession, id: String) -> Dictionary:
	return s.resolve_decision(id)


func _quiet_house() -> void:
	var s: GameSession = _base(9, 2)
	Revolt.dawn(s)
	same(Revolt.phase(s), "", "two angry people are two angry people")
	s = _base(9, 0)
	Revolt.dawn(s)
	check(s.citadel.revolt.is_empty(), "a house that trusts the Master has nothing of the kind")
	s = _base(9, 4)
	for i: int in 5:                 # more than there are beds for, so they are put there by hand
		var more: Dictionary = s.heroes[8].to_dict()
		more["hero_id"] = "extra_%d" % i
		s.heroes.append(HeroData.from_dict(more))
	same(s.heroes.size(), 14, "fourteen people")
	Revolt.dawn(s)
	same(Revolt.phase(s), "", "four of fourteen are too few")


## It once did: the question after an expedition was drawn from every row that is not a morning's.
func _not_after_an_expedition() -> void:
	var s: GameSession = _base(9, 0)
	var asked: Array = []
	for i: int in 30:
		s.told["clean"] = {"day": s.clock.day(), "times": 1}
		asked.append(s._next_decision({"outcome": "clear", "dead": [], "relics": [], "injured": {}, "timeline": [], "survivors": ids(s), "floor": 1}).get("id", ""))
		s.clock.hours += 24
	check(asked.all(func(id: String) -> bool: return not id.begins_with("revolt") and id != "truth"), "nobody demands anything after an expedition when nobody has rebelled", str(asked))


func _begins() -> void:
	var s: GameSession = _base()
	check(Revolt.dawn(s).is_empty(), "the first evening is only talk")
	same(Revolt.phase(s), "talk", "it begins")
	same(Revolt.leader(s), s.heroes[1], "whoever has been through most speaks")
	same((s.citadel.revolt["with"] as Array).size(), 4, "everybody angry sits with them")
	check(s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains("at your door")), "the Master is told two days ahead")
	check(Revolt.quiets(s, "mutiny") and not Revolt.quiets(s, "brawl"), "the old mutiny does not come on top")
	check(s.squad_objections([s.heroes[1].hero_id] as Array[String], "").is_empty(), "while they only talk, they still go up")
	check(_later(s, 1).is_empty(), "nothing on the day after")
	check(not _later(s, 1).is_empty(), "on the second they come")


func _won_back() -> void:
	var s: GameSession = _base()
	Revolt.dawn(s)
	Revolt.leader(s).loyalty = 50.0
	check(_later(s, 1).is_empty() and Revolt.phase(s) == "", "a leader who trusts the Master again ends it")
	_later(s, 1)
	same(Revolt.phase(s), "", "and it does not start the next day again")
	s.clock.hours += 24 * 14
	Revolt.dawn(s)
	same(Revolt.phase(s), "talk", "after some days it can")
	for h: HeroData in s.heroes.slice(2, 4):
		h.loyalty = 50.0
	_later(s, 1)
	same(Revolt.phase(s), "", "a leader without followers is one person")


func _what_it_is_about() -> void:
	var s: GameSession = _base()
	same(Revolt.about(s), "revolt_pay", "nobody has died: it is about money")
	for i: int in 2:
		s.memorial.record_death(s.heroes[8], "x", s.clock.day(), "Killed", 3)
	same(Revolt.about(s), "revolt_dead", "two dead in a week")
	s.memorial.record_death(s.heroes[8], "x", s.clock.day(), "Synthesised into somebody", 0)
	same(Revolt.about(s), "revolt_pad", "the Pad comes before everything")
	s.clock.hours += 24 * 8
	same(Revolt.about(s), "revolt_pay", "after a week it is about money again")


func _granted() -> void:
	var s: GameSession = _base()
	_at_the_door(s)
	same(s.decision["id"], "revolt_pay", "the demand is put to the Master")
	check(not str(s.decision["text"]).contains("{") and not str(s.decision["title"]).contains("{"), "in whole sentences", str(s.decision))
	for c: Dictionary in s.decision_choices():
		check(not (str(c["hint"]) + str(c["label"])).contains("{") and not str(c["hint"]).contains(".0"), "and whole answers", str(c))
	check(s.notes.all(func(n: Dictionary) -> bool: return not str(n["text"]).contains(".0 ")), "days are whole days in the log too")
	_answer(s, "grant")
	same(s.citadel.gold, 5000 - 4 * 90, "each of them is paid")
	same(Revolt.phase(s), "", "and it is over")
	near(s.heroes[0].loyalty, 34.0, "they believe it a little", 0.01)


func _word_broken() -> void:
	for keep: bool in [true, false]:
		var s: GameSession = _base()
		for i: int in 2:
			s.memorial.record_death(s.heroes[8], "x", s.clock.day() + 1, "Killed", 3)
		_at_the_door(s)
		same(s.decision["id"], "revolt_dead", "it is about the dead")
		_answer(s, "grant")
		check(Revolt.gave_word(s, "revolt_dead") and Revolt.line(s).contains("3 days"), "the word is written down", Revolt.line(s))
		var had: float = s.heroes[0].loyalty
		if keep:
			_later(s, 3)
			near(s.heroes[0].loyalty, had + 6.0, "a word that is kept is worth something", 0.01)
		else:
			Revolt.broke(s, "revolt_pad")
			near(s.heroes[0].loyalty, had, "the Pad was not what was promised", 0.01)
			var up: Dictionary = s.start_expedition(1, [s.heroes[7].hero_id] as Array[String], s.heroes[7].hero_id)
			check(up["ok"], "the door still opens", str(up))
			near(s.heroes[0].loyalty, had - 16.0, "but everybody saw it", 0.01)
		check(not s.citadel.revolt.has("word"), "and then it is settled")


func _sit_down() -> void:
	var s: GameSession = _base()
	_at_the_door(s)
	_answer(s, "sit")
	same(Revolt.phase(s), "strike", "with nobody on the Master's side, talk is only talk")
	s = _base()
	for h: HeroData in s.heroes.slice(4):
		h.loyalty = 80.0
	_at_the_door(s)
	check(str(s.decision["values"]["talk"]).contains("It will hold"), "the Master is told which it will be")
	_answer(s, "sit")
	same(Revolt.phase(s), "", "with as many on the Master's side it is settled at the table")
	near(s.heroes[0].loyalty, 32.0, "and counts for something", 0.01)


func _strike() -> void:
	var s: GameSession = _base()
	s.citadel.levels["yard"] = maxi(1, int(s.citadel.levels.get("yard", 0)))
	s.assign_hero_to_station(s.heroes[0].hero_id, "yard")
	_at_the_door(s)
	_answer(s, "refuse")
	same(s.heroes[0].station, "barracks", "they put it down where they stood")
	check(not s.assign_hero_to_station(s.heroes[0].hero_id, "yard")["ok"], "and take no post")
	check(s.assign_hero_to_station(s.heroes[5].hero_id, "yard")["ok"], "the others do")
	check(s.squad_objections([s.heroes[0].hero_id] as Array[String], "").size() == 1, "nor do they go up")
	check(s.post_plan().all(func(r: Dictionary) -> bool: return not Revolt.with_them(s, s.hero(r["id"]))), "and nobody plans with them")
	var first: HeroData = Revolt.leader(s)
	_later(s, 2)
	same(s.heroes.size(), 9, "nobody leaves before the day that was named")
	_later(s, 1)
	same(s.heroes.size(), 6, "then the leader goes, and two more")
	check(s.hero(first.hero_id) == null and Revolt.phase(s) == "", "and that is the end of it")
	check(s.memorial.fallen.is_empty(), "nobody who walked is on the wall")
	s = _base()
	_at_the_door(s)
	_answer(s, "refuse")
	for h: HeroData in s.heroes:
		h.loyalty = 50.0
	_later(s, 1)
	check(Revolt.phase(s) == "" and s.heroes.size() == 9, "a strike can still be ended by winning them back")


func _leader_gone() -> void:
	var s: GameSession = _base()
	Revolt.dawn(s)
	s._remove(Revolt.leader(s))
	same(Revolt.phase(s), "", "without its voice it falls apart")
	s = _base()
	Revolt.dawn(s)
	s._remove(s.heroes[0])
	same((s.citadel.revolt["with"] as Array).size(), 3, "without a follower it goes on")


func _example() -> void:
	var s: GameSession = _base()
	_at_the_door(s)
	var first: HeroData = Revolt.leader(s)
	var levels: Array = s.heroes.map(func(h: HeroData) -> int: return h.level if h != first else 0)
	var had: float = s.heroes[5].loyalty
	s.bonds.bind(first, s.heroes[6], "friends", "Friends", "")
	_answer(s, "example")
	check(s.hero(first.hero_id) == null, "the leader is dead")
	same(s.memorial.fallen[-1]["cause"], Revolt.words("cause"), "the wall says how")
	check(Revolt.phase(s) == "" and Revolt.cowed(s), "it is quiet")
	check(s.heroes.all(func(h: HeroData) -> bool: return levels.has(h.level)), "nobody is stronger for it")
	near(s.heroes[4].loyalty, had - 12.0, "everybody trusts the Master less", 0.01)
	check(Revolt.quiets(s, "desertion"), "nobody dares to run")
	_later(s, 6)
	same(Revolt.phase(s), "", "nor to talk, for a week")
	_later(s, 1)
	check(not Revolt.cowed(s), "then they look up again")
	_later(s, 14)
	same(Revolt.phase(s), "talk", "and there are more of them than before")
	check((s.citadel.revolt["with"] as Array).size() >= 3, "enough of them to matter", str(s.citadel.revolt))


func _who_cannot() -> void:
	var s: GameSession = _base()
	check(Revolt.example_problem(s, s.heroes[0]) == "", "it can be done")
	s.heroes[0].feats["levied"] = 1
	check(Revolt.example_problem(s, s.heroes[0]) != "", "not to a levy")
	s.citadel.decrees["no_synthesis"] = 1
	check(Revolt.example_problem(s, s.heroes[1]) == Revolt.words("barred"), "not against the Master's own rule")
	_at_the_door(s)
	check(not _answer(s, "example")["ok"], "and the answer is refused")


func _knower(loyalty: float) -> GameSession:
	var s: GameSession = _base(8, 0)
	s.floors_cleared = 10
	var h: HeroData = s.heroes[2]
	h.origin_memory = 1.0
	h.loyalty = loyalty
	for i: int in 30:
		var found: Dictionary = Truth.dawn(s)
		if not found.is_empty():
			s._ask(found)
			break
		s.clock.hours += 24
	return s


func _truth() -> void:
	var s: GameSession = _base(8, 0)
	s.heroes[2].origin_memory = 1.0
	s.floors_cleared = 9
	check(range(20).all(func(_i: int) -> bool:
		s.clock.hours += 24
		return Truth.dawn(s).is_empty()), "nobody works it out before Floor 10")
	s = _knower(70.0)
	same(s.decision.get("id", ""), "truth", "somebody who has remembered everything does")
	var h: HeroData = s.heroes[2]
	check(Truth.knows(h), "and they know it")
	for star: int in range(1, 6):
		h.star_rank = star
		h.level = h.promotion_level()
		h.skill_proficiencies[h.main_skill()] = 100000
		same(PromotionEngine.problem(h, 999), "", "whoever knows can still go from %d stars to %d" % [star, star + 1])
	check(str(s.decision["values"]["keeps"]) == "They will.", "the Master is told whether they will keep it")
	_answer(s, "keep")
	check(h.feats.has("truth_kept") and not s.heroes[0].feats.has("truth_heard"), "they keep it")
	h.loyalty = 30.0
	Truth.dawn(s)
	check(s.heroes[0].feats.has("truth_heard") and not h.feats.has("truth_kept"), "as long as they trust the Master")
	s = _knower(70.0)
	_answer(s, "forget")
	check(not Truth.knows(s.heroes[2]) and not Truth.close_to_it(s.heroes[2]), "what the chamber takes back is gone")
	s = _base(8, 0)
	s.floors_cleared = 5
	s.heroes[2].origin_memory = 1.0
	s.heroes[2].is_anomaly = true
	check(not Truth.close_to_it(s.heroes[2]), "whoever has done this before has their own story")


func _truth_told() -> void:
	var s: GameSession = _knower(45.0)
	_answer(s, "keep")
	check(s.heroes[0].feats.has("truth_heard"), "somebody who does not trust the Master tells it at once")
	near(s.heroes[0].loyalty, 53.0, "the others trust the Master less for it", 0.01)
	s = _knower(70.0)
	s.heroes[1].loyalty = 80.0
	_answer(s, "open")
	near(s.heroes[0].loyalty, 56.5, "half as much when the Master says it", 0.01)
	near(s.heroes[1].loyalty, 80.0, "and not at all for whoever stands with the Master", 0.01)
	Truth.heard(s, s.heroes[2], 1.0)
	near(s.heroes[0].loyalty, 56.5, "a second time it is no news", 0.01)


func _saved() -> void:
	var s: GameSession = _base()
	_at_the_door(s)
	_answer(s, "refuse")
	var back: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(Revolt.phase(back) == "strike" and Revolt.leader(back) != null and Revolt.line(back) == Revolt.line(s), "a strike is still there after a restart", Revolt.line(back))
	_later(s, 3)
	_later(back, 3)
	same(back.heroes.map(func(h: HeroData) -> String: return h.hero_id), s.heroes.map(func(h: HeroData) -> String: return h.hero_id), "and ends the same way")
	var d: Dictionary = s.to_dict()
	d["citadel"].erase("revolt")
	check(GameSession.from_dict(JSON.parse_string(JSON.stringify(d))).citadel.revolt.is_empty(), "a save from before has none")
