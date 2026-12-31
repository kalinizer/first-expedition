class_name SalinTrialRun extends RefCounted
## The body of tests/SalinTrial.gd, apart because it names project classes. One line a fight, then the sums.

const ALL: Array[String] = ["none", "good", "normal", "lazy"]


func run(a: PackedStringArray) -> void:
	var f: int = int(a[0])
	var masters: Array = ALL if a.size() < 5 else Array(a[4].split(","))
	var got: Dictionary = {}
	for i: int in int(a[1]):
		for who: String in masters:
			var r: Dictionary = fight(f, int(a[2]) + i, int(a[3]), who)
			(got.get_or_add(who, []) as Array).append(r)
			print("SALIN ", JSON.stringify({"floor": f, "seed": int(a[2]) + i, "who": who, "r": r}))


## What one shout is worth by itself: the same moment twice, twenty seconds on. Nothing else is different, so this needs far fewer fights.
func moments(a: PackedStringArray) -> void:
	for i: int in int(a[1]):
		var s: GameSession = squad(int(a[0]), int(a[2]) + i, int(a[3]))
		_left_at_home(s)
		s.start_expedition(int(a[0]), TestCase.ids(s), s.heroes[1].hero_id)
		s.raid.turn = {}
		var bot: TestBot = TestBot.new(s)
		var next: float = 0.0
		while s.raid.outcome == "" and s.raid.ticks < 6000:
			s.raid.tick()
			if s.raid.ticks % 6 == 0:
				bot._command(s.raid)
				if s.raid.time >= next and wants(s.raid, "good"):
					next = s.raid.time + 20.0
					var kept: PackedByteArray = var_to_bytes(s.to_dict())
					print("MOMENT ", JSON.stringify({"seed": int(a[2]) + i, "at": roundi(s.raid.time), "without": _on(kept, false), "with": _on(kept, true)}))


static func _on(kept: PackedByteArray, shout: bool) -> Dictionary:
	var s: GameSession = GameSession.from_dict(bytes_to_var(kept))
	var before: Array = _state_of(s.raid)
	var bot: TestBot = TestBot.new(s)
	if shout:
		s.shout_word("well")
	var until: float = s.raid.time + 20.0
	while s.raid.outcome == "" and s.raid.time < until:
		s.raid.tick()
		if s.raid.ticks % 6 == 0 and (SalinFight.state(s.raid)["now"] as Dictionary).is_empty():
			bot._command(s.raid)
	var now: Array = _state_of(s.raid)
	return {"ours": snappedf(now[0] - before[0], 0.01), "theirs": roundi(now[1] - before[1]), "fell": now[2] - before[2], "line": SalinFight.state(s.raid)["last"] if shout else ""}


## Health of ours in people, health taken off theirs in points, below 0, and how many of ours are dead.
static func _state_of(sim: CombatSimulator) -> Array:
	var ours: float = 0.0
	var theirs: float = 0.0
	var dead: int = 0
	for u: CombatUnit in sim.units:
		if u.team == 1:
			theirs -= u.max_hp - maxf(0.0, u.hp)
		else:
			ours += 0.0 if u.dead else u.ratio()
			dead += int(u.dead)
	return [ours, theirs, dead]


static func fight(f: int, n: int, off: int, who: String) -> Dictionary:
	var s: GameSession = squad(f, n, off)
	var go: Array[String] = TestCase.ids(s)
	if who == "good" or who == "normal" and n % 2 == 0:
		_left_at_home(s)
	s.start_expedition(f, go, go[1])
	s.raid.turn = {}
	var count: Dictionary = {"shouts": 0, "worked": 0, "lines": []}
	var bot: TestBot = TestBot.new(s)
	while s.raid.outcome == "" and s.raid.ticks < 6000:
		s.raid.tick()
		for e: Dictionary in s.raid.events:
			if e["t"] == "salin_line":
				count["worked"] += int(e["worked"])
				count["lines"].append(e["text"])
		if s.raid.ticks % 6 == 0:
			if (SalinFight.state(s.raid)["now"] as Dictionary).is_empty():
				bot._command(s.raid)     # nobody calls people away from a word they have just shouted
			if not who.begins_with("none") and wants(s.raid, who) and s.shout_word("well")["ok"]:
				count["shouts"] += 1
	var ours: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 0)
	return {"won": int(s.raid.outcome == "clear"), "dead": ours.filter(func(u: CombatUnit) -> bool: return u.dead).size(), "seconds": roundi(s.raid.time),
		"shouts": count["shouts"], "worked": count["worked"], "lines": count["lines"]}


static func squad(f: int, n: int, off: int) -> GameSession:
	var s: GameSession = TestCase.account(n, 5)
	TestCase.calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, maxi(1, f + f / 2 + 3 - off), 2 + f / 11)
	Salin.switch(s, "word", true)
	return s


## As if whoever only heard of it had stayed at home and somebody exactly as good had gone instead: the same five bodies fight in every
## one of the four, so that nothing but the word makes a difference.
static func _left_at_home(s: GameSession) -> void:
	for id: String in SalinCore.holders(Salin.book(s), "well"):
		if SalinCore.of(Salin.book(s), id, "well")["how"] == "heard":
			(Salin.book(s)["carriers"][id] as Dictionary).erase("well")


## lazy: whenever the button is free. normal: thinks of who goes along every second time, and shouts when nobody who knows it is badly hurt.
## good: leaves at home who only heard of it, and shouts only when both who were there are free, rested enough, near it, and the target has not heard it before.
static func wants(sim: CombatSimulator, who: String) -> bool:
	if SalinFight.problem(sim, "well") != "":
		return false
	if who == "lazy":
		return true
	var f: Dictionary = SalinFight.state(sim)
	var w: Dictionary = f["words"][0]
	var t: CombatUnit = SalinFight._target(sim, w)
	var here: Array[CombatUnit] = SalinFight._here(sim, w)
	if here.is_empty() or t == null or here.any(func(u: CombatUnit) -> bool: return u.ratio() < 0.35):
		return false
	if who == "normal":
		return true
	var cast: Array = SalinFight._cast(f, w, here, t).values()
	return cast.size() == 2 and t.ratio() > 0.4 and int(f["heard"].get(t.uid, 0)) == 0 and cast.all(func(id: String) -> bool:
		var u: CombatUnit = SalinFight._body(sim, id)
		return w["carriers"][id]["right"] and u.pos.distance_to(t.pos) < 7.0 and u.ratio() > 0.4 and sim.bp.together(u.pos, t.pos))
