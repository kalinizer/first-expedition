extends TestCase
## High and low ground: how it lies, and what it is good for. See Heights.gd.

const FLOORS: Array[int] = [2, 4, 6, 7, 12, 13, 17, 18, 22, 23, 27, 28]      # those with open country


func title() -> String:
	return "High and low ground"


func _in(f: int, seed_value: int) -> CombatSimulator:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 5, 2 + f / 11)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s.raid


func run() -> void:
	_lie()
	_blows()
	_archer()
	_used()
	_before()
	finished = true


func _lie() -> void:
	var up: int = 0
	var cells: int = 0
	var steepest: float = 0.0
	var tilted: float = 0.0
	var wet: float = 0.0
	var flat: int = 0
	for n: int in 30:
		var l: Country = _land(FLOORS[n % 12], 500 + n)
		var most: float = 0.0
		for y: int in range(0, l.deep, 2):
			for x: int in range(0, l.wide, 2):
				var p: Vector2 = Vector2(x, y) * Country.CELL
				var h: float = l.rise(p)
				most = maxf(most, h)
				if l.at(p) == Country.WATER:
					wet = maxf(wet, h)
				if l.at(p) == Country.OPEN:
					cells += 1
					up += int(h > 0.8)
					steepest = maxf(steepest, absf(l.rise(p + Vector2(0.5, 0)) - h) * 2.0)
		flat += int(most < 1.0)
		for h: Dictionary in l.houses:
			tilted = maxf(tilted, absf(l.rise(h["at"]) - l.rise((h["at"] as Vector2) + Vector2(1.0, 0.0))))
	check(up > cells * 0.12 and up < cells * 0.5, "some of the open ground lies high: %d of a hundred metres" % [100 * up / cells])
	check(flat <= 3, "on nearly every floor: %d of 30 have none" % flat)
	check(steepest < 1.3, "and nothing is too steep to walk: %.2f" % steepest)
	check(wet < 0.3 and tilted < 0.45, "water lies low and houses stand level: %.2f, %.2f" % [wet, tilted])


func _land(f: int, root: int) -> Country:
	return TowerGenerator.blueprint(root, f, "Standard", false, "", true, {}, true).land


## Two on ground that is made for it: one half low, one half high, a slope between.
func _scene() -> CombatSimulator:
	var sim: CombatSimulator = _in(6, 41)
	for m: CombatUnit in sim.in_it(1):
		m.dead = true
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	var l: Country = Country.new()
	l.wide = sim.bp.land.wide
	l.deep = sim.bp.land.deep
	for k: String in ["solid", "under", "trod"]:
		var a: PackedByteArray = []
		a.resize(l.wide * l.deep)
		l.set(k, a)
	l.owner.resize(l.wide * l.deep)
	l.sites = sim.bp.land.sites
	l.room_for = sim.bp.land.room_for
	l.graph = sim.bp.land.graph
	for y: int in (l.deep >> 1) + 1:
		for x: int in (l.wide >> 1) + 1:
			l.high.append(2.0 * smoothstep(20.0, 23.0, float(x)))
	sim.bp.land = l
	return sim


func _blows() -> void:
	var sim: CombatSimulator = _scene()
	var low: Vector2 = Vector2(18, 20)
	var top: Vector2 = Vector2(25, 20)
	near(Heights.edge(sim, top, low), 0.12, "from above a blow does more", 0.001)
	near(Heights.edge(sim, low, top), -0.12, "from below less", 0.001)
	same(Heights.edge(sim, top, top + Vector2(1, 0)), 0.0, "on the level it is the same as ever")
	var u: CombatUnit = sim.in_it(0)[0]
	var took: Array[float] = []
	for way: float in [1.0, -1.0]:
		u.pos = Vector2(21.5, 20)
		sim._walk(u, u.pos + Vector2(way * 3.0, 0), 0.05, 1.0)
		took.append(absf(u.pos.x - 21.5))
	check(took[0] < took[1] * 0.9 and took[0] > took[1] * 0.7, "uphill is slower, downhill is not", str(took))
	sim.tour.erase("heights")
	same([Heights.edge(sim, top, low), Heights.pace(sim, Vector2(21.5, 20), Vector2.RIGHT)], [0.0, 1.0], "a fight from before this knows nothing of it")


func _archer() -> void:
	var sim: CombatSimulator = _scene()
	var u: CombatUnit = sim.in_it(0)[0]
	for a: CombatUnit in sim.in_it(0).slice(1):
		a.pos = Vector2(5, 35)
	u.style = "ranged"
	u.reach = 9.0
	u.pos = Vector2(19.5, 20)
	u.order_left = 0.0
	u.cooldown = u.interval
	var m: CombatUnit = sim._spawn("goblin", Vector2(12, 20), "")
	m.hidden = false
	var foes: Array[CombatUnit] = [m]
	check(Heights.better(sim, u, m, foes) == Vector2.INF or m.pos.distance_to(Heights.better(sim, u, m, foes)) <= u.reach, "nobody climbs out of reach")
	m.pos = Vector2(27.5, 20)
	m.style = "ranged"
	var to: Vector2 = Heights.better(sim, u, m, foes)
	check(to != Vector2.INF and sim.bp.land.rise(to) > 1.0, "an archer sees the rise close by", str(to))
	u.pos = Vector2(26, 20)
	check(Heights.better(sim, u, m, foes) == Vector2.INF, "and stays where they are when they stand on it")
	u.pos = Vector2(19.5, 20)
	m.style = "melee"
	m.pos = Vector2(23, 20)
	to = Heights.better(sim, u, m, foes)
	check(to == Vector2.INF or to.distance_to(m.pos) >= 4.0, "and never goes up to a blade", str(to))


## Whole fights: it is used, and does not stop anybody from anything.
func _used() -> void:
	var climbs: int = 0
	var over: int = 0
	for n: int in 6:
		var sim: CombatSimulator = _in(FLOORS[n * 2 + 1], 640 + n)
		var had: Dictionary = {}
		for i: int in 4000:
			if sim.outcome != "":
				break
			sim.tick()
			for u: CombatUnit in sim.units:
				if u.active() and u.tag == Heights.CLIMBS and u.tag_left > 0.0:
					had[[u.uid, sim.ticks / 40]] = true
		climbs += had.size()
		over += int(sim.outcome != "")
	check(climbs > 0, "in six fights somebody takes the high ground %d times" % climbs)
	check(over >= 4, "and they end: %d of 6 within 200 seconds" % over)


func _before() -> void:
	var sim: CombatSimulator = _in(7, 77)
	check(Heights.on(sim), "a new fight has heights")
	same(var_to_str(sim.bp.land.high), var_to_str(_in(7, 77).bp.land.high), "the same seed has the same hills")
