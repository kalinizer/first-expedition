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


static func fight(f: int, n: int, off: int, who: String) -> Dictionary:
	var s: GameSession = squad(f, n, off)
	s.start_expedition(f, TestCase.ids(s), s.heroes[1].hero_id)
	s.raid.turn = {}
	var count: Dictionary = {"shouts": 0, "worked": 0, "lines": []}
	var bot: TestBot = TestBot.new(s)
	while s.raid.outcome == "" and s.raid.ticks < 6000:
		s.raid.tick()
		for e: Dictionary in s.raid.events:
			if e["t"] == "salin_line":
				count["worked"] += int(str(e["text"]).begins_with("It worked"))
				count["lines"].append(e["text"])
		if s.raid.ticks % 6 == 0:
			if (SalinFight.state(s.raid)["now"] as Dictionary).is_empty():
				bot._command(s.raid)     # nobody calls people away from a word they have just shouted
			if who != "none" and wants(s.raid, who) and s.shout_word("well")["ok"]:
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


## lazy: whenever the button is free. normal: when somebody shoots at them and nobody who knows it is badly hurt.
## good: also only when both who were there are free, rested enough, near it, and the target has not heard it before.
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
