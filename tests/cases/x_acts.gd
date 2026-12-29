extends TestCase
## Breath, heavy blows that can be answered, one act for each kind of fighter, and ground that matters.


func title() -> String:
	return "Breath, heavy blows and acts"


func run() -> void:
	_breath()
	_old_fight()
	_shield_meets_it()
	_moved_away()
	_broken_off()
	_acts()
	_flare()
	_flank()
	_narrow()
	_saved()
	finished = true


func field(floor_num: int = 1) -> CombatSimulator:
	var s: GameSession = account(71)
	calm(s)
	s.floors_cleared = 2
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.hero.hero_class = "Novice"
		u.pos = Vector2(1.2, 1.5 + u.uid)
	return sim


## Somebody with this weapon in their hands.
func armed(sim: CombatSimulator, i: int, kind: String, at: Vector2) -> CombatUnit:
	var u: CombatUnit = sim.living(0)[i]
	u.hero.weapon["kind"] = kind
	sim._refresh(u)
	u.pos = at
	u.facing = Vector2.RIGHT
	return u


func _breath() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = armed(sim, 0, "axe", Vector2(5, 4))
	u.hero.fatigue = 0.0
	var before: float = u.wind
	sim._swing(u)
	check(u.wind < before, "a blow costs breath")
	var full: float = u.cooldown
	u.wind = 1.0
	sim._swing(u)
	check(u.winded, "with none left they are out of breath")
	sim._swing(u)
	near(u.cooldown / full, CombatSimulator.WINDED_SLOW, "and the next blow is slower")
	for i: int in 30:
		sim._tick_timers(u, 0.05)
	var fighting: float = u.wind
	u.special_cd["strained"] = 0.0
	for i: int in 30:
		sim._tick_timers(u, 0.05)
	check(u.wind - fighting > fighting * 2.0, "it comes back faster to somebody who is let alone")
	for i: int in 100:
		sim._tick_timers(u, 0.05)
	check(not u.winded, "and then they are themselves again")
	u.hero.fatigue = 100.0
	near(CombatSimulator.wind_top(u), 70.0, "tired people have less to begin with")


func _old_fight() -> void:
	var u: CombatUnit = field().living(0)[0]
	var d: Dictionary = u.to_dict()
	d.erase("wind")
	d.erase("winded")
	var again: CombatUnit = CombatUnit.from_dict(d, {u.hero.hero_id: u.hero})
	check(again.wind == 100.0 and not again.winded, "somebody from an older fight has all their breath")


## A raider with his axe already in the air over somebody.
func raised(sim: CombatSimulator, u: CombatUnit) -> CombatUnit:
	var m: CombatUnit = sim._spawn("raider", u.pos + Vector2(1.4, 0))
	m.facing = Vector2.LEFT
	sim._heavy(m, u, [u] as Array[CombatUnit])
	u.dodge_left = 0.0
	return m


func _shield_meets_it() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = armed(sim, 0, "sword", Vector2(5, 4))
	var by: CombatUnit = armed(sim, 1, "axe", Vector2(4.6, 4.2))
	var m: CombatUnit = raised(sim, u)
	check(sim._gathering(m), "a raider gathers himself where it can be seen")
	sim._tick_telegraphs(5.0)
	near(u.ratio(), 1.0, "a shield stops it")
	near(by.ratio(), 1.0, "for whoever stands beside it too")
	near(m.stagger, CombatSimulator.PARRIED, "and he reels")
	u.winded = true
	m.stagger = 0.0
	m.special_cd["heavy"] = 0.0
	sim._heavy(m, u, [u] as Array[CombatUnit])
	sim._tick_telegraphs(5.0)
	check(u.ratio() < 1.0, "not when the one behind the shield has no breath left")


func _moved_away() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = armed(sim, 0, "axe", Vector2(5, 4))
	var m: CombatUnit = raised(sim, u)
	u.pos = Vector2(5, 8)
	sim._tick_telegraphs(5.0)
	check(u.ratio() == 1.0 and m.stagger >= CombatSimulator.MISSED, "whoever has moved is not there, and he is open")


func _broken_off() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = armed(sim, 0, "axe", Vector2(5, 4))
	var m: CombatUnit = raised(sim, u)
	m.hp = 9999.0
	check(sim._act(u, m, [m] as Array[CombatUnit]), "somebody with an axe answers it")
	sim._tick_telegraphs(0.05)
	check(not sim._gathering(m) and u.ratio() == 1.0, "and it never lands")


func _acts() -> void:
	var sim: CombatSimulator = field()
	for kind: String in Tables.table("heroes")["weapons"]:
		check(not (Tables.table("heroes")["acts"].get(kind, {}) as Dictionary).is_empty(), "a %s has an act of its own" % kind)
	var u: CombatUnit = armed(sim, 0, "sword", Vector2(5, 4))
	var friend: CombatUnit = armed(sim, 1, "bow", Vector2(5, 6))
	friend.hp = friend.max_hp * 0.4
	var m: CombatUnit = sim._spawn("goblin", Vector2(6, 6))
	m.target = friend.uid
	check(sim._act(u, m, [m] as Array[CombatUnit]), "a shield calls them over when a friend is in trouble")
	sim._think_monster(m, CombatSimulator.DT)
	same(m.target, u.uid, "and they come")
	check(not sim._act(u, m, [m] as Array[CombatUnit]), "but not twice in a row")
	var spear: CombatUnit = armed(sim, 2, "spear", Vector2(9, 4))
	var a: CombatUnit = sim._spawn("goblin", Vector2(10.4, 4))
	var b: CombatUnit = sim._spawn("goblin", Vector2(10.4, 4.8))
	a.hp = 999.0
	b.hp = 999.0
	check(sim._act(spear, a, [a, b] as Array[CombatUnit]) and a.pos.x > 11.5 and b.stagger > 0.0, "a spear throws them back")
	var knife: CombatUnit = armed(sim, 3, "dagger", Vector2(14, 9))
	var c: CombatUnit = sim._spawn("raider", Vector2(15.5, 9))
	c.facing = Vector2.LEFT
	c.target = u.uid
	check(sim._act(knife, c, [c] as Array[CombatUnit]) and knife.pos.x > c.pos.x, "a dagger gets behind somebody busy")
	friend.hp = friend.max_hp
	friend.pos = Vector2(5, 9)
	c.pos = Vector2(9, 9)
	c.target = friend.uid
	check(sim._act(friend, c, [c] as Array[CombatUnit]), "a bow pins whoever is coming")
	var at: Vector2 = c.pos
	sim._walk(c, Vector2(5, 9), 0.5, 1.0)
	same(c.pos, at, "and they do not get any nearer")
	u.hero.equipped_weapon_durability = 0.0
	check(CombatSimulator.act_of(u.hero).is_empty(), "with a broken weapon there is no act")


func _flare() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = armed(sim, 0, "axe", Vector2(5, 4))
	var m: CombatUnit = sim._spawn("goblin", Vector2(6.3, 4))
	m.hp = 5.0
	check(not sim._act(u, m, [m] as Array[CombatUnit]), "they do not spend it on something nearly dead")
	u.special_cd["act"] = 12.0
	u.wind = 5.0
	u.winded = true
	sim.rally_flare(u.pos)
	check(u.wind >= 30.0, "a flare gives breath back")
	u.wind = 60.0
	u.winded = false
	check(sim.act_ready(u) and sim._act(u, m, [m] as Array[CombatUnit]), "and makes them act at once")


func _flank() -> void:
	var sums: Array[float] = []
	for side: int in 2:
		var sim: CombatSimulator = field()
		var u: CombatUnit = armed(sim, 0, "axe", Vector2(5, 4))
		u.crit = 0.0
		var m: CombatUnit = sim._spawn("goblin", Vector2(6.3, 4))
		m.hp = 99999.0
		m.armor = 0.0
		m.facing = Vector2.LEFT if side == 0 else Vector2.RIGHT
		sim.rng = DeterministicStream.new(5)
		for i: int in 40:
			sim._strike(u, m, 1.0)
		sums.append(99999.0 - m.hp)
	near(sums[1] / sums[0], CombatSimulator.FLANK, "a blow from behind is worth more", 0.06)


func _narrow() -> void:
	var sim: CombatSimulator = field(2)
	var x: float = float(sim.bp.walls[0]["x"])
	check(sim._narrow(Vector2(x, 6)) and not sim._narrow(Vector2(x + 3.0, 6)), "in the opening of the palisade nobody gets round you")
	var m: Vector3 = sim.bp.mud[0]
	check(sim._in_mud(Vector2(m.x, m.y)) and not sim._in_mud(Vector2(m.x + m.z + 1.0, m.y)), "mud is where it is drawn")


func _saved() -> void:
	var s: GameSession = account(72, 6)
	calm(s)
	s.floors_cleared = 1
	s.start_expedition(2, ids(s), s.heroes[0].hero_id)
	for i: int in 520:
		s.raid.tick()
	s.raid.rally_flare(s.raid.living(0)[0].pos)
	var again: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 400:
		s.raid.tick()
		again.raid.tick()
	same(var_to_bytes(again.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "a fight saved with people out of breath goes on the same way")
