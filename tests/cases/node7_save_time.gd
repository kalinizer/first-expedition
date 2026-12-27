extends TestCase

var path_: String = "user://suite_test_%d.sav" % OS.get_process_id()


func title() -> String:
	return "Node 7: the Ironman save and the 1:3 clock"


func run() -> void:
	_files()
	_round_trips()
	_clock()
	_autosave()
	IronmanSerializer.erase(path_)
	finished = true


func _files() -> void:
	IronmanSerializer.erase(path_)
	same(IronmanSerializer.read(path_)["status"], IronmanSerializer.Status.MISSING, "no file reads as missing")
	var d: Dictionary = {"big": -7046029254386353131, "x": 0.1, "v": Vector2(1.5, -2), "list": [1, "two", null]}
	same(IronmanSerializer.write(path_, d), OK, "writing works")
	check(var_to_bytes(IronmanSerializer.read(path_)["data"]) == var_to_bytes(d), "64-bit numbers, vectors and floats come back exactly")
	check(not FileAccess.file_exists(path_ + ".tmp"), "no temporary file is left behind")
	var good: PackedByteArray = FileAccess.get_file_as_bytes(path_)
	var caught: bool = true
	for i: int in good.size():
		var bad: PackedByteArray = good.duplicate()
		bad[i] = bad[i] ^ 1
		_put(path_, bad)
		caught = caught and IronmanSerializer.read(path_)["status"] == IronmanSerializer.Status.DAMAGED
	check(caught, "flipping one bit in any byte of the file is noticed (%d tried)" % good.size())
	caught = true
	for n: int in good.size():
		_put(path_, good.slice(0, n))
		caught = caught and IronmanSerializer.read(path_)["status"] == IronmanSerializer.Status.DAMAGED
	check(caught, "a file cut short at any length is noticed")
	_put(path_, good)
	_put(path_ + ".tmp", good.slice(0, 20))
	same(IronmanSerializer.read(path_)["status"], IronmanSerializer.Status.OK, "half a temporary file from a killed write does no harm")
	IronmanSerializer.write(path_, {"n": 2})
	check(IronmanSerializer.read(path_)["data"] == {"n": 2} and not FileAccess.file_exists(path_ + ".tmp"), "and the next save replaces both")


static func _put(path: String, b: PackedByteArray) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


func through_disk(s: GameSession) -> GameSession:
	IronmanSerializer.write(path_, s.to_dict())
	return GameSession.from_dict(IronmanSerializer.read(path_)["data"])


func _round_trips() -> void:
	var s: GameSession = account(71, 6)
	for i: int in 50:
		s.advance_hour()
	s.commit_synthesis(s.heroes[0].hero_id, s.heroes[2].hero_id)
	var t: GameSession = through_disk(s)
	check(bytes(t) == bytes(s), "a lived-in account comes back byte for byte")
	for i: int in 100:
		s.advance_hour()
		t.advance_hour()
	s.citadel.gold = 9000
	t.citadel.gold = 9000
	s.summon("normal")
	t.summon("normal")
	check(bytes(t) == bytes(s), "and lives the next 100 hours and the next pull identically")

	for f: int in [1, 2, 3]:
		var same_end: bool = true
		var mid: bool = true
		var at: Array[int] = []
		for cut: int in [1, 7, 133, 260, 411]:
			var a: GameSession = raid(700 + f, f)
			for i: int in cut:
				_orders(a)
			mid = mid and a.raid != null and a.raid.outcome == ""
			var b: GameSession = through_disk(a)
			mid = mid and bytes(a) == bytes(b)
			while a.raid.outcome == "":
				_orders(a)
			while b.raid.outcome == "":
				_orders(b)
			same_end = same_end and a.raid.ticks == b.raid.ticks
			at.append(a.raid.ticks)
			a.finish_expedition()
			b.finish_expedition()
			same_end = same_end and bytes(a) == bytes(b)
		check(mid, "Floor %d: a save in mid-fight, five different moments, is byte-exact" % f, str(at))
		check(same_end, "Floor %d: and each reloaded fight ends exactly like the one never interrupted" % f, str(at))


## One tick, with orders at fixed ticks, so that both copies receive the same ones.
static func _orders(s: GameSession) -> void:
	if s.raid.outcome == "":
		var squad: Array[CombatUnit] = s.raid.living(0)
		if s.raid.ticks % 170 == 60:
			s.issue_tactical_arrow(squad[0].pos, squad[0].pos + Vector2(3, 1))
		if s.raid.ticks % 410 == 300:
			s.rally_flare(squad[0].pos)
		s.raid.tick()


func _clock() -> void:
	var c: DilationClock = DilationClock.new()
	same(c.feed(3600.0), 3, "one real hour is three in-world hours")
	same(DilationClock.new().feed(86400.0), 72, "one real day is three in-world days")
	var drip: DilationClock = DilationClock.new()
	var due: int = 0
	for i: int in 36000:
		due += drip.feed(0.1)
	check(absi(due - 3) <= 1 and absf(due + drip.carry_real_seconds * 3.0 / 3600.0 - 3.0) < 0.001, "fed a tenth of a second at a time, nothing is lost")
	same(c.feed(-500.0), 0, "negative time is ignored")
	var away: DilationClock = DilationClock.new()
	same(away.feed_offline(1000000.0), 0, "the first ever start counts no absence")
	same(away.feed_offline(1000000.0 + 7200.0), 6, "two hours away are six in-world hours")
	same(away.feed_offline(1000000.0), 0, "a device clock set backwards counts as zero")
	same(away.feed_offline(1000000.0 + 30.0 * 86400.0), 72, "a month away counts as one real day")
	same(DilationClock.new().hours_until_dawn(), 24, "waiting at dawn waits a whole day")
	var s: GameSession = account(72)
	s.clock.last_seen_unix = 1000.0
	s.citadel.rations = 3.0
	for h: HeroData in s.heroes:
		h.hunger = 80.0
	var done: int = s.catch_up(1000.0 + 86400.0)
	check(done < 72 and s.citadel.rations <= 0.5 and s.heroes.size() == 5, "time away stops when the larder is empty, and nobody dies of it", "%d hours" % done)
	var r: GameSession = raid(73)
	r.clock.last_seen_unix = 1000.0
	var before: int = r.raid.ticks
	check(r.catch_up(1000.0 + 86400.0) == 0 and r.raid.ticks == before and r.clock.hours == 6, "a fight waits for you while the app is closed")
	near(CombatSimulator.DT * 20.0, 1.0, "twenty steps are one second: the raid clock runs at 1:1")


func _autosave() -> void:
	var g: Node = suite.root.get_node("GameState")
	var old: String = g.slot
	g.slot = path_
	g.new_account(74, "Standard")
	var ok: bool = true
	for i: int in 5:
		g.summon("normal")
		var saved: Dictionary = IronmanSerializer.read(path_)["data"]
		ok = ok and (saved["heroes"] as Array).size() == i + 1 and int(saved["cursors"]["HERO"]) == i + 1
	check(ok, "every pull is on disk before the screen shows who came")
	g.commit_synthesis(g.session.heroes[0].hero_id, g.session.heroes[1].hero_id)
	check((IronmanSerializer.read(path_)["data"]["heroes"] as Array).size() == 4, "so is a synthesis")
	calm(g.session)
	g.session.floors_cleared = 2
	g.start_expedition(3, ids(g.session), g.session.heroes[0].hero_id)
	var saves: bool = true
	var deaths: bool = true
	var known: int = 0
	while g.session.raid.outcome == "":
		g.advance_raid(CombatSimulator.DT)
		var sim: CombatSimulator = g.session.raid
		if sim.ticks % 100 == 0:
			saves = saves and int(IronmanSerializer.read(path_)["data"]["raid"]["ticks"]) > sim.ticks - 20
		if sim.drops.size() != known:
			known = sim.drops.size()
			deaths = deaths and (IronmanSerializer.read(path_)["data"]["raid"]["drops"] as Array).size() == known
	check(saves, "a fight is on disk at least once a second")
	check(deaths and known > 0, "and at the very step anyone dies (%d here)" % known)
	check(g.load_account() and g.session.raid != null and g.session.raid.outcome != "", "loading picks up the finished fight")
	g.finish_expedition()
	check(g.load_account() and not g.session.report.is_empty(), "and then the debrief that was not read yet")
	g.session = null
	g.slot = old
