extends TestCase
## The first ten minutes: one person who asks, one thing to do, and something overhead.


func title() -> String:
	return "The first ten minutes"


func run() -> void:
	var s: GameSession = account(8201, 1)
	check(s.would_greet() and s.greet()["ok"] and s.decision["subject"] == s.heroes[0].hero_id, "the first who arrives asks where they are")
	s.resolve_decision(s.decision_choices()[0]["id"])
	while s.heroes.size() < 5:
		s.citadel.gems = 500
		s.summon("normal")
	calm(s)
	var squad: Array[String] = ids(s).slice(0, 5)
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(s.start_expedition(1, squad, squad[0])["ok"], "up they go")
	check(s.raid.mind.has("above"), "and something is up there")
	var steps: int = 0
	var moved: float = 0.0
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		var was: Array = s.raid.living(0).map(func(u: CombatUnit) -> Vector2: return u.pos)
		s.raid.tick()
		steps += s.raid.events.filter(func(e: Dictionary) -> bool: return e["t"] == "above").size()
		if Above.on(s.raid) and int(s.raid.mind["above"]["steps"]) == 2 and was.size() == s.raid.living(0).size():
			for i: int in was.size():
				moved = maxf(moved, s.raid.living(0)[i].pos.distance_to(was[i]))
	check(steps >= 1 and steps <= 4, "its steps are heard", str(steps))
	check(moved < 0.05, "nobody moves while it goes by", str(moved))
	check(s.raid.outcome != "", "and it goes on afterwards", s.raid.outcome)
	s.finish_expedition()
	var again: CombatSimulator = Rewatch.open(s)
	while again.outcome == "" and again.ticks < 9000:
		again.tick()
	check(Rewatch.same(s, again), "fought again it comes out the same")
	if not s.heroes.is_empty():
		calm(s)
		s.decision = {}                       # a fight can end with a question, and that one is not about this
		var off: Dictionary = s.start_expedition(1, ids(s), s.heroes[0].hero_id)
		check(off["ok"], "they go up again", str(off))
		check(not s.raid.mind.has("above"), "once, and not again")
	twin.greeted = false
	twin.start_expedition(1, squad, squad[0])
	check(not twin.raid.mind.has("above"), "an account where nobody asked has nothing of it")
	finished = true
