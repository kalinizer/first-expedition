extends TestCase
## What they make of the Master. Everything said is so, nothing runs out while nobody was there, and a hero with the command gives a fight
## that comes out the same every time it is fought again.


func run() -> void:
	_orders()
	_evening()
	_picture()
	_wall()
	_sorry()
	_rules()
	_month()
	_silence()
	_away()
	_truth()
	_lead()
	_gate()
	finished = true


func _home(root: int, people: int = 6) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gems = 99999
	s.citadel.gold = 99999
	s.citadel.levels["barracks"] = 4
	while s.heroes.size() < people:
		if not s.summon("normal")["ok"]:
			break
	for h: HeroData in s.heroes:
		h.activity = "Talk"
		h.stress = 20.0
		h.fatigue = 10.0
		h.hunger = 10.0
		h.loyalty = 50.0
	s.citadel.rations = 60.0
	return s


func _at(s: GameSession, day: int, hour: int) -> void:
	s.clock.hours = (day - 1) * 24 + hour


func _bury(s: GameSession, h: HeroData) -> void:
	s.memorial.record_death(h, "w", s.clock.day(), "x", 3)
	s.heroes.erase(h)


func _log(s: GameSession, part: String) -> bool:
	return s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains(part))


func _orders() -> void:
	var s: GameSession = _home(701)
	_at(s, 4, 9)
	check(not Regard.reasons(s).any(func(r: Dictionary) -> bool: return r["id"] == "tired"), "nobody is tired, so it is not offered")
	check(not s.order_everyone("rest", "tired")["ok"], "and a reason that is not so is not taken")
	check(not s.order_everyone("train", "buried")["ok"], "nor one that belongs to another order")
	for h: HeroData in s.heroes:
		h.fatigue = 60.0
	check(s.order_everyone("rest", "tired")["ok"], "now it is so")
	check(Regard.patience(s) < 1.0, "and they are readier to do the day's work")
	for day: int in range(10, 16):
		_at(s, day, 9)
		for i: int in 3:
			s.order_everyone("rest")
	check(Regard.you(s)["silent"] and _log(s, "Nobody asks why any more"), "six days without a word, and nobody asks any more")
	check(Regard.patience(s) > 1.0, "that does not make them readier")
	same(int(Regard.you(s)["bare"]), 6, "a day counts once, however often the button is pressed")
	_at(s, 16, 9)
	check(s.order_everyone("rest", "tired")["ok"] and not Regard.you(s).has("silent"), "one reason, and somebody asks again")


func _evening() -> void:
	var s: GameSession = _home(702)
	_at(s, 5, 21)
	s.heroes[0].loyalty = 12.0
	s.heroes[1].loyalty = 90.0
	Regard.hour(s)
	var said: Array = Regard.spoken(s)
	same([said[0]["who"], said[1]["who"]], [s.heroes[0].hero_id, s.heroes[1].hero_id], "one curses, one prays")
	check(said.size() == 3 and str(said[2]["text"]).contains("ood night"), "and one just says good night")
	check(not said.any(func(l: Dictionary) -> bool: return str(l["text"]).contains("{")), "no word left open", str(said))
	_at(s, 6, 3)
	check(Regard.spoken(s).is_empty(), "not at three in the morning")


func _picture() -> void:
	var s: GameSession = _home(703)
	_at(s, 5, 20)
	Regard.hour(s)
	same(Regard.you(s)["picture"]["shape"], "hand", "at first there is only a hand")
	_at(s, 20, 20)
	for h: HeroData in s.heroes:
		h.loyalty = 70.0
	Regard.hour(s)
	same(Regard.you(s)["picture"]["shape"], "lantern", "nobody lost and nobody bitter: a light")
	_bury(s, s.heroes[-1])
	for h: HeroData in s.heroes:
		h.loyalty = 20.0
	_at(s, 26, 20)
	Regard.hour(s)
	same([Regard.you(s)["picture"]["shape"], int(Regard.you(s)["picture"]["dead"])], ["teeth", 1], "and then teeth, with one stroke crossed")
	for shape: String in Regard.table()["drawn"]:
		var p: Dictionary = (Regard.you(s)["picture"] as Dictionary).duplicate()
		p["shape"] = shape
		var d: DrawnYou = DrawnYou.make(p)
		d.size = Vector2(300, 236)
		suite.root.add_child(d)
		check(d.accessibility_name != "", "a %s can be drawn" % shape)
		d.free()


func _wall() -> void:
	var s: GameSession = _home(704)
	_at(s, 8, 12)
	check(not s.write_on_wall("  ")["ok"], "nothing is not a sentence")
	check(s.write_on_wall("I will {not} forget her.\n")["ok"], "a sentence")
	same(Household.wall(s)[-1]["name"], "You", "it hangs on the wall, signed")
	check(not s.write_on_wall("And another")["ok"], "one a week")
	same(Regard.you(s)["wrote"]["kind"], "promise", "they can tell a promise")
	var heard: Dictionary = {}
	for day: int in [8, 9, 10]:
		_at(s, day, 20)
		Regard.hour(s)
		for l: Dictionary in Regard.spoken(s):
			heard[l["text"]] = true
	same(heard.size(), 3, "three evenings, three things said about it")
	check(str(heard.keys()).contains("{not}"), "with the words as they were written", str(heard.keys()))
	_at(s, 13, 20)
	Regard.hour(s)
	check(Regard.spoken(s).is_empty(), "then it is old")
	_at(s, 15, 12)
	check(s.write_on_wall("WHO DID THIS")["ok"], "a week later again")
	same(Regard.you(s)["wrote"]["kind"], "loud", "and that one is loud")


func _sorry() -> void:
	var good: GameSession = _home(705)
	var bad: GameSession = _home(705)
	for i: int in 3:
		Deeds.note(good, "word_kept", [])
		Deeds.note(bad, "word_broken", [])
	good.say_sorry()
	bad.say_sorry()
	check(good.heroes[0].loyalty > 60.0, "from somebody who keeps their word it is worth a lot", str(good.heroes[0].loyalty))
	same(bad.heroes[0].loyalty, 50.0, "from somebody who does not, nothing")
	check(not good.say_sorry()["ok"], "and it can be said once")


func _rules() -> void:
	var s: GameSession = _home(706)
	_at(s, 9, 9)
	s.citadel.decrees["easy_hand"] = 2
	for h: HeroData in s.heroes:
		h.fatigue = 70.0
	s.order_everyone("train")
	s.order_everyone("train")
	same((Regard.you(s)["broke"] as Array).size(), 1, "sending worn out people to the yard is against the rule, once a day")
	same(s.heroes[0].loyalty, 49.0, "and it costs a little")
	Regard.withdrew(s, "fines", 8)
	check(str(Regard.you(s)["broke"][-1]["text"]).contains("1 day later"), "so is a rule that is gone after a day", str(Regard.you(s)["broke"][-1]))
	Regard.withdrew(s, "fines", 2)
	same((Regard.you(s)["broke"] as Array).size(), 2, "one that stood for a week may go")


func _month() -> void:
	var s: GameSession = _home(707)
	_at(s, 28, 18)
	for h: HeroData in s.heroes:
		h.loyalty = 65.0
	Regard.hour(s)
	same((Regard.you(s).get("gifts", []) as Array).size(), 1, "a month with nobody missing")
	Regard.hour(s)
	same((Regard.you(s)["gifts"] as Array).size(), 1, "is thanked for once")
	_at(s, 50, 9)
	_bury(s, s.heroes[-1])
	_at(s, 56, 18)
	Regard.hour(s)
	same((Regard.you(s)["gifts"] as Array).size(), 1, "and not the month somebody died")


func _silence() -> void:
	var s: GameSession = _home(708)
	_at(s, 12, 9)
	s._ask(CourtyardEvents._event(s.heroes[0], null).merged({"id": "lead_ask"}))
	same(s.decision["id"], "lead_ask", "somebody asks")
	s.clock.hours += 20
	Regard.hour(s)
	check(not s.decision.is_empty(), "they wait")
	s.clock.hours += 5
	var before: float = s.heroes[0].loyalty
	Regard.hour(s)
	check(s.decision.is_empty() and s.heroes[0].loyalty < before, "after a day no answer is the answer")
	same(int(Regard.you(s)["silence"]["n"]), 1, "and they remember that there was none")
	s._ask(_truth_event(s))
	s.clock.hours += 100
	Regard.hour(s)
	check(not s.decision.is_empty(), "what everything hangs on waits for as long as it takes")


func _truth_event(s: GameSession) -> Dictionary:
	return CourtyardEvents._event(s.heroes[0], null, {"world": "w", "told": "t", "trust": 1, "keeps": "k"}.merged(Truth.first_ones(s, s.heroes[0]))).merged({"id": "truth"})


func _away() -> void:
	for root: int in [709, 710, 711]:
		var s: GameSession = _home(root)
		_at(s, 12, 9)
		s.clock.last_seen_unix = 1000000.0
		s._ask(CourtyardEvents._event(s.heroes[0], null).merged({"id": "lead_ask"}))
		s.strike = {"want": "beds", "leader": s.heroes[0].hero_id, "name": "A", "who": [s.heroes[0].hero_id], "since": s.clock.hours, "due": s.clock.hours + 10, "until": 0}
		var n: int = s.heroes.size()
		var left: int = int(s.strike["due"]) - s.clock.hours
		s.catch_up(1000000.0 + 20.0 * 86400.0)
		same(s.heroes.size(), n, "twenty days away, and nobody is gone")
		check(s.strike.is_empty() or int(s.strike["until"]) == 0 and int(s.strike["due"]) - s.clock.hours == left, "no word was broken meanwhile")
		same(str(s.decision.get("id", "")), "lead_ask", "and whoever asked still waits")
		check(_log(s, "is glad"), "somebody is glad")
	var t: GameSession = _home(712)
	t.clock.last_seen_unix = 1000000.0
	t.catch_up(1000000.0 + 9.0 * 3600.0)
	check(_log(t, "You were gone for 9 hours"), "after a night somebody has won the guess")
	check(not (t.hearth.get("owes", {}) as Dictionary).is_empty(), "and somebody owes a turn")
	var back: GameSession = GameSession.from_dict(t.to_dict())
	same(back.hearth["you"], t.hearth["you"], "all of it is kept")


func _truth() -> void:
	var s: GameSession = _home(713)
	for i: int in s.heroes.size():
		s.heroes[i].composure = 20.0 + i * 12.0
		s.heroes[i].stress = 20.0
	s._ask(_truth_event(s))
	var ids: Array = s.decision_choices().map(func(c: Dictionary) -> String: return c["id"])
	check(ids.has("first_steady") and ids.has("first_frail"), "two people it could be told first", str(ids))
	check(s.resolve_decision("first_steady")["ok"], "one of them hears it alone")
	var first: HeroData = s.heroes[-1]
	check(first.stress < s.heroes[2].stress and first.loyalty > 50.0, "and takes it better", "%s %s" % [first.stress, s.heroes[2].stress])
	check(s.heroes.slice(1).all(func(h: HeroData) -> bool: return h.feats.has("truth_heard")), "and then everybody knows")
	var few: GameSession = _home(714, 2)
	check(Truth.first_ones(few, few.heroes[0]).is_empty(), "with two people there is no first")


func _fight(led: bool) -> GameSession:
	var s: GameSession = _home(715)
	s.floors_cleared = 2
	var squad: Array[String] = []
	for h: HeroData in s.heroes.slice(0, 4):
		h.level = 12
		h.expeditions = 5
		squad.append(h.hero_id)
	var r: Dictionary = s.start_expedition(3, squad, squad[0])
	check(r["ok"], "they go", str(r.get("reason", "")))
	if led:
		check(s.give_command(true)["ok"], "the command changes hands")
	FightRecord.play(s, [], 0, 12000)
	return s


func _lead() -> void:
	var s: GameSession = _fight(true)
	var c: Dictionary = HandOver.of(s.raid)
	check(not c.is_empty(), "somebody had it")
	check(s.raid.log.all(func(e: Dictionary) -> bool: return e["what"] in ["lead", "hand"]), "what they order is not written down as yours", str(s.raid.log.map(func(e: Dictionary) -> String: return e["what"])))
	var again: CombatSimulator = null
	s.hearth["you"] = {"lead": {"id": c["id"], "name": c["name"], "until": 99}}
	check(s.finish_expedition()["ok"], "home")
	same(s.report["led"]["name"], c["name"], "and the report says who led")
	if s.hero(c["id"]) != null:
		check(not Regard.you(s).has("lead") and _log(s, "will not forget"), "a promise kept")
	again = Rewatch.open(s)
	while again.outcome == "" and again.ticks < 12000:
		again.tick()
	check(Rewatch.same(s, again), "fought again it comes out the same", "%s %s" % [s.last_fight["end"], again.ticks])
	var g: Node = suite.root.get_node("GameState")
	g.autosave = false
	g.session = _home(716)
	g.session.floors_cleared = 2
	var squad: Array[String] = []
	for h: HeroData in g.session.heroes.slice(0, 3):
		squad.append(h.hero_id)
	g.session.start_expedition(2, squad, squad[0])
	g.paused = false
	check(g.give_command(true)["ok"], "given in the client")
	check(not g.rally_flare(Vector2(5, 5))["ok"], "then the Master has no say")
	check(g.give_command(false)["ok"] and g.give_command(true)["ok"] == false, "taken back, and nobody takes it twice")
	check(g.rally_flare(Vector2(5, 5))["ok"], "and it is yours again")
	g.session = null
	g.autosave = true
	var brave: HeroData = HeroData.new()
	brave.personality_traits.assign(["Reckless"])
	var careful: HeroData = HeroData.new()
	careful.personality_traits.assign(["Cautious"])
	check(HandOver.limit(brave) < HandOver.limit(careful), "a careful one goes home sooner")


func _gate() -> void:
	same(CommandGate.open("write_on_wall", ["x".repeat(101)])["why"] != "", true, "a server takes no essay")
	same(CommandGate.open("write_on_wall", ["It is cold, {a}."])["why"], "", "but a sentence")
	same(CommandGate.open("order_everyone", ["rest", "tired"])["why"], "", "and a reason")
