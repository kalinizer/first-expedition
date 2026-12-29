extends TestCase
## Every kind of monster has a way of fighting, and the squad looks after its own.


func title() -> String:
	return "Ways of fighting"


func run() -> void:
	_goblins()
	_shaman_keeps_them()
	_bowman()
	_raider()
	_shaman_hides()
	_fall_back()
	_together()
	_saved()
	finished = true


## A fight on Floor 1 with nobody in it but whom the test puts there.
func field(seed_value: int = 61) -> CombatSimulator:
	var s: GameSession = account(seed_value)
	calm(s)
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.pos = Vector2(1.5, 1.5 + u.uid)
	return sim


func _goblins() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = sim.living(0)[0]
	var a: CombatUnit = sim._spawn("goblin", Vector2(5, 4))
	var b: CombatUnit = sim._spawn("goblin", Vector2(6, 4))
	var c: CombatUnit = sim._spawn("goblin", Vector2(6, 5))
	sim._kill_monster(a, u)
	check(not b.special_cd.has("rout"), "two goblins together stand")
	sim._kill_monster(c, u)
	check(b.special_cd.has("rout"), "the last of them loses heart")
	var gap: float = b.pos.distance_to(sim._nearest(b.pos, sim.living(0)).pos)
	for i: int in 20:
		sim._think_monster(b, CombatSimulator.DT)
	check(b.pos.distance_to(sim._nearest(b.pos, sim.living(0)).pos) > gap, "and runs from the squad")
	same(b.tag, CombatSimulator.ROUTED, "which can be read over it")
	b.special_cd["rout"] = 0.0
	sim._lose_heart(a)
	near(b.special_cd["rout"], 0.0, "it only happens once")


func _shaman_keeps_them() -> void:
	var sim: CombatSimulator = field()
	var a: CombatUnit = sim._spawn("goblin", Vector2(5, 4))
	var b: CombatUnit = sim._spawn("goblin", Vector2(6, 4))
	sim._spawn("shaman", Vector2(8, 4))
	sim._kill_monster(a, sim.living(0)[0])
	check(not b.special_cd.has("rout"), "nobody runs while the shaman watches")


func _bowman() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = sim.living(0)[0]
	u.pos = Vector2(5, 4)
	var m: CombatUnit = sim._spawn("slinger", Vector2(6.5, 4))
	m.cooldown = m.interval
	sim._think_monster(m, CombatSimulator.DT)
	check(m.pos.x > 6.5, "a bowman gives ground between shots")
	m.pos = Vector2(6.5, 4)
	m.cooldown = 0.0
	sim._think_monster(m, CombatSimulator.DT)
	check(m.windup >= 0.0, "and shoots when he can")


func _raider() -> void:
	var sim: CombatSimulator = field()
	var near_one: CombatUnit = sim.living(0)[0]
	var hurt: CombatUnit = sim.living(0)[1]
	for u: CombatUnit in [near_one, hurt]:
		u.block = 0.0
	near_one.pos = Vector2(5, 4)
	hurt.pos = Vector2(4, 5)
	var m: CombatUnit = sim._spawn("raider", Vector2(7, 4))
	sim._think_monster(m, CombatSimulator.DT)
	same(m.target, near_one.uid, "a raider takes the nearest while everybody is whole")
	hurt.hp = hurt.max_hp * 0.2
	m.target = -1
	sim._think_monster(m, CombatSimulator.DT)
	same([m.target, m.tag], [hurt.uid, CombatSimulator.HUNTS], "and goes for whoever is hurt")


func _shaman_hides() -> void:
	var sim: CombatSimulator = field()
	sim.living(0)[0].pos = Vector2(4, 4)
	var body: CombatUnit = sim._spawn("raider", Vector2(6, 4))
	var m: CombatUnit = sim._spawn("shaman", Vector2(6, 5.5))
	for i: int in 60:
		m.cooldown = m.interval
		sim._think_monster(m, CombatSimulator.DT)
	check(m.pos.x > body.pos.x, "a shaman ends up behind somebody")


func _fall_back() -> void:
	var sim: CombatSimulator = field()
	var hurt: CombatUnit = sim.living(0)[0]
	var shield: CombatUnit = sim.living(0)[1]
	for u: CombatUnit in sim.living(0):
		u.block = 0.0
		u.hero.hero_class = ""
		u.hero.weapon["kind"] = "axe"        # nobody with a bag to go to either
	hurt.pos = Vector2(6, 4)
	shield.pos = Vector2(3, 4)
	var m: CombatUnit = sim._spawn("goblin", Vector2(7, 4))
	m.target = hurt.uid
	hurt.hp = hurt.max_hp * 0.25
	check(not sim._fall_back(hurt, [m] as Array[CombatUnit], CombatSimulator.DT), "with nobody to stand behind they stay in it")
	shield.block = 0.3
	check(sim._fall_back(hurt, [m] as Array[CombatUnit], CombatSimulator.DT) and hurt.pos.x < 6.0, "badly hurt, they go to a shield")
	same(hurt.tag, Psyche.FALLS_BACK, "and it can be read over them")
	hurt.special_cd["fall_back"] = 0.0
	check(not sim._fall_back(hurt, [m] as Array[CombatUnit], CombatSimulator.DT), "but not again and again")
	hurt.special_cd.clear()
	hurt.hero.personality_traits.append("Reckless")
	check(not sim._fall_back(hurt, [m] as Array[CombatUnit], CombatSimulator.DT), "the Reckless never do")


func _together() -> void:
	var sim: CombatSimulator = field()
	var lead: CombatUnit = sim.living(0).filter(func(u: CombatUnit) -> bool: return u.leader)[0]
	var u: CombatUnit = sim.living(0).filter(func(o: CombatUnit) -> bool: return not o.leader)[0]
	u.style = "melee"
	u.pos = Vector2(5, 4)
	lead.pos = Vector2(5, 5)
	var a: CombatUnit = sim._spawn("goblin", Vector2(7, 3.6))
	var b: CombatUnit = sim._spawn("goblin", Vector2(7.4, 4.6))
	var foes: Array[CombatUnit] = [a, b]
	u.target = -1
	lead.target = -1
	same(sim._choose_for_hero(u, foes).uid, a.uid, "alone they take the nearest")
	lead.target = b.uid
	same(sim._choose_for_hero(u, foes).uid, b.uid, "with a leader they take the leader's")
	var more: Array[CombatUnit] = sim.living(0).filter(func(o: CombatUnit) -> bool: return o != lead and o != u)
	more[0].target = b.uid
	more[1].target = b.uid
	same(sim._choose_for_hero(u, foes).uid, a.uid, "but a fourth would only be in the way")
	more[0].target = -1
	more[1].target = -1
	lead.panic = 3.0
	same(sim._choose_for_hero(u, foes).uid, a.uid, "unless the leader has lost their head")


func _saved() -> void:
	var s: GameSession = account(62, 6)
	calm(s)
	s.floors_cleared = 1
	s.start_expedition(2, ids(s), s.heroes[0].hero_id)
	for i: int in 700:
		s.raid.tick()
	var again: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 400:
		s.raid.tick()
		again.raid.tick()
	same(var_to_bytes(again.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "a fight saved in the middle goes on the same way")
