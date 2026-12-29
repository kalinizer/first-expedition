extends TestCase
## Blockers, quivers, shields against arrows, footing, chains, orders at a boss's parts, formation changes.


func title() -> String:
	return "Combat depth"


func run() -> void:
	_intercept()
	_leap()
	_quiver()
	_arrow_shields()
	_footing()
	_pierce()
	_reap()
	_backstab()
	_parts()
	_formation()
	_telegraphs()
	_kept()
	finished = true


## A fight with nobody in it but whom the test puts there.
func field(seed_value: int = 81) -> CombatSimulator:
	var s: GameSession = account(seed_value)
	calm(s)
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.hero.hero_class = "Novice"
		u.hero.fused_skills.clear()
		arm(sim, u, "axe")
		u.pos = Vector2(1.2, 1.5 + u.uid * 0.8)
	return sim


func arm(sim: CombatSimulator, u: CombatUnit, kind: String) -> void:
	u.hero.weapon["kind"] = kind
	u.hero.weapon["durability"] = 100.0
	sim._refresh(u)


func heard(sim: CombatSimulator, what: String) -> int:
	return sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == what).size()


func _intercept() -> void:
	for kind: String in ["cutpurse", "warg", "raider"]:
		for hand: String in ["sword", "spear", "bulwark"]:
			var sim: CombatSimulator = field()
			var up: Array[CombatUnit] = sim.living(0)
			arm(sim, up[0], hand)
			arm(sim, up[1], "bow")
			up[0].pos = Vector2(8, 6)
			up[0].facing = Vector2.RIGHT
			up[1].pos = Vector2(6.2, 6)
			up[1].hp = up[1].max_hp * 0.1
			var m: CombatUnit = sim._spawn(kind, Vector2(9.75, 6))
			m.special_cd["rush"] = 9.0
			m.cooldown = 9.0
			sim._think_monster(m, CombatSimulator.DT)
			var near_by: bool = m.target == up[0].uid and m.held_by == up[0].uid
			m.pos = Vector2(8, 6) + Vector2.RIGHT.rotated(deg_to_rad(109)) * 1.7
			sim._think_monster(m, CombatSimulator.DT)
			var edge: bool = m.held_by == up[0].uid
			m.pos = Vector2(8, 6) + Vector2.RIGHT.rotated(deg_to_rad(111)) * 1.7
			sim._think_monster(m, CombatSimulator.DT)
			var past: bool = m.held_by == -1
			m.pos = Vector2(9.75, 6)
			up[0].footing = 0.0
			sim._think_monster(m, CombatSimulator.DT)
			check(near_by and edge and past and m.held_by == -1, "a %s holds a %s inside 1.8 m, not past 110 degrees, not off their feet" % [hand, kind],
				str([near_by, edge, past, m.held_by]))
	var sim: CombatSimulator = field()
	var u: CombatUnit = sim.living(0)[0]
	u.pos = Vector2(8, 6)
	arm(sim, u, "sword")
	var far: CombatUnit = sim._spawn("warg", Vector2(9.85, 6))
	check(CombatRules.holder(sim, far, sim.living(0)) == null, "1.85 m is too far")
	far.pos.x = 9.79
	check(CombatRules.holder(sim, far, sim.living(0)) == u, "1.79 m is not")
	var plain: CombatUnit = sim._spawn("goblin", Vector2(9, 6))
	check(CombatRules.holder(sim, plain, sim.living(0)) == null, "an ordinary goblin was not rushing anywhere")
	arm(sim, u, "axe")
	check(CombatRules.holder(sim, far, sim.living(0)) == null, "nobody holds a line with an axe")


## Held for real: it does not get through in three seconds of fighting.
func _leap() -> void:
	var sim: CombatSimulator = field()
	var up: Array[CombatUnit] = sim.living(0)
	arm(sim, up[0], "spear")
	up[0].pos = Vector2(8, 6)
	up[0].facing = Vector2.RIGHT
	up[1].pos = Vector2(6.0, 6)
	var m: CombatUnit = sim._spawn("warg", Vector2(11.0, 6))
	var before: float = up[1].hp
	sim._telegraph({"uid": m.uid, "shape": "line", "at": m.pos, "dir": Vector2.LEFT, "length": 5.8, "width": 0.9, "left": 0.05, "total": 0.9, "power": 1.8}, [])
	sim._tick_telegraphs(0.1)
	check(m.pos.x > up[0].pos.x and up[1].hp == before, "a leap ends at whoever holds the line, and the one behind is not touched", str(m.pos))
	check(m.held_by == up[0].uid, "and there it stays")


func _quiver() -> void:
	for c: Array in [["bow", 18], ["crossbow", 12]]:
		var sim: CombatSimulator = field()
		var u: CombatUnit = sim.living(0)[0]
		arm(sim, u, c[0])
		u.special_cd["act"] = 999.0
		u.pos = Vector2(6, 6)
		var m: CombatUnit = sim._spawn("goblin", Vector2(10, 6))
		m.max_hp = 1e6
		m.hp = 1e6
		u.target = m.uid
		for i: int in int(c[1]) - 1:
			sim._land(u)
		check(u.arrows == 1 and not CombatRules.restocking(u), "%s: one left after %d shots" % [c[0], int(c[1]) - 1])
		sim._land(u)
		check(heard(sim, "restock") == 1, "%s: the quiver is empty after %d" % [c[0], c[1]])
		var t: float = 0.0
		while CombatRules.restocking(u) and t < 9.0:
			sim._tick_timers(u, CombatSimulator.DT)
			t += CombatSimulator.DT
		near(t, 2.2, "%s: 2.2 seconds to fill it" % c[0], 0.051)
		same(u.arrows, c[1], "%s: and it is full again" % c[0])
	var idle: CombatSimulator = field()
	var a: CombatUnit = idle.living(0)[0]
	arm(idle, a, "bow")
	a.pos = Vector2(6, 6)
	idle._spawn("goblin", Vector2(10, 6))
	a.special_cd["restock"] = 2.2
	idle._think_hero(a, CombatSimulator.DT)
	check(a.windup < 0.0 and a.tag == "Fetching arrows", "nobody shoots with their hand in the quiver")
	arm(idle, a, "staff")
	check(not CombatRules.restocking(a) and CombatRules.holds(a) == 0, "a staff has no quiver")


## The same arrow into the same enemy, once from each side.
func _arrow(kind: String, from: Vector2, down: bool) -> float:
	var sim: CombatSimulator = field()
	var u: CombatUnit = sim.living(0)[0]
	arm(sim, u, "bow")
	u.crit = 0.0
	var m: CombatUnit = sim._spawn(kind, Vector2(10, 6))
	m.armor = 0.0
	m.guard = 0.0
	m.shield_down = down
	m.facing = Vector2.LEFT
	u.pos = m.pos + from
	sim.rng = DeterministicStream.new(5)
	var had: float = m.hp
	sim._strike(u, m, 0.5)
	return had - m.hp


func _arrow_shields() -> void:
	for kind: String in ["shieldbearer", "hobgoblin"]:
		var bare: float = _arrow(kind, Vector2(-5, 0), true)
		near(_arrow(kind, Vector2(-5, 0), false) / bare, 0.5, "%s: half of an arrow from the front" % kind, 0.01)
		near(_arrow(kind, Vector2(5, 0), false) / bare, 1.0, "%s: all of one from behind" % kind, 0.01)
	near(_arrow("goblin", Vector2(-5, 0), false) / _arrow("goblin", Vector2(-5, 0), true), 1.0, "a goblin has no shield", 0.01)


func _footing() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = sim.living(0)[0]
	var m: CombatUnit = sim._spawn("hobgoblin", Vector2(10, 6))
	for c: Array in [["sword", 1.0], ["spear", 1.0], ["bow", 1.0], ["hammer", 2.5], ["fists", 2.5], ["axe", 2.5]]:
		arm(sim, u, c[0])
		near(CombatRules.blow(u, 1.0) / float(CombatRules.rules("footing")["loss"]), c[1], "%s: %.1f times the footing" % c)
	m.footing = 40.0
	sim._tick_timers(m, 1.0)
	near(m.footing, 52.0, "12 a second come back", 0.01)
	m.stagger = 9.0
	sim._tick_timers(m, 1.0)
	near(m.footing, 52.0, "but not while reeling", 0.01)
	m.stagger = 0.0
	CombatRules.shake(sim, m, 51.0)
	check(m.stagger == 0.0 and m.footing > 0.0, "one point left is still standing")
	CombatRules.shake(sim, m, 5.0)
	near(m.stagger, 1.8, "at nothing they are off their feet for 1.8 seconds")
	check(m.shield_down and heard(sim, "topple") == 1, "and the shield is down")
	near(CombatRules.open_to(m, "melee"), 1.35, "a blade does 35% more to them")
	near(CombatRules.open_to(m, "ranged"), 1.0, "an arrow does not")
	CombatRules.shake(sim, m, 500.0)
	near(m.stagger, 1.8, "nobody is toppled twice at once")
	for i: int in 37:
		sim._tick_timers(m, CombatSimulator.DT)
	check(m.stagger <= 0.0 and m.footing >= 60.0, "then they get up, steadier than nothing", str(m.footing))
	var boss: CombatUnit = sim._spawn("goblin", Vector2(12, 6))
	boss.boss = true
	CombatRules.shake(sim, boss, 100.0)
	near(boss.footing, 65.0, "a boss feels a third of it", 0.01)
	CombatRules.shake(sim, u, 100.0)
	near(u.stagger, 1.8, "it goes for our side too")
	var knocks: int = 0
	arm(sim, u, "hammer")
	u.stagger = 0.0
	var foe: CombatUnit = sim._spawn("raider", Vector2(12, 6))
	foe.max_hp = 1e6
	foe.hp = 1e6
	while foe.stagger < 1.8 and knocks < 50:
		sim._strike(u, foe, 1.0)
		knocks += 1
	same(knocks, 4, "four blows of a hammer put a raider down")


func _two(a: String, b: String, kind: String) -> Array:
	var sim: CombatSimulator = field()
	var up: Array[CombatUnit] = sim.living(0)
	arm(sim, up[0], a)
	arm(sim, up[1], b)
	var m: CombatUnit = sim._spawn(kind, Vector2(10, 6))
	m.max_hp = 1e5
	m.hp = 1e5
	m.facing = Vector2.LEFT
	up[0].pos = Vector2(8.6, 5.4)
	up[1].pos = Vector2(8.6, 6.4)
	return [sim, up[0], up[1], m]


func _pierce() -> void:
	var f: Array = _two("bow", "spear", "hobgoblin")
	var sim: CombatSimulator = f[0]
	var m: CombatUnit = f[3]
	m.armor = 1000.0
	m.shield_down = true
	f[2].crit = 0.0
	sim._strike(f[2], m, 1.0)
	var closed: float = 1e5 - m.hp
	f[1].special_cd["urged"] = 1.0
	f[1].wind = 100.0
	m.pos = Vector2(10, 6)
	check(sim._act(f[1], m, [m] as Array[CombatUnit]), "the bow pins it down")
	var had: float = m.hp
	sim._strike(f[2], m, 1.0)
	near(closed, 1.0, "a spear against a thousand armor does nothing")
	check(had - m.hp > f[2].power * 0.8 and sim.chained.get("pin_and_pierce", 0) == 1, "after the arrow it goes straight through", str(had - m.hp))
	had = m.hp
	sim._strike(f[2], m, 1.0)
	near(had - m.hp, 1.0, "once")
	f[1].cooldown = 0.0
	f[1].special_cd["act"] = 0.0
	f[1].special_cd["urged"] = 1.0
	f[1].wind = 100.0
	m.special_cd["pinned"] = 0.0
	sim._act(f[1], m, [m] as Array[CombatUnit])
	for i: int in 31:
		sim._tick_timers(m, CombatSimulator.DT)
	sim._strike(f[2], m, 1.0)
	same(sim.chained["pin_and_pierce"], 1, "a second and a half later the chance is gone")


func _reap() -> void:
	var f: Array = _two("hammer", "axe", "shieldbearer")
	var sim: CombatSimulator = f[0]
	var m: CombatUnit = f[3]
	m.guard = 5000.0
	var close_by: CombatUnit = sim._spawn("goblin", Vector2(11.4, 6))
	var away: CombatUnit = sim._spawn("goblin", Vector2(14, 6))
	(f[1].hero as HeroData).fused_skills.append("crack_the_shell")
	sim._strike(f[1], m, 1.0)
	var had: Array = [m.hp, close_by.hp, away.hp]
	sim._strike(f[2], m, 1.0)
	same(sim.chained.get("break_and_reap", 0), 0, "an axe without the technique completes nothing")
	(f[2].hero as HeroData).fused_skills.append("reaping_arc")
	had = [m.hp, close_by.hp, away.hp]
	sim._strike(f[2], m, 1.0)
	same(sim.chained.get("break_and_reap", 0), 1, "Crack the Shell, then Reaping Arc")
	check(m.guard == 0.0 and m.shield_down and m.stagger > 0.0, "the shield is gone in one blow")
	near((had[1] - close_by.hp) / (had[0] - m.hp), 0.5, "whoever stands within 1.8 m gets half", 0.01)
	near(away.hp, had[2], "and nobody further off")


func _backstab() -> void:
	var f: Array = _two("bulwark", "dagger", "hobgoblin")
	var sim: CombatSimulator = f[0]
	var m: CombatUnit = f[3]
	m.target = f[1].uid
	f[1].special_cd["urged"] = 1.0
	check(sim._act(f[1], m, [m] as Array[CombatUnit]), "the bulwark holds")
	f[2].crit = -1.0
	sim.events.clear()
	check(sim._act(f[2], m, [m] as Array[CombatUnit]), "the dagger goes without being told")
	check(m.facing.dot(f[2].pos - m.pos) < 0.0, "it stands behind them now", str(f[2].pos))
	check(sim.chained.get("hold_and_backstab", 0) == 1 and sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "hit" and e["crit"]), "and the blow finds the weak spot for certain")


func _parts() -> void:
	var s: GameSession = account(63, 5)
	calm(s)
	for h: HeroData in s.heroes:
		h.loyalty = 100.0
	s.floors_cleared = 2
	s.start_expedition(3, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	var boss: CombatUnit = sim.the_boss()
	if boss == null:
		sim._spawn("chieftain", Vector2(14, 6))
		boss = sim.the_boss()
	boss.pos = Vector2(14, 6)
	boss.facing = Vector2.LEFT
	for m: CombatUnit in sim.living(1):
		m.dead = m != boss
	same([CombatRules.part_at(sim, Vector2(14, 5)), CombatRules.part_at(sim, Vector2(14, 6.8)), CombatRules.part_at(sim, Vector2(4, 6))], ["helm", "arm", ""], "a finger on his upper half, on his lower half, and beside him")
	var up: Array[CombatUnit] = sim.living(0)
	arm(sim, up[0], "axe")
	arm(sim, up[1], "bow")
	up[0].pos = Vector2(9, 6)
	up[1].pos = Vector2(3, 6)
	for u: CombatUnit in up.slice(2):
		u.pos = Vector2(1, 11)
	sim.ctl.ce = 100.0
	sim.issue_tactical_arrow(up[0].pos, boss.pos, "arm")
	check(up[0].aim_part == "arm" and boss.facing.dot((up[0].order_pos - boss.pos).normalized()) < 0.55, "sent at the arm, a blade is given a place at his side", str(up[0].order_pos))
	near(boss.pos.distance_to(up[0].order_pos), boss.radius + up[0].reach * 0.8, "from where it reaches him", 0.05)
	boss.facing = Vector2.DOWN
	CombatRules.aimed(sim, up[0])
	check(boss.facing.dot((up[0].order_pos - boss.pos).normalized()) < 0.55, "the place turns with him")
	sim.ctl.ce = 100.0
	sim.issue_tactical_arrow(up[1].pos, boss.pos, "helm")
	check(up[1].aim_part == "helm" and boss.pos.distance_to(up[1].order_pos) <= up[1].reach + boss.radius, "a bow goes to where it reaches his helm")
	boss.windup = 0.4
	sim.telegraphs.append({"uid": boss.uid, "shape": "circle", "at": Vector2(2, 2), "radius": 1.0, "left": 1.0, "total": 1.0, "power": 1.0})
	CombatRules.part(sim, "helm")["hp"] = 1.0
	sim.events.clear()
	sim._strike(up[1], boss, 1.0)
	check(CombatRules.part(sim, "helm")["broken"] and boss.windup < 0.0 and boss.stagger > 0.0, "the helm goes, and with it whatever he was about to do")
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "hitstop" and is_equal_approx(e["time"], 0.06)), "the picture stands still for 0.06 s")
	sim._tick_telegraphs(0.05)
	check(sim.telegraphs.is_empty(), "the big swing is off")
	CombatRules.aimed(sim, up[1])
	check(up[1].aim_part == "" and CombatRules.part_at(sim, Vector2(14, 5)) != "helm", "a part that is gone is nobody's target")
	sim.ctl.ce = 100.0
	check(sim.issue_tactical_arrow(up[1].pos, Vector2(5, 6))["ok"] and up[1].aim_part == "", "an ordinary arrow is what it was")


func _formation() -> void:
	var sim: CombatSimulator = field()
	for u: CombatUnit in sim.living(0):
		u.hero.profession = "Farmer"
	sim.ctl.ce = 40.0
	var r: Dictionary = CombatRules.shift(sim, "line")
	check(r["ok"] and is_equal_approx(sim.ctl.ce, 25.0) and sim.plan["formation"] == "line", "a new formation costs 15")
	check(not CombatRules.shift(sim, "line")["ok"], "not the one they are in")
	check(sim.living(0).all(func(u: CombatUnit) -> bool: return u.order_left > 0.0), "and everybody goes to their place")
	sim.ctl.ce = 14.0
	check(not CombatRules.shift(sim, "wedge")["ok"] and sim.plan["formation"] == "line", "14 is not enough")
	var u: CombatUnit = sim.living(0)[0]
	u.hero.profession = "Gate Sergeant"
	u.fear = 50.0
	check(not CombatRules.shift(sim, "wedge")["ok"], "a sergeant who is afraid calls nothing")
	u.fear = 49.0
	check(CombatRules.shift(sim, "wedge")["ok"] and sim.ctl.ce == 14.0, "one who is not does it for nothing")
	check(not CombatRules.shift(sim, "column")["ok"], "once")
	sim.shift_rest = 0.01
	sim.tick()
	near(CombatRules.shift_cost(sim), 0.0, "and again after 18 seconds")
	u.hero.profession = "Farmer"
	arm(sim, u, "banner")
	near(CombatRules.shift_cost(sim), 0.0, "a standard does the same")
	u.dead = true
	near(CombatRules.shift_cost(sim), 15.0, "not when its bearer is dead")


func _telegraphs() -> void:
	var sim: CombatSimulator = field()
	var m: CombatUnit = sim._spawn("raider", Vector2(10, 6))
	sim.events.clear()
	sim._heavy(m, sim.living(0)[0], sim.living(0))
	var e: Array = sim.events.filter(func(x: Dictionary) -> bool: return x["t"] == "heavy_windup_telegraph")
	check(e.size() == 1 and e[0].has_all(["origin", "angle", "radius", "remaining_time"]), "a heavy blow is announced with where, which way, how wide and when")
	near(e[0]["remaining_time"], 1.4, "to the tenth of a second")


## Saved in the middle of all this and picked up again, the fight goes on the same way.
func _kept() -> void:
	var s: GameSession = account(64, 5)
	calm(s)
	s.floors_cleared = 3
	s.start_expedition(4, ids(s), s.heroes[0].hero_id)
	for i: int in 500:
		s.raid.tick()
	CombatRules.shift(s.raid, "line")
	var copy: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 400:
		s.raid.tick()
		copy.raid.tick()
	same(hash(copy.raid.to_dict()), hash(s.raid.to_dict()), "the same fight after a save in the middle of it")
