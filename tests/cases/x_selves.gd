extends "res://tests/cases/x_home.gd"
## Small things that make somebody one person, and what follows between two of them (items 39 to 56, 73).


func title() -> String:
	return "Selves: haircuts, left hands, noises, diaries, questions, words, collections, patches"


func run() -> void:
	Sound.muted = true
	_left_hands()
	_haircuts()
	_noises()
	await _finishing()
	_diaries()
	_questions()
	_words()
	_collecting()
	_patches()
	_dying_at_home()
	Sound.muted = false
	finished = true


## The day turns n times.
func _days(s: GameSession, n: int) -> void:
	for i: int in n:
		s.clock.hours += 24
		Selves.dawn(s)


func _left_hands() -> void:
	var s: GameSession = _home(4242, 40)
	var lefts: Array = s.heroes.filter(func(h: HeroData) -> bool: return Selves.left(s, h))
	check(lefts.size() >= 1 and lefts.size() <= 12, "a few are left-handed", str(lefts.size()))
	if lefts.is_empty():
		return
	var h: HeroData = lefts[0]
	check(h.visual.get("left", false) and Carriage.opts(h).get("left", false), "and the figure is told so")
	check(Selves.lines(s, h).has(Selves.table()["left_page"]), "their page says it")
	var old: Dictionary = h.to_dict()
	old.erase("selves")
	check(HeroData.from_dict(old).selves.is_empty(), "a save from before loads")


func _haircuts() -> void:
	var s: GameSession = _home(8123, 8)
	var who: HeroData = Selves.cutter(s)
	var before: Dictionary = {}
	for h: HeroData in s.heroes:
		before[h.hero_id] = LiveFigures.cut_of(h.visual, h.star_rank)
	_days(s, 40)
	var cut: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.selves.has("cut_by"))
	check(cut.size() >= 4 and not who.selves.has("cut_by"), "one of them cuts the others' hair, not their own", str(cut.size()))
	if cut.is_empty():
		return
	var h: HeroData = cut[0]
	check(LiveFigures.cut_of(h.visual, h.star_rank) != before[h.hero_id], "and it shows: the figure has another cut")
	check(" ".join(Selves.lines(s, h)).contains(who.given_name()), "their page says who did it", str(Selves.lines(s, h)))
	var again: GameSession = _home(8123, 8)
	_days(again, 40)
	check(bytes(again) == bytes(s), "the same seed gives the same haircuts")


func _noises() -> void:
	var s: GameSession = _home(5005, 24)
	var pair: Array = []
	for a: HeroData in s.heroes:
		for b: HeroData in s.heroes:
			if pair.is_empty() and Selves.bothers(s, a, b):
				pair = [a, b]
	check(not pair.is_empty(), "somebody cannot stand somebody's noise")
	if pair.is_empty():
		return
	check(" ".join(Selves.lines(s, pair[1])).contains("Cannot stand"), "and their page says whose", str(Selves.lines(s, pair[1])))
	check(not Selves.noise(s, pair[0]).is_empty(), "the noisy one's page names the noise")
	s.notes.clear()
	_days(s, 30)
	var names: Array = s.heroes.map(func(h: HeroData) -> String: return h.given_name())
	var said: Array = s.notes.filter(func(n: Dictionary) -> bool: return Selves.table()["noise"]["kinds"].any(func(k: Dictionary) -> bool:
		return k["says"].any(func(l: String) -> bool: return names.any(func(x: String) -> bool: return names.any(func(y: String) -> bool: return n["text"] == l.format({"who": x, "whom": y}))))))
	check(said.size() >= 5, "and they say so, in different words", str(said.size()))


func _finishing() -> void:
	var s: GameSession = _home(7316, 14)
	var g: Node = suite.root.get_node("GameState")
	g.session = s
	var home: Node3D = Node3D.new()
	suite.root.add_child(home)
	var citadel: ThreeTerraceCitadel = ThreeTerraceCitadel.new()
	home.add_child(citadel)
	var crowd: CitadelCrowd = CitadelCrowd.new()
	home.add_child(crowd)
	crowd.set_process(false)
	await suite.process_frame
	g.speed = 1
	g.paused = false
	var ways: Dictionary = {}
	for h: HeroData in s.heroes:
		h.activity = "Train"
		ways[Selves.finishes(s, h)] = h
	check(ways.has("tidy") and ways.has("drop"), "some tidy, some drop everything")
	if ways.has("tidy") and ways.has("drop"):
		_at(s, 10)
		_walk(crowd)
		for h: HeroData in [ways["tidy"], ways["drop"]]:
			h.activity = "Talk"
		for i: int in 6:
			crowd._process(0.1)
		check(crowd.actors[ways["tidy"].hero_id]["state"] == "kneel", "the tidy one kneels to put things back", str(crowd.actors[ways["tidy"].hero_id]["state"]))
		check(not crowd._left_out.is_empty(), "the other leaves them lying")
		var merry: HeroData = s.heroes[0]
		s.clock.hours += 1
		merry.selves["laughed"] = s.clock.hours
		_walk(crowd)
		crowd._lived = 0.5
		var near: Array = []
		for i: int in 2:
			crowd._process(0.0)
		for id: String in crowd.actors:
			var a: Dictionary = crowd.actors[id]
			var to: Vector3 = crowd.actors[merry.hero_id]["pos"] - a["pos"]
			if id != merry.hero_id and a["do"] in ["stand", "talk"] and (a["path"] as Array).is_empty() and to.length() < 9.0:
				near.append((a["face"] as Vector2).dot(Vector2(to.x, to.z).normalized()) > 0.99)
		check(crowd._laugh.visible and not near.has(false), "laughter is seen, and those near turn to it", "%d near" % near.size())
		s.clock.hours += 2
		crowd._process(0.1)
		check(crowd._left_out.is_empty(), "until somebody has picked them up")
	g.session = null
	g.paused = false
	home.queue_free()


func _diaries() -> void:
	var s: GameSession = _home(909, 6)
	var ids: Array = s.heroes.slice(0, 4).map(func(h: HeroData) -> String: return h.hero_id)
	var seen: Dictionary = {}
	for i: int in 8:
		s.clock.hours += 24
		Selves.after(s, {"survivors": ids, "dead": [], "outcome": "clear", "floor": i + 1})
		seen[" ".join(s.hero(ids[0]).selves["diary"][-1]["lines"])] = true
	var h: HeroData = s.hero(ids[0])
	same((h.selves["diary"] as Array).size(), int(Selves.table()["diary"]["keep"]), "they write after every trip, and the old pages go")
	same((h.selves["diary"][-1]["lines"] as Array).size(), 3, "three lines")
	check(seen.size() >= 7, "not the same three again", str(seen.size()))
	var found: int = 0
	for id: String in ids:
		var loyal: float = s.hero(id).loyalty
		check(s.read_diary(id)["ok"], "you may read it")
		var after: float = s.hero(id).loyalty
		s.read_diary(id)
		same(s.hero(id).loyalty, after, "reading the same pages again costs nothing")
		found += int(s.hero(id).selves.get("found", false))
		check(not s.hero(id).selves.get("found", false) or after < loyal, "and who finds out thinks less of you")
	for i: int in 40:
		s.clock.hours += 24
		Selves.after(s, {"survivors": ids, "dead": [], "outcome": "clear", "floor": 1})
		for id: String in ids:
			s.read_diary(id)
	found = ids.filter(func(id: String) -> bool: return s.hero(id).selves.get("found", false)).size()
	same(found, 4, "read often enough, they all find out")
	Selves.after(s, {"survivors": ids, "dead": [], "outcome": "clear", "floor": 1})
	check(Selves.table()["diary"]["guarded"].has(h.selves["diary"][-1]["lines"][2]), "and write nothing of themselves after")


func _questions() -> void:
	var s: GameSession = _home(3131, 6)
	var asked: HeroData = null
	for i: int in 10:
		_days(s, 1)
		for h: HeroData in s.heroes:
			if h.selves.has("ask"):
				asked = h
		if asked != null:
			break
	check(asked != null, "somebody asks you something about yourself")
	if asked == null:
		return
	var q: String = asked.selves["ask"]
	_days(s, 8)
	same(s.heroes.filter(func(h: HeroData) -> bool: return h.selves.has("ask")).size(), 1, "one question at a time, and it waits")
	var fond: float = asked.favorability
	check(s.answer_question(asked.hero_id, 1)["ok"], "you answer")
	check(asked.favorability > fond and not asked.selves.has("ask"), "it is taken in")
	var said: String = Selves.question(q)["answers"][1]["say"]
	check(" ".join(Selves.lines(s, asked)).contains(said), "their page keeps your answer", str(Selves.lines(s, asked)))
	s.notes.clear()
	_days(s, 10)
	var later: String = str(Selves.question(q)["answers"][1]["later"]).format({"who": asked.given_name()})
	check(s.notes.any(func(n: Dictionary) -> bool: return n["text"] == later), "and days later it comes back", later)
	check(not s.answer_question(asked.hero_id, 0)["ok"] or asked.selves.get("ask", "") != q, "not asked twice")


func _words() -> void:
	var s: GameSession = _home(6161, 6)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	b.home_dimension_id = a.home_dimension_id + 1
	s.bonds.ties.clear()
	s.bonds.bind(a, b, "bonded", "Shared Work", "")
	_days(s, 6)
	check(a.selves.has("word") and b.selves.has("word") and a.selves["word"]["word"] == b.selves["word"]["word"], "a friend from elsewhere is taught a word")
	if not a.selves.has("word"):
		return
	check(" ".join(Selves.lines(s, b)).contains(a.selves["word"]["word"]), "their page has it")
	var fight: GameSession = raid(93)
	var first: CombatUnit = fight.raid.in_it(0)[0]
	var second: CombatUnit = fight.raid.in_it(0)[1]
	for u: CombatUnit in [first, second]:
		u.hero.selves["word"] = {"word": "Ketu", "means": "behind you", "with": (second if u == first else first).hero.hero_id, "other": ""}
	Selves.ready(fight, [first.hero, second.hero])
	first.hp = first.max_hp * 0.4
	var heard: Array = []
	for i: int in 30:
		fight.raid.tick()
		heard.append_array(fight.raid.events.filter(func(e: Dictionary) -> bool: return e.get("kind", "") == "word"))
		if not heard.is_empty():
			break
	check(not heard.is_empty() and str(heard[0]["text"]).begins_with("Ketu"), "in a fight one calls it to the other", str(heard))


func _collecting() -> void:
	var s: GameSession = _home(2112, 5)
	var who: HeroData = Selves.collector(s)
	for f: int in [1, 2, 3]:
		Selves.after(s, {"survivors": [], "dead": [], "outcome": "clear", "floor": f, "first_clear": true})
	same((who.selves.get("things", []) as Array).size(), 3, "one of them keeps one thing from every floor")
	same(Selves.on_the_sill(s), 3, "and the row grows")
	Selves.after(s, {"survivors": [], "dead": [], "outcome": "clear", "floor": 3, "first_clear": false})
	same(Selves.on_the_sill(s), 3, "not twice from the same floor")
	check(" ".join(Selves.lines(s, who)).contains(who.selves["things"][-1]["thing"]), "their page names the newest")


func _patches() -> void:
	var s: GameSession = raid(93)
	var u: CombatUnit = s.raid.in_it(0)[0]
	var h: HeroData = u.hero
	var before: String = Carriage.cut(h)
	u.hp = u.max_hp * 0.2
	Selves.after(s, {"survivors": [h.hero_id], "dead": [], "outcome": "clear", "floor": 1})
	same(int(h.selves.get("patches", 0)), 1, "a bad fight leaves a tear to patch")
	check(Carriage.cut(h) != before and Carriage.cut(h).contains("patch1"), "and the figure wears it", Carriage.cut(h))
	check(Selves.lines(s, h).has(Selves.table()["patch"]["page"][0]), "the page says so")
	check(h.selves.has("laughed"), "and having nearly not come down, they laugh")
	s.clock.hours += 24
	Selves.after(s, {"survivors": [h.hero_id], "dead": [], "outcome": "clear", "floor": 1})
	same(int(h.selves["laughed"]), s.clock.hours - 24, "seldom: not again the next day")
	for i: int in 5:
		Selves.after(s, {"survivors": [h.hero_id], "dead": [], "outcome": "clear", "floor": 1})
	same(int(h.selves["patches"]), 3, "never more than three patches")


func _dying_at_home() -> void:
	var s: GameSession = _home(1771, 10)
	var early: int = s.heroes.size()
	_days(s, 30)
	check(s.heroes.size() == early and not s.heroes.any(func(h: HeroData) -> bool: return h.selves.has("ill")), "nobody sickens in the first weeks")
	var who: HeroData = null
	for i: int in 400:
		_days(s, 1)
		for h: HeroData in s.heroes:
			if not Selves.sick(h).is_empty():
				who = h
		if who != null:
			break
	check(who != null, "in time somebody falls ill", str(s.clock.day()))
	if who == null:
		return
	var id: String = who.hero_id
	check(not s.start_expedition(1, [id], id)["ok"], "who does not go to the Tower")
	check(not Selves.illness_lines(s, who).is_empty(), "their page says how it is")
	check(s.say_goodbye(id)["ok"], "there is time to sit with them")
	check(not s.say_goodbye(id)["ok"], "once")
	var word: String = Selves.sick(who)["word"]
	_days(s, int(Selves.table()["ill"]["days"]))
	check(s.hero(id) == null, "and then they die, at home")
	var f: Dictionary = s.memorial.of(id)
	check(f.get("way", "") == "home" and word.contains(str(f.get("last_words", "?"))), "the wall keeps what was said", str(f.get("cause", "")))
	var n: int = s.heroes.size()
	_days(s, 50)
	same(s.heroes.size(), n, "and it is long before anybody else")
