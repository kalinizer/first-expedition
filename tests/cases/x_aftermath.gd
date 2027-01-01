extends TestCase
## What a fight says about itself afterwards: why somebody fell, what decided it, which warnings got no answer, which
## order came too late. Also the prize at the door and the feedback file. See core/combat/Aftermath.gd.


func title() -> String:
	return "A fight explains itself"


func run() -> void:
	_why()
	_late()
	_marked()
	_decided()
	_missed()
	_reading_only()
	_saved_and_old()
	_prize()
	_feedback()
	finished = true


## A fight a few steps in, and somebody of ours with an enemy beside them.
func _fight(seed_value: int = 5) -> CombatSimulator:
	var sim: CombatSimulator = raid(seed_value).raid
	for i: int in 20:
		sim.tick()
	return sim


func _kill(sim: CombatSimulator, u: CombatUnit) -> Dictionary:
	var foe: CombatUnit = sim.living(1)[0]
	sim._kill_hero(u, foe.label, foe.uid)
	return sim.timeline.back()


func _say(key: String, words: Dictionary = {}) -> String:
	return str(Aftermath.rules()["save"][key]).format(words)


func _why() -> void:
	var sim: CombatSimulator = _fight()
	var u: CombatUnit = sim.living(0)[0]
	u.last_was = 1.0
	u.last_part = "head"
	var d: Dictionary = _kill(sim, u)
	check(str(d["hit"]).contains(u.label), "the line names them", d["hit"])
	same(d["save"], _say("one_blow"), "from nearly whole, and nothing is claimed that could have saved them")
	var told: Array = sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "hero_die")
	check(told.size() == 1 and str(told[0]["why"]).contains(str(d["save"])) and int(told[0]["by"]) >= 0, "the screen hears it at once, with who did it", str(told))

	sim = _fight()
	u = sim.living(0)[0]
	u.hp = u.max_hp * 0.2
	Aftermath.watch(sim)
	sim.time += 6.0
	same(_kill(sim, u)["save"], _say("no_order", {"n": 6}), "badly hurt for a while and no order: said so, with the seconds")

	sim = _fight()
	u = sim.living(0)[0]
	u.hp = u.max_hp * 0.2
	sim.ctl.ce = 0.0
	Aftermath.watch(sim)
	sim.time += 6.0
	var save: String = _kill(sim, u)["save"]
	check(save != _say("no_order", {"n": 6}), "with no energy for an order, none is held against anybody", save)

	sim = _fight()
	u = sim.living(0)[0]
	u.hp = u.max_hp * 0.2
	Aftermath.watch(sim)
	sim.record["orders"] = [{"at": sim.time + 1.0, "what": "arrow", "uids": [], "refused": [u.uid]}]
	sim.time += 6.0
	same(_kill(sim, u)["save"], _say("refused", {"n": 6}), "told and would not go")

	sim = _fight()
	u = sim.living(0)[0]
	u.hp = u.max_hp * 0.2
	Aftermath.watch(sim)
	sim.emergency_evacuate()
	sim.time += 6.0
	save = _kill(sim, u)["save"]
	check(save != _say("no_order", {"n": 6}), "the way home is an order to everybody", save)

	sim = _fight()
	u = sim.living(0)[0]
	u.last_was = 0.5
	same(_kill(sim, u)["save"], _say("nothing"), "and when the record holds nothing, it says so")


func _late() -> void:
	var sim: CombatSimulator = _fight()
	var u: CombatUnit = sim.living(0)[0]
	for o: CombatUnit in sim.living(0):
		if o != u:
			o.pos = u.pos + Vector2(8, 0)
	var at: Vector2 = u.pos
	sim.issue_tactical_arrow(at, at + Vector2(1, 0))
	same(_kill(sim, u)["save"], _say("late"), "ordered a moment before: the order came too late")

	sim = _fight()
	u = sim.living(0)[0]
	for o: CombatUnit in sim.living(0):
		if o != u:
			o.pos = u.pos + Vector2(8, 0)
	at = u.pos
	_kill(sim, u)
	sim.ctl.ce = InterferenceController.MAX_CE
	var r: Dictionary = sim.issue_tactical_arrow(at, at + Vector2(1, 0))
	same(r.get("late"), u.label, "an arrow from where they lie is too late for them")
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "late" and str(e["line"]).contains(u.label)), "and the screen hears it")
	same(sim.rally_flare(at).get("late"), u.label, "a flare on them too")
	sim.time += 10.0
	sim.ctl.ce = InterferenceController.MAX_CE
	same(sim.issue_tactical_arrow(at, at + Vector2(1, 0)).get("late"), "", "much later it is only an order")


func _marked() -> void:
	var sim: CombatSimulator = _fight()
	var foe: CombatUnit = sim.living(1)[0]
	var u: CombatUnit = sim.living(0)[0]
	u.hp = 1.0
	sim._telegraph({"uid": foe.uid, "shape": "circle", "at": u.pos, "radius": 1.5, "left": 1.4, "total": 1.4, "power": 4.0}, sim.living(0))
	var t: Dictionary = sim.telegraphs.back()
	check((t["under"] as Array).has(u.uid), "it is written down who could have been ordered out from under it")
	t["left"] = 0.01
	t["again"] = true
	sim._tick_telegraphs(0.05)
	var deaths: Array = sim.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "death" and e["hero"] == u.hero.hero_id)
	check(deaths.size() == 1, "the blow kills", str(deaths.size()))
	if deaths.size() == 1:
		same(deaths[0]["save"], _say("marked", {"n": "1.4"}), "a blow that was marked and not answered is said to be")


func _decided() -> void:
	var sim: CombatSimulator = _fight()
	var ours: Array[CombatUnit] = sim.living(0)
	for u: CombatUnit in ours:
		u.damage_dealt = 10.0
	ours[1].damage_dealt = 60.0
	sim.outcome = "clear"
	var line: String = Aftermath.decided(sim)
	check(line.begins_with(ours[1].label) and line.contains("60%"), "who did most of it, from the real figures", line)
	for u: CombatUnit in ours:
		u.damage_dealt = 20.0
	check(Aftermath.decided(sim).contains("20%"), "and when nobody carried it, that")
	_kill(sim, ours[0])
	sim.record["harm"] = {"Goblin": 70.0, "Warg": 30.0}
	line = Aftermath.decided(sim)
	check(line.contains("Goblin") and line.contains("70%"), "after a death, what hurt most", line)


func _missed() -> void:
	var sim: CombatSimulator = _fight()
	var u: CombatUnit = sim.living(0)[0]
	sim._warn("low", {"name": u.label, "uid": u.uid})
	sim._warn("dead")
	same((sim.record["warnings"] as Array).size(), 2, "what the fairy calls out is written down")
	same(Aftermath.missed(sim).size(), 2, "unanswered, both are listed")
	sim.record["orders"] = [{"at": sim.time + 1.0, "what": "arrow", "uids": [u.uid], "refused": []}]
	var rows: Array[Dictionary] = Aftermath.missed(sim)
	check(rows.size() == 1 and str(rows[0]["line"]).begins_with("Two down"), "an arrow to them answers the one about them, not the one about the way home", str(rows))
	sim.record["orders"] = [{"at": sim.time + 1.0, "what": "evac", "uids": [], "refused": []}]
	same(Aftermath.missed(sim).size(), 0, "the way home answers both")
	sim.record["orders"] = []
	sim.time += 3.0
	_kill(sim, u)
	rows = Aftermath.missed(sim)
	check(str(rows[0]["line"]).ends_with("%s fell 3 s later." % u.label), "what followed is said", str(rows))
	sim.units.erase(u)                   # dragged off alive, see Taken
	same(Aftermath.missed(sim).size(), rows.size(), "somebody no longer on the field's list does not break the report")


## The record is written and never read by the fight: with it torn out after every step the fight comes out the same.
func _reading_only() -> void:
	var marks: Array = []
	for torn: bool in [false, true]:
		var s: GameSession = raid(11, 3)
		var sim: CombatSimulator = s.raid
		var bot: TestBot = TestBot.new(s)
		while sim.outcome == "" and sim.ticks < 6000:
			sim.tick()
			if sim.ticks % 6 == 0:
				bot._command(sim)
			if torn:
				sim.record = {}
		marks.append([sim.outcome, sim.ticks, Rewatch.mark(sim), sim.rng.state, sim.minds.state])
	same(marks[1], marks[0], "the same end, the same places and the same luck")


func _saved_and_old() -> void:
	var sim: CombatSimulator = _fight()
	sim._warn("dead")
	var d: Dictionary = sim.to_dict()
	var again: CombatSimulator = CombatSimulator.from_dict(d.duplicate(true), sim.bp, _heroes(sim), sim.bonds, sim.difficulty)
	again._warn("dead")
	same((again.record["warnings"] as Array).size(), 1, "after a reload the fairy does not call the same thing again at once")
	var back: CombatSimulator = CombatSimulator.from_dict(d.duplicate(true), sim.bp, _heroes(sim), sim.bonds, sim.difficulty)
	same(back.record, sim.record, "a fight saved half way keeps its record")
	d.erase("record")
	back = CombatSimulator.from_dict(d, sim.bp, _heroes(sim), sim.bonds, sim.difficulty)
	same(back.record, {}, "and one saved before there was any still loads")
	back.tick()


func _heroes(sim: CombatSimulator) -> Dictionary:
	var out: Dictionary = {}
	for u: CombatUnit in sim.units:
		if u.hero != null:
			out[u.hero.hero_id] = u.hero
	return out


func _prize() -> void:
	var s: GameSession = account(5)
	s.floors_cleared = 4
	var at_five: Array[String] = Prize.once(s, 5)
	var star: int = int(StarRoad.table()["writs"]["5"])
	check(at_five.any(func(l: String) -> bool: return l.contains("writ") and l.contains(str(star))), "the writ on Floor 5 is seen at the door", str(at_five))
	s.floors_cleared = 5
	check(Prize.once(s, 5).is_empty(), "and not promised again once it is taken")
	check(Prize.once(s, 7).is_empty(), "a floor with nothing extra says nothing")


func _feedback() -> void:
	var s: GameSession = raid(5)
	var at: Vector2 = s.raid.living(0)[0].pos
	s.rally_flare(at)
	s.raid.tick()
	var text: String = Report.feedback(s, "  The door would not open. ")
	check(text.contains("build " + Report.build()) and text.contains("seed %d" % s.root) and text.contains("floor 1"), "build, seed and floor", text)
	check(text.contains("flare") and text.contains("The door would not open."), "the orders of the fight and what was written", text)
	var named: bool = s.heroes.any(func(h: HeroData) -> bool: return text.contains(h.hero_name))
	check(not named, "nobody of the account is named")
	check(Report.feedback(null, "x").contains("x"), "on the title screen too")
	var path: String = Report.save_feedback(s, "saved")
	check(path != "" and FileAccess.get_file_as_string(path).contains("saved"), "it is a file on the device", path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
