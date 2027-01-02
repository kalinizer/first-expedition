extends TestCase
## Floors that are wrong in a way that is no number, see Twists: every account has its own and keeps them, each does what it says, a save in
## the middle goes on the same, and no fight can be stuck on one.


func title() -> String:
	return "What is wrong with a floor"


func run() -> void:
	_which()
	_known()
	_all_end()
	_saved()
	_bell()
	_lamp()
	_bridge()
	_ears()
	_water()
	_plate()
	_fog()
	_watcher()
	_gives()
	_guide()
	_asleep()
	_bare()
	_two()
	_runner()
	_late()
	_wind()
	_merchant()
	_heavy()
	_nobody()
	finished = true


func same(got: Variant, want: Variant, what: String) -> void:
	check(got == want, what, "got %s, not %s" % [got, want])


func _with(kind: String, seed_value: int = 300, f: int = 6) -> GameSession:
	return TwistTrialRun.set_up(f, 14, 2, seed_value, kind)


## Nobody in the way, so that one thing can be looked at.
func _empty(kind: String, seed_value: int = 300) -> CombatSimulator:
	var sim: CombatSimulator = _with(kind, seed_value).raid
	for m: CombatUnit in sim.in_it(1).duplicate():
		m.gone = true
	for w: Dictionary in sim.bp.enemy_squad_definitions:
		w["units"] = (w["units"] as Array).slice(0, 2)
		w["ambush"] = false
		w["room"] = -5                   # nowhere anybody will look
	return sim


func _ticks(sim: CombatSimulator, n: int) -> void:
	for i: int in n:
		if sim.outcome == "":
			sim.tick()


func _put(sim: CombatSimulator, at: Vector2, who: Array = []) -> void:
	for u: CombatUnit in sim.in_it(0):
		if who.is_empty() or who.has(u.uid):
			u.pos = sim.bp.land.beside(at + Vector2.from_angle(u.uid * 1.25) * 0.5, at)
			u.last_pos = u.pos


func _foe(sim: CombatSimulator, at: Vector2) -> CombatUnit:
	return sim._spawn("goblin", sim.bp.land.beside(at, at))


func _which() -> void:
	var seen: Dictionary = {}
	for root: int in [5, 77, 4040]:
		var last: String = ""
		var mine: Array = []
		for f: int in range(1, 31):
			var k: String = Twists.of(root, f)
			check(k == Twists.of(root, f), "a floor keeps its own")
			check(k == "" or int(Twists.table()["kinds"][k]["from"]) <= f, "%s on floor %d is not too early" % [k, f])
			check(k == "" or k != last, "never the same twice running")
			var open: bool = Tables.table("floors_1_20")["floors"][str(f)]["mode"] == "Annihilation"
			check(k != "" if open and f in range(2, 11) else open or k == "", "floor %d has one exactly when it should" % f)
			if k != "":
				check(mine.size() >= (Twists.table()["kinds"] as Dictionary).size() or not mine.has(k), "no kind twice while there are others")
				mine.append(k)
				seen[k] = true
			last = k
	check(seen.size() >= 15, "three accounts meet most of them: %d" % seen.size())
	for k: String in Twists.table()["kinds"]:
		var r: Dictionary = Twists.table()["kinds"][k]
		check(k == Twists.QUIET or str(r["said"]) != "" and str(r["knows"]) != "" and str(r["goal"]) != "", "%s has its words" % k)


func _known() -> void:
	for seed_value: int in range(300, 340):
		var s: GameSession = account(seed_value, 5)
		calm(s)
		s.maps = true
		s.floors_cleared = 5
		if Twists.of(s.root, 6) in ["", Twists.QUIET]:
			continue
		check(Twists.known(s, 6) == "", "nobody knows before they have been there")
		var before: String = s.floor_preview(6).intro
		s.start_expedition(6, ids(s), s.heroes[0].hero_id)
		if s.raid.twist.is_empty():
			continue
		same(s.raid.twist["kind"], Twists.of(s.root, 6), "the floor has the one it always has")
		check(s.raid.turn.is_empty(), "and no goal that changes on top of it")
		for what: String in ["surprise", "wayback"]:
			check(not s.raid.tour.has(what) or Twists.leaves_room(s.raid, what), "%s only where there is room for it" % what)
		check(s.floor_preview(6).intro.begins_with(before) and s.floor_preview(6).intro != before, "and it stands at the door the next time")
		s.floors_cleared = 6
		same(Twists.known(s, 6), "", "until the floor is won")
		return
	check(false, "one of forty accounts has one on floor 6")


func _all_end() -> void:
	for kind: String in Twists.table()["kinds"]:
		for seed_value: int in [300, 511]:
			var s: GameSession = _with(kind, seed_value)
			var r: Dictionary = WayTrialRun.judged(s)
			check(s.raid.outcome != "", "%s on %d comes to an end, after %d s" % [kind, seed_value, roundi(s.raid.time)])
			for u: CombatUnit in s.raid.units:
				check(u.pos.is_finite(), "%s: everybody is somewhere" % kind)
			check(r.has("won"), kind)


func _saved() -> void:
	for kind: String in Twists.table()["kinds"]:
		var s: GameSession = _with(kind, 420)
		_ticks(s.raid, 420)
		if s.raid.outcome != "":
			continue
		var c: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		_ticks(s.raid, 200)
		_ticks(c.raid, 200)
		same(c.raid.to_dict().hash(), s.raid.to_dict().hash(), "%s goes on the same after a save" % kind)


func _bell() -> void:
	var sim: CombatSimulator = _empty("bell")
	_put(sim, Twists._before(sim, sim.bp.objective_point(), 9.0))
	_ticks(sim, 3)
	var ringer: CombatUnit = sim.unit(int(sim.twist["uid"]))
	check(ringer != null and ringer.active(), "somebody runs for it")
	var n: int = sim.in_it(1).size()
	for u: CombatUnit in sim.in_it(0):
		u.special_cd["pinned"] = 999.0
		u.reach = 0.1
		u.power = 0.0
		u.pos = sim.bp.spawn_point()
	for i: int in 1300:
		if sim.twist["state"] == Twists.DONE:
			break
		for u: CombatUnit in sim.in_it(0):
			u.cooldown = 9.0
		sim.tick()
	same(int(sim.twist["n"]), 3, "left alone it rings three times")
	check(sim.in_it(1).size() > n, "and then they come")
	sim = _empty("bell")
	_put(sim, Twists._before(sim, sim.bp.objective_point(), 9.0))
	_ticks(sim, 3)
	sim._kill_monster(sim.unit(int(sim.twist["uid"])), sim.in_it(0)[0])
	_ticks(sim, 1)
	check(sim.twist["state"] == Twists.DONE and int(sim.twist["n"]) == 0, "nobody rings once he is down")


func _lamp() -> void:
	var sim: CombatSimulator = _empty("lamp")
	_ticks(sim, 3)
	var b: CombatUnit = Twists.bearer(sim)
	check(b != null and Twists.hands_full(sim, b), "one of them has it")
	var o: CombatUnit = sim.in_it(0).filter(func(u: CombatUnit) -> bool: return u != b)[0]
	var m: CombatUnit = _foe(sim, b.pos + Vector2(1.2, 0))
	o.pos = b.pos + Vector2(0.5, 0.5)
	near(Twists.blow(sim, o, m), 1.0, "beside it they see what they do", 0.001)
	o.pos = b.pos + Vector2(9, 0)
	check(Twists.blow(sim, o, m) < 0.8, "and away from it they do not")
	for i: int in 60:
		sim.tick()
		check(b.windup < 0.0 or Twists.bearer(sim) != b, "both hands are full")
	sim._kill_hero(b, "a test")
	_ticks(sim, 90)
	check(Twists.bearer(sim) != null and Twists.bearer(sim) != b, "somebody else picks it up")


func _bridge() -> void:
	var sim: CombatSimulator = _empty("bridge")
	var r: float = float(Twists.row(sim)["radius"])
	_put(sim, sim.twist["at"], [0, 1, 2])
	_ticks(sim, 2)
	check(sim.twist["state"] == Twists.ON, "three: it holds")
	for u: CombatUnit in sim.in_it(0):
		u.special_cd["pinned"] = 99.0
	_put(sim, sim.twist["at"])
	for u: CombatUnit in sim.in_it(0):
		u.pos = sim.twist["at"] + Vector2.from_angle(u.uid) * r * 0.3
	_ticks(sim, 24)
	same(sim.twist["state"], Twists.DONE, "five: it does not")
	check(sim.in_it(0).size() == 5 and sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.ratio() < 0.9), "it hurts and kills nobody")
	check(sim.bp.mud.any(func(m: Vector3) -> bool: return Vector2(m.x, m.y) == sim.twist["at"]), "and what is left is slow going")
	# Nobody told them anything: never four at once
	sim = _empty("bridge")
	var most: int = 0
	for i: int in 900:
		sim.tick()
		if sim.in_it(1).is_empty():
			most = maxi(most, Twists._standing(sim, false).size())
	check(most <= 3, "left to themselves three at most are on it: %d" % most)
	check(most > 0, "and they do go over it")


func _ears() -> void:
	var quiet: CombatSimulator = _empty("ears")
	var u: CombatUnit = quiet.in_it(0)[0]
	_ticks(quiet, 60)
	var m: CombatUnit = _foe(quiet, u.pos + Vector2(1, 0))
	var kinds: Dictionary = {}
	for h: CombatUnit in quiet.in_it(0):
		kinds[CombatSimulator.hand_kind(h)] = Twists.noise(h)
	check((Twists.table()["loud"]["hammer"] as float) > 3.0 * float(Twists.table()["loud"]["dagger"]), "a hammer is louder than a dagger")
	var n: int = quiet.in_it(1).size()
	for i: int in 400:
		Twists.blow(quiet, u, m)
		if quiet.in_it(1).size() > n:
			break
	check(quiet.in_it(1).size() > n, "loud enough, and they come")
	check(float(quiet.twist["n"]) < 1.0, "then it begins again")


func _water() -> void:
	var sim: CombatSimulator = _empty("water")
	var at: float = sim.bp.water
	_ticks(sim, 100)
	check(sim.bp.water > at, "it rises")
	sim.twist["n"] = 0.99
	for u: CombatUnit in sim.in_it(0):
		u.hp = u.max_hp * 0.22
	_ticks(sim, 200)
	check(sim.in_it(0).size() == 5, "it wears people down and ends nobody")
	check(sim.in_it(0).any(func(u: CombatUnit) -> bool: return Lands.wading(sim, u) < 0.9), "and it is slow going", str(sim.in_it(0).map(func(u: CombatUnit) -> float: return Lands.wading(sim, u))))


func _plate() -> void:
	var sim: CombatSimulator = _empty("plate")
	_put(sim, sim.twist["two"])
	_ticks(sim, 4)
	same(sim.twist["state"], Twists.ON, "they see what it is")
	check(not Twists.open(sim), "the door is shut")
	var goal: Vector2 = sim.bp.objective_point()
	check(Twists.shut(sim, sim.twist["two"], goal), "and nobody gets through")
	var stays: int = int(sim.twist["who"])
	_put(sim, sim.twist["at"], [stays])
	check(Twists.open(sim) and not Twists.shut(sim, sim.twist["two"], goal), "until one of them stands on the plate")
	for i: int in 900:
		if sim.twist["state"] == Twists.DONE:
			break
		sim.tick()
	same(sim.twist["state"], Twists.DONE, "the others get through")


func _fog() -> void:
	var sim: CombatSimulator = _empty("fog")
	_ticks(sim, 60)
	var u: CombatUnit = sim.in_it(0)[0]
	sim.ctl.ce = 100.0
	var r: Dictionary = sim.issue_tactical_arrow(u.pos, sim.bp.land.sites[sim.bp.goal_room])
	check(bool(r["ok"]) and u.order_left <= 0.0, "given, and not heard yet")
	_ticks(sim, int(float(Twists.row(sim)["late"]) / CombatSimulator.DT) + 2)
	check(sim.in_it(0).any(func(o: CombatUnit) -> bool: return o.order_left > 0.0 or o.tag != ""), "and then it is")


func _watcher() -> void:
	var sim: CombatSimulator = _empty("watcher")
	_ticks(sim, 90)
	var him: CombatUnit = sim.unit(int(sim.twist["uid"]))
	check(him != null, "he is there")
	_put(sim, sim.bp.spawn_point())
	him.pos = sim.bp.land.beside(sim.bp.spawn_point() + Vector2(4, 0), sim.bp.spawn_point())
	him.gone = true
	for u: CombatUnit in sim.in_it(0):
		u.power = 0.0
		u.special_cd["pinned"] = 99.0
		u.cooldown = 99.0
	_ticks(sim, 1)
	check(not him.gone, "they see him")
	him.facing = (sim.in_it(0)[0].pos - him.pos).normalized()
	_ticks(sim, 1)
	same(int(sim.twist["n"]), 1, "he sees them")
	check(sim.twist["state"] == Twists.ON, "once is once")
	var n: int = sim.in_it(1).size()
	sim.twist["t"] = 0.0
	him.special_cd["unsure"] = 99.0
	him.facing = (sim.in_it(0)[0].pos - him.pos).normalized()
	_ticks(sim, 1)
	check(sim.twist["state"] == Twists.DONE and sim.in_it(1).size() > n, "twice, and the others come")


func _gives() -> void:
	var sim: CombatSimulator = _empty("gives")
	for u: CombatUnit in sim.in_it(0):
		u.special_cd["pinned"] = 99.0
	sim.in_it(0)[0].pos = sim.twist["at"]
	_ticks(sim, 30)
	same(sim.twist["state"], Twists.ON, "one it carries")
	sim.in_it(0)[1].pos = (sim.twist["at"] as Vector2) + Vector2(0.6, 0)
	_ticks(sim, 15)
	same(sim.twist["state"], Twists.DONE, "two it does not")
	same(sim.in_it(0).size(), 5, "and nobody dies of it")
	sim = _empty("gives")
	sim.twist["told"] = 1
	var u: CombatUnit = sim.in_it(0)[0]
	var at: Vector2 = sim.twist["at"]
	u.pos = at + Vector2(-4, 0)
	check(Twists.round_it(sim, u, at + Vector2(4, 0)) != at + Vector2(4, 0) or not sim.bp.land.passes(u.pos, at + Vector2(0, 3)) and not sim.bp.land.passes(u.pos, at - Vector2(0, 3)), "who knows goes round")


func _guide() -> void:
	var sim: CombatSimulator = _empty("guide")
	sim.bp.enemy_squad_definitions[-1]["ambush"] = true
	_put(sim, sim.twist["at"])
	_ticks(sim, 80)
	same(int(sim.twist["n"]), 1, "they untie them")
	check(Twists.pace(sim, sim.in_it(0)[0]) < 1.0, "it is slower with one more")
	check(not sim.bp.enemy_squad_definitions.any(func(w: Dictionary) -> bool: return w["ambush"]), "and nobody lies in wait any more")
	var at: Vector2 = sim.twist["at"]
	_ticks(sim, 200)
	check((sim.twist["at"] as Vector2) != at and (sim.twist["at"] as Vector2).distance_to(Explore.middle(sim)) < 8.0, "they come along")


func _asleep() -> void:
	var sim: CombatSimulator = _empty("asleep")
	var u: CombatUnit = sim.in_it(0)[0]
	var a: CombatUnit = _foe(sim, u.pos + Vector2(1.0, 0))
	var b: CombatUnit = _foe(sim, u.pos + Vector2(2.5, 1.0))
	for m: CombatUnit in [a, b]:
		m.band = 0
		m.max_hp = 9000.0
		m.hp = 9000.0
	Twists._asleep(sim)
	check(Twists.sleeps(a) and Twists.sleeps(b), "they sleep")
	check(Twists.blow(sim, u, a) > 1.5, "a sleeper does not see it coming")
	sim._strike(u, a, 1.0)
	check(not Twists.sleeps(a), "nobody sleeps through their own")
	check(Twists.sleeps(b) or Twists.noise(u) >= 4.0, "the next one sleeps on for now")
	for i: int in 20:
		sim._strike(u, a, 1.0)
	check(not Twists.sleeps(b), "but not for long")


func _bare() -> void:
	var sim: CombatSimulator = _empty("bare")
	check(sim.in_it(0).all(func(u: CombatUnit) -> bool: return CombatSimulator.hand_kind(u) == "none"), "nobody has anything in hand")
	var was: float = sim.in_it(0)[0].power
	_put(sim, sim.twist["at"])
	_ticks(sim, 4)
	check(sim.twist["state"] == Twists.DONE and sim.in_it(0).all(func(u: CombatUnit) -> bool: return CombatSimulator.hand_kind(u) == u.hero.weapon["kind"] or u.hero.weapon_broken()), "and there everybody finds their own")
	check(sim.in_it(0)[0].power > was, "which is better")


func _two() -> void:
	var sim: CombatSimulator = _empty("two")
	check(sim.bp.land.metres(sim.twist["at"], sim.twist["two"]) > 10.0, "they are far apart")
	sim.twist["out"] = [0, 0, 0]             # nobody comes in between
	_put(sim, sim.twist["at"])
	_ticks(sim, 130)
	same(int(sim.twist["n"]), 1, "one is out")
	check(Twists.holds(sim), "and it is not over")
	_put(sim, sim.twist["two"])
	_ticks(sim, 130)
	same(sim.twist["state"], Twists.DONE, "both are")


func _runner() -> void:
	var s: GameSession = _with("runner")
	for i: int in 2400:
		if s.raid.twist["state"] != Twists.FAR or s.raid.outcome != "":
			break
		s.raid.tick()
	same(s.raid.twist["state"], Twists.ON, "one of them has it")
	var m: CombatUnit = s.raid.unit(int(s.raid.twist["uid"]))
	check(Twists.holds(s.raid), "without it nobody goes home")
	m.pos = s.raid.bp.land.beside(Explore.middle(s.raid) + Vector2(2, 0), Explore.middle(s.raid))
	m.gone = false
	m.stagger = 0.0
	for u: CombatUnit in s.raid.in_it(0):
		u.cooldown = 9.0
		u.windup = -1.0
	var was: float = m.pos.distance_to(Explore.middle(s.raid))
	_ticks(s.raid, 20)
	check(m.dead or m.pos.distance_to(Explore.middle(s.raid)) > was or float(s.raid.twist["t"]) < float(Twists.row(s.raid)["pace"]), "and runs", "%s %s %s" % [m.pos, m.state, s.raid.twist["t"]])
	s.raid._kill_monster(m, s.raid.in_it(0)[0])
	_ticks(s.raid, 1)
	check(not Twists.holds(s.raid), "caught")


func _late() -> void:
	var sim: CombatSimulator = _empty("late")
	sim.time = sim.bp.time_limit_sec * float(Twists.row(sim)["share"]) - 0.2
	_ticks(sim, 8)
	check(sim.ctl.evac_called, "it shuts, and out they go")
	_ticks(sim, 200)
	same(sim.outcome, "evacuated", "the floor is not won")


func _wind() -> void:
	var sim: CombatSimulator = _empty("wind")
	var u: CombatUnit = sim.in_it(0)[0]
	var m: CombatUnit = _foe(sim, u.pos + Vector2(7, 0))
	var shot: Dictionary = {"kind": "arrow", "start": m.pos + Vector2(7, 0)}
	sim.time = 1.0
	check(range(40).all(func(_i: int) -> bool: return not Twists.carries_off(sim, shot, u, m)), "in the calm they go where they should")
	sim.time = float(Twists.row(sim)["calm"]) + 1.0
	var n: int = range(200).filter(func(_i: int) -> bool: return Twists.carries_off(sim, shot, u, m)).size()
	check(n > 70 and n < 150, "in the wind about half of them do not: %d of 200" % n)
	shot["start"] = m.pos + Vector2(1, 0)
	check(not Twists.carries_off(sim, shot, u, m), "close by it makes no difference")


func _merchant() -> void:
	var s: GameSession = _with("merchant")
	var full: int = Twists.price(s.raid, 20)
	same(full, 20, "away from there a gem is a gem")
	_put(s.raid, s.raid.twist["at"])
	same(Twists.price(s.raid, 20), 10, "beside the cart it is worth two")
	var u: CombatUnit = s.raid.in_it(0)[0]
	check(Twists.sheltered(s.raid, u) and not Twists.prey(s.raid, s.raid.in_it(0)).has(u), "nobody touches a guest")
	var m: CombatUnit = _foe(s.raid, u.pos + Vector2(1, 0))
	Twists.blow(s.raid, u, m)
	check(not Twists.sheltered(s.raid, u), "who strikes from there is none")


func _heavy() -> void:
	var sim: CombatSimulator = _empty("heavy")
	_put(sim, sim.twist["at"])
	_ticks(sim, 30)
	same(Twists.carriers(sim).size(), 2, "two take hold of it")
	var far: float = sim.bp.land.metres(sim.twist["at"], sim.bp.objective_point())
	for i: int in 1600:
		if sim.twist["state"] == Twists.DONE:
			break
		sim.tick()
	check(far > 3.0 and sim.twist["state"] == Twists.DONE, "and bring it to the end, %d m" % roundi(far))
	# Somebody who fought their way past it and stands at the goal: once the floor did not end for ten minutes
	var late: CombatSimulator = _empty("heavy")
	late.next_wave = late.bp.enemy_squad_definitions.size()
	_put(late, late.bp.objective_point())
	late.twist["state"] = Twists.FAR
	if late.bp.objective_point().distance_to(late.twist["at"]) < Explore.EYES + 2.0:
		late.twist["at"] = late.bp.spawn_point()
	_ticks(late, 20)
	same(late.twist["state"], Twists.FAR, "from there nobody sees it")
	_ticks(late, 160)
	check(late.twist["state"] != Twists.FAR, "but somebody thinks of it")


func _nobody() -> void:
	var s: GameSession = _with(Twists.QUIET)
	for i: int in 4000:
		if s.raid.outcome != "":
			break
		s.raid.tick()
		check(Twists.goal(s.raid) == "", "nobody says anything")
	same(s.raid.outcome, "clear", "they go through it")
	check(s.raid.units.size() == 5, "and meet nobody")
