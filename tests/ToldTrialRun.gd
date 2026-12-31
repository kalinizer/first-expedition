class_name ToldTrialRun extends RefCounted
## The body of tests/ToldTrial.gd, apart because it names project classes.

const HOWS: Array[String] = ["plain", "echo", "same", "agree", "split", "right"]


func run(a: PackedStringArray) -> void:
	var f: int = int(a[0])
	var hows: Array = Array(a.slice(4)) if a.size() > 4 else HOWS
	var all: Dictionary = {}
	for i: int in int(a[1]):
		for how: String in hows:
			(all.get_or_add(how, []) as Array).append(fight(how, f, int(a[2]) + i, int(a[3]) if a.size() > 3 else 0))
			print("ONE ", how, " ", JSON.stringify(all[how].back()))
	for how: String in hows:
		var of: Array = all[how]
		print("TOLD floor=%d %-5s fights=%d won=%d%% dead=%s seconds=%s disputed=%s passed=%s%% whiffs=%s" % [f, how, of.size(), roundi(100.0 * of.filter(func(x: Dictionary) -> bool: return x["won"]).size() / of.size()),
			_spread(of, "dead"), _spread(of, "seconds"), _spread(of, "disputed"), _spread(of, "passed"), _spread(of, "whiffs")])


## Mean, standard deviation of one fight, and the ends.
static func _spread(of: Array, key: String) -> String:
	var mean: float = 0.0
	for x: Dictionary in of:
		mean += float(x[key]) / of.size()
	var sq: float = 0.0
	for x: Dictionary in of:
		sq += pow(float(x[key]) - mean, 2.0) / maxi(1, of.size() - 1)
	var ends: Array = of.map(func(x: Dictionary) -> float: return float(x[key]))
	return "%.1f+-%.1f(%.0f..%.0f)" % [mean, sqrt(sq), ends.min(), ends.max()]


## Everybody was at that boss some days ago. The minds are the ones the game gives them; for "split" they are set apart on every question.
static func ready(f: int, n: int, more: int = 0, split: bool = true) -> GameSession:
	var s: GameSession = SmallTrialRun.squad(f, n)
	for h: HeroData in s.heroes:
		if more > 0:
			WayTrialRun.ready_for(h, f + f / 2 + 3 + more, 2 + f / 11)
	s.floors_cleared = f
	Salin.switch(s, "told", true)
	s.clock.hours += 24 * 20
	var all: Array[String] = TestCase.ids(s)
	var id: int = Deeds.note(s, "boss", [all[0]], {"floor": f, "by": "the " + s.floor_preview(f).boss_title, "saw": all, "facts": {"helped": 4, "alone": 0}})
	if split:
		apart(s, Deeds.of(s, id), all)
	else:
		for i: int in 4:
			ToldBoss.sworn(s, f)
	s.clock.hours += 24 * 4
	ToldBoss.rise(s, f)
	return s


## The first has everything right. Of the others two and two tell each thing otherwise, never the same two.
static func apart(s: GameSession, deed: Dictionary, all: Array[String]) -> void:
	for h: HeroData in s.heroes:                 # a nature that answers for itself would hide what is set here
		h.personality_traits = h.personality_traits.filter(func(t: String) -> bool: return not ["Timid", "Proud", "Protective", "Reckless", "Loyal"].has(str(Traits.row(t).get("like", t))))
	for i: int in all.size():
		var m: Dictionary = s.mesh["minds"][all[i]][str(deed["id"])]
		m["grown"] = [0, 0, 1, 1, 2][i]
		m["take"] = ["all_of_us", "hero", "all_of_us", "hero", "all_of_us"][i]
	var moment: Dictionary = (Tables.table("salin")["ready"] as Dictionary).duplicate(true)
	moment.merge({"id": "that_day", "day": int(deed["day"])}, true)
	SalinCore.add(Salin.book(s), moment)
	var wrong: Array[Dictionary] = SalinCore.mistakes(moment)
	for i: int in all.size():
		var version: String = SalinCore.true_version("that_day")
		if i == 1 or i == 4:
			version = SalinCore.misheard(Salin.book(s), version, range(wrong.size()).filter(func(k: int) -> bool: return wrong[k]["kind"] == "side")[0])
		SalinCore.give(Salin.book(s), all[i], version, "did", "", 1.0, int(deed["day"]))
	s.accounts["list"] = [{"kind": "credit", "day": int(deed["day"]), "floor": int(deed["floor"]), "teller": all[3], "friend": all[2], "other": "", "saw": [], "state": "never", "due": 0}]


static func fight(how: String, f: int, n: int, more: int = 0) -> Dictionary:
	var s: GameSession
	if how in ["agree", "split", "right"]:
		s = ready(f, n, more, how != "agree")
		no_echo(s)
	else:                                        # the very same people, their natures included
		s = ready(f, n, more, true)
		s.salin["on"]["told"] = false
		if how != "plain":
			s.echoes = {"won": {str(f): {"day": 1, "name": s.floor_preview(f).boss_title, "who": s.heroes[0].given_name(), "who_id": s.heroes[0].hero_id, "hand": s.heroes[0].weapon["kind"],
				"formation": "loose", "gap": s.floor_preview(f).boss_weak_point, "used": true, "tried": {}}}}
			Echo.rise(s, f, DeterministicStream.derive(s.root, "ECHO", n))
	if how == "agree":                           # the same natures as in the others
		for h: HeroData in s.heroes:
			h.personality_traits = h.personality_traits.filter(func(t: String) -> bool: return not ["Timid", "Proud", "Protective", "Reckless", "Loyal"].has(str(Traits.row(t).get("like", t))))
	var ok: Dictionary = s.start_expedition(f, TestCase.ids(s), s.heroes[1].hero_id)
	assert(ok["ok"], str(ok))
	var sim: CombatSimulator = s.raid
	sim.turn = {}
	if how == "echo":
		sim.plan["formation"] = "line"
	TestBot.echoes = how != "same"
	var told: Dictionary = ToldBoss.of(sim)
	assert(told.is_empty() == (how in ["plain", "echo", "same"]), how)
	var disputed: int = 0 if told.is_empty() else (told["parts"] as Array).filter(func(p: Dictionary) -> bool: return not p["solid"]).size()
	var count: Dictionary = {"miss": 0, "whiff": 0, "hit": 0}
	var bot: TestBot = TestBot.new(s)
	while sim.outcome == "" and sim.ticks < 9000:
		sim.tick()
		for e: Dictionary in sim.events:
			if e["t"] == "told_miss":
				count["whiff" if e["uid"] == e["by"] else "miss"] += 1
			elif e["t"] == "hit" and sim.the_boss() != null and e["uid"] == sim.the_boss().uid:
				count["hit"] += 1
		sim.events.clear()
		if sim.ticks % 6 == 0:
			bot._command(sim)
			if how == "right":
				_send(sim, told)
	return {"won": sim.outcome == "clear", "dead": sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead).size(), "seconds": sim.time, "disputed": disputed,
		"passed": 100.0 * int(count["miss"]) / maxi(1, int(count["miss"]) + int(count["hit"])), "whiffs": count["whiff"]}


## What a player would do who has read the signs: the one who has it right goes for a part a blow would hold, everybody for one that holds.
static func _send(sim: CombatSimulator, told: Dictionary) -> void:
	var boss: CombatUnit = sim.the_boss()
	if boss == null or not boss.active() or sim.ctl.evac_called:
		return
	var me: CombatUnit = sim.units[0]
	if me.dead or me.panic > 0.0 or me.aim_part != "":
		return
	for p: Dictionary in told["parts"]:
		if p["id"] != ToldBoss.BODY and p["hit"] == ("shots" if me.style != "melee" else "flank") and not ToldBoss.broken(sim, p["id"]) and (ToldBoss.solid(sim, p) or sim.time >= float(p["rest"])):
			me.aim_part = p["id"]
			me.order_left = 6.0
			return


static func no_echo(s: GameSession) -> void:
	s.echoes = {}
