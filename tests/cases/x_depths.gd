extends TestCase
## Floors 11 to 20: water, those who get up in it, venom that stays on the ground, and the two at the top.


func title() -> String:
	return "The Sunken Ruin"


func run() -> void:
	_floors()
	_water()
	_rises()
	_cold()
	_venom()
	_breath()
	_parts()
	_saved()
	_pages()
	_old_floors()
	finished = true


## A fight on a floor with nobody in it but the squad.
func field(floor_num: int = 11) -> CombatSimulator:
	var s: GameSession = raid(91, floor_num)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	sim.turn = {}
	for m: CombatUnit in sim.living(1):
		m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.pos = Vector2(1.2, 1.5 + u.uid * 0.8)
	return sim


func pool(sim: CombatSimulator) -> Vector2:
	return Vector2(sim.bp.water[0].x, sim.bp.water[0].y)


func dry(sim: CombatSimulator) -> Vector2:
	for x: int in range(2, int(sim.bp.size.x) - 1):
		var p: Vector2 = Vector2(x, sim.bp.size.y * 0.5)
		if not Depths.in_water(sim, p):
			return p
	return Vector2.ZERO


func _floors() -> void:
	var met: Dictionary = {}
	var fair: bool = true
	var own: bool = true
	var open: bool = true
	for root: int in 60:
		for f: int in range(11, 21):
			var b: FloorBlueprint = TowerGenerator.blueprint(root, f, "Standard")
			own = own and b.biome_type == "Sunken Ruin" and not b.water.is_empty()
			for w: Dictionary in b.enemy_squad_definitions:
				fair = fair and (w["units"] as Array).size() <= 6
				for u: Dictionary in w["units"]:
					met[u["kind"]] = true
			for w: Vector3 in b.water:           # there is always a dry way past
				open = open and w.z * 2.0 < b.size.y - 3.0
	check(own, "every floor from 11 to 20 is the Ruin, and has water in it")
	check(fair, "no more than six at once")
	check(open, "no pool is as wide as the hall")
	for kind: String in Tables.table("floors_1_20")["monsters"]:
		if Depths.lives_there(kind):
			check(met.has(kind), "%s is met down there" % kind)
			check(not Tables.table("floors_1_20")["monsters"][kind].has("mindless"), "%s has no word nobody reads" % kind)
	for f: int in range(11, 21):
		var row: Dictionary = Tables.table("floors_1_20")["floors"][str(f)]
		check(int(row["level"]) >= int(Tables.table("floors_1_20")["floors"][str(f - 1)]["level"]), "Floor %d asks no less than the one before" % f)
		check((Tables.table("codex")["tablets"] as Dictionary).has(str(f)) and not Trace.row(f).is_empty(), "Floor %d has its page and its trace" % f)
	for f: int in [15, 20]:
		var b: FloorBlueprint = TowerGenerator.blueprint(3, f, "Standard")
		check(b.mission_mode == "Boss" and b.boss_title != "" and TowerGenerator.weak_points(f).has(b.boss_weak_point), "Floor %d has a named boss with a weak point of its own" % f)
	same(TowerGenerator.stand_in("goblin", 12), "drowned", "whoever comes when time runs out belongs there")
	same(TowerGenerator.stand_in("goblin", 9), "goblin", "and on the Frontier it is still goblins")


func _water() -> void:
	var sim: CombatSimulator = field()
	var u: CombatUnit = sim.living(0)[0]
	u.pos = dry(sim)
	same(Depths.pace(sim, u), 1.0, "dry stone slows nobody")
	u.pos = pool(sim)
	u.hero.equipment.clear() if "equipment" in u.hero else null
	var light: float = Depths.pace(sim, u)
	check(light < 1.0 and light >= Depths.SLOWEST, "water slows people", str(light))
	var d: CombatUnit = sim._spawn("drake", pool(sim))
	same(Depths.pace(sim, d), 1.0, "but not what was born in it")
	var g: CombatUnit = sim._spawn("goblin", pool(sim))
	same(Depths.pace(sim, g), Depths.DEEP, "a goblin wades like anybody")
	sim.bought.append("basic_riding")
	same(Depths.pace(sim, u), 1.0, "a horse does not mind")


func _rises() -> void:
	var sim: CombatSimulator = field()
	var by: CombatUnit = sim.living(0)[0]
	var wet: CombatUnit = sim._spawn("drowned", pool(sim))
	wet.hp = 0.0
	sim._kill_monster(wet, by)
	check(not wet.dead and wet.hp > 0.0 and wet.ratio() < 0.4 and wet.stagger > 1.0, "the drowned get up if it is water they fall into")
	wet.hp = 0.0
	sim._kill_monster(wet, by)
	check(wet.dead, "once")
	var on_stone: CombatUnit = sim._spawn("drowned", dry(sim))
	on_stone.hp = 0.0
	sim._kill_monster(on_stone, by)
	check(on_stone.dead, "on dry stone they stay down")
	var beast: CombatUnit = sim._spawn("hatchling", pool(sim))
	beast.hp = 0.0
	sim._kill_monster(beast, by)
	check(beast.dead, "and a drake is only a drake")


func _cold() -> void:
	var sim: CombatSimulator = field()
	check(Depths.cold(sim._spawn("drowned", dry(sim))) and not Depths.cold(sim._spawn("drake", dry(sim))), "the drowned are not afraid of anything")
	var s: GameSession = raid(92, 11)
	s.hold_back(true)
	for m: CombatUnit in s.raid.living(1):
		m.hp = m.max_hp * 0.05
	for i: int in 200:
		s.raid.tick()
	check(not s.raid.units.any(func(u: CombatUnit) -> bool: return u.team == 1 and u.gone), "and none of them gives up or runs")


func _venom() -> void:
	var sim: CombatSimulator = field(12)
	check(Depths.venomous(sim) == false, "nobody left who spits")
	sim._spawn("spitter", Vector2(12, 6))
	check(Depths.venomous(sim), "one who does")
	same(sim.shop_use("antidote_craft"), "", "so the antidote is worth buying")
	var before: int = sim.bp.hazards.size()
	Depths.spill(sim, {"shape": "circle", "at": Vector2(10, 6), "spill": ["poison", 1.3, 1.0]})
	same(sim.bp.hazards.size(), before + 1, "what is spat stays on the ground")
	for i: int in ceili(1.1 / CombatSimulator.DT):
		Depths.tick(sim, CombatSimulator.DT)
	same(sim.bp.hazards.size(), before, "for a while")
	for i: int in 30:
		Depths.spill(sim, {"shape": "circle", "at": Vector2(5 + i * 0.5, 6), "spill": ["poison", 1.3, 9.0]})
	same(Depths.spills(sim).size(), Depths.MOST_SPILLS, "and never covers the whole floor")


func _breath() -> void:
	var sim: CombatSimulator = field(20)
	var dragon: CombatUnit = sim._spawn("black_dragon", Vector2(18, 8))
	var target: CombatUnit = sim.living(0)[0]
	target.pos = Vector2(11, 8)
	var foes: Array[CombatUnit] = [target]
	dragon.special_cd["breath"] = 0.0
	sim.time = 10.0                      # no boss does anything special in the first five seconds
	for k: String in ["slam", "charge", "roar", "call"]:
		dragon.special_cd[k] = 99.0
	for i: int in 400:
		if sim.telegraphs.any(func(t: Dictionary) -> bool: return t.get("breath", false)):
			break
		sim._think_monster(dragon, CombatSimulator.DT)
	var marked: Array = sim.telegraphs.filter(func(t: Dictionary) -> bool: return t.get("breath", false))
	same(marked.size(), 1, "he shows where he will breathe")
	if marked.is_empty():
		return
	check(float(marked[0]["left"]) > 1.2, "in time to step aside")
	var stood: Vector2 = dragon.pos
	marked[0]["at"] = dragon.pos
	marked[0]["left"] = 0.01
	var hp: float = target.hp
	var was: Vector2 = (target.pos - dragon.pos).normalized()
	marked[0]["dir"] = was
	sim._tick_telegraphs(CombatSimulator.DT)
	check(dragon.pos == stood, "it does not move him")
	check(target.hp < hp, "whoever stands in it burns")
	check(Depths.spills(sim).size() >= 2, "and the ground goes on burning")
	check(foes.size() == 1, "one was enough")


func _parts() -> void:
	for f: int in [15, 20]:
		var s: GameSession = raid(94, f)
		check(s.raid.the_boss() != null and s.raid.boss_parts.size() == 2, "Floor %d: two places worth aiming at" % f)
	check(float(MonsterFactory.row("brood_mother")["parts"][0]["effect"]["rain"]) == 0.0, "without her sac she spits nothing")


func _saved() -> void:
	for f: int in [12, 20]:
		var s: GameSession = raid(95, f)
		for i: int in 900:
			s.raid.tick()
		Depths.spill(s.raid, {"shape": "circle", "at": Vector2(9, 6), "spill": ["poison", 1.3, 5.0]})
		var again: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
		same(Depths.spills(again.raid).size(), Depths.spills(s.raid).size(), "Floor %d: a save keeps what is on the ground" % f)
		for i: int in 600:
			s.raid.tick()
			again.raid.tick()
		same(var_to_bytes(again.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "Floor %d: and the fight goes on the same" % f)


func _pages() -> void:
	var s: GameSession = account(68)
	for f: int in range(11, 20):
		s.traces[str(f)] = {"day": 1, "who": "x"}
	same(Trace.complete(s), [] as Array[String], "nine of ten do not explain it")
	s.traces["20"] = {"day": 1, "who": "x"}
	same(Trace.complete(s), ["last_ruin"] as Array[String], "ten do, and only about the Ruin")
	Codex.catch_up(s)
	check(s.codex.any(func(p: Dictionary) -> bool: return p["id"] == "trace:last_ruin") and s.codex.size() <= Codex.total(), "the Archive has a page for it")


## The Frontier is what it was: nothing above it may move what is below.
func _old_floors() -> void:
	var dry_: bool = true
	for f: int in range(1, 11):
		var b: FloorBlueprint = TowerGenerator.blueprint(7, f, "Standard")
		dry_ = dry_ and b.water.is_empty() and b.biome_type == "Goblin Frontier"
	check(dry_, "no water on Floors 1 to 10")
	var s: GameSession = account(70)
	s.floors_cleared = 20
	check(SideDoors.depth(s) <= (SideDoors.table()["might"] as Array).size(), "the weekday doors go no deeper than they were made for")
