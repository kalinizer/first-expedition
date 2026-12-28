extends TestCase
## Party 2 at the portal, and the building plans the seed left behind.


func title() -> String:
	return "Party 2 holds the portal, and two old building plans per seed"


func run() -> void:
	_rules()
	_reach()
	_home()
	_plans()
	finished = true


func _go(s: GameSession, second: int) -> Array[String]:
	var all: Array[String] = ids(s, 8)
	var keep: Array[String] = []
	keep.assign(all.slice(5, 5 + second))
	var five: Array[String] = []
	five.assign(all.slice(0, 5))
	check(s.start_expedition(1, five, five[0], {}, keep)["ok"], "five go up, %d hold the portal" % second)
	return keep


func _rules() -> void:
	var s: GameSession = account(701, 8)
	calm(s)
	var all: Array[String] = ids(s, 8)
	var five: Array[String] = []
	five.assign(all.slice(0, 5))
	check(not s.start_expedition(1, five, five[0], {}, [all[0]] as Array[String])["ok"], "nobody is in two places")
	s.hero(all[5]).fatigue = 90.0
	check(not s.start_expedition(1, five, five[0], {}, [all[5]] as Array[String])["ok"], "the exhausted stay home")
	check(s.busy() == "", "a refused start changes nothing")
	s.hero(all[5]).fatigue = 0.0
	var a: GameSession = GameSession.from_dict(s.to_dict())
	var b: GameSession = GameSession.from_dict(s.to_dict())
	_go(a, 0)
	_go(b, 3)
	for i: int in 400:
		a.raid.tick()
		b.raid.tick()
	check(a.raid.units.map(func(u: CombatUnit) -> float: return u.hp) == b.raid.units.map(func(u: CombatUnit) -> float: return u.hp), "they change nothing in the fight itself")
	var back: GameSession = GameSession.from_dict(b.to_dict())
	check(back.support == b.support and back.raid.keepers == b.raid.keepers and b.support.size() == 3, "saved in the middle of it")


## Everyone stands at a set distance when the portal closes.
func _close(s: GameSession, metres: Array[float]) -> void:
	var sim: CombatSimulator = s.raid
	sim.ctl.ce = 100.0
	check(sim.emergency_evacuate()["ok"], "the portal opens")
	var i: int = 0
	for u: CombatUnit in sim.living(0):
		u.pos = sim.ctl.portal + Vector2(metres[i], 0.0)
		i += 1
	sim.ctl.portal_left = 0.01


func _reach() -> void:
	var s: GameSession = account(702, 8)
	calm(s)
	var keep: Array[String] = _go(s, 2)
	_close(s, [2.0, 3.0, 4.0, 9.0, 9.5] as Array[float])
	var sure: int = s.still_outside().filter(func(o: Dictionary) -> bool: return o["will_make_it"]).size()
	same(sure, 2, "the warning counts the hands at the portal")
	s.raid._tick_portal(0.05)
	var home: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.gone)
	same(home.size(), 2, "two keepers, two people grabbed, the nearest first")
	same(s.raid.outcome, "evacuated", "and that is an evacuation, not a wipe")
	var one: String = home[0].hero.hero_id
	var tired: float = s.hero(keep[0]).fatigue
	var r: Dictionary = s.finish_expedition()["report"]
	same((r["pulled"] as Array).size(), 2, "the report says who pulled whom")
	check(s.hero(one).memories.any(func(m: Dictionary) -> bool: return m["kind"] == "saved" and keep.has(m["who_id"])), "they remember whose hand it was")
	check(s.support.is_empty() and s.hero(keep[0]).activity != "Tower", "Party 2 is home")
	check(s.hero(keep[0]).fatigue > tired, "and tired")

	var t: GameSession = account(702, 8)
	calm(t)
	_go(t, 0)
	_close(t, [2.0, 3.0, 4.0, 9.0, 9.5] as Array[float])
	t.raid._tick_portal(0.05)
	same(t.raid.outcome, "wipe", "with nobody at the portal the same five are lost")


func _home() -> void:
	var worst: Array[int] = [0, 0]
	for second: int in [0, 3]:
		for seed_value: int in range(710, 722):
			var s: GameSession = account(seed_value, 8)
			calm(s)
			_go(s, second)
			for u: CombatUnit in s.raid.units:
				if u.hero != null:
					u.lowest = 0.06
			s.raid.outcome = "clear"
			var r: Dictionary = s.finish_expedition()["report"]
			for id: String in r["injured"]:
				worst[0 if second == 0 else 1] += s.hero(id).wound_grade(r["injured"][id])
	check(worst[1] < worst[0], "bound at the portal, wounds are lighter", str(worst))


func _plans() -> void:
	var s: GameSession = account(730, 3)
	var plans: Array[String] = s.old_plans()
	same(plans.size(), 2, "two plans survived")
	same(GameSession.from_dict(s.to_dict()).old_plans(), plans, "the same two, always")
	same(s.build_cost(plans[0]), roundi(s.citadel.upgrade_cost(plans[0]) * 0.07) * 10, "and those cost 30% less")
	var seen: Dictionary = {}
	for i: int in 20:
		seen[str(account(800 + i, 1).old_plans())] = true
	check(seen.size() > 5, "another seed, other plans", str(seen.size()))
