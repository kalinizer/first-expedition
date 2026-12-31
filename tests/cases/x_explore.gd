extends TestCase
## Floors to explore: core/tower/Wilds.gd grows them, core/tower/Country.gd knows the way. First the ground itself, then
## with people on it.


func title() -> String:
	return "Open country, no two alike, and nobody goes through a wall"


func _map(root: int, floor_num: int) -> FloorBlueprint:
	return TowerGenerator.blueprint(root, floor_num, "Standard", false, "", true, {}, true)


func _told(b: FloorBlueprint) -> String:
	return "%s %d %d" % [b.land.solid.hex_encode().md5_text(), b.land.start, b.land.goal]


func run() -> void:
	var floors: Array[int] = []
	for f: int in range(1, TowerGenerator.top_floor() + 1):
		if _map(7, f).land != null:
			floors.append(f)
	check(floors.size() >= 14, "%d floors are open country" % floors.size())
	same(_told(_map(7, floors[1])), _told(_map(7, floors[1])), "the same account finds the same floor")
	var seen: Dictionary = {}
	var cut_off: String = ""
	var short: int = 0
	var starts: Dictionary = {}
	var share: Array[float] = []
	var bad_spot: String = ""
	var all: int = 0
	for root: int in range(1, 7):
		for f: int in floors:
			var b: FloorBlueprint = _map(root * 977, f)
			var l: Country = b.land
			all += 1
			seen[_told(b)] = true
			if Wilds.steps(b, b.start_room).size() != b.rooms.size():
				cut_off = "%d on %d: a part nobody can get to" % [root, f]
			for r: int in l.sites.size():
				if l.at(l.sites[r]) != Country.OPEN or l.next(b.spawn_point(), l.sites[r]) == b.spawn_point() and r != b.start_room:
					cut_off = "%d on %d: no way to part %d" % [root, f, r]
			for d: Dictionary in b.finds + b.arms.map(func(a: Dictionary) -> Dictionary: return {"at": a["pos"]}):
				if l.at(d["at"]) != Country.OPEN:
					bad_spot = "%d on %d: %s" % [root, f, d]
			short += int(b.spawn_point().distance_to(b.objective_point()) < 12.0)
			var open: int = l.solid.count(Country.OPEN)
			share.append(float(open) / l.solid.size())
			var way: Vector2 = b.objective_point() - b.spawn_point()
			starts[("east" if way.x > 0 else "west") if absf(way.x) > absf(way.y) else "south" if way.y > 0 else "north"] = true
	same(seen.size(), all, "%d floors, no two alike" % all)
	same(cut_off, "", "every part can be walked to")
	same(bad_spot, "", "and nothing worth having lies in a rock")
	check(short < all * 0.05, "the goal is a walk away", "%d of %d are not" % [short, all])
	same(starts.size(), 4, "and it can lie in any direction")
	share.sort()
	print("    open ground: %.2f to %.2f of the land, half have over %.2f" % [share[0], share[-1], share[share.size() / 2]])
	check(share[0] > 0.2 and share[-1] < 0.9, "there is room to walk, and always something in the way")
	_walk_all(floors)
	_shove(floors)
	_eyes(floors)
	_fight()
	_saved()
	_point()
	_character()
	_home()
	_rounds(floors)
	finished = true


func _anywhere(l: Country, rng: DeterministicStream) -> Vector2:
	while true:
		var p: Vector2 = Vector2(rng.randf01(), rng.randf01()) * l.size()
		if l.at(p) == Country.OPEN and l.metres(l.sites[l.start], p) < 900.0:
			return p
	return Vector2.ZERO


## From anywhere to anywhere, with the simulator's own feet.
func _walk_all(floors: Array[int]) -> void:
	var lost: String = ""
	var through: String = ""
	var rng: DeterministicStream = DeterministicStream.new(5)
	var b: FloorBlueprint
	for n: int in 600:
		if n % 20 == 0:
			b = _map(100 + n / 20, floors[n / 20 % floors.size()])
		var sim: CombatSimulator = CombatSimulator.new()
		sim.bp = b
		var u: CombatUnit = CombatUnit.new()
		u.speed = 3.0
		u.pos = b.land.sites[rng.range_i(0, b.rooms.size() - 1)] if n % 3 == 0 else _anywhere(b.land, rng)       # in a corner behind a bush as well: that is where they once stood for good
		var goal: Vector2 = b.land.beside(_anywhere(b.land, rng), b.land.sites[rng.range_i(0, b.rooms.size() - 1)])
		if b.land.nearest(goal) != Vector2i(goal.floor()):
			goal = Vector2(b.land.nearest(goal)) + Vector2(0.5, 0.5)
		var left: int = 2400
		while u.pos.distance_to(goal) > 0.3 and left > 0:
			var was: Vector2 = u.pos
			sim._walk(u, goal, 0.05, 1.0)
			left -= 1
			if b.land.at(u.pos) != Country.OPEN or not b.land.open_line(was, u.pos):
				through = "%d: %s to %s" % [n, was, u.pos]
		if left == 0:
			lost += "%d on %d: at %s, wants %s; " % [n, b.floor_number, u.pos, goal]
	same(lost, "", "everybody gets where they are going")
	same(through, "", "round everything, through nothing")


## Hard knocks, in every direction and further than anything in the game throws anybody.
func _shove(floors: Array[int]) -> void:
	var rng: DeterministicStream = DeterministicStream.new(6)
	var bad: String = ""
	var sim: CombatSimulator = CombatSimulator.new()
	for n: int in 4000:
		if n % 250 == 0:
			sim.bp = _map(n, floors[n / 250 % floors.size()])
		var u: CombatUnit = CombatUnit.new()
		var before: Vector2 = _anywhere(sim.bp.land, rng)
		u.pos = before + Vector2.from_angle(rng.range_f(0.0, TAU)) * rng.range_f(0.2, 4.0)
		sim._keep_inside(u, before)
		if sim.bp.land.at(u.pos) != Country.OPEN or not _by_open_ground(sim.bp.land, before, u.pos):
			bad = "%s to %s" % [before, u.pos]
	same(bad, "", "four thousand hard knocks, and nobody ends up in a rock or behind a wall")


## Whether one place can be got to from another over open cells close by, gaps of half a metre and all.
func _by_open_ground(l: Country, from: Vector2, to: Vector2) -> bool:
	var goal: Vector2i = Vector2i((to / Country.CELL).floor())
	var edge: Array[Vector2i] = [Vector2i((from / Country.CELL).floor())]
	var been: Dictionary = {edge[0]: true}
	for step: int in 16:
		var next: Array[Vector2i] = []
		for c: Vector2i in edge:
			if c == goal:
				return true
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not been.has(c + d) and l.at((Vector2(c + d) + Vector2(0.5, 0.5)) * Country.CELL) == Country.OPEN:
					been[c + d] = true
					next.append(c + d)
		edge = next
	return been.has(goal)


## Sight goes both ways, over water and not through a wood.
func _eyes(floors: Array[int]) -> void:
	var rng: DeterministicStream = DeterministicStream.new(8)
	var one_way: int = 0
	var blind: int = 0
	var clear: int = 0
	for n: int in 1500:
		if n % 100 == 0:
			_last = _map(n, floors[n / 100 % floors.size()])
		var a: Vector2 = _anywhere(_last.land, rng)
		var c: Vector2 = a + Vector2.from_angle(rng.range_f(0.0, TAU)) * rng.range_f(3.0, 10.0)
		if _last.land.at(c) != Country.OPEN:
			continue
		one_way += int(_last.sees(a, c) != _last.sees(c, a))
		blind += int(not _last.sees(a, c))
		clear += int(_last.sees(a, c))
	same(one_way, 0, "whoever can be seen can see")
	check(blind > 50 and clear > 50, "some of it is out of sight, some is not", "%d and %d" % [blind, clear])


var _last: FloorBlueprint


# ------------------------------------------------------------------ and with people in it

func _in(seed_value: int, floor_num: int, maps: bool = true) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = maps
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, 4 + floor_num * 2, 3)
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	return s


func _fight() -> void:
	check(not account(3, 5).maps and _in(3, 4, false).raid.bp.rooms.is_empty(), "an older account keeps its strips until it is given maps")
	check(_in(3, 5).raid.bp.rooms.is_empty(), "and a boss keeps his arena")
	var s: GameSession = _in(3, 4)
	var sim: CombatSimulator = s.raid
	check(sim.bp.rooms.size() >= 4 and Explore.on(sim), "a plain floor is open country")
	var bot: TestBot = TestBot.new(s)
	var dark: bool = true
	var walls: bool = true
	while sim.outcome == "" and sim.ticks < 6000:
		sim.tick()
		if sim.ticks % 6 == 0:
			bot._command(sim)
		for i: int in sim.next_wave:
			dark = dark and Explore.seen(sim, sim.bp.enemy_squad_definitions[i]["room"])
		for u: CombatUnit in sim.units:
			walls = walls and (not u.active() or sim.bp.land.at(u.pos) == Country.OPEN)
	check(dark, "whoever has not been seen has not been met")
	check(walls, "and nobody ever stands in a tree or a wall")
	check(sim.outcome != "", "it comes to an end: %s after %.0f seconds" % [sim.outcome, sim.time])
	if sim.outcome == "clear":
		check(Explore.seen(sim, sim.bp.goal_room), "won at the goal")


## Written down in the middle, it ends as it would have; and it can be watched again.
func _saved() -> void:
	var s: GameSession = _in(11, 8)
	for i: int in 700:
		s.raid.tick()
	check(s.raid.outcome == "" and (s.raid.tour["seen"] as Array).size() > 1, "half way in")
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(var_to_bytes(back.to_dict()) == var_to_bytes(s.to_dict()), "read back it is the same to the byte")
	for i: int in 5000:
		if s.raid.outcome != "":
			break
		s.raid.tick()
		back.raid.tick()
	same([back.raid.outcome, back.raid.ticks, Rewatch.mark(back.raid)], [s.raid.outcome, s.raid.ticks, Rewatch.mark(s.raid)], "and ends the same way")
	Rewatch.end(s)
	var again: CombatSimulator = Rewatch.open(s)
	while again.outcome == "" and again.ticks < 6000:
		again.tick()
	check(Rewatch.same(s, again), "watched again it is the same fight on the same map")
	var old: GameSession = _in(11, 8, false)
	for i: int in 200:
		old.raid.tick()
	var d: Dictionary = old.to_dict()
	d["maps"] = true
	(d["raid"] as Dictionary).erase("tour")
	back = GameSession.from_dict(d)
	check(back.raid.bp.rooms.is_empty() and back.maps, "a fight that began on a strip ends on it, whatever comes after")


func _point() -> void:
	var s: GameSession = _in(21, 4)
	var sim: CombatSimulator = s.raid
	for m: Dictionary in sim.bp.enemy_squad_definitions:
		m["units"] = []
	var way: Array[int] = Wilds.way(sim.bp)
	var room: int = range(sim.bp.rooms.size()).filter(func(r: int) -> bool: return not way.has(r))[-1]
	check(not Explore.point(sim, Vector2(-4, 2))["ok"], "nobody goes off the map")
	check(s.point_way(sim.bp.rooms[room].get_center())["ok"], "they are shown a place")
	same((s.orders[-1] as Array).slice(1, 2), ["point"], "and a server would hear of it")
	for i: int in 3000:
		sim.tick()
		if (sim.tour["looked"] as Array).has(room) or sim.outcome != "":
			break
	check((sim.tour["looked"] as Array).has(room), "and go there, though it is off the way")
	same(int(sim.tour["told"]), -1, "after which they think for themselves again")
	sim.tour["told"] = room                  # pointed at while somebody was just stepping into it
	sim.tour["aim"] = room
	for f: Dictionary in Explore.lying(sim, room):
		f["by"] = sim.unit(0).hero.hero_id
	Explore.tick(sim, 0.05)
	check(int(sim.tour["told"]) == -1 and int(sim.tour["aim"]) != room, "and a place they are done with holds nobody")


## Bands who walk about: on open ground all the way, never by the door, heard before they are seen, and saved without a word about them.
func _rounds(floors: Array[int]) -> void:
	var bands: int = 0
	var off: String = ""
	var leap: float = 0.0
	var by_the_door: int = 0
	for root: int in range(1, 5):
		for f: int in floors:
			var sim: CombatSimulator = CombatSimulator.new()
			sim.bp = _map(root * 311, f)
			for w: Dictionary in sim.bp.enemy_squad_definitions.filter(func(d: Dictionary) -> bool: return d.has("round")):
				bands += 1
				var was: Vector2 = Explore.whereabouts(sim, w)
				by_the_door += int(was.distance_to(sim.bp.spawn_point()) < Explore.EYES and sim.bp.land.sees(was, sim.bp.spawn_point()))
				for i: int in 600:
					sim.time = i * 0.25
					var at: Vector2 = Explore.whereabouts(sim, w)
					leap = maxf(leap, was.distance_to(at) if i > 0 else 0.0)
					was = at
					if sim.bp.land.at(at) != Country.OPEN:
						off = "%d on %d: %s" % [root, f, at]
				sim.time = 0.0
	check(bands > floors.size(), "%d bands walk about on %d floors" % [bands, floors.size() * 4])
	same(off, "", "and never through anything")
	check(leap < 0.6, "at one pace", "%.2f m in a quarter of a second" % leap)
	same(by_the_door, 0, "nor do they stand at the door when it opens")
	var met: int = 0
	var heard: int = 0
	var apart: String = ""
	for n: int in 8:
		var s: GameSession = _in(300 + n, 4 + n % 3 * 2)
		var rounds: Array = s.raid.bp.enemy_squad_definitions.filter(func(d: Dictionary) -> bool: return d.has("round"))
		if rounds.is_empty() or not Explore.on(s.raid):
			continue
		var back: GameSession = null
		while s.raid.outcome == "" and s.raid.ticks < 5000:
			s.raid.tick()
			if back != null:
				back.raid.tick()
			elif s.raid.ticks == 400:
				back = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		heard += (s.raid.tour.get("heard", []) as Array).size()
		met += (s.raid.bp.enemy_squad_definitions.slice(0, s.raid.next_wave) as Array).filter(func(d: Dictionary) -> bool: return d.has("round")).size()
		if back != null and Rewatch.mark(back.raid) != Rewatch.mark(s.raid):
			apart += "%d; " % n
	print("    in eight fights %d of them were heard and %d met" % [heard, met])
	check(heard > 0 and met > 0, "they are heard, and now and then met")
	_joined()
	same(apart, "", "and a saved fight meets them where it would have")


## The same floors, the same people but for one thing.
func _character() -> void:
	var been: Dictionary = {}
	for nature: String in ["Reckless", "Timid"]:
		been[nature] = 0
		for n: int in 12:
			var s: GameSession = _in(40 + n, 4)
			for u: CombatUnit in s.raid.units:
				if u.hero != null:
					u.hero.personality_traits.assign([nature])
			for m: Dictionary in s.raid.bp.enemy_squad_definitions:
				m["units"] = []
			while s.raid.outcome == "" and s.raid.ticks < 5000:
				s.raid.tick()
			been[nature] += (s.raid.tour["looked"] as Array).size()
	print("    places looked into on twelve floors: ", been)
	check(int(been["Reckless"]) > int(been["Timid"]) * 1.3, "the bold look into far more than the timid")


func _home() -> void:
	var s: GameSession = _in(51, 4)
	for f: Dictionary in s.raid.tour["finds"]:
		f["by"] = s.heroes[1].hero_id
	var name: String = s.heroes[1].given_name()
	s.heroes.remove_at(1)
	var gold: int = s.citadel.gold
	var r: Dictionary = {"dead": []}
	s.raid.outcome = "wipe"
	Explore.bring_home(s, r)
	check(not r.has("finds") and s.citadel.gold == gold, "what nobody carries out stays there")
	s.raid.outcome = "clear"
	Explore.bring_home(s, r)
	same((r["finds"] as Array).size(), (s.raid.tour["finds"] as Array).size(), "what they found comes home")
	check((r["finds"] as Array).all(func(f: Dictionary) -> bool: return f["by"] == name), "under the name of whoever found it, dead or not")
	var worth: int = 0
	for f: Dictionary in r["finds"]:
		worth += int(f["gold"])
	same(s.citadel.gold - gold, worth, "and is paid once")


## The living floors add animals to a band that walks. They have no place in it of their own, and the band still has to come.
func _joined() -> void:
	var tried: int = 0
	var came: int = 0
	for n: int in 12:
		var sim: CombatSimulator = _in(340 + n, 4 + n % 3 * 2).raid
		for w: Dictionary in sim.bp.enemy_squad_definitions.filter(func(d: Dictionary) -> bool: return d.has("round")):
			(w["units"] as Array).append({"kind": w["units"][0]["kind"], "at": sim.bp.land.sites[int(w["room"])]})
			sim.quiet = 1000.0
			var at: Vector2 = Explore.whereabouts(sim, w)
			(sim.in_it(0)[0] as CombatUnit).pos = at
			tried += 1
			came += int(sim.in_it(1).is_empty() and Explore._run_into(sim, w) and (w["units"][-1]["at"] as Vector2).distance_to(at) < 4.0)
	check(tried > 0 and came == tried, "somebody who joined them later does not hold them up", "%d of %d" % [came, tried])
