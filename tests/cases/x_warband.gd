extends TestCase
## The enemies as a group: whom each kind goes for, where they stand, and when they run.


func title() -> String:
	return "The enemies as a group"


func run() -> void:
	_alone()
	_thin()
	_shot()
	_shaman()
	_half_dead()
	_chieftain()
	_saved()
	finished = true


## A fight with nobody in it but whom the test puts there. Everybody stands together, out of the way.
func field() -> CombatSimulator:
	var s: GameSession = account(81)
	calm(s)
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.hero.hero_class = "Novice"
		u.style = "melee"
		u.block = 0.0
		u.pos = Vector2(1.2, 1.5 + u.uid * 0.8)
	return sim


func _alone() -> void:
	var sim: CombatSimulator = field()
	var up: Array[CombatUnit] = sim.living(0)
	up[0].pos = Vector2(8, 3)
	up[1].pos = Vector2(8, 4)
	up[2].pos = Vector2(8, 8.8)
	var m: CombatUnit = sim._spawn("goblin", Vector2(9, 6.2))
	var o: CombatUnit = sim._spawn("goblin", Vector2(9.5, 7))
	o.target = up[2].uid
	sim._think_monster(m, CombatSimulator.DT)
	same([m.target, m.tag], [up[2].uid, WarBand.GANGS_UP], "goblins pick out whoever stands alone")
	up[3].pos = Vector2(8, 10.3)
	m.target = -1
	sim._think_monster(m, CombatSimulator.DT)
	same(m.target, up[1].uid, "and not once a friend has been sent over")


func _thin() -> void:
	var sim: CombatSimulator = field()
	var up: Array[CombatUnit] = sim.living(0)
	up[0].pos = Vector2(8, 3)
	up[1].pos = Vector2(7, 3)
	up[2].pos = Vector2(7, 4)
	up[3].pos = Vector2(8, 9)
	var m: CombatUnit = sim._spawn("raider", Vector2(9, 5.7))
	sim._think_monster(m, CombatSimulator.DT)
	same(m.target, up[3].uid, "a raider goes where the line is thin")


func _shot() -> void:
	var sim: CombatSimulator = field()
	var up: Array[CombatUnit] = sim.living(0)
	for u: CombatUnit in up.slice(2):
		u.dead = true
	up[0].pos = Vector2(5, 6)
	up[1].pos = Vector2(7, 6)
	var m: CombatUnit = sim._spawn("slinger", Vector2(11, 6))
	check(not WarBand.clear_shot(sim, m, up[0]) and WarBand.clear_shot(sim, m, up[1]), "a fighter in the way spoils a bowman's shot")
	check(WarBand.find_shot(sim, m, up[0], CombatSimulator.DT) and m.pos.y != 6.0, "so he steps aside")
	same(m.tag, WarBand.LOOKS, "and it can be read over him")
	m.pos = Vector2(11, 6)
	m.special_cd["looking"] = 0.0
	check(not WarBand.find_shot(sim, m, up[0], CombatSimulator.DT), "but not for ever")


func _shaman() -> void:
	var sim: CombatSimulator = field()
	sim.living(0)[0].pos = Vector2(4, 4)
	var body: CombatUnit = sim._spawn("raider", Vector2(8, 4))
	var m: CombatUnit = sim._spawn("shaman", Vector2(10.5, 6.5))
	for i: int in 60:
		m.cooldown = m.interval
		sim._think_monster(m, CombatSimulator.DT)
	check(WarBand._screened(sim, sim.living(0)[0].pos, m.pos, m, 1) and m.pos.x > body.pos.x, "a shaman puts a body in front before anybody is near")


func _band(sim: CombatSimulator, kinds: Array[String]) -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	for i: int in kinds.size():
		out.append(sim._spawn(kinds[i], Vector2(12, 2.0 + i * 2.0)))
		out[i].band = 9
	return out


func _half_dead() -> void:
	var ran: int = 0
	var asked: int = 0
	for i: int in 20:
		var sim: CombatSimulator = field()
		sim.minds = DeterministicStream.new(i)
		var b: Array[CombatUnit] = _band(sim, ["goblin", "goblin", "goblin", "slinger", "raider"])
		var by: CombatUnit = sim.living(0)[0]
		sim._kill_monster(b[0], by)
		sim._kill_monster(b[1], by)
		check(not b.any(func(m: CombatUnit) -> bool: return m.special_cd.has("wavered")), "with two of five dead they all stand") if i == 0 else null
		sim._kill_monster(b[2], by)
		asked += 1
		ran += int(b[3].special_cd.has("leaving"))
		check(not b[4].special_cd.has("leaving"), "raiders do not run") if i == 0 else null
		if b[3].special_cd.has("leaving") and ran == 1:
			sim._think_monster(b[3], CombatSimulator.DT)
			same(b[3].tag, CombatSimulator.ROUTED, "running can be read over them")
			for k: int in 200:
				sim._tick_timers(b[3], CombatSimulator.DT)
				if b[3].active():
					sim._think_monster(b[3], CombatSimulator.DT)
			check(b[3].gone and not b[3].dead, "and at the edge of the field they are out of it")
	check(ran > 3 and ran < asked - 3, "with half of them dead some run and some do not", "%d of %d" % [ran, asked])
	var watched: CombatSimulator = field()
	var w: Array[CombatUnit] = _band(watched, ["goblin", "goblin", "slinger", "shaman"])
	watched._kill_monster(w[0], watched.living(0)[0])
	watched._kill_monster(w[1], watched.living(0)[0])
	check(not w[2].special_cd.has("wavered"), "nobody while the shaman stands")


func _chieftain() -> void:
	var sim: CombatSimulator = field()
	var up: Array[CombatUnit] = sim.living(0)
	var chief: CombatUnit = sim._spawn("chieftain", Vector2(12, 6))
	var m: CombatUnit = sim._spawn("goblin", Vector2(12, 8.5))
	up[0].pos = Vector2(10.2, 6.9)
	up[1].pos = Vector2(10, 8.5)
	up[0].target = chief.uid
	sim._think_monster(m, CombatSimulator.DT)
	same(m.target, up[0].uid, "goblins go for whoever is on their chieftain")
	sim._kill_monster(chief, up[0])
	check(m.active() and m.special_cd.has("leaving"), "when he falls they run")
	for i: int in 240:
		sim.tick()
	check(not m.active() and sim.outcome == "clear", "and the fight is won")


func _saved() -> void:
	var s: GameSession = account(82, 6)
	calm(s)
	s.floors_cleared = 1
	s.start_expedition(2, ids(s), s.heroes[0].hero_id)
	for i: int in 500:
		s.raid.tick()
	var again: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 700:
		s.raid.tick()
		again.raid.tick()
	same(var_to_bytes(again.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "a fight saved in the middle goes on the same way")
