class_name WayTrialRun extends RefCounted
## The body of tests/WayTrial.gd, apart because it names project classes. Also what tests/Breed.gd judges with.


func run(a: PackedStringArray) -> void:
	var before: int = Time.get_ticks_msec()
	for what: String in a.slice(5):
		var out: Array = []
		for i: int in int(a[2]):
			var r: Dictionary = fight(int(a[0]), int(a[1]), int(a[3]) + i * 37, int(a[4]), read(what))
			out.append([r["worth"], int(r["won"]), r["dead"]])
		print("WAY ", JSON.stringify({"floor": int(a[0]), "level": int(a[1]), "from": int(a[3]), "what": what, "fights": out}))
	print("WAY-TIME ", Time.get_ticks_msec() - before)


## "care=1,guard@boss=-0.5,shield=1" as {heroes: {sort: {way: n}}, folk: {way: n}}.
static func read(what: String) -> Dictionary:
	var out: Dictionary = {"heroes": {}, "folk": {}}
	for part: String in what.split(",", false):
		if part == "plain":
			continue
		var way: String = part.get_slice("=", 0).get_slice("@", 0)
		var n: float = float(part.get_slice("=", 1))
		if (Ways.table()["folk"] as Dictionary).has(way):
			out["folk"][way] = n
			continue
		for sort: String in Ways.SORTS if not part.contains("@") else [part.get_slice("=", 0).get_slice("@", 1)]:
			(out["heroes"] as Dictionary).get_or_add(sort, {})[way] = n
	return out


## One fight. worth: from 0 to 1, mostly for winning and for who is still alive.
static func fight(floor_num: int, level: int, seed_value: int, star: int, ways: Dictionary, watch: Callable = Callable()) -> Dictionary:
	var s: GameSession = TestCase.account(seed_value, 5)
	TestCase.calm(s)
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		ready_for(h, level, star)
	s.start_expedition(floor_num, TestCase.ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	for u: CombatUnit in s.raid.living(0):
		u.sway["ways"] = ways["heroes"]
	s.raid.mind["folk"] = ways["folk"]
	Hunch.trial = PackedFloat32Array(ways.get("net", []))
	return judged(s, watch)


static func ready_for(h: HeroData, level: int, star: int) -> void:
	h.star_rank = maxi(h.star_rank, star)
	while h.level < level and not h.at_level_cap():
		h.gain_xp(h.xp_to_next())
	_seasoned(h)


static func judged(s: GameSession, watch: Callable = Callable()) -> Dictionary:
	var bot: TestBot = TestBot.new(s)
	while s.raid.outcome == "" and s.raid.ticks < 6000:
		s.raid.tick()
		if s.raid.ticks % 6 == 0:
			bot._command(s.raid)
		if s.raid.ticks % 20 == 0 and watch.is_valid():
			watch.call(s.raid)
	var alive: float = 0.0
	var ours: int = 0
	var slain: float = 0.0
	var met: int = 0
	for u: CombatUnit in s.raid.units:
		if u.team == 0:
			ours += 1
			alive += 0.0 if u.dead else 1.0
		else:
			met += 1
			slain += 1.0 if u.dead or u.gone else 1.0 - u.ratio()
	var won: bool = s.raid.outcome == "clear"
	return {"won": won, "dead": ours - int(alive), "seconds": s.raid.time, "worth": 0.45 * float(won) + 0.4 * alive / maxi(1, ours) + 0.15 * slain / maxi(1, met)}


## What a life in the Tower would have given them by this level: skill in what they do, and proper things to do it with.
static func _seasoned(h: HeroData) -> void:
	for skill: String in [h.main_skill(), "combat_instinct", "pain_tolerance", "focus", "basic_shield"]:
		while h.skill_level(skill) < mini(h.level / 3, int(Tables.table("skills")["curve"]["max_level"])):
			h.skill_proficiencies[skill] = int(h.skill_proficiencies.get(skill, 0)) + 20
	h.weapon["quality"] = maxf(float(h.weapon["quality"]), 1.0 + h.level * 0.012)
	SkillFusionGraph.update_class(h)
	h.composure = maxf(h.composure, 55.0)
	h.loyalty = maxf(h.loyalty, 60.0)
