extends TestCase
## What a star costs, what can be taken into the chamber, the writs, and the hard climb that pays for it.


func title() -> String:
	return "The way to the next star"


func run() -> void:
	_price()
	_along()
	_limit()
	_oil()
	_writs()
	_streak()
	_hard()
	_old()
	finished = true


func _ready(seed_value: int, star: int = 1) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.decision = {}
	var h: HeroData = s.heroes[0]
	h.star_rank = star
	h.growth_ceiling = 6
	h.level = h.promotion_level()
	h.skill_proficiencies[h.main_skill()] = 100000
	s.citadel.stones = 200
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func _price() -> void:
	var last: int = 0
	for star: int in range(1, 6):
		var s: GameSession = _ready(40, star)
		var cost: int = StarRoad.price(s.heroes[0])
		check(cost > last, "star %d costs %d, more than the one before" % [star + 1, cost])
		last = cost
		s.citadel.stones = cost - 1
		check(not s.start_promotion(s.heroes[0].hero_id)["ok"] and s.citadel.stones == cost - 1, "one stone short is short")
		s.citadel.stones = cost
		check(s.start_promotion(s.heroes[0].hero_id)["ok"] and s.citadel.stones == 0, "and that is the whole price")


func _along() -> void:
	var s: GameSession = _ready(41)
	var h: HeroData = s.heroes[0]
	var before: PackedByteArray = var_to_bytes(s.to_dict())
	for wrong: String in ["gold", "line line", "oil", "blank"]:
		check(not s.start_promotion(h.hero_id, wrong)["ok"], "\"%s\" cannot be taken along" % wrong)
	check(var_to_bytes(s.to_dict()) == before, "and a no costs nothing")
	check(s.start_promotion(h.hero_id, "line")["ok"], "the walls are lined")
	same(s.citadel.stones, 200 - 2 - 1, "for half the price on top")
	# The same people, with and without
	var won: Array[int] = [0, 0]
	for n: int in 150:
		for with: int in 2:
			var h2: HeroData = h
			h2.star_rank = 1
			h2.composure = 45.0
			h2.sanity = 90.0
			h2.stress = 20.0
			won[with] += int(PromotionEngine.run(h2, s.world_of(h2), DeterministicStream.derive(900 + n, "PROMOTION"), StarRoad.steadier(["line"] if with == 1 else []))["success"])
	check(won[1] > won[0] + 8, "more of them come back from lined walls", "%d and %d of 150" % [won[0], won[1]])


func _limit() -> void:
	var s: GameSession = _ready(42)
	var h: HeroData = s.heroes[0]
	h.stress = 0.0
	h.composure = 80.0
	same(StarRoad.signs(h).map(func(d: Dictionary) -> String: return d["id"]), ["none"], "nothing speaks against somebody rested who can still grow")
	h.growth_ceiling = h.star_rank
	same(StarRoad.signs(h)[0]["id"], "limit", "whoever cannot go further is seen before the doors shut")
	same(PromotionEngine.counsel(h), StarRoad.words("limit"), "and the fairy says so")
	var hope: float = PromotionEngine.grit(h)
	s.ways["blank"] = 1
	check(PromotionEngine.counsel(h, ["blank"]) != StarRoad.words("limit"), "with an Unlit Star she says something else")
	check(s.start_promotion(h.hero_id, "blank")["ok"] and StarRoad.count(s, "blank") == 0, "it is used up at the door")
	h.star_rank = 1
	check(h.growth_ceiling == 2 and PromotionEngine.grit(h) > hope + 0.25, "and they are no likelier to stay in there than others")
	var free: GameSession = _ready(43)
	free.ways["blank"] = 1
	check(not free.start_promotion(free.heroes[0].hero_id, "blank")["ok"], "it is not wasted on somebody who has room")


func _oil() -> void:
	var seen: int = 0
	for n: int in 80:
		var s: GameSession = _ready(600 + n)
		var h: HeroData = s.heroes[0]
		h.composure = 20.0
		s.ways["oil"] = 1
		if not s.start_promotion(h.hero_id, "oil")["ok"] or s.trial["success"]:
			continue
		var rooms: int = (s.trial["rooms"] as Array).size() - 1
		var miss: int = seen % 3                # none, one, two rooms dark
		if miss > rooms:
			continue
		for r: int in rooms:
			s.face_room(r, r >= miss)
		s = _again(s)
		s.conclude_promotion()
		if miss == 0:
			check(s.hero(h.hero_id) != null and StarRoad.count(s, "oil") == 1, "every room was lit: they walk out and the oil is still there")
		elif miss == 1:
			check(s.hero(h.hero_id) != null and StarRoad.count(s, "oil") == 0, "one room was dark: the oil brings them out and is gone")
		else:
			check(s.hero(h.hero_id) == null and StarRoad.count(s, "oil") == 1, "two were dark: it is not enough")
		seen += 1
		if seen == 3:
			return
	check(false, "eighty trials and not three of them lost")


func _writs() -> void:
	var s: GameSession = _ready(44)
	check(s.can_summon("writ_4") != "" and s.can_summon("writ_7") != "", "no writ, no summons")
	for star: int in [3, 4]:
		StarRoad.add_writ(s, star, 1)
		s = _again(s)
		var gold: int = s.citadel.gold
		var banner: String = "writ_%d" % star
		while int(s.cursors.get("HERO", 0)) + 1 == MoebiusSummoner.anomaly_index(s.root, s.difficulty):
			s.cursors["HERO"] += 1
		s.heroes.resize(3)
		check(s.summon(banner)["hero"].star_rank >= star and s.citadel.gold == gold, "a writ for %d stars brings one, for no gold" % star)
		check(s.can_summon(banner) != "", "once")
	StarRoad.add_writ(s, 4, 1)
	s.cursors["HERO"] = MoebiusSummoner.anomaly_index(s.root, s.difficulty) - 1
	s.heroes.resize(3)
	check(s.summon("writ_4")["hero"].is_anomaly and StarRoad.writs(s, 4) == 1, "the one who remembers comes as they are, and the writ is not spent on them")


func _streak() -> void:
	var s: GameSession = _ready(45)
	var longest: int = 0
	var run_of: int = 0
	for n: int in 260:
		s.citadel.gold = 90000
		s.heroes.resize(1)
		var h: HeroData = s.summon("normal")["hero"]
		run_of = 0 if h.star_rank >= 3 else run_of + 1
		longest = maxi(longest, run_of)
	check(longest <= int(StarRoad.table()["streak"]), "nobody waits longer than it says for three stars", str(longest))
	check(longest >= 30, "and it is no more generous than that", str(longest))


func _hard() -> void:
	var s: GameSession = _ready(46)
	s.floors_cleared = 9
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, 25, 3)
	var squad: Array[String] = ids(s)
	check(not s.start_expedition(1, squad, squad[0], {}, [] as Array[String], "", false, true)["ok"], "the first floor has no harder way")
	check(not s.start_expedition(4, squad, squad[0], {}, [] as Array[String], "hold_gate", false, true)["ok"], "nor has a mission")
	var plain: float = TowerGenerator.blueprint(s.root, 10, s.difficulty, false, "", s.tower_air).might
	var might: float = float(StarRoad.table()["hard"]["might"])
	check(might > 1.0, "harder is harder")
	var xp: Array[int] = []
	for hard: bool in [false, true]:
		var t: GameSession = _again(s)
		check(t.start_expedition(10, squad, squad[0], {}, [] as Array[String], "", false, hard)["ok"], "up they go")
		near(t.raid.bp.might, plain * (might if hard else 1.0), "stronger by what the page says" if hard else "as the floor is")
		t = _again(t)
		near(t.raid.bp.might, plain * (might if hard else 1.0), "and a save in the middle of it knows")
		t.raid.outcome = "clear"
		var stones: int = t.citadel.stones
		var r: Dictionary = t.finish_expedition()["report"]
		xp.append(int(r["rows"][0]["xp"]))
		same(t.citadel.stones - stones, 12 if hard else 8, "stones as the page says")
		same([StarRoad.count(t, "oil"), StarRoad.count(t, "blank"), StarRoad.writs(t, 4)], [2, 1, 1] if hard else [1, 0, 1], "and what else there is")
		check((r["brought"] as Array).size() == (3 if hard else 2), "the report says it")
		if hard:
			check(StarRoad.first_hard(t, 10).is_empty() and not StarRoad.first_hard(t, 11).is_empty(), "the first time counts once for each floor")
	near(xp[1], xp[0] * 1.5, "half as much again is learned", 1.0)


func _old() -> void:
	var s: GameSession = _ready(47)
	s.floors_cleared = 12
	var d: Dictionary = s.to_dict()
	d.erase("ways")
	var old: GameSession = GameSession.from_dict(d)
	same([StarRoad.count(old, "oil"), StarRoad.writs(old, 3), StarRoad.writs(old, 4)], [2, 1, 1], "an older account gets what its floors would have given")
	old = _again(old)
	same([StarRoad.count(old, "oil"), StarRoad.writs(old, 3), StarRoad.writs(old, 4)], [2, 1, 1], "once")
	d["floors_cleared"] = 0
	check(GameSession.from_dict(d).ways.is_empty(), "and a new one nothing")
