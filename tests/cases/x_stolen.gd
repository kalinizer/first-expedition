extends TestCase
## What one of theirs saw and got away with: core/evolve/Stolen.gd.

const FORM: String = "form:sword:fresh:again:plain:1"


func title() -> String:
	return "A technique they saw, tried on your own people, and won back"


func _fight(s: GameSession) -> CombatSimulator:
	s.start_expedition(4, ids(s), s.heroes[0].hero_id)
	return s.raid


func _done(s: GameSession) -> void:
	s.raid = null
	s.raid_squad.clear()


func run() -> void:
	var s: GameSession = account(51)
	calm(s)
	s.floors_cleared = 3
	var sim: CombatSimulator = _fight(s)
	check(not sim.mind.has("stolen") and not sim.mind.has("shown"), "a fight where nobody has any carries nothing of it")
	for i: int in 200:
		sim.tick()
	var name: String = sim.living(0)[0].hero.given_name()
	Folk.book(s)["folk"]["4"] = {"ways": {"shield": 0.4}, "why": {}, "fresh": false}
	Stolen.shown(sim, FORM, name)
	check(Stolen.learn(s, sim, 4).is_empty(), "seen once, nobody can do it")
	Stolen.shown(sim, FORM, name)
	Stolen.shown(sim, "form:sword:kill:wide:plain:1", name)
	var lines: Array[Dictionary] = Stolen.learn(s, sim, 4)
	check(lines.size() == 1 and str(lines[0]["line"]).contains(name) and Stolen.word(s, 4).contains("strikes twice"), "seen twice by one who lived, they have it, and the page before the door says so", str(lines) + Stolen.word(s, 4))
	check(Stolen.word(s, 5) == "", "on that floor only")
	var saved: PackedByteArray = var_to_bytes(s.to_dict())
	check(var_to_bytes(GameSession.from_dict(bytes_to_var(saved)).to_dict()) == saved, "it is in the save, byte for byte")
	_done(s)

	sim = _fight(s)
	check(int(sim.mind["stolen"]["who"]) == -1, "next time one of them brings it")
	var u: CombatUnit = sim.living(0)[0]
	sim._spawn("goblin", u.pos + Vector2(1, 0))
	var m: CombatUnit = sim.units[-1]
	sim._spawn("goblin", u.pos + Vector2(-1, 0))
	var other: CombatUnit = sim.units[-1]
	u.dodge = 0.0
	u.block = 0.0
	sim._hurt(u, 1.0, m, false)
	check(int(sim.mind["stolen"]["who"]) == m.uid and float(m.special_cd.get("stolen", 0.0)) > 0.0 and sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "act" and e["uid"] == m.uid and str(e["name"]).begins_with(name)), "the first to land a blow does it, under your name for it")
	sim._hurt(u, 1.0, other, false)
	check(not other.special_cd.has("stolen"), "and nobody else")
	for id: String in Forms.table()["stolen"]["then"]:
		sim.mind["stolen"]["id"] = "form:sword:fresh:%s:plain:1" % id if id != "chill" else "form:wand:fresh:chill:plain:1"
		m.special_cd["stolen"] = 0.0
		m.hp = m.max_hp * 0.5
		u.hp = u.max_hp
		sim._hurt(u, 1.0, m, false)
		check(float(m.special_cd["stolen"]) > 0.0 and not sim.busy_form, "%s: can be copied" % id)
	sim.mind["stolen"]["id"] = FORM
	check(Stolen.learn(s, sim, 4).is_empty() and Stolen.word(s, 4) != "", "as long as that one lives they keep it")
	m.dead = true
	lines = Stolen.learn(s, sim, 4)
	check(lines.size() == 1 and Stolen.word(s, 4) == "", "kill that one and they have lost it", str(lines))
	_done(s)

	# a whole fight with one, out of a save in the middle
	s.evolve["folk"]["4"]["form"] = {"id": FORM, "from": name, "day": 1}
	sim = _fight(s)
	for i: int in 500:
		sim.tick()
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	while sim.outcome == "" and sim.ticks < 5000:
		sim.tick()
		twin.raid.tick()
	same(Rewatch.mark(twin.raid), Rewatch.mark(sim), "the fight goes on the same out of a save")
	check(Stolen.sound({"id": "form:sword:fresh:wide:plain:1", "from": "x", "day": 1}).is_empty() and Stolen.sound({"id": FORM, "from": 3, "day": 1}).is_empty() and Stolen.sound(7).is_empty(), "nonsense is left out")
	finished = true
