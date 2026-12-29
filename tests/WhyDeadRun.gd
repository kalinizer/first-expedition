class_name WhyDeadRun extends RefCounted
## The body of tests/WhyDead.gd, apart because it names project classes.


func run(a: PackedStringArray) -> void:
	var why: Dictionary = {}
	var outs: int = 0
	var saved: int = 0
	var plans: Dictionary = {}
	for i: int in int(a[0]):
		var s: GameSession = TestCase.account(1 + i * 37)
		TestCase.calm(s)
		s.floors_cleared = int(a[1]) - 1
		for h: HeroData in s.heroes:
			TestCase.raise_to(h, int(a[2]))
		s.start_expedition(int(a[1]), TestCase.ids(s), s.heroes[0].hero_id, {})
		var sim: CombatSimulator = s.raid
		var bot: TestBot = TestBot.new(s)
		bot.evacuates = false
		var last: Dictionary = {}            # uid -> why not, the last time they were in danger
		var was_out: Dictionary = {}         # uid -> when they last stepped back
		while sim.outcome == "" and sim.ticks < 14000:
			var before: Dictionary = {}
			for u: CombatUnit in sim.living(0):
				before[u.uid] = true
				last[u.uid] = _reason(sim, u)
				if float(u.special_cd.get("out", 0.0)) >= SquadMind.OUT_TIME - 0.01 or float(u.special_cd.get("fall_back", 0.0)) >= CombatSimulator.FALL_BACK_TIME - 0.01:
					if sim.time - float(was_out.get(u.uid, -99.0)) > 1.0:
						outs += 1
					was_out[u.uid] = sim.time
			plans[SquadMind.plan_of(sim)] = int(plans.get(SquadMind.plan_of(sim), 0)) + 1
			sim.tick()
			for uid: int in before:
				if sim.unit(uid).dead:
					var r: String = "stepped back %s" % ("under 5 s before" if sim.time - float(was_out[uid]) < 5.0 else "earlier, then: " + str(last[uid])) if was_out.has(uid) else str(last[uid])
					why[r] = int(why.get(r, 0)) + 1
			if sim.ticks % 6 == 0:
				bot._command(sim)
		for uid: int in was_out:
			saved += int(not sim.unit(uid).dead)
	print("Floor %s, level %s: stepped back %d times, %d of them came home" % [a[1], a[2], outs, saved])
	print("   plans, ticks: ", plans)
	var rows: Array = why.keys()
	rows.sort_custom(func(x: String, y: String) -> bool: return why[x] > why[y])
	for r: String in rows:
		print("   %3d  %s" % [why[r], r])


func _reason(sim: CombatSimulator, u: CombatUnit) -> String:
	var foes: Array[CombatUnit] = sim.living(1)
	var on: Array[CombatUnit] = SquadMind.hunters(u, foes)
	if u.panic > 0.0: return "panicked"
	if u.hero.has_trait("Reckless"): return "reckless"
	if u.stagger > 0.0: return "knocked about"
	if u.order_left > 0.0: return "under the Master's order"
	if u.windup >= 0.0: return "in the middle of a blow"
	if u.ratio() > SquadMind.HURT: return "killed from above the line"
	if on.is_empty(): return "nobody seemed to be on them"
	if SquadMind.plan_of(sim) == SquadMind.FINISH: return "finishing"
	if sim.living(0).size() == 1: return "last one standing"
	if SquadMind.relief(sim, u) == null: return "nobody fresher near"
	if float(u.special_cd.get("been_out", 0.0)) > 0.0: return "too soon after the last time"
	return "other"
