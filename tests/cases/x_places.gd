extends TestCase
## What a floor to explore used to be: core/tower/Places.gd, data/places.json and render/arena/Ruins.gd. And what surrounds
## it: old accounts that get maps, and the order that points somewhere. Nothing here asks how the ground is laid out.

const ROOTS: int = 24
const SPOTS: Array[Vector2] = [Vector2(0.15, 0.85), Vector2(0.85, 0.15), Vector2(0.5, 0.5), Vector2(0.15, 0.15), Vector2(0.85, 0.85)]

var _floors: Array[int] = []             # the ones laid out as places
var _all: Array[Array] = []              # one account a row, its floors in order


func title() -> String:
	return "Every floor to explore was a place once, and hardly ever the same one"


func run() -> void:
	_table()
	_survey()
	_uses()
	_towns()
	_landmarks()
	_drawn()
	_old_accounts()
	_old_fight()
	_pointed()
	finished = true


func _place(root: int, floor_num: int) -> FloorBlueprint:
	return TowerGenerator.blueprint(root, floor_num, "Standard", false, "", true, {}, true)


func _told(b: FloorBlueprint) -> String:
	return var_to_str([b.place, b.uses])


## Every word in the table leads somewhere.
func _table() -> void:
	var t: Dictionary = Places.table()
	var lands: Array = (Tables.table("floors_1_20")["lands"] as Array).map(func(l: Dictionary) -> String: return l["name"])
	var bad: Array[String] = []
	for k: String in t["kinds"]:
		var row: Dictionary = t["kinds"][k]
		for l: String in row["lands"]:
			if not lands.has(l):
				bad.append("%s: land %s" % [k, l])
		for u: String in row["uses"]:
			if not (t["uses"] as Dictionary).has(u):
				bad.append("%s: use %s" % [k, u])
	for u: String in t["uses"]:
		var find: String = t["uses"][u]["find"]
		if find != "" and not (Wilds.table()["finds"] as Dictionary).has(find):
			bad.append("%s: find %s" % [u, find])
		if not (t["kinds"] as Dictionary).values().any(func(row: Dictionary) -> bool: return (row["uses"] as Dictionary).has(u)):
			bad.append("%s: nobody has such a room" % u)
	same(bad, [] as Array[String], "every land, use and find named in the table exists")


func _survey() -> void:
	for f: int in range(1, TowerGenerator.top_floor() + 1):
		if not _place(1, f).place.is_empty():
			_floors.append(f)
	var again: bool = true
	var whole: Dictionary = {}
	var makeup: Dictionary = {}
	var names: Dictionary = {}
	var kinds: Dictionary = {}
	var fates: Dictionary = {}
	var walls: Dictionary = {}
	var ages: Dictionary = {}
	var suits: bool = true
	var pairs: int = 0
	var alike: Dictionary = {"whole": 0, "makeup": 0, "kind": 0}
	for i: int in ROOTS:
		var root: int = 1 + i * 7919
		var row: Array[FloorBlueprint] = []
		for f: int in _floors:
			var b: FloorBlueprint = _place(root, f)
			var p: Dictionary = b.place
			again = again and _told(b) == _told(_place(root, f))
			whole[_told(b)] = true
			makeup[_made(b)] = true
			names[p["name"]] = true
			for pair: Array in [[kinds, "kind"], [fates, "fate"], [walls, "walls"], [ages, "age"]]:
				pair[0][p[pair[1]]] = int((pair[0] as Dictionary).get(p[pair[1]], 0)) + 1
			suits = suits and (Places.table()["kinds"][p["kind"]]["lands"] as Array).has(b.biome_type)
			if not row.is_empty():
				pairs += 1
				alike["whole"] += int(_told(b) == _told(row[-1]))
				alike["makeup"] += int(_made(b) == _made(row[-1]))
				alike["kind"] += int(p["kind"] == row[-1].place["kind"])
			row.append(b)
		_all.append(row)
	var count: int = ROOTS * _floors.size()
	print("    %d accounts, %d floors each: %d places, %d whole ones differ, %d of kind, fate, age and walls together, %d names" % [ROOTS, _floors.size(), count, whole.size(), makeup.size(), names.size()])
	print("    kinds ", kinds)
	print("    fates ", fates)
	print("    walls ", walls, " ages ", ages)
	print("    of %d times one floor to the next: same kind %d, same kind, fate, age and walls %d, same altogether %d" % [pairs, alike["kind"], alike["makeup"], alike["whole"]])
	check(count >= 300 and again, "the same seed and floor give the same place twice, %d times" % count)
	same(whole.size(), count, "no two of them are the same place")
	check(names.size() > count * 0.7, "and most have a name of their own", "%d of %d" % [names.size(), count])
	same(_sorted(kinds.keys()), _sorted((Places.table()["kinds"] as Dictionary).keys()), "every kind of place turns up")
	same(_sorted(fates.keys()), _sorted((Places.table()["fates"] as Dictionary).keys()), "every end")
	same(_sorted(ages.keys()), _sorted((Places.table()["ages"] as Dictionary).keys()), "every age")
	var of: Dictionary = {}
	for row: Dictionary in (Places.table()["kinds"] as Dictionary).values():
		for w: String in row["walls"]:
			of[w] = true
	same(_sorted(walls.keys()), _sorted(of.keys()), "and every sort of wall")
	same(alike["whole"], 0, "no account finds the same place on two floors running")
	check(suits, "and every kind suits the land it lies in")


func _made(b: FloorBlueprint) -> String:
	return "%s %s %s %s" % [b.place["kind"], b.place["fate"], b.place["age"], b.place["walls"]]


func _sorted(of: Array) -> Array:
	var out: Array = of.duplicate()
	out.sort()
	return out


## What the parts of a place were for.
func _uses() -> void:
	var none: String = ""
	var unknown: String = ""
	var early: String = ""
	for row: Array in _all:
		for b: FloorBlueprint in row:
			var own: Dictionary = Places.table()["kinds"][b.place["kind"]]["uses"]
			if b.uses.is_empty():
				none = str(b.place)
			var turn: Dictionary = {}
			for u: String in b.uses:
				if not own.has(u) or not (Places.table()["uses"] as Dictionary).has(u):
					unknown = "%s in %s" % [u, b.place]
				if turn.size() == own.size():
					turn.clear()
				if turn.has(u):
					early = "%s in %s" % [u, b.uses]
				turn[u] = true
	same(none, "", "every place was used for something")
	same(unknown, "", "for things the table knows, and this kind of place has")
	same(early, "", "and for nothing twice before everything else had its turn")


## A world with a history of its own lends its towns to every second floor.
func _towns() -> void:
	var s: GameSession = GameSession.begin(4711, "Standard")
	check(s.maps, "a new account has maps from the start")
	var towns: Array = (Annals.of(s.root)["events"] as Array).map(func(e: Dictionary) -> String: return e["town"])
	var ok: bool = s.lived
	var count: int = 0
	var torn: String = ""
	for f: int in _floors:
		var b: FloorBlueprint = s.floor_preview(f)
		if b.place.is_empty():               # its history can put something there that keeps the old ground
			continue
		if b.lore.has("event") and b.place["name"] != towns[b.lore["event"]]:
			torn += "%d is %s and %s; " % [f, b.place["name"], towns[b.lore["event"]]]
		if f % 2 == 0 and not Lore.mood(s, f).is_empty():
			count += 1
			ok = ok and towns.has(b.place["name"]) and str(b.place["text"]).begins_with(b.place["name"])
	check(ok and count > 0, "%d of its floors are towns out of its own history" % count)
	same(torn, "", "and what the ground is called is what its history calls it")


## Draws one word alone and says whether anything came of it.
func _comes(s: ArenaSet, what: String, prop: bool) -> bool:
	s._k = ArenaKit.new()
	var had: int = s._doodads.size()
	var at: Vector2 = s._bp.size / 2.0
	if prop:
		Ruins.stand(s, what, at)
	else:
		Ruins.leave(s, what, at)
	return not s._k._points.is_empty() or s._doodads.size() > had


## Every word for a thing is one that Ruins draws, on the field, where it is asked for.
func _drawn() -> void:
	var host: Node3D = Node3D.new()
	var s: ArenaSet = ArenaSet.build(host, _place(1, 4), 12.0)
	check(s.world.is_empty() and s.dust().a > 0.0, "a floor from before accounts had a world still raises dust")
	check(not _comes(s, "no such thing", true) and not _comes(s, "no such thing", false), "a word nobody knows draws nothing")
	var props: Dictionary = {}
	var leaves: Dictionary = {}
	for u: Dictionary in (Places.table()["uses"] as Dictionary).values():
		for what: String in u["props"]:
			props[what] = true
	for f: Dictionary in (Places.table()["fates"] as Dictionary).values():
		leaves.merge(f["leaves"])
	var no_prop: Dictionary = {}
	var no_leaf: Dictionary = {}
	for age: String in Places.table()["ages"]:
		for fate: String in ["burnt", "left"]:
			s._bp.place.merge({"age": age, "fate": fate}, true)
			for what: String in props:
				if not _comes(s, what, true):
					no_prop[what] = true
			for what: String in leaves:
				if not _comes(s, what, false):
					no_leaf[what] = true
	same(no_prop.keys(), [], "all %d things that stand in such places are drawn" % props.size())
	same(no_leaf.keys(), [], "and all %d that were left behind" % leaves.size())
	host.free()


# ------------------------------------------------------------------ old accounts, and the order

func _old_accounts() -> void:
	for f: String in ["base", "raid"]:
		var d: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_%s.sav" % f)["data"]
		var s: GameSession = GameSession.from_dict(d)
		check(not d.has("maps") and s.maps, "0.1, %s: a save that never heard of maps loads, and has them from now on" % f)
		check(not s.floor_preview(4).place.is_empty(), "0.1, %s: the next plain floor is a place" % f)
		if s.raid != null:
			check(s.raid.bp.place.is_empty() and not Explore.on(s.raid), "its fight goes on where it began")


func _up(seed_value: int, floor_num: int, maps: bool) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = maps
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, 34, 4)
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	return s


func _old_fight() -> void:
	var s: GameSession = _up(31, 6, false)
	for i: int in 200:
		s.raid.tick()
	check(s.raid.outcome == "" and s.raid.bp.place.is_empty(), "a fight on the old ground, half way")
	var d: Dictionary = bytes_to_var(var_to_bytes(s.to_dict()))
	d.erase("maps")
	(d["raid"] as Dictionary).erase("tour")
	var back: GameSession = GameSession.from_dict(d)
	check(back.maps and back.raid.bp.place.is_empty(), "read back it is still on the old ground")
	while s.raid.outcome == "" and s.raid.ticks < FightRecord.LONGEST:
		s.raid.tick()
		back.raid.tick()
	check(s.raid.outcome != "", "it comes to an end: %s after %.0f seconds" % [s.raid.outcome, s.raid.time])
	same([back.raid.outcome, back.raid.ticks, Rewatch.mark(back.raid)], [s.raid.outcome, s.raid.ticks, Rewatch.mark(s.raid)], "the one it would have had")
	check(back.raid.bp.place.is_empty() and not Explore.on(back.raid), "on the old ground to the last")
	back.finish_expedition()
	same([back.raid == null, back.floors_cleared], [true, 6], "everybody is home and the floor is won")
	back.decision = {}
	calm(back)
	for h: HeroData in back.heroes:
		WayTrialRun.ready_for(h, 34, 4)
	var r: Dictionary = back.start_expedition(7, ids(back), back.heroes[0].hero_id)
	check(r["ok"] and back.raid != null and Explore.on(back.raid) and not back.raid.bp.place.is_empty(), "and the next floor is a map", str(r))


## Through GameState, as a tap on the corner map does it, and then once more from what was written down.
func _pointed() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: bool = g.autosave
	var before_that: Variant = g.session
	g.autosave = false
	var s: GameSession = _up(21, 4, true)
	var start: Dictionary = bytes_to_var(var_to_bytes(s.to_dict()))
	g.session = s
	check(not g.point_way(Vector2(-4, 2))["ok"] and s.orders.is_empty(), "off the map there is nothing to point at, and nothing is written down")
	g.paused = true
	check(not g.point_way(s.raid.bp.objective_point())["ok"] and s.orders.is_empty(), "nor while the game stands still")
	g.paused = false
	var given: int = 0
	var tried: int = 0
	while s.raid.outcome == "" and s.raid.ticks < FightRecord.LONGEST:
		if s.raid.ticks % 200 == 0:          # here and there on the map. What they say no to is not written down
			given += int(g.point_way(s.raid.bp.size * SPOTS[tried % SPOTS.size()])["ok"])
			tried += 1
		s.raid.tick()
	g.session = before_that
	g.autosave = kept
	check(s.raid.outcome != "" and given > 1, "%d of %d orders taken, and it is over: %s" % [given, tried, s.raid.outcome])
	same(s.orders.map(func(o: Array) -> String: return o[1]), range(given).map(func(_i: int) -> String: return "point"), "each of them was written down")
	var there: Array = JSON.parse_string(JSON.stringify(s.orders, "", true, true))
	same(CommandGate.orders_problem(there, 0, s.raid.ticks), "", "in words a server takes")
	var again: GameSession = GameSession.from_dict(start.duplicate(true))
	same(FightRecord.play(again, there, 0, s.raid.ticks), given, "given again they are all used")
	check(var_to_bytes(again.raid.to_dict()) == var_to_bytes(s.raid.to_dict()), "and the fight is the same to the last number", "%s %d against %s %d" % [again.raid.outcome, again.raid.ticks, s.raid.outcome, s.raid.ticks])
	var alone: GameSession = GameSession.from_dict(start.duplicate(true))
	FightRecord.play(alone, [], 0, s.raid.ticks)
	check(var_to_bytes(alone.raid.to_dict()) != var_to_bytes(s.raid.to_dict()), "without them it is another fight")


## Something tall on every one of them, where nobody walks, the same each time; and every kind of place has its own.
func _landmarks() -> void:
	var t: Dictionary = Places.table()
	check((t["kinds"] as Dictionary).keys().all(func(k: String) -> bool: return (t["landmarks"] as Dictionary).has(k)), "every kind of place has a landmark of its own")
	var none: int = 0
	var bad: int = 0
	var forms: Dictionary = {}
	var n: int = 0
	for root: int in range(300, 306):
		for f: int in [2, 4, 7]:
			var b: FloorBlueprint = _place(root, f)
			if b.land == null:
				continue
			n += 1
			var m: Dictionary = Places.landmark(b)
			if m.is_empty():
				none += 1
				continue
			forms[m["form"]] = true
			bad += int(b.land.walkable(Vector2i((m["at"] as Vector2).floor())) or m != Places.landmark(_place(root, f)))
	check(n > 10 and none <= n / 10, "nearly every floor has room for it", "%d of %d without" % [none, n])
	check(bad == 0 and forms.size() >= 5, "it stands where nobody walks, always in the same place", "%d bad, %s" % [bad, forms.keys()])
