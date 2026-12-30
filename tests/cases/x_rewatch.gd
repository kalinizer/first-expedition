extends TestCase
## The last expedition, looked at again: it comes out the same, and the account does not notice.


func title() -> String:
	return "Watching a fight again"


func order(s: GameSession) -> void:
	var sim: CombatSimulator = s.raid
	var at: Vector2 = sim.bp.size * Vector2(0.3, 0.5)
	match sim.ticks % 600:
		40:
			s.hold_back(not Mercy.on(sim))
		90:
			sim.begin_aim()
		104:
			sim.ctl.stop_slowmo()
			s.issue_tactical_arrow(at, sim.bp.size * Vector2(0.55, 0.37))
		200:
			s.shift_formation("line" if sim.ticks < 600 else "wedge")
		260:
			s.rally_flare(at)
		330:
			s.citadel.gems = 500
			s.buy_in_raid("nerve_draught", at)
		430:
			s.issue_tactical_arrow(sim.bp.size * Vector2(0.55, 0.4), sim.bp.size * Vector2(0.41, 0.63))
		590:
			if sim.ticks > 1100 and sim.bp.floor_number == 6:
				s.emergency_evacuate()


func run() -> void:
	for f: int in [1, 2, 3, 4, 6, 7]:
		var s: GameSession = account(7300 + f, 5)
		calm(s)
		s.floors_cleared = f
		for h: HeroData in s.heroes:
			raise_to(h, 6)
		s.start_expedition(f, ids(s), s.heroes[0].hero_id)
		check(not Rewatch.ready(s), "nothing to see while it is going on") if f == 1 else null
		while s.raid.outcome == "" and s.raid.ticks < 9000:
			order(s)
			s.raid.tick()
			if s.raid.ticks == 300 and f in [2, 4]:
				s = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))      # closed and opened in the middle
		var orders: int = s.raid.log.filter(func(e: Dictionary) -> bool: return Rewatch.ORDERS.has(e["what"])).size()
		check(orders >= 3, "Floor %d: orders were written down (%d)" % [f, orders])
		s.finish_expedition()
		check(Rewatch.ready(s), "Floor %d can be looked at again" % f)
		var before: PackedByteArray = bytes(s)
		var sim: CombatSimulator = Rewatch.open(s)
		while sim.outcome == "" and sim.ticks < 9000:
			sim.tick()
		check(Rewatch.same(s, sim), "Floor %d comes out the same: %s after %d steps, was %s" % [f, sim.outcome, sim.ticks, s.last_fight["end"]])
		check(bytes(s) == before, "Floor %d: the account does not notice" % f)
		if f == 1:
			print("      a fight takes %d bytes of the save" % var_to_bytes(s.last_fight).size())
	finished = true
