extends TestCase
## The small things that go wrong in a fight: each is a rule, each happens for a reason and the same way every time.

var sim: CombatSimulator


func title() -> String:
	return "Mishaps"


func run() -> void:
	_stuck()
	_open()
	_stumble()
	_runs()
	_bump()
	_catch()
	_knee()
	_same()
	finished = true


## A fresh fight with one of theirs beside the first of ours.
func _fight(n: int = 91) -> void:
	sim = raid(n).raid
	for i: int in 40:
		if not sim.living(1).is_empty():
			break
		sim.tick()
	sim.events.clear()


## The first body_seed under which the chance comes up.
func _until(chance: Callable) -> bool:
	for i: int in 2000:
		sim.body_seed = i
		if chance.call():
			return true
	return false


func _stuck() -> void:
	_fight()
	var by: CombatUnit = sim.living(1)[0]
	var h: CombatUnit = sim.living(0)[0]
	by.style = "melee"
	var rng: int = sim.rng.state
	check(_until(func() -> bool: Mishaps.sticks(sim, by, h); return by.special_cd.get("stuck", 0.0) > 0.0), "a blade can stay in a shield")
	same(sim.rng.state, rng, "without using anybody's luck")
	check(Mishaps.held(sim, by, CombatSimulator.DT), "and whoever swung it is held until it is out")
	by.special_cd["stuck"] = 0.0
	check(not Mishaps.held(sim, by, CombatSimulator.DT), "then lets go")


func _open() -> void:
	_fight()
	var u: CombatUnit = sim.living(0)[0]
	var t: CombatUnit = sim.living(1)[0]
	u.style = "melee"
	u.reach = 1.0
	u.target = t.uid
	t.pos = u.pos + Vector2(6, 0)
	var hp: float = t.hp
	sim._land(u)
	check(t.hp == hp and u.special_cd.get("open", 0.0) > 0.0, "a swing that met nothing leaves them open")
	check(CombatRules.open_to(u, "melee") > 1.0, "a blade lands harder on them then")
	same(CombatRules.open_to(u, "ranged"), 1.0, "an arrow no harder than ever")


func _stumble() -> void:
	_fight()
	var u: CombatUnit = sim.living(0)[0]
	var body: CombatUnit = sim.living(1)[0]
	body.dead = true
	body.pos = u.pos
	u.stagger = 0.0
	check(_until(func() -> bool: u.special_cd.erase("over_%d" % body.uid); Mishaps.underfoot(sim, u); return u.stagger > 0.0), "a foot on a body can stumble")
	u.stagger = 0.0
	Mishaps.underfoot(sim, u)
	same(u.stagger, 0.0, "the same body trips them only once")


func _runs() -> void:
	_fight()
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	var all: Array[CombatUnit] = sim.living(1)
	for m: CombatUnit in all.slice(1):
		m.dead = true
	var last: CombatUnit = all[0]
	last.boss = false
	last.elite = ""
	last.hp = last.max_hp * 0.3
	for a: CombatUnit in sim.living(0):
		a.hero.personality_traits.assign(["Cautious"])
	check(_until(func() -> bool: last.special_cd.clear(); Mishaps.last_one(sim); return last.special_cd.has("leaving")), "the last one, hurt, runs")
	check(last.special_cd.has("let_be") and Mishaps.foes(sim.living(1)).is_empty(), "a careful squad lets it go")
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout" and e["kind"] == "let_be"), "and says so")
	last.special_cd.clear()
	for a: CombatUnit in sim.living(0):
		a.hero.personality_traits.assign(["Reckless"])
	Mishaps.last_one(sim)
	check(last.special_cd.has("leaving") and not last.special_cd.has("let_be"), "a hot-headed one goes after it")


func _bump() -> void:
	_fight()
	var a: CombatUnit = sim.living(0)[0]
	var b: CombatUnit = sim.living(0)[1]
	b.stagger = 0.0
	check(_until(func() -> bool: Mishaps.collide(sim, a, b); return b.stagger > 0.0), "two on the way to the same friend can collide")
	near(a.pos.distance_to(b.pos), a.radius + b.radius, "they end up against each other", 0.05)


func _catch() -> void:
	var seen: int = 0
	for i: int in 2000:
		if Mishaps._chance(raid_sim(i), "catch", 0, float(Mishaps.rules("catch")["chance"])):
			seen += 1
	check(seen > 8 and seen < 36, "one fight in a hundred or so", str(seen))
	_fight()
	var t: CombatUnit = sim.living(1)[0]
	var u: CombatUnit = sim.living(0)[0]
	u.pos = t.pos + Vector2(1, 0)
	check(_until(func() -> bool:
		sim.record.erase("caught")
		sim.ground_weapons.assign([{"kind": "sword", "look": "main_cleaver", "pos": t.pos}])
		Mishaps.catches(sim, t)
		return sim.record.has("caught")), "and then a weapon is caught")
	check(sim.ground_weapons.is_empty(), "it never reaches the ground")


var _bare: CombatSimulator


func raid_sim(seed_value: int) -> CombatSimulator:
	if _bare == null:
		_bare = CombatSimulator.new()
	_bare.body_seed = seed_value
	return _bare


func _knee() -> void:
	_fight()
	var t: CombatUnit = sim.living(0)[0]
	var f: CombatUnit = sim.living(0)[1]
	for a: CombatUnit in sim.living(0).slice(2):
		a.pos = Vector2(1, 1)
	f.pos = t.pos + Vector2(3, 0)
	for m: CombatUnit in sim.living(1):
		m.pos = t.pos + Vector2(14, 0)
	t.hp = t.max_hp * 0.1
	Mishaps.knee(sim, t)
	check(t.special_cd.get("down", 0.0) > 0.0 and Mishaps.held(sim, t, CombatSimulator.DT), "badly hurt with a friend near, they go to a knee")
	var pulled: bool = false
	for i: int in 80:
		Mishaps.held(sim, f, CombatSimulator.DT)
		pulled = pulled or sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "collar")
	check(pulled, "the friend comes and pulls them up")
	check(float(t.special_cd["down"]) <= 0.25, "and they are on their feet at once")


## The same fight twice over is the same fight, with all of it in.
func _same() -> void:
	var marks: Array = []
	for i: int in 2:
		var s: GameSession = raid(92)
		for k: int in 900:
			s.raid.tick()
		marks.append([s.raid.ticks, Rewatch.mark(s.raid), s.raid.rng.state])
	same(marks[1], marks[0], "the same fight twice is the same fight")
