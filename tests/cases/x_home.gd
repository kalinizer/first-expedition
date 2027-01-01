extends "res://tests/cases/node8_9_client.gd"
## Life at home that one can see: one supper, the seat of the dead and the kept seat, plates.


func title() -> String:
	return "Home: supper, and empty seats"


func run() -> void:
	Sound.muted = true
	var g: Node = suite.root.get_node("GameState")
	var kept: Array = [g.session, g.autosave, g.speed, g.paused]
	g.autosave = false
	g.paused = true
	_seats()
	_same_world()
	await _seen(g)
	g.session = kept[0]
	g.autosave = kept[1]
	g.speed = kept[2]
	g.paused = kept[3]
	Sound.muted = false
	finished = true


static func _home(seed_value: int, n: int) -> GameSession:
	var s: GameSession = GameSession.create(seed_value, "Standard")
	s.citadel.gems = 900000
	s.citadel.levels["barracks"] = 4
	s.citadel.extra_beds = 99
	while s.heroes.size() < n:
		s.citadel.gold = 900000
		s.decision = {}
		if not s.summon("normal")["ok"]:
			break
	s.citadel.rations = 99999.0
	calm(s)
	return s


static func _friends(s: GameSession, a: HeroData, b: HeroData) -> void:
	if s.bonds.between(a.hero_id, b.hero_id).is_empty():
		s.bonds.bind(a, b, "bonded", "Shared Work", "")
	s.bonds.between(a.hero_id, b.hero_id)["type"] = "bonded"
	s.bonds.closeness[SocialBondManager._key(a.hero_id, b.hero_id)] = 500.0


static func _die(s: GameSession, dead: HeroData, friend: HeroData) -> void:
	s.memorial.record_death(dead, "Ashfall", s.clock.day(), "a goblin", 2,
		{"bed": dead.terrace, "mourners": [{"id": friend.hero_id, "name": friend.given_name(), "kind": "friend"}]})
	s.heroes.erase(dead)
	s.bonds.forget(dead.hero_id)


static func _at(s: GameSession, hour: int) -> void:
	s.clock.hours = (s.clock.day() - 1) * 24 + hour


func _seats() -> void:
	var s: GameSession = _home(7311, 14)
	s.bonds.ties.clear()
	_at(s, 19)
	check(Supper.on(s), "at seven the table is laid")
	var table: Array[Dictionary] = Supper.seats(s)
	var sitting: Array = table.filter(func(e: Dictionary) -> bool: return e["here"])
	same(sitting.size(), s.heroes.size(), "and everybody who is free has a seat")
	s.heroes[3].overtime = true
	s.heroes[4].activity = "Tower"
	same(Supper.seats(s).filter(func(e: Dictionary) -> bool: return e["here"]).size(), s.heroes.size() - 2, "but not whoever is kept at work or away")
	s.heroes[3].overtime = false
	s.heroes[4].activity = "Rest"
	# Somebody dies
	var dead: HeroData = s.heroes[5]
	var friend: HeroData = s.heroes[9]
	_die(s, dead, friend)
	table = Supper.seats(s)
	var ids: Array = table.map(func(e: Dictionary) -> String: return e["id"])
	var at: int = ids.find(dead.hero_id)
	check(at >= 0 and table[at]["dead"] and not table[at]["here"] and table[at]["plate"], "their seat stays empty, with a plate")
	check(at >= 0 and (ids.find(friend.hero_id) == at - 1), "and whoever puts it there sits beside it", str(ids))
	var per: int = Supper.per_side(ids.filter(func(id: String) -> bool: return id != "").size())
	if at % (per * 2) < per:
		var across: int = at - at % (per * 2) + per * 2 - 1 - at % (per * 2)
		same(table[across]["id"] if across < table.size() else "", "", "the place across from it is left, so the plate is seen")
	s.clock.hours += 24 * 3
	check(Supper.seats(s).any(func(e: Dictionary) -> bool: return e["dead"] and not e["plate"]), "after three days no plate, the seat still empty")
	s.clock.hours += 24 * 3
	check(Supper.seats(s).all(func(e: Dictionary) -> bool: return not e["dead"]), "and after some days the bench closes up")
	# One line about the plate, on the first evening after
	s.clock.hours -= 24 * 5
	s.notes.clear()
	for i: int in 3:
		s.clock.hours += 24 * int(i > 0)
		Supper.hour(s)
	same(s.notes.size(), 1, "the plate is said once")
	# The seat that is kept
	var a: HeroData = null
	var b: HeroData = s.heroes[1]
	for h: HeroData in s.heroes:
		if h != b and a == null:
			_friends(s, h, b)
			if Supper.keeps(s, h) == b.hero_id:
				a = h
			else:
				s.bonds.ties.pop_back()
	check(a != null, "somebody keeps the seat beside them for one person")
	table = Supper.seats(s)
	ids = table.map(func(e: Dictionary) -> String: return e["id"])
	same(ids.find(b.hero_id), ids.find(a.hero_id) + 1, "that person sits right beside them")
	b.activity = "Tower"
	table = Supper.seats(s)
	ids = table.map(func(e: Dictionary) -> String: return e["id"])
	var seat: Dictionary = table[ids.find(a.hero_id) + 1]
	check(seat["id"] == b.hero_id and not seat["here"] and seat["kept_by"] == a.hero_id, "and when they are away the seat is kept, not filled")
	for n: int in [9, 17, 30, 40]:
		var big: GameSession = _home(7312, n)
		_at(big, 19)
		var t: Array[Dictionary] = Supper.seats(big)
		var side: int = Supper.per_side(n)
		var parted: Array = big.bonds.ties.filter(func(tie: Dictionary) -> bool:
			var i: int = t.map(func(e: Dictionary) -> String: return e["id"]).find(Supper.keeps(big, big.hero(tie["a"])))
			return i > 0 and t[i - 1]["id"] == tie["a"] and i % side == 0)
		check(parted.is_empty() and t.filter(func(e: Dictionary) -> bool: return e["here"]).size() == n, "%d people all have a seat, and the end of a bench parts nobody" % n)


func _same_world() -> void:
	var a: GameSession = _home(7315, 12)
	var b: GameSession = _home(7315, 12)
	for i: int in 72:
		a.decision = {}
		b.decision = {}
		a.advance_hour()
		b.advance_hour()
		# Looking at supper changes nothing
		Supper.seats(b)
	check(bytes(a) == bytes(b), "the same seed gives the same world, looked at or not")


func _seen(g: Node) -> void:
	var s: GameSession = _home(7316, 18)
	s.bonds.ties.clear()
	g.session = s
	var home: Node3D = Node3D.new()
	suite.root.add_child(home)
	var citadel: ThreeTerraceCitadel = ThreeTerraceCitadel.new()
	home.add_child(citadel)
	var crowd: CitadelCrowd = CitadelCrowd.new()
	home.add_child(crowd)
	crowd.set_process(false)
	await suite.process_frame
	_friends(s, s.heroes[0], s.heroes[1])
	_die(s, s.heroes[17], s.heroes[2])
	g.speed = 1
	g.paused = false
	for h: HeroData in s.heroes:
		h.activity = "Talk"
	_at(s, 10)
	_walk(crowd)
	# Supper, from wherever they are
	var through: Array[String] = []
	_at(s, 17)
	for i: int in 200:
		var before: Dictionary = {}
		for id: String in crowd.actors:
			before[id] = crowd.actors[id]["pos"]
		crowd._process(0.1)
		for id: String in before:
			var a: Vector3 = crowd.actors[id]["pos"]
			for t: Dictionary in ThreeTerraceCitadel.LAID:
				var shrunk: PackedVector2Array = Geometry2D.offset_polygon(t["poly"], -0.35)[0]      # the benches are where one gets in and out
				var table_only: bool = absf(a.y - float(t["y"])) < 0.5 and Geometry2D.is_point_in_polygon(Vector2(a.x, a.z), shrunk) \
					and absf(a.z - (t["poly"][0].y + 1.1)) < 0.4
				if table_only:
					through.append("%s %s" % [id, a])
	check(not ThreeTerraceCitadel.LAID.is_empty() and through.is_empty(), "nobody walks through a supper table", "%d: %s" % [through.size(), through.slice(0, 3)])
	var seated: Array = crowd.actors.values().filter(func(a: Dictionary) -> bool: return a["do"] == "eat" and (a["path"] as Array).is_empty())
	check(seated.size() >= s.heroes.size() - 1, "twenty seconds later everybody free is sitting at it", "%d of %d" % [seated.size(), s.heroes.size()])
	var on_top: int = 0
	for i: int in seated.size():
		for j: int in range(i + 1, seated.size()):
			on_top += int((seated[i]["pos"] as Vector3).distance_to(seated[j]["pos"]) < CitadelCrowd.APART)
	same(on_top, 0, "each on a seat of their own")
	check(crowd._board.plates().contains("plate"), "and the plate is out")
	home.queue_free()
	g.paused = true
	await suite.process_frame


static func _walk(crowd: CitadelCrowd) -> void:
	for id: String in crowd.actors:
		crowd.actors[id]["snap"] = true
		crowd.actors[id]["goal"] = ""
	for i: int in 12:
		crowd._process(0.1)
