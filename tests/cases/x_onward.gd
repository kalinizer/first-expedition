extends "res://tests/cases/TestCase.gd"
## Feet that go on while hands are busy, and armour that covers what it covers.


func run() -> void:
	_dagger()
	_bow()
	_crossbow()
	_armour()
	finished = true
	Onward.on = true


func _fight(kind: String) -> Array:
	var s: GameSession = account(9401, 4)
	s.bonds.ties.clear()
	calm(s)
	var h: HeroData = s.heroes[0]
	h.weapon["kind"] = kind
	s.start_expedition(1, ids(s), h.hero_id)
	var sim: CombatSimulator = s.raid
	for i: int in 400:
		if not sim.in_it(1).is_empty():
			break
		sim.tick()
	var u: CombatUnit = sim.units.filter(func(x: CombatUnit) -> bool: return x.hero == h)[0]
	return [sim, u, sim.in_it(1)[0] if not sim.in_it(1).is_empty() else null]


func _dagger() -> void:
	var f: Array = _fight("dagger")
	var sim: CombatSimulator = f[0]
	var u: CombatUnit = f[1]
	var t: CombatUnit = f[2]
	check(t != null and CombatSimulator.hand_kind(u) == "dagger", "somebody with a dagger and somebody to use it on")
	if t == null:
		return
	sim.units.filter(func(x: CombatUnit) -> bool: return x != u and x != t).map(func(x: CombatUnit) -> void: x.pos = Vector2(2, 2))
	t.pos = sim.bp.size / 2.0
	t.facing = Vector2.LEFT
	u.pos = t.pos + Vector2(-0.1, 0.9)
	u.target = t.uid
	t.target = -1
	var before: float = t.facing.dot((u.pos - t.pos).normalized())
	for i: int in 12:
		Onward.during(sim, u, 1.0 / 30.0)
	check(t.facing.dot((u.pos - t.pos).normalized()) < before - 0.3, "goes round to the back of whoever looks elsewhere", str([before, t.facing.dot((u.pos - t.pos).normalized())]))
	var held: Vector2 = u.pos
	t.target = u.uid
	Onward.during(sim, u, 1.0 / 30.0)
	same(u.pos, held, "and not of whoever is looking at them")


func _bow() -> void:
	var f: Array = _fight("bow")
	var sim: CombatSimulator = f[0]
	var u: CombatUnit = f[1]
	var t: CombatUnit = f[2]
	check(t != null, "an archer and somebody to shoot at")
	if t == null:
		return
	sim.units.filter(func(x: CombatUnit) -> bool: return x != u and x != t).map(func(x: CombatUnit) -> void: x.pos = Vector2(2, 2))
	t.pos = sim.bp.size / 2.0
	t.style = "melee"
	u.pos = t.pos + Vector2(-1.8, 0)
	u.target = t.uid
	u.tempo = 1.0
	u.special_cd.erase("hurried")
	for i: int in 10:
		Onward.during(sim, u, 1.0 / 30.0)
	check(u.pos.distance_to(t.pos) > 2.0, "walks backwards while drawing", str(u.pos.distance_to(t.pos)))
	near(u.tempo, Onward.HURRIED, "and the shot is the worse for it, once", 0.001)
	check(u.facing.dot((t.pos - u.pos).normalized()) > 0.5, "with the eyes on them")


func _crossbow() -> void:
	var f: Array = _fight("crossbow")
	var sim: CombatSimulator = f[0]
	var u: CombatUnit = f[1]
	var t: CombatUnit = f[2]
	check(t != null, "a crossbow and something that comes")
	if t == null:
		return
	var wall: CombatUnit = sim.in_it(0).filter(func(x: CombatUnit) -> bool: return x != u)[0]
	sim.units.filter(func(x: CombatUnit) -> bool: return not x in [u, t, wall]).map(func(x: CombatUnit) -> void: x.pos = Vector2(2, 2))
	t.pos = sim.bp.size / 2.0
	wall.pos = t.pos + Vector2(-3.0, 0)
	wall.block = 0.4
	u.pos = t.pos + Vector2(-3.6, 1.8)
	u.target = t.uid
	u.cooldown = u.interval
	var foes: Array[CombatUnit] = [t]
	check(Onward.loads(sim, u, t, foes, 1.0 / 30.0), "goes behind the shield to load")
	for i: int in 90:
		Onward.loads(sim, u, t, foes, 1.0 / 30.0)
	check(u.pos.distance_to(t.pos) > wall.pos.distance_to(t.pos), "and is behind it then", str([u.pos - t.pos, wall.pos - t.pos]))
	t.style = "ranged"
	near(Onward.cover(sim, t, u), Onward.COVERED, "where less of an arrow arrives", 0.001)
	u.cooldown = 0.0
	near(Onward.cover(sim, t, u), 1.0, "but not when they look out to shoot", 0.001)
	wall.block = 0.0
	u.cooldown = 1.0
	near(Onward.cover(sim, t, u), 1.0, "nor behind somebody without one", 0.001)


func _armour() -> void:
	var rows: Dictionary = Tables.table("heroes")["armours"]
	var tab: Dictionary = Anatomy.table()
	for k: String in rows:
		var over: Dictionary = rows[k]["covers"]
		for aim: String in ["cut", "blow", "arrow"]:
			var all: float = 0.0
			for limb: String in ["head", "body", "arm", "leg"]:
				all += float(over[limb]) * float(tab["aims"][aim][limb]) / 100.0
			check(all > 0.85 and all < 1.15, "%s is worth what it says over a fight, against %s" % [k, aim], str(all))
	var f: Array = _fight("sword")
	var u: CombatUnit = f[1]
	u.hero.armour = {"kind": "mail", "quality": 1.0}
	check(Anatomy.covered(u, "body") > 0.0 and Anatomy.covered(u, "head") < 0.0, "the chest is covered better than the head")
	near(Anatomy.covered(u, "arm_l"), Anatomy.covered(u, "arm_r"), "both arms alike", 0.001)
	u.hero.armour = {}
	near(Anatomy.covered(u, "body"), 0.0, "without armour nothing is covered", 0.0001)
