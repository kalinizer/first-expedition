extends TestCase
## Floors 11 to 20: the drowned streets, where iron is heavy and a bell gets people up again, and the nest, where eggs hatch and spit stays.


func title() -> String:
	return "The lands above the Frontier"


func run() -> void:
	_where()
	_water()
	_bell()
	_eggs()
	_spit()
	_breath()
	_saved()
	_far()
	finished = true


## An empty field of that floor, with five plain people on the left.
func field(floor_num: int) -> CombatSimulator:
	var s: GameSession = account(311)
	calm(s)
	s.floors_cleared = floor_num - 1
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.dead = true
		m.gone = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.pos = Vector2(1.2, 1.5 + u.uid * 0.8)
	return sim


func _where() -> void:
	for row: Array in [[1, "Goblin Frontier"], [10, "Goblin Frontier"], [11, "The Drowned Streets"], [15, "The Drowned Streets"], [16, "The Nest"], [20, "The Nest"]]:
		same(TowerGenerator.blueprint(5, row[0], "Standard").biome_type, row[1], "Floor %d lies in %s" % row)
	var wet: bool = true
	for f: int in range(1, 21):
		wet = wet and (TowerGenerator.blueprint(5, f, "Standard").water > 0.0) == (f >= 11 and f <= 15)
	check(wet, "only the drowned streets stand in water")
	for f: int in range(11, 21):
		var b: FloorBlueprint = TowerGenerator.blueprint(5, f, "Standard")
		check((Tables.table("arena_looks")["looks"] as Dictionary).has(ArenaLooks.name_for(b)) and ArenaLooks.name_for(b) != "road", "Floor %d has a look of its own land" % f, ArenaLooks.name_for(b))
	var bosses: Array = [15, 20].map(func(f: int) -> String: return TowerGenerator.blueprint(5, f, "Standard").mission_mode)
	same(str(bosses), str(["Boss", "Boss"]), "somebody waits on 15 and on 20")


func _water() -> void:
	var sim: CombatSimulator = field(11)
	var u: CombatUnit = sim.living(0)[0]
	var spot: Vector2 = Vector2(10.0, 11.5)
	sim.bp.mud.clear()
	sim.bp.dry.assign([Vector3(20.0, 6.0, 2.0)])
	u.pos = spot
	u.armor = 0.0
	var light: float = Lands.wading(sim, u)
	u.armor = 8.0
	var heavy: float = Lands.wading(sim, u)
	check(light < 1.0 and heavy < light - 0.1, "everybody wades, and iron wades slower", "%.2f, %.2f" % [light, heavy])
	u.armor = 60.0
	check(Lands.wading(sim, u) >= float(Lands.table()["water"]["least"]), "but nobody is stuck")
	u.pos = Vector2(20.0, 6.0)
	same(Lands.wading(sim, u), 1.0, "a slab that stands out of it is dry")
	same(Lands.wading(sim, sim._spawn("drowned", spot)), 1.0, "and the drowned do not mind")
	check(Lands.wading(sim, sim._spawn("shellspear", spot)) < 1.0, "other enemies do")
	u.armor = 0.0
	u.pos = spot
	u.special_cd.clear()
	sim._walk(u, spot + Vector2(6, 0), 0.1, 1.0)
	var wet: float = u.pos.distance_to(spot)
	sim.bp.water = 0.0
	u.pos = spot
	sim._walk(u, spot + Vector2(6, 0), 0.1, 1.0)
	check(wet < u.pos.distance_to(spot), "it shows in how far a step goes")


func _bell() -> void:
	var sim: CombatSimulator = field(12)
	var by: CombatUnit = sim.living(0)[0]
	var ringer: CombatUnit = sim._spawn("ringer", Vector2(20, 6))
	var near: CombatUnit = sim._spawn("drowned", Vector2(18, 6))
	var other: CombatUnit = sim._spawn("hatchling", Vector2(19, 6))
	sim._kill_monster(near, by)
	sim._kill_monster(other, by)
	check(not Lands.rings(sim, ringer), "not at once: the first time takes a while")
	ringer.special_cd["bell"] = 0.0
	check(Lands.rings(sim, ringer) and near.active(), "the bell gets a drowned one up again")
	check(near.ratio() > 0.3 and near.ratio() < 0.6, "with half of what they had", "%.2f" % near.ratio())
	check(other.dead, "and nobody who did not drown here")
	sim._kill_monster(near, by)
	ringer.special_cd["bell"] = 0.0
	check(not Lands.rings(sim, ringer) and near.dead, "nobody gets up twice")
	var last: CombatUnit = sim._spawn("drowned", Vector2(18, 7))
	sim._kill_monster(last, by)
	sim._kill_monster(ringer, by)
	for i: int in 400:
		sim.tick()
	check(last.dead, "and without a ringer they stay down")


func _eggs() -> void:
	var sim: CombatSimulator = field(16)
	for u: CombatUnit in sim.living(0):
		u.special_cd["pinned"] = 999.0
	var egg: CombatUnit = sim._spawn("egg", Vector2(24, 6))
	var broken: CombatUnit = sim._spawn("egg", Vector2(26, 6))
	sim._kill_monster(broken, sim.living(0)[0])
	var before: Vector2 = egg.pos
	Lands.tick(sim, 0.05)
	check(egg.active() and egg.pos == before, "an egg lies there")
	egg.special_cd["hatch"] = 0.0
	broken.special_cd["hatch"] = 0.0
	Lands.tick(sim, 0.05)
	var young: Array = sim.living(1).filter(func(m: CombatUnit) -> bool: return m.kind == "hatchling")
	check(egg.dead and egg.gone, "until it is not an egg any more")
	same(young.size(), 1, "one comes out of it, and nothing out of a broken one")
	check(sim._spawn("egg", Vector2(20, 6)).special_cd["hatch"] >= 20.0, "there is time to get there first")
	var laid: bool = true
	for root: int in 20:
		for f: int in [16, 17, 19, 20]:
			var eggs: int = 0
			for w: Dictionary in TowerGenerator.blueprint(root, f, "Standard").enemy_squad_definitions:
				for one: Dictionary in w["units"]:
					eggs += int(one["kind"] == "egg")
			laid = laid and eggs >= 1
	check(laid, "every account finds some on 16, 17, 19 and 20")


func _spit() -> void:
	var sim: CombatSimulator = field(17)
	var foes: Array[CombatUnit] = sim.living(0)
	for u: CombatUnit in foes:
		u.special_cd["pinned"] = 999.0
	var m: CombatUnit = sim._spawn("spitter", foes[0].pos + Vector2(5, 0))
	check(sim._heavy(m, foes[0], foes), "a spitting drake takes aim")
	var had: int = sim.bp.hazards.size()
	for i: int in 40:
		sim._tick_telegraphs(0.05)
	same(sim.bp.hazards.size(), had + 1, "and what it spits stays on the ground")
	var pool: Dictionary = sim.bp.hazards[-1]
	var hp: float = foes[0].hp
	foes[0].pos = pool["pos"]
	foes[0].special_cd["scald"] = 0.0
	sim._tick_hazards(0.05)
	check(foes[0].hp < hp, "where it hurts whoever stands in it")
	Lands.tick(sim, 60.0)
	same(sim.bp.hazards.size(), had, "until it dries")
	for i: int in 30:
		Lands._pool(sim, Vector2(10, 6), {"radius": 1.0, "lasts": 9.0})
	check(sim.bp.hazards.size() - had <= int(Lands.table()["pools"]["most"]), "the floor never fills up with it")


func _breath() -> void:
	var sim: CombatSimulator = field(20)
	var she: CombatUnit = sim._spawn("dragon", Vector2(20, 8))
	same(sim.boss_parts.size(), 2, "she has two places to break")
	var foes: Array[CombatUnit] = sim.living(0)
	sim.time = 10.0
	she.cooldown = 0.0
	she.special_cd["roar"] = 99.0
	she.special_cd["call"] = 99.0
	check(sim._boss_special(she, foes) and sim.telegraphs[-1]["shape"] == "line", "she breathes along a line")
	for u: CombatUnit in foes:
		u.pos = Vector2(1, 1)
	for i: int in 60:
		sim._tick_telegraphs(0.05)
	check(she.pos.distance_to(Vector2(20, 8)) < 0.1, "from where she stands")
	same(Lands.pools(sim).size(), 3, "and leaves three patches of it behind")
	var whole: float = sim.part_factor("charge")
	sim._break_part(she, sim.boss_parts[0], foes[0])
	check(sim.part_factor("charge") < whole, "less, once her spit sac is broken")


func _saved() -> void:
	var s: GameSession = account(312)
	calm(s)
	s.floors_cleared = 18
	for h: HeroData in s.heroes:
		raise_to(h, 20)
	s.start_expedition(19, ids(s), s.heroes[0].hero_id)
	for i: int in 500:
		s.raid.tick()
	Lands._pool(s.raid, Vector2(12, 6), {"radius": 1.3, "lasts": 30.0})
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(Lands.pools(twin.raid).size(), Lands.pools(s.raid).size(), "the patches are in a save")
	for i: int in 700:
		s.raid.tick()
		twin.raid.tick()
	same(str(twin.raid.to_dict()).hash(), str(s.raid.to_dict()).hash(), "and the fight goes on from it to the same last number")


## A page to find, a page of its own on the map, and a way for somebody who stood on Floor 10 before there was an 11.
func _far() -> void:
	var s: GameSession = account(313)
	s.floors_cleared = 10
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	twin.recover_all() if twin.has_method("recover_all") else calm(twin)
	check(twin.start_expedition(11, ids(twin), twin.heroes[0].hero_id)["ok"], "an account that had seen everything goes on to Floor 11")
