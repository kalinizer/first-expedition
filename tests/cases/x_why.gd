extends TestCase
## Nobody here knows why they were called, and it can be found out. See core/world/WhyUs.gd.


func title() -> String:
	return "Nobody knows why, until it is found"


func run() -> void:
	_beliefs()
	_question()
	_lid()
	_lid_without_them()
	_lid_caught_later()
	_answer()
	_old()
	finished = true


func _new(seed_value: int) -> GameSession:
	var s: GameSession = GameSession.begin(seed_value, "Standard")
	s.citadel.gold = 9000
	for i: int in 5:
		s.summon("normal")
	calm(s)
	return s


func _find(s: GameSession, upto: int, from: int = 1) -> void:
	for f: int in range(from, upto + 1):
		s.traces[str(f)] = {"day": s.clock.day(), "who": "x"}


func _beliefs() -> void:
	var seen: Dictionary = {}
	var words: Dictionary = {}
	var held: Dictionary = {}
	for i: int in 30:
		var s: GameSession = _new(900 + i)
		for h: HeroData in s.heroes:
			seen[WhyUs.theory(s, h)] = int(seen.get(WhyUs.theory(s, h), 0)) + 1
			words[WhyUs.first_words(h)] = true
			held[WhyUs.in_hand(h)] = true
			same(WhyUs.theory(s, h), WhyUs.theory(s, h), "the same person believes the same") if i == 0 else null
	check(seen.size() >= 7, "150 people do not all believe the same", str(seen))
	check((seen.values().max() as int) < 60, "nor nearly all", str(seen))
	check(words.size() >= 10, "and do not say the same when they arrive", str(words.size()))
	same(held.size(), words.size(), "what was in their hands goes with what they say")
	var s: GameSession = _new(900)
	_arrives(s)
	_find(s, 10)
	var left: Dictionary = {}
	for h: HeroData in s.heroes:
		left[WhyUs.theory(s, h)] = true
	check(not ["dead", "war", "chosen", "punished", "needed"].any(func(t: String) -> bool: return left.has(t)), "what was found has ended what cannot be so", str(left))
	var fell: int = 0
	for i: int in 30:
		s = _new(900 + i)
		_find(s, 4)
		for h: HeroData in s.heroes:
			fell += int(not WhyUs.fell(s, h).is_empty())
	check(fell > 5, "and somebody has to think again", str(fell))


## Alone first, empty-handed, and then free to go.
func _arrives(s: GameSession) -> void:
	var crowd: CitadelCrowd = CitadelCrowd.new()
	crowd.welcome(s.heroes[0].hero_id)
	check(float(crowd.actors[s.heroes[0].hero_id]["hold"]) > 5.0 and crowd.actors[s.heroes[0].hero_id].has("new"), "somebody new stays where they came out")
	crowd.welcome(s.heroes[1].hero_id)
	check(float(crowd.actors[s.heroes[0].hero_id]["hold"]) == 0.0 and float(crowd.actors[s.heroes[1].hero_id]["hold"]) > 5.0, "until the next one comes")
	crowd.let_go()
	check(not crowd.actors[s.heroes[1].hero_id].has("new"), "or until they are welcomed")
	crowd.free()


func _question() -> void:
	var s: GameSession = _new(901)
	same(WhyUs.question(s), "Why are they here?", "the first question")
	s.floors_cleared = 2
	same(WhyUs.question(s), "Something still lies on Floor 1", "what was walked past is pointed at")
	_find(s, 2)
	check(WhyUs.question(s).contains(s.heroes[0].given_name()), "somebody is waiting for the first one", WhyUs.question(s))
	s.floors_cleared = 6
	_find(s, 6)
	check(WhyUs.question(s).contains("light"), "then it is about the light")
	s.floors_cleared = 10
	_find(s, 10)
	same(WhyUs.question(s), "Can the light go back?", "and then whether it goes back")
	s.ending = {"chose": "home"}
	same(WhyUs.question(s), "", "and then nothing")
	check(not str(s.notes[0]["text"]).contains("left of"), "a new account does not begin with the answer", str(s.notes[0]["text"]))


func _won(s: GameSession, f: int) -> Dictionary:
	var r: Dictionary = {"floor": f, "first_clear": f > s.floors_cleared}
	s.floors_cleared = maxi(f, s.floors_cleared)
	WhyUs.after(s, r)
	return r


func _lid() -> void:
	var s: GameSession = _new(902)
	var h: HeroData = s.heroes[0]
	same(s.lid["id"], h.hero_id, "they wait for the first person who was called")
	check(s.lid["kid"] != h.given_name(), "whoever waits has a name of their own")
	check(WhyUs.text_of(s, "1").contains(h.given_name()), "it stands on the lid")
	check(not _won(s, 1).has("lid"), "who never read the lid is told nothing on Floor 1")
	_find(s, 1)
	check(_won(s, 1).has("lid"), "it can be read later")
	var n: int = 0
	for f: int in range(4, 31):
		n += int(_won(s, f).has("lid"))
	same(n, 8, "and all eight that follow can still be found")
	check(str(s.lid["had"][-1]["text"]).contains(str(s.lid["kid"])), "the last one is signed")
	check(s.lid["had"].all(func(p: Dictionary) -> bool: return not str(p["text"]).contains("{")), "every word is filled in")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	same(back.lid, s.lid, "it is saved")
	s.ending = {"went": [h.given_name()]}
	s._remove(h)
	check(WhyUs.at_the_door(s, true).contains("kettle"), "whoever goes home is met")


## A missed lid can still be picked up later. Chance is the LID stream, tag 110. Nobody is told that it can be.
func _lid_caught_later() -> void:
	same(int(SeedManager.STREAMS.get("LID", -1)), 110, "the later lid has a stream of its own")
	var caught: int = 0
	var missed: int = 0
	var late: GameSession = null
	var shut: GameSession = null
	for i: int in 40:
		var s: GameSession = _new(1200 + i)
		_won(s, 1)
		_won(s, 3)
		if (s.lid["had"] as Array).is_empty():
			missed += 1
			if shut == null:
				shut = s
		else:
			caught += 1
			if late == null:
				late = s
	check(caught > 0 and missed > 0, "some who missed Floor 1 pick the writing up later, and some do not", "%d caught, %d missed" % [caught, missed])
	if late != null:
		check(str(late.lid["had"][0]["text"]).contains(late.heroes[0].given_name()) or str(late.lid["had"][0]["text"]).length() > 10, "what they find is still the writing")
		check(not WhyUs.question(late).contains("later") and not WhyUs.question(late).contains("missed"), "and nobody is promised another chance", WhyUs.question(late))
		var again: GameSession = GameSession.from_dict(late.to_dict())
		same(again.lid, late.lid, "a save that caught it keeps it")
		_won(late, 5)
		check((late.lid["had"] as Array).size() >= 2, "and the pages after it can still come")
	if shut != null:
		var saved: Dictionary = shut.to_dict()
		saved["lid"].erase("caught")
		var back: GameSession = GameSession.from_dict(saved)
		same(back.lid.get("caught", false), false, "an old save without the word still loads")
		var hit: bool = DeterministicStream.derive(back.root, "LID", 5).chance(WhyUs.rule("catch"))
		_won(back, 5)
		same(not (back.lid["had"] as Array).is_empty(), hit, "and a later floor may still turn the writing up")
	var found: GameSession = _new(1301)
	_won(found, 1)
	_won(found, 3)
	_won(found, 5)
	_find(found, 1)
	_won(found, 1)
	check(not (found.lid["had"] as Array).is_empty(), "finding Floor 1 later still opens the lid")
	var n: int = 0
	for f: int in range(6, 31):
		n += int(_won(found, f).has("lid"))
	check(n > 0, "and the later pages are not lost for good", str(n))
	same(WhyUs.asks(found), {}, "none of this is the answer")


func _lid_without_them() -> void:
	var s: GameSession = _new(903)
	_find(s, 1)
	_won(s, 1)
	s._remove(s.heroes[0])
	var r: Dictionary = _won(s, 3)
	check(str(r["lid"]["after"]).contains("not here any more"), "if they were sent away somebody keeps it", str(r))
	s.memorial.fallen.append({"id": s.lid["id"], "name": s.lid["name"], "day": 1, "floor": 3})
	r = _won(s, 5)
	check(str(r["lid"]["after"]).contains("lies"), "if they died it goes to them", str(r))


func _answer() -> void:
	var s: GameSession = _new(904)
	_find(s, 9)
	same(WhyUs.asks(s), {}, "nine finds answer nothing")
	same(WhyUs.left(s, s.heroes[1]), "", "nor does a call say what it broke off")
	s.heroes[2].remember({"kind": "trace", "day": s.clock.day(), "floor": 10, "what": "a receipt"})
	_find(s, 10, 10)
	var e: Dictionary = WhyUs.asks(s)
	same(e.get("id", ""), "same_light", "ten do")
	same(e["subject"], s.heroes[2].hero_id, "whoever read the last one says it")
	s._ask(e)
	check(not str(s.decision["text"]).contains("{"), "in full", str(s.decision["text"]))
	check(WhyUs.left(s, s.heroes[1]).begins_with("Left behind"), "from then on a call says what it broke off")
	s.resolve_decision("open")
	check(s.heroes[0].feats.has("truth_heard"), "the Master can tell everybody")
	same(WhyUs.asks(s), {}, "it is asked once")


func _old() -> void:
	var s: GameSession = account(905)
	s.floors_cleared = 5
	_find(s, 5)
	same(s.lid, {}, "an account from before has no lid")
	same(WhyUs.text_of(s, "1"), str(Trace.row(1)["text"]), "and reads what it always read")
	check(not _won(s, 6).has("lid"), "and nothing is added to it")
	var d: Dictionary = s.to_dict()
	d.erase("lid")
	same(GameSession.from_dict(d).lid, {}, "and it loads")
