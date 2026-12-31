class_name SmallTrialRun extends RefCounted
## The body of tests/SmallTrial.gd, apart because it names project classes. One line a pair of fights, so that several runs can be put together.


func run(a: PackedStringArray) -> void:
	if a[0] == "rooms":
		_rooms(int(a[1]), int(a[2]), int(a[3]))
		return
	var f: int = int(a[1])
	for i: int in int(a[2]):
		var n: int = int(a[3]) + i
		match a[0]:
			"vow":
				_pair(a, n, vow(a[4], f, n, false), vow(a[4], f, n, true))
			"echo":
				_pair(a, n, echo("line" if a[4] == "read" else "", f, n), echo(a[4], f, n))
			"wayback":
				_pair(a, n, wayback("", f, n), wayback(a[4], f, n))


func _pair(a: PackedStringArray, n: int, plain: Dictionary, with: Dictionary) -> void:
	print("PAIR ", JSON.stringify({"what": a[0], "how": a[4] if a.size() > 4 else "", "floor": int(a[1]), "seed": n, "plain": plain, "with": with}))


## How a side room stands for whoever would be sent and for anybody at all, over many houses. Nothing is fought in there, so there is no pair.
func _rooms(people: int, houses: int, first: int) -> void:
	for id: String in TestRooms.table()["rooms"]:
		var best: Array[float] = []
		var any: Array[float] = []
		for n: int in range(first, first + houses):
			var s: GameSession = TestCase.account(n, people)
			TestCase.calm(s)
			s.floors_cleared = 6
			for h: HeroData in s.heroes:
				h.trait_known = true
			TestRooms.unlock(s, id, 4)
			best.append(float(TestRooms.chance(s, TestBot.new(s).suited().map(func(x: String) -> HeroData: return s.hero(x)))))
			any.append(float(TestRooms.chance(s, DeterministicStream.derive(n, "TESTROOM", 1).shuffled(s.heroes).slice(0, TestRooms.roles(s).size()))))
		print("ROOM %s people=%d houses=%d suited=%s anybody=%s" % [id, people, houses, _spread(best), _spread(any)])


static func _spread(of: Array[float]) -> String:
	var mean: float = 0.0
	for x: float in of:
		mean += x / of.size()
	var out: float = 0.0
	for x: float in of:
		out += (x - mean) * (x - mean) / maxi(1, of.size() - 1)
	return "%.1f+-%.1f (%d to %d)" % [mean, sqrt(out / of.size()), roundi(of.min()), roundi(of.max())]


## Five people about as strong as the floor asks for.
static func squad(f: int, n: int) -> GameSession:
	var s: GameSession = TestCase.account(n, 5)
	TestCase.calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 3, 2 + f / 11)
	return s


## A patrol of a boss floor, with an echo on it or not. same: they come as they did when they won, and the best of them struck last.
## read: another order, against an ordinary boss met in that same order (line), and whoever has the weapon for the open gap is there if anybody is.
static func echo(how: String, f: int, n: int) -> Dictionary:
	var s: GameSession = squad(f, n)
	s.floors_cleared = f
	var best: HeroData = s.heroes[0]
	for h: HeroData in s.heroes:
		if h.strength + h.dexterity + h.intelligence > best.strength + best.dexterity + best.intelligence:
			best = h
	var bp: FloorBlueprint = s.floor_preview(f)
	if how in ["same", "read"]:
		s.echoes = {"won": {str(f): {"day": 1, "name": bp.boss_title, "who": best.given_name(), "who_id": best.hero_id, "hand": best.weapon["kind"], "formation": "loose", "gap": bp.boss_weak_point, "used": true, "tried": {}}}}
		Echo.rise(s, f, DeterministicStream.derive(s.root, "ECHO", n))
	s.start_expedition(f, TestCase.ids(s), s.heroes[1].hero_id)
	s.raid.turn = {}
	if how in ["read", "line"]:
		s.raid.plan["formation"] = "line"
	TestBot.echoes = how != "same"
	var out: Dictionary = WayTrialRun.judged(s)
	if s.raid.outcome == "":
		s.raid.outcome = "evacuated"
	s.finish_expedition()
	return out


## A way back of this kind, or none. gold is what the trip brought. With "_go" behind the kind they go at once, whatever the number says.
static func wayback(kind: String, f: int, n: int) -> Dictionary:
	var s: GameSession = squad(f, n)
	s.start_expedition(f, TestCase.ids(s), s.heroes[1].hero_id)
	s.raid.turn = {}
	s.raid.tour.erase("wayback")
	if kind != "":
		WayBack.put(s.raid, kind.trim_suffix("_go"))
	TestBot.ways_back = not kind.ends_with("_go")
	var out: Dictionary = WayTrialRun.judged(s, func(sim: CombatSimulator) -> void:
		if kind.ends_with("_go") and WayBack.open(sim):
			s.choose_way_back(0))
	var q: Dictionary = WayBack.of(s.raid)
	out["asked"] = int(q.has("pick"))
	out["pick"] = int(q.get("pick", -1))
	out["met"] = int(bool(q.get("met", false)))
	if s.raid.outcome == "":
		s.raid.outcome = "evacuated"
	s.finish_expedition()
	out["gold"] = int(s.report["gains"].get("gold", 0))
	return out


## The first of them has a reason. sworn: whether they say so.
static func vow(kind: String, f: int, n: int, sworn: bool) -> Dictionary:
	var s: GameSession = squad(f, n)
	var h: HeroData = s.heroes[0]
	h.personality_traits.assign({"stand": ["Patient"], "spare": ["Tender-Hearted"], "dry": ["Vengeful"], "home": ["Stoic"]}[kind])
	if kind == "stand":
		h.remember({"kind": "saved", "day": 1, "floor": 2, "who": s.heroes[1].given_name(), "who_id": s.heroes[1].hero_id})
	elif kind != "spare":
		h.remember({"kind": "saw_die", "day": 1, "floor": f, "who": "Somebody", "who_id": "x"})
	if sworn:
		Vows.swear(s, Vows.reasons(s).filter(func(v: Dictionary) -> bool: return v["who"] == h.hero_id and v["kind"] == kind)[0])
	s.start_expedition(f, TestCase.ids(s), s.heroes[1].hero_id)
	s.raid.turn = {}
	var out: Dictionary = WayTrialRun.judged(s)
	var me: CombatUnit = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero == h)[0]
	out["own"] = int(me.dead)
	out["did"] = roundi(me.damage_dealt)
	if s.raid.outcome == "":
		s.raid.outcome = "evacuated"
	s.finish_expedition()
	out["kept"] = int(s.report["vow"]["kept"]) if s.report.has("vow") else -1
	return out
