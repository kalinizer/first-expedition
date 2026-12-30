extends TestCase
## Doors beside the stairs: which day has which, once each, what they ask, what they pay, and what the places are to people.


func title() -> String:
	return "Side doors: the week, their rules, their pay, and whose place it is"


func run() -> void:
	_week()
	_ground()
	_worth()
	_deep()
	_once()
	_short_clock()
	_fire()
	_ambushes()
	_paid()
	_lost()
	_whose_place()
	_found()
	_died_there()
	_saved()
	_spoken()
	finished = true


## Five people, some floors behind them, on a day when this door is open.
static func ready(seed_value: int, id: String, depth: int = 4) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.decision = {}
	s.floors_cleared = depth
	for h: HeroData in s.heroes:
		raise_to(h, 25)
		h.trauma = ""
		h.profession = "Weaver"
	while not SideDoors.on_day(SideDoors.day(s)).has(id):
		s.clock.hours += 24
	return s


static func through(s: GameSession, id: String) -> Dictionary:
	return s.start_expedition(SideDoors.number(s, id), ids(s), s.heroes[0].hero_id)


## The fight is over, this way.
static func ends(s: GameSession, how: String) -> Dictionary:
	s.raid.outcome = how
	return s.finish_expedition()["report"]


static func rows() -> Dictionary:
	return SideDoors.table()["doors"]


func _week() -> void:
	same((SideDoors.table()["week"] as Array).size(), 7, "seven days")
	var times: Dictionary = {}
	for d: int in range(1, 8):
		var those: Array[String] = SideDoors.on_day(d)
		check(those.size() in [1, 2], "one or two doors on day %d" % d)
		same(SideDoors.on_day(d + 7), those, "and the same a week later")
		for id: String in those:
			check(rows().has(id), "%s exists" % id)
			times[id] = int(times.get(id, 0)) + 1
	same(times.size(), rows().size(), "every door has a day")
	var numbers: Dictionary = {}
	for id: String in rows():
		numbers[int(rows()[id]["n"])] = id
	same(numbers.size(), rows().size(), "and a number of its own")
	var s: GameSession = account(11)
	s.clock.hours = 24 + 3
	same([s.clock.day(), SideDoors.day(s)], [2, 1], "a door stays open past midnight, until dawn")
	s.clock.hours = 24 + 6
	same(SideDoors.day(s), 2, "and at dawn there are others")
	s.floors_cleared = 1
	check(SideDoors.open(s).is_empty(), "nobody sees them before Floor 2 is cleared")
	s.floors_cleared = 2
	same(SideDoors.open(s), SideDoors.on_day(2), "then they are there")
	s.notes.clear()
	SideDoors.morning(s)
	check(s.notes.size() == 1 and str(s.notes[0]["text"]).contains("Counting House") and str(s.notes[0]["text"]).contains("gold"), "one line in the morning says which, and for what", str(s.notes))


func _ground() -> void:
	for id: String in rows():
		var f: int = int(rows()[id]["n"]) * 100 + 5
		var bp: FloorBlueprint = TowerGenerator.blueprint(31, f, "Standard")
		same([bp.floor_name, bp.mission_mode, bp.patrol], [rows()[id]["name"], rows()[id]["mode"], false], "%s is a place" % id)
		same(var_to_bytes(bp.enemy_squad_definitions), var_to_bytes(TowerGenerator.blueprint(31, f, "Standard").enemy_squad_definitions), "always the same one for an account")
		check(ArenaLooks.look_for(bp).has("builder"), "and it can be drawn")
		check(TowerGenerator.blueprint(31, f + 3, "Standard").might > bp.might, "%s is harder for those who have climbed further" % id)
	var floors: Array = []
	for f: int in [1, 2, 7]:
		floors.append(var_to_bytes(TowerGenerator.blueprint(31, f, "Standard").enemy_squad_definitions))
	same(TowerGenerator.blueprint(31, 999, "Standard"), null, "a number without a door is nowhere")
	same([TowerGenerator.blueprint(31, 100, "Standard"), TowerGenerator.blueprint(31, 160, "Standard")], [null, null], "nor is a door to a depth no floor has")
	same(floors[1], var_to_bytes(TowerGenerator.blueprint(31, 2, "Standard").enemy_squad_definitions), "the floors are as they were")
	same([SideDoors.name_of(4), SideDoors.name_of(604), SideDoors.place_of(604), SideDoors.place_of(4)], ["Floor 4", "The Cistern", 600, 4], "a door has a name where a floor has a number")
	near(MonsterFactory.create("goblin", 0, Vector2.ZERO, 604, "Standard", TowerGenerator.blueprint(31, 4, "Standard")).max_hp,
		MonsterFactory.create("goblin", 0, Vector2.ZERO, 4, "Standard", TowerGenerator.blueprint(31, 4, "Standard")).max_hp, "and its number makes nobody stronger", 0.01)


## A door beats a patrol at its one thing, and never the next new floor at anything.
func _worth() -> void:
	var t: Dictionary = Tables.table("floors_1_20")
	for depth: int in range(2, 10):
		var next: Dictionary = t["floors"][str(depth + 1)]["reward"]
		var here: Dictionary = t["floors"][str(depth)]["reward"]
		for id: String in rows():
			var r: Dictionary = SideDoors.reward(int(rows()[id]["n"]) * 100 + depth)
			check(int(r["gold"]) < int(next["gold"]) and int(r["xp"]) < int(next["xp"]) and int(r["gems"]) == 0, "%s at depth %d pays less than the next floor" % [id, depth])
			if t["floors"][str(depth)]["mode"] != "Boss":
				check(id == "counting" or float(r["gold"]) < float(here["gold"]) * float(t["patrol"]["gold"]), "and only the Counting House beats a patrol's gold")
				check(id == "drill" or float(r["xp"]) < float(here["xp"]) * float(t["patrol"]["xp"]), "only the Drill Square its experience")


func _deep() -> void:
	var s: GameSession = ready(23, "ring", 8)
	same(SideDoors.depth(s), 8, "a door goes as deep as the highest floor cleared")
	for h: HeroData in s.heroes:
		h.level = 11
	same([SideDoors.depth(s), TowerGenerator.blueprint(s.root, SideDoors.number(s, "ring"), "Standard").level], [4, 10], "but no deeper than the people here are ready for")
	for h: HeroData in s.heroes.slice(1):
		h.level = 1
	same(SideDoors.depth(s), 2, "after a disaster it is the shallowest")


func _once() -> void:
	var s: GameSession = ready(12, "drill")
	check(not s.start_expedition(SideDoors.number(s, "ring"), ids(s), "")["ok"], "a door that is shut today is shut")
	check(not s.start_expedition(SideDoors.number(s, "drill") - 1, ids(s), "")["ok"], "nobody picks an easier one")
	check(not s.start_expedition(999, ids(s), "")["ok"], "nor one that is not there")
	check(through(s, "drill")["ok"], "today's opens")
	ends(s, "evacuated")
	s.decision = {}
	check(SideDoors.used(s, "drill") and not through(s, "drill")["ok"], "once, however it went")
	same(s.patrols_today, 0, "it is not one of the day's patrols")
	same(s.patrol_percent(), 100, "and takes nothing from them")
	s.clock.hours += 24 * 7
	check(through(s, "drill")["ok"], "a week later it opens again")
	var early: GameSession = ready(13, "drill", 1)
	check(not through(early, "drill")["ok"], "and not at all before Floor 2")


func _short_clock() -> void:
	var s: GameSession = ready(14, "counting")
	through(s, "counting")
	var sim: CombatSimulator = s.raid
	while sim.outcome == "" and sim.ticks < 4000:
		sim.tick()
		for u: CombatUnit in sim.living(0):
			u.hp = u.max_hp
		for m: CombatUnit in sim.living(1):
			m.hp = m.max_hp if m.uid % 2 == 0 else 0.0
			m.dead = m.uid % 2 != 0
	near(sim.time, 75.0, "the Counting House shuts after 75 seconds", 0.2)
	same(sim.outcome, "clear", "and that is the end of it, whoever is left")
	var share: float = s._share_slain()
	check(share > 0.2 and share < 0.8, "some of them got away", "%.2f" % share)
	var full: int = int(sim.bp.reward["gold"])
	var before: int = s.citadel.gold
	var r: Dictionary = s.finish_expedition()["report"]
	near(float(r["gains"]["gold"]), full * share, "it pays for those who did not", 1.0)
	check(s.citadel.gold >= before + int(r["gains"]["gold"]) - s.daily_upkeep(), "in gold")
	check(str(r["mission_line"]).contains("%d%%" % roundi(share * 100.0)), "and says how many", r["mission_line"])


func _fire() -> void:
	var s: GameSession = ready(15, "foundry")
	through(s, "foundry")
	var sim: CombatSimulator = s.raid
	check(sim.bp.hazards.size() == 4, "four patches of fire")
	var z: Dictionary = sim.bp.hazards[1]
	var u: CombatUnit = sim.unit(0)
	var m: CombatUnit = sim.living(1)[0]
	for o: CombatUnit in sim.units:
		if o.team == 0 and o != u:
			o.stagger = 99.0
			o.pos = Vector2(1.5, 1.5)
		elif o.team == 1:
			o.stagger = 99.0
			o.pos = Vector2(28.0, 2.0)
	m.pos = z["pos"]
	var had: float = m.hp
	for i: int in 20:
		sim.tick()
	near(had - m.hp, m.max_hp * 0.05, "a goblin in it burns", m.max_hp * 0.01)
	for i: int in 600:
		sim._tick_hazards(0.05)
	check(m.hp > 0.0 and not m.dead, "but somebody has to finish it")
	# from one side of a patch to the other
	u.pos = (z["pos"] as Vector2) + Vector2(-4.0, 0.1)
	var goal: Vector2 = (z["pos"] as Vector2) + Vector2(4.0, 0.0)
	var touched: bool = false
	for i: int in 200:
		sim._walk(u, goal, 0.05, 1.0)
		touched = touched or not sim.burning(u.pos).is_empty()
	check(u.pos.distance_to(goal) < 0.5 and not touched, "people walk round it", "%s" % u.pos)
	u.pos = (z["pos"] as Vector2) + Vector2(0.3, 0.0)
	for i: int in 40:
		if not sim._off_the_fire(u, 0.05):
			break
	check(sim.burning(u.pos).is_empty(), "and out of it when they find themselves inside")
	for h: HeroData in s.heroes:
		h.equipped_weapon_durability = 30.0
	ends(s, "clear")
	check(s.heroes.all(func(h: HeroData) -> bool: return h.equipped_weapon_durability > 90.0), "every weapon comes out mended")


func _ambushes() -> void:
	var bp: FloorBlueprint = TowerGenerator.blueprint(16, 404, "Standard")
	check(bp.enemy_squad_definitions.all(func(w: Dictionary) -> bool: return w["ambush"]), "in the Walled Garden everything lies in wait")
	var s: GameSession = ready(16, "garden")
	check(s.floor_preview(404).enemy_squad_definitions.is_empty(), "so the map shows nobody")
	var ring: FloorBlueprint = TowerGenerator.blueprint(16, 304, "Standard")
	check(ring.enemy_squad_definitions.all(func(w: Dictionary) -> bool: return (w["units"] as Array).size() == 1 and (w["units"][0] as Dictionary).has("elite")), "in the Proving Ring they come one at a time, and none is ordinary")


func _paid() -> void:
	for id: String in ["ring", "garden", "foundry", "cistern", "drill"]:
		var s: GameSession = ready(17, id)
		var c: CitadelState = s.citadel
		through(s, id)
		var want: Dictionary = s.raid.bp.reward
		var had: Dictionary = {"stones": c.stones, "scrap": c.scrap, "healing_potion": c.stock["healing_potion"], "water": c.elements["water"]}
		var r: Dictionary = ends(s, "clear")
		same([c.stones - had["stones"], c.scrap - had["scrap"], int(c.stock["healing_potion"]) - int(had["healing_potion"]), int(c.elements["water"]) - int(had["water"])],
			[int(want["stones"]), int(want["scrap"]), int(want.get("healing_potion", 0)), int(want.get("water", 0))], "%s puts what it gives into the stores" % id)
		same(int(r["rows"][0]["xp"]), int(want["xp"]), "and into the people")
		check(not r["first_clear"] and s.floors_cleared == 4 and int(r["renown"]) == 10, "it is not a floor cleared")


func _lost() -> void:
	var s: GameSession = ready(18, "ring")
	through(s, "ring")
	var r: Dictionary = ends(s, "evacuated")
	check((r["gains"] as Dictionary).is_empty() and not r["held"], "leaving early brings nothing home")


func _whose_place() -> void:
	var s: GameSession = ready(19, "cistern")
	var f: int = SideDoors.number(s, "cistern")
	var h: HeroData = s.heroes[1]
	var plain: float = float(Bearing.sway(s, h, ids(s), f)["fear"])
	h.trauma = "Buried"
	var afraid: Dictionary = Bearing.sway(s, h, ids(s), f)
	near(float(afraid["fear"]) - plain, 8.0, "somebody who lay under rubble is afraid down there")
	check((afraid["why"] as Array).any(func(t: String) -> bool: return t.contains("No daylight")), "and says why")
	near(float(Bearing.sway(s, h, ids(s), 4)["fear"]), float(Bearing.sway(s, s.heroes[1], ids(s), 2)["fear"]), "not on a floor")
	s.heroes[2].profession = "Fisher"
	check(SideDoors.parts(s.heroes[2], f)[0]["fear"] < 0.0, "a Fisher is steadier for it")
	through(s, "cistern")
	ends(s, "clear")
	check(h.feats.has("faced_cistern") and SideDoors.parts(h, f).is_empty(), "having won there, it is only a place")


func _found() -> void:
	var lines: int = 0
	for i: int in 30:
		var s: GameSession = ready(200 + i, "drill")
		through(s, "drill")
		var r: Dictionary = ends(s, "clear")
		if not r.has("found"):
			continue
		lines += 1
		var owner: HeroData = s.hero(r["found"]["owner"])
		check(owner.feats.has("got_back") and not str(r["found"]["line"]).contains("{"), "what was found goes to whose it is", r["found"]["line"])
		check(s.memory_lines(owner.hero_id).any(func(t: String) -> bool: return t.contains("out of the Drill Square")), "who does not forget it")
	check(lines >= 4 and lines <= 18, "about one time in three", str(lines))
	# something that belonged to the dead goes to who misses them
	for i: int in 40:
		var s: GameSession = ready(300 + i, "drill")
		through(s, "drill")
		s.mourning[s.heroes[3].hero_id] = 100
		s.grief_for[s.heroes[3].hero_id] = {"id": "gone_1", "name": "Tomas", "kind": "friend", "weight": 1.0}
		var r: Dictionary = ends(s, "clear")
		if r.has("found"):
			check(r["found"]["owner"] == s.heroes[3].hero_id and str(r["found"]["line"]).contains("Tomas"), "a dead friend's thing goes to who mourns them", r["found"]["line"])
			check(int(s.mourning[s.heroes[3].hero_id]) <= 50, "and the mourning is shorter for it")
			return
	check(false, "nothing found in forty tries")


func _died_there() -> void:
	var s: GameSession = ready(20, "cistern")
	var gone: HeroData = s.heroes[4]
	var saw: HeroData = s.heroes[0]
	through(s, "cistern")
	for u: CombatUnit in s.raid.units:
		if u.hero == gone:
			s.raid._kill_hero(u, "Mire Toad")
		elif u.hero != null:
			u.saw[gone.hero_id] = true
	var r: Dictionary = ends(s, "evacuated")
	same((r["dead"] as Array).size(), 1, "people die there as anywhere")
	var grave: Dictionary = s.memorial.of(gone.hero_id)
	check(str(grave).contains("The Cistern") and not str(grave).contains("Floor 60"), "the grave says where")
	check(s.memory_lines(saw.hero_id).any(func(t: String) -> bool: return t.contains("die in the Cistern")), "so do those who saw it", str(s.memory_lines(saw.hero_id)))
	var f: int = SideDoors.number(s, "cistern")
	check(s.reasons(saw.hero_id, [saw.hero_id], f).any(func(t: String) -> bool: return t.contains("in the Cistern")), "who are afraid of that place")
	check(not s.reasons(saw.hero_id, [saw.hero_id], 3).any(func(t: String) -> bool: return t.contains("Cistern")), "and not of another")
	for story: Dictionary in s.stories:
		for id: String in story["versions"]:
			check(not Witness.text(story, story["versions"][id]).contains("Floor 6"), "nobody tells it as a floor", Witness.text(story, story["versions"][id]))


func _saved() -> void:
	for id: String in ["foundry", "counting"]:
		var s: GameSession = ready(21, id)
		through(s, id)
		for i: int in 400:
			s.raid.tick()
		var t: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
		same([t.doors_day, t.doors_used, t.raid.bp.floor_name], [s.doors_day, s.doors_used, s.raid.bp.floor_name], "a saved squad is still behind the same door")
		while s.raid.outcome == "" and s.raid.ticks < 9000:
			s.raid.tick()
			t.raid.tick()
		same(var_to_bytes(t.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "and it ends the same way to the last number")
	var old: Dictionary = account(22).to_dict()
	old.erase("doors_day")
	old.erase("doors_used")
	check(GameSession.from_dict(old).doors_used.is_empty(), "an older save has been through none")


## The base screen speaks only the last note of a dawn. The doors must not be lost behind whatever else happened.
func _spoken() -> void:
	Sound.muted = true
	var g: Node = suite.root.get_node("GameState")
	var kept: GameSession = g.session
	var s: GameSession = ready(24, "garden")
	g.session = s
	var hud: MasterCommandHUD = (load("res://ui/hud/MasterCommandHUD.tscn") as PackedScene).instantiate()
	suite.root.add_child(hud)
	for busy: bool in [true, false]:
		SideDoors.morning(s)
		EventBus.day_started.emit(s.clock.day())
		if busy:                # some things are said after the day has begun
			s.say("Somebody has left the gate open.")
		var heard: String = hud._fairy.text
		while hud._next_line():
			heard += " " + hud._fairy.text
		check(heard.count("Walled Garden") == 1, "the doors are named once in the morning, %s" % ("after the other news" if busy else "alone"), heard)
	hud.free()
	g.session = kept
	Sound.muted = false
