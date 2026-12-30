extends TestCase
## What the truth of a world does to the Tower. See core/tower/Keepers.gd.


func title() -> String:
	return "The truth of a world is met in the Tower"


func run() -> void:
	_plan()
	_marks()
	_fight()
	_worth()
	finished = true


func _plan() -> void:
	var sets: Dictionary = {}
	for i: int in 60:
		var w: Dictionary = OneWorld.generate(700 + i)
		var p: Dictionary = Keepers.plan(700 + i, w)
		if i == 0:
			check(var_to_bytes(p) == var_to_bytes(Keepers.plan(700, OneWorld.generate(700))), "the same seed has the same keepers")
			print("      ", p)
		if p.size() != 9 or p.keys().any(func(f: int) -> bool: return Tables.table("floors_1_20")["floors"][str(f)]["mode"] == "Boss"):
			check(false, "three in every ten floors, never beside a boss", str(p))
		sets[str(p)] = true
	same(sets.size(), 60, "60 worlds, 60 sets of keepers")


func _marks() -> void:
	same(Keepers.marks().size(), (Tables.table("one_world")["ends"] as Dictionary).size(), "every end has its mark")
	var seen: int = 0
	var moved: bool = false
	for i: int in 20:
		for f: int in [4, 8, 13, 23]:
			var plain: FloorBlueprint = TowerGenerator.blueprint(800 + i, f, "Standard")
			var own: FloorBlueprint = TowerGenerator.blueprint(800 + i, f, "Standard", false, "", true)
			for w: int in plain.enemy_squad_definitions.size():
				for u: int in plain.enemy_squad_definitions[w]["units"].size():
					var a: Dictionary = plain.enemy_squad_definitions[w]["units"][u]
					var b: Dictionary = own.enemy_squad_definitions[w]["units"][u]
					moved = moved or a["kind"] != b["kind"] or a["at"] != b["at"] or a.has("elite") != b.has("elite")
					seen += int(str(b.get("elite", "")).begins_with("mark_"))
	check(seen > 10 and not moved, "%d elites carry it, and nobody stands anywhere else for it" % seen)


## An account with somebody on a floor, up to the door.
func _account(seed_value: int, floor_num: int, level: int) -> GameSession:
	var s: GameSession = GameSession.create(seed_value, "Standard", true)
	s.tower_air = true
	s.citadel.gold = 50000
	for i: int in 5:
		s.summon("normal")
	calm(s)
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		raise_to(h, level)
	return s


func _first(seed_value: int) -> int:
	var all: Array = Keepers.plan(seed_value, OneWorld.generate(seed_value)).keys()
	all.sort()
	return all[0]


func _fight() -> void:
	var f: int = _first(61)
	var s: GameSession = _account(61, f, 20)
	check(Keepers.line(s, f, "") != "" and not Keepers.line(s, f, "").contains("{"), "the door says who stands there: " + Keepers.line(s, f, ""))
	var r: Dictionary = s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	check(r["ok"] and not s.raid.keeper.is_empty(), "somebody is waiting on Floor %d" % f)
	for i: int in 200:
		s.raid.tick()
	s = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
	var uid: int = int(s.raid.keeper["uid"])
	check(uid >= 0 and s.raid.unit(uid).label == str(s.raid.keeper["name"]), "they came, by name, also after a save")
	same(s.raid.outcome, "clear", "and the squad won")
	s.finish_expedition()
	check(Keepers.kept(s).has(str(f)) and not str(Keepers.kept(s)[str(f)]["text"]).contains("{"), "their page is here: " + str(Keepers.kept(s).get(str(f), {}).get("text", "")))
	check(Keepers.on(s, f).is_empty(), "and nobody stands there again")
	var sim: CombatSimulator = Rewatch.open(s)
	while sim.outcome == "" and sim.ticks < 9000:
		sim.tick()
	check(Rewatch.same(s, sim), "the fight comes out the same when it is watched again")
	var other: int = (Saga.of(s)["keepers"] as Dictionary).keys().filter(func(x: int) -> bool: return x != f)[0]
	check(not Keepers.on(s, other).is_empty(), "the others still stand")
	var ends: Array = Saga.of(s)["stories"]["main"]["ends"]
	var aloud: int = range(3).filter(func(n: int) -> bool: return ends[n].get("aloud", false))[0]
	s.saga["main"] = {"at": 5, "chose": (aloud + 1) % 3}
	check(not Keepers.on(s, other).is_empty(), "also when the truth was kept quiet")
	s.saga["main"]["chose"] = aloud
	check(Keepers.on(s, other).is_empty(), "but not once it has been said aloud")
	s.one_world = false
	s.saga = {}
	check(Keepers.on(s, other).is_empty(), "an older account has none")


## The same squads against the same floors, with and without.
func _worth() -> void:
	var won: Array[int] = [0, 0]
	var dead: Array[int] = [0, 0]
	var many: int = 24
	for i: int in many:
		var f: int = _first(3000 + i)
		for with: int in 2:
			var s: GameSession = _account(3000 + i, f, 3 + f)
			s.start_expedition(f, ids(s), s.heroes[0].hero_id)
			if with == 0:
				s.raid.keeper = {}
			while s.raid.outcome == "" and s.raid.ticks < 9000:
				s.raid.tick()
			won[with] += int(s.raid.outcome == "clear")
			dead[with] += s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead).size()
	check(absi(won[0] - won[1]) <= 5, "a keeper does not decide a floor: %d of %d won without, %d with; %d and %d dead" % [won[0], many, won[1], dead[0], dead[1]])
