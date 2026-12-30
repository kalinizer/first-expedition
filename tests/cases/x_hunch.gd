extends TestCase
## The small network that leans a squad a little: core/evolve/Hunch.gd.


func title() -> String:
	return "A hunch: small, bounded, saved, and heeded by who they are"


func run() -> void:
	check(Hunch.weights().size() == Hunch.SIZE, "the network of data/hunch.json is in the game", str(Hunch.weights().size()))
	var s: GameSession = account(41)
	calm(s)
	s.heroes[0].personality_traits.assign(["Reckless"])
	s.heroes[1].personality_traits.assign(["Loyal"])
	s.heroes[2].personality_traits.assign(["Lone Wolf"])
	s.heroes[1].habits = Habits.sound({"ways": {"swarm": {"care": 0.5}}})
	s.floors_cleared = 3
	s.start_expedition(4, ids(s), s.heroes[0].hero_id)
	for i: int in 400:
		s.raid.tick()
	var felt: Array[CombatUnit] = []
	for u: CombatUnit in s.raid.living(0):
		if u.sway.has("now"):
			felt.append(u)
	check(felt.size() >= 2, "in a fight they have one", str(felt.size()))
	var bounded: bool = true
	for u: CombatUnit in felt:
		for sort: String in u.sway["now"]:
			for way: String in u.sway["now"][sort]:
				bounded = bounded and Ways.clamped(way, float(u.sway["now"][sort][way])) == float(u.sway["now"][sort][way])
	check(bounded, "it never goes past the ends of a way")
	near(Hunch.heeds(s.heroes[0]), 0.3, "the reckless hardly listen")
	check(Hunch.heeds(s.heroes[2]) < Hunch.heeds(s.heroes[1]), "the lone listen less than the loyal")

	# whatever anybody could see, what comes out is small and a number
	var rng: DeterministicStream = DeterministicStream.derive(41, "FORM", 1)
	var fine: bool = true
	for i: int in 300:
		var x: PackedFloat32Array = []
		for j: int in Hunch.IN:
			x.append(rng.range_f(-1.0, 1.0))
		for v: float in Hunch.lean(Hunch.weights(), x):
			fine = fine and is_finite(v) and absf(v) <= 1.0
	check(fine, "nothing there is to see makes it say more than 1")

	# out of a save in the middle of a fight
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(var_to_bytes(twin.to_dict()) == var_to_bytes(s.to_dict()), "it is in the save")
	while s.raid.outcome == "" and s.raid.ticks < 4000:
		s.raid.tick()
		twin.raid.tick()
	same(Rewatch.mark(twin.raid), Rewatch.mark(s.raid), "and the fight goes on the same out of it")

	# off is off
	Habits.paused = true
	check(Hunch.weights().is_empty(), "with learning off there is none")
	Habits.paused = false
	finished = true
