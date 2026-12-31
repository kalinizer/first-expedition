extends TestCase
## How large somebody is in what is told of them: 1.0 for the truth, more for a coward who is praised, less for somebody nobody speaks of.


func title() -> String:
	return "Salin 5: told shadows"


func run() -> void:
	_honest()
	_lies()
	_deeds()
	_same_again()
	_who_stands_near()
	_off()
	finished = true


func _account(root: int, on: bool = true) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gold = 90000
	s.citadel.gems = 90000
	s.citadel.levels["barracks"] = 3
	for i: int in 8:
		s.summon("normal")
	s.stories.clear()
	s.accounts = {}
	s.mesh = {}
	if on:
		same(Salin.switch(s, "shadows", true)["ok"], true, "the switch is there")
	return s


func _lie(s: GameSession, kind: String, saw: Array = []) -> Dictionary:
	var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	return {"kind": kind, "day": s.clock.day(), "floor": 3, "teller": ids[0], "teller_name": s.heroes[0].given_name(), "dead": "gone_1" if kind != "credit" else "", "dead_name": "Ada" if kind != "credit" else "",
		"other": ids[1] if kind == "credit" else "", "friend": ids[2] if kind != "credit" else "", "bonded": false, "at": 42.0, "then": 51.0, "saw": saw, "state": "open", "due": 0}


func _honest() -> void:
	var s: GameSession = _account(501)
	var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	for id: String in ids:
		near(ToldSize.of(s, id), 1.0, "nobody has said anything yet")
	Deeds.note(s, "boss", [ids[0]], {"floor": 3, "by": "the Warlord", "saw": ids, "facts": {"helped": 0, "alone": 1}})
	for id: String in ids:
		if id != ids[0]:
			s.mesh["minds"][id]["1"]["take"] = "hero"
	s.clock.hours += 24 * 5
	near(ToldSize.of(s, ids[0]), 1.0, "alone, and told so")
	same(ToldSize.why(s, ids[0]), "", "and nothing to say about it")
	var a: Dictionary = _lie(s, "credit")
	a["state"] = "truth"
	s.accounts = {"list": [a]}
	near(ToldSize.of(s, ids[0]), 1.0, "a lie that was put right is none")


## Through the real answers on the card, and for every one of the living who may have seen it.
func _lies() -> void:
	for kind: String in ["ran", "late", "credit"]:
		for saw: int in [0, 6]:
			var s: GameSession = _account(502)
			var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
			s.accounts = {"open": _lie(s, kind, ids.slice(2, 2 + saw))}
			var told: float = ToldSize.of(s, ids[0])
			check(told > 1.6 and told <= 2.2, "%s with %d who saw it: a giant" % [kind, saw], str(told))
			var why: String = ToldSize.why(s, ids[0])
			check(why.contains(s.heroes[0].given_name()) and not why.contains("{"), "and a reason", why)
			print("      %s, %d saw it: %.2f  %s" % [kind, saw, told, why])
			if kind == "credit":
				check(ToldSize.of(s, ids[1]) < 0.85, "whoever really did it is smaller", str(ToldSize.of(s, ids[1])))
				check(ToldSize.why(s, ids[1]).begins_with(s.heroes[1].given_name()), "and it says so", ToldSize.why(s, ids[1]))
			near(ToldSize.of(s, ids[7]), 1.0, "nobody else changes")
			var again: Dictionary = s.accounts.duplicate(true)
			Accounts.answered(s, {"account": 2})
			check(ToldSize.of(s, ids[0]) > 1.6, "left standing it stands", str(ToldSize.of(s, ids[0])))
			s.accounts = again
			Accounts.answered(s, {"account": 0})
			near(ToldSize.of(s, ids[0]), 1.0, "the truth is out, in the same hour")
			if kind == "credit":
				near(ToldSize.of(s, ids[1]), 1.0, "for both of them")


func _deeds() -> void:
	var s: GameSession = _account(503)
	var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	Deeds.note(s, "boss", [ids[0]], {"floor": 3, "by": "the Warlord", "saw": ids, "facts": {"helped": 2, "alone": 0}})
	for id: String in ids:
		s.mesh["minds"][id]["1"]["take"] = "hero"
	s.clock.hours += 1
	check(ToldSize.of(s, ids[0]) > 1.6 and ToldSize.why(s, ids[0]).contains("alone. 2"), "two helped, and they say nobody did", "%s %s" % [ToldSize.of(s, ids[0]), ToldSize.why(s, ids[0])])
	for id: String in ids:
		s.mesh["minds"][id]["1"]["take"] = "all_of_us"
	s.clock.hours += 1
	near(ToldSize.of(s, ids[0]), 1.0, "told as it was")
	for id: String in ids:
		s.mesh["minds"][id]["1"]["grown"] = 3
	s.clock.hours += 1
	check(ToldSize.of(s, ids[0]) > 1.6, "grown in the telling", str(ToldSize.of(s, ids[0])))
	# Two people pulled out, and nobody at home has heard of it
	for i: int in 2:
		Witness.rescue(s, s.heroes[3 + i], s.heroes[5], 3 + i)
		Deeds.note(s, "rescue", [ids[5]], {"to": [ids[3 + i]], "floor": 3 + i, "saw": [ids[5], ids[3 + i]], "story": s.stories[-1]["id"]})
	near(ToldSize.of(s, ids[5]), 1.0, "yesterday's deed has not had time to go round")
	s.clock.hours += 24 * 4
	check(ToldSize.of(s, ids[5]) < 0.75 and ToldSize.of(s, ids[5]) >= 0.5, "did much, and nobody speaks of it", str(ToldSize.of(s, ids[5])))
	print("      silent: %.2f  %s" % [ToldSize.of(s, ids[5]), ToldSize.why(s, ids[5])])
	for story: Dictionary in s.stories:
		for id: String in ids:
			story["versions"][id] = {"saw": false, "from": "", "many": 1, "stance": "", "blame": "", "words": ""}
	s.clock.hours += 1
	near(ToldSize.of(s, ids[5]), 1.0, "once everybody knows, as large as they are")


func _same_again() -> void:
	var s: GameSession = _account(504)
	var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	s.accounts = {"open": _lie(s, "credit", [ids[3]])}
	Deeds.note(s, "boss", [ids[2]], {"floor": 3, "by": "the Warlord", "saw": ids, "facts": {"helped": 2, "alone": 0}})
	var before: PackedByteArray = var_to_bytes(s.to_dict())
	var sizes: Array = ids.map(func(id: String) -> Array: return [ToldSize.of(s, id), ToldSize.why(s, id)])
	same(var_to_bytes(s.to_dict()) == before, true, "asking changes nothing in the account")
	var t: GameSession = GameSession.from_dict(bytes_to_var(before))
	same(ids.map(func(id: String) -> Array: return [ToldSize.of(t, id), ToldSize.why(t, id)]), sizes, "the same save, the same numbers")
	var n: int = ToldSize.worked
	for i: int in 500:
		ToldSize.of(t, ids[i % 8])
	same(ToldSize.worked, n, "worked out once, then remembered")


## Two places on a cloth: the nearest get them, a shadow that says something before one that does not, and nobody from far off.
func _who_stands_near() -> void:
	var rule: Dictionary = ToldSize.table()["cloth"]
	var cloth: ToldWall.HungCloth = ToldWall.HungCloth.new(Vector3.ZERO, Vector3(0, 0, 2.7), Basis.IDENTITY, rule)
	same(cloth.casts.size(), 2, "two places")
	same(cloth.choose([["a", Vector3(0, 0, 3.0), 1.0], ["b", Vector3(1, 0, 1.5), 1.0], ["c", Vector3(-1, 0, 2.0), 1.0]]), ["b", "c"], "the two nearest")
	same(cloth.choose([["a", Vector3(0, 0, 3.0), 2.2], ["b", Vector3(1, 0, 1.5), 1.0], ["c", Vector3(-1, 0, 2.0), 1.0]])[0], "a", "whoever is told larger than they are comes first")
	same(cloth.choose([["far", Vector3(0, 0, 9.0), 2.2], ["behind", Vector3(0, 0, -1.0), 2.2], ["below", Vector3(0, -5.0, 2.0), 2.2]]), [], "nobody from far off, from behind, or from another ward")
	for row: String in ["cloth", "fight"]:
		var r: Dictionary = ToldSize.table()[row]
		check(int(r["at_once"]) <= 4 and int(r["each"]) <= 2, "never more than four at once", row)
	cloth.free()


func _off() -> void:
	var s: GameSession = _account(505, false)
	s.accounts = {"open": _lie(s, "credit")}
	var n: int = ToldSize.worked
	near(ToldSize.of(s, s.heroes[0].hero_id), 1.0, "with the switch off everybody is as large as they are")
	same(ToldSize.why(s, s.heroes[0].hero_id), "", "and there is nothing to read")
	same(ToldSize.worked, n, "nothing is worked out")
	var wall: ToldWall = ToldWall.new()
	same(wall.wanted(s, 1.0), false, "nothing hangs at home")
	Salin.switch(s, "shadows", true)
	same(wall.wanted(s, 1.0), true, "with it on, it does")
	same(wall.get_child_count(), 0, "and it is only built when it is drawn")
	wall.free()
