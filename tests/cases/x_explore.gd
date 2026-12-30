extends TestCase
## Floors to explore: core/tower/FloorRooms.gd. The ground itself, before anybody fights on it.


func title() -> String:
	return "Rooms on every side, more ways than one, and nobody goes through a wall"


func _map(root: int, floor_num: int) -> FloorBlueprint:
	var b: FloorBlueprint = FloorBlueprint.new()
	b.floor_number = floor_num
	FloorRooms.lay(b, root)
	return b


func _told(b: FloorBlueprint) -> String:
	return var_to_str([b.size, b.rooms, b.cells, b.sides, b.start_room, b.goal_room])


func run() -> void:
	same(_told(_map(7, 4)), _told(_map(7, 4)), "the same account finds the same floor")
	var seen: Dictionary = {}
	var whole: bool = true
	var both: bool = true
	var looped: int = 0
	var ended: int = 0
	var long: int = 0
	var apart: bool = true
	var fits: bool = true
	var starts: Dictionary = {}
	var all: int = 0
	for root: int in range(1, 21):
		for f: int in range(1, 31):
			var b: FloorBlueprint = _map(root, f)
			all += 1
			seen[_told(b)] = true
			whole = whole and FloorRooms.steps(b, b.start_room).size() == b.rooms.size()
			var openings: int = 0
			for r: int in b.rooms.size():
				openings += (b.room_nav_graph[r] as Array).size()
				for d: Dictionary in b.room_nav_graph[r]:
					both = both and (b.room_nav_graph[d["to"]] as Array).any(func(o: Dictionary) -> bool: return o["to"] == r and o["at"] == d["at"])
				fits = fits and b.room_of(b.rooms[r].get_center()) == r
			looped += int(openings / 2 >= b.rooms.size())
			ended += int(not FloorRooms.dead_ends(b).is_empty())
			long += int(FloorRooms.way(b).size() >= int(FloorRooms.table()["way"]))
			apart = apart and b.start_room != b.goal_room
			var from: Vector2 = b.spawn_point() / b.size
			var to: Vector2 = b.objective_point() / b.size
			starts[("east" if to.x > from.x else "west") if absf(to.x - from.x) > absf(to.y - from.y) else "south" if to.y > from.y else "north"] = true
			for s: Dictionary in b.sides:
				if s["gap_to"] > s["gap_from"]:
					fits = fits and s["gap_from"] > s["from"] + 1.0 and s["gap_to"] < s["to"] - 1.0
	same(seen.size(), all, "six hundred floors, no two alike")
	check(whole, "every room can be reached")
	check(both, "and every opening goes both ways")
	check(fits, "openings keep clear of the corners, and a room knows its own middle")
	same(looped, all, "there is always a way round somewhere")
	print("    dead ends on %d, long enough %d of %d" % [ended, long, all])
	check(ended > all * 0.95, "nearly always a dead end")
	check(long > all * 0.95, "nearly always four rooms or more to the goal")
	check(apart, "the goal is never where they come in")
	same(starts.size(), 4, "and it can lie in any direction")
	_walk_all()
	_shove()
	_fight()
	_saved()
	_point()
	_character()
	_home()
	finished = true


## From anywhere to anywhere, with the simulator's own feet.
func _walk_all() -> void:
	var lost: String = ""
	var through: String = ""
	var rng: DeterministicStream = DeterministicStream.new(5)
	for n: int in 60:
		var b: FloorBlueprint = _map(100 + n, 1 + n % 30)
		var sim: CombatSimulator = CombatSimulator.new()
		sim.bp = b
		var u: CombatUnit = CombatUnit.new()
		u.speed = 3.0
		var from: Rect2 = b.rooms[rng.range_i(0, b.rooms.size() - 1)].grow(-0.8)
		var to: Rect2 = b.rooms[rng.range_i(0, b.rooms.size() - 1)].grow(-0.8)
		u.pos = from.position + from.size * Vector2(rng.randf01(), rng.randf01())
		var goal: Vector2 = to.position + to.size * Vector2(rng.randf01(), rng.randf01())
		var left: int = 1200
		while u.pos.distance_to(goal) > 0.3 and left > 0:
			var was: Vector2 = u.pos
			sim._walk(u, goal, 0.05, 1.0)
			left -= 1
			if b.room_of(was) != b.room_of(u.pos) and not _open(b, was, u.pos):
				through = "%d: %s to %s" % [n, was, u.pos]
		if left == 0:
			lost = "%d: at %s, wants %s" % [n, u.pos, goal]
	same(lost, "", "everybody gets where they are going")
	same(through, "", "and always through an opening")


func _open(b: FloorBlueprint, was: Vector2, now: Vector2) -> bool:
	return (b.room_nav_graph[b.room_of(was)] as Array).any(func(d: Dictionary) -> bool:
		return d["to"] == b.room_of(now) and (d["at"] as Vector2).distance_to(now) < 2.3)


## Hard knocks, in every direction and further than anything in the game throws anybody.
func _shove() -> void:
	var rng: DeterministicStream = DeterministicStream.new(6)
	var bad: String = ""
	for n: int in 4000:
		var b: FloorBlueprint = _map(n % 40, 1 + n % 30) if n % 100 == 0 or n == 0 else _last
		_last = b
		var sim: CombatSimulator = CombatSimulator.new()
		sim.bp = b
		var u: CombatUnit = CombatUnit.new()
		var room: int = rng.range_i(0, b.rooms.size() - 1)
		var box: Rect2 = b.rooms[room].grow(-0.7)
		var before: Vector2 = box.position + box.size * Vector2(rng.randf01(), rng.randf01())
		u.pos = before + Vector2.from_angle(rng.range_f(0.0, TAU)) * rng.range_f(0.2, 4.0)
		sim._keep_inside(u, before)
		var now: int = b.room_of(u.pos)
		if now != room and not (b.room_nav_graph[room] as Array).any(func(d: Dictionary) -> bool: return d["to"] == now):
			bad = "%s to %s" % [before, u.pos]
	same(bad, "", "four thousand hard knocks, and nobody ends up behind a wall")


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
	check(sim.bp.rooms.size() >= 4 and Explore.on(sim), "a plain floor is rooms")
	var bot: TestBot = TestBot.new(s)
	var dark: bool = true
	var walls: bool = true
	while sim.outcome == "" and sim.ticks < 6000:
		sim.tick()
		if sim.ticks % 6 == 0:
			bot._command(sim)
		for i: int in sim.next_wave:
			dark = dark and Explore.seen(sim, sim.bp.enemy_squad_definitions[i]["room"])
		for u: CombatUnit in sim.in_it(0):
			walls = walls and Explore.seen(sim, sim.bp.room_of(u.pos))
	check(dark, "whoever has not been seen has not been met")
	check(walls, "and nobody stands in a room nobody has seen")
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
	var room: int = FloorRooms.dead_ends(sim.bp)[0]
	check(not Explore.point(sim, Vector2(-4, 2))["ok"], "nobody goes off the map")
	check(s.point_way(sim.bp.rooms[room].get_center())["ok"], "they are shown a room")
	same((s.orders[-1] as Array).slice(1, 2), ["point"], "and a server would hear of it")
	for i: int in 3000:
		sim.tick()
		if (sim.tour["looked"] as Array).has(room) or sim.outcome != "":
			break
	check((sim.tour["looked"] as Array).has(room), "and go there, though it is a dead end")
	same(int(sim.tour["told"]), -1, "after which they think for themselves again")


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
	print("    rooms looked into on twelve floors: ", been)
	check(int(been["Reckless"]) > int(been["Timid"]) * 1.3, "the bold look into far more rooms than the timid")


func _home() -> void:
	var s: GameSession = _in(51, 4)
	for f: Dictionary in s.raid.tour["finds"]:
		f["by"] = s.heroes[1].hero_id
	var gold: int = s.citadel.gold
	var r: Dictionary = {"dead": []}
	s.raid.outcome = "wipe"
	Explore.bring_home(s, r)
	check(not r.has("finds") and s.citadel.gold == gold, "what nobody carries out stays there")
	s.raid.outcome = "clear"
	Explore.bring_home(s, r)
	same((r["finds"] as Array).size(), (s.raid.tour["finds"] as Array).size(), "what they found comes home")
	var worth: int = 0
	for f: Dictionary in r["finds"]:
		worth += int(f["gold"])
	same(s.citadel.gold - gold, worth, "and is paid once")

