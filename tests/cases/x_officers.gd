extends TestCase
## Officers and how the Master runs the house: who can be asked, what they do at dawn, and what a rule costs.


func title() -> String:
	return "Officers, and the rules of the house"


func run() -> void:
	_asking()
	_passed_over()
	_second()
	_kept_back()
	_stores()
	_trainer()
	_ways()
	_gone()
	_one_of_each()
	_what_rules_do()
	_a_week_alone()
	_teachers()
	_saved()
	finished = true


func _teachers() -> void:
	var s: GameSession = _base()
	s.floors_cleared = 9
	s.citadel.gold = 20000
	for h: HeroData in s.heroes:
		h.level = 12
	var low: HeroData = s.heroes[0]
	low.level = 3
	low.experience = 0
	low.star_rank = 1
	var gone: HeroData = s.heroes[1]
	gone.level = 2
	gone.feats["stopped"] = 1
	var tonight: Array[Dictionary] = House.school(s)
	check(tonight.size() == 1 and tonight[0]["who"] == low, "they take whoever is far behind, and nobody who has stopped")
	House.teach(s)
	same(low.level, 3, "nobody is taught before it was read out")
	check(s.turn_decree("hired_teachers")["ok"], "it can be read out from the first day")
	House.teach(s)
	same(low.level, 4, "one level in a night")
	same(s.citadel.gold, 20000 - 60 - 90, "for its price")
	s.citadel.gold = 4100
	House.teach(s)
	same(low.level, 4, "and never with the last of the gold")
	s.citadel.gold = 50000
	for i: int in 30:
		House.teach(s)
	check(low.level <= floori(0.6 * SideDoors.asks(10)), "they stop well before what the next floor asks")


func _base(people: int = 8) -> GameSession:
	var s: GameSession = account(7300, people)
	calm(s)
	s.decision = {}
	s.clock.hours += 24 * 10
	s.citadel.rations = 55.0
	s.citadel.gold = 5000
	for h: HeroData in s.heroes:
		h.personality_traits.assign(["Cautious"])
		h.arrived_day = 1
		h.loyalty = 60.0
		h.stress = 10.0
		h.fatigue = 10.0
		h.station = "barracks"
		h.equipped_weapon_durability = 100.0
	return s


func _asking() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	h.arrived_day = s.clock.day()
	check(Officers.problem(s, "second", h.hero_id).contains("just come"), "nobody who came today")
	h.arrived_day = 1
	h.loyalty = 20.0
	check(Officers.problem(s, "second", h.hero_id) != "", "nobody who does not trust you")
	h.loyalty = 60.0
	check(s.appoint("second", h.hero_id)["ok"], "anybody else can be asked")
	near(h.loyalty, 66.0, "and is glad of it", 0.01)
	check(not s.appoint("yard", h.hero_id)["ok"], "one person, one job")
	check(s.appoint("second", "")["ok"], "it can be taken away")
	near(h.loyalty, 56.0, "and that hurts more", 0.01)
	s.appoint("second", h.hero_id)
	near(h.loyalty, 56.0, "asking again is no honour", 0.01)
	s.appoint("second", s.heroes[1].hero_id)
	near(h.loyalty, 46.0, "being replaced is the same as being sent away", 0.01)
	same(Officers.office_of(s, h.hero_id), "", "and they have no job then")


func _passed_over() -> void:
	var s: GameSession = _base()
	s.heroes[1].personality_traits.assign(["Ambitious"])
	raise_to(s.heroes[1], 8)
	raise_to(s.heroes[2], 9)
	s.heroes[1].loyalty = 60.0
	s.heroes[2].loyalty = 60.0
	s.appoint("yard", s.heroes[0].hero_id)
	near(s.heroes[1].loyalty, 54.0, "the ambitious one minds", 0.01)
	near(s.heroes[2].loyalty, 60.0, "the better but easier one does not", 0.01)
	s.appoint("stores", s.heroes[3].hero_id)
	near(s.heroes[1].loyalty, 54.0, "and not every time", 0.01)


func _second() -> void:
	var s: GameSession = _base()
	Officers.dawn(s)
	check(s.heroes.all(func(h: HeroData) -> bool: return h.station == "barracks"), "without officers nobody is sent anywhere")
	s.appoint("second", s.heroes[0].hero_id)
	var plan: int = s.post_plan().size()
	Officers.dawn(s)
	same(s.heroes.filter(func(h: HeroData) -> bool: return h.station != "barracks").size(), plan, "the second fills every post the fairy would")
	check(plan > 1, "and there were some")
	var t: GameSession = _base()
	t.appoint("second", t.heroes[0].hero_id)
	t.heroes[0].add_injury("deep_gash", 1, "a test")
	Officers.dawn(t)
	check(t.heroes.all(func(h: HeroData) -> bool: return h.station == "barracks"), "a hurt officer does nothing")


func _kept_back() -> void:
	var s: GameSession = _base()
	s.appoint("second", s.heroes[0].hero_id)
	s.heroes[1].station = "yard"
	s.assign_hero_to_station(s.heroes[1].hero_id, "barracks")
	s.heroes[2].stress = 70.0
	for i: int in 3:
		Officers.dawn(s)
	same(s.heroes[1].station, "barracks", "whoever you sent to the cots yourself stays there")
	same(s.heroes[2].station, "barracks", "and nobody close to breaking is put to work")
	for h: HeroData in s.heroes.slice(3):
		h.station = "barracks"
	check(s.assign_hero_to_station(s.heroes[1].hero_id, "yard")["ok"], "they can be sent to the yard again")
	check(not s.heroes[1].feats.has("kept_back"), "until you give them a post again")


func _stores() -> void:
	var s: GameSession = _base()
	s.appoint("stores", s.heroes[0].hero_id)
	s.assign_hero_to_station(s.heroes[1].hero_id, "smithy")
	s.heroes[2].equipped_weapon_durability = 30.0
	s.heroes[3].equipped_weapon_durability = 20.0
	s.heroes[4].equipped_weapon_durability = 40.0
	s.heroes[5].equipped_weapon_durability = 60.0
	Officers.dawn(s)
	same(s.heroes.map(func(h: HeroData) -> float: return h.equipped_weapon_durability).slice(2, 6), [100.0, 100.0, 40.0, 60.0], "the two worst blades are mended")
	same(s.heroes.filter(func(h: HeroData) -> bool: return h.station == "mess").size(), 0, "with a full larder nobody is sent to cook")
	s.citadel.rations = 5.0
	s.citadel.gold = s.daily_upkeep() * 3 + int(Tables.economy("repair_gold")) - 1
	var gold: int = s.citadel.gold
	Officers.dawn(s)
	same(s.heroes.filter(func(h: HeroData) -> bool: return h.station == "mess").size(), 1, "with an empty one somebody is")
	same(s.citadel.gold, gold, "and the last three days of wages are not touched")
	s.citadel.gold += 1
	Officers.dawn(s)
	check(s.citadel.gold < gold, "one Gold more and they are")


func _trainer() -> void:
	var s: GameSession = _base()
	s.citadel.officers = {}
	s.appoint("yard", s.heroes[0].hero_id)
	for h: HeroData in s.heroes.slice(1, 1 + s.citadel.slots("yard")):
		h.station = "yard"
	s.heroes[1].fatigue = 90.0
	s.heroes[2].stress = 80.0
	Officers.dawn(s)
	same([s.heroes[1].station, s.heroes[2].station], ["barracks", "barracks"], "the worn-out are sent to bed")
	check(s.heroes.filter(func(h: HeroData) -> bool: return h.station == "yard").size() >= s.citadel.slots("yard") - 1, "and others take their place")


func _ways() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	h.personality_traits.assign(["Hot-Blooded"])
	h.trait_known = false
	check(Officers.way_text("yard", h).contains("Nobody knows"), "how they will do it is not given away")
	h.trait_known = true
	check(Officers.way_text("yard", h).contains("Loud"), "once known, it is said")
	s.appoint("yard", h.hero_id)
	near(Officers.drill(s), 1.1, "a loud trainer teaches faster", 0.001)
	Officers.dawn(s)
	check(s.heroes[5].stress > 10.5, "and everybody pays for it", str(s.heroes[5].stress))
	var wrong: Array[String] = []
	for office: String in Officers.table()["offices"]:
		for t: String in Officers.row(office)["ways"]:
			if not Traits.table()["traits"].has(t):
				wrong.append(t)
	check(wrong.is_empty(), "every way belongs to a trait that exists", str(wrong))


func _gone() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	s.appoint("stores", h.hero_id)
	check(Officers.for_the_wall(s, h).contains("stores"), "the wall says what they did")
	s._remove(h)
	check(Officers.holder(s, "stores") == null and s.citadel.officers["stores"]["last"] == h.given_name(), "the office stands empty, and remembers them")
	Officers.dawn(s)
	check(s.appoint("stores", s.heroes[1].hero_id)["ok"], "somebody else can be asked")
	same(s.citadel.officers["stores"]["last"], "", "who is told once whose list it was")


func _one_of_each() -> void:
	var s: GameSession = _base()
	s.citadel.wards = {"3": {"state": Wards.LOCKED_RUIN, "hours": 0.0}}
	check(House.turn(s, "hard_hand")["ok"] and House.turn(s, "by_merit")["ok"] and House.turn(s, "fines")["ok"], "how you run the house does not wait for the High Keep")
	check(House.problem(s, "night_watch").contains("ruin"), "the old rules do")
	check(not House.turn(s, "easy_hand")["ok"], "the other hand waits until tomorrow")
	s.clock.hours += 24
	check(House.turn(s, "easy_hand")["ok"] and not House.stands(s.citadel, "hard_hand"), "then it takes the place of the first")
	s.citadel.wards = {}
	check(House.turn(s, "no_synthesis")["ok"] and House.turn(s, "night_watch")["ok"], "and none of them count against the two of the keep")
	for id: String in House.table()["decrees"]:
		if House.group(id) != "":
			check(House.table()["groups"].has(House.group(id)) and UiKit.icon_texture(House.row(id)["icon"]) != null, "%s has a place on the page" % id)


func _what_rules_do() -> void:
	var s: GameSession = _base()
	House.turn(s, "by_merit")
	raise_to(s.heroes[4], 9)
	near(House.loyalty(s, s.heroes[4]), 2.0, "the best are better off", 0.001)
	var worse: int = s.heroes.filter(func(h: HeroData) -> bool: return House.loyalty(s, h) < 0.0).size()
	same(worse, s.heroes.size() - 3, "everybody but three is worse off")
	s.citadel.decrees = {}
	House.turn(s, "even_shares")
	s.heroes[1].personality_traits.assign(["Proud"])
	near(House.loyalty(s, s.heroes[1]), -1.0, "even shares hurt the proud", 0.001)
	near(House.loyalty(s, s.heroes[2]), 0.5, "and please the rest", 0.001)
	s.citadel.decrees = {}
	House.turn(s, "fines")
	House.turn(s, "hard_hand")
	check(House.quiets(s.citadel, "bread"), "nobody steals when it costs them")
	near(Bearing.parts(s, s.heroes[2]).reduce(func(a: float, p: Dictionary) -> float: return a + float(p.get("obey", 0.0)), 0.0), 6.0, "both make them readier to obey in the Tower", 0.001)
	near(House.times(s.citadel, "drill"), 1.08, "and they learn faster", 0.001)
	near(House.sum(s.citadel, "stress"), 2.0, "at a price", 0.001)
	var a: GameSession = _base()
	var b: GameSession = _base()
	House.turn(b, "talked_over")
	a.citadel.lobby_panic = 50.0
	b.citadel.lobby_panic = 50.0
	a.advance_hour()
	b.advance_hour()
	check(b.citadel.lobby_panic < a.citadel.lobby_panic, "talking takes the fear out faster")


## The point of it: a week in which the Master does nothing at all.
func _a_week_alone() -> void:
	var ends: Array[Dictionary] = []
	for with: bool in [false, true]:
		var s: GameSession = _base()
		s.citadel.rations = 20.0
		if with:
			s.appoint("second", s.heroes[0].hero_id)
			s.appoint("stores", s.heroes[1].hero_id)
			s.appoint("yard", s.heroes[2].hero_id)
		var idle: int = 0
		for d: int in 7:
			s.decision = {}
			s.wait_until_dawn()
			s.decision = {}
			idle += s.post_plan().size()
		ends.append({"idle": idle, "food": s.citadel.rations, "gold": s.citadel.gold, "stress": s.heroes.reduce(func(n: float, h: HeroData) -> float: return n + h.stress, 0.0) / s.heroes.size()})
	check(int(ends[1]["idle"]) * 3 < int(ends[0]["idle"]), "a week without a Master leaves few empty posts", str(ends))
	check(float(ends[1]["food"]) > float(ends[0]["food"]), "and food in the larder", str(ends))
	print("    a week alone, without and with officers: %s" % str(ends))


func _saved() -> void:
	var s: GameSession = _base()
	s.appoint("yard", s.heroes[0].hero_id)
	House.turn(s, "easy_hand")
	var back: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(Officers.holder(back, "yard") != null and House.stands(back.citadel, "easy_hand"), "offices and rules are still there after a restart")
	var d: Dictionary = s.to_dict()
	d["citadel"].erase("officers")
	check(GameSession.from_dict(JSON.parse_string(JSON.stringify(d))).citadel.officers.is_empty(), "a save from before has none")
