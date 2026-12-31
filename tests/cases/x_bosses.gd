extends TestCase
## A chieftain who lived remembers who hurt it, and is still hurt when you come back soon.


func title() -> String:
	return "A chieftain who lived through a fight remembers it"


func run() -> void:
	_meets()
	_heals()
	_ends()
	finished = true


func _account(seed_value: int = 41) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.floors_cleared = 2
	for h: HeroData in s.heroes:
		raise_to(h, 8)
	return s


func _boss(s: GameSession) -> CombatUnit:
	for m: CombatUnit in s.raid.units:
		if m.boss and m.team == 1:
			return m
	return null


## Up to the chieftain of floor 3, at it for a while, and home again.
func _visit(s: GameSession, hits: bool = true) -> CombatUnit:
	var r: Dictionary = s.start_expedition(3, ids(s), s.heroes[0].hero_id)
	check(r["ok"], "off to floor 3", str(r))
	var m: CombatUnit = _boss(s)
	for i: int in 30 * 240:
		if m != null or s.raid.outcome != "":
			break
		for u: CombatUnit in s.raid.units:
			if u.team == 1 and not u.boss:
				u.hp = minf(u.hp, 1.0)
		s.raid.tick()
		m = _boss(s)
	if m != null and hits:
		var by: CombatUnit = s.raid.living(0)[1]
		Lived.note(by, "harm", Ways.BOSS, 9999.0)
		m.hp = m.max_hp * 0.5
	return m


func _home(s: GameSession) -> void:
	s.raid.outcome = "evacuated"
	s.finish_expedition()


func _meets() -> void:
	var s: GameSession = _account()
	check(BossMemory.line(s, 3, "") == "", "nobody knows you the first time")
	var m: CombatUnit = _visit(s)
	check(m != null and BossMemory.pull(s.raid, m, s.raid.living(0)[1]) == 0.0, "the chieftain comes, and has no favourites")
	if m == null:
		return
	var who: String = s.raid.living(0)[1].hero.hero_id
	_home(s)
	var row: Dictionary = s.bosses.get("3", {})
	check(row.get("by_id", "") == who and int(row.get("met", 0)) == 1 and s.bosses.size() == 1, "it lived, and knows who hurt it most", str(row))
	check(BossMemory.line(s, 3, "").contains(row["by"]) and BossMemory.line(s, 4, "") == "", "the floor's page says so before anybody goes", BossMemory.line(s, 3, ""))
	near(BossMemory.scar(s, 3), 0.2, "half its strength lost leaves a fifth missing the same day")
	for h: HeroData in s.heroes:
		h.fatigue = 0.0
		h.persistent_injuries.clear()
	s.decision = {}
	m = _visit(s, false)
	check(m != null and s.raid.mind.has("knows"), "you go back")
	if m == null:
		return
	check(m.hp < m.max_hp * 0.85, "it is still hurt", "%.2f" % m.ratio())
	var wanted: CombatUnit = null
	for u: CombatUnit in s.raid.living(0):
		if u.hero.hero_id == who:
			wanted = u
	check(wanted != null and BossMemory.pull(s.raid, m, wanted) > 0.0 and s.raid.living(0).all(func(u: CombatUnit) -> bool: return u == wanted or BossMemory.pull(s.raid, m, u) == 0.0), "and goes for that one person")
	check(s.raid.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "boss_knows"), "the report says that it knew them")
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	for i: int in 200:
		s.raid.tick()
		twin.raid.tick()
	check(bytes(twin) == bytes(s), "a fight out of a save goes on the same")
	s.raid.unit(m.uid).dead = true
	_home(s)
	check(not s.bosses.has("3"), "when it dies, its memory dies with it")


func _heals() -> void:
	var s: GameSession = _account()
	s.bosses["3"] = {"kind": "goblin_chieftain", "name": "Somebody", "met": 2, "by": "Nobody", "by_id": "gone", "lost": 0.9, "day": s.clock.day()}
	near(BossMemory.scar(s, 3), 0.2, "never more than a fifth")
	check(BossMemory.line(s, 3, "").contains("2 times") and not BossMemory.line(s, 3, "").contains("Nobody"), "whoever is not here any more is not looked for", BossMemory.line(s, 3, ""))
	s.clock.hours += 24 * 10
	check(BossMemory.scar(s, 3) == 0.0 and not BossMemory.line(s, 3, "").contains("%"), "in ten days it has healed")
	BossMemory.dawn(s)
	check(s.bosses.has("3"), "but not forgotten")
	s.clock.hours += 24 * 20
	BossMemory.dawn(s)
	check(s.bosses.is_empty(), "in a month it has")


func _ends() -> void:
	var s: GameSession = _account(43)
	var d: Dictionary = s.to_dict()
	d.erase("bosses")
	check(GameSession.from_dict(d).bosses.is_empty(), "an account from before has met nobody")
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	_home(s)
	check(s.bosses.is_empty(), "a floor without a chieftain leaves nothing behind")
