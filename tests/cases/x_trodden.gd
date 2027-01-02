extends TestCase
## What stays on a floor: the way they went, a camp, notes, short ways, and a land that changes over the weeks. See core/tower/Trodden.gd.


func title() -> String:
	return "A floor remembers the way they went, and what they left there"


func _account(won: int = 9) -> GameSession:
	var s: GameSession = account(23)
	calm(s)
	s.maps = true
	s.floors_cleared = won
	return s


func _ready_for(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		raise_to(h, 20)
		h.fatigue = 0.0
		h.hunger = 0.0
		h.stress = 0.0


## The first floor from which there is a door down.
func _door(s: GameSession) -> int:
	for f: int in range(2, s.floors_cleared + 1):
		if Trodden.barred(s, f):
			return f
	return 0


func _fight(s: GameSession, camp: bool) -> void:
	for i: int in 30 * 500:
		if s.raid.outcome != "":
			return
		if camp and i % 30 == 0 and Camp.problem(s.raid) == "":
			s.make_camp()
		s.raid.tick()


func run() -> void:
	_notes()
	_short_way()
	_a_visit()
	_camp()
	_weeks()
	finished = true


func _notes() -> void:
	var s: GameSession = _account(4)
	check(s.note_floor(3, "  Bring salt.\n ")["ok"], "a note on a floor")
	same(Trodden.of(s, 3)["note"], "Bring salt.", "as it was written")
	check(s.note_floor(3, "")["ok"] and not Trodden.of(s, 3).has("note"), "an empty one takes it away")
	check(not s.note_floor(9, "x")["ok"] and not s.note_floor(0, "x")["ok"], "only where somebody can go")
	same(s.note_floor(3, "y".repeat(400))["ok"] and str(Trodden.of(s, 3)["note"]).length() == 90, true, "it has an end")
	check(not s.pin_map(3, 10, 10, "here")["ok"], "no mark on a map nobody has drawn")
	Trodden._row(s, 3).merge({"way": [10, 10, 40, 40], "size": [50, 40]})
	check(s.pin_map(3, 100, 120, "An archer, up there")["ok"], "a mark")
	check(not s.pin_map(3, 501, 10, "x")["ok"] and not s.pin_map(3, 10, 10, " ")["ok"], "on the map, and with something to say")
	for i: int in 9:
		s.pin_map(3, 10 * i, 10, "%d" % i)
	same((Trodden.of(s, 3)["pins"] as Array).size(), 5, "five are enough")
	check(s.unpin_map(3, 0)["ok"] and Trodden.of(s, 3)["pins"][0][2] == "0", "and away again")
	check(not s.unpin_map(3, 7)["ok"], "none there")


func _short_way() -> void:
	var s: GameSession = _account()
	var f: int = _door(s)
	check(f > 0, "somewhere a door leads down", str(f))
	check(not s.take_short(f - 1, true)["ok"], "from below it does not open")
	var b: FloorBlueprint = s.floor_preview(f)
	var doors: Array = b.finds.filter(func(d: Dictionary) -> bool: return d["kind"] == Trodden.KIND)
	check(doors.size() == 1 and b.land.at(doors[0]["at"]) == Country.OPEN, "it stands on open ground, on the floor above")
	check(int(doors[0]["room"]) != b.start_room and int(doors[0]["room"]) != b.goal_room, "and off to the side")
	var plain: FloorBlueprint = s.floor_preview(f - 1)
	_ready_for(s)
	check(s.start_expedition(f, ids(s), s.heroes[0].hero_id)["ok"], "they go up")
	for d: Dictionary in s.raid.tour["finds"]:
		if d["kind"] == Trodden.KIND:
			Explore._take(s.raid, d, s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null)[0])
	s.raid.outcome = "clear"
	s.finish_expedition()
	check(Trodden.takes_short(s, f - 1) and not Trodden.barred(s, f), "once the bar is off it is the way down")
	var b2: FloorBlueprint = s.floor_preview(f - 1)
	check(b2.start_room != plain.start_room and b2.start_room != b2.goal_room, "they come in somewhere else")
	check(b2.land.metres(b2.spawn_point(), b2.objective_point()) < plain.land.metres(plain.spawn_point(), plain.objective_point()) + 0.1, "nearer to the goal", "%.0f, %.0f" % [b2.land.metres(b2.spawn_point(), b2.objective_point()), plain.land.metres(plain.spawn_point(), plain.objective_point())])
	check(not b2.enemy_squad_definitions.any(func(w: Dictionary) -> bool: return int(w["room"]) == b2.start_room), "and into nobody's arms")
	check(int(b2.reward["gold"]) < int(plain.reward["gold"]), "for less")
	check(s.take_short(f - 1, false)["ok"] and s.floor_preview(f - 1).start_room == plain.start_room, "or the long way, as before")
	var n: int = 0
	for root: int in range(1, 9):
		var t: GameSession = account(root * 31)
		t.maps = true
		t.floors_cleared = 19
		var all: Array = range(1, 20).filter(func(g: int) -> bool: return Trodden.exists(t, g))
		n += all.size()
		for g: int in all:
			Trodden._row(t, g).merge({"short": true, "by": true})
			var c: FloorBlueprint = t.floor_preview(g)
			if c.trodden.has("short"):
				check(Wilds.steps(c, c.start_room).size() == c.rooms.size() and c.land.at(c.spawn_point()) == Country.OPEN, "world %d floor %d: a way on from the door" % [root, g])
	check(n > 20, "every world has some", str(n))


func _a_visit() -> void:
	var s: GameSession = _account()
	_ready_for(s)
	check(s.start_expedition(4, ids(s), s.heroes[0].hero_id)["ok"], "they go")
	_fight(s, true)
	same(s.raid.tour.has("camp"), true, "they sat down")
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(bytes(twin), bytes(s), "it is all in the save")
	s.finish_expedition()
	var row: Dictionary = Trodden.of(s, 4)
	var way: Array = row["way"]
	check(way.size() >= 12 and way.size() % 2 == 0, "the way they went is kept", str(way.size()))
	var far: float = 0.0
	for i: int in range(2, way.size(), 2):
		far = maxf(far, Vector2(way[i], way[i + 1]).distance_to(Vector2(way[i - 2], way[i - 1])) / 10.0)
	check(far < 9.0, "without a hole in it", "%.1f m" % far)
	same((row["who"] as Array).size(), ids(s).size() + (s.report["dead"] as Array).size(), "and who went") if (s.report["dead"] as Array).is_empty() else null
	if s.report["outcome"] != "wipe":
		check(row.has("camp"), "the fireplace stays")
		check(s.floor_preview(4).trodden.has("camp"), "and is there the next time")


func _camp() -> void:
	var s: GameSession = _account()
	check(not s.fit_camp(4, "fence")["ok"], "nothing to fit out yet")
	var b: FloorBlueprint = s.floor_preview(4)
	Trodden._row(s, 4)["camp"] = {"at": b.spawn_point(), "day": s.clock.day(), "has": []}
	s.citadel.gold = 0
	check(not s.fit_camp(4, "fence")["ok"], "not for nothing")
	s.citadel.gold = 500
	s.citadel.scrap = 50
	for what: String in Trodden.things():
		check(s.fit_camp(4, what)["ok"], what)
	check(not s.fit_camp(4, "beds")["ok"] and not s.fit_camp(4, "piano")["ok"], "each once")
	same(s.citadel.gold, 500 - 220, "and paid for")
	_ready_for(s)
	check(s.start_expedition(4, ids(s), s.heroes[0].hero_id)["ok"], "back to it")
	check(not Trodden.camp_near(s.raid).is_empty(), "they stand beside it")
	s.raid.quiet = 10.0
	same(Camp.problem(s.raid), "", "no need to know the land first")
	var fenced: float = Camp.risk(s.raid)
	(s.raid.bp.trodden["camp"]["has"] as Array).erase("fence")
	check(is_equal_approx(fenced * 2.0, Camp.risk(s.raid)), "half the risk behind a fence", "%.2f" % fenced)
	(s.raid.bp.trodden["camp"]["has"] as Array).append("fence")
	s.make_camp()
	check(bool(s.raid.tour["camp"]["heard"]), "nobody comes unheard")
	same(s.raid.tour["camp"]["at"], b.spawn_point(), "at the same fire")
	s.raid.tour["camp"]["comes"] = -1
	for u: CombatUnit in s.raid.in_it(0):
		u.hp = u.max_hp * 0.3
		u.hero.stress = 40.0
	for i: int in 30 * 12:
		s.raid.tick()
	var best: CombatUnit = s.raid.in_it(0)[0]
	check(best.ratio() > 0.66, "straw and blankets: more than a bare fire gives", "%.2f" % best.ratio())
	s.raid.outcome = "evacuated"
	s.finish_expedition()
	same((Trodden.of(s, 4)["camp"]["has"] as Array).size(), 4, "it is all still there")
	for i: int in 30:
		s.clock.hours += 24
		Trodden.dawn(s)
	same((Trodden.of(s, 4)["camp"]["has"] as Array).size(), 3, "a month alone behind a fence costs one thing")
	for i: int in 90:
		s.clock.hours += 24
		Trodden.dawn(s)
	check(not Trodden.of(s, 4).has("camp"), "and in the end it is gone")


func _weeks() -> void:
	var s: GameSession = _account()
	var land: String = Lands.of(4)["name"]
	var l: Dictionary = {"killed": 60, "spared": 0, "came": s.clock.day(), "stage": "", "since": 0}
	s.trodden["lands"] = {land: l}
	var was: FloorBlueprint = s.floor_preview(4)
	var day: Callable = func(n: int) -> void:
		for i: int in n:
			s.clock.hours += 24
			Trodden.dawn(s)
	day.call(7)
	same(Trodden.stage(s, 4), "emptied", "a week of killing, and it is quiet there")
	check(s.floor_preview(4).enemy_squad_definitions.size() == was.enemy_squad_definitions.size() - 1, "one band less")
	check(Trodden.lines(s, 4).any(func(a: Array) -> bool: return "quiet" in a[0]), "the door says so")
	l["came"] = s.clock.day()
	l["spared"] = 30
	l["killed"] = 0
	day.call(7)
	same(Trodden.stage(s, 4), "", "nothing turns overnight")
	l["came"] = s.clock.day()
	day.call(7)
	same(Trodden.stage(s, 4), "trusted", "but in the end they know who let them live")
	l["spared"] = 0
	day.call(21)
	check(Trodden.stage(s, 4) in ["", "grown"], "nobody comes")
	day.call(14)
	same(Trodden.stage(s, 4), "grown", "and it grows over")
	check(s.floor_preview(4).enemy_squad_definitions.any(func(w: Dictionary) -> bool: return w["ambush"]) or not was.enemy_squad_definitions.any(func(w: Dictionary) -> bool: return w["ambush"]), "somebody hides in it")
	var old: Dictionary = s.to_dict()
	old.erase("trodden")
	same(GameSession.from_dict(old).trodden, {}, "an old save knows nothing of it")
