extends TestCase
## The Tower takes its look and, from Floor 4, its air from the world the account's people come out of.


func title() -> String:
	return "The Tower follows the world: its look, its air, and older accounts as they were"


func run() -> void:
	_rows()
	_seeds()
	_ground()
	_saved()
	finished = true


func _rows() -> void:
	var t: Dictionary = Tables.table("tower_worlds")
	var short: Array[String] = []
	for land: Dictionary in Tables.table("one_world")["lands"]:
		if not t["lands"].has(land["kind"]):
			short.append(land["kind"])
	for e: String in (Tables.table("one_world")["ends"] as Dictionary):
		if not t["ends"].has(e) or not t["rules"].has(t["ends"][e]["rule"]):
			short.append(e)
	for id: String in t["rules"]:
		if id != "_note" and (str(t["rules"][id]["text"]) == "" or str(t["rules"][id]["name"]) == ""):
			short.append(id)
	check(short.is_empty(), "every land and every ending has a look, and every ending a rule with words", ", ".join(short))


func _seeds() -> void:
	var looks: Dictionary = {}
	var ends: Dictionary = {}
	for i: int in 60:
		var a: Dictionary = TowerWorld._make(i, 8)
		looks[str([a["ground"], a["light"], a["cover"]])] = true
		ends[a["end"]] = true
	same(str(TowerWorld._make(9, 8)), str(TowerWorld._make(9, 8)), "a seed gives the same Tower twice")
	same(looks.size(), 60, "sixty accounts climb sixty different Towers")
	check(ends.size() > 10, "under most of the endings", str(ends.size()))
	check(TowerWorld.air(5, 3).is_empty() and not TowerWorld.air(5, 4).is_empty(), "the air begins to matter on Floor 4")


## The rest of a floor is where it was, and what is added lies clear of the walls.
## Only the names of the elites are the world's own now: Keepers.mark, checked in x_keepers.
func _waves(b: FloorBlueprint) -> String:
	return str(b.enemy_squad_definitions.map(func(w: Dictionary) -> Array:
		return [w["at_x"], w["side"], (w["units"] as Array).map(func(u: Dictionary) -> Array: return [u["kind"], u["at"], u.has("elite")])]))


func _ground() -> void:
	var bad: Array[String] = []
	var moved: Array[String] = []
	for i: int in 40:
		for f: int in range(1, TowerGenerator.top_floor() + 1):
			var was: FloorBlueprint = TowerGenerator.blueprint(i, f, "Standard")
			var now: FloorBlueprint = TowerGenerator.blueprint(i, f, "Standard", false, "", true)
			if str([was.walls, was.size, _waves(was), was.boss_title]) != str([now.walls, now.size, _waves(now), now.boss_title]):
				moved.append("%d/%d" % [i, f])
			for m: Vector3 in now.mud:
				if not was.mud.has(m) and (m.x - m.z < 0.0 or m.x + m.z > now.size.x or m.y - m.z < 0.0 or m.y + m.z > now.size.y
						or now.walls.any(func(w: Dictionary) -> bool: return absf(float(w["x"]) - m.x) < m.z)):
					bad.append("%d/%d" % [i, f])
	check(bad.is_empty(), "added mud lies on the floor and clear of every wall", ", ".join(bad.slice(0, 5)))
	check(moved.is_empty(), "and nothing else on the floor moves", ", ".join(moved.slice(0, 5)))


func _saved() -> void:
	var r: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_raid.sav")
	var old: GameSession = GameSession.from_dict(r["data"])
	check(not old.tower_air and old.raid.bp.air.is_empty(), "a 0.1 raid goes on in the air it began in")
	var s: GameSession = GameSession.create(77, "Standard")
	s.one_world = true
	HomeDimension.begin(s)
	check(s.tower_air and GameSession.from_dict(s.to_dict()).tower_air, "a new account's Tower keeps its air when it is saved")
