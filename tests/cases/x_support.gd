extends TestCase
## People whose work in a fight is the others: the satchel, the great shield and the banner.


func title() -> String:
	return "Support: binding wounds, covering, keeping up courage"


func run() -> void:
	_binding()
	_roads_of_the_bag()
	_going_there()
	_covering()
	_colours()
	_refuge_and_report()
	_saved()
	_first_squad()
	finished = true


## A fight without enemies near, u with the thing in hand, a friend beside.
func _pair(seed_value: int, kind: String, effects: Dictionary = {}) -> Array:
	var s: GameSession = raid(seed_value)
	var u: CombatUnit = s.raid.living(0)[0]
	var h: HeroData = u.hero
	h.weapon = {"name": "x", "kind": kind, "look": ForgeEngine.NAMES[kind][0], "quality": 1.0, "maker": "", "history": "", "bosses": 0, "effects": effects}
	h.equipped_weapon_durability = 100.0
	h.personality_traits.clear()
	h.fused_skills.clear()
	h.roads.clear()
	h.artisan_lineage_hook = ""
	h.engraving_awake = false
	s.raid.bonds = SocialBondManager.new()
	for m: CombatUnit in s.raid.living(1):
		m.dead = true
	for o: CombatUnit in s.raid.living(0):
		o.pos = Vector2(4, 10)
		o.hero.personality_traits.clear()
		o.hero.fused_skills.clear()
		if o != u:
			o.hero.weapon = {"name": "x", "kind": "sword", "look": "sword", "quality": 1.0, "maker": "", "history": "", "bosses": 0}
			o.hero.roads.clear()
		o.sway = {}
	u.pos = Vector2(5, 4)
	s.raid._refresh(u)
	var f: CombatUnit = s.raid.living(0)[1]
	f.pos = Vector2(6, 4)
	return [s, u, f]


func _binding() -> void:
	var p: Array = _pair(820, "satchel")
	var sim: CombatSimulator = p[0].raid
	var u: CombatUnit = p[1]
	var f: CombatUnit = p[2]
	f.hp = f.max_hp * 0.9
	check(not sim._mend(u), "a scratch is left alone")
	f.hp = f.max_hp * 0.25
	var before: float = f.hp
	check(sim._mend(u) and f.hp > before, "a wound is bound")
	near(u.helped, f.hp - before, "and counted for whoever bound it", 0.01)
	same(f.saved_by, u.hero.hero_id, "somebody that close to the edge remembers who it was")
	u.cooldown = 0.0
	check(not sim._mend(u), "it takes a while before the next")
	u.special_cd["mend"] = 0.0
	f.hp = f.max_hp * 0.25
	f.pos = Vector2(10, 4)
	check(not sim._mend(u), "nobody is bound from across the field")
	f.pos = Vector2(6, 4)
	u.hero.equipped_weapon_durability = 0.0
	check(not sim._mend(u), "or out of an empty bag")


func _given(effects: Dictionary, share: float) -> Array:
	var p: Array = _pair(821, "satchel", effects)
	var third: CombatUnit = p[0].raid.living(0)[2]
	third.pos = Vector2(6.8, 4)
	for f: CombatUnit in [p[2], third]:
		f.max_hp = 1000.0
	p[2].hp = 1000.0 * share
	third.hp = 700.0
	p[0].raid._mend(p[1])
	return [p[2].hp - 1000.0 * share, third.hp - 700.0, p]


func _roads_of_the_bag() -> void:
	var plain: float = _given({}, 0.2)[0]
	near(_given({"mend_peril": 1.0}, 0.2)[0] / plain, 2.0, "twice as much for somebody about to fall", 0.01)
	near(_given({"mend_peril": 1.0}, 0.5)[0] / plain, 1.0, "and only for them", 0.01)
	var two: Array = _given({"mend_spread": 0.5}, 0.5)
	near(two[1] / two[0], 0.5, "half as much for whoever stands beside them", 0.01)
	var p: Array = _given({"mend_haste": 0.33}, 0.5)[2]
	check(float(p[1].special_cd["mend"]) < CombatSimulator.MEND_REST * 0.7, "ready again a third sooner")
	var taken: Array[float] = []
	for guard: float in [0.0, 0.2]:
		var q: Array = _given({"mend_guard": guard} if guard > 0.0 else {}, 0.5)[2]
		var by: CombatUnit = q[0].raid._spawn("goblin", Vector2(7, 4))
		q[2].dodge = 0.0
		q[2].block = 0.0
		q[2].armor = 0.0
		var was: float = q[2].hp
		q[0].raid._hurt(q[2], 100.0, by, true)
		taken.append(was - q[2].hp)
	near(taken[1] / taken[0], 0.8, "and somebody freshly bound takes a fifth less", 0.01)


func _going_there() -> void:
	var p: Array = _pair(822, "satchel")
	var f: CombatUnit = p[2]
	f.pos = Vector2(p[1].pos.x + 5.0, 4)
	f.hp = f.max_hp * 0.4
	var far: float = p[1].pos.distance_to(f.pos)
	for i: int in 20:
		p[0].raid._tend(p[1], 0.05)
	check(p[1].pos.distance_to(f.pos) < far - 1.0, "somebody with a satchel goes to the wounded", "%.1f to %.1f" % [far, p[1].pos.distance_to(f.pos)])
	p[1].hp = p[1].max_hp * 0.2
	check(not p[0].raid._tend(p[1], 0.05), "unless they are about to fall themselves")


func _loss(p: Array, near_by: bool) -> float:
	var f: CombatUnit = p[2]
	f.pos = p[1].pos + (Vector2(1, 0) if near_by else Vector2(0, 6))
	f.max_hp = 1000.0
	f.hp = 1000.0
	f.dodge = 0.0
	f.block = 0.0
	f.armor = 0.0
	var by: CombatUnit = p[0].raid._spawn("goblin", f.pos + Vector2(1, 0))
	f.facing = Vector2.RIGHT
	p[0].raid._hurt(f, 100.0, by, true)
	by.dead = true
	return 1000.0 - f.hp


func _covering() -> void:
	var p: Array = _pair(823, "bulwark")
	var open: float = _loss(p, false)
	near(_loss(p, true) / open, 0.9, "somebody beside the great shield takes a tenth less", 0.01)
	near(p[1].helped, open * 0.1, "which is counted for whoever carries it", 0.5)
	p[1].special_cd["shelter"] = 4.0
	near(_loss(p, true) / open, 0.6, "and far less while they are told to get behind it", 0.01)
	p[1].panic = 3.0
	near(_loss(p, true) / open, 1.0, "nobody is covered by somebody who has lost their head", 0.01)
	check(p[1].block > 0.0, "the great shield stops blows of its own")
	var q: Array = _pair(824, "bulwark", {"draw": 6.0})
	q[2].pos = q[1].pos + Vector2(0, 2)
	var m: CombatUnit = q[0].raid._spawn("goblin", q[1].pos + Vector2(4, 2))
	m.target = -1
	q[0].raid._think_monster(m, 0.05)
	same(m.target, q[1].uid, "and draws them, on the road of the door")


func _colours() -> void:
	var p: Array = _pair(825, "banner")
	var sim: CombatSimulator = p[0].raid
	var f: CombatUnit = p[2]
	near(sim._from_company(f, "lead"), 0.12, "somebody beside the banner hits harder", 0.001)
	f.panic = 5.0
	var foe: CombatUnit = sim._spawn("goblin", Vector2(7, 4))
	p[1].cooldown = 0.0
	p[1].special_cd["act"] = 0.0
	check(sim._act(p[1], foe, [foe] as Array[CombatUnit]) and f.panic <= 0.0, "and finds their head again when it calls")
	near(sim._from_company(f, "lead"), 0.32, "harder still for a while after", 0.001)
	var fear: Array[float] = []
	f.hero.composure = 10.0
	f.hero.stress = 60.0
	f.hp = f.max_hp * 0.4
	for at: Vector2 in [Vector2(5, 10), Vector2(6, 4)]:
		f.pos = at
		sim._tick_mind(f, 0.05, 0.0)
		fear.append(f.fear)
	check(fear[1] < fear[0], "nobody beside it is as afraid", str(fear))


func _refuge_and_report() -> void:
	var p: Array = _pair(826, "satchel")
	p[2].hp = p[2].max_hp * 0.2
	same(p[0].raid._refuge(p[2]), p[1], "the badly hurt fall back to whoever has the bag")
	same(DebriefOverlay.did_what({"kills": 2, "damage": 100, "helped": 90}), "helped 90", "the report says so when they did more for the others")
	same(DebriefOverlay.did_what({"kills": 1, "damage": 100, "helped": 10}), "1 kill", "and names the kills otherwise")
	same(DebriefOverlay.did_what({"kills": 3, "damage": 100}), "3 kills", "also for a report from before")


func _saved() -> void:
	var p: Array = _pair(827, "satchel")
	p[1].helped = 42.0
	var d: Dictionary = p[0].to_dict()
	near(GameSession.from_dict(d).raid.unit(p[1].uid).helped, 42.0, "what they did is saved in the middle of a fight", 0.01)


func _first_squad() -> void:
	var without: int = 0
	var late: int = 0
	for k: int in 60:
		var s: GameSession = GameSession.create(9000 + k, "Standard")
		s.citadel.gold = 100000
		s.citadel.levels["quarters"] = 3
		for i: int in 5:
			s.summon("normal")
		var who: Array = s.heroes.filter(func(h: HeroData) -> bool: return MoebiusSummoner.SUPPORT.has(h.weapon["kind"]))
		without += int(s.heroes.size() == 5 and who.is_empty())
		late += int(s.heroes.size() == 5)
	check(late >= 50 and without == 0, "nobody's first five are all fighters", "%d of %d" % [without, late])
