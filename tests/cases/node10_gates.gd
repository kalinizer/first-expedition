extends TestCase


func title() -> String:
	return "Node 10: what comes later is behind gates"


func run() -> void:
	var s: GameSession = account(3)
	var shut: bool = true
	for r: Dictionary in [ReverseHeavenQuest.stage(s), ReverseHeavenQuest.advance(s, "")]:
		shut = shut and r["ok"] == false and r["reason"] != ""
	check(shut, "the Book of Reverse Heaven answers that it is locked")
	for f: String in ["floors_4_to_100", "book_of_reverse_heaven"]:
		check(not FeatureGates.open(f), "gate shut: " + f)
	check(FeatureGates.open("crack_of_time_and_space") and RiftRaidManager.asks(s).is_empty(), "rifts are in the game now, and nobody finds a new base")
	s.floors_cleared = 3
	check(not s.start_expedition(4, ids(s), "")["ok"], "Floor 4 cannot be entered even after the boss")
	var h: HeroData = s.heroes[0]
	h.level = 14
	h.star_rank = 2
	check(TraineeDispatch.problem(h, 100, -1) != "", "dispatch refuses level 14")
	h.level = 15
	h.star_rank = 1
	check(TraineeDispatch.problem(h, 100, -1) != "", "dispatch refuses 1 star")
	h.star_rank = 2
	same(TraineeDispatch.problem(h, 100, -1), "", "dispatch accepts level 15 with 2 stars")
	check(TraineeDispatch.problem(h, 171, 100) != "" and TraineeDispatch.problem(h, 172, 100) == "", "one contract every 72 in-world hours, to the hour")
	# The owner asked for the rest of the specs, and dispatch needs no floor above the third, so its gate is open now
	var gems: int = s.citadel.gems
	s.floors_cleared = 2
	check(not s.dispatch_trainee(h.hero_id)["ok"] and s.citadel.gems == gems and s.hero(h.hero_id) != null, "before the boss is down there is no contract, and nobody is sold")
	finished = true
