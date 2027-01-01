extends TestCase
## The empty place: who leaves one and for how long, that the living keep it free and lose nothing by it, that those who feared somebody
## look at it until one of them knows better, and that a saved fight ends as it would have.


func title() -> String:
	return "The empty place"


func run() -> void:
	Twists.resting = true                # plain floors: strange ones are x_twists
	_who()
	_ends()
	_laid()
	_room()
	_fooled()
	_shot()
	_falls()
	_account()
	_saved()
	_off()
	Twists.resting = false
	finished = true


## Five who have been up there together often enough, or not.
func _house(seed_value: int, trips: int = 3, on: bool = true) -> GameSession:
	var s: GameSession = account(seed_value, 6)
	calm(s)
	s.maps = true
	s.floors_cleared = 3
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, 11, 2)
		for o: HeroData in s.heroes:
			if o != h:
				(h.habits.get_or_add("with", {}) as Dictionary)[o.hero_id] = trips
	if on:
		s.salin_switch("empty", true)
	return s


func _go(s: GameSession, f: int = 4) -> CombatSimulator:
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s.raid


func _place(s: GameSession, kinds: Array = [], id: String = "gone") -> void:
	s.salin["empty"] = [{"id": id, "name": "Mara", "side": "left", "days": 10, "trips": 3, "shown": false}]
	s.salin["empty_slain"] = {id: {}}
	for k: String in kinds:
		s.salin["empty_slain"][id][k] = 4


func _mind(sim: CombatSimulator) -> Dictionary:
	return sim.mind["salin"]["empty"]


## A fight with one goblin of that kind in sight, some metres from the gap, and nobody else.
func _one_goblin(s: GameSession, far: float) -> CombatUnit:
	var sim: CombatSimulator = s.raid
	for m: CombatUnit in sim.in_it(1):
		m.gone = true
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	var at: Vector2 = _mind(sim)["at"]
	for i: int in 32:
		var p: Vector2 = at + Vector2.from_angle(TAU * i / 32) * far
		if sim.bp.sees(p, at) and sim.bp.together(p, at) and sim.in_it(0).all(func(u: CombatUnit) -> bool: return u.pos.distance_to(p) > minf(far, 4.5) * 0.9):
			return sim._spawn("goblin", p)
	return null


func _end(s: GameSession, how: String = "evacuated") -> Dictionary:
	s.raid.outcome = how
	return s.finish_expedition()["report"]


func _who() -> void:
	for trips: int in [0, 1, 3]:
		var s: GameSession = _house(41, trips)
		var sim: CombatSimulator = _go(s)
		var u: CombatUnit = sim.in_it(0)[2]
		var id: String = u.hero.hero_id
		var side: String = EmptyPlace.side_of(sim, u)
		sim._kill_hero(u, "a goblin")
		check(EmptyPlace.here(sim) == (trips > 0), "%d trips before this one: %s in the fight" % [trips, "a place" if trips > 0 else "none"])
		_end(s)
		var all: Array = s.salin["empty"]
		check(all.size() == int(trips > 0), "%d trips before this one: %s at home" % [trips, "a place" if trips > 0 else "none"])
		if trips > 0 and not all.is_empty():
			same([all[0]["id"], all[0]["side"], all[0]["days"], all[0]["trips"]], [id, side, 10, 3], "whose, which side, and how long")
	var few: GameSession = _house(41, 0)
	var one: CombatSimulator = _go(few)
	var dead: CombatUnit = one.in_it(0)[2]
	one.in_it(0)[1].hero.habits["with"][dead.hero.hero_id] = 5
	one._kill_hero(dead, "a goblin")
	check(not EmptyPlace.here(one), "one friend is not enough")
	var s2: GameSession = _house(43)
	_place(s2)
	var sim2: CombatSimulator = _go(s2)
	var last: String = sim2.in_it(0)[3].hero.hero_id
	sim2._kill_hero(sim2.in_it(0)[1], "a goblin")
	sim2._kill_hero(sim2.unit(sim2.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == last)[0].uid), "a goblin")
	_end(s2)
	check((s2.salin["empty"] as Array).size() == 1 and s2.salin["empty"][0]["id"] == last, "one place at a time, the most recent")


func _ends() -> void:
	var s: GameSession = _house(42)
	_place(s)
	for i: int in 9:
		EmptyPlace.dawn(s)
	var notes: int = s.notes.size()
	check((s.salin["empty"] as Array).size() == 1, "nine days later it is still there")
	EmptyPlace.dawn(s)
	check((s.salin["empty"] as Array).is_empty() and s.notes.size() == notes + 1 and str(s.notes[-1]["text"]).contains("Mara") and not str(s.notes[-1]["text"]).contains("{"), "on the tenth somebody closes it, and it is said once", str(s.notes[-1]["text"]))
	_place(s)
	for i: int in 3:
		check((s.salin["empty"] as Array).size() == 1, "before trip %d it is there" % (i + 1))
		for h: HeroData in s.heroes:
			h.loyalty = 60.0
			h.stress = 5.0
			h.fatigue = 0.0
		_go(s)
		if s.raid == null:
			check(false, "a trip")
			return
		_end(s)
		s.decision = {}
	check((s.salin["empty"] as Array).is_empty(), "after three trips it is closed")


func _laid() -> void:
	var s: GameSession = _house(44)
	_place(s, ["goblin"])
	s.salin["empty_slain"]["gone"]["slinger"] = 3
	var d: Dictionary = _mind(_go(s))
	same([d["id"], d["feared"], d["first"]], ["gone", ["goblin"], true], "four of a kind are enough to be feared, three are not")
	var t: GameSession = _house(44)
	_place(t)
	same(_mind(_go(t))["feared"], [], "whoever killed nobody is feared by nobody")


## Those who have nothing to do keep clear of it, and whoever has something to do does it as they would have.
func _room() -> void:
	var in_it: Array[int] = [0, 0]
	for on: int in 2:
		for n: int in 48:                          # three fights gave a handful of ticks, and 24 still swung between seeds. Over 120 it is 1,257 against 2,842
			var r: GameSession = _house(60 + n)
			_place(r)
			var fight: CombatSimulator = _go(r)
			var here: int = 0
			while fight.outcome == "" and fight.time < 60.0:
				fight.mind["salin"]["on"]["empty"] = on == 1      # without it: the same place, and nobody cares
				fight.tick()
				if on == 0:
					EmptyPlace._settle(fight, _mind(fight), float(EmptyPlace.table()["pace"]) * CombatSimulator.DT)
				for a: CombatUnit in fight.in_it(0):
					here += int(fight.in_it(1).is_empty() and not a.leader and a.pos.distance_to(_mind(fight)["at"]) < 0.6)
			in_it[on] += mini(here, 40)                # one who waits there all fight long counts once, not for the rest of them
	check(in_it[0] > 20 and in_it[1] < in_it[0] * 0.75, "they keep out of it", "%d ticks in it against %d" % [in_it[1], in_it[0]])
	print("    ticks somebody stood in the gap: %d, and %d when nobody cares" % [in_it[1], in_it[0]])
	var s: GameSession = _house(45)
	_place(s)
	var sim: CombatSimulator = _go(s)
	var u: CombatUnit = sim.in_it(0).filter(func(a: CombatUnit) -> bool: return not a.leader)[0]
	var at: Vector2 = _mind(sim)["at"]
	for m: CombatUnit in sim.in_it(1):
		m.gone = true
	u.pos = at + Vector2(0.3, 0)
	same(EmptyPlace.turn(sim, u, 0.05), false, "it takes no turn from anybody")
	check(u.pos.distance_to(at) > 0.31, "and they edge out")
	u.pos = at + Vector2(0.3, 0)
	u.order_left = 3.0
	EmptyPlace.turn(sim, u, 0.05)
	near(u.pos.distance_to(at), 0.3, "not against an order")
	u.order_left = 0.0
	u.windup = 0.2
	EmptyPlace.turn(sim, u, 0.05)
	near(u.pos.distance_to(at), 0.3, "not in a swing")
	u.windup = -1.0
	sim._spawn("goblin", u.pos + Vector2(1.5, 0))
	EmptyPlace.turn(sim, u, 0.05)
	near(u.pos.distance_to(at), 0.3, "and not with an enemy beside them")


func _fooled() -> void:
	var s: GameSession = _house(46)
	_place(s, ["goblin"])
	_go(s)
	var g: CombatUnit = _one_goblin(s, 6.0)
	if g == null:
		check(false, "no room for a goblin")
		return
	var sim: CombatSimulator = s.raid
	var d: Dictionary = _mind(sim)
	check(EmptyPlace.foe_turn(sim, g, 0.05) and g.state == "block" and g.facing.dot((d["at"] as Vector2 - g.pos).normalized()) > 0.99, "it raises its guard to where nobody stands")
	var other: CombatUnit = sim._spawn("slinger", g.pos)
	check(not EmptyPlace.foe_turn(sim, other, 0.05), "a kind that never feared them does not")
	var held: float = 0.0
	while EmptyPlace.foe_turn(sim, g, 0.05) and held < 20.0:
		EmptyPlace.tick(sim, 0.05)
		held += 0.05
	near(held, float(EmptyPlace.table()["looks"]), "for a moment", 0.11)
	check(not EmptyPlace.foe_turn(sim, g, 0.05) and not bool(d["out"]), "and once only, though it still does not know")
	var second: CombatUnit = sim._spawn("goblin", g.pos)
	var third: CombatUnit = sim._spawn("goblin", g.pos)
	check(EmptyPlace.foe_turn(sim, second, 0.05), "the next one is taken in as well")
	g.pos = (d["at"] as Vector2) + Vector2(0.4, 0)
	sim.events.clear()
	EmptyPlace.tick(sim, 0.05)
	var told: Array = sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "empty_seen")
	check(told.size() == 1 and int(told[0]["uid"]) == g.uid, "until one of them stands in it")
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout" and e["text"] == "They have seen that nobody is there."), "and says so")
	check(not EmptyPlace.foe_turn(sim, second, 0.05) and not EmptyPlace.foe_turn(sim, third, 0.05), "then none of them is fooled any more")
	EmptyPlace.tick(sim, 0.05)
	same(sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "empty_seen").size(), 1, "and it is found out once")
	var close: GameSession = _house(46)
	_place(close, ["goblin"])
	_go(close)
	var by: CombatUnit = _one_goblin(close, 6.0)
	EmptyPlace.foe_turn(close.raid, by, 0.05)
	close.raid.in_it(0)[0].pos = by.pos + Vector2(1.0, 0)
	check(not EmptyPlace.foe_turn(close.raid, by, 0.05), "with one of ours in front of it, it fights")


func _shot() -> void:
	var s: GameSession = _house(47)
	_place(s, ["slinger"])
	var sim: CombatSimulator = _go(s)
	var u: CombatUnit = sim.in_it(0)[1]
	u.pos = _mind(sim)["at"]
	var m: CombatUnit = sim._spawn("slinger", u.pos + Vector2(7, 0))
	sim.shots.append({"from": m.uid, "to": u.uid, "at": u.pos + Vector2(4, 0), "start": m.pos, "kind": "arrow", "speed": 14.0, "pierce": 0})
	EmptyPlace.tick(sim, 0.05)
	check(not bool(_mind(sim)["out"]), "a stone on its way tells nobody anything")
	sim.shots[-1]["at"] = u.pos + Vector2(0.5, 0)
	EmptyPlace.tick(sim, 0.05)
	check(bool(_mind(sim)["out"]) and int(_mind(sim)["by"]) == m.uid, "where it comes down they see it")


## Somebody feared dies in this very fight.
func _falls() -> void:
	var s: GameSession = _house(48)
	s.salin["empty_slain"] = {s.heroes[1].hero_id: {"goblin": 3}}
	var sim: CombatSimulator = _go(s)
	var u: CombatUnit = sim.units.filter(func(a: CombatUnit) -> bool: return a.hero == s.heroes[1])[0]
	check(not EmptyPlace.here(sim), "nobody is missing yet")
	var m: CombatUnit = sim._spawn("goblin", u.pos + Vector2(1, 0))
	m.lived["last"] = float(u.uid)
	m.dead = true
	sim._kill_hero(u, "a goblin")
	check(EmptyPlace.here(sim) and _mind(sim)["feared"] == ["goblin"], "the place is there at once, and what they killed today counts")


func _account() -> void:
	for away: bool in [true, false]:
		var s: GameSession = _house(49)
		_place(s, ["goblin"])
		_go(s)
		var g: CombatUnit = _one_goblin(s, 6.0)
		g.pos = _mind(s.raid)["at"]
		EmptyPlace.tick(s.raid, 0.05)
		g.dead = not away
		_end(s)
		same((s.salin.get("empty_seen", []) as Array).has("gone"), away, "it %s" % ("got away, and tells the others" if away else "died with what it knew"))
		for h: HeroData in s.heroes:
			h.stress = 5.0
			h.fatigue = 0.0
			h.loyalty = 60.0
		s.decision = {}
		_go(s)
		if s.raid == null:
			check(false, "a second trip")
			continue
		same(_mind(s.raid)["feared"], [] if away else ["goblin"], "next time they are %s" % ("not fooled" if away else "fooled again"))
	var k: GameSession = _house(50)
	var sim: CombatSimulator = _go(k)
	while sim.outcome == "" and sim.ticks < 9000:
		sim.tick()
	var fallen: int = sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 1 and u.dead and not u.boss and u.lived.has("last")).size()
	var alive: Array = sim.living(0).map(func(u: CombatUnit) -> String: return u.hero.hero_id)
	k.finish_expedition()
	var sum: int = 0
	for id: String in k.salin["empty_slain"]:
		for kind: String in k.salin["empty_slain"][id]:
			sum += int(k.salin["empty_slain"][id][kind])
	check(sum > 0 and (sum == fallen or alive.size() < 5), "every kill of a real fight is somebody's (%d of %d)" % [sum, fallen])


func _saved() -> void:
	var fooled: int = 0
	for n: int in 3:
		var s: GameSession = _house(70 + n)
		_place(s, ["goblin", "slinger", "raider", "spearman", "shieldbearer", "cutpurse"])
		var sim: CombatSimulator = _go(s)
		while sim.outcome == "" and sim.ticks < 6000 and (_mind(sim)["look"] as Dictionary).is_empty():
			sim.tick()
		fooled += int(not (_mind(sim)["look"] as Dictionary).is_empty())
		var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		for t: GameSession in [s, back]:
			while t.raid.outcome == "" and t.raid.ticks < 9000:
				t.raid.tick()
		check(var_to_bytes(s.raid.to_dict()) == var_to_bytes(back.raid.to_dict()), "saved while one of them looks at it, the fight ends the same (%s)" % s.raid.outcome)
	check(fooled > 0, "in real fights they do look (%d of 3)" % fooled)


func _off() -> void:
	var marks: Array = []
	for on: bool in [false, true]:
		var s: GameSession = _house(80, 0, on)
		var sim: CombatSimulator = _go(s)
		check(sim.mind.has("salin") == on, "switched %s" % ("on" if on else "off"))
		while sim.outcome == "" and sim.ticks < 9000:
			sim.tick()
		marks.append([sim.outcome, sim.ticks, Rewatch.mark(sim)])
	same(marks[1], marks[0], "with nobody missing a fight is the one it always was")
