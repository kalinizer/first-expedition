extends TestCase
## The way home once a floor is won: that every way does what its button says, that nobody dies of anything but a fight they could have
## left out, and that a save, a replay and a server see the same.


func title() -> String:
	return "A way back that hurts"


func _in(f: int, seed_value: int, kind: String = "") -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 5, 2 + f / 11)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	for k: String in ["surprise", "wayback"]:
		s.raid.tour.erase(k)
	if kind != "":
		WayBack.put(s.raid, kind)
	return s


## The goal is won without a fight, and they are standing there.
func _won(kind: String, seed_value: int = 300) -> GameSession:
	var s: GameSession = _in(7, seed_value, kind)
	var sim: CombatSimulator = s.raid
	for m: CombatUnit in sim.in_it(1):
		m.dead = true
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for u: CombatUnit in sim.in_it(0):
		u.pos = sim.bp.land.beside(sim.bp.objective_point() + Vector2.from_angle(u.uid * 1.2) * 1.3, sim.bp.objective_point())
	sim.in_it(0)[2].hp = sim.in_it(0)[2].max_hp * (0.2 if kind == "carried" else 0.9)
	sim.quiet = 9.0
	sim.tick()
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func _luck(sim: CombatSimulator, i: int, yes: bool) -> void:
	for n: int in 5000:
		if DeterministicStream.derive(77, "WAYBACK", n).chance(WayBack.chance(sim, i) / 100.0) == yes:
			sim.minds = DeterministicStream.derive(77, "WAYBACK", n)
			return


func _on(s: GameSession, most: int = 6000) -> void:
	while s.raid.outcome == "" and s.raid.ticks < most:
		s.raid.tick()


func run() -> void:
	_every_way()
	_odds()
	_carried()
	_called()
	_by_themselves()
	_rare()
	_whole()
	await _screen()
	finished = true


## The question on the smallest screen and on a common one, with every reason there is.
func _screen() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: bool = g.autosave
	var before_that: Variant = g.session
	g.autosave = false
	var s: GameSession = _won("behind")
	var why: Dictionary = WayBack.table()["why"]
	WayBack.of(s.raid)["said"] = why.keys().map(func(k: String) -> Dictionary: return {"text": str(why[k]["text"]).format({"n": 3, "who": "Bartholomew"}), "n": int(why[k]["n"])})
	g.session = s
	for at: Vector2i in [Vector2i(800, 360), Vector2i(1280, 720)] as Array[Vector2i]:
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var hud: CombatHUD = CombatHUD.new()
		port.add_child(hud)
		var view: ArenaView = ArenaView.new()
		view.place = ArenaSet.new()
		hud.open(s.raid, view)
		for i: int in 6:
			await suite.process_frame
		check(hud._question != null, "%dx%d: the question is on the screen" % [at.x, at.y])
		if hud._question != null:
			var card: Rect2 = hud._question.get_global_rect()
			var over: Array = hud.covered().filter(func(r: Rect2) -> bool: return r.has_area() and r != card and r.grow(-1.0).intersects(card.grow(-1.0)))
			check(over.is_empty() and Rect2(Vector2.ZERO, at).encloses(card), "%dx%d: it fits and covers nothing" % [at.x, at.y], "%s over %s" % [card, over])
			same(hud._question.find_children("*", "Button", true, false).size(), 3, "%dx%d: three ways" % [at.x, at.y])
		view.free()
		port.queue_free()
		await suite.process_frame
	g.session = before_that
	g.autosave = kept


func _every_way() -> void:
	for kind: String in WayBack.table()["kinds"]:
		for i: int in 3:
			var s: GameSession = _won(kind)
			var sim: CombatSimulator = s.raid
			var o: Dictionary = WayBack.options(sim)[i]
			var ok: bool = sim.outcome == "" and WayBack.open(sim)
			_luck(sim, i, false)
			var hp: Array = sim.in_it(0).map(func(u: CombatUnit) -> float: return u.ratio())
			ok = ok and s.choose_way_back(i)["ok"] and not s.choose_way_back(i)["ok"]
			_on(s)
			ok = ok and sim.outcome == "clear" and sim.in_it(0).size() == 5
			var home: bool = sim.in_it(0).all(func(u: CombatUnit) -> bool: return u.pos.distance_to(sim.bp.spawn_point()) < 4.5)
			ok = ok and home != bool(o.get("here", false))
			for n: int in 5:
				var now: float = sim.in_it(0)[n].ratio()
				ok = ok and absf(now - (maxf(float(WayBack.table()["floor"]), hp[n] - float(o["hurt"])) if o.has("hurt") else minf(1.0, hp[n] + float(o.get("heal", 0.0))))) < 0.05
			var full: Dictionary = _paid(s, 1.0)
			var got: Dictionary = _paid(s, -1.0)
			ok = ok and absi(int(got["gold"]) - roundi(int(full["gold"]) * float(o["keep"]))) <= 1 and str(got["said"]) != "" and got["gems"] == full["gems"]
			check(ok, "%s: %s does what the button says" % [kind, str(o["label"]).to_lower()])


## What this fight pays when they bring that much of it home, on a copy. -1 leaves it as it was decided.
func _paid(s: GameSession, keep: float) -> Dictionary:
	var c: GameSession = _again(s)
	if keep >= 0.0:
		WayBack.of(c.raid)["keep"] = keep
	var gold: int = c.citadel.gold
	c.finish_expedition()
	var r: Dictionary = c.report
	return {"gold": int(r["gains"]["gold"]), "gems": int(r["gains"]["gems"]), "said": r["wayback"]["text"], "had": gold}


func _odds() -> void:
	var s: GameSession = _won("behind")
	var sim: CombatSimulator = s.raid
	var sum: int = int(WayBack.options(sim)[0]["risk"])
	for r: Dictionary in WayBack.of(sim)["said"]:
		sum += int(r["n"])
	check(WayBack.chance(sim, 0) == clampi(sum, 5, 85) and WayBack.hint(sim, 0).contains("%d%%" % WayBack.chance(sim, 0)) and WayBack.chance(sim, 2) == 0, "the number under the button is the sum of what is listed, and leaving the loot is sure")
	var came: int = 0
	var want: float = WayBack.chance(sim, 0) / 100.0
	var asked: Dictionary = WayBack.of(sim).duplicate(true)
	for n: int in 300:
		sim.tour["wayback"] = asked.duplicate(true)
		sim.minds = DeterministicStream.derive(9, "WAYBACK", n)
		s.choose_way_back(0)
		came += int(WayBack.of(sim)["comes"])
	near(came / 300.0, want, "and it is what is thrown for: %d of 300 at %d%%" % [came, roundi(want * 100.0)], 0.09)
	s = _in(7, 301, "behind")
	for m: CombatUnit in s.raid.in_it(1):
		m.gone = true
	s.raid.tour["warned"] = true
	while s.raid.in_it(1).size() < 2 and s.raid.ticks < 3000:
		s.raid.tick()
	for m: CombatUnit in s.raid.in_it(1).slice(0, 2):
		m.gone = true
	var said: Array = WayBack._reasons(s.raid).map(func(r: Dictionary) -> int: return int(r["n"]))
	check(said.any(func(n: int) -> bool: return n > 0) and said.has(-8), "who got away and what they were told both count: %s" % [said])


func _carried() -> void:
	var s: GameSession = _won("carried")
	var sim: CombatSimulator = s.raid
	var hurt: CombatUnit = sim.unit(int(WayBack.of(sim)["hurt"]))
	check(hurt == sim.in_it(0)[2] and WayBack.sees(sim).contains(hurt.label), "the one who is worst off is carried")
	_luck(sim, 0, true)
	s.choose_way_back(0)
	check(is_equal_approx(WayBack.pace(sim), 0.6), "and it is slow")
	while sim.in_it(1).is_empty() and sim.ticks < 6000:
		sim.tick()
	check(not sim.in_it(1).is_empty() and hurt.stagger > 0.5 and sim.in_it(1).size() <= int(WayBack.row(sim)["band"]) and sim.in_it(1).all(func(m: CombatUnit) -> bool: return m.ratio() <= float(WayBack.row(sim)["worth"]) + 0.01), "somebody is there: %d of them, not at their best, and one has to be put down first" % sim.in_it(1).size())
	s = _won("carried")
	var t: GameSession = _in(7, 300, "carried")
	for m: CombatUnit in t.raid.in_it(1):
		m.dead = true
	t.raid.next_wave = t.raid.bp.enemy_squad_definitions.size()
	for u: CombatUnit in t.raid.in_it(0):
		u.pos = t.raid.bp.objective_point()
	t.raid.quiet = 9.0
	t.raid.tick()
	check(t.raid.outcome == "clear", "when everybody can walk nobody is carried, and it is over as ever")


func _called() -> void:
	var s: GameSession = _won("behind")
	_luck(s.raid, 0, true)
	s.choose_way_back(0)
	while s.raid.in_it(1).is_empty() and s.raid.ticks < 6000:
		s.raid.tick()
	s.raid.ctl.ce = 100.0
	check(s.emergency_evacuate()["ok"], "in the middle of it they can still be called back")
	_on(s)
	check(s.raid.outcome == "clear" and is_equal_approx(float(WayBack.of(s.raid)["keep"]), float(WayBack.table()["called"])), "the floor stays won, and most of the loot stays there")
	s.finish_expedition()
	check(s.floors_cleared == 7 and str(s.report["wayback"]["text"]) == str(WayBack.table()["called_home"]), "and the next door is open")


func _by_themselves() -> void:
	var s: GameSession = _won("weather")
	var back: GameSession = _again(s)
	check(WayBack.open(back.raid) and var_to_str(WayBack.of(back.raid)) == var_to_str(WayBack.of(s.raid)), "a save finds them in front of it, with the same numbers")
	for i: int in 400:
		s.raid.tick()
		if not WayBack.open(s.raid):
			break
	check(int(WayBack.of(s.raid)["pick"]) >= 0, "told nothing, the one who leads decides")
	for u: CombatUnit in back.raid.in_it(0):
		u.hp = u.max_hp * 0.2
	same(WayBack.own_mind(back.raid), 2, "and with everybody half dead they drop the bags")


func _rare() -> void:
	var with: int = 0
	for n: int in 40:
		var s: GameSession = account(900 + n, 5)
		calm(s)
		s.maps = true
		s.floors_cleared = 6
		s.start_expedition(7, ids(s), s.heroes[0].hero_id)
		with += int(s.raid.tour.has("wayback"))
	check(with >= 3 and with <= 18, "%d of 40 trips have one, the others end where they are won" % with)
	var old: Dictionary = _in(7, 300).to_dict()
	(old["raid"]["tour"] as Dictionary).erase("wayback")
	check(not WayBack.on(GameSession.from_dict(old).raid), "a fight saved before there was one goes on without")


## Whole fights: they end, a save on the way home ends the same, and so does watching them again and fighting them again from the orders.
func _whole() -> void:
	var met: int = 0
	var bad: Array[String] = []
	for n: int in 9:
		var kind: String = ["weather", "behind", "carried"][n % 3]
		var s: GameSession = _in([4, 6, 7][n / 3], 660 + n, kind)
		Rewatch.begin(s)
		var from: Dictionary = bytes_to_var(var_to_bytes(s.to_dict()))
		var back: GameSession = null
		for i: int in FightRecord.LONGEST:
			s.raid.tick()
			if back != null:
				back.raid.tick()
			elif WayBack.open(s.raid):
				s.choose_way_back(n % 2)
				back = _again(s)
			if s.raid.outcome != "":
				break
		met += int(back != null)
		if s.raid.outcome == "":
			bad.append("%s %d has no end" % [kind, n])
		if back != null and Rewatch.mark(back.raid) != Rewatch.mark(s.raid):
			bad.append("%s %d ends otherwise after a save" % [kind, n])
		var again: GameSession = GameSession.from_dict(from)
		FightRecord.play(again, s.orders, 0, FightRecord.LONGEST)
		if Rewatch.mark(again.raid) != Rewatch.mark(s.raid):
			bad.append("%s %d ends otherwise from its orders" % [kind, n])
		s.finish_expedition()
		var seen: CombatSimulator = Rewatch.open(s)
		while seen != null and seen.outcome == "" and seen.ticks < FightRecord.LONGEST:
			seen.tick()
		if seen == null or not Rewatch.same(s, seen):
			bad.append("%s %d is another fight when watched again" % [kind, n])
	check(met >= 3 and bad.is_empty(), "nine whole fights, %d with a way back: every one ends, and the same after a save, from its orders and when watched again" % met, str(bad))
