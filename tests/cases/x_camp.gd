extends TestCase
## A fire on a floor to explore: when it can be lit, what it does, who comes to it, and that a saved fight, a replay and a server all see
## the same evening.


func title() -> String:
	return "A fire in the middle of a floor"


func _in(f: int, seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 5, 2 + f / 11)
	Twists.resting = true                # a plain floor: what camp does on a strange one is its own matter
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	Twists.resting = false
	s.raid.turn = {}
	return s


## As if they had walked half the land and it was quiet.
func _ready_to_sit(sim: CombatSimulator) -> void:
	for r: int in sim.bp.rooms.size():
		if not Explore.seen(sim, r):
			(sim.tour["seen"] as Array).append(r)
	sim.quiet = 10.0
	for m: CombatUnit in sim.in_it(1):       # some floors begin with a band in sight
		m.dead = true


## Whoever would stand up the next moment was never there.
func _nobody_in_sight(sim: CombatSimulator) -> void:
	for i: int in range(sim.bp.enemy_squad_definitions.size() - 1, sim.next_wave - 1, -1):
		if Explore.about_to_meet(sim):
			sim.bp.enemy_squad_definitions.remove_at(i)


func run() -> void:
	_when()
	_evening()
	_visitors()
	_same()
	finished = true


func _when() -> void:
	var s: GameSession = _in(6, 11)
	var sim: CombatSimulator = s.raid
	check(not s.make_camp()["ok"], "nobody sits down before they know the land")
	_ready_to_sit(sim)
	sim.quiet = 0.5
	check(Camp.problem(sim) != "", "nor right after a fight")
	sim.quiet = 10.0
	if Explore.about_to_meet(sim):
		check(Camp.problem(sim) != "", "nor with a band in plain sight that has not stood up yet")
	_nobody_in_sight(sim)
	same(Camp.problem(sim), "", "with half of it seen and nobody near they can")
	check(Camp.risk(sim) >= 0.0 and Camp.risk(sim) <= float(Camp.table()["most"]), "what it risks is known before")
	check(s.make_camp()["ok"], "the fire is lit")
	same((s.orders[-1] as Array).slice(1, 2), ["camp"], "and written down")
	check(not s.make_camp()["ok"], "one a floor")
	var strip: GameSession = account(11, 5)
	strip.maps = false
	calm(strip)
	strip.start_expedition(1, ids(strip), strip.heroes[0].hero_id)
	check(strip.raid != null and Camp.problem(strip.raid) != "" and Camp.risk(strip.raid) == 0.0, "there is no camp on a strip")


func _evening() -> void:
	var s: GameSession = _in(23, 12)
	var sim: CombatSimulator = s.raid
	sim.bp.enemy_squad_definitions.clear()
	_ready_to_sit(sim)
	same(Camp.risk(sim), 0.0, "with nobody left out there nobody can come")
	for u: CombatUnit in sim.in_it(0):
		u.hp = u.max_hp * 0.4
		u.wind = 10.0
		u.cold = 60.0
		u.hero.stress = 40.0
	Camp.order(sim)
	sim.tour.erase("pot")                # the fire alone: x_pot has the cooking
	var c: Dictionary = sim.tour["camp"]
	same(c["scene"], "patch", "somebody badly hurt is what the evening is about")
	for i: int in 400:
		Explore.tick(sim, 0.05)
		for u: CombatUnit in sim.in_it(0):
			var to: Vector2 = Explore.place(sim, u) if Camp.on(sim) else Vector2.INF
			if to != Vector2.INF:
				sim._walk(u, to, 0.05, 1.0)
		if not Camp.on(sim):
			break
	check(not Camp.on(sim) and Camp.made(sim), "it burns down by itself")
	check(sim.in_it(0).all(func(u: CombatUnit) -> bool: return u.ratio() > 0.6 and u.ratio() < 0.9 and u.wind > 99.0), "health and breath come back, not all of it")
	check(sim.in_it(0).all(func(u: CombatUnit) -> bool: return u.cold < 20.0 and u.hero.stress < 40.0), "warmth and quiet as well")
	var a: String = sim.unit(int(c["a"])).hero.hero_id
	var b: String = sim.unit(int(c["b"])).hero.hero_id
	var key: String = SocialBondManager._key(a, b)
	var had: float = float(s.bonds.closeness.get(key, 0.0))
	sim.outcome = "clear"
	Camp.bring_home(s, {})
	near(float(s.bonds.closeness.get(key, 0.0)) - had, float(Camp.table()["hours"]), "and the two are closer for it")


## Sat down at many fires: as many visitors as the button says, further off when they were heard, and never the ones by the goal.
func _visitors() -> void:
	var said: float = 0.0
	var came: int = 0
	var fires: int = 0
	var wrong: int = 0
	var met: int = 0
	var far: Array = [[], []]
	for n: int in 60:
		var s: GameSession = _in([4, 7, 12, 16, 22, 28][n % 6], 400 + n)
		var sim: CombatSimulator = s.raid
		_ready_to_sit(sim)
		_nobody_in_sight(sim)
		said += Camp.risk(sim)
		for u: CombatUnit in sim.in_it(0):       # every other squad is worn out
			u.hero.stress = 85.0 if n % 2 == 0 else 0.0
		Camp.order(sim)
		fires += 1
		var c: Dictionary = sim.tour["camp"]
		if int(c["comes"]) < 0:
			continue
		came += 1
		var w: Dictionary = sim.bp.enemy_squad_definitions.filter(func(o: Dictionary) -> bool: return int(o["no"]) == int(c["comes"]))[0]
		wrong += int(w["goal"] or w["ambush"])
		c["left"] = float(c["when"]) - 0.01
		if Camp.brings(sim, w):
			var d: float = INF
			for u: Dictionary in w["units"]:
				d = minf(d, (u["at"] as Vector2).distance_to(c["at"]))
				wrong += int(sim.bp.land.at(u["at"]) != Country.OPEN)
			met += int(d > 3.0 and d < 14.0)
			far[int(c["heard"])].append(d)
	var mean: Callable = func(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(1, a.size())
	check(not far[0].is_empty() and not far[1].is_empty() and mean.call(far[1]) > mean.call(far[0]) + 1.5, "a watch that hears them has more room (%.1f m to %.1f)" % [mean.call(far[1]), mean.call(far[0])])
	print("    %d fires: %.1f visits expected, %d came" % [fires, said, came])
	check(absf(came - said) < 3.0 * sqrt(maxf(1.0, said)), "as many come as the button says")
	check(came > 0 and met == came and wrong == 0, "they stand near the fire, on open ground, and whoever guards the goal stays there")


func _same() -> void:
	var s: GameSession
	var lit: bool = false
	for n: int in 6:                         # not every fight has such a moment
		s = _in(7, 21 + n)
		for i: int in 6000:
			if s.raid.outcome != "" or Camp.problem(s.raid) == "":
				break
			s.raid.tick()
		if s.raid.outcome != "" or Camp.problem(s.raid) != "":
			continue
		lit = s.make_camp()["ok"]
		for i: int in 30:
			s.raid.tick()
		if Camp.on(s.raid) or s.raid.in_it(1).is_empty():
			print("    a moment for it in fight ", n)
			break
		print("    fight %d: a band walked in on them in the first breaths" % n)     # that puts a fire out, and is no saving
	check(lit, "in a real fight there comes a moment for it")
	check(Camp.on(s.raid), "and they sit by it")
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(Camp.on(back.raid), "a save finds them by the fire")
	for i: int in 3000:
		s.raid.tick()
		back.raid.tick()
		if s.raid.outcome != "":
			break
	same(Rewatch.mark(back.raid), Rewatch.mark(s.raid), "and goes on as it would have")
