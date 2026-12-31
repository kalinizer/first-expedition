extends TestCase
## What somebody swears before going up: that there is a reason, that it helps and costs, and what keeping it or not leaves behind.


func title() -> String:
	return "Vows"


## Five people of whom the first has a reason for this one and nobody has a reason for anything else.
func _with(kind: String, seed_value: int = 5) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.floors_cleared = 3
	for h: HeroData in s.heroes:
		h.memories.clear()
		h.persistent_injuries.clear()
		h.personality_traits.assign(["Patient", "Quick Study"])
	var h: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	match kind:
		"stand":
			h.remember({"kind": "saved", "day": s.clock.day(), "floor": 2, "who": b.given_name(), "who_id": b.hero_id})
		"spare":
			h.personality_traits.assign(["Tender-Hearted", "Quick Study"])
		"dry":
			h.personality_traits.assign(["Vengeful", "Quick Study"])
			h.remember({"kind": "saw_die", "day": s.clock.day(), "floor": 4, "who": "Somebody", "who_id": "x"})
		"home":
			h.personality_traits.assign(["Stoic", "Quick Study"])
			h.remember({"kind": "saw_die", "day": s.clock.day(), "floor": 4, "who": "Somebody", "who_id": "x"})
	return s


func _sworn(kind: String, seed_value: int = 5) -> GameSession:
	var s: GameSession = _with(kind, seed_value)
	Vows.swear(s, Vows.reasons(s)[0])
	return s


func _up(kind: String, seed_value: int = 5, floor_num: int = 4) -> GameSession:
	var s: GameSession = _sworn(kind, seed_value)
	s.start_expedition(floor_num, ids(s), s.heroes[2].hero_id)
	return s


func _unit(sim: CombatSimulator, h: HeroData) -> CombatUnit:
	return sim.units.filter(func(u: CombatUnit) -> bool: return u.hero == h)[0]


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func run() -> void:
	for kind: String in Vows.table()["kinds"]:
		_one(kind)
	_rare()
	_stand()
	_spare()
	_dry()
	_home()
	_whole()
	finished = true


func _one(kind: String) -> void:
	var s: GameSession = _with(kind)
	var all: Array[Dictionary] = Vows.reasons(s)
	check(all.size() == 1 and all[0]["kind"] == kind and all[0]["who"] == s.heroes[0].hero_id and str(all[0]["why"]) != "", "%s: the one with a reason, and nobody else: %s" % [kind, all[0]["why"] if not all.is_empty() else "nobody"])
	Vows.swear(s, all[0])
	var h: HeroData = s.heroes[0]
	var said: String = Vows.line(s, h.hero_id) + str(s.notes[-1]["text"])
	check(not said.contains("{") and Vows.reasons(s).is_empty(), "%s: said in whole words, and one is enough for anybody" % kind)
	var with: Dictionary = Bearing.sway(s, h, ids(s), 4)
	var back: GameSession = _again(s)
	same(var_to_str(back.vows), var_to_str(s.vows), "%s: a save keeps it" % kind)
	var trust: float = back.heroes[0].loyalty
	check(back.ask_not_to_swear(h.hero_id)["ok"] and Vows.open(back).is_empty() and back.heroes[0].loyalty < trust, "%s: asked not to, they take it back, and mind a little" % kind)
	var without: Dictionary = Bearing.sway(back, back.heroes[0], ids(s), 4)
	check(float(with.get("power", 0.0)) > float(without.get("power", 0.0)) and (with["why"] as Array).size() == (without["why"] as Array).size() + 1, "%s: it makes them stronger, and the page says by what" % kind)
	h.loyalty = 20.0
	check(not s.ask_not_to_swear(h.hero_id)["ok"] and Vows.open(s).size() == 1, "%s: somebody who does not trust you does not take it back" % kind)
	h.loyalty = 60.0
	for kept: bool in [true, false]:
		var t: GameSession = _again(s)
		var who: HeroData = t.heroes[0]
		who.stress = 50.0
		var r: Dictionary = {"survivors": ids(t), "dead": []}
		Vows._over(t, Vows.open(t)[0], kept, "", r)
		check(Vows.open(t).is_empty() and (who.stress < 50.0) == kept and who.memories[-1]["kind"] == ("vow_kept" if kept else "vow_broken") and not (str(r["vow"]["text"]) + "".join(t.memory_lines(who.hero_id)) + "".join(Bearing.sway(t, who, [], 0)["why"])).contains("{"),
			"%s: %s, and it stays with them" % [kind, "kept" if kept else "broken"])


func _rare() -> void:
	var old: Dictionary = account(3, 3).to_dict()
	old.erase("vows")
	check(GameSession.from_dict(old).vows.is_empty(), "an old save has none")
	var s: GameSession = _with("spare")
	var days: Array[int] = []
	for i: int in 400:
		s.clock.hours += 24
		var had: int = Vows.open(s).size()
		Vows.dawn(s)
		if Vows.open(s).size() > had:
			days.append(s.clock.day())
	var gaps: Array = range(1, days.size()).map(func(i: int) -> int: return days[i] - days[i - 1])
	check(days.size() >= 4 and gaps.min() >= int(Vows.table()["again"]) and s.heroes[0].memories.is_empty(), "one person with a lasting reason swears %d times in 400 days, and nothing comes of a vow nobody could keep" % days.size())
	s = _sworn("stand")
	s._remove(s.heroes[1])
	Vows.dawn(s)
	check(Vows.open(s).is_empty(), "the friend it was for is gone: nobody has to stand by them")


func _stand() -> void:
	var s: GameSession = _up("stand")
	var sim: CombatSimulator = s.raid
	var u: CombatUnit = _unit(sim, s.heroes[0])
	var b: CombatUnit = _unit(sim, s.heroes[1])
	while sim.in_it(1).is_empty():
		sim.tick()
	var m: CombatUnit = sim.in_it(1)[0]
	u.pos = m.pos + Vector2(-1.2, 0)
	check(Vows.refuses(sim, u, u.pos + Vector2(-5, 0)) and not Vows.refuses(sim, u, u.pos + Vector2(0.4, 0)) and not Vows.refuses(sim, b, b.pos + Vector2(-5, 0)), "stand: no order leads them away, anybody else can still be sent")
	sim.ctl.ce = 100.0
	sim._open_portal(u.pos)
	u.pos = sim.ctl.portal
	b.pos = sim.ctl.portal + Vector2(2.0, 0)
	sim._tick_portal(0.05)
	var waited: bool = u.active()
	b.gone = true
	sim._tick_portal(0.05)
	check(waited and u.gone, "stand: through the portal only after their friend")
	s = _up("stand")
	sim = s.raid
	u = _unit(sim, s.heroes[0])
	_unit(sim, s.heroes[1]).dead = true
	check(not Vows.stands(sim, u), "stand: with the friend down it binds nobody any more")
	s = _sworn("stand")
	var four: Array[String] = ids(s)
	four.remove_at(1)
	s.start_expedition(4, four, four[1])
	check(not s.raid.mind.has("vows") and Vows.open(s).size() == 1, "stand: without the friend it does not count, and stays open")


func _spare() -> void:
	for own: bool in [true, false]:
		var s: GameSession = _up("spare")
		var sim: CombatSimulator = s.raid
		while sim.in_it(1).size() < 2:
			sim.tick()
		var u: CombatUnit = _unit(sim, s.heroes[0])
		var m: CombatUnit = sim.in_it(1)[0]
		WarBand._go(sim, m)
		u.pos = m.pos + Vector2(-2, 0)
		if own:
			check(not Mercy.foes(sim, u).has(m) and Mercy.spares(sim, m, u), "spare: they leave alone whoever runs")
		else:
			sim._kill_monster(m, _unit(sim, s.heroes[1]))
			check(str(sim.mind["vows"][0]["broke"]) == "killed" and sim.timeline[-1]["kind"] == "vow" or sim.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "vow"), "spare: somebody else cuts one down in front of them, and it is broken")
		var back: GameSession = _again(s)
		for t: GameSession in [s, back]:
			t.raid.outcome = "evacuated"
			for a: CombatUnit in t.raid.in_it(0):
				a.gone = true
			t.finish_expedition()
			check(bool(t.report["vow"]["kept"]) == own, "spare: %s" % ("kept" if own else "broken, also after a save in between"))


func _dry() -> void:
	var s: GameSession = _up("dry")
	var sim: CombatSimulator = s.raid
	for u: CombatUnit in sim.in_it(0):
		u.hp = u.max_hp * 0.5
	var u: CombatUnit = _unit(sim, s.heroes[0])
	sim.apply_shop("healing_draught", u.pos)
	check(is_equal_approx(u.ratio(), 0.5) and sim.in_it(0).any(func(a: CombatUnit) -> bool: return a.ratio() > 0.5), "dry: a draught does nothing for them and something for the others")
	s = _sworn("dry")
	s.citadel.stock["calming_potion"] = 1
	s.heroes[0].stress = 60.0
	check(not s.use_item(s.heroes[0].hero_id, "calming_potion")["ok"] and int(s.citadel.stock["calming_potion"]) == 1, "dry: at home neither")
	for f: Array in [[4, "clear", false], [4, "evacuated", true], [2, "clear", true]]:
		var t: GameSession = _sworn("dry")
		t.start_expedition(f[0], ids(t), t.heroes[2].hero_id)
		t.raid.outcome = f[1]
		Vows.after(t, {"floor": f[0], "outcome": f[1], "survivors": ids(t), "dead": []})
		same(Vows.open(t).size() == 1, f[2], "dry: Floor %d %s, and it is %s" % [f[0], f[1], "still open" if f[2] else "over"])
	s.clock.hours += 24 * int(Vows.row("dry")["days"])
	Vows.dawn(s)
	check(Vows.open(s).is_empty() and s.heroes[0].memories[-1]["kind"] == "vow_broken", "dry: too long, and it is broken")


func _home() -> void:
	for dead: bool in [false, true]:
		var s: GameSession = _up("home")
		check((_unit(s.raid, s.heroes[0]).sway["guard"] as Array).size() == 4, "home: they step in for all four")
		if dead:
			s.raid._kill_hero(_unit(s.raid, s.heroes[3]), "goblin")
		s.raid.taken = {}
		s.raid.outcome = "evacuated"
		for u: CombatUnit in s.raid.in_it(0):
			u.gone = true
		s.finish_expedition()
		check(bool(s.report["vow"]["kept"]) != dead, "home: %s" % ("one is missing, and it is broken" if dead else "everybody is back, and it is kept"))


## Whole fights with every kind: they end, and a save in the middle and the recording end the same way.
func _whole() -> void:
	var bad: Array[String] = []
	for n: int in 8:
		var kind: String = ["stand", "spare", "dry", "home"][n % 4]
		var s: GameSession = _up(kind, 70 + n, 2 + n % 3)
		var back: GameSession = null
		for i: int in FightRecord.LONGEST:
			if i == 500 and n < 4:
				s.raid.ctl.ce = 100.0
				s.emergency_evacuate()
			s.raid.tick()
			if back != null:
				back.raid.tick()
			elif i == 300:
				back = _again(s)
				back.raid.ctl.ce = s.raid.ctl.ce
			if back != null and i == 499 and n < 4 and s.raid.outcome == "":
				back.raid.ctl.ce = 100.0
				back.emergency_evacuate()
			if s.raid.outcome != "":
				break
		if s.raid.outcome == "":
			bad.append("%s %d has no end" % [kind, n])
			continue
		if back != null and Rewatch.mark(back.raid) != Rewatch.mark(s.raid):
			bad.append("%s %d ends otherwise after a save" % [kind, n])
		s.finish_expedition()
		var again: CombatSimulator = Rewatch.open(s)
		while again != null and again.outcome == "" and again.ticks < FightRecord.LONGEST:
			again.tick()
		if again == null or not Rewatch.same(s, again):
			bad.append("%s %d is another fight when watched again" % [kind, n])
	check(bad.is_empty(), "eight whole fights end, and the same after a save and when watched again", str(bad))
