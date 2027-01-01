extends "res://tests/cases/node8_9_client.gd"
## Life at home that one can see: one supper, the seat of the dead and the kept seat, plates, habits, grief, old friends standing
## close, and who had a bed.


func title() -> String:
	return "Home: supper, empty seats, habits, grief, friends and beds"


func run() -> void:
	Sound.muted = true
	var g: Node = suite.root.get_node("GameState")
	var kept: Array = [g.session, g.autosave, g.speed, g.paused]
	g.autosave = false
	g.paused = true
	_seats()
	_habits()
	_passed_on()
	_beds()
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


func _habits() -> void:
	var rows: Array = Mannerisms.table()["rows"]
	check(rows.size() >= 24, "at least two dozen habits to choose from", str(rows.size()))
	var spans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/figures/man.json"))["spans"]
	var none: Array[String] = []
	for r: Dictionary in rows:
		if r.has("clip") and not spans.has(r["clip"]):
			none.append(r["clip"])
		if r.has("sound"):
			var names: Array = ["breath_m", "breath_w"] if r["sound"] == "breath" else [r["sound"]]
			for n: String in names:
				if Sound.versions(n).is_empty():
					none.append(n)
		if not (r.has("clip") or r.has("sound") or r.has("face") or r.has("sway") or r.has("place") or r.has("spark")):
			none.append(r["id"] + " shows nothing")
	check(none.is_empty(), "each with a movement and a sound that exist", str(none))
	var s: GameSession = _home(7313, 20)
	var two: bool = true
	var seen: Dictionary = {}
	for h: HeroData in s.heroes:
		var of: Array[String] = Mannerisms.of(s, h)
		two = two and of.size() == 2 and of[0] != of[1] and of == Mannerisms.of(s, h)
		for id: String in of:
			seen[id] = true
	check(two, "two each, and the same two every time it is asked")
	check(seen.size() >= 12, "twenty people do not all do the same", str(seen.size()))
	var fits: int = 0
	for i: int in 300:
		var past: Array[String] = Mannerisms.born(5, "H%05d-1" % i, "Pit Fighter", "Deserter")
		fits += int(past.any(func(id: String) -> bool: return (Mannerisms.row(id)["jobs"] as Array).has("Pit Fighter") or (Mannerisms.row(id)["pasts"] as Array).has("Deserter")))
	check(fits > 150, "and they lean to what somebody has been", "%d of 300" % fits)
	var old: Dictionary = s.heroes[0].to_dict()
	for k: String in ["cot", "asks", "taken_up"]:
		old.erase(k)
	same(Mannerisms.of(s, HeroData.from_dict(old)), Mannerisms.of(s, s.heroes[0]), "somebody out of an old save has them too")


func _passed_on() -> void:
	var taken: int = 0
	var tried: int = 0
	var once: bool = true
	for seed_value: int in range(100, 124):
		var s: GameSession = _home(seed_value, 3)
		var dead: HeroData = s.heroes[0]
		var friend: HeroData = s.heroes[1]
		var theirs: Array[String] = Mannerisms.of(s, dead)
		_die(s, dead, friend)
		s.notes.clear()
		for day: int in 5:
			Mannerisms.dawn(s)
			s.clock.hours += 24
		tried += 1
		if not friend.taken_up.is_empty():
			taken += 1
			once = once and s.notes.size() == 1 and theirs.has(friend.taken_up["id"]) and Mannerisms.of(s, friend).size() == 3 \
				and Mannerisms.lines(s, friend)[-1].contains(dead.given_name())
			once = once and HeroData.from_dict(friend.to_dict()).taken_up == friend.taken_up
		else:
			once = once and s.notes.is_empty()
	check(taken > 4 and taken < tried - 4, "sometimes a friend takes one up, not always", "%d of %d" % [taken, tried])
	check(once, "it is said once, stands on their page, is one of the dead one's, and is saved")


func _beds() -> void:
	var s: GameSession = _home(7314, 6)
	for h: HeroData in s.heroes:
		h.arrived_day = 1
	Beds.hour(s)
	var cots: Array = s.heroes.map(func(h: HeroData) -> int: return h.cot)
	same(cots.size(), cots.reduce(func(acc: Array, c: int) -> Array: return acc + ([c] if not acc.has(c) else []), []).size(), "everybody has a bed of their own")
	check(s.heroes.all(func(h: HeroData) -> bool: return h.asks.is_empty()), "nobody asks about a bed nobody had")
	var dead: HeroData = s.heroes[2]
	var cot: int = dead.cot
	_die(s, dead, s.heroes[0])
	Beds.hour(s)
	var early: HeroData = _newcomer(s)
	check(early.cot != cot, "while the bed stands out for its dead, nobody is given it")
	s.clock.hours += 24 * 4
	var late: HeroData = _newcomer(s)
	same(late.cot, cot, "once it is carried in again, the next to arrive has it")
	s.notes.clear()
	_at(s, int(Beds.rules()["ask_hour"]))
	Beds.hour(s)
	Beds.hour(s)
	same(s.notes.size(), 1, "and they ask about it, once")
	check(s.notes.size() == 1 and str(s.notes[0]["text"]).contains(dead.given_name()), "with the name of who had it")
	check(Beds.asking(s, late) != "", "and it is seen over their head")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	same(back.beds, s.beds, "beds are saved")
	same(back.hero(late.hero_id).cot, late.cot, "and whose is which")


static func _newcomer(s: GameSession) -> HeroData:
	var h: HeroData = HeroData.from_dict(s.heroes[0].to_dict())
	h.hero_id = "H9%04d-1" % s.clock.hours
	h.cot = -1
	h.asks = {}
	h.arrived_day = s.clock.day()
	s.heroes.append(h)
	Beds.hour(s)
	return h


func _same_world() -> void:
	var a: GameSession = _home(7315, 12)
	var b: GameSession = _home(7315, 12)
	for i: int in 72:
		a.decision = {}
		b.decision = {}
		a.advance_hour()
		b.advance_hour()
		# Looking at supper, visits and habits changes nothing
		Supper.seats(b)
		Visits.now(b)
		for h: HeroData in b.heroes:
			Mannerisms.of(b, h)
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
	# Grief: a friend stops, somebody sits down beside them
	var mourner: HeroData = s.heroes[2]
	Grief.mourn(s, mourner, s.heroes[3], "friend")
	s.grief_for[mourner.hero_id] = {"id": s.memorial.fallen[-1]["id"], "name": "Them", "kind": "friend", "weight": 1.0}
	s.mourning[mourner.hero_id] = 200
	var found: bool = false
	for hour: int in [7, 8, 9, 10, 11, 12, 13, 14, 15, 16]:
		_at(s, hour)
		if not Visits.now(s).is_empty():
			found = true
			break
	check(found, "somebody who mourns a friend stops for them in the day")
	if found:
		var v: Dictionary = Visits.now(s)[0]
		_walk(crowd)
		var stood: Dictionary = crowd.actors[v["who"]]
		var sat: Dictionary = crowd.actors[v["sitter"]]
		check(stood["do"] == "stand" and sat["do"] == "sit" and (stood["pos"] as Vector3).distance_to(sat["pos"]) < 1.2, "and somebody sits down beside them",
			"%s %s, %.1f apart" % [stood["do"], sat["do"], (stood["pos"] as Vector3).distance_to(sat["pos"])])
		check(str(LobbyLife.now(s, s.hero(v["who"]))["do"]).begins_with("Stopped at"), "their page says so")
		check(str(LobbyLife.now(s, s.hero(v["sitter"]))["do"]).begins_with("Sitting with"), "and the other's")
	# Two who mourn the same one stop at the same hour: not on the same spot
	var also: HeroData = s.heroes[4]
	Grief.mourn(s, also, s.heroes[3], "friend")
	s.grief_for[also.hero_id] = (s.grief_for[mourner.hero_id] as Dictionary).duplicate()
	s.mourning[also.hero_id] = 200
	var both: bool = false
	for hour: int in 400:
		s.clock.hours += 1
		if Visits.now(s).filter(func(e: Dictionary) -> bool: return e["who"] in [mourner.hero_id, also.hero_id]).size() == 2:
			both = true
			break
	check(both, "two friends of the same one stop in the same hour, some day")
	if both:
		_walk(crowd)
		var at: Array = crowd._visits.keys().map(func(id: String) -> Vector3: return crowd.actors[id]["pos"])
		var nearest: float = INF
		for i: int in at.size():
			for j: int in range(i + 1, at.size()):
				nearest = minf(nearest, (at[i] as Vector3).distance_to(at[j]))
		check(nearest >= CitadelCrowd.APART, "and none of them stands or sits in another", "%.2f" % nearest)
	# A bench the Master puts down where the table stood: the table makes way, and the bench is sat on
	var was: Vector3 = crowd._board._sites[0]
	var kept: Array = ThreeTerraceCitadel.garden
	ThreeTerraceCitadel.garden = [Garden.thing("bench", ThreeTerraceCitadel.terrace_of(was), [Vector2(was.x, was.z)], 90)]
	for h: HeroData in s.heroes:
		h.activity = "Rest"
		h.fatigue = 10.0
	s.mourning.clear()
	_at(s, 11)
	_walk(crowd)
	check(crowd._board._sites.all(func(at: Vector3) -> bool: return absf(at.y - was.y) > 1.0 or absf(at.z - was.z) > SupperBoard.DEEP / 2.0 or absf(at.x - was.x) > crowd._board.long() / 2.0), "a supper table does not stand on what the Master put there")
	same(crowd.actors.values().filter(func(a: Dictionary) -> bool: return a["do"] == "sit" and Vector2(a["spot"].x, a["spot"].z).distance_to(Vector2(was.x, was.z)) < 0.5).size(), 2, "two people on the new bench")
	ThreeTerraceCitadel.garden = kept
	# Old friends stand closer
	var a: Dictionary = crowd.actors[s.heroes[0].hero_id]
	var b: Dictionary = crowd.actors[s.heroes[1].hero_id]
	for pair: Array in [[a, Vector3(-1.4, 0, 10.4)], [b, Vector3(-0.2, 0, 10.4)]]:
		pair[0]["pos"] = pair[1]
		pair[0]["path"] = []
		pair[0]["do"] = "talk"
	for id: String in crowd.actors:
		if crowd.actors[id] != a and crowd.actors[id] != b:
			crowd.actors[id]["pos"] = Vector3(20, 5, -20)
	crowd._draw_together(s)
	var apart: float = ((a["pos"] as Vector3) + a["lean_to"]).distance_to((b["pos"] as Vector3) + b["lean_to"])
	check(apart < 0.8 and apart >= CitadelCrowd.APART, "two old friends close up, without standing in each other", "%.2f" % apart)
	s.bonds.ties.clear()
	crowd._draw_together(s)
	check(a["lean_to"] == Vector3.ZERO and b["lean_to"] == Vector3.ZERO, "strangers stay where they stood")
	home.queue_free()
	g.paused = true
	await suite.process_frame


static func _walk(crowd: CitadelCrowd) -> void:
	for id: String in crowd.actors:
		crowd.actors[id]["snap"] = true
		crowd.actors[id]["goal"] = ""
	for i: int in 12:
		crowd._process(0.1)
