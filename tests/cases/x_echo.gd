extends TestCase
## An echo of a boss: that it is made of the fight that was fought and of nothing else, that every sign at the door is true in the fight,
## and that it comes once, stays for its days, and pays once.


func title() -> String:
	return "Echoes of bosses"


func _at(f: int = 3, seed_value: int = 400) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.floors_cleared = f
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 6, 3)
	return s


func _up(s: GameSession, f: int = 3) -> CombatSimulator:
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s.raid


func _who(sim: CombatSimulator, h: HeroData) -> CombatUnit:
	return sim.units.filter(func(u: CombatUnit) -> bool: return u.hero == h)[0]


## The boss goes down by the hand of h, in that order, without the fight around it.
func _beaten(s: GameSession, h: HeroData, formation: String, f: int = 3) -> void:
	var sim: CombatSimulator = _up(s, f)
	sim.plan["formation"] = formation
	var boss: CombatUnit = sim.the_boss()
	for m: CombatUnit in sim.in_it(1):
		if not m.boss:
			m.dead = true
	boss.guard = 0.0
	boss.hp = 1.0
	sim._strike(_who(sim, h), boss, 1.0)
	sim.outcome = "clear"
	s.finish_expedition()
	s.decision = {}
	calm(s)


## Stands there again, by hand and not by luck.
func _risen(formation: String = "wedge", f: int = 3, seed_value: int = 400) -> GameSession:
	var s: GameSession = _at(f, seed_value)
	_beaten(s, s.heroes[1], formation, f)
	Echo.rise(s, f, DeterministicStream.derive(s.root, "ECHO", 1))
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func run() -> void:
	_what_happened()
	_days()
	_signs()
	_prize()
	_nowhere_else()
	_whole()
	await _screen()
	finished = true


## The signs are on the page of that floor and in the map of the Tower, and nobody is told of the gap that is shut.
func _screen() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: Array = [g.autosave, g.session]
	g.autosave = false
	var s: GameSession = _risen()
	g.session = s
	for page: Control in [ExpeditionOverlay.new(), FloorMap.make(3)]:
		var port: SubViewport = SubViewport.new()
		port.size = Vector2i(747, 420)
		suite.root.add_child(port)
		port.add_child(page)
		if page is ExpeditionOverlay:
			(page as ExpeditionOverlay)._choose_floor(3)
		for i: int in 6:
			await suite.process_frame
		var said: Array = page.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
		check(Echo.signs(s, 3).all(func(x: Array) -> bool: return said.has(x[1])), "%s shows every sign" % ("the page of the floor" if page is ExpeditionOverlay else "the map"))
		check(not said.any(func(t: String) -> bool: return t.contains("Your leader sees")), "and nothing about the old gap")
		port.queue_free()
		await suite.process_frame
	ExpeditionOverlay._last = {}
	g.autosave = kept[0]
	g.session = kept[1]


func _what_happened() -> void:
	var s: GameSession = _at()
	check(s.echoes.is_empty(), "nothing is remembered of a boss nobody has fought here")
	_beaten(s, s.heroes[1], "wedge")
	var was: Dictionary = s.echoes["won"]["3"]
	check(was["who_id"] == s.heroes[1].hero_id and was["hand"] == s.heroes[1].weapon["kind"] and was["formation"] == "wedge", "it remembers who struck last, with what, and how they stood")
	var sim: CombatSimulator = _up(s)
	var boss: CombatUnit = sim.the_boss()
	boss.guard = 0.0
	var kinds: Array = Echo.gaps()
	var gap: String = sim.bp.boss_weak_point
	for i: int in 2:                     # one through the gap, one beside it
		var u: CombatUnit = sim.in_it(0)[i]
		u.hero.weapon["kind"] = gap if i == 0 else kinds.filter(func(g: String) -> bool: return g != gap)[0]
		u.hero.equipped_weapon_durability = 100.0
		sim._strike(u, boss, 1.0)
	var b: Dictionary = sim.mind["boss"]
	check(float(b["gap"]) > 0.0 and is_equal_approx(float(b["gap"]), float(b["tried"][gap])) and (b["tried"] as Dictionary).size() == 2, "and what it was hit with, by the gap that fits")
	sim.outcome = "evacuated"
	s.finish_expedition()
	check(s.echoes["won"]["3"] == was, "a fight that was not won changes nothing")
	var tried: Dictionary = {"sword": 50.0, "spear": 40.0, "axe": 30.0, "bow": 5.0, "staff": 20.0}
	var how: Dictionary = {"gap": "sword", "used": true, "tried": tried}
	var rng: DeterministicStream = DeterministicStream.derive(1, "ECHO", 1)
	same(Echo._elsewhere(how, rng), "bow", "used, the gap is shut and it is open where they tried least")
	how["used"] = false
	same(Echo._elsewhere(how, rng), "sword", "not used, it is still open")


func _days() -> void:
	var s: GameSession = _at()
	_beaten(s, s.heroes[1], "loose")
	var t: Dictionary = Echo.table()
	var first: int = int(s.echoes["won"]["3"]["day"])
	var began: Array[int] = []
	var had: bool = false
	var early: bool = false
	var long: int = 0
	for i: int in 90:
		s.clock.hours += 24
		Echo.dawn(s)
		var now: bool = not Echo.open(s).is_empty()
		if now and not had:
			began.append(s.clock.day())
			early = early or s.clock.day() - first < int(t["after"])
		if now:
			long = maxi(long, s.clock.day() - began[-1])
		had = now
	check(not began.is_empty() and not early, "it comes some days after, and not before: %s" % [began])
	var stretches: Dictionary = {}
	for d: int in began:
		stretches[d / int(t["season"])] = true
	same(stretches.size(), began.size(), "once a season")
	check(long < int(t["stands"]), "and goes again by itself")
	var a: GameSession = _at()
	_beaten(a, a.heroes[1], "loose")
	var b: GameSession = _again(a)
	for i: int in 30:
		for x: GameSession in [a, b]:
			x.clock.hours += 24
			Echo.dawn(x)
	same(str(a.echoes), str(b.echoes), "the same after a save")
	var old: Dictionary = a.to_dict()
	old.erase("echoes")
	check(GameSession.from_dict(old).echoes.is_empty(), "a save from before loads")


## Everything the door says, measured on the blow itself.
func _signs() -> void:
	var s: GameSession = _risen()
	s.echoes["open"]["gap"] = "staff"
	s.echoes["open"]["was"]["used"] = true
	var signs: Array[Array] = Echo.signs(s, 3)
	same(signs.size(), 5, "five signs at the door")
	var all: String = " ".join(signs.map(func(x: Array) -> String: return x[1]))
	check(not all.contains("{") and all.contains(s.heroes[1].given_name()) and all.contains("staff") and all.contains("in a wedge"), "with names in them", all)
	check(all.contains("%d%%" % roundi(100.0 - 100.0 * float(Echo.table()["knows"]))) and all.contains("%d%%" % roundi(100.0 * float(Echo.table()["presses"]) - 100.0)), "and the numbers of the fight")
	check(Echo.signs(s, 3, "night").is_empty() and Echo.signs(s, 2).is_empty(), "nowhere else")
	var sim: CombatSimulator = _up(s)
	var boss: CombatUnit = sim.the_boss()
	check(Echo.on(sim) and boss.label.begins_with("Echo of "), "it stands there: %s" % boss.label)
	same(Echo.gap(sim), "staff", "open where the sign says")
	near(Echo.knows(sim, _who(sim, s.heroes[1])), float(Echo.table()["knows"]), "it knows that hand")
	near(Echo.knows(sim, _who(sim, s.heroes[2])), 1.0, "and no other")
	sim.plan["formation"] = "wedge"
	near(Echo.presses(sim, boss), float(Echo.table()["presses"]), "it knows that order")
	sim.plan["formation"] = "line"
	near(Echo.presses(sim, boss), 1.0, "and no other, from the moment they change it")
	var hurt: Array[float] = []
	for h: HeroData in [s.heroes[1], s.heroes[2]]:
		var c: GameSession = _again(s)
		var u: CombatUnit = c.raid.units[s.heroes.find(h)]
		var from: Dictionary = {}
		for i: int in 2:                 # the same blow, once with the hand it knows and once without
			var d: GameSession = _again(c)
			if i == 1:
				d.raid.mind["echo"]["was"]["who_id"] = "nobody"
			d.raid.the_boss().guard = 0.0
			d.raid.the_boss().armor = 0.0
			var hp: float = d.raid.the_boss().hp
			d.raid._strike(d.raid.unit(u.uid), d.raid.the_boss(), 1.0)
			from[i] = hp - d.raid.the_boss().hp
		hurt.append(from[0] / from[1])
	near(hurt[0], float(Echo.table()["knows"]), "and the blow does as much less as it says", 0.02)
	near(hurt[1], 1.0, "and everybody else's as much as ever", 0.02)
	s = _risen()
	var gone: String = s.heroes[1].hero_id
	s.heroes.erase(s.heroes[1])
	check(s.hero(gone) == null and str(Echo.signs(s, 3)[1][1]).contains("not coming"), "whoever is gone is still looked for, and nobody is worse off for it")


func _prize() -> void:
	var s: GameSession = _risen()
	var twin: GameSession = _again(s)
	twin.echoes.erase("open")
	var got: Array[Dictionary] = []
	for x: GameSession in [s, twin]:
		var gems: int = x.citadel.gems
		_beaten(x, x.heroes[2], "line")
		got.append({"gems": x.citadel.gems - gems, "report": x.report})
	same(int(got[0]["gems"]) - int(got[1]["gems"]), int(Echo.prize(3)["gems"]), "the prize is what the door says")
	check(str(got[0]["report"]["echo"]["text"]).contains(s.heroes[2].given_name()) and not (got[1]["report"] as Dictionary).has("echo"), "and the report says who it was not watching", str(got[0]["report"].get("echo", {}).get("text", "")))
	check(Echo.open(s).is_empty() and s.echoes["won"]["3"]["who_id"] == s.heroes[2].hero_id and s.echoes["won"]["3"]["formation"] == "line", "it is gone, and the next one will know this fight")
	s = _risen()
	_up(s).outcome = "evacuated"
	s.finish_expedition()
	check(not Echo.open(s).is_empty() and not s.report.has("echo"), "come home without it, and it still stands there")


func _nowhere_else() -> void:
	var s: GameSession = _risen()
	s.start_expedition(2, ids(s), s.heroes[0].hero_id)
	check(not Echo.on(s.raid), "another floor has no echo")
	s = _risen()
	s.citadel.levels["tactics"] = 1
	s.start_mock(3, ids(s), s.heroes[0].hero_id)
	check(s.raid != null and not Echo.on(s.raid), "nor has a practice fight")


func _whole() -> void:
	var bad: Array[String] = []
	for n: int in 4:
		var f: int = [3, 5, 10, 3][n]
		var s: GameSession = _risen(["loose", "line", "column", "wedge"][n], f, 410 + n)
		_up(s, f)
		var back: GameSession = null
		while s.raid.outcome == "" and s.raid.ticks < FightRecord.LONGEST:
			s.raid.tick()
			if back != null:
				back.raid.tick()
			elif s.raid.ticks == 300:
				back = _again(s)
		if s.raid.outcome == "":
			bad.append("%d has no end" % n)
			continue
		if back != null and Rewatch.mark(back.raid) != Rewatch.mark(s.raid):
			bad.append("%d ends otherwise after a save" % n)
		s.finish_expedition()
		var again: CombatSimulator = Rewatch.open(s)
		while again != null and again.outcome == "" and again.ticks < FightRecord.LONGEST:
			again.tick()
		if again == null or not Rewatch.same(s, again):
			bad.append("%d is another fight when watched again" % n)
	check(bad.is_empty(), "four whole fights end, and the same after a save and when watched again", str(bad))
