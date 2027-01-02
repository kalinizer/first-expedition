extends "res://tests/cases/TestCase.gd"
## What the light is and what follows from it, once it is known; a house that calls nobody; and what can be heard at home.


func run() -> void:
	_what_it_is()
	_nobody_called()
	_three_notes()
	_heard()
	_in_the_body()
	finished = true


func _what_it_is() -> void:
	var s: GameSession = account(9301, 4)
	for what: String in ["call", "pad", "gate"]:
		same(WhyUs.of_the_light(s, what), "", "nobody says what the light is before it is known: %s" % what)
	same(WhyUs.fit(s), "", "nor how it all belongs together")
	for f: int in range(1, 11):
		s.traces[str(f)] = {"day": 1, "who": "A"}
	for what: String in ["call", "pad", "gate"]:
		check(WhyUs.of_the_light(s, what).length() > 20, "with the ten finds %s says what it has to do with it" % what)
	for how: String in ["home", "shut", "hold"]:
		check(str(WhyUs.table()["light"]["answer"][how]).begins_with("The light goes back"), "the door answers the last question: %s" % how)
	s.ending = {"chose": "shut", "day": 1, "who": "", "went": [], "where": []}
	check(LastDoor._page(s).has(WhyUs.table()["light"]["answer"]["shut"]), "and the answer is on the last page")


func _nobody_called() -> void:
	var s: GameSession = account(9302, 3)
	s.citadel.levels["barracks"] = 2
	Unlit.called(s)
	var before: int = s.heroes.size()
	var trust: float = s.heroes[0].loyalty
	for i: int in 6:
		s.clock.hours += 24
		Unlit.dawn(s)
	same(s.heroes.size(), before, "six days without a call and nobody has heard of it yet")
	same(Unlit.shown(s), "", "and nothing is said about it")
	s.clock.hours += 24
	Unlit.dawn(s)
	same(s.heroes.size(), before + 1, "after a week somebody comes on foot")
	check(s.heroes[0].loyalty > trust, "and those who are here trust the house more")
	check(s.heroes[-1].feats.has("walked_in") and s.heroes[-1].loyalty > 50.0, "whoever came by themselves trusts it from the start", str(s.heroes[-1].loyalty))
	check(Unlit.shown(s).contains("7"), "the plaza says how long it has been dark")
	for i: int in 5:
		s.clock.hours += 24
		Unlit.dawn(s)
	same(s.heroes.size(), before + 2, "the next one comes five days later")
	s.citadel.gold = 100000
	check(s.summon("normal")["ok"], "a call is still possible")
	same(Unlit.days(s), 0, "and then it begins again")
	var t: GameSession = GameSession.from_dict(s.to_dict())
	same(Unlit.days(t), 0, "it is kept with the account")
	var a: GameSession = account(9303, 3)
	var b: GameSession = account(9303, 3)
	for x: GameSession in [a, b]:
		Unlit.called(x)
		x.clock.hours += 24 * 7
		Unlit.dawn(x)
	check(bytes(a) == bytes(b), "the same house gets the same people")


func _three_notes() -> void:
	same(Tune.light().size(), 3, "the light has three notes")
	var own: Array[Dictionary] = Tune.of("H1", "Ada")
	var came: Array[Dictionary] = Tune.after_the_light(own)
	same(came.slice(0, 3), Tune.light(), "they come before somebody's own")
	check(float(came[3]["at"]) > float(came[2]["at"]), "which wait for them")
	var gone: Array[Dictionary] = Tune.back_into_the_light(Tune.cut_short("H1", "Ada"))
	same(gone.slice(-3).map(func(n: Dictionary) -> int: return n["n"]), [6, 4, 1], "and at a grave they come the other way round")


func _heard() -> void:
	var s: GameSession = account(9304, 4)
	check(not Soundscape.short_of_one(s), "nobody is missing from the music")
	check(Soundscape.base_mix(s, Vector3.ZERO, false).has("base_day") or Soundscape.base_mix(s, Vector3.ZERO, false).has("base_night"), "it is whole")
	s.memorial.fallen.append({"id": "X", "name": "X", "day": s.clock.day()})
	s.clock.hours = floorf(s.clock.hours / 24.0) * 24.0 + 12.0
	check(Soundscape.base_mix(s, Vector3.ZERO, false).has("base_day_gone"), "after a death one of them does not play")
	s.clock.hours += 24 * 7
	check(not Soundscape.short_of_one(s), "for a week")
	check(not Soundscape.quiet(10.0) and Soundscape.quiet(Soundscape.PLAYS + 5.0) and not Soundscape.quiet(Soundscape.PLAYS + Soundscape.RESTS + 5.0), "the music rests and comes back")
	for h: HeroData in s.heroes:
		h.activity = "Sleep"
	same(Soundscape.rooms(s), [], "a house asleep has no bowls")
	s.heroes[0].activity = "Eat"
	s.heroes[1].activity = "Study"
	s.heroes[2].activity = "Heal"
	var kinds: Array = Soundscape.rooms(s).map(func(r: Array) -> String: return r[0])
	for k: String in ["bowl", "chair", "leaf", "cough"]:
		check(kinds.has(k), "one hears a %s" % k)
	for k: String in ["bowl", "chair", "leaf", "cough", "laugh"]:
		check(Sound.versions(k).size() > 1, "and there are several recordings of it: %s" % k)


func _in_the_body() -> void:
	var s: GameSession = account(9305, 2)
	var h: HeroData = s.heroes[0]
	h.hunger = 60.0
	var ctx: Dictionary = {"hour": 12, "panic": 0.0, "rations": 50.0, "has_friend": false, "has_feud": false, "grieving": false, "overcrowded": false}
	var eats: float = LobbyUtilityAI.scores(h, ctx)["Eat"]
	check(float(LobbyUtilityAI.scores(h, ctx.merged({"thinks": "dead"}))["Eat"]) < eats, "whoever thinks they are dead is in no hurry to eat")
	var f: HomeFeelings = HomeFeelings.new()
	var up: int = 0
	for i: int in 170:
		f.now = i * 0.1 + 100.0
		var opts: Dictionary = {}
		f.face(h, {h.hero_id: {"pos": Vector3.ZERO}}, {"doing": "stand", "state": "idle", "thinks": "you"}, opts)
		up += int(float(opts.get("up", 0.0)) > 0.3)
	check(up > 10 and up < 40, "whoever thinks that the Master knows looks up now and then", str(up))
	h.feats["truth_heard"] = 1
	same(WhyUs.believes(s, h), "", "and not once they have heard")
