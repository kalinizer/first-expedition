extends TestCase
## What people do for each other in a fight, and the bed left empty afterwards.


func title() -> String:
	return "Fight bonds: shielding, freezing where somebody fell, going back for a body, empty beds, replay"


func run() -> void:
	_shield()
	_freeze()
	_body()
	_portal()
	_replay()
	_beds()
	finished = true


func _friends(s: GameSession, a: HeroData, b: HeroData) -> void:
	s.bonds.ties.append({"a": a.hero_id, "b": b.hero_id, "type": "bonded", "title": "t", "settled": false})


static func _said(sim: CombatSimulator, kind: String) -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in sim.events:
		if e["t"] == "callout" and e["kind"] == kind:
			out.append(e["text"])
	return out


## Runs the fight and gathers everything said of one kind.
static func _listen(sim: CombatSimulator, kind: String, ticks: int) -> Array[String]:
	var out: Array[String] = []
	for i: int in ticks:
		if sim.outcome != "":
			break
		sim.tick()
		out.append_array(_said(sim, kind))
	return out


## Nobody else in it, so that only the two who matter can act.
static func _pair(s: GameSession) -> Array[CombatUnit]:
	var sim: CombatSimulator = s.raid
	sim.tick()
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.assign([])
		u.hero.fused_skills.assign([])
	var ours: Array[CombatUnit] = sim.living(0)
	for i: int in range(2, ours.size()):
		ours[i].pos = Vector2(1.0, 1.0 + i)
	return ours


func _shield() -> void:
	var s: GameSession = raid(31)
	var ours: Array[CombatUnit] = _pair(s)
	var sim: CombatSimulator = s.raid
	var a: CombatUnit = ours[0]
	var b: CombatUnit = ours[1]
	s.bonds.ties.clear()
	a.sway = {}
	b.sway = {}
	var foe: CombatUnit = sim.living(1)[0]
	a.pos = Vector2(8, 6)
	b.pos = Vector2(9, 6)
	foe.pos = Vector2(10, 6)
	b.hp = b.max_hp * 0.3
	b.dodge = 0.0
	b.block = 0.0
	sim.events.clear()
	var before: float = a.hp
	sim._hurt(b, 6.0 + b.armor, foe, false)
	check(_said(sim, "shield").is_empty() and b.hp < b.max_hp * 0.3, "a stranger does not step in")
	_friends(s, a.hero, b.hero)
	b.hp = b.max_hp * 0.3
	sim.events.clear()
	before = a.hp
	var had: float = b.hp
	sim._hurt(b, 6.0 + a.armor, foe, false)
	check(a.hp < before and b.hp == had, "a friend takes the blow", "%s %s" % [before - a.hp, had - b.hp])
	check(_said(sim, "shield") == (["%s covers %s!" % [a.label, b.label]] as Array[String]), "and it is said with both names", str(_said(sim, "shield")))
	check(a.pos.x > b.pos.x and a.pos.x < foe.pos.x and a.state == "block", "standing between them, guard up", str(a.pos))
	sim.events.clear()
	had = b.hp
	sim._hurt(b, 6.0 + b.armor, foe, false)
	check(_said(sim, "shield").is_empty() and b.hp < had, "once a fight, not every blow")


func _haunted(seed_value: int, floor_memory: int) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.heroes[0].remember({"kind": "saw_die", "day": 1, "floor": floor_memory, "who": "Tomas", "who_id": "gone", "faced": false})
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	return s


func _freeze() -> void:
	var s: GameSession = _haunted(32, 1)
	var sim: CombatSimulator = s.raid
	var u: CombatUnit = sim.unit(0)
	var lines: Array[String] = []
	var i: int = 0
	while lines.is_empty() and i < 600:
		sim.tick()
		lines = _said(sim, "freeze")
		i += 1
	check(lines == (["%s stops. Tomas fell here." % u.label] as Array[String]), "where they lost somebody they stop, and it is said", str(lines))
	var stood: Vector2 = u.pos
	var still: int = 0
	while float(u.special_cd.get("frozen", 0.0)) > 0.0 and u.active() and still < 100:
		sim.tick()
		still += 1
	check(u.pos.distance_to(stood) < 0.5 and still * CombatSimulator.DT <= CombatSimulator.FREEZE_TIME + 0.1, "only for a moment", "%d ticks, %s m" % [still, u.pos.distance_to(stood)])
	check(_listen(sim, "freeze", 300).is_empty(), "and only once")
	var other: GameSession = _haunted(32, 2)
	check(_listen(other.raid, "freeze", 600).is_empty(), "not on another floor")
	var shaken: GameSession = _haunted(32, 1)
	for k: int in i:
		shaken.raid.tick()
	shaken.raid.unit(0).flare = 3.0
	shaken.raid.tick()
	near(float(shaken.raid.unit(0).special_cd.get("frozen", 0.0)), 0.0, "a Rally Flare brings them out of it")


func _body() -> void:
	var s: GameSession = raid(33)
	var ours: Array[CombatUnit] = _pair(s)
	var sim: CombatSimulator = s.raid
	var a: CombatUnit = ours[0]
	var b: CombatUnit = ours[1]
	_friends(s, a.hero, b.hero)
	a.pos = Vector2(5, 6)
	b.pos = Vector2(11, 6)
	sim._kill_hero(b, "a test")
	sim.next_wave = sim.bp.enemy_squad_definitions.size()
	for m: CombatUnit in sim.living(1):
		m.dead = true
	var went: Array[String] = []
	var had: Array[String] = []
	var knelt: bool = false
	for i: int in 300:
		sim.tick()
		went.append_array(_said(sim, "go_back"))
		had.append_array(_said(sim, "has"))
		knelt = knelt or float(a.special_cd.get("kneel", 0.0)) > 0.0
		if sim.outcome != "":
			break
	check(went == (["%s goes back for %s" % [a.label, b.label]] as Array[String]), "a friend goes back, and says for whom", str(went))
	check(had.size() == 1 and had[0].contains(str(b.hero.weapon["name"])), "takes up what they carried", str(had))
	check(knelt and a.pos.distance_to(sim.drops[0]["at"]) < 1.2, "kneels where they fell")
	check(sim.outcome == "clear" and sim.drops[0]["taken"], "and only then is the fight over", sim.outcome)


func _portal() -> void:
	var s: GameSession = raid(34)
	var ours: Array[CombatUnit] = _pair(s)
	var sim: CombatSimulator = s.raid
	var a: CombatUnit = ours[0]
	var b: CombatUnit = ours[1]
	_friends(s, a.hero, b.hero)
	a.pos = Vector2(8, 6)
	b.pos = Vector2(11, 6)
	sim._kill_hero(b, "a test")
	sim.ctl.portal = Vector2(5, 6)
	sim.ctl.portal_left = InterferenceController.PORTAL_TIME
	sim.ctl.evac_called = true
	var had: Array[String] = _listen(sim, "has", 100)
	check(had.size() == 1 and sim.drops[0]["taken"] and a.gone, "with time to spare they fetch it on the way out, and get out", str(had))
	var far: GameSession = raid(34)
	ours = _pair(far)
	_friends(far, ours[0].hero, ours[1].hero)
	ours[0].pos = Vector2(8, 6)
	ours[1].pos = Vector2(22, 6)
	far.raid._kill_hero(ours[1], "a test")
	far.raid.ctl.portal = Vector2(5, 6)
	far.raid.ctl.portal_left = InterferenceController.PORTAL_TIME
	far.raid.ctl.evac_called = true
	check(_listen(far.raid, "go_back", 100).is_empty() and ours[0].gone, "too far to go and still get out: they leave it and live")


func _replay() -> void:
	var s: GameSession = _haunted(32, 1)
	var i: int = 0
	while _said(s.raid, "freeze").is_empty() and i < 600:
		s.raid.tick()
		i += 1
	for k: int in 8:
		s.raid.tick()
	var back: GameSession = GameSession.from_dict(s.to_dict())
	for k: int in 500:
		s.raid.tick()
		back.raid.tick()
	check(var_to_bytes(s.raid.to_dict()) == var_to_bytes(back.raid.to_dict()), "a save taken in the middle of it plays out the same")
	var old: Dictionary = s.to_dict()
	for row: Dictionary in old["raid"]["units"]:
		(row["sway"] as Dictionary).erase("haunt")
	check(GameSession.from_dict(old).raid != null, "a fight saved without any of this still opens")


func _beds() -> void:
	var s: GameSession = account(35)
	var h: HeroData = s.heroes[1]
	s.memorial.record_death(h, "w", s.clock.day(), "c", 1, {"bed": 1})
	s.memorial.record_death(s.heroes[2], "w", s.clock.day(), "c", 1)
	same(Bearing.empty_beds(s, 1).size(), 1, "the dead leave a bed empty; a row from an older build has none")
	same(str(Bearing.empty_beds(s, 1)[0]["name"]), h.hero_name, "with their name")
	same(Bearing.empty_beds(s, 2).size(), 0, "on the floor they slept on")
	s.clock.hours += 24 * int(Tables.table("farewell")["empty_bed_days"])
	same(Bearing.empty_beds(s, 1).size(), 0, "for a few days")
