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
	_boots()
	await _seen()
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


func _boots() -> void:
	_fight()
	var u: CombatUnit = sim.living(0)[0]
	u.hero.boots = ""
	sim.bp.mud.assign([Vector3(u.pos.x, u.pos.y, 2.0)])
	Mishaps.soils(sim, u)
	same(u.hero.boots, "mud", "mud stays on the boots")
	same(HeroData.from_dict(u.hero.to_dict()).boots, "mud", "and is saved with them")
	check(Carriage.opts(u.hero).has("boots"), "and is drawn, at home as in a fight")
	var s: GameSession = TestCase.account(94, 5, "Standard")
	TestCase.calm(s)
	s.heroes[0].boots = "blood"
	check(s.wait_until_dawn()["ok"], "a night passes")
	same(s.heroes[0].boots, "", "a morning at home washes it off")


## What the player sees of each of them.
func _seen() -> void:
	var s: GameSession = raid(93)
	var was: GameSession = GameState.session
	GameState.session = s
	sim = s.raid
	for i: int in 40:
		if not sim.living(1).is_empty():
			break
		sim.tick()
	var eye: MasterCamera = MasterCamera.new()
	suite.root.add_child(eye)
	var view: ArenaView = ArenaView.new()
	suite.root.add_child(view)
	view.set_process(false)
	var over: TacticalSwipeOverlay = TacticalSwipeOverlay.new()
	view.open(sim, eye, over)
	view._process(0.016)
	view._process(0.016)
	var u: CombatUnit = sim.living(0)[0]
	var m: CombatUnit = sim.living(1)[0]
	view._react({"t": "block", "uid": u.uid, "by": m.uid, "part": "arm_r", "from": Vector2.RIGHT})
	var off: Vector2 = view.slid.get(m.uid, Vector2.RIGHT)
	check(absf(off.y) > 0.5, "a stopped blow slides off to the side, not straight back", str(off))
	view._react({"t": "overreach", "uid": u.uid})
	check(view._lurches.has(u.uid), "a miss throws them out of balance")
	var holder: int = -1
	for a: CombatUnit in sim.living(0):
		if view.people.shield_at(a.uid) != null:
			holder = a.uid
	if holder < 0:
		holder = u.uid
		view.people._bodies[holder].carries = view.people._bodies[holder].hand
	var broke: int = 0
	for i: int in Scars.PIECE_AT:
		broke += 1 if view.scars.notch(view.people, holder, Vector2.RIGHT) else 0
	check((view.scars.shields[holder] as Array).size() >= 3 and broke == 1, "a shield gets notches, and then a piece goes")
	view.scars.mark(view.people, u.uid, "cut", Vector2.RIGHT)
	view.scars.mark(view.people, u.uid, "dent", Vector2.RIGHT)
	view.scars.toss(Vector3.ZERO, u.uid)
	view.scars.draw(view.people, 0.1)
	check(view.scars._pools["cut"].visible_instance_count == 1 and view.scars._pools["dent"].visible_instance_count == 1, "cuts and dents are drawn on whoever wears them")
	same(view.scars._pools["thrown"].visible_instance_count, 1, "a caught weapon is seen in the air")
	var path: String = Sound.settings_path
	Sound.settings_path = "user://suite_finish_%d.cfg" % OS.get_process_id()
	m.boss = true
	var seen: Array = []
	for i: int in 6:
		seen.append(view.finish(m, u))
	var fresh: bool = true
	for i: int in 5:
		fresh = fresh and seen[i] != seen[i + 1]
	check(fresh, "the blow that ends a great one is never the same twice running", str(seen))
	var from_behind: Vector2 = m.pos - m.facing * 2.0
	u.pos = from_behind
	check(view.finish(m, u).contains("back"), "and it knows which side it came from")
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = path
	GameState.standing = 0.0
	view.free()
	over.free()
	eye.free()
	GameState.session = was
	await suite.process_frame
