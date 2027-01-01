extends TestCase


func title() -> String:
	return "Node 6: the fight, Command Energy and orders"


func run() -> void:
	_costs()
	_refusals()
	_flare()
	_evacuation()
	_death_and_gear()
	_skills()
	_determinism()
	_timer()
	finished = true


## Stands the squad in a known place, unafraid, and optionally removes the monsters.
static func stage(s: GameSession, clear_foes: bool = true) -> CombatSimulator:
	var sim: CombatSimulator = s.raid
	var i: int = 0
	for u: CombatUnit in sim.living(0):
		u.pos = Vector2(6.0 + i * 0.9, 6.0)
		u.last_pos = u.pos
		u.hero.personality_traits.assign(["Stoic"])
		u.hero.stress = 0.0
		u.hero.composure = 70.0
		u.hero.loyalty = 60.0
		u.hero.origin_memory = 0.0
		i += 1
	if clear_foes:
		for m: CombatUnit in sim.living(1):
			m.pos = Vector2(sim.bp.size.x - 1.0, 1.0)
			m.stagger = 9999.0
	return sim


func _costs() -> void:
	var s: GameSession = raid(61)
	var sim: CombatSimulator = stage(s)
	near(sim.ctl.ce, 100.0, "Command Energy starts at 100")
	check(sim.issue_tactical_arrow(Vector2(6, 6), Vector2(8, 8))["ok"], "an arrow is accepted")
	near(sim.ctl.ce, 75.0, "an arrow costs 25")
	check(s.rally_flare(Vector2(6, 6))["ok"], "a flare is accepted")
	near(sim.ctl.ce, 35.0, "a flare costs 40")
	sim.ctl.ce = 100.0
	check(not s.rally_flare(Vector2(6, 6))["ok"] and sim.ctl.ce == 100.0, "a second flare inside its cooldown is refused and free")
	near(sim.ctl.flare_cd, 15.0, "the flare cooldown is 15 seconds")
	sim.ctl.ce = 24.9
	check(not sim.issue_tactical_arrow(Vector2(6, 6), Vector2(8, 8))["ok"] and sim.ctl.ce == 24.9, "24.9 does not buy an arrow")

	var c: InterferenceController = InterferenceController.new()
	c.start_slowmo()
	near(c.ce, 95.0, "slow-mo costs 5 to start")
	for i: int in 20:
		c.tick_real(0.05)
	near(c.ce, 87.0, "and 8 for each real second", 0.001)
	near(c.tick_real(0.0), 0.25, "time runs at a quarter speed")
	c.stop_slowmo()
	near(c.tick_real(0.0), 1.0, "and at full speed again after")
	c.ce = 0.3
	c.slowmo = true
	c.tick_real(0.05)
	check(not c.slowmo and c.ce == 0.0, "slow-mo ends by itself when the energy is gone, so it cannot be used as a pause")
	c.ce = 99.99
	c.tick_real(5.0)
	near(c.ce, 100.0, "energy grows back, never past 100")
	var t0: float = sim.time
	sim.ctl.ce = 100.0
	sim.ctl.start_slowmo()
	for i: int in 20:
		sim.tick()
	near(sim.time - t0, 0.25, "one real second of slow-mo moves the fight a quarter of a second", 0.001)


func _refusals() -> void:
	var s: GameSession = raid(62, 3)
	var sim: CombatSimulator = stage(s)
	var u: CombatUnit = sim.living(0)[0]
	for other: CombatUnit in sim.living(0).slice(1):
		other.pos = Vector2(3.0, 14.0)
	var heard: Array[String] = []
	var ear: Callable = func(_h: HeroData, tag: String) -> void: heard.append(tag)
	EventBus.order_refused.connect(ear)
	var boss: CombatUnit = sim.the_boss()
	boss.pos = Vector2(16, 6)

	u.hero.loyalty = 5.0
	sim.ctl.ce = 100.0
	var r: Dictionary = sim.issue_tactical_arrow(u.pos, boss.pos)
	same(r["refused"].get(u.uid, ""), Psyche.DISTRUSTS, "little trust, sent at the boss: [Distrusts Master]")
	near(sim.ctl.ce, 75.0, "a refused order still costs its energy")
	sim.ctl.ce = 100.0
	r = sim.issue_tactical_arrow(u.pos, Vector2(3, 6))
	check((r["obeyed"] as Array).has(u.uid), "the same person will still walk away from danger")
	u.hero.loyalty = 100.0
	sim.ctl.ce = 100.0
	r = sim.issue_tactical_arrow(u.pos, boss.pos)
	check((r["obeyed"] as Array).has(u.uid), "someone who trusts you completely goes anyway")

	u.order_left = 0.0
	u.panic = 3.0
	sim.ctl.ce = 100.0
	r = sim.issue_tactical_arrow(u.pos, Vector2(3, 6))
	same(r["refused"].get(u.uid, ""), Psyche.PANICKED, "someone frozen in fear: [Panicked]")
	u.panic = 0.0
	u.fear = 85.0
	u.hero.loyalty = 40.0
	sim.ctl.ce = 100.0
	r = sim.issue_tactical_arrow(u.pos, Vector2(3, 6))
	same(r["refused"].get(u.uid, ""), Psyche.PANICKED, "fear far above loyalty refuses with [Panicked] too")
	u.fear = 0.0
	u.hero.loyalty = 90.0

	var friend: CombatUnit = sim.living(0)[1]
	s.bonds.ties.clear()
	s.bonds.bind(u.hero, friend.hero, "bonded", "test", "test")
	friend.pos = u.pos + Vector2(0, 1.5)
	friend.hp = friend.max_hp * 0.3
	sim.ctl.ce = 100.0
	r = sim.issue_tactical_arrow(u.pos - Vector2(0, 1.0), u.pos + Vector2(8, 0))
	same(r["refused"].get(u.uid, ""), Psyche.PROTECTING, "a wounded friend beside them: [Protecting Ally]")
	friend.hp = friend.max_hp
	sim.ctl.ce = 100.0
	r = sim.issue_tactical_arrow(u.pos - Vector2(0, 1.0), Vector2(6, 12))
	check((r["obeyed"] as Array).has(u.uid), "once the friend is safe, they go")
	EventBus.order_refused.disconnect(ear)
	check(heard.has(Psyche.PANICKED) and heard.has(Psyche.DISTRUSTS) and heard.has(Psyche.PROTECTING), "every refusal is announced with its reason")
	check(sim.timeline.filter(func(it: Dictionary) -> bool: return it["kind"] == "refusal").size() == heard.size(), "and goes into the debrief")

	var h: HeroData = s.heroes[0]
	h.personality_traits.assign(["Stoic"])
	h.loyalty = 95.0
	h.composure = 10.0
	same(Psyche.judge_order(h, 60.0, 80.0, false, false), "", "high loyalty, low composure: obeys while afraid")
	h.loyalty = 15.0
	h.composure = 95.0
	same(Psyche.judge_order(h, 5.0, 80.0, false, false), Psyche.DISTRUSTS, "low loyalty, high composure: calmly refuses")
	h.stress = 95.0
	h.composure = 10.0
	check(Psyche.fear(h, 0.3, 1, 10.0) >= 70.0, "high stress, low composure: panics")
	h.stress = 40.0
	var f0: float = Psyche.fear(h, 1.0, 0, 0.0)
	check(Psyche.fear(h, 0.3, 0, 0.0) > f0 and Psyche.fear(h, 1.0, 2, 0.0) > f0 and Psyche.fear(h, 1.0, 0, 20.0) > f0, "wounds, deaths and a boss nearby each add fear")


func _flare() -> void:
	var s: GameSession = raid(63)
	var sim: CombatSimulator = stage(s)
	var near_one: CombatUnit = sim.living(0)[0]
	var far_one: CombatUnit = sim.living(0)[1]
	near_one.pos = Vector2(10, 6)
	far_one.pos = Vector2(10, 10.1)
	near_one.panic = 4.0
	far_one.panic = 4.0
	var r: Dictionary = s.rally_flare(Vector2(10, 6))
	check(near_one.panic == 0.0 and int(r["freed"]) == 1, "a flare frees the panicked within 4 metres")
	check(far_one.panic == 4.0, "and not someone at 4.1 metres")
	near(near_one.flare, 6.0, "its shelter lasts 6 seconds")
	near_one.dodge = -1.0
	near_one.block = 0.0
	far_one.dodge = -1.0
	far_one.block = 0.0
	var m: CombatUnit = sim.living(1)[0]
	far_one.hero = near_one.hero
	far_one.armor = near_one.armor
	var a: float = near_one.hp
	var b: float = far_one.hp
	sim._hurt(near_one, 40.0, m, true)
	sim._hurt(far_one, 40.0, m, true)
	check(a - near_one.hp < (b - far_one.hp) * 0.8, "and inside it the same blow hurts less")


func _evacuation() -> void:
	var s: GameSession = raid(64)
	var sim: CombatSimulator = stage(s)
	var squad: Array[CombatUnit] = sim.living(0)
	var frozen: CombatUnit = squad[4]
	sim.ctl.ce = 100.0
	check(s.issue_tactical_arrow(squad[0].pos, Vector2(3, 3))["ok"] and s.rally_flare(Vector2(6, 6))["ok"], "orders first")
	frozen.panic = 99.0
	frozen.flees = false
	sim.ctl.ce = 0.0
	var back: CombatSimulator = CombatSimulator.from_dict(sim.to_dict(), sim.bp, _cast(s), s.bonds, s.difficulty)
	check(sim.ctl.can_retreat() and back.ctl.can_retreat(), "no order uses up the way home, saved or not")
	check(s.emergency_evacuate()["ok"], "with no Command Energy at all the portal opens")
	near(sim.ctl.portal_left, 4.0, "for four seconds")
	near(sim.ctl.ce, 0.0, "and costs none")
	back = CombatSimulator.from_dict(sim.to_dict(), sim.bp, _cast(s), s.bonds, s.difficulty)
	check(not back.ctl.can_retreat() and not s.emergency_evacuate()["ok"], "there is one a fight, and a save does not give it back")
	check(not sim.issue_tactical_arrow(squad[0].pos, Vector2(3, 3))["ok"], "after that nobody listens to arrows")
	var guard: int = 0
	while sim.outcome == "" and guard < 200:
		sim.tick()
		guard += 1
	near(guard * CombatSimulator.DT, 4.0, "it shuts after four seconds", 0.11)
	var out: int = 0
	for u: CombatUnit in squad:
		out += int(u.gone)
	check(sim.outcome == "evacuated" and out == 4 and frozen.dead, "four ran through; the one who froze is lost")
	var lost: String = frozen.hero.hero_id
	s.finish_expedition()
	check(s.hero(lost) == null and s.heroes.size() == 4 and s.memorial.fallen.size() == 1 and s.floors_cleared == 0, "left behind means gone, and the floor is not cleared")
	check(s.memorial.recovered.is_empty(), "their weapon stays on the other side")


func _cast(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	for h: HeroData in s.heroes:
		out[h.hero_id] = h
	return out


static func finish(s: GameSession) -> Dictionary:
	var guard: int = 0
	while s.raid.outcome == "" and guard < 30000:
		s.raid.tick()
		guard += 1
	return s.finish_expedition()["report"]


func _death_and_gear() -> void:
	# A death and a win: every weapon comes home
	var s: GameSession = raid(65)
	var sim: CombatSimulator = stage(s, false)
	for u: CombatUnit in sim.living(0).slice(1):
		u.max_hp = 9999.0
		u.hp = 9999.0
	var gone: HeroData = sim.living(0)[0].hero
	var heard: Array[String] = []
	var ear: Callable = func(h: HeroData, _f: int, by: String) -> void: heard.append(h.hero_id + by)
	EventBus.hero_died.connect(ear)
	sim._kill_hero(sim.living(0)[0], "Goblin")
	check(sim.living(0).size() == 4 and sim.living(0)[0].deaths_seen == 1, "a death is seen by the others")
	var r: Dictionary = finish(s)
	EventBus.hero_died.disconnect(ear)
	check(r["outcome"] == "clear" and s.hero(gone.hero_id) == null and not s.bonds.ties.any(func(t: Dictionary) -> bool: return t["a"] == gone.hero_id or t["b"] == gone.hero_id), "the dead leave the roster and every bond")
	check(heard == [gone.hero_id + "Goblin"], "it is announced once, with the killer")
	check((r["relics"] as Array).size() == 1 and r["relics"][0]["owner"] == gone.hero_name, "a won fight brings their weapon home")
	check(s.decision["id"] == "relic" and s.memorial.recovered.size() == 1, "and the Master must decide what it is for")
	var left: float = s.memorial.grief_factor()
	check(s.resolve_decision("enshrine")["ok"] and s.memorial.relics.size() == 1 and s.memorial.grief_factor() < left, "enshrining it lightens grief")

	# The same, but called out early: only what someone runs past is saved
	for close: bool in [true, false]:
		var e: GameSession = raid(66)
		var es: CombatSimulator = stage(e)
		var body: CombatUnit = es.living(0)[2]
		body.pos = Vector2(5.0, 6.0) if close else Vector2(20.0, 11.0)
		es._kill_hero(body, "Goblin")
		e.emergency_evacuate()
		var er: Dictionary = finish(e)
		check((er["relics"] as Array).size() == int(close), "evacuating past the body saves the weapon" if close else "leaving a body far behind loses it")

	# Nobody left
	var w: GameSession = raid(67)
	for u: CombatUnit in w.raid.living(0):
		w.raid._kill_hero(u, "Goblin")
	var wr: Dictionary = finish(w)
	check(wr["outcome"] == "wipe" and (wr["relics"] as Array).is_empty() and w.heroes.is_empty() and w.memorial.fallen.size() == 5, "a wipe loses all five and all their gear")
	w.citadel.gold = 0
	check(w.levy_available(), "and the levy is there the next morning")


func _skills() -> void:
	var s: GameSession = null
	var u: CombatUnit = null
	var h: HeroData = null
	var pts: Dictionary = {}
	var row: Dictionary = SkillFusionGraph.fusion_row("sword_shield_technique")
	var fused: Array[String] = []
	var ear: Callable = func(_h: HeroData, n: String) -> void: fused.append(n)
	var early: bool = false
	EventBus.skill_fused.connect(ear)
	for i: int in 80:                    # one blow in five is blocked, so some fights pass without one: take the first that has it
		s = raid(900 + i)
		u = null
		for c: CombatUnit in s.raid.living(0):
			if c.hero.weapon["kind"] == "sword":
				u = c
		if u == null:
			continue
		h = u.hero
		pts = h.skill_proficiencies.duplicate()
		h.artisan_lineage_hook = ""
		h.fused_skills.clear()
		h.skill_proficiencies["basic_swordsmanship"] = 180
		h.skill_proficiencies["basic_shield"] = 180
		h.feats["blocks"] = int(row["feat_count"]) - 1
		early = early or SkillFusionGraph.try_fuse(h) != ""
		u.max_hp = 99999.0
		u.hp = 99999.0
		h.stamina = 9000.0
		var guard: int = 0
		while int(h.feats["blocks"]) < int(row["feat_count"]) and s.raid.outcome == "" and guard < 6000:
			early = early or not fused.is_empty()
			s.raid.tick()
			guard += 1
		if int(h.feats["blocks"]) >= int(row["feat_count"]):
			break
	EventBus.skill_fused.disconnect(ear)
	check(not early, "one block short, nothing fuses")
	check(fused == ["Sword-Shield Technique"] and h.fused_skills.has("sword_shield_technique"), "the next block in the middle of the fight wakes Sword-Shield Technique")
	check(h.effect("counter_chance") > 0.0 and s.raid.timeline.any(func(it: Dictionary) -> bool: return it["kind"] == "fusion"), "it works at once, and the debrief will show it")
	check(int(h.skill_proficiencies["basic_swordsmanship"]) + int(h.skill_proficiencies["basic_shield"]) > 360 and pts.size() >= 2, "skills grow by being used, with no menu")
	var curve: bool = SkillFusionGraph.level_for(0) == 0 and SkillFusionGraph.level_for(11) == 0 and SkillFusionGraph.level_for(12) == 1 and SkillFusionGraph.level_for(180) == 5 and SkillFusionGraph.level_for(179) == 4
	check(curve and SkillFusionGraph.level_for(1000000) == 10, "the skill curve: 180 points for level 5, and it stops at 10")

	var e: GameSession = raid(68)
	var c: CombatUnit = stage(e).living(0)[0]
	c.hero.dormant_engraving = "iron_oath"
	c.hero.engraving_awake = false
	var woke: bool = false
	for i: int in 60:
		c.awaken_rolled = false
		c.hero.stress = 80.0
		c.hp = c.max_hp * 0.1
		e.raid._maybe_awaken(c)
		if c.hero.engraving_awake:
			woke = true
			break
	check(woke and c.ratio() > 0.1, "near death and under stress, a dormant Engraving can wake and pull them back")
	var b: HeroData = e.heroes[1]
	var power: float = e.raid.living(0)[1].power
	b.equipped_weapon_durability = 0.1
	e.raid._wear(e.raid.living(0)[1], 1.0)
	check(b.weapon_broken() and e.raid.living(0)[1].power < power * 0.6, "a weapon worn to nothing shatters, and its owner fights on much weaker")


func _determinism() -> void:
	for f: int in [1, 2, 3]:
		var a: GameSession = raid(690, f)
		var b: GameSession = raid(690, f)
		finish(a)
		finish(b)
		check(bytes(a) == bytes(b), "Floor %d: the same seed, squad and orders give the same fight, to the byte" % f)
	var x: GameSession = raid(690)
	var y: GameSession = raid(690)
	y.raid.issue_tactical_arrow(y.raid.living(0)[0].pos, Vector2(12, 2))
	finish(x)
	finish(y)
	check(bytes(x) != bytes(y), "and one different order changes it")


func _timer() -> void:
	var s: GameSession = raid(69)
	var sim: CombatSimulator = stage(s)
	for u: CombatUnit in sim.living(0):
		u.panic = 9999.0
		u.flees = false
	var foes: int = sim.living(1).size()
	sim.time = sim.bp.time_limit_sec - 0.2
	for i: int in 3:
		sim.tick()
	same(sim.living(1).size(), foes, "before the time limit nobody else comes")
	for i: int in 10:
		sim.tick()
	check(sim.living(1).size() > foes, "after it, reinforcements do")
	var inside: bool = true
	for root: int in 6:
		var g: GameSession = raid(1000 + root, 2)
		while g.raid.outcome == "":
			g.raid.tick()
			for u: CombatUnit in g.raid.units:
				inside = inside and is_finite(u.pos.x) and Rect2(Vector2.ZERO, g.raid.bp.size).grow(0.01).has_point(u.pos)
	check(inside, "over six fights at the Palisade nobody ever leaves the field")
