extends TestCase
## Item 10: the lord of Floor 10 strikes in an uneven chain, leaps, breaks the ground after it and is open when it is over.


func title() -> String:
	return "how the lord of Floor 10 fights"


func run() -> void:
	_chain()
	_lets_go()
	_ground()
	_leap()
	_saved()
	_others()
	finished = true


func field(floor_num: int = 1) -> CombatSimulator:
	var s: GameSession = account(91)
	calm(s)
	s.floors_cleared = floor_num - 1
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		if floor_num == 1 or not m.boss:
			m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.hero.hero_class = "Novice"
		u.style = "melee"
		u.block = 0.0
		u.pos = Vector2(1.2, 1.5 + u.uid * 0.8)
	return sim


func _he(asked: Dictionary) -> CombatSimulator:
	var sim: CombatSimulator = field(10)
	var b: CombatUnit = sim.the_boss()
	sim.boss_way = {}
	sim.time = 10.0
	b.cooldown = 0.0
	b.guard = 0.0
	b.special_cd = {"call": 99.0, "roar": 99.0, "rain": 99.0, "slam": 99.0, "charge": 99.0, "leap": 99.0}
	b.special_cd.merge(asked, true)
	return sim


func _at(sim: CombatSimulator, far: float) -> void:
	for i: int in sim.living(0).size():
		sim.living(0)[i].pos = sim.the_boss().pos + Vector2(-far, (i - 2) * 0.5)
		sim.living(0)[i].hp = 100000.0
		sim.living(0)[i].max_hp = 100000.0


func _chain() -> void:
	var sim: CombatSimulator = _he({"slam": 0.0})
	var b: CombatUnit = sim.the_boss()
	_at(sim, 2.0)
	check(sim._boss_special(b, sim.living(0)) and sim.telegraphs.size() == 1, "he lifts the hammer")
	var waits: Array[float] = []
	var drawn: Dictionary = {}
	while sim.telegraphs.size() == 1 and sim.telegraphs[0].has("chain") and waits.size() < 9:
		waits.append(float(sim.telegraphs[0]["total"]))
		drawn[sim.telegraphs[0]["swing"]] = true
		check(Stances.knows(str(sim.telegraphs[0]["swing"])) or sim.telegraphs[0]["swing"] == "chop", "the blow is one that is drawn")
		_at(sim, 2.0)
		sim._tick_telegraphs(float(sim.telegraphs[0]["left"]) + 0.01)
	check(waits.size() == 3 and drawn.size() == 3, "three blows, each another one")
	check(waits.size() == 3 and waits[1] < waits[0] and waits[0] < waits[2], "middle, short, long")
	check(waits.all(func(w: float) -> bool: return w >= 0.8), "none of them faster than an order can be given")
	check(float(b.special_cd["open"]) > 1.0 and b.cooldown > 1.0, "and then he is open")
	check(Mishaps.open_factor(b, "melee") > 1.0, "which is worth something")


func _lets_go() -> void:
	var sim: CombatSimulator = _he({"slam": 0.0})
	_at(sim, 2.0)
	sim._boss_special(sim.the_boss(), sim.living(0))
	_at(sim, 7.0)
	sim._tick_telegraphs(1.4)
	check(sim.telegraphs.is_empty(), "nobody is there any more: he does not go on striking the floor")
	check(float(sim.the_boss().special_cd["open"]) > 1.0, "and has made himself open for nothing")
	var two: CombatSimulator = _he({"slam": 0.0})
	_at(two, 2.0)
	two._boss_special(two.the_boss(), two.living(0))
	two.the_boss().stagger = 1.0
	two._tick_telegraphs(0.1)
	check(two.telegraphs.is_empty(), "whoever staggers him has ended the chain")


func _ground() -> void:
	var sim: CombatSimulator = _he({"slam": 0.0})
	var b: CombatUnit = sim.the_boss()
	_at(sim, 2.0)
	sim._boss_special(b, sim.living(0))
	for i: int in 3:
		_at(sim, 2.0)
		sim._tick_telegraphs(float(sim.telegraphs[0]["left"]) + 0.01)
	check(sim.telegraphs.size() == 1 and sim.telegraphs[0].has("ground"), "after the last one the ground gives way")
	if sim.telegraphs.is_empty():
		return
	check(float(sim.telegraphs[0]["left"]) > 0.7, "later than the blow")
	var stood: Vector2 = b.pos
	b.stagger = 1.0
	sim._tick_telegraphs(0.3)
	check(sim.telegraphs.size() == 1, "and it comes even if he is knocked about")
	var t: Dictionary = sim.telegraphs[0]
	var h: CombatUnit = sim.living(0)[0]
	h.pos = (t["at"] as Vector2) + (t["dir"] as Vector2) * 2.0
	h.dodge_left = 0.0
	var had: float = h.hp
	sim._tick_telegraphs(0.7)
	check(h.hp < had, "whoever stands on it is hurt")
	check(b.pos.distance_to(stood) < 0.01, "and he stays where he was")


func _leap() -> void:
	var sim: CombatSimulator = _he({"leap": 0.0})
	var b: CombatUnit = sim.the_boss()
	_at(sim, 7.0)
	check(sim._boss_special(b, sim.living(0)) and sim.telegraphs.size() == 1 and sim.telegraphs[0].has("leap"), "far away is not far enough")
	if sim.telegraphs.is_empty():
		return
	var there: Vector2 = sim.telegraphs[0]["at"]
	sim._tick_telegraphs(1.0)
	check(b.pos.distance_to(there) > 4.0, "he is still on his way")
	sim._tick_telegraphs(0.8)
	check(b.pos.distance_to(there) < 1.5 and b.last_pos == b.pos, "and comes down where somebody was")
	check(float(b.special_cd["open"]) > 1.0, "open as well")
	var near: CombatSimulator = _he({"leap": 0.0})
	_at(near, 2.0)
	check(not near._boss_special(near.the_boss(), near.living(0)), "nobody is leapt at from two steps away")


func _saved() -> void:
	var sim: CombatSimulator = _he({"slam": 0.0})
	_at(sim, 2.0)
	sim._boss_special(sim.the_boss(), sim.living(0))
	var kept: Dictionary = bytes_to_var(var_to_bytes(sim.telegraphs[0]))
	check(kept == sim.telegraphs[0], "a chain can be put away half way through")


func _others() -> void:
	var sim: CombatSimulator = field(5)
	var b: CombatUnit = sim.the_boss()
	sim.boss_way = {}
	_at(sim, 2.0)
	check(not BossMoves.chain(sim, b, sim.living(0)[0], sim.living(0)) and not BossMoves.leap(sim, b, sim.living(0)), "the boss of Floor 5 fights as he did")
