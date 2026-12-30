extends TestCase
## Officers propose what they may not do alone. The offices themselves are in x_officers.


func title() -> String:
	return "What officers propose"


func run() -> void:
	_stores()
	_yard()
	_second()
	_never()
	_leaves()
	await _panel()
	finished = true


static func base(seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 8)
	calm(s)
	s.decision = {}
	s.floors_cleared = 3
	s.clock.hours += 24 * 6
	s.citadel.gold = 20000
	s.citadel.rations = 100.0
	for h: HeroData in s.heroes:
		h.loyalty = 60.0
		h.star_rank = maxi(2, h.star_rank)
		h.stress = 10.0
		h.fatigue = 0.0
		h.persistent_injuries.clear()
	return s


func _stores() -> void:
	var s: GameSession = base(8302)
	check(s.appoint("stores", s.heroes[0].hero_id)["ok"], "somebody keeps the stores")
	Proposals.dawn(s)
	var p: Array = s.proposals.filter(func(x: Dictionary) -> bool: return x["kind"] == "build")
	same(p.size(), 1, "one thing to build is proposed")
	if p.is_empty():
		return
	var gold: int = s.citadel.gold
	var level: int = s.citadel.level(p[0]["station"])
	check(s.answer_proposal(p[0]["id"], true)["ok"] and s.citadel.level(p[0]["station"]) == level + 1 and s.citadel.gold < gold, "yes builds it")
	check(not s.answer_proposal(p[0]["id"], true)["ok"], "once")


func _yard() -> void:
	var s: GameSession = base(8303)
	s.appoint("yard", s.heroes[0].hero_id)
	Proposals.dawn(s)
	var ready: bool = s.heroes.slice(1).any(func(h: HeroData) -> bool: return PromotionEngine.problem(h, s.citadel.stones) == "")
	same(s.proposals.any(func(p: Dictionary) -> bool: return p["kind"] == "promote"), ready, "the trainer names somebody who is ready, and nobody else")


func _second() -> void:
	var s: GameSession = base(8304)
	near(Proposals.calms(s), 1.0, "nobody speaks for you")
	s.appoint("second", s.heroes[0].hero_id)
	s.heroes[3].loyalty = 20.0
	Proposals.dawn(s)
	check(s.heroes[3].loyalty > 20.0, "somebody listens to whoever trusts you least")
	near(Proposals.calms(s), 0.6, "fewer refuse")
	s.heroes[0].add_injury(str(Tables.table("injuries").keys()[1]), 1, "test")
	near(Proposals.calms(s), 1.0, "not while they lie on a cot")
	s.heroes[0].persistent_injuries.clear()
	for h: HeroData in s.heroes:
		h.stress = 70.0
	Proposals.dawn(s)
	check(s.proposals.any(func(p: Dictionary) -> bool: return p["kind"] == "rest"), "a tired base is brought to you")
	for p: Dictionary in s.proposals.duplicate():
		check(s.answer_proposal(p["id"], false)["ok"], "no is an answer")
	check(s.everyone == "" and s.proposals.is_empty(), "no means no")


## Two weeks of all three with nobody at the desk.
func _never() -> void:
	var s: GameSession = base(8305)
	for i: int in 3:
		s.appoint((Officers.table()["offices"] as Dictionary).keys()[i], s.heroes[i].hero_id)
	var was: Array = [s.heroes.size(), s.citadel.gems, s.citadel.stones, s.citadel.levels.duplicate()]
	for d: int in 14:
		s.decision = {}
		Proposals.dawn(s)
	same([s.heroes.size(), s.citadel.gems, s.citadel.stones, s.citadel.levels], was, "alone they never build, summon, promote or sacrifice")
	check(s.memorial.fallen.is_empty() and s.raid == null and s.trial.is_empty(), "or send anybody anywhere")
	for p: Dictionary in s.proposals:
		check(p["kind"] in ["build", "promote", "rest"], "and never ask to")


func _leaves() -> void:
	var s: GameSession = base(8306)
	s.appoint("stores", s.heroes[0].hero_id)
	Proposals.dawn(s)
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(not s.proposals.is_empty() and back.proposals == s.proposals, "a save keeps them")
	s.dismiss(s.heroes[0].hero_id)
	check(s.proposals.is_empty(), "whoever is gone proposes nothing")


## A long morning on a small phone: the panel scrolls, it does not leave the screen.
func _panel() -> void:
	var g: Node = suite.root.get_node("GameState")
	var s: GameSession = base(8309)
	for i: int in 4:
		s.proposals.append({"id": "p%d" % i, "kind": "build", "text": "Somebody would raise the Training Yard to level 2. 1500 Gold.", "station": "yard", "hero": ""})
	var old: bool = g.autosave
	g.autosave = false
	g.session = s
	for at: Vector2i in [Vector2i(740, 360), Vector2i(844, 390), Vector2i(1280, 720)]:
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var hud: MasterCommandHUD = MasterCommandHUD.new()
		port.add_child(hud)
		hud._toggle_orders()
		for i: int in 8:
			await suite.process_frame
		var r: Rect2 = hud._orders_panel.get_global_rect()
		check(r.position.y >= 0.0 and r.end.y <= at.y - MasterCommandHUD.TRAY and r.size.y > 150.0, "the orders fit between the top and the tray at %s" % at, str(r))
		port.queue_free()
		await suite.process_frame
	g.session = null
	g.autosave = old
