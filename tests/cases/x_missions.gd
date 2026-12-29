extends TestCase
## Siege and Escort on cleared floors, and carpenters in the middle of a fight.


func title() -> String:
	return "Missions on cleared floors"


func run() -> void:
	_offered()
	_same_floor()
	_wagon()
	_stone_lost()
	_waves()
	_carpenter()
	_saved()
	_paid()
	finished = true


static func gone_back(seed_value: int, floor_num: int, mission: String, wood: int = 0) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.floors_cleared = 2
	for h: HeroData in s.heroes:
		h.artisan_aptitudes["carpentry"] = 0
	s.heroes[0].artisan_aptitudes["carpentry"] = wood
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id, {}, [] as Array[String], mission)
	return s


static func to_end(s: GameSession) -> void:
	while s.raid.outcome == "" and s.raid.ticks < 14000:
		s.raid.tick()


## Takes the monsters out of it and keeps them out.
static func quiet_field(sim: CombatSimulator) -> void:
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.dead = true


func _offered() -> void:
	var s: GameSession = account(41)
	calm(s)
	same(s.mission_open(1), "", "a floor nobody has cleared offers only itself")
	check(not s.start_expedition(1, ids(s), "", {}, [] as Array[String], "escort")["ok"], "and no mission can be started there")
	s.floors_cleared = 2
	same([s.mission_open(1), s.mission_open(2), s.mission_open(3)], ["escort", "siege", ""], "Floor 1 has a wagon, Floor 2 a stone, the boss only himself")
	check(not s.start_expedition(1, ids(s), "", {}, [] as Array[String], "siege")["ok"], "the stone is not on Floor 1")
	check(s.start_expedition(1, ids(s), "")["ok"] and s.raid.ward().is_empty(), "a plain patrol is still there")


func _same_floor() -> void:
	var plain: FloorBlueprint = TowerGenerator.blueprint(77, 2, "Standard", true)
	TowerGenerator.blueprint(77, 2, "Standard", true, "siege")
	same(var_to_bytes(TowerGenerator.blueprint(77, 2, "Standard", true).enemy_squad_definitions), var_to_bytes(plain.enemy_squad_definitions), "a mission does not change the floor it is on")
	var a: FloorBlueprint = TowerGenerator.blueprint(77, 2, "Standard", true, "siege")
	same(var_to_bytes(a.enemy_squad_definitions), var_to_bytes(TowerGenerator.blueprint(77, 2, "Standard", true, "siege").enemy_squad_definitions), "one account always meets the same siege")
	same([a.enemy_squad_definitions.size(), a.time_limit_sec, TowerGenerator.blueprint(77, 1, "Standard", true, "escort").time_limit_sec], [4, 240.0, 210.0], "four waves in four minutes, and three and a half for the wagon")


func _wagon() -> void:
	var sim: CombatSimulator = gone_back(42, 1, "escort").raid
	quiet_field(sim)
	var from: float = (sim.ward()["pos"] as Vector2).x
	for u: CombatUnit in sim.living(0):
		u.pos = Vector2(20, 6.5)
		u.stagger = 99.0
	for i: int in 40:
		sim.tick()
	same((sim.ward()["pos"] as Vector2).x, from, "the wagon stands while nobody is beside it")
	sim.unit(0).pos = Vector2(from + 2.0, 6.5)
	for i: int in 40:
		sim.tick()
	near((sim.ward()["pos"] as Vector2).x, from + 1.5, "and rolls when somebody is", 0.05)
	check(sim.outcome == "", "an empty road is not the end of it")
	for u: CombatUnit in sim.living(0):
		u.stagger = 0.0
	for i: int in 2400:
		sim.tick()
	check(sim.outcome == "clear" and sim.ward_home(), "it is over when the wagon is through", "x %.1f" % (sim.ward()["pos"] as Vector2).x)


func _stone_lost() -> void:
	var s: GameSession = gone_back(43, 2, "siege")
	var sim: CombatSimulator = s.raid
	var before: float = sim.unit(0).hero.stress
	var energy: float = sim.ctl.ce
	sim._hit_structure(int(sim.ward()["id"]), 1.0e6)
	check(sim.ctl.evac_called and sim.ctl.portal_left > 0.0 and sim.ctl.ce == energy, "a broken stone opens the way home, for nothing")
	check(sim.unit(0).hero.stress > before + CombatSimulator.WARD_GRIEF * 0.5, "and everybody feels it, the composed ones less")
	quiet_field(sim)
	to_end(s)
	same(sim.outcome, "evacuated", "that is not a victory, even with nobody left to fight")
	var r: Dictionary = s.finish_expedition()["report"]
	check(not r["held"] and int(r["renown"]) == 0 and (r["gains"] as Dictionary).is_empty(), "nothing is paid and nobody hears of it")


func _waves() -> void:
	var s: GameSession = gone_back(44, 2, "siege")
	var sim: CombatSimulator = s.raid
	same(sim.structures.map(func(b: Dictionary) -> String: return b["kind"]), ["crystal", "barricade", "barricade"], "a stone and two barricades")
	for m: CombatUnit in sim.living(1):
		m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hp = u.max_hp * 0.4
	for i: int in 50:
		sim.tick()
	check(sim.next_wave == 2 and sim.unit(0).ratio() > 0.65, "the stone gives a little back before the next wave", "%.2f" % sim.unit(0).ratio())
	var m: CombatUnit = sim.living(1)[0]
	for o: CombatUnit in sim.units:
		if o.team == 0:
			o.pos = Vector2(1.2, 1.2)
			o.stagger = 99.0
		elif o != m:
			o.dead = true
	sim.structures[1]["hp"] = 0.0
	sim.structures[2]["hp"] = 0.0
	m.pos = Vector2(7.5, 6.5)
	for i: int in 100:
		sim.tick()
	check(float(sim.ward()["hp"]) < float(sim.ward()["max_hp"]), "a goblin with nobody in its face goes for the stone")


func _carpenter() -> void:
	for wood: int in [0, 80]:
		var sim: CombatSimulator = gone_back(45, 2, "siege", wood).raid
		quiet_field(sim)
		sim.next_wave = 1                # more to come, so nobody goes home
		sim.quiet = -99.0
		for b: Dictionary in sim.structures:
			b["hp"] = float(b["max_hp"]) * 0.5
		sim.structures[2]["hp"] = 0.0
		for i: int in 700:
			sim.tick()
		var mended: bool = float(sim.structures[1]["hp"]) > float(sim.structures[1]["max_hp"]) * 0.9
		check(mended == (wood > 0), "a barricade is mended by a carpenter" if wood > 0 else "and by nobody else", "%.0f" % sim.structures[1]["hp"])
		if wood > 0:
			same([float(sim.structures[2]["hp"]), float(sim.structures[0]["hp"])], [0.0, float(sim.structures[0]["max_hp"]) * 0.5], "not one that has fallen, and not the stone")
			same(sim.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "mended").size(), 1, "the debrief hears of it once")


func _saved() -> void:
	for row: Array in [[1, "escort"], [2, "siege"]]:
		var s: GameSession = gone_back(46, row[0], row[1], 80)
		for i: int in 500:
			s.raid.tick()
		var t: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
		same(t.raid.bp.mission, row[1], "a saved %s is still one" % row[1])
		to_end(s)
		to_end(t)
		same(var_to_bytes(t.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "and ends the same way to the last number")


func _paid() -> void:
	var gold: Dictionary = {}
	for mission: String in ["", "escort"]:
		var s: GameSession = gone_back(47, 1, mission)
		quiet_field(s.raid)
		to_end(s)
		var r: Dictionary = s.finish_expedition()["report"]
		gold[mission] = int(r["gains"]["gold"])
		if mission != "":
			check(r["held"] and int(r["renown"]) == 25 and str(r["mission_line"]) != "", "bringing them through is spoken of")
			same(s.patrols_today, 1, "and counts as one of the day's patrols")
	near(float(gold["escort"]), gold[""] * 1.5, "the wagon pays half as much again", 2.0)
