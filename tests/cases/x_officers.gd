extends TestCase
## Officers: who may be one, what they do alone, and what they may only propose.


func title() -> String:
	return "Officers: they run it, you decide"


func run() -> void:
	_who()
	_stores()
	_drill()
	_second()
	_never()
	_leaves()
	finished = true


static func base(seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 8)
	calm(s)
	s.decision = {}
	s.floors_cleared = 3
	s.citadel.gold = 20000
	s.citadel.rations = 100.0
	for h: HeroData in s.heroes:
		h.loyalty = 60.0
		h.star_rank = maxi(2, h.star_rank)
		h.stress = 10.0
		h.fatigue = 0.0
		h.persistent_injuries.clear()
	return s


func _who() -> void:
	var s: GameSession = base(8301)
	var h: HeroData = s.heroes[0]
	h.star_rank = 1
	check(not s.appoint("second", h.hero_id)["ok"], "one star is not enough")
	h.star_rank = 2
	h.loyalty = 30.0
	check(not s.appoint("second", h.hero_id)["ok"], "nor is somebody who does not trust you")
	h.loyalty = 60.0
	check(s.appoint("second", h.hero_id)["ok"] and s.officers["second"] == h.hero_id, "otherwise it is done")
	s.appoint("drill", h.hero_id)
	same(s.officers, {"drill": h.hero_id}, "one person, one office")
	s.appoint("drill", s.heroes[1].hero_id)
	check(s.officers["drill"] == s.heroes[1].hero_id and h.loyalty < 60.0, "being replaced hurts")
	s.floors_cleared = 1
	s.officers.clear()
	check(not s.appoint("drill", h.hero_id)["ok"], "and not on the first days")


func _stores() -> void:
	var s: GameSession = base(8302)
	s.citadel.rations = 6.0
	s.appoint("quartermaster", s.heroes[0].hero_id)
	Officers.dawn(s)
	check(s.heroes.any(func(h: HeroData) -> bool: return h.station == "mess"), "with little food somebody cooks")
	check(s.heroes.filter(func(h: HeroData) -> bool: return h.station != "barracks").size() >= 2, "and empty posts are filled")
	var p: Array = s.proposals.filter(func(x: Dictionary) -> bool: return x["kind"] == "build")
	same(p.size(), 1, "one thing to build is proposed")
	var gold: int = s.citadel.gold
	var level: int = s.citadel.level(p[0]["station"])
	same(s.citadel.gold, gold, "and not a coin is spent before you answer")
	check(s.answer_proposal(p[0]["id"], true)["ok"] and s.citadel.level(p[0]["station"]) == level + 1 and s.citadel.gold < gold, "yes builds it")
	check(not s.answer_proposal(p[0]["id"], true)["ok"], "once")


func _drill() -> void:
	var s: GameSession = base(8303)
	s.appoint("drill", s.heroes[0].hero_id)
	s.appoint("quartermaster", s.heroes[1].hero_id)
	var tired: HeroData = s.heroes[2]
	s.assign_hero_to_station(tired.hero_id, "yard")
	tired.fatigue = 78.0
	Officers.dawn(s)
	same(tired.station, "barracks", "worn-out people go to bed, and nobody puts them back to work the same morning")
	s.appoint("quartermaster", s.heroes[1].hero_id)
	for h: HeroData in s.heroes:                 # or the yard is full by now
		if h != tired and h.station == "yard":
			h.station = "barracks"
	tired.fatigue = 20.0
	Officers.dawn(s)
	same(tired.station, "yard", "and back when they are rested")


func _second() -> void:
	var s: GameSession = base(8304)
	s.appoint("second", s.heroes[0].hero_id)
	s.heroes[3].loyalty = 20.0
	Officers.dawn(s)
	check(s.heroes[3].loyalty > 20.0, "somebody listens to whoever trusts you least")
	near(Officers.calms(s), 0.6, "fewer refuse")
	s.heroes[0].add_injury("cut" if Tables.table("injuries").has("cut") else str(Tables.table("injuries").keys()[1]), 1, "test")
	near(Officers.calms(s), 1.0, "not while they lie on a cot")
	for h: HeroData in s.heroes:
		h.stress = 70.0
	s.heroes[0].persistent_injuries.clear()
	Officers.dawn(s)
	check(s.proposals.any(func(p: Dictionary) -> bool: return p["kind"] == "rest"), "a tired base is brought to you")
	check(s.answer_proposal(s.proposals[0]["id"], false)["ok"] and s.everyone == "" and s.proposals.is_empty(), "no means no")


## Thirty days of all three with nobody at the desk.
func _never() -> void:
	var s: GameSession = base(8305)
	for i: int in 3:
		s.appoint((Officers.table()["roles"] as Dictionary).keys()[i], s.heroes[i].hero_id)
	var people: int = s.heroes.size()
	var gems: int = s.citadel.gems
	var stones: int = s.citadel.stones
	var spent: bool = false
	for d: int in 14:
		var levels: Dictionary = s.citadel.levels.duplicate()
		s.decision = {}
		Officers.dawn(s)
		spent = spent or s.citadel.levels != levels
	check(not spent and s.heroes.size() == people and s.memorial.fallen.is_empty() and s.raid == null and s.trial.is_empty() and s.citadel.gems == gems and s.citadel.stones == stones,
		"alone they never build, summon, promote, sacrifice or send anybody anywhere")
	for p: Dictionary in s.proposals:
		check(p["kind"] in ["build", "promote", "rest"], "and never ask to")


func _leaves() -> void:
	var s: GameSession = base(8306)
	s.appoint("second", s.heroes[0].hero_id)
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(back.officers, s.officers, "a save keeps them")
	s.dismiss(s.heroes[0].hero_id)
	check(s.officers.is_empty(), "somebody who is gone holds no office")
