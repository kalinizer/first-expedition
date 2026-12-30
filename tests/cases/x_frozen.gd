extends TestCase
## Floors 21 to 30: the white road, where snow comes in gusts and the fires are what keeps people alive, and the Frozen Bastion,
## where iron holds on the ice. What each of the fourteen who live there does that nobody below them does.


func title() -> String:
	return "The Frozen Bastion"


func run() -> void:
	_where()
	_old()
	_cold()
	_fire()
	_food()
	_gust()
	_ice()
	_wolves_and_moths()
	_worm()
	_lamp()
	_statue()
	_guard_and_mason()
	_belly()
	_hart()
	_castellan()
	_saved()
	finished = true


## An empty field of that floor, with five plain people on the left.
func field(floor_num: int) -> CombatSimulator:
	var s: GameSession = account(321)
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


func _wait(sim: CombatSimulator, seconds: float) -> void:
	for i: int in roundi(seconds / 0.05):
		Winter.tick(sim, 0.05)


func _where() -> void:
	for row: Array in [[21, "The White Road"], [25, "The White Road"], [26, "The Frozen Bastion"], [30, "The Frozen Bastion"]]:
		same(TowerGenerator.blueprint(5, row[0], "Standard").biome_type, row[1], "Floor %d lies in %s" % row)
	var kinds: Dictionary = {}
	for f: int in range(21, 31):
		var b: FloorBlueprint = TowerGenerator.blueprint(5, f, "Standard")
		check((Tables.table("arena_looks")["looks"] as Dictionary).has(ArenaLooks.name_for(b)) and ArenaLooks.name_for(b) != "road", "Floor %d has a look of its own land" % f, ArenaLooks.name_for(b))
		check(b.hearths.size() >= 3, "and Floor %d has fires" % f, str(b.hearths.size()))
		same(b.ice.is_empty(), f <= 25, "ice only inside the Bastion")
		same(float(b.winter.get("blow", 0.0)) > 0.0, f <= 25, "and snow only outside it")
		for root: int in 12:
			for w: Dictionary in TowerGenerator.blueprint(root, f, "Standard").enemy_squad_definitions:
				for one: Dictionary in w["units"]:
					kinds[one["kind"]] = true
	same(kinds.size(), 14, "twelve kinds and two bosses, and nobody from below")
	same(str([25, 30].map(func(f: int) -> String: return TowerGenerator.blueprint(5, f, "Standard").mission_mode)), str(["Boss", "Boss"]), "somebody waits on 25 and on 30")


func _old() -> void:
	var warm: bool = true
	for f: int in range(1, 21):
		var b: FloorBlueprint = TowerGenerator.blueprint(5, f, "Standard")
		warm = warm and b.winter.is_empty() and b.hearths.is_empty() and b.ice.is_empty()
	check(warm, "nothing below Floor 21 is cold")
	var sim: CombatSimulator = field(16)
	check(sim.winter.is_empty() and Winter.food_line(GameState.session if GameState.session != null else account(3), 16, 5).is_empty(), "and nobody there is told about it")


func _cold() -> void:
	var sim: CombatSimulator = field(21)
	var u: CombatUnit = sim.living(0)[0]
	var hand: String = u.hero.weapon["kind"]
	for a: CombatUnit in sim.living(0):
		a.hero.weapon["kind"] = "sword"
	u.pos = Vector2(12.5, 11.0)
	var top: float = sim.wind_top(u)
	_wait(sim, 10.0)
	check(u.cold > 5.0, "away from a fire people get cold", "%.1f" % u.cold)
	check(sim.wind_top(u) < top, "and have less breath")
	u.cold = 100.0
	u.special_cd.clear()
	var hp: float = u.hp
	Winter.tick(sim, 0.05)
	check(u.hp < hp and u.tag == Winter.FREEZING, "freezing takes health, and says so")
	var bare: float = Winter.bite(sim, u)
	sim.living(0)[1].pos = u.pos + Vector2(1, 0)
	sim.living(0)[1].hero.weapon["kind"] = "staff"
	check(Winter.bite(sim, u) < bare * 0.6, "beside somebody who carries fire it comes slower")
	sim.living(0)[1].hero.weapon["kind"] = "sword"
	u.pos = sim.bp.hearths[0] + Vector2(1.0, 0)
	same(Winter.bite(sim, u), 0.0, "and by a hearth not at all")
	_wait(sim, 6.0)
	check(u.cold < 30.0, "where they thaw", "%.1f" % u.cold)
	u.hero.weapon["kind"] = hand


func _fire() -> void:
	var sim: CombatSimulator = field(21)
	var u: CombatUnit = sim.living(0)[0]
	for a: CombatUnit in sim.living(0):
		a.hero.weapon["kind"] = "sword"
	var f: Dictionary = sim.winter["fires"][0]
	Winter.snuff(sim, f)
	u.pos = f["at"] + Vector2(1.0, 0)
	check(Winter.bite(sim, u) > 0.0, "a dead hearth warms nobody")
	_wait(sim, float(Winter.table()["relight"]) + 0.2)
	check(f["lit"], "whoever stands by it gets it going again")
	Winter.snuff(sim, f)
	var m: CombatUnit = sim._spawn("icemoth", u.pos + Vector2(1, 0))
	_wait(sim, 4.0)
	check(not f["lit"], "not with an enemy at their throat")
	sim._kill_monster(m, u)
	u.hero.weapon["kind"] = "staff"
	u.pos = f["at"] + Vector2(4.0, 0)
	u.special_cd.clear()
	check(Winter.warms_up(sim, u, [], 0.05) and f["lit"], "somebody with a staff lights it from where they stand")
	u.hero.weapon["kind"] = "sword"
	u.cold = 60.0
	u.pos = f["at"] - Vector2(5.5, 0)              # on the side away from the next fire
	var before: float = u.pos.distance_to(f["at"])
	check(Winter.warms_up(sim, u, [], 0.1) and u.pos.distance_to(f["at"]) < before, "and nobody has to be told to go to a fire")


func _food() -> void:
	var s: GameSession = account(322)
	calm(s)
	s.floors_cleared = 20
	var h: HeroData = s.heroes[0]
	s.citadel.rations = 0.0
	var line: Array = Winter.food_line(s, 21, 5)
	check(line.size() == 2 and line[1], "the page says when nobody gets hot food", str(line))
	check(Winter.parts(s, h, s.heroes, 21).all(func(p: Dictionary) -> bool: return not str(p["text"]).begins_with("Hot food")), "and then nobody has any")
	s.citadel.rations = 200.0
	if s.citadel.built("mess"):
		check(not Winter.food_line(s, 21, 5)[1], "with a full larder the kitchen sends some")
		var had: float = s.citadel.rations
		s.start_expedition(21, ids(s), h.hero_id)
		same(roundi(had - s.citadel.rations), int(Winter.table()["meal"]["each"]) * s.raid.living(0).size(), "which is taken out of it once")
		check(float(s.raid.living(0)[0].sway.get("warm", 0.0)) >= 0.3, "and they carry it with them")


func _gust() -> void:
	var sim: CombatSimulator = field(21)
	var archer: CombatUnit = sim._spawn("whitebow", Vector2(13, 11))
	var far: float = archer.reach
	var u: CombatUnit = sim.living(0)[0]
	u.hero.weapon["kind"] = "bow"
	u.style = "ranged"
	u.pos = Vector2(12.5, 11.0)
	Winter.tick(sim, 0.05)
	var clear: float = u.reach
	check(not Winter.blowing(sim), "it starts clear")
	sim.time = float(sim.bp.winter["calm"]) + 1.0
	Winter.tick(sim, 0.05)
	check(Winter.blowing(sim) and u.reach <= float(Winter.table()["sight"]) and u.reach < clear, "in a gust people shoot no further than they see", "%.1f, %.1f" % [clear, u.reach])
	same(archer.reach, far, "the white archers were born in it")
	u.pos = sim.bp.hearths[1]
	Winter.tick(sim, 0.05)
	same(u.reach, clear, "and by a fire one sees as far as ever")
	sim.time = float(sim.bp.winter["calm"]) + float(sim.bp.winter["blow"]) + 1.0
	Winter.tick(sim, 0.05)
	check(not Winter.blowing(sim), "it passes")
	sim._spawn("windcaller", Vector2(20, 6))
	Winter.tick(sim, 0.05)
	check(Winter.blowing(sim), "but not while a wind-caller stands")


func _ice() -> void:
	var sim: CombatSimulator = field(26)
	var u: CombatUnit = sim.living(0)[0]
	var m: CombatUnit = sim._spawn("frosttusk", Vector2(12, 6))
	var on: Vector2 = sim.winter["ice"][0]["at"]
	var slid: Array = []
	for iron: float in [0.0, 60.0]:
		u.armor = iron
		if iron > 0.0:
			u.hero.visual["body"] = "body_plate"
		u.pos = on
		m.pos = on + Vector2(1.5, 0)
		slid.append(Winter.grip(u))
	same(Winter.grip(m), 1.0, "those who live here do not slip")
	var before: Vector2 = u.pos
	Winter.slips(sim, u, m, 1.0)
	check(u.pos.x <= before.x and float(slid[0]) <= 1.0, "a blow on ice pushes")
	m.pos = Vector2(30, 1)
	u.pos = Vector2(1.2, 1.2)
	before = u.pos
	Winter.slips(sim, u, m, 1.0)
	same(u.pos, before, "and on dry stone it does not")
	var n: int = sim.winter["ice"].size()
	for i: int in 30:
		Winter.freeze(sim, Vector2(10, 6), 1.5)
	check(sim.winter["ice"].size() <= int(Winter.table()["ice_most"]), "the floor never freezes over", str(n))
	u.pos = Vector2(10, 6)
	for i: int in 40:
		Winter.burns(sim, u)
	check(not Winter.on_ice(sim, u.pos), "and fire opens it")


func _wolves_and_moths() -> void:
	var sim: CombatSimulator = field(21)
	var foes: Array[CombatUnit] = sim.living(0)
	for i: int in foes.size():
		foes[i].pos = Vector2(8.0 + (i % 2) * 0.8, 5.0 + i * 0.7)
	var wolf: CombatUnit = sim._spawn("rimewolf", Vector2(14, 6.5))
	check(Winter.acts(sim, wolf, foes, 0.05) and wolf.tag == Winter.WAITS, "a rime wolf goes round while it is clear")
	sim.winter["blowing"] = true
	check(not Winter.acts(sim, wolf, foes, 0.05), "and comes in with the snow")
	sim.winter["blowing"] = false
	var moth: CombatUnit = sim._spawn("icemoth", sim.bp.hearths[1] + Vector2(0.4, 0))
	for i: int in 60:
		Winter.acts(sim, moth, foes, 0.05)
	check(not sim.winter["fires"][1]["lit"], "a lamp-moth puts a fire out")


func _worm() -> void:
	var sim: CombatSimulator = field(23)
	var foes: Array[CombatUnit] = sim.living(0)
	var worm: CombatUnit = sim._spawn("driftworm", Vector2(14, 6))
	check(worm.hidden and not sim.in_sight().has(worm), "a drift worm is under the snow")
	var hp: float = worm.hp
	sim._strike(foes[0], worm, 1.0)
	same(worm.hp, hp, "where no blow finds it")
	worm.special_cd["under"] = 0.0
	worm.pos = foes[0].pos
	Winter.acts(sim, worm, foes, 0.05)
	check(not worm.hidden and sim.telegraphs[-1]["shape"] == "circle", "it comes up under somebody, and the ground says so first")
	worm.special_cd["up"] = 0.0
	Winter.acts(sim, worm, foes, 0.05)
	check(worm.hidden, "and goes down again")


func _lamp() -> void:
	var sim: CombatSimulator = field(22)
	var u: CombatUnit = sim.living(0)[0]
	for f: Dictionary in sim.winter["fires"]:
		f["lit"] = false
	sim.winter["fires"].clear()
	u.pos = Vector2(12, 6)
	u.cold = 95.0
	u.style = "ranged"
	var lamp: CombatUnit = sim._spawn("lamplighter", Vector2(17, 6))
	var foes: Array[CombatUnit] = [lamp]
	check(Winter.warms_up(sim, u, foes, 0.05) and u.pos.x > 12.0, "somebody cold goes to a false lamp")
	u.pos = lamp.pos - Vector2(1.5, 0)
	check(not Winter.warms_up(sim, u, foes, 0.05) and u.tag == Winter.FOOLED, "and finds out")
	u.pos = Vector2(12, 6)
	check(not Winter.warms_up(sim, u, foes, 0.05), "once")


func _statue() -> void:
	var sim: CombatSimulator = field(28)
	var foes: Array[CombatUnit] = sim.living(0)
	var it: CombatUnit = sim._spawn("hallstatue", Vector2(5, 3))
	for u: CombatUnit in foes:
		u.facing = Vector2.LEFT
	foes[0].pos = Vector2(2, 3)
	foes[0].facing = Vector2.RIGHT
	check(Winter.acts(sim, it, foes, 0.05) and it.tag == Winter.WATCHED, "a statue stands still while somebody looks at it")
	foes[0].facing = Vector2.LEFT
	check(not Winter.acts(sim, it, foes, 0.05), "and moves when nobody does")


func _guard_and_mason() -> void:
	var sim: CombatSimulator = field(26)
	var foes: Array[CombatUnit] = sim.living(0)
	var a: CombatUnit = sim._spawn("rimeguard", Vector2(12, 6))
	var b: CombatUnit = sim._spawn("rimeguard", Vector2(13, 7))
	a.guard = a.guard_max * 0.3
	Winter.tick(sim, 1.0)
	check(a.guard > a.guard_max * 0.3, "side by side their ice grows back")
	a.guard = a.guard_max * 0.3
	a.special_cd["burnt"] = 3.0
	Winter.tick(sim, 1.0)
	same(a.guard, a.guard_max * 0.3, "not where fire has been")
	a.special_cd["burnt"] = 0.0
	b.pos = Vector2(20, 7)
	Winter.tick(sim, 1.0)
	same(a.guard, a.guard_max * 0.3, "and not alone")
	var skater: CombatUnit = sim._spawn("skater", Vector2(14, 5))
	var mason: CombatUnit = sim._spawn("icemason", Vector2(15, 5))
	mason.special_cd["clad"] = 0.0
	check(Winter.acts(sim, mason, foes, 0.05) and skater.guard > 0.0, "a mason puts ice on whoever is next to him")
	skater.guard = 0.0
	mason.special_cd["clad"] = 0.0
	Winter.acts(sim, mason, foes, 0.05)
	same(skater.guard, 0.0, "once each")


func _belly() -> void:
	var sim: CombatSimulator = field(27)
	var u: CombatUnit = sim.living(0)[0]
	var it: CombatUnit = sim._spawn("frosttusk", Vector2(16, 2))
	var had: int = sim.winter["ice"].size()
	sim._kill_monster(it, u)
	check(not sim.telegraphs.is_empty(), "what a frost-belly is full of is still coming when it is dead")
	for i: int in 60:
		sim._tick_telegraphs(0.05)
	check(sim.winter["ice"].size() > had, "and leaves ice")


func _hart() -> void:
	var sim: CombatSimulator = field(25)
	var foes: Array[CombatUnit] = sim.living(0)
	var he: CombatUnit = sim._spawn("whitehart", sim.bp.hearths[2])
	he.special_cd["vanish"] = 0.0
	he.cooldown = 0.0
	check(not Winter.acts(sim, he, foes, 0.05) and he.tag == Winter.SHOWN, "by a fire the White Hart cannot go")
	he.pos = Vector2(14, 14)
	check(Winter.acts(sim, he, foes, 0.05) and he.hidden, "away from one he is gone")
	he.special_cd["away"] = 0.0
	Winter.acts(sim, he, foes, 0.05)
	check(not he.hidden and sim.telegraphs[-1]["shape"] == "line", "and comes back at a run, along a line one can step out of")


func _castellan() -> void:
	var sim: CombatSimulator = field(30)
	var he: CombatUnit = sim._spawn("castellan", Vector2(14, 14))
	same(sim.boss_parts.size(), 3, "three places to break on the Castellan")
	he.guard = 0.0
	Winter.tick(sim, 0.05)
	he.special_cd["refreeze"] = 0.0
	he.pos = sim.bp.hearths[2]
	Winter.tick(sim, 0.05)
	same(he.guard, 0.0, "his ice does not grow back beside a fire")
	he.pos = Vector2(13.0, 14.8)
	Winter.tick(sim, 0.05)
	check(he.guard > 0.0, "and does away from one")
	he.pos = sim.bp.hearths[2] + Vector2(2, 0)
	Winter.roared(sim, he)
	check(not sim.winter["fires"][2]["lit"], "when he shouts the fires near him go out")


func _saved() -> void:
	for f: int in [23, 30]:
		var s: GameSession = account(323)
		calm(s)
		s.floors_cleared = f - 1
		for h: HeroData in s.heroes:
			raise_to(h, 20)
		s.start_expedition(f, ids(s), s.heroes[0].hero_id)
		for i: int in 420:
			s.raid.tick()
		var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		same(str(twin.raid.winter), str(s.raid.winter), "fires, ice and snow of Floor %d are in a save" % f)
		for i: int in 500:
			s.raid.tick()
			twin.raid.tick()
		same(str(twin.raid.to_dict()).hash(), str(s.raid.to_dict()).hash(), "and the fight goes on from it to the same last number")
