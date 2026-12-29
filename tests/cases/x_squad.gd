extends TestCase
## The squad's own judgement, and orders to everybody.


func title() -> String:
	return "Squad mind and orders to everyone"


func run() -> void:
	_step_out()
	_plan()
	_nerve()
	_saved()
	_lessons()
	_orders()
	_table()
	_posts()
	finished = true


func _field() -> CombatSimulator:
	var s: GameSession = raid(7)
	var sim: CombatSimulator = s.raid
	for u: CombatUnit in sim.living(0):
		u.block = 0.0
		u.hero.hero_class = ""
		u.hero.personality_traits.erase("Reckless")
		u.style = "melee"
		u.path_i = -1
		u.panic = 0.0
	return sim


func _step_out() -> void:
	var sim: CombatSimulator = _field()
	var hurt: CombatUnit = sim.living(0)[0]
	var fresh: CombatUnit = sim.living(0)[1]
	for u: CombatUnit in sim.living(0):
		u.pos = Vector2(2, 7)
	hurt.pos = Vector2(6, 4)
	fresh.pos = Vector2(4, 4)
	var m: CombatUnit = sim._spawn("goblin", Vector2(7, 4))
	m.target = hurt.uid
	var on: Array[CombatUnit] = [m]
	check(not SquadMind.step_out(sim, hurt, on, CombatSimulator.DT), "a healthy fighter stands")
	hurt.hp = 6.0
	check(SquadMind.seconds_left(hurt, on) < SquadMind.SOON, "with little left they would not last long")
	var before: float = hurt.pos.x
	check(SquadMind.step_out(sim, hurt, on, CombatSimulator.DT) and hurt.pos.x < before, "so they step back")
	same(hurt.tag, SquadMind.STEPS_OUT, "and it is written over them")
	same(sim.living(0).filter(func(u: CombatUnit) -> bool: return u.target == m.uid and float(u.special_cd.get("covering", 0.0)) > 0.0).size(), 1, "one other takes the enemy")
	m.target = fresh.uid
	m.pos = Vector2(12, 4)
	var had: float = hurt.hp
	for i: int in 80:
		SquadMind.step_out(sim, hurt, on, CombatSimulator.DT)
	near(hurt.hp, had + hurt.max_hp * SquadMind.BIND_SHARE, "left alone they bind the wound, once", 0.01)
	hurt.hp = 6.0
	hurt.special_cd.clear()
	hurt.hero.personality_traits.append("Reckless")
	m.target = hurt.uid
	m.pos = hurt.pos + Vector2(1, 0)
	check(not SquadMind.step_out(sim, hurt, on, CombatSimulator.DT), "the Reckless never do")
	hurt.hero.personality_traits.erase("Reckless")
	for u: CombatUnit in sim.living(0):
		u.hp = 6.0
	check(not SquadMind.step_out(sim, hurt, on, CombatSimulator.DT), "with nobody better off there is no sense in it")


func _plan() -> void:
	var sim: CombatSimulator = _field()
	for i: int in 3:
		sim._spawn("goblin", Vector2(9, 3 + i))
	sim.ticks = SquadMind.THINK
	sim.living(0)[1].hp = sim.living(0)[1].max_hp * 0.2
	sim.time = 10.0
	SquadMind.think(sim)
	same(SquadMind.plan_of(sim), SquadMind.COVER, "somebody in trouble: they cover")
	sim.living(0)[1].hp = sim.living(0)[1].max_hp
	sim.time = 11.0
	SquadMind.think(sim)
	same(SquadMind.plan_of(sim), SquadMind.COVER, "a plan is kept for a while")
	sim.time = 20.0
	SquadMind.think(sim)
	check(SquadMind.plan_of(sim) != SquadMind.COVER, "and dropped when it no longer fits")
	for u: CombatUnit in sim.living(0):
		u.leader = false
	sim.living(0)[1].hp = 5.0
	sim.time = 30.0
	SquadMind.think(sim)
	same(SquadMind.plan_of(sim), SquadMind.PRESS, "without a leader there is no plan")


func _nerve() -> void:
	var sim: CombatSimulator = _field()
	var foe: CombatUnit = sim.living(0)[0]
	foe.pos = Vector2(5, 4)
	var m: CombatUnit = sim._spawn("goblin", Vector2(6, 4))
	var on: Array[CombatUnit] = [foe]
	m.hp = m.max_hp * 0.2
	check(not WarBand.cowers(sim, m, on, CombatSimulator.DT), "a hurt goblin alone has nobody to hide behind")
	m.special_cd.clear()
	sim._spawn("goblin", Vector2(8, 4))
	check(WarBand.cowers(sim, m, on, CombatSimulator.DT) and m.pos.x > 6.0, "with a friend there he lets him go first")
	m.special_cd["cower"] = 0.0
	check(not WarBand.cowers(sim, m, on, CombatSimulator.DT), "once")


func _saved() -> void:
	var s: GameSession = raid(11, 2)
	for i: int in 500:
		s.raid.tick()
	var twin: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 400:
		s.raid.tick()
		twin.raid.tick()
	check(bytes(s) == bytes(twin), "a fight saved in the middle goes on exactly the same")


func _lessons() -> void:
	var m: MemorialArchive = MemorialArchive.new()
	m.fallen.assign([{"killer": "Goblin"}, {"killer": "Goblin"}, {"killer": ""}, {}])
	same(m.lessons(), {"Goblin": 2}, "what killed ours is counted, old rows without it are not")


func _orders() -> void:
	var s: GameSession = account(5)
	calm(s)
	s.heroes[0].station = "smithy"
	s.heroes[1].add_injury("deep_gash", Wounds.LIGHT)
	var r: Dictionary = s.order_everyone("train")
	check(r["ok"] and int(r["went"]) == 4, "everyone who can drills, the hurt do not")
	same(s.heroes[0].activity, "Train", "at once")
	same(s.heroes[0].station, "smithy", "and nobody loses their post")
	same(GameSession.from_dict(s.to_dict()).everyone, "train", "the order is saved")
	s.wait_until_dawn()
	same(s.everyone, "", "at dawn it is forgotten")
	s.order_everyone("rest")
	s.order_everyone("work")
	same(s.everyone, "", "or when they are told to go back to work")
	check(not s.order_everyone("sing")["ok"], "anything else is refused")


func _table() -> void:
	var s: GameSession = account(5)
	for h: HeroData in s.heroes:
		h.hunger = 70.0
	s.heroes[0].hunger = 5.0
	s.citadel.rations = 1.5
	var r: Dictionary = s.order_everyone("eat")
	check(int(r["went"]) == 3 and int(r["of"]) == 4, "a meal goes as far as the larder", str(r))
	near(s.citadel.rations, 0.0, "half a ration each")
	check(not s.order_everyone("eat")["ok"], "and then there is nothing")


func _posts() -> void:
	var s: GameSession = account(5)
	calm(s)
	var plan: Array[Dictionary] = s.post_plan()
	check(not plan.is_empty() and plan[0]["station"] == "mess", "the kitchen comes first")
	check(s.heroes.all(func(h: HeroData) -> bool: return h.station == "barracks"), "a proposal moves nobody")
	s.fill_posts()
	check(plan.all(func(row: Dictionary) -> bool: return s.hero(row["id"]).station == row["station"]), "doing it does what was said")
