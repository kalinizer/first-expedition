extends TestCase
## Bugs that were found and fixed, one check each, so that none of them comes back.


func title() -> String:
	return "Fixed bugs stay fixed"


func run() -> void:
	_stairs()
	_gear()
	_twice()
	_streams()
	_who_died()
	_same_name()
	_newer()
	_small()
	_crush()
	_edge()
	_friends()
	_not_in_a_fight()
	finished = true


## Everybody has a house and there is room everywhere.
func _built(seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	for id: String in CitadelState.rows():
		s.citadel.levels[id] = maxi(1, s.citadel.level(id))
	return s


func _stairs() -> void:
	var s: GameSession = _built(401)
	var h: HeroData = s.heroes[0]
	h.stress = 50.0
	check(s.assign_terrace(h.hero_id, 2)["ok"] and h.stress < 50.0, "a better bed is a relief")
	check(s.assign_terrace(h.hero_id, 3)["ok"], "and so is the next")
	var before: float = h.stress
	var trust: float = h.loyalty
	for i: int in 4:
		s.assign_terrace(h.hero_id, 1)
		s.assign_terrace(h.hero_id, 2)
		s.assign_terrace(h.hero_id, 3)
	check(h.stress > before and h.loyalty < trust, "carrying somebody up and down the stairs relieves nobody", "%.1f to %.1f" % [before, h.stress])
	var back: GameSession = GameSession.from_dict(s.to_dict())
	before = back.hero(h.hero_id).stress
	back.assign_terrace(h.hero_id, 2)
	back.assign_terrace(h.hero_id, 3)
	check(back.hero(h.hero_id).stress > before, "nor after loading")


func _gear() -> void:
	var s: GameSession = _built(402)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	for h: HeroData in [a, b]:
		h.armour = {"slot": "armour", "kind": "mail", "name": "Mail", "mark": "", "quality": 1.0}
	var arms: int = s.citadel.armory.size()
	var worn: int = s.citadel.armours.size()
	check(s.dismiss(a.hero_id)["ok"], "somebody is sent away")
	same([s.citadel.armory.size(), s.citadel.armours.size()], [arms + 1, worn + 1], "their weapon and armour stay on the rack")
	check(s.commit_synthesis(s.heroes[1].hero_id, b.hero_id)["ok"], "somebody is used up")
	same([s.citadel.armory.size(), s.citadel.armours.size()], [arms + 2, worn + 2], "so do theirs")
	same(str(s.citadel.armours[-1]["owner"]), b.hero_name, "with their name on it")
	var levy: HeroData = s.heroes[0]
	levy.feats["levied"] = 1
	s.dismiss(levy.hero_id)
	same(s.citadel.armory.size(), arms + 2, "a levy, who came for nothing, leaves nothing")


func _twice() -> void:
	var s: GameSession = _built(403)
	var id: String = s.heroes[0].hero_id
	var both: Array[String] = [id, id]
	check(not s.start_mock(1, both, id)["ok"] and s.raid == null and s.mock.is_empty(), "nobody practises beside themselves")
	check(s.start_mock(1, ids(s, 2), id)["ok"], "two different people do")
	var before: int = s.heroes.size()
	check(not s.summon("golden")["ok"] and s.heroes.size() == before, "a banner that does not exist summons nobody, and says so")


func _streams() -> void:
	for tag: String in ["CUT", "LOOK", "FACE", "MISSION", "RECALL"]:
		check(SeedManager.STREAMS.has(tag), "%s is a stream of its own" % tag)


func _who_died() -> void:
	var s: GameSession = _built(404)
	var lost: HeroData = s.heroes[2]
	var left: HeroData = s.heroes[0]
	s.memorial.record_death(lost, "w", s.clock.day(), "c", 1)
	s._remove(lost)
	var kind: String = str((Tables.table("memories")["kinds"] as Dictionary).keys()[0])
	Dilemma.answer(s, {"remember": kind}, left, lost.given_name())
	same(str(left.memories[-1]["who_id"]), lost.hero_id, "an answer about the dead is remembered with who it was, not only a name")


## Two people called the same: the blame stays with the one it is about.
func _same_name() -> void:
	var s: GameSession = _built(406)
	var by: HeroData = s.heroes[0]
	var first: HeroData = s.heroes[1]
	var other: HeroData = s.heroes[2]
	other.hero_name = first.given_name() + " Otherwise"
	for h: HeroData in [first, other]:
		s.memorial.record_death(h, "w", s.clock.day(), "c", 1)
	var stories: Array = [Witness.death(s, first.hero_id, first.given_name(), "goblin", 1, "", [by.hero_id]), Witness.death(s, other.hero_id, other.given_name(), "goblin", 1, "", [by.hero_id])]
	stories[0]["versions"][by.hero_id]["blame"] = "master"
	stories[1]["versions"][by.hero_id]["blame"] = "master"
	Dilemma.answer(s, {"remember": (Tables.table("memories")["kinds"] as Dictionary).keys()[0], "forgive": true}, by, first.given_name(), first.hero_id)
	same(str(by.memories[-1]["who_id"]), first.hero_id, "of two dead with one name it is the right one who is remembered")
	check(stories[0]["versions"][by.hero_id]["blame"] == "" and stories[1]["versions"][by.hero_id]["blame"] == "master", "and only that death is forgiven")


## A save from a later version is not a damaged one, and an older copy beside it is not opened instead.
func _newer() -> void:
	var path: String = "user://x_newer_test.sav"
	IronmanSerializer.erase(path)
	IronmanSerializer.write(path + IronmanSerializer.SEAL, {"a": 1}, 4)
	var body: PackedByteArray = var_to_bytes({"version": IronmanSerializer.VERSION + 1, "data": {"a": 2}, "number": 5})
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(IronmanSerializer.MAGIC.to_ascii_buffer())
	f.store_buffer(IronmanSerializer._digest(body))
	f.store_buffer(body)
	f.close()
	same(IronmanSerializer.newest(path)["status"], IronmanSerializer.Status.NEWER, "a save from a newer version says so, whatever lies beside it")
	IronmanSerializer.erase(path)


## A grave does not keep the faces of everybody who stood at it, and an old story loses only the versions of the dead.
func _small() -> void:
	var s: GameSession = _built(407)
	var lost: HeroData = s.heroes[2]
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	s.memorial.record_death(lost, "w", s.clock.day(), "c", 1, {"mourners": s._grieve(lost, "")})
	var row: Dictionary = s.memorial.fallen[-1]
	check(row["mourners"].size() >= 2 and var_to_bytes(row["mourners"]).size() < 200 * row["mourners"].size(), "a mourner is a name and a line", str(var_to_bytes(row["mourners"]).size()))
	var d: Dictionary = s.to_dict()
	d["memorial"]["fallen"][0]["mourners"][0]["visual"] = lost.visual.duplicate()
	check(not GameSession.from_dict(d).memorial.fallen[0]["mourners"][0].has("visual"), "an old save gets smaller when it is opened")
	var story: Dictionary = Witness.death(s, lost.hero_id, lost.given_name(), "goblin", 1, "", [a.hero_id, b.hero_id])
	s.memorial.record_death(a, "w", s.clock.day(), "c", 1)
	s._remove(a)
	Witness.dawn(s)
	check(story["versions"].has(a.hero_id), "while a story still goes round, everybody's version is kept")
	s.clock.hours += 24 * 40
	Witness.dawn(s)
	check(not story["versions"].has(a.hero_id) and story["versions"].has(b.hero_id), "later only that of the living")
	s.memorial.record_death(b, "w", s.clock.day(), "c", 1)
	s._remove(b)
	for id: String in (story["versions"] as Dictionary).keys():
		if id != b.hero_id:
			story["versions"].erase(id)
	Witness.dawn(s)
	check(story["versions"].size() == 1, "and the last one stays, whoever told it")


func _crush() -> void:
	var s: GameSession = raid(405, 3)
	var sim: CombatSimulator = s.raid
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.clear()
	var guard: int = 0
	while sim.the_boss() == null and guard < 200:
		sim.next_wave = sim.bp.enemy_squad_definitions.size() - 1
		for m: CombatUnit in sim.living(1):
			m.dead = true
		sim.tick()
		guard += 1
	var boss: CombatUnit = sim.the_boss()
	check(boss != null, "the chieftain comes")
	if boss == null:
		return
	var u: CombatUnit = sim.living(0)[0]
	u.hero.weapon["kind"] = "axe"
	u.hero.hero_class = "Warrior"
	sim._refresh(u)
	u.pos = boss.pos + Vector2.LEFT * (boss.radius + 1.0)
	u.facing = Vector2.RIGHT
	u.wind = 100.0
	u.cooldown = 0.0
	u.special_cd["act"] = 0.0
	sim.telegraphs.append({"uid": boss.uid, "left": 1.0, "at": boss.pos, "shape": "circle", "radius": 2.0})
	boss.windup = 1.0
	check(CombatSimulator.act_of(u.hero).get("id", "") == "crush", "an axe in trained hands can crush")
	check(sim._act(u, boss, sim.living(1)), "they do it while the chieftain gathers a blow")
	check(boss.windup < 0.0 and boss.stagger > 0.0, "and the blow is broken off, as the text says")
	sim._tick_telegraphs(0.05)
	check(not sim._gathering(boss), "it does not land later either")
	check(boss.stagger <= CombatSimulator.CRUSHED_BOSS, "a chieftain is back on its feet at once")


## The danger edge was drawn before its box had a size, and its corners crossed.
func _edge() -> void:
	same(CombatHUD.fitting(Vector2.ZERO, 90.0), 0.0, "no edge in a box without a size")
	check(CombatHUD.fitting(Vector2(740, 100), 90.0) < 50.0, "a low box gets a shallower one")
	same(CombatHUD.fitting(Vector2(740, 360), 90.0), 90.0, "and the smallest screen the whole one")


## In one world out of four, two weeks made friends of everybody.
func _friends() -> void:
	var s: GameSession = account(405)
	s.bonds.ties.clear()
	s.bonds.closeness.clear()
	for h: HeroData in s.heroes:
		h.trauma = ""                      # no two pasts that fit together
		h.personality_traits.clear()       # and no lone wolf among them
	var open: Array = s.heroes.filter(func(h: HeroData) -> bool: return not Nature.apart(h))
	var a: HeroData = open[0]
	var b: HeroData = open[1]
	var c: HeroData = open[2]
	s.bonds.spend_time(a, b, 40.0)
	same(s.bonds.bonded_partners(a.hero_id), [b.hero_id] as Array[String], "forty hours side by side make a friend")
	s.bonds.spend_time(a, c, 40.0)
	check(s.bonds.bonded_partners(c.hero_id).is_empty(), "somebody who has one is slower to make the next")
	s.bonds.spend_time(a, c, 20.0)
	check(s.bonds.bonded_partners(c.hero_id).has(a.hero_id), "but does")
	var few: int = 0
	var shy: HeroData = null
	var h: HeroData = HeroData.from_dict(a.to_dict())
	for i: int in 400:
		h.hero_id = "H%d" % i
		few += int(Nature.apart(h))
		if shy == null and Nature.apart(h):
			shy = HeroData.from_dict(h.to_dict())
	check(few > 70 and few < 130, "about one in four keeps to themselves", str(few))
	s.bonds.ties.clear()
	s.bonds.spend_time(b, shy, 79.0)
	check(s.bonds.bonded_partners(shy.hero_id).is_empty(), "and takes twice as long")
	s.bonds.spend_time(b, shy, 1.0)
	check(s.bonds.bonded_partners(shy.hero_id).has(b.hero_id), "to make a friend")


## Whoever dies at the altar, or is fetched too late, is as dead as the others: friends sit at the wall, and what was left undone stands on it.
func _not_in_a_fight() -> void:
	for way: String in ["altar", "late"]:
		var s: GameSession = account(8800, 6)
		calm(s)
		var h: HeroData = s.heroes[0]
		var friend: HeroData = s.heroes[1]
		s.bonds.ties.clear()
		s.bonds.spend_time(h, friend, 200.0)
		var open: String = "" if Nature.goal_done(h) else str(Nature.goal(h)["left"])
		if way == "altar":
			AltarDescent._lose(s, h, "x")
		else:
			s.taken = {"id": h.hero_id, "name": h.given_name(), "floor": 2, "day": s.clock.day(), "until": s.clock.day(), "by": "a wolf", "told": true, "hero": h.to_dict(),
				"ties": s.bonds.ties.duplicate(true)}
			s._remove(h)
			s.bonds.forget(h.hero_id)
			Taken.dawn(s)
		var row: Dictionary = s.memorial.of(h.hero_id)
		check((row.get("close", []) as Array).has(friend.hero_id) and str(row.get("unfinished", "")) == open, "%s: the wall knows who was close and what was left undone" % way)
	var old: Dictionary = {"cause": "Synthesised into Ada Wren", "floor": 0}
	check(MemorialArchive.way(old) == "pad" and MemorialArchive.way({"cause": Revolt.words("cause"), "floor": 0}) == "example"
		and MemorialArchive.way({"cause": AltarDescent.rules()["cause"], "floor": 0}) == "altar" and MemorialArchive.way({"cause": "Killed by a wolf", "floor": 3}) == "",
		"rows from old saves are still known by their words")
	check(MemorialArchive.way({"cause": "in any language", "way": "pad", "floor": 0}) == "pad", "new ones by what is written beside them")
