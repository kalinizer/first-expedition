extends TestCase
## The order to hold back.


func title() -> String:
	return "Holding back"


func fight(seed_value: int, floor_num: int, listening: bool = true) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.floors_cleared = maxi(3, floor_num)
	for h: HeroData in s.heroes:
		raise_to(h, 10)
		if listening:
			h.personality_traits.assign(["Stoic"])
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	return s


func finish(s: GameSession) -> void:
	while s.raid.outcome == "" and s.raid.ticks < 9000:
		s.raid.tick()


func run() -> void:
	var s: GameSession = fight(6100, 2)
	var sim: CombatSimulator = s.raid
	var before: float = sim.ctl.ce
	check(s.hold_back(true)["ok"] and Mercy.on(sim), "the order is heard")
	same(sim.ctl.ce, before - float(Mercy.rules()["energy"]), "and costs energy")
	check(s.hold_back(true)["ok"] and sim.ctl.ce == before - float(Mercy.rules()["energy"]), "said twice it costs once")
	finish(s)
	same(sim.outcome, "clear", "the floor can be won that way")
	same(sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 1 and u.dead).size(), 0, "nobody of theirs died")
	var n: int = Mercy.spared(sim)
	check(n >= 5, "they were let go (%d)" % n)
	var r: Dictionary = s.finish_expedition()["report"]
	same([r["spared"], s.spared.get("2", 0)], [n, n], "home counts them")
	check(int(r["gains"].get("gold", 0)) > 0, "and is paid the same way")
	same(GameSession.from_dict(s.to_dict()).spared, s.spared, "a save remembers them")
	# the next time on that floor
	if s.decision.size() > 0:
		s.decision = {}
	var words: Array[String] = []
	for i: int in 24:
		var t: GameSession = account(6200 + i, 5)
		calm(t)
		t.floors_cleared = 3
		t.spared["2"] = 9
		t.start_expedition(2, ids(t), t.heroes[0].hero_id)
		words.append(t.raid.mercy["word"])
		check(not t.spared.has("2"), "it is remembered once") if i == 0 else null
	check(words.has("warned") and words.has("grudge"), "some do a good turn, some come back")
	_bands()
	# somebody who does not listen
	var c: GameSession = fight(6101, 2)
	c.raid.living(0)[0].hero.personality_traits.assign(["Vengeful"])
	var told: Dictionary = c.hold_back(true)
	check(str(told["line"]).contains(c.raid.living(0)[0].label), "the order says who will not listen")
	same([Mercy.blow(c.raid, c.raid.living(0)[0]), Mercy.blow(c.raid, c.raid.living(0)[1])], [1.0, float(Mercy.rules()["blow"])], "and they hit as hard as ever")
	# a chieftain never gives up
	var b: GameSession = fight(6102, 3)
	b.hold_back(true)
	var boss: CombatUnit = b.raid.the_boss()
	check(not Mercy.spares(b.raid, boss, b.raid.living(0)[0]), "a boss is not let go")
	boss.hp = boss.max_hp * 0.1
	Mercy.tick(b.raid)
	check(boss.active() and not boss.special_cd.has("leaving"), "and does not give up")
	check(not b.raid.mercy.is_empty() and GameSession.from_dict(b.to_dict()).raid.mercy == b.raid.mercy, "a save in the middle keeps the order")
	b.raid.ctl.ce = 3.0
	check(not b.hold_back(false)["ok"], "without energy nobody hears it")
	finished = true


func _bands() -> void:
	var s: GameSession = fight(6103, 2)
	var sim: CombatSimulator = s.raid
	var band: Array = sim.bp.enemy_squad_definitions[-1]["units"]
	sim.next_wave = sim.bp.enemy_squad_definitions.size() - 1
	sim.mercy = {}
	same(Mercy.who_comes(sim, band).size(), band.size(), "nobody let go, nothing changes")
	sim.mercy = {"word": "warned"}
	same(Mercy.who_comes(sim, band).size(), band.size() - 1, "one fewer after a good word")
	sim.mercy = {"word": "grudge"}
	same(Mercy.who_comes(sim, band).size(), band.size() + 1, "one more after a bad one")
