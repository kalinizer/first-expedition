extends TestCase
## People who refuse together: what they want, your word, and what comes of keeping or breaking it.


func title() -> String:
	return "Strikes: one demand, your word, and three days"


func run() -> void:
	_wants()
	_kept()
	_broken()
	_tower()
	_rest()
	_gone()
	_saved()
	finished = true


## Five people of whom four have had enough, and an open question about it.
static func angry(seed_value: int, want: String = "") -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.citadel.gold = 9000
	s.citadel.rations = 60.0
	for h: HeroData in s.heroes.slice(0, 4):
		h.loyalty = 22.0
	if want == "food":
		s.citadel.rations = 5.0
	var found: Dictionary = CourtyardEvents._find("mutiny", s, DeterministicStream.derive(1, "EVENT", 1))
	found["id"] = "mutiny"
	found["title"] = "x"
	found["text"] = "x"
	s.decision = found
	return s


func _wants() -> void:
	var s: GameSession = angry(8201)
	same(s.decision["values"]["want"], "rest", "with nothing else wrong, they are tired")
	same(angry(8201, "food").decision["values"]["want"], "food", "with an empty larder it is the food")
	s.heroes[1].overtime = true
	same(Strike.grievance(s, s.heroes), "shifts", "long shifts come before that")
	for id: String in Strike.table()["wants"]:
		check(str(Strike.want(id)["demand"]) != "" and str(Strike.want(id)["about"]) != "", "%s can be said" % id)
	check(s.decision_choices().any(func(c: Dictionary) -> bool: return c["id"] == "vow"), "giving your word is one of the answers")


func _kept() -> void:
	var s: GameSession = angry(8202, "food")
	check(s.resolve_decision("vow")["ok"], "you can give your word")
	check(Strike.on(s) and not Strike.out(s, s.heroes[0].hero_id), "they work while they trust it")
	check(not Strike.line(s).is_empty(), "and it is written down for you")
	var before: float = s.heroes[0].loyalty
	s.citadel.rations = 200.0
	s.advance_hour()
	check(not Strike.on(s), "it ends the hour you have kept it")
	check(s.heroes[0].loyalty > before + 5.0, "they think better of you", "%s to %s" % [before, s.heroes[0].loyalty])
	check(s.heroes.any(func(h: HeroData) -> bool: return h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "kept_word")), "and the one who spoke remembers")


func _broken() -> void:
	var s: GameSession = angry(8203, "food")
	s.resolve_decision("vow")
	s.citadel.rations = 5.0
	for i: int in 72:
		s.citadel.rations = 5.0
		s.decision = {}
		s.advance_hour()
	check(Strike.on(s) and Strike.out(s, s.strike["leader"]), "after three days without it they stop")
	var ones: Array = s.strike["who"]
	check(ones.size() >= 3, "all of them, not one", str(ones.size()))
	var worked: int = 0
	for i: int in 12:
		s.citadel.rations = 5.0
		s.decision = {}
		s.advance_hour()
		for id: String in ones:
			worked += int(LobbyLife.WORK.has(s.hero(id).activity))
	same(worked, 0, "nobody of them does a stroke of work")
	var why: Dictionary = s.squad_objections([ones[0]] as Array[String], "")
	check(not why.is_empty(), "or goes into the Tower")
	s.citadel.rations = 200.0
	s.advance_hour()
	check(not Strike.on(s) and s.squad_objections([ones[0]] as Array[String], "").get(ones[0], "") != "[On strike]", "giving them what they wanted ends it even then")
	var t: GameSession = angry(8203, "food")
	t.resolve_decision("vow")
	for i: int in 72 + 37:
		t.citadel.rations = 5.0
		t.decision = {}
		t.advance_hour()
	check(not Strike.on(t), "and it ends by itself, so nobody is ever stuck")


func _tower() -> void:
	var s: GameSession = angry(8204)
	s.decision["values"]["want"] = "tower"
	s.resolve_decision("vow")
	for h: HeroData in s.heroes:
		h.loyalty = 60.0
	check(not s.squad_advice(1, ids(s)).is_empty() and s.squad_advice(1, ids(s))[0].contains("word"), "you are told before you break it")
	check(s.start_expedition(1, ids(s), s.heroes[0].hero_id)["ok"], "you may go all the same")
	check(Strike.on(s) and int(s.strike["until"]) > 0, "and that is a promise broken")
	var t: GameSession = angry(8204)
	t.decision["values"]["want"] = "tower"
	t.resolve_decision("vow")
	for i: int in 48:
		t.decision = {}
		t.advance_hour()
	check(not Strike.on(t), "two quiet days keep it")


func _rest() -> void:
	var s: GameSession = angry(8205)
	s.resolve_decision("vow")
	while s.clock.hour_of_day() != 9:
		s.decision = {}
		s.advance_hour()
	s.order_everyone("rest")
	s.order_everyone("work")
	s.advance_hour()
	check(Strike.on(s), "a day of rest that lasts a minute is none")
	s.order_everyone("rest")
	while s.clock.hour_of_day() != 20:
		s.advance_hour()
	check(not Strike.on(s), "a real one is")


func _gone() -> void:
	var s: GameSession = angry(8206, "food")
	s.resolve_decision("vow")
	for id: String in (s.strike["who"] as Array).duplicate():
		s._remove(s.hero(id))
	s.citadel.rations = 1.0
	s.advance_hour()
	check(not Strike.on(s), "a promise to nobody is over")


func _saved() -> void:
	var s: GameSession = angry(8207, "food")
	s.resolve_decision("vow")
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(back.strike, s.strike, "a save keeps your word")
	var old: Dictionary = s.to_dict()
	for k: String in ["strike", "officers", "proposals", "resting"]:
		old.erase(k)
	check(not Strike.on(GameSession.from_dict(old)), "an older save has given none")
