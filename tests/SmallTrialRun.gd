class_name SmallTrialRun extends RefCounted
## The body of tests/SmallTrial.gd, apart because it names project classes. One line a pair of fights, so that several runs can be put together.


func run(a: PackedStringArray) -> void:
	var f: int = int(a[1])
	for i: int in int(a[2]):
		var n: int = int(a[3]) + i
		match a[0]:
			"vow":
				_pair(a, n, vow(a[4], f, n, false), vow(a[4], f, n, true))


func _pair(a: PackedStringArray, n: int, plain: Dictionary, with: Dictionary) -> void:
	print("PAIR ", JSON.stringify({"what": a[0], "how": a[4] if a.size() > 4 else "", "floor": int(a[1]), "seed": n, "plain": plain, "with": with}))


## Five people about as strong as the floor asks for.
static func squad(f: int, n: int) -> GameSession:
	var s: GameSession = TestCase.account(n, 5)
	TestCase.calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 3, 2 + f / 11)
	return s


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
