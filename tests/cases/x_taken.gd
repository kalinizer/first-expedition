extends TestCase
## Somebody dragged off instead of killed, the way to fetch them and what it costs to be late; and what a squad leaves on a floor.


func title() -> String:
	return "Taken, not dead, and what is left behind"


func _with(seed_value: int, maps: bool = true) -> GameSession:
	var s: GameSession = account(seed_value, 8)
	calm(s)
	s.maps = maps
	s.floors_cleared = 5
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, 20, 3)
	return s


func _up(s: GameSession, f: int) -> CombatSimulator:
	calm(s)
	for h: HeroData in s.heroes:
		h.fatigue = 0.0
		h.hunger = 0.0
		h.persistent_injuries.clear()
	s.decision = {}
	s.trial = {}
	var r: Dictionary = s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	if not r["ok"]:
		print("    ", r)
	return s.raid


func run() -> void:
	var a: GameSession = _taken(true)
	if a != null:
		_fetched(a)
	var b: GameSession = _taken(false)
	if b != null:
		_late(b)
	_never()
	_apart()
	_wiped()
	_whoever_wins()
	_left()
	finished = true


## The portal is open, one is out, and somebody goes down.
func _drag(sim: CombatSimulator) -> CombatUnit:
	sim.ctl.evac_called = true
	var squad: Array[CombatUnit] = sim.in_it(0)
	squad[0].gone = true
	var foe: CombatUnit = sim._spawn("goblin", squad[1].pos + Vector2(1, 0), "")
	check(foe != null, "somebody is there to do it")
	sim._kill_hero(squad[1], "a goblin", foe.uid)
	return squad[1]


func _taken(maps: bool) -> GameSession:
	for n: int in 12:
		var s: GameSession = _with(700 + n, maps)
		var sim: CombatSimulator = _up(s, 4)
		var u: CombatUnit = _drag(sim)
		if u.dead:
			continue
		var id: String = u.hero.hero_id
		check(not sim.in_it(0).has(u) and sim.taken.has("uid"), "somebody is dragged off and is not dead")
		var again: CombatUnit = sim.in_it(0)[0]
		sim._kill_hero(again, "a goblin")
		check(again.dead, "only one of them")
		var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		same(back.raid.taken, sim.taken, "a save knows it")
		sim.outcome = "evacuated"
		var dead: int = s.memorial.fallen.size()
		var people: int = s.heroes.size()
		var r: Dictionary = s.finish_expedition()["report"]
		check(r["taken"]["id"] == id and s.taken["id"] == id and s.hero(id) == null, "at home they are missing")
		check(not (r["survivors"] as Array).has(id) and not (r["dead"] as Array).any(func(d: Dictionary) -> bool: return d["id"] == id), "neither home nor dead")
		same(s.memorial.fallen.size(), dead + 1, "nobody writes their name on the wall")
		same(s.heroes.size(), people - 2, "one dead, one missing")
		check(Taken.line(s, 4).contains(str(s.taken["name"])) and Taken.line(s, 3) == "", "their floor says so, and how long there is")
		same(var_to_str(GameSession.from_dict(str_to_var(var_to_str(s.to_dict()))).taken), var_to_str(s.taken), "it survives a save")
		return s
	check(false, "in twelve tries nobody was dragged off")
	return null


func _fetched(s: GameSession) -> void:
	var id: String = s.taken["id"]
	var name: String = s.taken["name"]
	var sim: CombatSimulator = _up(s, 4)
	var it: Array = sim.tour["finds"].filter(func(f: Dictionary) -> bool: return f["kind"] == Taken.KIND)
	check(it.size() == 1 and sim.bp.land.at(it[0]["at"]) == Country.OPEN and int(it[0]["room"]) != sim.bp.goal_room, "they lie somewhere on that floor, not at the goal")
	for m: Dictionary in sim.bp.enemy_squad_definitions:
		m["units"] = []
	for m: CombatUnit in sim.in_it(1):
		m.dead = true
	for i: int in 6000:
		sim.tick()
		if it[0]["by"] != "" or sim.outcome != "":
			break
	check(it[0]["by"] != "", "the squad goes there by itself and cuts them loose")
	sim.outcome = "clear"
	var r: Dictionary = s.finish_expedition()["report"]
	var h: HeroData = s.hero(id)
	check(h != null and r["fetched"]["id"] == id and not Taken.is_one(s), "%s is home" % name)
	check(h != null and h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "taken") and not str(r["fetched"]["text"]).contains("{"), "and will not forget it")
	check(s.heroes.filter(func(o: HeroData) -> bool: return o.hero_id == id).size() == 1, "once")


func _late(s: GameSession) -> void:
	var id: String = s.taken["id"]
	var sim: CombatSimulator = _up(s, 4)
	check(sim.tour.is_empty() and sim.taken.has("held"), "on a strip they are held as well")
	sim.outcome = "evacuated"
	var home: Dictionary = s.finish_expedition()["report"]
	check(not home.has("fetched") and Taken.is_one(s), "who runs from that floor has not fetched anybody")
	var dead: int = s.memorial.fallen.size()
	for i: int in 24 * 10:
		s.decision = {}
		s.trial = {}
		s.advance_hour()
		if not Taken.is_one(s):
			break
	check(not Taken.is_one(s) and s.memorial.fallen.size() == dead + 1 and s.hero(id) == null, "too late is too late")
	var wall: Dictionary = s.memorial.fallen[-1]
	check(not str(wall).contains("{who}") and not str(wall).contains("{floor}"), "the wall says what happened")


func _never() -> void:
	for n: int in 8:
		var s: GameSession = _with(800 + n)
		var sim: CombatSimulator = _up(s, 4)
		var one: CombatUnit = sim.in_it(0)[1]
		sim._spawn("goblin", one.pos + Vector2(1, 0), "")
		sim._kill_hero(one, "a goblin")
		if not one.dead:
			check(false, "in a fight that goes on nobody is dragged off from among the others")
			return
		sim.ctl.evac_called = true
		var two: CombatUnit = sim.in_it(0)[0]
		sim._kill_hero(two, "a goblin")
		if not two.dead:
			check(false, "nor when nobody has got out")
			return
	check(true, "dead is dead in every other case")


## No portal: far from everybody, by something that thinks.
func _apart() -> void:
	var got: Dictionary = {"near": 0, "far": 0, "beast": 0, "last": 0}
	for n: int in 14:
		for how: String in got:
			var s: GameSession = _with(800 + n)
			var sim: CombatSimulator = _up(s, 4)
			var u: CombatUnit = sim.in_it(0)[1]
			for m: CombatUnit in sim.in_it(1):
				m.dead = true
			for o: CombatUnit in sim.in_it(0):
				if o != u:
					o.pos = u.pos + (Vector2(2, 0) if how == "near" else Vector2(9, 0))
					o.gone = how == "last"
			sim._spawn("warg" if how == "beast" else "goblin", u.pos + Vector2(0.6, 0), "")
			sim._kill_hero(u, "it", -1)
			got[how] += int(not u.dead)
			if how == "far" and not u.dead and got[how] == 1:
				sim.outcome = "clear"
				s.finish_expedition()
				check(s.taken.has("hero") and s.report["taken"]["text"].contains("too far from the others") and not s.report["survivors"].has(u.hero.hero_id) and s.report["dead"].all(func(d: Dictionary) -> bool: return d["id"] != u.hero.hero_id), "in a won fight too: %s" % s.report["taken"]["text"])
	check(got["far"] >= 2 and got["far"] <= 11 and got["near"] == 0 and got["beast"] == 0 and got["last"] == 0, "only far from the others, only by what thinks, never the last one standing: %s of 14 each" % got)


## Nobody came back, and one of them is still on the list.
func _wiped() -> void:
	var kept: int = 0
	for n: int in 12:
		var s: GameSession = _with(900 + n)
		var sim: CombatSimulator = _up(s, 4)
		var foe: CombatUnit = sim._spawn("goblin", sim.in_it(0)[0].pos + Vector2(1, 0), "")
		var all: int = s.raid_squad.size()
		for u: CombatUnit in sim.in_it(0):
			sim._kill_hero(u, "a goblin", foe.uid)
		sim.outcome = "wipe"
		s.finish_expedition()
		if not s.taken.has("hero"):
			same(s.report["dead"].size(), all, "everybody is dead")
			continue
		kept += 1
		if kept == 1:
			check(s.report["dead"].size() == all - 1 and s.memorial.of(s.taken["id"]).is_empty() and s.report["taken"]["text"].contains("all but one"), "one is not on the wall: %s" % s.report["taken"]["text"])
			check(not s.report["timeline"].any(func(e: Dictionary) -> bool: return e["kind"] == "death" and e["hero"] == s.taken["id"]), "and the evening does not say they died")
	check(kept >= 3 and kept <= 11, "it is not every time: %d of 12" % kept)


## The floor is won but nobody came past where they lay; and the switch stops new ones, not the way to the old one.
func _whoever_wins() -> void:
	var was: Dictionary = Tables.table("mechanics").duplicate(true)
	for how: String in ["clear", "evacuated"]:
		var s: GameSession = _taken(true)
		if s == null:
			return
		var id: String = s.taken["id"]
		var off: Dictionary = was.duplicate(true)
		off["taken"]["on"] = false
		Tables.lay_over("mechanics", off)
		var sim: CombatSimulator = _up(s, 4)
		check(sim.taken.has("held"), "switched off, somebody who is held can still be fetched")
		sim.outcome = how
		for u: CombatUnit in sim.in_it(0):
			u.gone = how == "evacuated"
		s.finish_expedition()
		check((s.hero(id) != null) == (how == "clear"), "%s without having found them: %s" % [how, "they come along" if how == "clear" else "they stay there"])
		Tables.lay_over("mechanics", was)


func _left() -> void:
	var s: GameSession = _with(901)
	var sim: CombatSimulator = _up(s, 4)
	for m: CombatUnit in sim.in_it(1):
		m.dead = true
	sim.quiet = 9.0
	s.citadel.rations = 100.0
	check(s.leave_here("supplies")["ok"] and s.citadel.rations < 100.0, "a sack out of the larder")
	check(not s.leave_here("warning")["ok"], "one thing a floor")
	same((s.orders[-1] as Array).slice(1), ["leave", "supplies"], "it is written down")
	var at: Vector2 = sim.tour["leave"]["at"]
	sim.outcome = "evacuated"
	s.finish_expedition()
	check(s.caches.has(4) and Cache.line(s, 4) != "" and not Cache.line(s, 4).contains("{"), "the floor's page knows it")
	s = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
	check(s.caches.has(4), "and so does a save")
	sim = _up(s, 4)
	var it: Array = sim.tour["finds"].filter(func(f: Dictionary) -> bool: return f["kind"] == "supplies")
	check(it.size() == 1 and (it[0]["at"] as Vector2).is_equal_approx(at), "the next squad finds it where it was left")
	var u: CombatUnit = sim.in_it(0)[0]
	u.hp = u.max_hp * 0.5
	Explore._take(sim, it[0], u)
	near(u.ratio(), 0.5 + float(Cache.table()["kinds"]["supplies"]["heal"]), "and is better for it")
	sim.outcome = "evacuated"
	s.finish_expedition()
	check(not s.caches.has(4), "it is used up")
	s.caches[4] = {"kind": "supplies", "at": at, "by": "X", "day": s.clock.day() - 60, "robbed": false}
	for i: int in 80:
		s.clock.hours += 24
		Cache.dawn(s)
	check(s.caches[4]["robbed"], "what lies there too long somebody else finds")
	sim = _up(s, 4)
	check(sim.tour["finds"].any(func(f: Dictionary) -> bool: return f["kind"] == "robbed") and int(sim.tour["fed"]) >= 0, "and has eaten it")
	s.caches[4] = {"kind": "warning", "at": at, "by": "X", "day": s.clock.day(), "robbed": false}
	sim.outcome = "evacuated"
	s.finish_expedition()
	s.caches[4] = {"kind": "warning", "at": at, "by": "X", "day": s.clock.day(), "robbed": false}
	sim = _up(s, 4)
	Explore._take(sim, sim.tour["finds"].filter(func(f: Dictionary) -> bool: return f["kind"] == "warning")[0], sim.in_it(0)[0])
	check(sim.tour["warned"], "a warning is read, and an ambush is no surprise")
