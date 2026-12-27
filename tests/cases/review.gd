extends TestCase
## One check for each defect found in review, so none of them can come back.


func title() -> String:
	return "Defects found in review"


func run() -> void:
	_levies()
	_evacuation_pays_nothing()
	_dismissed()
	_relic_goes_to_the_friend()
	_no_late_reinforcements()
	_forecast()
	_orders()
	finished = true


func _levies() -> void:
	var s: GameSession = account(5, 4)
	s.citadel.gold = 500
	for h: HeroData in s.heroes:
		h.loyalty = 5.0
		h.stress = 0.0
	check(s.levy_available(), "a levy is offered when everyone left refuses to fight")
	var r: Dictionary = s.emergency_levy()
	check(r["ok"], "and it arrives")
	var before: int = s.heroes.size()
	var used: Dictionary = s.commit_synthesis(s.heroes[0].hero_id, (r["hero"] as HeroData).hero_id)
	check(not used["ok"] and s.heroes.size() == before, "a free levy cannot be fed to the Synthesis Pad")


func _evacuation_pays_nothing() -> void:
	var s: GameSession = raid(9, 3)
	for h: HeroData in s.heroes:
		h.level = 1
		h.experience = 0
	s.raid.tick()
	s.emergency_evacuate()
	while s.raid.outcome == "":
		s.raid.tick()
	var before: Dictionary = {}
	for h: HeroData in s.heroes:
		before[h.hero_id] = [h.level, h.experience]
	var rows: Array = s.finish_expedition()["report"]["rows"]
	var paid: int = 0
	for row: Dictionary in rows:
		paid += int(row["xp"])
	check(not rows.is_empty() and paid == 0, "leaving in the first second teaches nothing", "paid %d" % paid)
	check(s.decision.get("id", "") != "clean", "and it is not celebrated as a clean win")


func _dismissed() -> void:
	var s: GameSession = account(5, 5)
	var a: HeroData = s.heroes[1]
	var b: HeroData = s.heroes[4]
	check(s.bonds.feuding(a.hero_id, b.hero_id), "the second and fifth recruit arrive as enemies")
	check(s.notes.size() > 0, "and the log says so")
	s.dismiss(b.hero_id)
	check(s.bonds.feuds_of(a.hero_id).is_empty(), "a feud ends when one of the two is sent away")


func _relic_goes_to_the_friend() -> void:
	var s: GameSession = raid(12, 1)
	var dead: HeroData = s.heroes[0]
	var friend: HeroData = s.heroes[2]
	for h: HeroData in s.heroes:
		h.loyalty = 90.0
	friend.loyalty = 40.0
	for u: CombatUnit in s.raid.units:
		if u.hero == dead:
			s.raid._kill_hero(u, "a test")
		elif u.team == 1:
			u.dead = true
	s.raid.outcome = "clear"
	for d: Dictionary in s.raid.drops:
		d["taken"] = true
	var tied: bool = s.bonds.bonded_partners(dead.hero_id).has(friend.hero_id)
	s.finish_expedition()
	check(tied, "the first and third recruit are close")
	same(s.decision.get("friend", ""), friend.hero_id, "a dead hero's weapon is brought in by whoever was closest to them")


func _no_late_reinforcements() -> void:
	var s: GameSession = raid(3, 1)
	var sim: CombatSimulator = s.raid
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for u: CombatUnit in sim.units:
		if u.team == 1:
			u.dead = true
	sim.time = sim.bp.time_limit_sec + 5.0
	for i: int in 200:
		sim.tick()
	same(sim.outcome, "clear", "a fight won just before the time limit stays won")


func _forecast() -> void:
	for diff: String in MoebiusSummoner.DIFFICULTIES:
		var s: GameSession = account(21, 5, diff)
		var f: Dictionary = s.synthesis_forecast(s.heroes[0], s.heroes[1])
		var r: Dictionary = s.commit_synthesis(s.heroes[0].hero_id, s.heroes[1].hero_id)
		near(float(r["panic"]), float(f["panic"]), "%s: the panic forecast is what happens" % diff)


func _orders() -> void:
	var s: GameSession = raid(4, 1)
	var u: CombatUnit = s.raid.units[0]
	u.hero.loyalty = 20.0
	u.hero.composure = 80.0
	same(Psyche.judge_order(u.hero, 30.0, 0.0, false, false), Psyche.DISTRUSTS, "fear above loyalty means refusal, calm people say why")
	u.hero.composure = 20.0
	same(Psyche.judge_order(u.hero, 30.0, 0.0, false, false), Psyche.PANICKED, "and shaken ones panic")
	u.hero.loyalty = 90.0
	same(Psyche.judge_order(u.hero, 60.0, 0.0, false, false), "", "loyal but frightened people still obey")
	s.rally_flare(u.pos)
	s.raid.tick()
	var seen: bool = false
	for e: Dictionary in s.raid.events:
		seen = seen or e["t"] == "flare"
	check(seen, "what an order does reaches the screen")
	# Through the autoload, as the buttons do it
	var gs: Node = suite.root.get_node("GameState")
	var kept: Array = [gs.get("session"), gs.get("slot"), gs.get("autosave")]
	gs.set("session", s)
	gs.set("slot", "user://review_case.sav")
	gs.set("autosave", true)
	gs.set("paused", true)
	check(not (gs.call("issue_tactical_arrow", u.pos, u.pos + Vector2(3, 0)) as Dictionary)["ok"], "no orders while paused")
	gs.set("paused", false)
	s.raid.ctl.ce = 100.0
	gs.call("issue_tactical_arrow", u.pos, u.pos + Vector2(3, 0))
	var saved: Dictionary = IronmanSerializer.read("user://review_case.sav")
	near(float(saved["data"]["raid"]["ctl"]["ce"]), s.raid.ctl.ce, "an order is saved the moment it is given, so force-closing cannot undo it")
	IronmanSerializer.erase("user://review_case.sav")
	gs.set("session", kept[0])
	gs.set("slot", kept[1])
	gs.set("autosave", kept[2])
