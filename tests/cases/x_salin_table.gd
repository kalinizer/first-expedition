extends TestCase
## Salin, stage 4: the supper table. Who comes, what a seating teaches, that the preview is the truth, and that the screen can be used.


func title() -> String:
	return "Salin: the supper table"


func run() -> void:
	_who()
	_one_and_two()
	_wrong_teller()
	_which_word()
	_enemies()
	_swaps()
	_sits_down()
	_evenings()
	_saved()
	_off()
	await _screen()
	finished = true


## n people, no old quarrels or friendships, and nothing in the book but the word Well!, which nobody knows yet.
func _home(n: int, seed_value: int = 4100) -> GameSession:
	var s: GameSession = account(seed_value, 1)
	s.citadel.extra_beds = 20
	s.citadel.gold = 100000
	while s.heroes.size() < n:
		s.summon("normal")
	calm(s)
	s.bonds.ties.clear()
	s.bonds.closeness.clear()
	Salin.switch(s, "table", true)
	s.salin["book"] = SalinCore.empty()
	SalinCore.add(Salin.book(s), Salin.table()["ready"])
	return s


func _give(s: GameSession, i: int, how: String, version: String = "well:0") -> void:
	SalinCore.give(Salin.book(s), s.heroes[i].hero_id, version, how, "", 1.0, 1)


func _second(s: GameSession, day: int) -> void:
	var m: Dictionary = (Salin.table()["ready"] as Dictionary).duplicate(true)
	m["id"] = "gate"
	m["word"] = "Gate!"
	m["day"] = day
	SalinCore.add(Salin.book(s), m)


func _of(rows: Array[Dictionary], id: String) -> Dictionary:
	for r: Dictionary in rows:
		if r["person"] == id:
			return r
	return {}


func _changes(s: GameSession, version: String) -> int:
	var was: Array = SalinCore.beats(Salin.book(s), "well:0")
	var now: Array = SalinCore.beats(Salin.book(s), version)
	return 0 if was == now else 1


func _who() -> void:
	var s: GameSession = _home(6)
	same(SupperTable.tonight(s), ids(s, 6), "six people at home, six seats")
	s.heroes[0].station = "infirmary"
	s.heroes[0].add_injury("broken_arm", Wounds.SERIOUS)
	check(not SupperTable.tonight(s).has(s.heroes[0].hero_id), "badly hurt and in bed: does not come")
	s.heroes[0].station = "barracks"
	check(SupperTable.tonight(s).has(s.heroes[0].hero_id), "hurt but on their feet: comes")
	s.strike = {"leader": s.heroes[1].hero_id, "who": [s.heroes[1].hero_id], "until": s.clock.hours + 50, "due": 0, "want": "food"}
	if Strike.out(s, s.heroes[1].hero_id):
		check(not SupperTable.tonight(s).has(s.heroes[1].hero_id), "whoever is on strike stays away")
	else:
		check(false, "the test could not set up a strike")
	s.strike = {}
	var r: GameSession = _home(6)
	r.start_expedition(1, ids(r, 4), r.heroes[0].hero_id)
	check(r.raid != null, "four go up")
	same(SupperTable.tonight(r), [] as Array[String], "two left at home are too few for a table")
	check(not SupperTable.seat(r, ids(r, 2))["ok"], "and cannot sit down")
	var big: GameSession = _home(16)
	for i: int in range(3, 16):
		_give(big, i, "saw")
	var came: Array[String] = SupperTable.tonight(big)
	same(came.size(), 12, "twelve seats, however many know a word")
	check(ids(big, 3).all(func(id: String) -> bool: return came.has(id)), "and those who know none are not crowded out")
	same(came, SupperTable.tonight(big), "the order is fixed")


func _one_and_two() -> void:
	var s: GameSession = _home(5)
	var seats: Array[String] = ids(s, 5)
	same(SupperTable.result(s, seats), [] as Array[Dictionary], "nobody knows a word: nobody learns one")
	_give(s, 0, "did")
	var before: PackedByteArray = bytes(s)
	var one: Array[Dictionary] = SupperTable.result(s, seats)
	same(one.map(func(r: Dictionary) -> String: return r["person"]), [seats[1], seats[4]], "one who was there: exactly the two beside them learn, round the end of the table too")
	check(one.all(func(r: Dictionary) -> bool: return not r["right"] and r["from"] == [seats[0]] and r["word"] == "Well!"), "each with a mistake, and from that person")
	check(bytes(s) == before, "asking changes nothing")
	_give(s, 2, "saw")
	var two: Array[Dictionary] = SupperTable.result(s, seats)
	var whole: Dictionary = _of(two, seats[1])
	check(whole["right"] and whole["version"] == "well:0" and (whole["from"] as Array).size() == 2, "between two who were there: whole", str(whole))
	check(not _of(two, seats[3])["right"] and not _of(two, seats[4])["right"], "beside only one of them: still a mistake")
	_give(s, 2, "heard")
	var told: Dictionary = _of(SupperTable.result(s, seats), seats[1])
	check(not told["right"] and told["from"] == [seats[0]], "somebody who was only told, even rightly, does not count as the second", str(told))


func _wrong_teller() -> void:
	var s: GameSession = _home(5)
	var seats: Array[String] = ids(s, 5)
	var wrong: String = SalinCore.misheard(Salin.book(s), "well:0", 0)
	_give(s, 0, "heard", wrong)
	check(SupperTable.seat(s, seats)["ok"], "they sit down beside somebody who has it wrong")
	var c: Dictionary = SalinCore.of(Salin.book(s), seats[1], "well")
	var v: Dictionary = Salin.book(s)["versions"][c["version"]]
	check(c["how"] == "heard" and c["from"] == seats[0] and v["parent"] == wrong and not SalinCore.right(Salin.book(s), c["version"]), "it is that person's story that goes on, with a mistake", str(v))
	same(_changes(s, c["version"]), 1, "which really changes what is done")
	# Whoever has it wrong gets it right between two who were there
	var t: GameSession = _home(5)
	_give(t, 1, "heard", SalinCore.misheard(Salin.book(t), "well:0", 0))
	_give(t, 0, "did")
	_give(t, 2, "did")
	SupperTable.seat(t, ids(t, 5))
	same(SalinCore.of(Salin.book(t), t.heroes[1].hero_id, "well")["version"], "well:0", "a mistake is put right between two who were there")
	same(SalinCore.of(Salin.book(t), t.heroes[0].hero_id, "well")["how"], "did", "whoever did it keeps their own copy")


func _which_word() -> void:
	var s: GameSession = _home(5)
	var seats: Array[String] = ids(s, 5)
	_second(s, 3)
	_give(s, 0, "did")
	_give(s, 2, "did", "gate:0")
	same(_of(SupperTable.result(s, seats), seats[1])["moment"], "well", "two words, nobody trusted more: the older one")
	s.bonds.bind(s.heroes[1], s.heroes[2], "bonded", "t", "t")
	var rows: Array[Dictionary] = SupperTable.result(s, seats)
	same(_of(rows, seats[1])["moment"], "gate", "a friend's word comes before an older one")
	same(rows.filter(func(r: Dictionary) -> bool: return r["person"] == seats[1]).size(), 1, "one word a night")


func _enemies() -> void:
	var s: GameSession = _home(5)
	var seats: Array[String] = ids(s, 5)
	_give(s, 0, "did")
	_give(s, 2, "did")
	s.bonds.bind(s.heroes[1], s.heroes[2], "sworn_enemies", "t", "t")
	var r: Dictionary = _of(SupperTable.result(s, seats), seats[1])
	check(not r["right"] and r["from"] == [seats[0]], "nothing is learned from somebody they cannot stand", str(r))
	check(SupperTable.says(s, seats, seats[1]).contains("cannot stand"), "and the line says why")
	s.bonds.ties[0]["settled"] = true
	check(_of(SupperTable.result(s, seats), seats[1])["right"], "once it is settled they talk again")


func _swaps() -> void:
	var bad: Array[String] = []
	var kinds: Dictionary = {}
	for n: int in 12:
		var s: GameSession = _home(9, 4200 + n)
		_give(s, 0, "did")
		var seats: Array[String] = ids(s, 9)
		var a: Dictionary = _of(SupperTable.result(s, seats), seats[1])
		kinds[a["version"]] = true
		for pair: Array in [[4, 6], [5, 3], [7, 4]]:
			var other: Array[String] = seats.duplicate()
			other[pair[0]] = seats[pair[1]]
			other[pair[1]] = seats[pair[0]]
			if _of(SupperTable.result(s, other), seats[1]) != a:
				bad.append("%d %s" % [n, pair])
	check(bad.is_empty(), "swapping people further down changes nothing for somebody", ", ".join(bad))
	check(kinds.size() > 1, "and it is not always the same mistake", str(kinds.keys()))


func _sits_down() -> void:
	var bad: int = 0
	for n: int in 8:
		var s: GameSession = _home(8, 4300 + n)
		_second(s, 2)
		_give(s, 0, "did")
		_give(s, 2, "saw")
		_give(s, 5, "saw", "gate:0")
		var seats: Array[String] = SupperTable.tonight(s)
		var swap: String = seats[n % 8]
		seats[n % 8] = seats[3]
		seats[3] = swap
		var was: Dictionary = Salin.book(s)["carriers"].duplicate(true)
		var shown: Array[Dictionary] = SupperTable.result(s, seats)
		var ok: bool = s.seat_table(seats)["ok"] and not shown.is_empty()
		for r: Dictionary in shown:
			var c: Dictionary = SalinCore.of(Salin.book(s), r["person"], r["moment"])
			ok = ok and not c.is_empty() and c["version"] == r["version"] and SalinCore.right(Salin.book(s), c["version"]) == r["right"] and c["from"] == r["from"][0]
			if was.has(r["person"]):
				was[r["person"]].erase(r["moment"])
		for id: String in Salin.book(s)["carriers"]:      # and nobody has anything that was not shown
			for m: String in Salin.book(s)["carriers"][id]:
				var foretold: bool = shown.any(func(r: Dictionary) -> bool: return r["person"] == id and r["moment"] == m)
				ok = ok and (foretold or (was.get(id, {}) as Dictionary).has(m))
		bad += 0 if ok else 1
	same(bad, 0, "what is learned is what was shown, all of it and nothing else")


func _evenings() -> void:
	var s: GameSession = _home(5)
	_give(s, 0, "did")
	var seats: Array[String] = ids(s, 5)
	var wrong: Array[String] = seats.duplicate()
	wrong[4] = seats[0]
	check(not SupperTable.seat(s, wrong)["ok"] and not SupperTable.seat(s, seats.slice(0, 4))["ok"], "nobody sits twice, and nobody is left out")
	check(not s.salin.has("table"), "a refused seating leaves nothing behind")
	check(SupperTable.seat(s, seats)["ok"], "they sit down")
	same(s.salin["table"], {"day": 1, "seats": Array(seats, TYPE_NIL, "", null)}, "and it is written down")
	check(not SupperTable.seat(s, seats)["ok"], "once an evening")
	s.clock.hours = 24 + 2
	SupperTable.dawn(s)
	check(s.salin.has("table") and not SupperTable.seat(s, seats)["ok"], "two in the morning is still the same evening")
	s.clock.hours = 24 + DilationClock.DAWN_HOUR
	Salin.dawn(s)
	check(not s.salin.has("table"), "at dawn the table is cleared")
	check(SupperTable.seat(s, seats)["ok"] and s.salin["table"]["day"] == 2, "and the next evening there is another")


func _saved() -> void:
	var s: GameSession = _home(7)
	_give(s, 0, "did")
	_give(s, 2, "did")
	var seats: Array[String] = ids(s, 7)
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(SupperTable.result(back, seats), SupperTable.result(s, seats), "a reload shows the same")
	s.seat_table(seats)
	back.seat_table(seats)
	check(var_to_bytes(back.salin) == var_to_bytes(s.salin), "and teaches the same")
	var after: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(not after.seat_table(seats)["ok"], "a reload is no second supper")


func _off() -> void:
	var s: GameSession = account(4100, 5)
	var before: PackedByteArray = bytes(s)
	check(SupperTable.tonight(s).is_empty() and SupperTable.result(s, ids(s)).is_empty() and not s.seat_table(ids(s))["ok"] and not SupperTable.worth_it(s), "never switched on: no table")
	SupperTable.dawn(s)
	check(bytes(s) == before, "and nothing has changed")
	var t: GameSession = _home(5)
	_give(t, 0, "did")
	Salin.switch(t, "table", false)
	before = bytes(t)
	check(SupperTable.tonight(t).is_empty() and SupperTable.result(t, ids(t)).is_empty() and not t.seat_table(ids(t))["ok"], "switched off again: no table")
	check(bytes(t) == before, "and the book is left alone")


func _screen() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: Variant = g.session
	var saves: bool = g.autosave
	var moving: bool = UiKit.motion
	g.autosave = false
	g.paused = true
	UiKit.motion = false
	for n: int in [3, 5, 12]:
		for at: Vector2i in [Vector2i(740, 360), Vector2i(747, 420)]:
			var s: GameSession = _home(n)
			_give(s, 0, "did")
			_give(s, 2, "saw")
			_second(s, 2)
			_give(s, 1, "saw", "gate:0")
			g.session = s
			var port: SubViewport = SubViewport.new()
			port.size = at
			suite.root.add_child(port)
			var o: TableOverlay = TableOverlay.new()
			port.add_child(o)
			for i: int in 4:
				await suite.process_frame
			var where: String = "%d people at %s" % [n, at]
			var all: Array[Control] = []
			all.assign(o.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).is_visible_in_tree()))
			var bad: Array[String] = []
			for i: int in all.size():
				var a: Rect2 = all[i].get_global_rect()
				if a.size.x < 48.0 or a.size.y < 48.0 or not Rect2(Vector2.ZERO, at).encloses(a):
					bad.append("%s %s" % [all[i], a])
				for j: int in i:
					if a.grow(-0.5).intersects(all[j].get_global_rect().grow(-0.5)):
						bad.append("%s over %s" % [a, all[j].get_global_rect()])
			same(all.size(), n + 3, where + ": the seats, the word, Close and Sit down")
			check(bad.is_empty(), where + ": everything fits, is large enough and is apart", "; ".join(bad))
			if n == 5:
				_use(o, s)
				await suite.process_frame
				check(not is_instance_valid(o) or o.is_queued_for_deletion(), "and the page closes")
			port.queue_free()
			await suite.process_frame
	for on: bool in [true, false]:
		g.session = _home(5)
		_give(g.session, 0, "did")
		Salin.switch(g.session, "table", on)
		var hud: MasterCommandHUD = (load("res://ui/hud/MasterCommandHUD.tscn") as PackedScene).instantiate()
		suite.root.add_child(hud)
		await suite.process_frame
		same(hud._supper.visible, on, "the button is there only with Salin (%s)" % on)
		if on:
			g.session.seat_table(ids(g.session, 5))
			hud.refresh()
			check(not hud._supper.visible, "and gone once they have sat down")
		hud.queue_free()
		await suite.process_frame
	g.session = kept
	g.autosave = saves
	g.paused = false
	UiKit.motion = moving


func _use(o: TableOverlay, s: GameSession) -> void:
	var was: Array[String] = o.seats.duplicate()
	(o._cards[was[0]] as Button).pressed.emit()
	check(o._line.text.begins_with(s.hero(was[0]).given_name() + " sits between"), "a tap tells where somebody sits", o._line.text)
	(o._cards[was[3]] as Button).pressed.emit()
	check(o.seats[0] == was[3] and o.seats[3] == was[0] and o.picked == "", "a second tap swaps the two")
	var shown: Array[Dictionary] = SupperTable.result(s, o.seats)
	for id: String in o.seats:
		var l: Dictionary = _of(shown, id)
		if not l.is_empty():
			check((o._cards[id] as TableOverlay.Seat)._how.text == ("whole" if l["right"] else "mistake"), "the sign on somebody is what they will learn")
	o._sit_down()
	check(s.salin.has("table") and s.salin["table"]["seats"] == Array(o.seats, TYPE_NIL, "", null), "Sit down seats them as shown")
