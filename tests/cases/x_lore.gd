extends TestCase
## What an account finds out about its world's history and what that changes. See Lore.gd, Errands.gd, Remnants.gd and Marks.gd.


func title() -> String:
	return "What is found out changes the Tower, and the Tower changes what is found out"


func run() -> void:
	_knowing()
	_errands()
	_fights()
	_marks()
	_choices()
	_older()
	finished = true


func _account(root: int, floors: int, level: int = 12) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gold = 90000
	s.citadel.gems = 90000
	s.citadel.levels["barracks"] = 3
	for i: int in 7:
		s.summon("normal")
	calm(s)
	for h: HeroData in s.heroes:
		raise_to(h, level)
		h.loyalty = 70.0
	s.floors_cleared = floors
	s.decision = {}
	return s


func _knowing() -> void:
	var s: GameSession = _account(7100, 0)
	check(s.lived and s.lore.is_empty(), "a new account knows nothing yet")
	var a: Dictionary = Lore.annals(s)
	var e: Dictionary = Annals.hidden(a)[0]
	Lore.tell(s, e["n"], e["by"])
	check(Lore.told(s, e["n"]) and not Lore.proven(s, e["n"]), "what is said is not what is known")
	var before: int = s.lore["told"].size()
	Lore.prove(s, e["n"])
	check(Lore.proven(s, e["n"]), "a page settles it")
	var led: bool = a["events"].any(func(x: Dictionary) -> bool: return x["causes"].has(e["n"]) and x["hidden"])
	check(not led or s.lore["told"].size() > before, "and what came of it is talked about next")
	Lore.publish(s, e["n"])
	same(Annals._line("{G} has it. {A} is there.", {"G": "the ferrymen of Ugus", "A": "the House of Scales"}), "The ferrymen of Ugus have it. The House of Scales is there.", "some sides are many")
	check(Lore.standing(s, e["by"]) <= Lore.FOE, "whoever did it does not forgive the yard")
	var f: int = 0
	for x: int in a["floors"]:
		if a["floors"][x]["holder"] == e["by"] and Tables.table("floors_1_20")["floors"][str(x)]["mode"] == "Annihilation" and f == 0:
			f = x
	if f > 0:
		var count: Callable = func(b: FloorBlueprint) -> int:
			return b.enemy_squad_definitions.reduce(func(n: int, w: Dictionary) -> int: return n + w["units"].filter(func(u: Dictionary) -> bool: return u.has("elite")).size(), 0)
		var calm: int = count.call(TowerGenerator.blueprint(s.root, f, "Standard", false, "", true, {"hostile": false}))
		check(count.call(s.floor_preview(f)) > calm, "their floors are harder for it: Floor %d" % f)
	var t: GameSession = _account(7101, 6)
	var side: String = Lore.annals(t)["sides"].keys()[0]
	for i: int in 6:
		var q: Dictionary = Errands._new("graves", 0, 2, side)
		Errands._fill(t, q, DeterministicStream.derive(1, "ERRAND", i))
		Errands._over(t, q, false)
	same(Lore.standing(t, side), 0, "saying nothing to six requests makes no enemy")
	Lore.please(t, side, -6)
	for i: int in 20:
		t.clock.hours += 24
		Lore.cool(t)
	same(Lore.standing(t, side), -2, "and a grudge fades: twenty days take four off it")
	var back: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
	same(var_to_str(back.lore), var_to_str(s.lore), "all of it is in the save")
	same(var_to_str(back.floor_preview(maxi(1, f)).enemy_squad_definitions), var_to_str(s.floor_preview(maxi(1, f)).enemy_squad_definitions), "and the floor is the same after loading")


## Every kind of errand, from the question to what came of it, on accounts that got there by their own knowledge.
func _errands() -> void:
	var seen: Dictionary = {}
	var ends: Dictionary = {}
	var bad: Array[String] = []
	for i: int in 16:
		var s: GameSession = _account(7200 + i, 14)
		var a: Dictionary = Lore.annals(s)
		for e: Dictionary in a["events"]:
			if i % 2 == 0 or not e["hidden"]:
				Lore.tell(s, e["n"], e["by"])
		if i % 4 == 0:
			for e: Dictionary in Annals.hidden(a).slice(0, 4):
				Lore.prove(s, e["n"])
		if i % 5 == 0:
			Lore.ran(s, "Orvu", "cutpurse")
		for round_num: int in 14:
			s.clock.hours += 24 * 4
			Errands.dawn(s)
			var q: Dictionary = Errands.asks(s)
			if q.is_empty():
				continue
			s._ask(q)
			var text: String = "%s | %s | %s" % [s.decision["title"], s.decision["text"], s.decision_choices().map(func(c: Dictionary) -> String: return "%s: %s" % [c["label"], c["hint"]])]
			if text.contains("{") or text.contains("  ") or text.contains("the the "):
				bad.append(text)
			var job: Dictionary = Lore.list(s, "errands")[int(s.decision["values"]["errand"])]
			if not seen.has(job["id"]):
				print("      %s: %s" % [job["id"], text])
			seen[job["id"]] = int(seen.get(job["id"], 0)) + 1
			var pick: int = (round_num + i) % 3
			if s.decision["id"] == "errand":
				check_quiet(s.resolve_decision("c0")["ok"], bad, "could not take " + text)
				if job["state"] != "open" or Errands.task(s, job).contains("{"):
					bad.append("not open: %s" % job)
				Errands._over(s, job, round_num % 5 != 4)
			else:
				ends["%s%d" % [Errands.row(job["id"])["end"], pick]] = true
				check_quiet(s.resolve_decision("c%d" % pick)["ok"], bad, "could not decide " + text)
		var again: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
		if var_to_str(again.lore) != var_to_str(s.lore):
			bad.append("the save of %d lost something" % s.root)
	check(bad.is_empty(), "every one can be read, taken and finished", "\n       ".join(bad.slice(0, 5)))
	same(seen.size(), Errands.table()["errands"].size(), "all %d kinds came up by themselves: %s" % [Errands.table()["errands"].size(), seen])
	check(ends.size() >= 9, "and were decided in %d ways" % ends.size(), str(ends.keys()))


func check_quiet(ok: bool, bad: Array[String], what: String) -> void:
	if not ok:
		bad.append(what)


func _fight(s: GameSession, f: int, hold: bool = false) -> Dictionary:
	var five: Array[String] = []
	five.assign(s.heroes.slice(0, 5).map(func(h: HeroData) -> String: return h.hero_id))
	var out: Dictionary = s.start_expedition(f, five, five[0])
	if not out["ok"]:
		return out
	var saved: bool = false
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()
		if hold and s.raid.ticks == 40:
			s.raid.ctl.ce = 100.0
			s.hold_back(true)
		if not saved and s.raid.ticks == 300:
			saved = true
			var twin: CombatSimulator = GameSession.from_dict(str_to_var(var_to_str(s.to_dict()))).raid
			for i: int in 100:
				twin.tick()
				if s.raid.outcome == "":
					s.raid.tick()
			same(Rewatch.mark(twin) if twin.outcome == s.raid.outcome else "x", Rewatch.mark(s.raid), "a fight on Floor %d goes on the same after a save" % f)
	return s.finish_expedition()


func _fights() -> void:
	var s: GameSession = _account(7301, 5, 24)
	var r: Dictionary = _fight(s, 4)["report"]
	check(r["outcome"] == "clear" and r.has("lore"), "a floor that is won has something to say", str(r.get("lore")))
	check(Lore.told(s, Remnants.place(s.root, 4)["event"]), "and it is kept")
	var sim: CombatSimulator = Rewatch.open(s)
	Lore.please(s, Remnants.place(s.root, 4)["holder"], -6)
	sim = Rewatch.open(s)
	while sim.outcome == "" and sim.ticks < 9000:
		sim.tick()
	check(Rewatch.same(s, sim), "watched again it comes out the same, even when they have turned against you since")
	# Somebody to be let go, and somebody not to be
	var done: Array[bool] = [false, false]
	for i: int in 12:
		for goal: int in 2:
			if done[goal]:
				continue
			var t: GameSession = _account(7320 + i, 8, 26)
			var e: Dictionary = Annals.hidden(Lore.annals(t))[0]
			var q: Dictionary = Errands._new(["witness", "hunt"][goal], e["n"], 6, e["by"], e["p"])
			Errands._fill(t, q, DeterministicStream.derive(1, "ERRAND", 1))
			q["state"] = "open"
			Lore.list(t, "errands").append(q)
			t.lore["told"] = {str(e["n"]): {"day": 1, "by": e["by"]}}
			var got: Dictionary = _fight(t, 6, goal == 0)
			if got["ok"] and q["state"] in ["won", "done"]:
				done[goal] = true
	check(done[0], "somebody who was there can be let go alive and talks")
	check(done[1], "and somebody who did it can be found")


func _marks() -> void:
	var s: GameSession = _account(7400, 8, 20)
	var did: Dictionary = {}
	for id: String in MonsterFactory.elites():
		var own: Dictionary = MonsterFactory.elites()[id].get("does", {})
		if own.is_empty() or id.begins_with("side_") and did.size() > 40:
			continue
		var five: Array[String] = []
		five.assign(s.heroes.slice(0, 5).map(func(h: HeroData) -> String: return h.hero_id))
		s.raid = null
		for h: HeroData in s.heroes:
			h.fatigue = 0.0
			h.stress = 0.0
			h.persistent_injuries.clear()
		s._set_up_raid(1, s.heroes.slice(0, 5), five[0], "RAID", {}, "")
		var sim: CombatSimulator = s.raid
		var m: CombatUnit = sim._spawn("raider", Vector2(8, 5), id)
		m.max_hp *= 3.0
		m.hp = m.max_hp
		var pools: int = 0
		var stress: float = s.heroes[0].stress
		var low: float = 1.0
		for i: int in 1500:
			sim.tick()
			pools = maxi(pools, sim.bp.hazards.size())
			if m.dead or sim.outcome != "":
				break
			low = minf(low, m.ratio())
		if own.has("rise") and m.special_cd.has("risen") or own.has("burst") and (pools > 0 or sim.bp.hazards.size() > 0) or own.has("dread") and s.heroes.any(func(h: HeroData) -> bool: return h.stress > stress) \
				or own.has("first") and m.special_cd.has("begun") or own.has("mend") and m.special_cd.has("struck") or own.has("hold") and sim.living(0).any(func(u: CombatUnit) -> bool: return u.special_cd.has("chilled")) \
				or own.keys()[0] in ["thorns", "drink", "last", "call"]:
			did[id] = true
		else:
			did[id] = false
	s.raid = null
	check(not did.values().has(false), "%d marks do what they say in a fight" % did.size(), str(did.keys().filter(func(k: String) -> bool: return not did[k])))
	# The four that only change a number, by the number
	var sim: CombatSimulator = CombatSimulator.new()
	sim.bp = FloorBlueprint.new()
	var a: CombatUnit = CombatUnit.new()
	a.team = 1
	a.max_hp = 100.0
	a.hp = 50.0
	a.elite = "side_scholars"
	var h: CombatUnit = CombatUnit.new()
	h.max_hp = 100.0
	h.hp = 60.0
	h.style = "melee"
	Marks.hit(sim, a, h, 100.0)
	same(a.hp, 60.0, "drinks a quarter of what it did")
	a.elite = "made_gold"
	Marks.struck(sim, a, h, 50.0)
	same(h.hp, 50.0, "gives a fifth of a blow back")
	a.elite = "side_risen"
	a.hp = 20.0
	same(Marks.power(sim, a), 1.35, "hits harder when it is nearly down")
	var b: CombatUnit = CombatUnit.new()
	b.team = 1
	b.max_hp = 100.0
	b.hp = 100.0
	b.elite = "side_crown"
	sim.units.append(b)
	a.elite = ""
	same(Marks.power(sim, a), 1.12, "and one voice makes the others braver")


func _choices() -> void:
	var s: GameSession = _account(7500, 16)
	var a: Dictionary = Lore.annals(s)
	var t: Dictionary = Saga.of(s)["truth"]
	check(t["who"] == a["sides"][a["who"]]["name"] and t["liar"] == a["sides"][a["liar"]]["name"], "the long story is about the same people")
	s.saga["main"] = {"at": 5, "told": [], "who": s.heroes[0].hero_id, "open": {"goal": "climb", "who": s.heroes[0].hero_id, "other": s.heroes[1].hero_id, "day": 1, "have": 1, "need": 1, "floor": 5, "asked": true}}
	s._ask(Saga.asks(s))
	same(s.decision_choices().size(), 3, "it ends in three ways")
	for e: Dictionary in Annals.hidden(a):
		Lore.prove(s, e["n"])
	s._ask(Saga.asks(s))
	same(s.decision_choices().size(), 4, "and in a fourth for whoever can prove it")
	check(not Lore.unpaid(s), "somebody still pays the keepers")
	s.resolve_decision("c3")
	check(Lore.unpaid(s) and Keepers._aloud(s), "until everything has been said")


func _older() -> void:
	var s: GameSession = _account(7600, 6, 20)
	s.lived = false
	var d: Dictionary = s.to_dict()
	d.erase("lived")
	d.erase("lore")
	var old: GameSession = GameSession.from_dict(d)
	check(not old.lived and Lore.mood(old, 5).is_empty() and Lore.lines(old, 4).is_empty() and Errands.asks(old).is_empty(), "an account from before has no history put under it")
	same(var_to_str(old.floor_preview(4).enemy_squad_definitions), var_to_str(TowerGenerator.blueprint(old.root, 4, "Standard", true, "", true, {}, old.maps).enemy_squad_definitions.filter(func(w: Dictionary) -> bool: return not w["ambush"])), "and its floors are what they were")
	_fight(old, 4)
	check(old.lore.is_empty(), "also after a fight")
