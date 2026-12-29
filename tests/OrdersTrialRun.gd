class_name OrdersTrialRun extends RefCounted
## The body of tests/OrdersTrial.gd, apart because it names project classes.


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 20
	var level: int = int(a[1]) if a.size() > 1 else 1
	var f: int = int(a[2]) if a.size() > 2 else 2
	for way: String in ["nothing", "flare any time", "flare for acts", "pull back", "both"]:
		var won: int = 0
		var dead: int = 0
		var seen: Dictionary = {}
		for i: int in n:
			var s: GameSession = TestCase.account(1 + i * 37)
			TestCase.calm(s)
			s.floors_cleared = f - 1
			for h: HeroData in s.heroes:
				while h.level < level and not h.at_level_cap():
					h.gain_xp(h.xp_to_next())
			s.start_expedition(f, TestCase.ids(s), s.heroes[0].hero_id)
			var sim: CombatSimulator = s.raid
			var tired: Dictionary = {}
			while sim.outcome == "" and sim.ticks < 8000:
				sim.tick()
				for e: Dictionary in sim.events:
					if e["t"] in ["act", "telegraph"] or e["t"] == "callout" and e["kind"] == "parry":
						var k: String = str(e.get("name", e.get("kind", e["t"])))
						seen[k] = int(seen.get(k, 0)) + 1
				for u: CombatUnit in sim.living(0):
					if u.winded and not tired.has(u.uid):
						seen["winded"] = int(seen.get("winded", 0)) + 1
						tired[u.uid] = true
					elif not u.winded:
						tired.erase(u.uid)
				if sim.ticks % 6 == 0:
					_order(sim, way)
			won += int(sim.outcome == "clear")
			dead += sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead).size()
		for k: String in seen:
			seen[k] = snappedf(float(seen[k]) / n, 0.1)
		print("Floor %d level %d  %-15s won %3d%%  dead %.2f  %s" % [f, level, way, won * 100 / n, float(dead) / n, seen])


func _order(sim: CombatSimulator, way: String) -> void:
	var up: Array[CombatUnit] = sim.living(0)
	var foes: Array[CombatUnit] = sim.living(1)
	if up.is_empty() or foes.is_empty() or way == "nothing":
		return
	var mid: Vector2 = Vector2.ZERO
	for u: CombatUnit in up:
		mid += u.pos / up.size()
	var fighting: bool = foes.any(func(m: CombatUnit) -> bool: return m.pos.distance_to(mid) < 5.0)
	if way == "flare any time" and fighting:
		sim.rally_flare(mid)
	if way in ["flare for acts", "both"] and fighting and sim.ctl.ce >= InterferenceController.FLARE_COST and sim.ctl.flare_cd <= 0.0:
		var ready: int = up.filter(func(u: CombatUnit) -> bool: return float(u.special_cd.get("act", 0.0)) > 5.0 or u.winded).size()
		if ready >= mini(3, up.size()):
			sim.rally_flare(mid)
	if way in ["pull back", "both"]:
		for u: CombatUnit in up:
			if u.winded and u.order_left <= 0.0 and u.panic <= 0.0 and foes.any(func(m: CombatUnit) -> bool: return m.pos.distance_to(u.pos) < 3.0):
				var near: CombatUnit = sim._nearest(u.pos, foes)
				sim.issue_tactical_arrow(u.pos, u.pos + (u.pos - near.pos).normalized() * 4.0)
				return
