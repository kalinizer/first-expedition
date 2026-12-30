extends TestCase
## A second squad that fights at the same time, on the other stair.


func title() -> String:
	return "The other stair: a second squad that fights"


func run() -> void:
	_where()
	_goes()
	_falls()
	_held()
	_early()
	_dead()
	_saved()
	finished = true


func _up(level: int = 20, floor_num: int = 7) -> GameSession:
	var s: GameSession = account(2101, 10)
	while s.heroes.size() < 10:              # more than there are beds for
		var more: HeroData = HeroData.from_dict(s.heroes[0].to_dict())
		more.hero_id = "extra%d" % s.heroes.size()
		more.hero_name = "Extra Person"
		s.heroes.append(more)
	calm(s)
	s.decision = {}
	s.citadel.rations = 90.0
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		raise_to(h, level)
		h.stress = 0.0
		h.persistent_injuries.clear()
	var all: Array[String] = []
	for h: HeroData in s.heroes:
		all.append(h.hero_id)
	same(all.size(), 10, "there are ten")
	var r: Dictionary = s.start_expedition(floor_num, all.slice(0, 5), all[0], {}, all.slice(5, 10), "", true)
	check(r["ok"], "ten people go, five up each stair", str(r["reason"]))
	return s


func _where() -> void:
	var on: Array[int] = []
	for f: int in range(1, 11):
		if OtherStair.open(TowerGenerator.blueprint(5, f, "Standard")):
			on.append(f)
	same(on, [6, 7, 8, 9] as Array[int], "there is one from Floor 6 on, not where a boss waits")
	check(OtherStair.thin(1) != "" and OtherStair.thin(3).contains("3") and OtherStair.thin(4) == "", "the page warns about one to three people, and not about four")
	var s: GameSession = account(2102, 7)
	calm(s)
	check(not s.start_expedition(1, [s.heroes[0].hero_id] as Array[String], s.heroes[0].hero_id, {}, [s.heroes[1].hero_id] as Array[String], "", true)["ok"], "none on Floor 1")


func _goes() -> void:
	var s: GameSession = _up()
	var whole: FloorBlueprint = TowerGenerator.blueprint(s.root, 7, s.difficulty, false, "", s.tower_air)
	var all: int = (whole.enemy_squad_definitions[-1]["units"] as Array).size()
	same((s.raid.bp.enemy_squad_definitions[-1]["units"] as Array).size(), ceili(all / 2.0), "only half of the last wave comes to the first squad")
	same(s.raid.front.bp.enemy_squad_definitions.size(), 2, "two go to the second")
	same(s.raid.front.units.filter(func(u: CombatUnit) -> bool: return u.hero != null).size(), 5, "where five stand")
	check(s.support.is_empty() and s.raid.keepers.is_empty(), "and nobody holds the portal")
	for i: int in 40:
		s.raid.tick()
	near(s.raid.front.time, s.raid.time, "both fights keep the same time", 0.11)


func _falls() -> void:
	var s: GameSession = _up()
	s.raid.tick()
	var f: CombatSimulator = s.raid.front
	var waves: int = s.raid.bp.enemy_squad_definitions.size()
	var theirs: int = f.living(1).size()
	var ours: int = s.raid.living(1).size()
	for u: CombatUnit in f.living(0).slice(0, 3):
		u.gone = true
	s.raid.tick()
	same(f.outcome, "evacuated", "two of five fall back")
	check(theirs > 0 and s.raid.living(1).size() >= ours + theirs, "and those they left come up behind the first squad", "%d and %d" % [ours, theirs])
	same(s.raid.bp.enemy_squad_definitions.size(), waves + 1, "the wave that had not come yet comes after all")


func _held() -> void:
	var s: GameSession = _up()
	s.raid.front.outcome = "clear"
	s.raid.outcome = "clear"
	var r: Dictionary = s.finish_expedition()["report"]
	same((r["survivors"] as Array).size(), 10, "ten come home")
	same((r["rows"] as Array).size(), 10, "and all ten learned something")
	same(int(r["pay"]), 125, "a stair that was held pays a quarter more")
	check(s.raid_squad.is_empty(), "nobody is up there any more")


func _early() -> void:
	var s: GameSession = _up()
	s.raid.outcome = "clear"
	same(int(s.finish_expedition()["report"]["pay"]), 125, "the first squad is done first: the others are saved")
	s = _up()
	s.raid.front.outcome = "evacuated"
	s.raid.outcome = "clear"
	same(int(s.finish_expedition()["report"]["pay"]), 100, "a stair that was lost pays nothing extra")


func _dead() -> void:
	var s: GameSession = _up(14)
	for u: CombatUnit in s.raid.front.living(0):
		u.hp = 1.0
	while s.raid.front.drops.is_empty() and s.raid.front.outcome == "" and s.raid.outcome == "" and s.raid.ticks < 8000:
		s.raid.tick()
	check(not s.raid.front.drops.is_empty(), "people die there as well")
	check(s.raid.events.any(func(e: Dictionary) -> bool: return e.get("kind", "") == "stair"), "and the first squad hears of it at once")
	var lost: Array = s.raid.front.drops.map(func(d: Dictionary) -> String: return d["hero"])
	s.raid.outcome = "clear"
	var r: Dictionary = s.finish_expedition()["report"]
	check(lost.all(func(l: String) -> bool: return (r["dead"] as Array).any(func(d: Dictionary) -> bool: return d["id"] == l and d["killer"] != "")), "they are buried, and it is known by whom")


func _saved() -> void:
	for lost: bool in [false, true]:
		var s: GameSession = _up(14)
		for i: int in 120:
			s.raid.tick()
		if lost:
			for u: CombatUnit in s.raid.front.living(0).slice(0, 4):
				u.gone = true
			s.raid.tick()
		var again: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
		same(bytes(again), bytes(s), "a save in the middle is the same" + (", also after the stair is lost" if lost else ""))
		for i: int in 300:
			s.raid.tick()
			again.raid.tick()
		same(var_to_bytes(again.raid.to_dict()), var_to_bytes(s.raid.to_dict()), "and goes on the same way")
