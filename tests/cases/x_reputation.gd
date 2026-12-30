extends TestCase
## What the road says about the Master, what the fairy wants for herself, and what the company says that is not so.


func title() -> String:
	return "Reputation, the fairy's own interest, the company"


func run() -> void:
	_nothing_yet()
	_from_deeds()
	_every_deed()
	_forgotten()
	_arrival()
	_carried_home()
	_a_name()
	_asks()
	_said_first()
	_her_word()
	_her_no()
	_her_book()
	_every_wish()
	_lies_first()
	_every_find()
	_owns_up()
	_cracks()
	_saved()
	_old_save()
	await _pages()
	finished = true


func _base(seed_value: int = 1901, people: int = 6) -> GameSession:
	var s: GameSession = account(seed_value, people)
	calm(s)
	s.decision = {}
	s.clock.hours += 24 * 12
	s.citadel.rations = 90.0
	s.citadel.gold = 9000
	s.renown = 500
	s.floors_cleared = 1
	for h: HeroData in s.heroes:
		h.arrived_day = 1
		h.personality_traits.assign(["Patient"])
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(bytes(s)))


func _bury(s: GameSession, h: HeroData, cause: String = "Killed by a goblin, Floor 1", floor_num: int = 1) -> void:
	s.memorial.record_death(h, "Ashfall", s.clock.day(), cause, floor_num)
	s._remove(h)


func _told(s: GameSession) -> Array:
	return Reputation.tales(s).map(func(t: Dictionary) -> String: return t["id"])


func _heard(s: GameSession, words: String) -> bool:
	return s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains(words))


func _next_day(s: GameSession, days: int = 1) -> void:
	s.clock.hours += 24 * days


# ------------------------------------------------------------------ the Master

func _nothing_yet() -> void:
	var s: GameSession = account(1902, 5)
	check(Reputation.tales(s).is_empty() and Reputation.called(s) == Reputation.words("nobody"), "nobody has heard of somebody who has done nothing")
	check(s.heroes.all(func(h: HeroData) -> bool: return Reputation.said(h) == ""), "and the first five come in knowing nothing")


func _from_deeds() -> void:
	var s: GameSession = _base()
	s.dismiss(s.heroes[-1].hero_id)
	same(_told(s), ["gate"], "putting somebody out of the gate is told")
	s = _base()
	s.commit_synthesis(s.heroes[0].hero_id, s.heroes[1].hero_id)
	same(_told(s), ["pad"], "so is the Pad")
	check(Reputation.called(s).contains("the Miller"), "and it gives you a name")
	Revolt.example(s, s.heroes[1])
	same(_told(s)[0], "example", "an example is told louder")
	check(not _told(s).has("dead"), "and neither is mistaken for a death in the Tower")
	s = _base()
	_bury(s, s.heroes[-1])
	check(_told(s).is_empty(), "one death is no reputation")
	_bury(s, s.heroes[-1])
	_bury(s, s.heroes[-1])
	same(_told(s), ["dead"], "three are")
	s = _base()
	for i: int in 2:
		s.send_away(s.heroes[-1], KnownMasters.three(s.root)[0]["name"], "Tactician")
	same(_told(s), ["sent"], "two on a cart are")
	s = _base()
	s.heroes[0].feats["stopped"] = s.clock.day()
	same(_told(s), ["rest"], "somebody who was let stop is")


func _every_deed() -> void:
	var s: GameSession = _base()
	# A rebellion that is granted, and one that is refused
	for want: String in ["yes", "no"]:
		s = _base()
		s.citadel.revolt = {"phase": "talk", "leader": s.heroes[0].hero_id, "name": s.heroes[0].given_name(), "day": s.clock.day(), "with": ids(s, 3)}
		Revolt.answered(s, {"revolt": want}, "revolt_dead", s.heroes[0])
		same(_told(s), ["granted" if want == "yes" else "refused"], "a rebellion answered with %s is told" % want)
		if want == "yes":
			var other: GameSession = _again(s)
			Revolt.broke(other, "revolt_dead")
			check(_told(other).has("broke") and not _told(other).has("kept"), "so is a broken promise")
			_next_day(s, 3)
			Revolt._word_kept(s)
			check(_told(s).has("kept") and not _told(s).has("broke"), "and a kept one")
	s = _base()
	s.left = {"state": "down", "id": "", "name": "Orla", "rival": "Somebody", "doctrine": "Tactician", "floor": 1, "until": 99, "friend": "",
		"hero": MoebiusSummoner.captive(DeterministicStream.new(5), s.atlas, 77, s.taken_names).to_dict()}
	LeftBehind.answered(s, {"left": "take"})
	same(_told(s), ["taken"], "taking somebody in is told")
	s = _base()
	s._ask({"id": "mutiny", "subject": s.heroes[0].hero_id, "friend": s.heroes[1].hero_id, "values": {"subject": "A", "friend": "B", "count": 3, "price": 300}})
	s.resolve_decision("listen")
	same(_told(s), ["granted"], "sitting down in the yard is told")
	s = raid(1903)
	s.raid.outcome = "clear"
	s.finish_expedition()
	same((s.deeds.get("home", []) as Array).size(), 1, "an expedition from which everybody came home is counted")


func _forgotten() -> void:
	var s: GameSession = _base()
	Reputation.note(s, "broke")
	var fresh: float = Reputation.size(s, "broke")
	_next_day(s, 5)
	check(Reputation.size(s, "broke") < fresh and Reputation.size(s, "broke") > 0.0, "what has stopped is told less")
	_next_day(s, 40)
	check(Reputation.tales(s).is_empty(), "and in the end not at all")
	for i: int in 60:
		Reputation.note(s, "home")
	same((s.deeds["home"] as Array).size(), Reputation.KEEP, "a long account does not write down more and more")


## The same person, arriving at a house with and without a story.
func _twins(deeds: Array) -> Array[HeroData]:
	var out: Array[HeroData] = []
	for with: bool in [false, true]:
		var s: GameSession = _base(1904)
		if with:
			for d: String in deeds:
				Reputation.note(s, d)
		out.append(s.summon("normal")["hero"])
	return out


func _arrival() -> void:
	var bad: Array[HeroData] = _twins(["broke", "broke", "broke", "refused", "refused"])
	check(bad[1].loyalty < bad[0].loyalty - 5.0 and bad[1].stress > bad[0].stress + 3.0, "a bad name makes them trust you less and fear you more",
		"%.1f to %.1f, %.1f to %.1f" % [bad[0].loyalty, bad[1].loyalty, bad[0].stress, bad[1].stress])
	check(bad[1].hero_name == bad[0].hero_name and bad[1].weapon == bad[0].weapon and bad[1].strength == bad[0].strength, "and is otherwise the same person")
	var good: Array[HeroData] = _twins(["kept", "kept", "kept", "kept", "granted", "granted"])
	check(good[1].loyalty > good[0].loyalty + 5.0 and good[1].stress < good[0].stress, "a good one the other way round")
	check(Reputation.said(bad[1]) != "" and Reputation.said(bad[1]) != Reputation.said(good[1]) and Reputation.said(bad[0]) == "", "they say what they have heard")
	check(Reputation.manner(bad[1]).contains("wary") or Reputation.manner(bad[1]).contains("afraid"), "and it is told in words", Reputation.manner(bad[1]))
	check(Reputation.manner(good[1]).contains("glad"), "both ways", Reputation.manner(good[1]))
	check(Reputation.manner(bad[1]).contains("the Shut Door") and Reputation.manner(bad[1]).contains("Tomorrow"), "with the reason")
	# Losing people is told loudest of all, and yet it does not make the next ones much worse: losing must not feed itself
	var plain: GameSession = _base(1904)
	var grave: GameSession = _base(1904)
	for i: int in 20:
		grave.memorial.record_death(grave.heroes[0], "Ashfall", grave.clock.day(), "Killed by a goblin, Floor 1", 1)
	var before: HeroData = plain.summon("normal")["hero"]
	var after: HeroData = grave.summon("normal")["hero"]
	check(after.loyalty >= before.loyalty - 4.0 and after.stress <= before.stress + 6.0 and Reputation.said(after) != "", "but they weigh little, so that losing does not feed itself",
		"%.1f to %.1f, %.1f to %.1f" % [before.loyalty, after.loyalty, before.stress, after.stress])
	for i: int in 20:                          # only now something good beside it: it would have hidden the weight above
		Reputation.note(grave, "home")
	same(_told(grave)[0], "dead", "twenty graves are told before anything good")
	var s: GameSession = _base(1904)
	Reputation.note(s, "broke")
	var h: HeroData = s.summon("normal")["hero"]
	check(_heard(s, Reputation.said(h)), "it is said aloud when they come in")
	check(s.memory_lines(h.hero_id).any(func(l: String) -> bool: return l.contains("Tomorrow")), "and it stays on their page")
	# However much there is to tell, nobody arrives broken or as a friend for life
	var worst: GameSession = _base(1905)
	for d: String in ["broke", "refused", "gate"]:
		for i: int in 9:
			Reputation.note(worst, d)
	var w: HeroData = worst.summon("normal")["hero"]
	check(w.loyalty >= 14.0 and w.stress < 60.0, "the worst name does not decide everything", "%.1f %.1f" % [w.loyalty, w.stress])
	same(Reputation.heard(worst, w).size(), 2, "everybody has heard two things")


func _carried_home() -> void:
	var s: GameSession = _base()
	Reputation.note(s, "broke")
	var h: HeroData = MoebiusSummoner.captive(DeterministicStream.new(9), s.atlas, 55, s.taken_names)
	s._welcome(h, false)
	same(Reputation.said(h), "", "somebody your people carried home has seen for themselves")


func _a_name() -> void:
	var s: GameSession = _base()
	Reputation.dawn(s)
	check(s.called.is_empty(), "no name without a deed")
	Reputation.note(s, "refused")
	Reputation.dawn(s)
	check(_heard(s, "the Shut Door"), "the Master hears of the name")
	var many: int = s.notes.size()
	Reputation.dawn(s)
	same(s.notes.size(), many, "once")
	for i: int in 3:
		Reputation.note(s, "broke")
	for i: int in 3:
		Reputation.note(s, "gate")
	_next_day(s, 1)
	Reputation.dawn(s)
	same(s.notes.size(), many, "a name does not change overnight")
	_next_day(s, 6)
	Reputation.dawn(s)
	check(s.notes[-1]["text"].contains("the Shut Door") and s.called["id"] != "refused", "and then it does", str(s.notes[-1]["text"]))
	var holes: bool = true
	for id: String in Reputation.table()["tales"]:
		var row: Dictionary = Reputation.table()["tales"][id]
		for n: int in [1, 7, 21]:
			holes = holes and not Reputation.line({"id": id, "size": 0.5, "count": n}).contains("{")
			holes = holes and not Reputation.line({"id": id, "size": 0.5, "count": n}).contains(" 1 times") and not Reputation.line({"id": id, "size": 0.5, "count": n}).contains("2once")
		holes = holes and (row["said"] as Array).size() >= 3 and float(row["trust"]) * float(row["fear"]) < 0.0
	check(holes, "every tale can be told, and what makes them trust you makes them less afraid")


# ------------------------------------------------------------------ the fairy

func _quirk(quirk: String) -> GameSession:
	for seed_value: int in range(1910, 1990):
		var s: GameSession = GameSession.create(seed_value, "Standard")
		if s.home["fairy_quirk"] == quirk:
			return _base(seed_value)
	return null


func _wish(s: GameSession, id: String) -> void:
	s.decision = {}
	s._ask(FairyWish._morning(s, id, DeterministicStream.new(4)))


func _asks() -> void:
	var early: GameSession = account(1906, 5)
	early.floors_cleared = 1
	early.clock.hours = 24 * 2
	var asked: int = 0
	var own: bool = true
	var last: int = -99
	var near_by: bool = false
	var kinds: Dictionary = {}
	var s: GameSession = _base(1907)
	for i: int in 80:
		var e: Dictionary = FairyWish.asks(s)
		if not e.is_empty():
			asked += 1
			kinds[e["id"]] = true
			own = own and FairyWish.row(e["id"])["quirk"] == s.home["fairy_quirk"]
			near_by = near_by or s.clock.day() - last < 9
			last = s.clock.day()
			s._ask(e)
			s.resolve_decision("no")
			s.heroes[0].loyalty = 60.0
		_next_day(s)
	check(FairyWish.asks(early).is_empty(), "she asks for nothing in the first days")
	check(asked >= 5 and asked <= 9 and not near_by, "then now and then, never twice within nine days", str(asked))
	check(own and kinds.size() >= 1, "and always for something of her own", str(kinds.keys()))
	same(bytes(s), bytes(_again(s)), "asking changes nothing that a save would lose")


## Everything that can be counted, for telling whether she has done something.
func _count(s: GameSession) -> Array:
	var out: Array = [s.citadel.gold, s.citadel.rations, s.renown, s.citadel.scrap, s.citadel.stones, s.citadel.gems, s.heroes.size()]
	for h: HeroData in s.heroes:
		out.append_array([h.loyalty, h.stress, h.fatigue, h.composure, h.sanity])
	return out


## The one rule about her: nothing without having said it.
func _said_first() -> void:
	var secret: Array[String] = []
	var did: int = 0
	for id: String in FairyWish.table()["wants"]:
		if not FairyWish.row(id).has("own"):
			continue
		var s: GameSession = _base(1908)
		_bury(s, s.heroes[-1])
		_wish(s, id)
		var before: Array = _count(s)
		var notes: int = s.notes.size()
		s.resolve_decision("own")
		if _count(s) != before:
			secret.append(id + " did something at once")
		if s.notes.size() != notes + 1 or str(s.notes[-1]["text"]).contains("{"):
			secret.append(id + " did not say what she would do")
		FairyWish.dawn(s)
		if _count(s) != before:
			secret.append(id + " did it before the next day")
		_next_day(s)
		notes = s.notes.size()
		FairyWish.dawn(s)
		if s.notes.size() != notes + 1 or str(s.notes[-1]["text"]).contains("{"):
			secret.append(id + " did not say that she had done it")
		did += int(_count(s) != before)
		before = _count(s)
		_next_day(s)
		FairyWish.dawn(s)
		if _count(s) != before or s.notes.size() != notes + 1:
			secret.append(id + " did it twice")
	check(secret.is_empty(), "whatever she does on her own she has said the day before, and says again afterwards", str(secret))
	same(did, 9, "and she does do it")
	# She takes no more than there is
	var poor: GameSession = _base(1908)
	_bury(poor, poor.heroes[-1])
	_wish(poor, "fairy_wages")
	poor.resolve_decision("own")
	poor.citadel.gold = 4
	_next_day(poor)
	FairyWish.dawn(poor)
	same(poor.citadel.gold, 0, "and never takes more than there is")
	check(_heard(poor, "4 Gold"), "and says how much it was")
	var gone: GameSession = _base(1908)
	_wish(gone, "fairy_dictate")
	gone.resolve_decision("own")
	gone._remove(gone.hero(gone.wish["own"]["subject"]))
	_next_day(gone)
	FairyWish.dawn(gone)
	check(not gone.wish.has("own"), "if the one she meant is gone, she lets it be")


func _her_word() -> void:
	for id: String in ["fairy_still", "fairy_section"]:
		var s: GameSession = _base(1909)
		_wish(s, id)
		s.resolve_decision("yes")
		check(FairyWish.line(s) != "" and FairyWish.asks(s).is_empty(), "%s: your word to her is written down" % id, FairyWish.line(s))
		var kept: GameSession = _again(s)
		_next_day(kept, 8)
		FairyWish.dawn(kept)
		check(FairyWish.regard(kept) == 1 and _told(kept) == ["kept"] and FairyWish.line(kept) == "", "kept, she and the road remember it")
		var notes: int = s.notes.size()
		if id == "fairy_still":
			calm(s)
			check(s.start_expedition(1, ids(s), s.heroes[0].hero_id)["ok"], "the door still opens")
		else:
			check(s.commit_synthesis(s.heroes[0].hero_id, s.heroes[1].hero_id)["ok"], "the Pad still works")
		check(FairyWish.regard(s) == -2 and _told(s).has("broke") and not s.wish.has("word"), "broken, they remember that")
		check(s.notes.slice(notes).any(func(n: Dictionary) -> bool: return n["text"] == FairyWish.words("broken").format({"days": 3})), "and she says to your face what she does about it")


func _her_no() -> void:
	var s: GameSession = _base(1909)
	s.heroes[0].stress = 90.0
	var who: Array[String] = ids(s, 3)
	check(s.squad_advice(1, who).any(func(l: String) -> bool: return l.contains("shaking")), "she worries about a squad aloud")
	_wish(s, "fairy_down")
	s.resolve_decision("no")
	check(FairyWish.regard(s) == -1 and str(s.notes[-1]["text"]).contains("3 days"), "after a no she says that she will keep her worries to herself, and for how long")
	same(s.squad_advice(1, who), [FairyWish.silence(s)] as Array[String], "and in their place she says that she is not saying them")
	var hard: GameSession = _base(1909)
	hard.difficulty = "Unmeasurable"
	hard.wish["quiet"] = 99
	check(hard.squad_advice(1, who).is_empty(), "where she never says any, there is nothing to withhold")
	_next_day(s, 3)
	FairyWish.dawn(s)
	check(_heard(s, FairyWish.words("speaks")) and s.squad_advice(1, who).size() > 1, "after three days she says that it is over, and it is")


func _her_book() -> void:
	for choice: Array in [["yes", "shelf"], ["own", "flour"], ["no", "given"]]:
		var s: GameSession = _base(1909)
		s.company = {"finds": {"first": {"day": 1, "values": {"n": 7, "m": 6}}}}
		var e: Dictionary = {}
		while e.is_empty():
			_next_day(s)
			e = FairyWish.asks(s)
		same(e["id"], "fairy_stay", "once she has owned up, she asks for something that matters") if choice[0] == "yes" else null
		s._ask(e)
		s.resolve_decision(choice[0])
		check(s.wish["book"] == choice[1] and not s.wish.has("quiet"), "her book: %s" % choice[1])
		check(FairyWish.about(s).has(FairyWish.table()["text"]["book"][choice[1]]), "and it can be read where it is")
		if choice[0] != "yes":
			check(str(s.notes[-1]["text"]).to_lower().contains("telling you"), "she says what she does with it")
		s.wish.erase("own")
		for i: int in 60:
			_next_day(s)
			var again: Dictionary = FairyWish.asks(s)
			if again.get("id", "") == "fairy_stay":
				check(false, "she asks for it twice")


func _every_wish() -> void:
	var bad: Array[String] = []
	var quirks: Dictionary = {}
	for id: String in FairyWish.table()["wants"]:
		quirks[FairyWish.row(id).get("quirk", "")] = int(quirks.get(FairyWish.row(id).get("quirk", ""), 0)) + 1
		var row: Dictionary = Chains.row(id)
		if row.is_empty() or row["when"] != "fairy" or row["choices"].any(func(c: Dictionary) -> bool: return c["id"] == "own") != FairyWish.row(id).has("own"):
			bad.append(id)
			continue
		for c: Dictionary in row["choices"]:
			var s: GameSession = _base(1908)
			_bury(s, s.heroes[-1])
			_wish(s, id)
			if str(s.decision["title"] + s.decision["text"] + str(s.decision_choices())).contains("{fairy") or str(s.decision["text"]).contains("{"):
				bad.append(id + " has a hole")
			if not s.resolve_decision(c["id"])["ok"] or not s.decision.is_empty():
				bad.append(id + " " + c["id"])
	check(bad.is_empty(), "every wish can be asked and answered in every way", str(bad))
	for q: String in Tables.table("home")["quirks"]:
		same(quirks.get(q, 0), 2, "a fairy who %s has two of her own" % q)
		check(FairyWish.table()["interest"].has(q), "and one sentence for what she is after")


# ------------------------------------------------------------------ the company

## One base in which everything has happened that the company has an answer for.
func _full(seed_value: int = 1911) -> GameSession:
	var s: GameSession = _base(seed_value, 8)
	s.floors_cleared = 3
	_bury(s, s.heroes[-1])
	s.send_away(s.heroes[-1], KnownMasters.three(s.root)[0]["name"], "Tactician")
	s.dismiss(s.heroes[-1].hero_id)
	s.collapsed[s.atlas[0].dimension_id] = true
	_next_day(s, 10)
	return s


func _lies_first() -> void:
	var s: GameSession = _base(1911)
	check(Company.dawn(s).is_empty() and s.notes[-1]["text"] == Company.row("first")["read"], "she says what she was asked to say")
	var notes: int = s.notes.size()
	Company.dawn(s)
	same(s.notes.size(), notes, "one thing at a time")
	var f: GameSession = _full()
	for i: int in 200:
		_next_day(f)
		var before: Dictionary = f.company.duplicate(true)
		if not Company.dawn(f).is_empty():
			Company.confessed(f, Company.proof(f, "first"), false)
		for id: String in Company.finds(f):
			if not (before.get("finds", {}) as Dictionary).has(id) and not (before.get("read", []) as Array).has(id):
				check(false, "%s turned up before anybody had said it" % id)
	same(Company.finds(f).size(), 7, "in the end all of it turns out, each after it was said")
	notes = f.notes.size()
	_next_day(f, 5)
	Company.dawn(f)
	same(f.notes.size(), notes, "and then there is no more of it")
	check(f.notes.all(func(n: Dictionary) -> bool: return not str(n["text"]).contains("{")), "without a hole in a sentence")


func _every_find() -> void:
	var clean: GameSession = account(1912, 5)
	for id: String in Company.table()["order"]:
		check(Company.proof(clean, id).is_empty(), "%s: nothing turns up where nothing has happened" % id)
	var s: GameSession = _full()
	var dead: String = str(s.memorial.fallen[-1]["name"]).get_slice(" ", 0)
	for id: String in ["harm", "rest", "books", "gate", "desks"]:
		var v: Dictionary = Company.proof(s, id)
		check(not v.is_empty(), "%s: it does where it has" % id)
		Company._find(s, id, v)
		check(Company.margin(s.company, id) != "" and not Company.margin(s.company, id).contains("{"), "and is written beside it: %s" % Company.margin(s.company, id))
	check(Company.margin(s.company, "harm").contains(dead), "with the name of who it was")
	check(not Company.proof(s, "hand").is_empty(), "after four or more, whose hand it is")
	same(Company.margin({}, "harm"), "", "no margin without a find")
	var where: Dictionary = {}
	for t: Dictionary in Company.table()["terms"]:
		if t.has("claim"):
			where[t["claim"]] = "terms"
	for id: String in Company.news():
		where[id] = "news"
	where["first"] = "fairy"
	check((Company.table()["claims"] as Dictionary).keys().all(func(id: String) -> bool: return where.get(id, "") == Company.row(id)["where"]), "every claim can be read where it says it stands")


func _owns_up() -> void:
	var s: GameSession = _base(1913)
	s.floors_cleared = 2
	s.company = {"read": ["first"]}
	s.clock.hours = 24 * 9
	check(Company.dawn(s).is_empty(), "she does not own up to somebody she does not know yet")
	FairyWish.warm(s, 1)
	s.company = {"read": ["first"]}
	var e: Dictionary = Company.dawn(s)
	same(e.get("id", ""), "fairy_first", "but earlier to somebody she likes")
	s._ask(e)
	var n: int = int(e["values"]["n"])
	check(n >= 6 and n <= 14 and str(s.decision["text"]).contains("number %d" % n), "you are not the first")
	s.resolve_decision("ask")
	check(Company.found(s, "first") and _heard(s, "%d ribbons" % (n - 1)), "asked about the others, she tells you")
	_next_day(s, 4)
	Company.dawn(s)
	check(str(s.notes[-1]["text"]).contains("do not believe it"), "and she never again reads a lie as if it were none", str(s.notes[-1]["text"]))
	var late: GameSession = _base(1913)
	late.floors_cleared = 2
	late.company = {"read": ["first"]}
	late.clock.hours = 24 * 20
	same(Company.dawn(late).get("id", ""), "fairy_first", "in the end she does in any case")


func _cracks() -> void:
	var known: Dictionary = {"finds": {"a": {}, "b": {}, "c": {}, "d": {}, "e": {}, "f": {}, "g": {}}}
	var bad: Array[String] = []
	var words: RegEx = RegEx.create_from_string("(?i)error|fail|crash|corrupt|damag|delet|erase|save|password|account|buy|price|gem|purchase|pay|virus|update|connection|server")
	for place: String in Company.table()["cracks"]:
		var days: int = 0
		var always: bool = true
		for day: int in range(1, 401):
			if Company.crack(77, day, {}, place) != "":
				bad.append(place + " cracks in an account that has found nothing")
			var c: String = Company.crack(77, day, known, place)
			days += int(c != "")
			always = always and c == Company.crack(77, day, known, place)
			if words.search(c) != null or c.format({"count": 3}).contains("{"):
				bad.append(c)
		check(days > 40 and days < 130 and always, "%s: on some days, and all of that day" % place, "%d of 400" % days)
		for w: Array in Company.table()["cracks"][place]:
			if words.search(w[1]) != null or str(w[1]).length() > (45 if place == "title" else 100):
				bad.append(w[1])
	check(bad.is_empty(), "a crack is short, and never sounds like a real fault, a save or money", str(bad.slice(0, 4)))
	check(Company.words("note").contains("Part of the story"), "the terms say that they are a story")


# ------------------------------------------------------------------ the save and the screens

func _saved() -> void:
	var s: GameSession = _full()
	for i: int in 12:
		_next_day(s)
		if not Company.dawn(s).is_empty():
			Company.confessed(s, Company.proof(s, "first"), false)
	Reputation.note(s, "broke")
	Reputation.dawn(s)
	_wish(s, "fairy_down")
	s.resolve_decision("own")
	var t: GameSession = _again(s)
	check(t.deeds.keys() == s.deeds.keys() and Reputation.called(t) == Reputation.called(s), "a save keeps what is told of you")
	check(t.wish["own"]["id"] == "fairy_down" and FairyWish.about(t) == FairyWish.about(s), "what she said she would do")
	check(Company.finds(t).keys() == Company.finds(s).keys() and not Company.finds(t).is_empty(), "and what turned out")
	for x: GameSession in [s, t]:
		_next_day(x)
		FairyWish.dawn(x)
	same(t.notes[-1]["text"], s.notes[-1]["text"], "and goes on in the same way")


func _old_save() -> void:
	var s: GameSession = _full()
	var d: Dictionary = s.to_dict()
	for k: String in ["deeds", "called", "wish", "company"]:
		d.erase(k)
	var t: GameSession = GameSession.from_dict(d)
	check(t.deeds.is_empty() and t.wish.is_empty() and t.company.is_empty(), "an older save opens")
	for i: int in 2:
		_bury(t, t.heroes[-1])
	check(_told(t).has("dead"), "and its dead count from before")
	t.citadel.gold = 9000
	check(t.wait_until_dawn()["ok"] and t.summon("normal")["ok"] or not t.decision.is_empty(), "and it goes on")


func _wait(n: int = 3) -> void:
	for i: int in n:
		await suite.process_frame


func _texts(n: Node) -> String:
	var out: String = ""
	for l: Node in n.find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out


func _pages() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: Array = [g.session, g.slot, g.autosave]
	g.autosave = false
	g.slot = "user://x_reputation_none.sav"
	var s: GameSession = _full()
	Reputation.note(s, "broke")
	Company._find(s, "harm", Company.proof(s, "harm"))
	s.wish = {"was": "fairy_down", "last": 1, "quiet": 99, "regard": -1}
	g.session = s
	var a: ArchiveOverlay = ArchiveOverlay.new()
	a.tab = "base"
	suite.root.add_child(a)
	await _wait()
	var words: String = _texts(a)
	check(words.contains(Reputation.called(s)) and words.contains(Reputation.line(Reputation.tales(s)[0])), "the Archive says what they say about you")
	check(FairyWish.about(s).all(func(l: String) -> bool: return words.contains(l)), "and what she wants")
	a.tab = "codex"
	a._show()
	await _wait()
	check(_texts(a).contains(Company.margin(s.company, "harm")), "and what turned out about the company")
	a.queue_free()
	var t: TermsPage = TermsPage.new()
	suite.root.add_child(t)
	await _wait()
	check(_texts(t).contains(Company.margin(s.company, "harm")) and _texts(t).contains(Company.words("note")), "it stands in the margin of the terms, and the page says what it is")
	check(t.find_children("*", "Button", true, false).size() == 1, "there is nothing to agree to: only a way out")
	t.queue_free()
	g.session = null
	t = TermsPage.new()
	suite.root.add_child(t)
	await _wait()
	check(not _texts(t).contains(Company.margin(s.company, "harm")), "without an account the terms are clean")
	t.queue_free()
	await _wait()
	g.session = kept[0]
	g.slot = kept[1]
	g.autosave = kept[2]
