extends TestCase
## The shape of the week: carts, one table, and an afternoon that is theirs.


func run() -> void:
	_shape()
	_market()
	_supper()
	_rest()
	finished = true


func _home(root: int, people: int = 7) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gems = 99999
	s.citadel.gold = 99999
	s.citadel.levels["barracks"] = 4
	while s.heroes.size() < people and s.summon("normal")["ok"]:
		pass
	for h: HeroData in s.heroes:
		h.activity = "Talk"
		h.stress = 30.0
		h.fatigue = 10.0
		h.hunger = 10.0
	s.citadel.rations = 60.0
	return s


func _on(s: GameSession, kind: String, hour: int) -> void:
	var d: int = 8
	while Week.on_day(d) != kind:
		d += 1
	s.clock.hours = (d - 1) * 24 + hour


func _shape() -> void:
	var kinds: Array = range(8, 15).map(func(d: int) -> String: return Week.on_day(d)).filter(func(k: String) -> bool: return k != "")
	kinds.sort()
	check(kinds == ["market", "rest", "supper"], "a week has a market, a supper and a day of rest")
	check(Week.on_day(1) == "" and Week.on_day(2) == "", "and none of it before anybody knows where the door is")
	var s: GameSession = _home(401)
	s.clock.hours = 7 * 24 + 8
	check(Week.line(s) != "" and not Week.line(s).contains("{"), "what comes next is said in words")


func _market() -> void:
	var s: GameSession = _home(402)
	_on(s, "market", 6)
	Market.dawn(s)
	var full: int = Market._stock(s, "rations")
	var t: GameSession = _home(402)
	_on(t, "", 6)
	Market.dawn(t)
	check(full > Market._stock(t, "rations"), "the carts bring more than an ordinary day")
	_on(s, "market", 10)
	var seen: Dictionary = Hearth.seen(s)
	check(seen.values().any(func(r: Dictionary) -> bool: return r["at"] == "stall"), "people stand at the carts")
	check(Hearth.spoken(s, seen).any(func(l: Dictionary) -> bool: return (Week.table()["market"]["over"] as Array).has(l["text"])), "and say something there")
	_on(s, "market", 16)
	check(not Hearth.seen(s).values().any(func(r: Dictionary) -> bool: return r["at"] == "stall"), "by four they are gone")
	s.bonds.bind(s.heroes[0], s.heroes[1], "bonded", "x", "x")
	_on(s, "market", 11)
	s.heroes[1].stress = 30.0
	Week.hour(s)
	check((s.hearth["week"] as Dictionary).has("gift"), "somebody buys a small thing for a friend")
	var back: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(back.hearth["week"]["gift"]["thing"] == s.hearth["week"]["gift"]["thing"], "and it is in the save")


func _supper() -> void:
	var s: GameSession = _home(403)
	_on(s, "supper", 19)
	var had: float = s.citadel.rations
	Week.hour(s)
	check(s.citadel.rations < had and had - s.citadel.rations < 3.0, "the long supper costs a little")
	check(s.heroes[0].stress < 30.0 and Week.long_table(s), "and everybody is lighter for it")
	s.citadel.rations = 6.0
	s.hearth.erase("week")
	Week.hour(s)
	check(s.citadel.rations == 6.0 and not Week.long_table(s), "never out of an empty kitchen")


func _rest() -> void:
	var work: int = 0
	var usual: int = 0
	for root: int in [404, 405, 406]:
		for kind: String in ["rest", ""]:
			var s: GameSession = _home(root)
			for h: HeroData in s.heroes:
				h.station = "yard"
			_on(s, kind, 12)
			for i: int in 6:
				s.advance_hour()
				var n: int = s.heroes.filter(func(h: HeroData) -> bool: return h.activity == "Train").size()
				if kind == "rest":
					work += n
				else:
					usual += n
	check(work * 2 < usual, "after noon on the seventh day hardly anybody drills (%d against %d)" % [work, usual])
	var s: GameSession = _home(407)
	s.heroes[0].station = "yard"
	s.heroes[0].overtime = true
	_on(s, "rest", 13)
	var v: Dictionary = {"Train": 1.0, "Talk": 0.3}
	Week.bend(s, s.heroes[0], {"order": ""}, v)
	check(v["Train"] == 1.0, "whoever was asked for long shifts still works them")
	Week.bend(s, s.heroes[1], {"order": ""}, v)
	check(v["Train"] < 0.6 and v["Talk"] > 0.3, "and the others have the afternoon")
