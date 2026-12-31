extends TestCase
## What lives on the floors while nobody is there, the weather, and what stays of what your people did to the land.


func title() -> String:
	return "The floors go on living between two visits, and remember what was done to them"


func run() -> void:
	_years()
	_moves()
	_weather()
	_floor()
	_visit()
	_saved()
	finished = true


func _account(won: int = 9) -> GameSession:
	var s: GameSession = account(23)
	calm(s)
	s.maps = true
	s.floors_cleared = won
	return s


func _days(s: GameSession, n: int) -> void:
	for i: int in n:
		s.clock.hours += 24
		Wild.dawn(s)


func _years() -> void:
	var s: GameSession = _account(30)
	var low: float = 9.0
	var high: float = 0.0
	var sum: float = 0.0
	var moved: Dictionary = {}
	var from: int = Time.get_ticks_usec()
	for d: int in 400:
		_days(s, 1)
		for f: int in range(1, 31):
			var r: Dictionary = Wild.of(s, f)
			low = minf(low, minf(r["folk"], r["beasts"]))
			high = maxf(high, maxf(r["folk"], r["beasts"]))
			sum += float(r["folk"]) / 12000.0
			if r.has("from"):
				moved[f] = true
	var ms: float = (Time.get_ticks_usec() - from) / 400000.0
	check(low >= 0.15 and high <= 1.6 and sum > 0.75 and sum < 1.3, "400 days on 30 floors: nobody dies out, nothing overruns the Tower", "%.2f to %.2f, %.2f on average" % [low, high, sum])
	check(moved.size() >= 5, "and they do move about", "%d floors" % moved.size())
	check(ms < 6.0, "one day costs next to nothing", "%.2f ms" % ms)
	check(var_to_bytes(s.wild).size() < 9000, "nor does keeping it", "%d bytes" % var_to_bytes(s.wild).size())


## A floor that was cut down is found again by those next door.
func _moves() -> void:
	var s: GameSession = _account(9)
	_days(s, 3)
	Wild._row(s, 5)["folk"] = 0.15
	Wild._row(s, 5)["beasts"] = 0.15
	Wild._row(s, 5)["food"] = 1.2
	Wild._row(s, 5)["hit"] = s.clock.day()
	check(Wild.lines(s, 5).any(func(l: Array) -> bool: return str(l[0]).contains("today")), "a floor that was cut down is empty for a while, and says whose doing that is", str(Wild.lines(s, 5)))
	var before: float = Wild.of(s, 5)["folk"]
	_days(s, 6)
	var r: Dictionary = Wild.of(s, 5)
	check(float(r["folk"]) > before + 0.15 and int(r.get("from", 0)) in [4, 6], "then others move in from next door", str(r))
	r["folk"] = 1.5
	check(Wild.lines(s, 5).any(func(l: Array) -> bool: return str(l[0]).contains("came from Floor")), "and it says where they came from")
	check(int(Wild.of(s, 10).get("from", 0)) == 0 and not Wild.floors(s).has("10"), "a floor nobody has won is as it was made")
	var t: GameSession = _account(9)
	t.wild["day"] = t.clock.day()
	t.clock.hours += 24 * 6
	Wild.dawn(t)
	var u: GameSession = _account(9)
	u.wild["day"] = u.clock.day()
	_days(u, 6)
	same(t.wild, u.wild, "six days at once come out like six days one by one")


func _weather() -> void:
	var s: GameSession = _account(30)
	var seen: Dictionary = {}
	for d: int in 300:
		var w: String = Wild.weather(s, 3, d)
		seen[w] = int(seen.get(w, 0)) + 1
		if w != Wild.weather(s, 8, d) or Wild.weather(s, 25, d) != "clear":
			seen["bad"] = true
	check(seen.size() == 5 and not seen.has("bad") and int(seen["clear"]) > 80, "the weather changes, and is the same for a whole land", str(seen))
	for w: String in Wild.table()["weather"]:
		var bp: FloorBlueprint = TowerGenerator.blueprint(s.root, 4, s.difficulty, true, "", s.tower_air, {} if w == "clear" else {"wild": {"weather": w}}, true)
		var plain: FloorBlueprint = TowerGenerator.blueprint(s.root, 4, s.difficulty, true, "", s.tower_air, {}, true)
		same([bp.air.get("shots", 1.0) != plain.air.get("shots", 1.0), bp.air.get("breath", 1.0) != plain.air.get("breath", 1.0)], [w in ["rain", "fog", "wind"], w == "heat"], "%s does what it says" % w)
		same(bp.enemy_squad_definitions, plain.enemy_squad_definitions, "%s changes nobody who stands there" % w)


func _count(b: FloorBlueprint) -> Dictionary:
	var out: Dictionary = {"all": 0}
	for w: Dictionary in b.enemy_squad_definitions:
		for u: Dictionary in w["units"]:
			out["all"] += 1
			out[u["kind"]] = int(out.get(u["kind"], 0)) + 1
	return out


func _floor() -> void:
	var s: GameSession = _account(30)
	var bad: Array[String] = []
	for f: int in range(1, 31):
		var plain: FloorBlueprint = TowerGenerator.blueprint(s.root, f, s.difficulty, true, "", s.tower_air, {}, true)
		var usual: int = _count(plain)["all"]
		var few: FloorBlueprint = TowerGenerator.blueprint(s.root, f, s.difficulty, true, "", s.tower_air, {"wild": {"folk": 0.15, "beasts": 0.2}}, true)
		var many: FloorBlueprint = TowerGenerator.blueprint(s.root, f, s.difficulty, true, "", s.tower_air, {"wild": {"folk": 1.6, "beasts": 0.2}}, true)
		var beasts: FloorBlueprint = TowerGenerator.blueprint(s.root, f, s.difficulty, true, "", s.tower_air, {"wild": {"folk": 1.0, "beasts": 1.5}}, true)
		if plain.mission_mode == "Boss":
			if _count(few) != _count(plain) or _count(many) != _count(plain):
				bad.append("boss floor %d" % f)
			continue
		if _count(few)["all"] > usual or _count(few)["all"] < ceili(usual * 0.55) - 1 or _count(many)["all"] < usual or _count(many)["all"] > ceili(usual * 1.31) or _count(beasts)["all"] > usual + 2:
			bad.append("%d: %d, %d, %d of %d" % [f, _count(few)["all"], _count(many)["all"], _count(beasts)["all"], usual])
		if few.enemy_squad_definitions.any(func(w: Dictionary) -> bool: return (w["units"] as Array).is_empty()):
			bad.append("%d: an empty band" % f)
		var first: FloorBlueprint = TowerGenerator.blueprint(s.root, f, s.difficulty, false, "", s.tower_air, {"wild": {"folk": 0.15, "beasts": 1.5}}, true)
		if _count(first) != _count(TowerGenerator.blueprint(s.root, f, s.difficulty, false, "", s.tower_air, {}, true)):
			bad.append("%d: the first visit" % f)
	check(bad.is_empty(), "30 floors: fewer and more of them stand there, within bounds; bosses and first visits stay as they were", str(bad))


func _visit() -> void:
	var s: GameSession = _account(9)
	_days(s, 2)
	Wild._row(s, 4)["after"] = {"what": "house 0", "day": s.clock.day() - 2}
	s.start_expedition(4, ids(s), s.heroes[0].hero_id)
	check(s.raid.mood.has("wild"), "it goes into the fight")
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same([twin.raid.bp.weather, twin.raid.bp.air, _count(twin.raid.bp)], [s.raid.bp.weather, s.raid.bp.air, _count(s.raid.bp)], "and a fight out of a save has the same weather and the same enemies")
	var before: float = Wild.of(s, 4)["folk"]
	var food: float = s.citadel.rations
	for w: Dictionary in s.raid.bp.enemy_squad_definitions:
		for u: Dictionary in w["units"]:
			s.raid._spawn(u["kind"], u["at"])
	for u: CombatUnit in s.raid.units:
		if u.team == 1:
			u.dead = true
	s.raid.tour["ground"] = [{"kind": "wall", "at": Vector2(5, 5), "radius": 2.0, "room": 1, "done": true, "called": false, "work": 0.0},
		{"kind": "grass", "at": Vector2(9, 5), "radius": 2.0, "room": 1, "done": true, "called": false, "work": 0.0}]
	Wild.after(s, {"floor": 4, "outcome": "clear"})
	check(float(Wild.of(s, 4)["folk"]) < before * 0.5, "whom they killed is missing afterwards")
	check(s.citadel.rations == food + 3.0, "whoever was helped there has not forgotten it")
	same(Wild.of(s, 4)["used"].size(), 2, "and the land stays as they left it")
	for p: Dictionary in Ground.places(s.raid):
		p["done"] = false
	Wild.lay(s)
	check(Ground.places(s.raid).all(func(p: Dictionary) -> bool: return p["done"]), "what is used up is used up on the next visit")
	s.raid = null
	s.raid_squad.clear()
	_days(s, 10)
	same(Wild.of(s, 4)["used"].map(func(u: Dictionary) -> String: return u["kind"]), ["wall"], "grass grows again, a wall does not")
	Wild._row(s, 4)["food"] = 0.0
	check(Wild.dig(s, 4) > 1.0 and Wild.lines(s, 4).size() >= 2, "whoever is hungry digs", str(Wild.lines(s, 4)))


func _saved() -> void:
	var s: GameSession = _account(9)
	_days(s, 5)
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(var_to_bytes(t.wild), var_to_bytes(s.wild), "it goes into a save")
	var d: Dictionary = s.to_dict()
	d.erase("wild")
	var old: GameSession = GameSession.from_dict(d)
	_days(old, 1)
	check(Wild.floors(old).size() == 9, "and an account from before starts living from that day on")
