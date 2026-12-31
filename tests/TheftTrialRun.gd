class_name TheftTrialRun extends RefCounted
## The body of tests/TheftTrial.gd, apart because it names project classes. Also what tests/cases/x_salin_theft.gd starts from.

const WAYS: Array[String] = ["none", "plain", "bluff", "mix", "turns"]


func run(a: PackedStringArray) -> void:
	for way: String in WAYS if a.size() < 4 else Array(a.slice(3)):
		for i: int in int(a[2]):
			var seed_value: int = int(a[1]) + i * 37
			print("THEFT ", JSON.stringify(fight(int(a[0]), seed_value, way.trim_suffix("!"), not way.ends_with("!")).merged({"way": way, "floor": int(a[0]), "seed": seed_value})))


## An account on its way into a floor where they know the word, or not. Everybody of ours was there, so that no wrong copy blurs the numbers.
static func begun(floor_num: int, seed_value: int, known: bool = true, stages: Array[String] = ["word", "theft"]) -> GameSession:
	var s: GameSession = TestCase.account(seed_value, 5)
	TestCase.calm(s)
	s.maps = true
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, floor_num + floor_num / 2 + 5, 2)
	for stage: String in stages:
		Salin.switch(s, stage, true)
	if not stages.is_empty():
		if not (Salin.book(s)["moments"] as Dictionary).has("well"):
			SalinCore.add(Salin.book(s), Salin.table()["ready"])
		for h: HeroData in s.heroes:
			SalinCore.give(Salin.book(s), h.hero_id, "well:0", "did", "", 1.0, s.clock.day())
		if known:
			s.salin["theft"] = {"floors": {str(floor_num): ["well"]}, "day": {str(floor_num): {"well": s.clock.day()}}, "told": [], "taught": s.clock.day()}
	s.start_expedition(floor_num, TestCase.ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s


## One fight in which the word is shouted whenever it can be. open: how many blows found them open, of those that were struck.
static func fight(floor_num: int, seed_value: int, way: String, known: bool = true) -> Dictionary:
	var s: GameSession = begun(floor_num, seed_value, known)
	var sim: CombatSimulator = s.raid
	var bot: TestBot = TestBot.new(s)
	var coin: DeterministicStream = DeterministicStream.new(seed_value * 7919 + 13)
	var out: Dictionary = {"shouts": 0, "struck": 0, "open": 0, "harm": 0.0, "knew": 0, "fooled": 0}
	var hit: String = ""
	while sim.outcome == "" and sim.ticks < 6000:
		sim.events.clear()
		sim.tick()
		for e: Dictionary in sim.events:
			out["fooled"] += int(e["t"] == "salin_fooled")
			out["knew"] += int(e["t"] == "salin_known")
		var now: Dictionary = (sim.mind["salin"].get("fight", {}) as Dictionary).get("now", {})
		if not now.is_empty() and now["hit"] != hit and now["hit"] != "":
			out["struck"] += 1
			out["open"] += int(now["hit"] == "open")
			for e: Dictionary in sim.events:
				if e["t"] == "hit" and int(e["uid"]) == int(now["target"]) and int(e["by"]) == int(now.get("by", -1)):
					out["harm"] += float(e["amount"]) / sim.unit(int(now["target"])).max_hp
		hit = now.get("hit", "")
		if sim.ticks % 6 == 0 and now.is_empty():      # nobody calls people away from a word they have just shouted
			bot._command(sim)
		if way == "none" or SalinFight.words(sim).is_empty() or not bool(SalinFight.words(sim)[0]["ok"]):
			continue
		var bluff: bool = way == "bluff" or way == "mix" and coin.chance(0.5) or way == "turns" and int(out["shouts"]) % 2 == 0 \
			or way == "read" and Theft.says(sim, "well") == Theft.text("known")
		out["shouts"] += int(s.shout_word("well", bluff)["ok"])
	var alive: int = 0
	var ours: int = 0
	var slain: float = 0.0
	var met: int = 0
	for u: CombatUnit in sim.units:
		if u.team == 0:
			ours += 1
			alive += int(not u.dead)
		else:
			met += 1
			slain += 1.0 if u.dead or u.gone else 1.0 - u.ratio()
	var won: int = int(sim.outcome == "clear")
	return out.merged({"won": won, "dead": ours - alive, "secs": sim.time, "worth": 0.45 * won + 0.4 * alive / maxi(1, ours) + 0.15 * slain / maxi(1, met)})      # as in WayTrialRun
