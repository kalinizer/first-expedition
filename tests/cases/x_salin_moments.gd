extends TestCase
## A word for something they did: every offer has its entry in the fight, a name is held to its rules, the word goes from mouth to mouth
## with one mistake, two who were there put it right, and with the last who knew it, it is gone.


func title() -> String:
	return "A word for it"


## A finished fight under the bot, not yet settled. evac: called back after that many ticks. STAY: nobody calls them back.
func _fight(seed_value: int, f: int, evac: int = -1) -> GameSession:
	var s: GameSession = account(seed_value, 6)
	calm(s)
	s.salin_switch("full", true)
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + 6, 2)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	var bot: TestBot = TestBot.new(s)
	bot.evacuates = evac != STAY
	while s.raid.outcome == "" and s.raid.ticks < 6000:
		s.raid.tick()
		if s.raid.ticks == evac:
			s.raid.emergency_evacuate()
		if s.raid.ticks % 6 == 0:
			bot._command(s.raid)
	return s


const STAY: int = -2


func run() -> void:
	_shapes()
	_offers()
	_made_up()
	_names()
	_words_out()
	_nights()
	_two_who_saw()
	_last_one()
	_off()
	await _page()
	finished = true


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


## Every shape can be told wrongly in ways that are really different, and every suggested word can be shouted.
func _shapes() -> void:
	var t: Dictionary = SalinMoments.table()
	var acts: Array = Salin.table()["acts"]
	var bad: Array = []
	var bare: GameSession = account(3, 1)
	bare.salin_switch("full", true)
	for k: String in t["shapes"]:
		var row: Dictionary = t["shapes"][k]
		var m: Dictionary = {"roles": ["a", "b"], "beats": row["beats"]}
		if (row["beats"] as Array).size() < 2 or (row["beats"] as Array).size() > 4:
			bad.append(k + " length")
		for b: Dictionary in row["beats"]:
			if not acts.has(b["does"]) or not ["a", "b"].has(b["who"]) or not ["", "front", "behind", "left", "right"].has(b["side"]) or b["to"] != "target":
				bad.append(k + " beat")
		var truth: Array = SalinCore.changed(m, {})
		for c: Dictionary in SalinCore.mistakes(m):
			if SalinCore.changed(m, c) == truth:
				bad.append("%s: %s is no mistake" % [k, c])
		for w: String in (row["words"] as Array) + (t["spare"] as Array):
			if SalinMoments.wrong(bare, w) != "":
				bad.append(w)
	check(bad.is_empty(), "every shape can be done and be told wrongly, every suggestion can be shouted", str(bad))
	check((t["chains"] as Dictionary).keys().all(func(id: String) -> bool: return t["shapes"].has(t["chains"][id])) and CombatRules.chains().all(func(c: Dictionary) -> bool: return t["chains"].has(c["id"])), "every chain has its shape")


var _seen: Dictionary = {}               # shape -> how often real fights offered it
var _kept: Dictionary = {}               # an account just home with at least two offers


## Read off the raid by other means than the ones that made it.
func _proof(s: GameSession, sim: CombatSimulator, o: Dictionary, line: Array, home: Array) -> String:
	if int(o["entry"]) < 0 or int(o["entry"]) >= line.size():
		return "no entry"
	var e: Dictionary = line[o["entry"]]
	var names: Array = ["a", "b"].map(func(k: String) -> String: return s.hero(o["people"][k]).given_name() if s.hero(o["people"][k]) != null else "?")
	var kinds: Dictionary = {"stab": ["chain"], "crack": ["chain"], "pin": ["chain"], "pair": ["pair"], "behind": ["boss_kill", "last_kill"], "drew": ["boss_kill", "last_kill"], "held": ["evac"], "broke": ["part", "guard"]}
	if not (kinds[o["shape"]] as Array).has(e["kind"]) or not is_equal_approx(float(e["at"]), float(o["at"])):
		return "wrong entry"
	if o["people"]["a"] == o["people"]["b"] or not (o["people"] as Dictionary).values().all(func(id: String) -> bool: return home.has(id)):
		return "not two who came home"
	if not names.all(func(n: String) -> bool: return str(o["line"]).contains(n)) or str(o["line"]).contains("{"):
		return "the sentence: " + o["line"]
	match e["kind"]:
		"chain":
			if e["with"] != names[0] or e["hero"] != o["people"]["b"] or not str(o["line"]).contains(str(e["on"]).trim_prefix("The ")):
				return "other people"
		"part", "guard":
			if e["hero"] != o["people"]["a"] or not line.any(func(k: Dictionary) -> bool: return k["kind"] == "boss_kill" and k["hero"] == o["people"]["b"] and float(k["at"]) >= float(e["at"])):
				return "other people"
		"boss_kill", "last_kill":
			var after_him: bool = sim.units.any(func(m: CombatUnit) -> bool: return m.team == 1 and m.dead and m.label == e["target"] and m.target >= 0 and sim.unit(m.target).hero != null and sim.unit(m.target).hero.hero_id == o["people"]["a"] and m.scars.has(o["people"]["b"]))
			if e["hero"] != o["people"]["b"] or not after_him:
				return "it was not after them"
	for id: String in o["saw"]:
		if not home.has(id) or (o["people"] as Dictionary).values().has(id) or not sim.units.any(func(m: CombatUnit) -> bool: return m.team == 1 and m.scars.has(id)):
			return "somebody saw it who was not there"
	return ""


func _offers() -> void:
	var wrong: Array = []
	var many: int = 0
	var without: int = 0
	for at: Array in [[4100, 1, -1], [4101, 2, -1], [4100, 3, -1], [4102, 3, -1], [4100, 4, -1], [4101, 7, -1], [4100, 5, STAY], [4100, 4, 500], [4101, 4, 700]]:
		var s: GameSession = _fight(at[0], at[1], at[2])
		var sim: CombatSimulator = s.raid
		var place: String = sim.bp.floor_name
		s.finish_expedition()
		var all: Array[Dictionary] = SalinMoments.offers(s)
		many = maxi(many, all.size())
		without += int(all.is_empty())
		for o: Dictionary in all:
			_seen[o["shape"]] = int(_seen.get(o["shape"], 0)) + 1
			var why: String = _proof(s, sim, o, s.report["timeline"], s.report["survivors"])
			if why != "" or o["place"] != place or int(o["day"]) != s.clock.day() or (o["words"] as Array).size() != 3:
				wrong.append("%s: %s" % [why, o])
		if all.size() >= 2 and _kept.is_empty() and s.heroes.size() >= 5:
			_kept = s.to_dict()
	print("       offered: %s, fights without: %d" % [_seen, without])
	check(wrong.is_empty(), "every offer has its entry, its people and its enemy", str(wrong))
	check(_seen.size() >= 3 and many <= 3 and without > 0, "different things are offered, three at most, and sometimes nothing", "%s %d %d" % [_seen, many, without])


## What is found when the fight is changed by hand, before it is put away.
func _made_up() -> void:
	var s: GameSession = _fight(4100, 3)
	var sim: CombatSimulator = s.raid
	var home: Array = sim.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and not u.dead).map(func(u: CombatUnit) -> String: return u.hero.hero_id)
	var r: Dictionary = {"timeline": sim.timeline.duplicate(true), "survivors": home, "floor_name": sim.bp.floor_name}
	var shapes: Callable = func(x: Dictionary) -> Array: return SalinMoments.found(s, x).map(func(o: Dictionary) -> String: return o["shape"])
	check(shapes.call(r).has("behind"), "a boss that was drawn and struck from behind", str(shapes.call(r)))
	var none: Dictionary = r.merged({"timeline": []}, true)
	check(shapes.call(none).is_empty(), "a fight that wrote nothing down offers nothing")
	check(shapes.call(r.merged({"survivors": []}, true)).is_empty(), "nor does one nobody came home from")
	var boss: CombatUnit = sim.units.filter(func(u: CombatUnit) -> bool: return u.boss)[0]
	var end: Dictionary = r["timeline"].filter(func(e: Dictionary) -> bool: return e["kind"] == "boss_kill")[0]
	var killer: CombatUnit = sim.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == end["hero"])[0]
	var was: int = boss.target
	boss.target = killer.uid
	check(not shapes.call(r).has("behind") and not shapes.call(r).has("drew"), "when it was after the one who struck, nobody drew it")
	boss.target = was
	for k: String in killer.lived.keys():
		if k.begins_with("from_behind"):
			killer.lived.erase(k)
	check(not shapes.call(r).has("behind") and shapes.call(r).has("drew"), "nobody is said to have been behind it who never was", str(shapes.call(r)))
	var two: Array = sim.units.filter(func(u: CombatUnit) -> bool: return u.hero != null).slice(0, 2)
	var pair: Dictionary = {"at": 9.0, "kind": "pair", "hero": two[0].hero.hero_id, "name": two[0].label, "with": two[1].label, "what": "The Keyhole"}
	check(shapes.call(r.merged({"timeline": [pair]}, true)).is_empty(), "a move for two on nobody knows whom is not offered")
	pair["on"] = boss.label
	var got: Array[Dictionary] = SalinMoments.found(s, r.merged({"timeline": [pair]}, true))
	check(got.size() == 1 and got[0]["people"] == {"a": two[1].hero.hero_id, "b": two[0].hero.hero_id} and got[0]["fits"] == "boss", "and is when it is known", str(got))
	var called: Dictionary = r.merged({"timeline": [{"at": 20.0, "kind": "evac"}]}, true)
	for u: CombatUnit in sim.units:
		if u.hero != null:
			u.gone = true
	check(shapes.call(called).is_empty(), "called back with nobody in the way: nothing")
	boss.dead = false
	boss.held_by = two[0].uid
	got = SalinMoments.found(s, called)
	check(got.size() == 1 and got[0]["shape"] == "held" and got[0]["people"]["a"] == two[0].hero.hero_id, "one held it while the others got away", str(got))


func _names() -> void:
	var s: GameSession = GameSession.from_dict(_kept.duplicate(true))
	var no: Dictionary = SalinMoments.table()["no"]
	var o: Dictionary = SalinMoments.offers(s)[0]
	for w: Array in [["", "least"], ["a", "least"], ["A!", "least"], ["Abcdefghijklm", "most"], ["Two words", "letters"], ["No!!", "letters"], ["!No", "letters"], ["No1", "letters"]]:
		same(s.name_moment(0, w[0])["reason"], no[w[1]], "'%s' is no word" % w[0])
	same(s.name_moment(7, "Fine")["reason"], no["none"], "nor is there a seventh moment")
	check(s.name_moment(0, "  Lantern!  ")["ok"], "a word with a ! and too much air around it")
	var book: Dictionary = Salin.book(s)
	var id: String = (book["moments"] as Dictionary).keys()[0]
	same(book["moments"][id]["word"], "Lantern!", "trimmed")
	same(book["moments"][id]["beats"], o["beats"], "with what they did")
	same(book["moments"][id]["who"], o["people"], "and who did it")
	var wrong: Array = []
	for h: HeroData in s.heroes:
		var has: Dictionary = SalinCore.of(book, h.hero_id, id)
		var want: String = "did" if (o["people"] as Dictionary).values().has(h.hero_id) else "saw" if (o["saw"] as Array).has(h.hero_id) else ""
		if str(has.get("how", "")) != want or want != "" and (not SalinCore.right(book, has["version"]) or not is_equal_approx(float(has["trust"]), 1.0 if want == "did" else 0.8)):
			wrong.append([h.given_name(), want, has])
	check(wrong.is_empty() and s.heroes.any(func(h: HeroData) -> bool: return SalinCore.of(book, h.hero_id, id).is_empty()), "those who did it, those who were near, and nobody else", str(wrong))
	check(SalinMoments.offers(s).is_empty() and not s.name_moment(0, "Other")["ok"], "one word for one fight")
	for w: String in ["Aa", "Bb", "Cc", "Dd", "Ee"]:
		s.salin["offers"] = [o.duplicate(true)]
		same(s.name_moment(0, "lanTERN")["reason"], no["clash"], "no two alike, whatever the letters look like")
		check(s.name_moment(0, w)["ok"], "a further word")
	s.salin["offers"] = [o.duplicate(true)]
	same(s.name_moment(0, "Seventh")["reason"], no["full"], "six and no more")


func _words_out() -> void:
	var s: GameSession = GameSession.from_dict(_kept.duplicate(true))
	var before: PackedByteArray = var_to_bytes(s.salin)
	check(before == var_to_bytes(_again(s).salin), "offers come through a save")
	var kept: Array = s.salin["offers"].duplicate(true)
	s = account(4300, 5)                     # rested people: the others are still in bed
	calm(s)
	s.salin_switch("full", true)
	s.salin["offers"] = kept
	check(not SalinMoments.offers(s).is_empty(), "there until then")
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	check(s.raid != null and SalinMoments.offers(s).is_empty(), "in the next fight they are gone")
	s.raid.outcome = "evacuated"
	s.raid.timeline.clear()
	s.finish_expedition()
	check(SalinMoments.offers(s).is_empty(), "and stay gone after it")


## A small house: two did it, the rest never heard of it.
func _house(seed_value: int, people: int = 8) -> GameSession:
	var s: GameSession = account(seed_value, people)
	calm(s)
	s.bonds.ties.clear()
	s.salin_switch("full", true)
	s.salin["offers"] = [{"shape": "drew", "roles": ["a", "b"], "fits": "archer", "beats": SalinMoments.table()["shapes"]["stab"]["beats"].duplicate(true), "place": "x", "day": s.clock.day(), "line": "l", "entry": 0, "at": 1.0,
		"people": {"a": s.heroes[0].hero_id, "b": s.heroes[1].hero_id}, "saw": [], "words": []}]
	check(s.name_moment(0, "Kettle!")["ok"], "a word to begin with")
	return s


func _tie(s: GameSession, a: int, b: int, type: String = "bonded") -> void:
	s.bonds.ties.append({"a": s.heroes[a].hero_id, "b": s.heroes[b].hero_id, "type": type, "title": "t", "settled": false})


func _nights() -> void:
	var first_friend: int = 0
	var told_at_all: int = 0
	var worst: int = 0
	var parted: Array = []
	var notes: int = 0
	for n: int in 12:
		var s: GameSession = _house(700 + n)
		_tie(s, 0, 5)
		_tie(s, 1, 2, "sworn_enemies")
		var t: GameSession = null
		var order: Array = []
		for night: int in 8:
			if night == 3:
				t = _again(s)
			var had: int = SalinCore.holders(Salin.book(s), "w1").size()
			var said: int = s.notes.size()
			SalinMoments.dawn(s)
			notes = maxi(notes, s.notes.size() - said)
			var now: Array = SalinCore.holders(Salin.book(s), "w1")
			worst = maxi(worst, now.size() - had)
			order.append_array(now.slice(had))
			if t != null:
				SalinMoments.dawn(t)
				if var_to_bytes(t.salin) != var_to_bytes(s.salin):
					parted.append([n, night])
		told_at_all += int(not order.is_empty())
		first_friend += int(not order.is_empty() and order[0] == s.heroes[5].hero_id)
		var enemy: Dictionary = SalinCore.of(Salin.book(s), s.heroes[2].hero_id, "w1")
		check(enemy.is_empty() or enemy["from"] != s.heroes[1].hero_id, "nobody tells it to somebody they cannot stand")
		for id: String in order:
			var has: Dictionary = SalinCore.of(Salin.book(s), id, "w1")
			if has["how"] != "heard" or (Salin.book(s)["versions"][has["version"]]["change"] as Dictionary).is_empty() and ((s.salin["heard_from"][id]["w1"] as Array).size() < 2):
				check(false, "whoever was told by one has one thing wrong", str(has))
			if id == s.heroes[5].hero_id and has["from"] == s.heroes[0].hero_id and SalinCore.right(Salin.book(s), has["version"]) == false:
				near(float(has["trust"]), 0.7, "a friend is believed more")
		var u: GameSession = _house(700 + n)
		_tie(u, 0, 5)
		_tie(u, 1, 2, "sworn_enemies")
		for night: int in 8:
			SalinMoments.dawn(u)
		check(var_to_bytes(u.salin) == var_to_bytes(s.salin), "the same seed goes the same way")
	same(told_at_all, first_friend, "a friend hears it first")
	check(told_at_all >= 10, "in a week the word has gone round a little", str(told_at_all))
	same(worst, 2, "two tellings a night at most")
	check(notes <= 1, "one line a day at most", str(notes))
	check(parted.is_empty(), "saved in between, it goes on the same", str(parted))
	var laid: GameSession = _house(700)
	_tie(laid, 0, 5)
	for day: int in 8:
		laid.salin["table"] = {"day": laid.clock.day()}
		SalinMoments.dawn(laid)
	same(SalinCore.holders(Salin.book(laid), "w1").size(), 2, "where a table was laid nothing is told beside it")


func _two_who_saw() -> void:
	var s: GameSession = _house(720)
	var book: Dictionary = Salin.book(s)
	var who: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	same(SalinMoments.tell(s, who[0], who[3], "w1", 5), "new", "told by one")
	check(not SalinCore.right(book, SalinCore.of(book, who[3], "w1")["version"]), "wrong in one thing")
	near(float(SalinCore.of(book, who[3], "w1")["trust"]), 0.5, "and half sure of it")
	same(SalinMoments.tell(s, who[0], who[3], "w1", 6), "again", "the same one again changes nothing")
	check(not SalinCore.right(book, SalinCore.of(book, who[3], "w1")["version"]), "still wrong")
	same(SalinMoments.tell(s, who[3], who[4], "w1", 7), "new", "passed on by somebody who only heard")
	same(SalinMoments.tell(s, who[0], who[4], "w1", 8), "again", "one who was there is not two")
	s = _again(s)
	book = Salin.book(s)
	same(SalinMoments.tell(s, who[1], who[3], "w1", 9), "right", "the second who was there, days later")
	var has: Dictionary = SalinCore.of(book, who[3], "w1")
	check(SalinCore.right(book, has["version"]) and has["how"] == "heard" and float(has["trust"]) >= 0.8, "now it is right, and they are sure", str(has))
	same(SalinMoments.tell(s, who[3], who[0], "w1", 9), "", "nobody tells it to those who did it")


func _last_one() -> void:
	var s: GameSession = _house(730, 6)
	_tie(s, 0, 4)
	var old: Dictionary = s.memorial.to_dict()
	check(not old.has("words"), "a wall without words is saved as it always was")
	var wall: MemorialArchive = MemorialArchive.new()
	wall.from_dict(old)
	check(wall.words.is_empty(), "and an old one loads")
	for night: int in 4:
		SalinMoments.dawn(s)
	s = _again(s)
	var last: String = ""
	while not SalinCore.holders(Salin.book(s), "w1").is_empty():
		last = SalinCore.holders(Salin.book(s), "w1")[0]
		check(s.memorial.words.is_empty(), "as long as one knows it, nothing is on the wall")
		var h: HeroData = s.hero(last)
		s.memorial.record_death(h, "Ashfall", s.clock.day(), "a goblin", 1, {})
		s.heroes.erase(h)
		Salin.dawn(s)
	same(s.memorial.words.size(), 1, "with the last of them it is on the wall, once")
	var row: Dictionary = s.memorial.words[0]
	check(row["last"] == last and row["word"] == "Kettle!" and str(row["line"]).contains(row["name"]) and str(row["line"]).contains("Kettle!") and row["name"] == str(s.memorial.of(last)["name"]).get_slice(" ", 0), "beside whoever knew it last", str(row))
	check(s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains("Kettle!") and str(n["text"]).contains(row["name"])), "and it is said")
	same(_again(s).memorial.words, s.memorial.words, "the wall comes through a save")
	Salin.dawn(s)
	same(s.memorial.words.size(), 1, "once and not again")


func _off() -> void:
	var s: GameSession = _fight(4100, 1)
	s.salin["on"]["full"] = false
	var was: PackedByteArray = var_to_bytes(s.salin)
	var bare: GameSession = _again(s)
	bare.salin = {}
	bare.raid.mind.erase("salin")
	s.raid.mind.erase("salin")
	s.finish_expedition()
	bare.finish_expedition()
	check(not s.salin.has("offers") and SalinMoments.offers(s).is_empty() and not s.name_moment(0, "Word")["ok"], "switched off nothing is offered")
	for h: int in 60:
		s.advance_hour()
		bare.advance_hour()
	same(var_to_bytes(s.salin["book"]), var_to_bytes(bytes_to_var(was)["book"]), "nor told")
	var a: Dictionary = s.to_dict()
	var b: Dictionary = bare.to_dict()
	a.erase("salin")
	b.erase("salin")
	check(var_to_bytes(a) == var_to_bytes(b), "and the rest of the account is as if it had never been")


func _page() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: bool = g.autosave
	var before_that: Variant = g.session
	g.autosave = false
	g.session = GameSession.from_dict(_kept.duplicate(true))
	var port: SubViewport = SubViewport.new()
	port.size = Vector2i(740, 360)
	suite.root.add_child(port)
	var d: DebriefOverlay = DebriefOverlay.make(g.session.report)
	port.add_child(d)
	var home: Array = [0]
	d.done.connect(func() -> void: home[0] += 1)
	await suite.process_frame
	d._leave()
	for i: int in 4:
		await suite.process_frame
	var pages: Array = d.get_children().filter(func(c: Node) -> bool: return c is NamePage)
	check(pages.size() == 1 and home[0] == 0, "on the way home there is one question")
	var page: NamePage = pages[0]
	var many: int = SalinMoments.offers(g.session).size()
	var cards: Array = page.find_children("*", "Button", true, false)
	check(cards.size() == many + 1 and cards.all(func(b: Button) -> bool: return b.size.y > 47.9 and Rect2(0, 0, 740, 360).encloses(b.get_global_rect())), "a card for each, and Leave it")
	(cards[1] as Button).pressed.emit()
	for i: int in 4:
		await suite.process_frame
	page._typed.text = "x"
	page._keep()
	check(page._said.text != "" and home[0] == 0 and not page.is_queued_for_deletion(), "a word that will not do is said on the page")
	var low: float = 0.0
	for c: Control in [page._typed] + page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text in [NamePage._t("name"), NamePage._t("leave")]):
		low = maxf(low, c.get_global_rect().end.y)
	check(low < 180.0, "field and buttons lie above the keyboard", str(low))
	page._typed.text = "Threshold!"
	page._keep()
	same(Salin.book(g.session)["moments"].values().map(func(m: Dictionary) -> String: return m["word"]), ["Threshold!"], "named from the page")
	same(home[0], 1, "and then home, once")
	port.queue_free()
	await suite.process_frame
	g.session = before_that
	g.autosave = kept
