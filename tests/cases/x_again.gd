extends TestCase
## Reasons to open the game again: what a house is called, a code to show it with, the floor of the week, old houses, small works, and that
## nothing is taken from anybody for having been away.


func run() -> void:
	_titles()
	_codes()
	_strangers()
	_weekly()
	_earlier()
	_works()
	_away()
	_beasts()
	_stop()
	finished = true


func _home(root: int, people: int = 6) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gems = 99999
	s.citadel.gold = 99999
	s.citadel.levels["barracks"] = 4
	while s.heroes.size() < people and s.summon("normal")["ok"]:
		pass
	for h: HeroData in s.heroes:
		h.activity = "Talk"
		h.stress = 20.0
		h.fatigue = 10.0
		h.hunger = 10.0
		h.loyalty = 50.0
	s.citadel.rations = 60.0
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func _titles() -> void:
	var s: GameSession = _home(501)
	check(HouseName.now(s) == "quiet" and HouseName.fits(s) == "quiet", "a new house is a house like others")
	s.clock.hours = 27 * 24 + 6
	s.floors_cleared = 6
	for h: HeroData in s.heroes:
		h.arrived_day = 25
	check(HouseName.fits(s) == "nobody", "four weeks without a death have a name")
	HouseName.dawn(s)
	check(HouseName.now(s) == "nobody" and not HouseName.words(s, "nobody").contains("{"), "and it is given on the day of the week for it")
	s.memorial.record_death(s.heroes[0], "w", 28, "x", 3)
	s.heroes.remove_at(0)
	for h: HeroData in s.heroes:
		h.arrived_day = 2
	check(HouseName.fits(s) == "closed", "whoever calls nobody for weeks is known for that")
	s.heroes.clear()
	s.clock.hours += 24
	HouseName.dawn(s)
	check(HouseName.now(s) == "empty" and HouseName.had(s).size() == 2, "an empty house gets its name at once, and the old one is remembered")
	for id: String in HouseName.table()["_order"]:
		check(HouseName.table().has(id) and (id == "quiet" or not HouseName.words(s, id, "say").contains("{")), "title %s has words" % id)
	check(HouseName.now(_again(s)) == "empty", "the title is saved")


func _codes() -> void:
	var s: GameSession = _home(502)
	s.memorial.record_death(s.heroes[1], "w", 4, "x", 3)
	s.heroes.remove_at(1)
	var code: String = HouseCode.make(s)
	check(code.begins_with(HouseCode.MARK) and code.length() < 1500, "a house is a line of letters (%d)" % code.length())
	var h: Dictionary = HouseCode.read(code)
	check(not h.is_empty() and int(h["root"]) == s.root and (h["who"] as Array).size() == s.heroes.size() and int(h["dead"]) == 1, "and it can be read again")
	check(HouseCode.read("  " + code.left(40) + "\n" + code.substr(40) + " ") == h, "also when a chat has broken the line")
	var t: GameSession = _home(502)
	var both: Array[Dictionary] = HouseCode.compare(t, h)
	check(both.size() == 6, "the same seed has the same people: %d of them can be compared" % both.size())
	check(both.any(func(b: Dictionary) -> bool: return b["here"].begins_with("Alive") and b["there"].begins_with("Fell")), "one is alive here and fell there")
	check(HouseCode.compare(_home(503), h).is_empty(), "another seed has other people")
	check(not JSON.stringify(h).contains(OS.get_unique_id()) or OS.get_unique_id() == "", "nothing of the device is in it")


func _strangers() -> void:
	var s: GameSession = _home(504)
	var code: String = HouseCode.make(s)
	for bad: String in ["", "FE1-", "hello", code.left(code.length() - 5), code.replace("FE1-", "FE2-"), "FE1-" + "A".repeat(5000), "FE1-" + "A".repeat(7000), code + "!", "FE1-____"]:
		check(HouseCode.read(bad).is_empty(), "'%s' is no house" % bad.left(12))
	var middle: int = code.length() / 2
	check(HouseCode.read(code.left(middle) + ("A" if code[middle] != "A" else "B") + code.substr(middle + 1)).is_empty(), "nor is one with a letter changed")
	var good: Dictionary = {"r": "5", "h": "Standard", "d": 3, "f": 1, "n": "A house", "w": "W", "t": "quiet", "p": [["Ann Lee", 2, "Smith", 1]], "all": 1, "x": [], "dead": 0, "s": {"mess": 1, "nonsense": 4}, "k": []}
	check(not HouseCode.read(_forged(good)).is_empty(), "what is of the right kind is read")
	check(not (HouseCode.read(_forged(good))["stands"] as Dictionary).has("nonsense"), "houses that do not exist are left out")
	for change: Array in [["d", -1], ["d", "x"], ["r", "abc"], ["p", {}], ["p", [["Ann Lee", 99, "Smith", 1]]], ["p", [[5, 1, "Smith", 1]]], ["x", [["A"]]], ["s", []], ["f", 1e12], ["p", range(200)]]:
		var d: Dictionary = good.duplicate(true)
		d[change[0]] = change[1]
		check(HouseCode.read(_forged(d)).is_empty(), "%s = %s is turned away" % [change[0], str(change[1]).left(20)])
	var long: Dictionary = good.duplicate(true)
	long["n"] = "x\u202e\n[b]".repeat(3)
	check(not HouseCode.read(_forged(long))["name"].contains("\u202e"), "signs that turn the writing round do not arrive")
	var bomb: PackedByteArray = " ".repeat(900000).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)
	check(HouseCode.read(HouseCode.MARK + Marshalls.raw_to_base64(HouseCode._sum(bomb) + bomb).replace("=", "")).is_empty(), "nor does a small code unpack into a large one")


func _forged(d: Dictionary) -> String:
	var body: PackedByteArray = JSON.stringify(d).to_utf8_buffer()
	var small: PackedByteArray = body.compress(FileAccess.COMPRESSION_DEFLATE)
	return HouseCode.MARK + Marshalls.raw_to_base64(HouseCode._sum(small) + small).replace("+", "-").replace("/", "_").replace("=", "")


func _play(s: GameSession, week: int) -> Array:
	s.start_weekly(week)
	while s.raid.outcome == "" and s.raid.ticks < 6000:
		s.raid.tick()
	if s.raid.outcome == "":
		s.raid.outcome = "evacuated"
	var out: Array = [s.raid.outcome, s.raid.ticks, s.raid.units.map(func(u: CombatUnit) -> Array: return [u.label, snappedf(u.hp, 0.001), u.dead])]
	s.finish_expedition()
	return out


func _weekly() -> void:
	var a: GameSession = _home(505)
	var b: GameSession = _home(506, 3)
	check(not a.start_weekly(2900)["ok"], "not before Floor 3")
	a.floors_cleared = 4
	b.floors_cleared = 20
	b.citadel.levels["tactics"] = 5
	var was: int = a.heroes.size()
	var stress: Array = a.heroes.map(func(h: HeroData) -> Array: return [h.hero_id, h.level, h.kills])
	check(_play(a, 2900) == _play(b, 2900), "two different houses get the same floor, people and throws")
	check(a.heroes.size() == was and a.memorial.fallen.is_empty() and a.heroes.map(func(h: HeroData) -> Array: return [h.hero_id, h.level, h.kills]) == stress, "nobody of the house is in it")
	check(a.report.get("week", 0) == 2900 and (a.report["rows"] as Array).size() == 5, "the report has the five who were lent")
	a.report = {}
	check(not a.start_weekly(2900)["ok"] and not a.start_weekly(2899)["ok"], "one try, and last week is over")
	check(HouseCode.read(HouseCode.make(a))["weekly"]["week"] == 2900, "the result is in the code of the house")
	a.start_weekly(2901)
	for i: int in 40:
		a.raid.tick()
	var back: GameSession = _again(a)
	check(back.raid != null and back.raid.units.size() == a.raid.units.size() and back.raid.bp.floor_name == a.raid.bp.floor_name, "it can be saved in the middle")
	for i: int in 200:
		a.raid.tick()
		back.raid.tick()
	check(a.raid.units.map(func(u: CombatUnit) -> float: return snappedf(u.hp, 0.001)) == back.raid.units.map(func(u: CombatUnit) -> float: return snappedf(u.hp, 0.001)), "and goes on as it would have")
	var clears: int = 0
	var s: GameSession = _home(507)
	s.floors_cleared = 4
	for w: int in range(2910, 2922):
		s.report = {}
		clears += int(_play(s, w)[0] == "clear")
	check(clears >= 2 and clears <= 10, "without a single order %d of 12 weeks are cleared: neither given nor hopeless" % clears)


func _earlier() -> void:
	var s: GameSession = _home(508)
	s.clock.hours = 20 * 24
	s.floors_cleared = 7
	s.base_name = "Old Mill"
	s.memorial.record_death(s.heroes[0], "w", 12, "x", 6)
	s.heroes.remove_at(0)
	var f: Dictionary = Earlier.facts(s.to_dict())
	check(f["house"] == "Old Mill" and f["dead"] == 1 and f["last"] == 6, "what is kept of a house that is put away")
	check(Earlier.facts(_home(509, 0).to_dict()).is_empty(), "nothing of one that had hardly begun")
	for e: Dictionary in [f, f.merged({"dead": 0}, true), f.merged({"dead": 0, "people": 0}, true), f.merged({"well": true}, true)]:
		check(not Earlier.lines(e).is_empty(), "there is something to tell of it")
	var t: GameSession = _home(510)
	t.hearth["earlier"] = [f]
	t.clock.hours = 8 * 24 + 20
	t.hearth["night"] = {"kind": "dice", "day": 9, "who": [t.heroes[0].hero_id, t.heroes[1].hero_id], "lines": [], "players": 2, "floor": 0}
	Earlier.hour(t)
	check((t.hearth["night"]["lines"] as Array).size() == 1 and not str(t.hearth["night"]["lines"][0]["text"]).contains("{"), "the oldest at the fire tells of it")
	Earlier.hour(t)
	check((t.hearth["night"]["lines"] as Array).size() == 1, "once, and then not for days")


func _works() -> void:
	var done: int = 0
	var kinds: Dictionary = {}
	for root: int in [511, 512, 513]:
		var s: GameSession = _home(root)
		for day: int in range(3, 24):
			for t: int in range(8, 18):
				s.clock.hours = (day - 1) * 24 + t
				SmallWorks.hour(s)
		for f: Dictionary in SmallWorks.finished(s):
			kinds[f["kind"]] = true
		done += SmallWorks.finished(s).size()
		check(SmallWorks.finished(s).size() <= int(SmallWorks.table()["keep"]), "the yard does not fill up")
		var places: Dictionary = {}
		for f: Dictionary in SmallWorks.finished(s):
			places[int(f["at"])] = true
		check(places.size() == SmallWorks.finished(s).size(), "no two stand in one place")
	check(done >= 6 and kinds.size() >= 3, "small works are finished: %d in three houses, %d kinds" % [done, kinds.size()])
	var s: GameSession = _home(514)
	s.clock.hours = 4 * 24 + 9
	s.hearth["work"] = {"kind": "bench", "id": s.heroes[0].hero_id, "by": "A", "begun": "A", "done": 2.0, "need": 6.0, "day": 5, "at": 0}
	var before: float = SmallWorks.share(s)
	s.clock.carry_real_seconds = 600.0
	check(SmallWorks.share(s) > before, "it grows within the hour, for whoever looks on")
	check(Hearth.seen(s).get(s.heroes[0].hero_id, {}).get("at", "") == "work", "and they are seen at it")
	s.memorial.record_death(s.heroes[0], "w", 5, "x", 3)
	s.heroes.remove_at(0)
	SmallWorks.hour(s)
	check(s.hero(str(SmallWorks.now(s)["id"])) != null and SmallWorks.now(s)["begun"] == "A", "what somebody dead had begun is finished by somebody else")
	check(_again(s).hearth["work"]["kind"] == "bench", "and it is in the save")


## Three days away: nobody dies or leaves of it, no world goes dark, no word runs out, and nobody starves.
func _away() -> void:
	for root: int in [521, 522, 523, 524]:
		var s: GameSession = _home(root, 8)
		s.clock.hours = 12 * 24 + 9
		s.floors_cleared = 5
		s.citadel.rations = 200.0
		s.clock.last_seen_unix = 1000000.0
		var soon: DimensionData = s.atlas[0]
		soon.collapse_clock_ticks = s.clock.hours + 30
		var who: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
		var trust: float = s.heroes.reduce(func(a: float, h: HeroData) -> float: return a + h.loyalty, 0.0) / s.heroes.size()
		var done: int = s.catch_up(1000000.0 + 3 * 86400.0)
		check(done > 24, "time went on at home (%d h)" % done)
		check(s.heroes.map(func(h: HeroData) -> String: return h.hero_id) == who, "everybody is still there")
		check(not s.collapsed.has(soon.dimension_id) and s.ends_at(soon) - s.clock.hours == 30, "no world went dark while nobody was there")
		check(s.citadel.rations > 0.0, "and nobody starved")
		var now: float = s.heroes.reduce(func(a: float, h: HeroData) -> float: return a + h.loyalty, 0.0) / s.heroes.size()
		check(now > trust - 6.0, "nor do they hold it against anybody (%.1f, was %.1f)" % [now, trust])
	var poor: GameSession = _home(525, 8)
	poor.citadel.rations = 6.0
	poor.clock.last_seen_unix = 1000000.0
	poor.catch_up(1000000.0 + 3 * 86400.0)
	check(poor.heroes.size() == 8 and poor.heroes.all(func(h: HeroData) -> bool: return h.hunger < 90.0), "an empty larder stops the clock, not the people")


func _beasts() -> void:
	var s: GameSession = _home(531, 5)
	calm(s)
	s.bonds.ties.clear()
	var went: Dictionary = s.start_expedition(1, _ids(s), s.heroes[0].hero_id)
	check(went["ok"], "they go up: %s" % went["reason"])
	if not went["ok"]:
		return
	while s.raid.outcome == "" and s.raid.ticks < 6000:
		s.raid.tick()
	s.finish_expedition()
	var book: Dictionary = Bestiary.book(s)
	check(not book.is_empty(), "whoever was up there has met something")
	for kind: String in book:
		check(Bestiary.kinds().has(kind) and int(book[kind]["met"]) == 1 and not str(Bestiary.page(s, kind)).contains("{a}"), "%s has a page" % kind)
		check(Bestiary.lines(s, kind).size() == 1, "and one line, as it has been met once")
		if not s.heroes.is_empty():
			check(book[kind]["by"] != "", "drawn by somebody")
	book[book.keys()[0]]["met"] = 50
	check(Bestiary.lines(s, book.keys()[0]) == Bestiary.known(book.keys()[0]), "after enough times everything is known")
	check(_again(s).hearth["beasts"].size() == book.size(), "the book is saved")


func _ids(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	out.assign(s.heroes.slice(0, 5).map(func(h: HeroData) -> String: return h.hero_id))
	return out


func _stop() -> void:
	var s: GameSession = _home(541)
	s.clock.hours = 5 * 24 + 20
	check(Today.stop_here(s, 30.0, true) == "", "nobody is sent away after half a minute")
	check(Today.stop_here(s, 200.0, true) != "" and Today.stop_here(s, 200.0, false) != "", "after three minutes there is a good place to stop")
	s.decision = {"id": "x"}
	check(Today.stop_here(s, 200.0, true) == "", "not while somebody waits for an answer")
