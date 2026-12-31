extends TestCase
## Whole fights in open country, watched for a squad that stands about with nobody to fight. It happened in one of a hundred: one of
## them could not get past a corner, circled a rock, could not choose between two fires, or two of them
## took turns at being nearest to a chest behind a wall,
## or one froze a step from the fire with a corner in between, and all the others waited for them
## until the time was up. A question to the Master and a camp fire are over by themselves and do not count. These are the floors and seeds it happened on, and what is measured is any standstill, whatever the reason.

const LONGEST: float = 20.0              # catching up over the whole map takes less


func title() -> String:
	return "Nobody waits for ever"


func run() -> void:
	var worst: String = ""
	var no_end: String = ""
	var most: float = 0.0
	for pair: Array in [[4, 9930101], [23, 9930606], [7, 9300505], [12, 9700404], [18, 9500101], [18, 9700303], [22, 9701313], [23, 9700606], [26, 9300303]]:
		var s: GameSession = account(pair[1], 5)
		calm(s)
		s.maps = true
		var f: int = pair[0]
		s.floors_cleared = f - 1
		for h: HeroData in s.heroes:
			WayTrialRun.ready_for(h, f + f / 2 + 5, 2 + f / 11)
		s.start_expedition(f, ids(s), s.heroes[0].hero_id)
		s.raid.turn = {}
		var sim: CombatSimulator = s.raid
		var bot: TestBot = TestBot.new(s)
		var mark: Vector2 = Vector2.ZERO
		var since: float = 0.0
		while sim.outcome == "" and sim.time < sim.bp.time_limit_sec + 5.0:
			sim.tick()
			if sim.ticks % 6 == 0:
				bot._command(sim)
			if not sim.in_it(1).is_empty() or Surprise.waits(sim) or Camp.on(sim) or Explore.middle(sim).distance_to(mark) > 1.5:
				mark = Explore.middle(sim)
				since = sim.time
			most = maxf(most, sim.time - since)
			if sim.time - since > LONGEST:
				worst += "floor %d, seed %d, after %.0f s; " % [f, pair[1], since]
				break
		if sim.outcome == "" and sim.time - since <= LONGEST:
			no_end += "floor %d, seed %d; " % [f, pair[1]]
	print("    the longest anybody stood about: %.1f s" % most)
	same(worst, "", "nine floors where they once stood for good, and now they do not")
	same(no_end, "", "and every fight comes to an end")
	finished = true
