extends TestCase
## Grey hair from what somebody lived through, stones where people fell, and the last seconds from a friend's side.


func title() -> String:
	return "What stays"


func run() -> void:
	_grey()
	_stones()
	_boards()
	_hints()
	_last()
	finished = true


func _grey() -> void:
	var s: GameSession = account(8101, 3)
	var h: HeroData = s.heroes[0]
	h.memories.clear()
	h.lasting_marks.clear()
	h.changed = {}
	same(Toll.step(h), 0, "nothing lived through, no grey")
	h.star_rank = 5
	h.arrived_day = -400
	same(Toll.step(h), 0, "stars and time alone do not do it")
	var plain: int = Carriage.row(h)
	var was: int = 0
	for i: int in 8:
		h.memories.append({"kind": "saw_die", "who": "Somebody", "floor": 3, "day": i})
		check(Toll.step(h) >= was, "it never goes back (%d)" % i)
		was = Toll.step(h)
	same(was, Toll.STEPS, "eight deaths seen: as grey as it gets")
	check(Carriage.row(h) != plain, "the figure has other hair for it")
	same(Palettes.hero_row(h.visual), plain, "and the looks themselves are untouched")
	check(Toll.page(h) != "", "their page says it")
	var hair: Array = ["#100c0e", "#241a1c", "#3a2a28", "#584038", "#7a5a4c"]
	var grey: Array = Palettes.greyed(hair, 4)
	var last: float = -1.0
	for c: String in grey:
		check(Color(c).get_luminance() > last, "dark stays darker than light")
		last = Color(c).get_luminance()
	var d: PackedByteArray = bytes(s)
	Portrait.worn_by(h)
	check(bytes(s) == d, "looking changes nothing")
	same(float(Portrait.worn_by(h)["toll"]), 1.0, "a portrait is told")


func _stones() -> void:
	var s: GameSession = account(8102, 4)
	calm(s)
	s.floors_cleared = 4
	var plain: FloorBlueprint = TowerGenerator.blueprint(s.root, 4, s.difficulty, true, "", s.tower_air, {}, true)
	check(not Trodden.mood(s, 4, "").has("fell"), "nobody fell there")
	Trodden._row(s, 4)["fell"] = [[roundi(plain.land.sites[plain.start_room].x * 10.0), roundi(plain.land.sites[plain.start_room].y * 10.0), "Mara"]]
	var mood: Dictionary = {"trodden": Trodden.mood(s, 4, "")}
	same((mood["trodden"]["fell"] as Array).size(), 1, "it goes along to the floor")
	var b: FloorBlueprint = TowerGenerator.blueprint(s.root, 4, s.difficulty, true, "", s.tower_air, mood, true)
	same(b.trodden.get("fell", []).size(), 1, "and is on it")
	same(var_to_str(b.enemy_squad_definitions), var_to_str(TowerGenerator.blueprint(s.root, 4, s.difficulty, true, "", s.tower_air, {}, true).enemy_squad_definitions), "who stands there is the same")


func _boards() -> void:
	var s: GameSession = account(8103, 4)
	Beds.hour(s)
	same(NamePlates.names(s, 100).size(), 4, "everybody in the barracks has a board")
	same(NamePlates.names(s, 300).size(), 0, "nobody is in the Quarters")
	var gone: HeroData = s.heroes[1]
	s.memorial.fallen.append({"id": gone.hero_id, "name": gone.hero_name, "day": s.clock.day()})
	s.heroes.erase(gone)
	Beds.hour(s)
	var rows: Array = NamePlates.names(s, 100)
	var boards: NamePlates = NamePlates.new()
	suite.root.add_child(boards)
	boards.refresh(s)
	check(boards.find_children("*", "Label3D", true, false).size() >= 4, "and the boards are really put up, the dead one's as well")
	boards.queue_free()
	check(rows.has([gone.given_name(), true]), "whoever died keeps theirs for now", str(rows))
	s.clock.hours += 24 * int(Tables.table("farewell")["empty_bed_days"])
	check(not NamePlates.names(s, 100).has([gone.given_name(), true]), "and then it is taken down")


## 12. Nobody is asked anything without being told what it costs.
func _hints() -> void:
	var bare: Array = []
	var all: Array = [Tables.table("events")]
	while not all.is_empty():
		var o: Variant = all.pop_back()
		if o is Dictionary:
			for c: Variant in (o["choices"] if (o as Dictionary).get("choices") is Array else []):
				if c is Dictionary and str(c.get("hint", "")).strip_edges() == "":
					bare.append(c.get("id", "?"))
			all.append_array((o as Dictionary).values())
		elif o is Array:
			all.append_array(o)
	check(bare.is_empty(), "every choice says what it does before it is pressed", str(bare))


func _last() -> void:
	for n: int in range(1, 9):
		var s: GameSession = account(8110 + n, 5)
		calm(s)
		s.floors_cleared = 8
		for h: HeroData in s.heroes:
			raise_to(h, 5)
		s.start_expedition(7, ids(s), s.heroes[0].hero_id)
		while s.raid.outcome == "" and s.raid.ticks < 9000:
			s.raid.tick()
		s.finish_expedition()
		var fall: Dictionary = Rewatch.last_fall(s)
		if fall.is_empty():
			continue
		check(fall["by"] != fall["hero"], "a friend saw it, not they themselves")
		s = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		same(Rewatch.last_fall(s), fall, "it is kept with the save")
		var sim: CombatSimulator = Rewatch.open(s)
		while sim.time < float(fall["at"]) - Rewatch.LAST:
			sim.tick()
		var them: CombatUnit = null
		for u: CombatUnit in sim.units:
			if u.hero != null and u.hero.hero_id == fall["hero"]:
				them = u
		check(them != null and not them.dead, "just before it they are still alive")
		while sim.time < float(fall["at"]) + 0.2 and sim.outcome == "":
			sim.tick()
		check(them.dead, "and then they fall")
		return
	check(false, "nobody fell in eight hard fights")
