extends TestCase
## What people snatch off the ground when they need it: core/combat/Grab.gd.


func title() -> String:
	return "Whatever lies there will do, when it has to"


func run() -> void:
	_friend()
	_cornered()
	_thrown()
	_flask()
	_whole()
	finished = true


## A fight with two of the squad and one enemy where we want them, everybody else out of the way.
func _scene(kind: String, foe_at: Vector2) -> Array:
	var sim: CombatSimulator = raid(411).raid
	sim.ground_weapons.clear()
	for u: CombatUnit in sim.units:
		if u.team == 1:
			u.gone = true
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	var a: CombatUnit = sim.unit(0)
	var b: CombatUnit = sim.unit(1)
	for u: CombatUnit in sim.in_it(0):
		if u != a and u != b:
			u.gone = true
	for u: CombatUnit in [a, b]:
		u.hero.weapon["kind"] = kind
		u.hero.personality_traits.clear()
		u.hero.equipped_weapon_durability = 100.0
		u.path_i = -1
		sim._refresh(u)
		u.hp = u.max_hp
	a.pos = Vector2(6, 6)
	b.pos = Vector2(6, 9)
	var foe: CombatUnit = sim._spawn("goblin", foe_at)
	foe.target = a.uid
	return [sim, a, b, foe]


func _friend() -> void:
	var s: Array = _scene("sword", Vector2(15, 6))
	var sim: CombatSimulator = s[0]
	var a: CombatUnit = s[1]
	var b: CombatUnit = s[2]
	b.hero.weapon["kind"] = "spear"
	a.hero.equipped_weapon_durability = 0.0
	sim._refresh(a)
	var bare: float = a.power
	sim._kill_hero(b, "a goblin")
	sim.ground_weapons.append({"kind": "club", "look": "main_club", "pos": a.pos + Vector2(0.2, 0)})
	for i: int in 200:
		if a.scavenged != "":
			break
		Grab.turn(sim, a, [] as Array[CombatUnit], 0.05)
	same(CombatSimulator.hand_kind(a), "spear", "with empty hands they take up what their friend carried, though a club lies nearer")
	check(a.power > bare and a.reach > 2.0, "and it is as good as it was")
	check(sim.drops[0]["taken"] and sim.ground_weapons.size() == 1, "so it comes home with them")
	var back: CombatUnit = CombatUnit.from_dict(bytes_to_var(var_to_bytes(a.to_dict())), {a.hero.hero_id: a.hero})
	same(CombatSimulator.hand_row(back), CombatSimulator.hand_row(a), "a saved fight knows what they hold")
	var old: Dictionary = a.to_dict()
	old.erase("borrowed")
	old["scavenged"] = "main_axe"
	same(CombatSimulator.hand_kind(CombatUnit.from_dict(old, {a.hero.hero_id: a.hero})), "axe", "and one written before all this still loads")


func _cornered() -> void:
	var s: Array = _scene("bow", Vector2(7.2, 6))
	var sim: CombatSimulator = s[0]
	var a: CombatUnit = s[1]
	var foe: CombatUnit = s[3]
	var worn: float = a.hero.equipped_weapon_durability
	var foes: Array[CombatUnit] = [foe]
	check(not Grab.turn(sim, a, foes, 0.05), "with nothing lying about an archer stays an archer")
	a.special_cd["restock"] = 1.5
	sim.ground_weapons.append({"kind": "axe", "look": "main_axe", "pos": a.pos + Vector2(1, 0)})
	check(Grab.turn(sim, a, foes, 0.05) and a.scavenged == "main_axe" and a.style == "melee", "out of arrows and a goblin in their face, they take the axe")
	a.target = foe.uid
	sim._land(a)
	same(a.hero.equipped_weapon_durability, worn, "which spares the bow")
	foe.pos = Vector2(14, 6)
	Grab.turn(sim, a, foes, 0.05)
	check(a.scavenged == "" and a.style == "ranged" and sim.ground_weapons.size() == 1, "with room again they drop it and shoot")
	var n: Array = _scene("bow", Vector2(7.2, 6))
	sim = n[0]
	a = n[1]
	var b: CombatUnit = n[2]
	foes.assign([n[3]])
	b.hero.weapon["kind"] = "sword"
	b.pos = a.pos + Vector2(0, 1.5)
	sim._refresh(b)
	sim._kill_hero(b, "a goblin")
	sim.ground_weapons.append({"kind": "axe", "look": "main_axe", "pos": a.pos + Vector2(0.5, 0)})
	check(Grab.turn(sim, a, foes, 0.05) and CombatSimulator.hand_kind(a) == "sword" and sim.drops[0]["taken"], "a fallen friend's sword comes before any goblin's axe")
	(n[3] as CombatUnit).pos = Vector2(14, 6)
	Grab.turn(sim, a, foes, 0.05)
	check(a.scavenged == "" and a.borrowed.is_empty() and not sim.drops[0]["taken"] and sim.ground_weapons.size() == 1, "and with room again it lies there as the friend's, not as anybody's")


func _thrown() -> void:
	var s: Array = _scene("sword", Vector2(7.0, 6))
	var sim: CombatSimulator = s[0]
	var a: CombatUnit = s[1]
	var b: CombatUnit = s[2]
	var foe: CombatUnit = s[3]
	b.pos = Vector2(6, 11)
	var foes: Array[CombatUnit] = [foe]
	sim.ground_weapons.append({"kind": "spear", "look": "main_spear", "pos": b.pos + Vector2(0.3, 0)})
	check(not Grab.turn(sim, b, foes, 0.05), "nobody throws anything while a friend is well")
	foe.power = a.max_hp * 0.02
	a.hp = a.max_hp * 0.2
	check(not Grab.turn(sim, b, foes, 0.05), "nor while that friend can take ten more like it")
	foe.power = a.max_hp * 0.1
	check(Grab.turn(sim, b, foes, 0.05) and sim.shots.size() == 1, "a friend about to die, too far to run: they throw what lies there")
	foe.windup = 0.3
	var had: float = foe.hp
	for i: int in 40:
		sim._tick_shots(0.05)
	check(foe.hp < had and (foe.dead or foe.stagger > 0.0 and foe.windup < 0.0), "it hits, and the blow meant for the friend never comes")
	check(sim.ground_weapons.any(func(w: Dictionary) -> bool: return w["look"] == "main_spear"), "and it lies where it landed")
	check(CombatSimulator.hand_kind(b) == "sword", "with their own still in hand")
	check(not Grab.turn(sim, b, foes, 0.05), "not twice in a row")


func _flask() -> void:
	var s: Array = _scene("sword", Vector2(16, 6))
	var sim: CombatSimulator = s[0]
	var a: CombatUnit = s[1]
	var b: CombatUnit = s[2]
	var foes: Array[CombatUnit] = [s[3]]
	sim.ground_weapons.append({"kind": Grab.FLASK, "look": Grab.FLASK, "pos": Vector2(7, 7.5)})
	check(not Grab.turn(sim, a, foes, 0.05), "whoever is well leaves a flask alone")
	a.hp = a.max_hp * 0.4
	b.hp = b.max_hp * 0.2
	check(not Grab.turn(sim, a, foes, 0.05), "and so does whoever has a friend who needs it more")
	for i: int in 100:
		if sim.ground_weapons.is_empty():
			break
		Grab.turn(sim, b, foes, 0.05)
	check(b.ratio() > 0.4 and sim.ground_weapons.is_empty(), "who drinks it", "%.2f" % b.ratio())


## In real fights: how often it happens, that a saved one goes on the same, and that nothing is ever wielded twice.
func _whole() -> void:
	var seen: Dictionary = {}
	var twin: String = ""
	for n: int in 14:
		var s: GameSession = account(700 + n, 5)
		calm(s)
		s.maps = n % 2 == 0
		var f: int = 3 + n
		s.floors_cleared = f - 1
		for h: HeroData in s.heroes:
			WayTrialRun.ready_for(h, 4 + f, 1 + f / 8)
		s.start_expedition(f, ids(s), s.heroes[0].hero_id)
		var back: GameSession = null
		while s.raid.outcome == "" and s.raid.ticks < 7000:
			s.raid.tick()
			if back != null:
				back.raid.tick()
			if back == null and s.raid.units.any(func(u: CombatUnit) -> bool: return u.scavenged != ""):
				back = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
			for u: CombatUnit in s.raid.in_it(0):
				if u.scavenged != "" and not u.hero.weapon_broken():
					seen["held"] = int(seen.get("held", 0)) + 1
		for e: Dictionary in s.raid.timeline:
			if ["scavenge", "throws", "flask"].has(e["kind"]):
				seen[e["kind"]] = int(seen.get(e["kind"], 0)) + 1
		if back != null and Rewatch.mark(back.raid) != Rewatch.mark(s.raid):
			twin = "floor %d" % f
	print("    in fourteen fights: ", seen)
	same(twin, "", "saved with something off the ground in hand, a fight ends as it would have")
	check(int(seen.get("throws", 0)) + int(seen.get("scavenge", 0)) + int(seen.get("flask", 0)) >= 5, "it happens in real fights", str(seen))
