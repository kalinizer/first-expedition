extends TestCase
## A word shouted in a fight: who knows it, that everybody does what their own copy says, what goes wrong when a copy is wrong, that it
## ends, what it costs, and that a saved fight and a replay go the same way.


func title() -> String:
	return "Salin: the word in a fight"


func _in(seed_value: int, f: int = 4) -> GameSession:
	var s: GameSession = SalinTrialRun.squad(f, seed_value, 0)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s


func _f(sim: CombatSimulator) -> Dictionary:
	return sim.mind["salin"]["fight"]


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func _line(sim: CombatSimulator, limit: int = 240) -> String:
	while not (_f(sim)["now"] as Dictionary).is_empty() and limit > 0:
		sim.tick()
		limit -= 1
	return _f(sim)["last"]


## Two of ours who are fast and hard, one bowman in the middle of an open floor, and nobody else. change: what is wrong in the copy of
## the one with this role ("" for nobody).
func _stage(change: Dictionary = {}, whose: String = "", how: String = "heard") -> GameSession:
	var s: GameSession = _in(200)
	var sim: CombatSimulator = s.raid
	sim.bp.land = null
	sim.bp.rooms.clear()
	sim.bp.walls.clear()
	sim.bp.mud.clear()
	sim.bp.hazards.clear()
	sim.bp.size = Vector2(24, 16)
	sim.tour = {}
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	var w: Dictionary = _f(sim)["words"][0]
	for u: CombatUnit in sim.units.duplicate():
		if u.team == 1 or not (w["who"] as Dictionary).values().has(u.hero.hero_id):
			u.gone = true
		else:
			u.pos = Vector2(8, 7 if u.hero.hero_id == w["who"]["a"] else 9)
			u.hp = u.max_hp
	var m: CombatUnit = sim._spawn("slinger", Vector2(13, 8))
	m.max_hp = 5000.0
	m.hp = 5000.0
	if whose != "":
		var moment: Dictionary = Salin.table()["ready"]
		var c: Dictionary = w["carriers"][w["who"][whose]]
		c.merge({"how": how, "right": false, "beats": SalinCore.changed(moment, change), "wrong": SalinFight._wrong(moment, change)}, true)
	return s


func _body(sim: CombatSimulator, role: String) -> CombatUnit:
	return SalinFight._body(sim, _f(sim)["words"][0]["who"][role])


func run() -> void:
	_first_five()
	_off()
	_right()
	_wrong()
	_refusals()
	_drop_out()
	_nobody()
	_saved()
	_mixed()
	_early()
	_late()
	_fits()
	_without_bait()
	_reserve()
	_off_guard()
	_dark()
	_replayed()
	finished = true


func _first_five() -> void:
	var told: Dictionary = {}
	for n: int in range(300, 330):
		var s: GameSession = account(n, 5)
		Salin.switch(s, "word", true)
		var book: Dictionary = Salin.book(s)
		var hows: Array = s.heroes.map(func(h: HeroData) -> String: return SalinCore.of(book, h.hero_id, "well").get("how", ""))
		if hows.count("did") != 2 or not [1, 2].has(hows.count("heard")):
			check(false, "seed %d: two did it, one or two heard of it" % n, str(hows))
		for h: HeroData in s.heroes:
			var c: Dictionary = SalinCore.of(book, h.hero_id, "well")
			if c.get("how", "") == "heard":
				told[c["version"]] = true
				check(not SalinCore.right(book, c["version"]) and SalinCore.of(book, c["from"], "well")["how"] == "did", "seed %d: whoever heard it has it wrong, from somebody who was there" % n)
		var before: String = str(book)
		s.citadel.gold = 5000
		s.summon("normal")
		Salin.switch(s, "word", true)
		check(str(Salin.book(s)) == before and SalinCore.of(book, s.heroes[-1].hero_id, "well").is_empty(), "seed %d: who comes later is a stranger" % n)
	check(told.size() >= 4, "not always the same mistake", str(told.keys()))
	var none: GameSession = GameSession.create(5, "Standard")
	none.heroes.clear()
	Salin.switch(none, "word", true)
	same(SalinCore.holders(Salin.book(none), "well").size(), 0, "nobody there, nobody knows it")


func _off() -> void:
	var s: GameSession = account(200, 5)
	calm(s)
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	check(not s.raid.mind.has("salin"), "switched off, a fight knows nothing of it")
	same(s.shout_word("well")["ok"], false, "and nothing can be shouted")
	same(SalinFight.words(s.raid).size(), 0, "and there is no button")


func _right() -> void:
	var s: GameSession = _stage()
	var sim: CombatSimulator = s.raid
	var row: Dictionary = SalinFight.words(sim)[0]
	check(row["ok"] and row["known"] == 2 and row["word"] == "Well!", "the button is there", str(row))
	var ce: float = sim.ctl.ce
	check(s.shout_word("well")["ok"], "shouted")
	near(sim.ctl.ce, ce - row["cost"], "it costs what the button says")
	var now: Dictionary = _f(sim)["now"]
	var a: CombatUnit = _body(sim, "a")
	var b: CombatUnit = _body(sim, "b")
	var m: CombatUnit = sim.unit(now["target"])
	check(now["cast"] == {"a": a.hero.hero_id, "b": b.hero.hero_id}, "each takes the part they had then")
	check((now["does"][a.uid][0]["at"] as Vector2).x < m.pos.x - 1.0 and (now["does"][b.uid][0]["at"] as Vector2).x > m.pos.x + 1.0, "in front and behind, before anybody has moved")
	var from: Array = [a.pos, b.pos]
	while float(now["wait"]) > 0.0:
		check(a.pos.distance_to(from[0]) < 0.4 and b.pos.distance_to(from[1]) < 0.4, "and until then they stand")
		sim.tick()
	var looked: bool = false
	var hp: float = m.hp
	var most: float = 0.0
	while not (_f(sim)["now"] as Dictionary).is_empty():
		looked = looked or m.target == a.uid
		hp = m.hp
		sim.tick()
		most = maxf(most, hp - m.hp)
	check(looked, "it looks at the one in front")
	check(b.pos.x > m.pos.x, "the other one is behind it", "%s %s" % [b.pos, m.pos])
	check(most > b.power * 1.8, "and the blow is worth more than any other", "%.0f of %.0f" % [most, b.power])
	check(str(_f(sim)["last"]).begins_with("It worked."), "the line says so", _f(sim)["last"])
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "salin_line" and e["text"] == _f(sim)["last"] and e["uid"] == b.uid), "and it is announced")


## Every way to tell it wrong, given to whoever it matters to. None may work, and each has a line that names the right person.
func _wrong() -> void:
	var moment: Dictionary = Salin.table()["ready"]
	var seen: Dictionary = {}
	for change: Dictionary in SalinCore.mistakes(moment):
		for role: String in SalinFight._wrong(moment, change):
			var s: GameSession = _stage(change, role)
			var who: String = _body(s.raid, role).label
			check(s.shout_word("well")["ok"], "shouted")
			var from: float = s.raid.time
			var line: String = _line(s.raid)
			check(line.begins_with(who + " only heard about it, and "), "%s of %s: the line names them" % [change, role], line)
			check(s.raid.time - from < 9.2, "%s: it ends" % change, str(s.raid.time - from))
			seen[line.trim_prefix(who)] = true
	check(seen.size() >= 6, "different mistakes read differently", str(seen.keys()))
	# the mistake is in the other part: this one does theirs right
	var ok: GameSession = _stage({"kind": "side", "beat": 0}, "b", "saw")
	ok.shout_word("well")
	check(_line(ok.raid).begins_with("It worked."), "a mistake in somebody else's part does no harm", _f(ok.raid)["last"])
	var saw: GameSession = _stage({"kind": "side", "beat": 1}, "b", "saw")
	saw.shout_word("well")
	check(_line(saw.raid).contains("only saw this from far off"), "who saw it is not said to have heard it", _f(saw.raid)["last"])
	var bluff: GameSession = _stage()
	bluff.shout_word("well", true)
	var now: Dictionary = _f(bluff.raid)["now"]
	same([now["does"][_body(bluff.raid, "a").uid][0]["side"], now["does"][_body(bluff.raid, "b").uid][0]["side"]], ["behind", "front"], "a bluff turns the sides round")


func _refusals() -> void:
	var s: GameSession = _stage()
	var sim: CombatSimulator = s.raid
	var no: Dictionary = SalinFight.table()["no"]
	s.shout_word("well")
	same(SalinFight.problem(sim, "well"), no["busy"], "one at a time")
	_line(sim)
	check(SalinFight.problem(sim, "well").begins_with("Wait"), "then a rest", SalinFight.problem(sim, "well"))
	_f(sim)["rest"] = 0.0
	sim.ctl.ce = 5.0
	same(SalinFight.problem(sim, "well"), no["energy"], "not without energy")
	var before: int = sim.log.size()
	same(s.shout_word("well")["ok"], false, "refused")
	same([sim.ctl.ce, sim.log.size()], [5.0, before], "and what is refused costs nothing and is not written down")
	sim.ctl.ce = 100.0
	var m: CombatUnit = sim.in_it(1)[0]
	same(_f(sim)["heard"], {m.uid: 1}, "it has heard it once")
	m.style = "melee"
	same(SalinFight.problem(sim, "well"), no["archer"], "it needs somebody who shoots")
	m.style = "ranged"
	s.shout_word("well")
	same((_f(sim)["now"]["slow"] as Dictionary).size(), 2, "the second time they are slower")
	_line(sim)
	_f(sim)["rest"] = 0.0
	same(SalinFight.problem(sim, "well"), no["tired"], "the third time they will not")
	for id: String in _f(sim)["tired"]:
		_f(sim)["tired"][id] = 0.01
	sim.tick()
	same(SalinFight.problem(sim, "well"), "", "later they will")
	var fooled: Array[int] = [0, 0]
	for n: int in 60:
		for heard: int in 2:
			var t: GameSession = _fresh_words(s)
			_f(t.raid)["heard"] = {m.uid: heard * 5}
			t.raid.minds = DeterministicStream.derive(n, "SALIN", 7)
			t.shout_word("well")
			fooled[heard] += int(not _f(t.raid)["now"]["wary"])
	check(fooled[0] == 60 and fooled[1] < 15, "who has heard it often does not look", str(fooled))


## The same stage with every word unused.
func _fresh_words(s: GameSession) -> GameSession:
	_f(s.raid).merge({"now": {}, "rest": 0.0, "tired": {}, "uses": {}}, true)
	s.raid.ctl.ce = 100.0
	return s


func _drop_out() -> void:
	for how: String in ["dead", "panic", "sent", "target"]:
		var s: GameSession = _stage()
		var sim: CombatSimulator = s.raid
		s.shout_word("well")
		var b: CombatUnit = _body(sim, "b")
		var uid: int = b.uid
		for i: int in 24:
			sim.tick()
		match how:
			"dead":
				b.dead = true
			"panic":
				b.panic = 3.0
			"sent":
				b.order_pos = Vector2(3, 3)
				b.order_left = 5.0
			"target":
				sim.unit(_f(sim)["now"]["target"]).gone = true
		sim.tick()
		check(how == "target" and (_f(sim)["now"] as Dictionary).is_empty() or not (_f(sim)["now"].get("does", {}) as Dictionary).has(uid), how + ": they are out of it at once")
		var line: String = _line(sim)
		check((_f(sim)["now"] as Dictionary).is_empty() and line.contains({"dead": "fell", "panic": "ran", "sent": "sent", "target": "gone"}[how]), how + ": it ends and says why", line)
		check(not SalinFight.turn(sim, _body(sim, "a"), 0.05), how + ": and the other one is free")


func _nobody() -> void:
	var s: GameSession = _stage()
	_f(s.raid)["words"][0]["carriers"] = {}
	var row: Dictionary = SalinFight.words(s.raid)[0]
	check(row["ok"] and row["known"] == 0, "a word nobody knows is still there", str(row))
	check(s.shout_word("well")["ok"] and (_f(s.raid)["now"] as Dictionary).is_empty(), "nobody answers")
	check(str(_f(s.raid)["last"]).begins_with("Nobody here knows"), "and the line says so", _f(s.raid)["last"])


## A real floor, saved in the middle of a word: both go on to the same end.
func _saved() -> void:
	var s: GameSession = _in(200)
	_until(s)
	check(s.shout_word("well")["ok"], "shouted on a real floor")
	for i: int in 30:
		s.raid.tick()
	check(not (_f(s.raid)["now"] as Dictionary).is_empty(), "saved while it goes on")
	var t: GameSession = _again(s)
	for i: int in 700:
		s.raid.tick()
		t.raid.tick()
	same(Rewatch.mark(t.raid), Rewatch.mark(s.raid), "the same fight after a reload")
	same(str(_f(t.raid)), str(_f(s.raid)), "and the same words in it")


func _until(s: GameSession) -> void:
	while s.raid.outcome == "" and s.raid.ticks < 5000 and (SalinFight.problem(s.raid, "well") != "" or SalinFight._here(s.raid, _f(s.raid)["words"][0]).size() < 2):
		s.raid.tick()


func _replayed() -> void:
	var s: GameSession = _in(201)
	_until(s)
	check(s.shout_word("well")["ok"], "shouted")
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
	if s.raid.outcome == "":
		s.raid.outcome = "evacuated"
	var last: String = _f(s.raid)["last"]
	Rewatch.end(s)
	var sim: CombatSimulator = Rewatch.open(s)
	check(sim != null, "it can be looked at again")
	while sim.outcome == "" and sim.ticks < s.raid.ticks:
		sim.tick()
	same(Rewatch.mark(sim), Rewatch.mark(s.raid), "a replay comes out the same")
	same(_f(sim)["last"], last, "with the same line")


## All five along: the first shout already shows one who has it right and one who has not.
func _mixed() -> void:
	for n: int in range(300, 312):
		var s: GameSession = _in(n)
		var sim: CombatSimulator = s.raid
		var w: Dictionary = _f(sim)["words"][0]
		var m: CombatUnit = sim._spawn("slinger", sim.living(0)[0].pos + Vector2(3, 0))
		var cast: Dictionary = SalinFight._cast(_f(sim), w, SalinFight._here(sim, w), m)
		var right: int = 0
		var wrong: int = 0
		for role: String in cast:
			right += int(w["carriers"][cast[role]]["how"] == "did")
			wrong += int((w["carriers"][cast[role]]["wrong"] as Dictionary).has(role))
		check(cast.size() == 2 and right == 1 and wrong == 1, "seed %d: one of each, and the wrong part is the one that is wrong" % n, str(cast))
		for id: String in w["carriers"].keys():
			if w["carriers"][id]["how"] == "heard":
				w["carriers"].erase(id)
		cast = SalinFight._cast(_f(sim), w, SalinFight._here(sim, w), m)
		check(cast == w["who"], "seed %d: whoever was told stayed at home, and both do what they did" % n, str(cast))


## The mistake is told when they start to move, and not a second time at the end.
func _early() -> void:
	var s: GameSession = _stage({"kind": "side", "beat": 1}, "b")
	var sim: CombatSimulator = s.raid
	s.shout_word("well")
	var at: Array[float] = []
	var from: float = sim.time
	var why: String = ""
	while not (_f(sim)["now"] as Dictionary).is_empty():
		sim.tick()
		why = _f(sim)["now"].get("why", why)
		for e: Dictionary in sim.events:
			if e["t"] == "salin_line":
				at.append(sim.time - from)
	check(at.size() == 1 and at[0] > 0.8 and at[0] < 1.2 and why == _f(sim)["last"] and why.ends_with("went in front, not behind."), "told once, as they start", "%s %s" % [at, why])
	var t: GameSession = _stage({"kind": "order", "beat": 0}, "a")
	_word_of(t, "pair", {"kind": "order", "beat": 0}, "b")
	t.shout_word("well")
	var line: String = _line(t.raid)
	same(line, "It worked, though %s only heard about it." % _body(t.raid, "b").label, "a wrong copy that came off is still told")


func _late() -> void:
	var s: GameSession = _stage()
	var a: CombatUnit = _body(s.raid, "a")
	a.pos = Vector2(4, 8)
	a.speed = 0.2
	s.shout_word("well")
	same(_line(s.raid), a.label + " came too late.", "the one who was late is named, not the other one")
	s = _stage()
	var b: CombatUnit = _body(s.raid, "b")
	b.pos = Vector2(4, 8)
	b.speed = 0.2
	_f(s.raid)["uses"][b.hero.hero_id] = 1
	_f(s.raid)["tired"][b.hero.hero_id] = 20.0
	s.shout_word("well")
	same(_line(s.raid), b.label + " was tired from the last time, and came too late.", "and why, when they were tired")


func _fits() -> void:
	var sim: CombatSimulator = _stage().raid
	for row: Array in [["slinger", "archer"], ["shaman", "archer"], ["raider", "brute"], ["goblin", "melee"], ["chieftain", "boss"]]:
		var m: CombatUnit = sim._spawn(row[0], Vector2(15, 8))
		for sort: String in ["archer", "brute", "melee", "boss"]:
			same(SalinFight.fits({"fits": sort}, m), sort == row[1], "%s is %s: %s" % [row[0], sort, sort == row[1]])
		check(SalinFight.fits({"fits": row[0]}, m) and SalinFight.fits({"fits": ""}, m) and not SalinFight.fits({"fits": "egg"}, m), "%s by its own name" % row[0])


## Puts another shape in the place of the word on the stage, with this mistake in the copy of whoever has that role.
func _word_of(s: GameSession, shape: String, change: Dictionary = {}, whose: String = "") -> void:
	var w: Dictionary = _f(s.raid)["words"][0]
	var moment: Dictionary = {"roles": ["a", "b"], "beats": SalinMoments.table()["shapes"][shape]["beats"]}
	w["truth"] = (moment["beats"] as Array).duplicate(true)
	for id: String in w["carriers"]:
		w["carriers"][id].merge({"how": "did", "right": true, "beats": w["truth"], "wrong": {}}, true)
	if whose != "":
		w["carriers"][w["who"][whose]].merge({"how": "heard", "right": false, "beats": SalinCore.changed(moment, change), "wrong": SalinFight._wrong(moment, change)}, true)


## Every shape there is can come off, and whether it did is not told by a bait where there is none.
func _without_bait() -> void:
	for shape: String in SalinMoments.table()["shapes"]:
		var s: GameSession = _stage()
		_word_of(s, shape)
		check(s.shout_word("well")["ok"], shape + ": shouted")
		var from: float = s.raid.time
		var line: String = _line(s.raid)
		check(line.begins_with("It worked." if shape in ["behind", "drew"] else "They did it the way it was done then."), shape + ": it comes off", line)
		check(s.raid.time - from < 9.2, shape + ": it ends")
	for shape: String in ["stab", "held"]:
		var s: GameSession = _stage()
		_word_of(s, shape, {"kind": "side", "beat": 0}, "a")
		var a: CombatUnit = _body(s.raid, "a")
		s.shout_word("well")
		var mark: CombatUnit = s.raid.unit(_f(s.raid)["now"]["target"])
		var beyond: bool = false
		while not (_f(s.raid)["now"] as Dictionary).is_empty():
			s.raid.tick()
			beyond = beyond or a.pos.x > mark.pos.x
		check(beyond, shape + ": whoever holds it on the wrong side really goes there", str(a.pos))
		check(str(_f(s.raid)["last"]).contains(a.label + " only heard about it, and went behind"), shape + ": and that is why it fails", _f(s.raid)["last"])
	var late: GameSession = _stage()
	_word_of(late, "held")
	_body(late.raid, "b").speed = 0.1
	late.shout_word("well")
	same(_line(late.raid), _body(late.raid, "b").label + " came too late.", "nobody strikes in it, and the one who was late is named")


## Whoever was startled is open to everybody for a while, and nobody is without a word that worked.
func _off_guard() -> void:
	var s: GameSession = _stage()
	var t: CombatUnit = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 1 and not u.boss)[0]
	same(SalinFight.opening(t), 1.0, "nobody is off guard before")
	SalinFight._startle(s.raid, t)
	check(SalinFight.opening(t) > 1.2, "a word that worked leaves it open", str(SalinFight.opening(t)))
	same(t.tag, "Off guard", "and that can be read above it")
	var plain: float = SalinFight.opening(t)
	t.boss = true
	check(SalinFight.opening(t) > 1.0 and SalinFight.opening(t) < plain, "a boss less so")
	t.boss = false
	for i: int in 70:
		s.raid._tick_timers(t, 0.1)
	same(SalinFight.opening(t), 1.0, "and it passes")


## Party 2 carries what it knows, though it is not on the field yet.
func _reserve() -> void:
	var s: GameSession = SalinTrialRun.squad(4, 200, 0)
	s.summon("normal")
	calm(s)
	var who: Array = Salin.book(s)["carriers"].keys()
	var squad: Array[String] = ids(s, 6).filter(func(id: String) -> bool: return id != who[0])
	var second: Array[String] = [who[0]]
	var went: Dictionary = s.start_expedition(4, squad, squad[0], {}, second)
	check(went["ok"], "Party 2 waits at the portal", str(went))
	if s.raid == null:
		return
	check(not s.raid.units.any(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == who[0]) and _f(s.raid)["words"][0]["carriers"].has(who[0]), "the reserve brings its copy")
	var two: GameSession = account(200, 5)
	two.heroes.resize(2)
	Salin.switch(two, "word", true)
	check(not Salin.book(two)["moments"].has("well"), "with two there is nobody to tell it to yet")


func _dark() -> void:
	var s: GameSession = _stage()
	s.raid.night = {"alarm": -1.0}
	var ce: float = s.raid.ctl.ce
	same(s.shout_word("well"), {"ok": false, "reason": "Not in the dark. They would be heard"}, "nobody shouts in the dark")
	same(s.raid.ctl.ce, ce, "and it costs nothing")
	s.raid.night = {"alarm": 3.0}
	check(s.shout_word("well")["ok"], "after the alarm they do")
	s = _stage()
	s.raid.tour = {"parley": {"state": "talk", "kin": -5, "bands": []}}
	check(Parley.open(s.raid), "a band waits for an answer")
	check(s.shout_word("well")["ok"] and not Parley.open(s.raid), "and a shout is one")
