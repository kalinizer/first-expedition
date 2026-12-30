extends TestCase
## Floors 4 to 10: who lives there, what each of them does that a goblin does not, and the two who give the orders.


func title() -> String:
	return "The Frontier above Floor 3"


func run() -> void:
	_rows()
	_looks()
	_shield()
	_standard()
	_rush()
	_toad()
	_cutpurse()
	_fire()
	_elites()
	_horn()
	_crowns()
	_saved()
	finished = true


func field(floor_num: int = 1) -> CombatSimulator:
	var s: GameSession = account(91)
	calm(s)
	s.floors_cleared = floor_num - 1
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		if floor_num == 1 or not m.boss:
			m.dead = true
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
		u.hero.hero_class = "Novice"
		u.style = "melee"
		u.block = 0.0
		u.pos = Vector2(1.2, 1.5 + u.uid * 0.8)
	return sim


func _rows() -> void:
	same(TowerGenerator.top_floor(), 30, "thirty floors")
	var met: Dictionary = {}
	var bands: Dictionary = {}
	var twice: bool = true
	var fair: bool = true
	for root: int in 60:
		for f: int in range(4, 31):
			var b: FloorBlueprint = TowerGenerator.blueprint(root, f, "Standard")
			var again: FloorBlueprint = TowerGenerator.blueprint(root, f, "Standard")
			twice = twice and str(b.enemy_squad_definitions) == str(again.enemy_squad_definitions)
			var names: Array[String] = []
			for w: Dictionary in b.enemy_squad_definitions:
				for u: Dictionary in w["units"]:
					met[u["kind"]] = true
					names.append(u["kind"])
				fair = fair and (w["units"] as Array).size() <= 6
			bands[[f, str(names)]] = true
	for kind: String in Tables.table("floors_1_20")["monsters"]:
		if kind != "chieftain":
			check(met.has(kind), "%s is met somewhere from Floor 4 up" % kind)
	check(twice, "an account always meets the same ones")
	check(bands.size() >= 14, "and different accounts meet different ones", str(bands.size()))
	check(fair, "no more than six at once in a wave")
	var steps: bool = true
	for f: int in range(2, 31):
		steps = steps and int(TowerGenerator.blueprint(1, f, "Standard").level) >= int(TowerGenerator.blueprint(1, f - 1, "Standard").level)
	check(steps, "each floor asks for at least as much as the one below it")
	for f: int in range(1, 31):
		check((Tables.table("codex")["tablets"] as Dictionary).has(str(f)), "Floor %d leaves a page" % f)


func _looks() -> void:
	var known: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")["variants"]
	var drawn: bool = true
	var missing: String = ""
	for kind: String in Tables.table("floors_1_20")["monsters"]:
		var row: Dictionary = MonsterFactory.row(kind)
		if not row.has("layers") or kind == "chieftain":
			continue
		for who: int in 40:
			for l: String in ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(kind, who)):
				# The lands above the Frontier were never drawn flat: their beasts only have a body
				if not known.has(l) and LiveFigures.pieces_of(LiveFigures.kind_of([l] as Array[String]), [l] as Array[String]).is_empty():
					drawn = false
					missing = l
	check(drawn, "every part of every enemy is drawn", missing)
	var seen: Dictionary = {}
	for who: int in 40:
		seen[[ModularSpriteAssembler.looks_of("goblin", who), Palettes.foe_row("goblin", who)]] = true
	check(seen.size() >= 8, "a crowd of goblins is not one goblin", str(seen.size()))
	for i: int in 300:                   # more people than the texture has rows
		Palettes._store("person %d" % i, Palettes.CHIEF)
	check(Palettes.row_for("warg") < Palettes._fixed and Palettes._image.get_pixel(1, Palettes.row_for("warg") * 3) == Color("14121a"), "and people never take an enemy's colours")


func _shield() -> void:
	var sim: CombatSimulator = field()
	var h: CombatUnit = sim.living(0)[0]
	h.crit = 0.0
	var m: CombatUnit = sim._spawn("shieldbearer", Vector2(10, 6))
	m.facing = Vector2.LEFT
	h.pos = Vector2(9, 6)
	var full: float = m.hp
	sim._strike(h, m, 1.0)
	var front: float = full - m.hp
	check(m.guard < m.guard_max and front > 0.0, "a plank shield takes the blow from the front")
	h.pos = Vector2(11, 6)
	m.hp = full
	var had: float = m.guard
	sim._strike(h, m, 1.0)
	check(full - m.hp > front * 2.0 and m.guard == had, "and not the one from behind", "%.1f, %.1f" % [front, full - m.hp])
	h.pos = Vector2(9, 6)
	m.guard = 0.5
	sim._strike(h, m, 1.0)
	check(m.guard == 0.0 and m.stagger > 0.0, "it breaks, and he reels")
	check(not sim.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "guard"), "which is not a boss's shield in the report")


func _standard() -> void:
	var sim: CombatSimulator = field()
	var g: CombatUnit = sim._spawn("goblin", Vector2(10, 6))
	same(sim.rallied(g), 0.0, "no standard, no courage")
	var s: CombatUnit = sim._spawn("standard", Vector2(12, 6))
	near(sim.rallied(g), 0.25, "a standard makes those near it hit harder")
	near(sim.rallied(s), 0.0, "but not whoever carries it")
	g.windup = 0.3
	sim._kill_monster(s, sim.living(0)[0])
	check(g.stagger > 0.0 and g.windup < 0.0 and sim.rallied(g) == 0.0, "when it falls they lose the beat")


func _rush() -> void:
	var sim: CombatSimulator = field()
	var h: CombatUnit = sim.living(0)[0]
	h.pos = Vector2(8, 6)
	h.hero.composure = 0.0
	var w: CombatUnit = sim._spawn("warg", Vector2(12, 6))
	sim._think_monster(w, CombatSimulator.DT)
	check(sim.telegraphs.size() == 1 and sim.telegraphs[0]["shape"] == "line", "a warg gathers itself for a leap")
	h.dodge_left = 0.0
	var hp: float = h.hp
	sim._tick_telegraphs(2.0)
	check(h.hp < hp and w.pos.distance_to(h.pos) < 1.5, "and lands on whoever stayed there")
	sim._think_monster(w, CombatSimulator.DT)
	check(sim.telegraphs.is_empty(), "not twice in a row")
	var walls: CombatSimulator = field(4)
	var gate: float = walls.bp.walls[0]["x"]
	walls.living(0)[0].pos = Vector2(gate - 1.5, 6.5)
	var r: CombatUnit = walls._spawn("warg_rider", Vector2(gate + 2.5, 6.5))
	check(not walls._rush(r, walls.living(0)[0], walls.living(0)), "nobody jumps through a wall")


func _toad() -> void:
	var sim: CombatSimulator = field()
	var h: CombatUnit = sim.living(0)[0]
	h.pos = Vector2(8, 6)
	h.dodge = 0.0
	var t: CombatUnit = sim._spawn("toad", Vector2(12, 6))
	t.target = h.uid
	sim._land(t)
	for i: int in 40:
		if not sim.shots.is_empty():
			sim._tick_shots(CombatSimulator.DT)
	check(float(h.special_cd.get("pinned", 0.0)) > 0.0 and h.tag == CombatSimulator.STUCK, "what a toad spits holds people where they stand")
	var at: Vector2 = h.pos
	sim._walk(h, Vector2(2, 2), CombatSimulator.DT, 1.0)
	same(h.pos, at, "and they cannot walk out of it")


func _cutpurse() -> void:
	var sim: CombatSimulator = field()
	var up: Array[CombatUnit] = sim.living(0)
	up[0].pos = Vector2(8, 6)
	up[1].pos = Vector2(5, 6)
	up[1].style = "ranged"
	var c: CombatUnit = sim._spawn("cutpurse", Vector2(10, 6))
	sim._think_monster(c, CombatSimulator.DT)
	same(c.target, up[1].uid, "a cutpurse goes past the fighter for whoever is at the back")


func _fire() -> void:
	var sim: CombatSimulator = field()
	var h: CombatUnit = sim.living(0)[0]
	h.pos = Vector2(8, 6)
	h.block = 1.0
	h.facing = Vector2.RIGHT
	var f: CombatUnit = sim._spawn("firebrand", Vector2(12, 6))
	check(sim._heavy(f, h, sim.living(0)) and bool(sim.telegraphs[0]["thrown"]), "a firebrand throws his pot at the ground")
	h.dodge_left = 0.0
	var hp: float = h.hp
	sim._tick_telegraphs(3.0)
	check(h.hp < hp and f.stagger <= 0.0, "a shield does not stop burning oil")


func _elites() -> void:
	var sim: CombatSimulator = field()
	var plain: CombatUnit = sim._spawn("raider", Vector2(10, 3))
	for id: String in MonsterFactory.elites():
		var e: CombatUnit = sim._spawn("raider", Vector2(10, 6), id)
		check(e.max_hp > plain.max_hp and e.label == str(MonsterFactory.elites()[id]["name"]) + " Raider", "%s" % e.label)
	var c: CombatUnit = sim._spawn("raider", Vector2(9, 1), "reeking")
	var h: CombatUnit = sim.living(0)[0]
	h.dodge = 0.0
	h.hero.stress = 10.0
	sim._strike(c, h, 0.05)
	check(h.hero.stress > 16.0, "a reeking one is hard to bear", str(h.hero.stress))


func _horn() -> void:
	var sim: CombatSimulator = field(5)
	var b: CombatUnit = sim.the_boss()
	check(b != null and b.kind == "warlord" and b.guard_max == 0.0 and sim.boss_parts.size() == 2, "the Warlord of Floor 5 has a horn and a bad knee")
	sim.time = 10.0
	b.cooldown = 0.0
	b.special_cd = {}
	sim.living(0)[0].pos = Vector2(8, 7)
	var before: int = sim.living(1).size()
	sim._boss_special(b, sim.living(0))
	same(sim.living(1).size(), before + 2, "two come when the horn sounds")
	b.special_cd = {}
	b.cooldown = 0.0
	sim._break_part(b, sim.boss_parts[0], sim.living(0)[0])
	sim._boss_special(b, sim.living(0))
	same(sim.living(1).size(), before + 2, "nobody comes to a broken one")


func _crowns() -> void:
	var sim: CombatSimulator = field(10)
	var b: CombatUnit = sim.the_boss()
	check(b != null and b.kind == "overlord" and b.guard > 0.0 and sim.boss_parts.size() == 3, "the Overlord stands behind a barn door")
	sim.time = 10.0
	b.cooldown = 0.0
	b.special_cd = {"call": 9.0, "slam": 9.0, "charge": 9.0}
	for i: int in 5:
		sim.living(0)[i].pos = Vector2(6 + i, 2 + i * 2)
	check(sim._boss_special(b, sim.living(0)) and sim.telegraphs.size() == 3, "he brings the ceiling down on three of them at once")
	sim._tick_telegraphs(1.75)
	same(sim.telegraphs.size(), 2, "one after the other")


func _saved() -> void:
	var s: GameSession = account(92)
	calm(s)
	s.floors_cleared = 5
	s.start_expedition(6, ids(s), s.heroes[0].hero_id)
	for i: int in 400:
		s.raid.tick()
	s.raid._spawn("warg_rider", Vector2(20, 6), "cruel")
	var copy: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 300:
		s.raid.tick()
		copy.raid.tick()
	check(str(s.raid.to_dict()) == str(copy.raid.to_dict()), "a fight up there goes on the same after loading")
