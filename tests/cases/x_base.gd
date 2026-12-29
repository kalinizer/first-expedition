extends TestCase
## How hard a world is, the level of the whole base, and its name.


func title() -> String:
	return "The world's rank, the base's level and name"


func run() -> void:
	_rank()
	_level()
	_adds()
	_name()
	_sign()
	_old_save()
	finished = true


func _rank() -> void:
	var seen: Dictionary = {}
	var steady: bool = true
	for i: int in 3000:
		var d: String = WorldRank.of(i * 7919)
		seen[d] = int(seen.get(d, 0)) + 1
		steady = steady and WorldRank.of(i * 7919) == d
	check(steady, "a seed is the same world every time")
	near(seen["Standard"] / 3000.0, 0.60, "about six worlds in ten are ordinary", 0.03)
	near(seen["Hardcore"] / 3000.0, 0.30, "three are hard", 0.03)
	near(seen["Unmeasurable"] / 3000.0, 0.10, "and one cannot be measured", 0.02)
	var gentle: bool = true
	for i: int in 40:
		gentle = gentle and WorldRank.of(WorldRank.gentle_seed()) == "Standard"
	check(gentle, "the first account on a device gets an ordinary one")
	var s: GameSession = account(501, 5, "Hardcore")
	same(WorldRank.shown(s), "Hardcore", "a difficulty you chose is no secret")
	s.rank_hidden = true
	same(WorldRank.shown(s), "???", "one the world chose is")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	same(WorldRank.shown(back), "???", "also after loading")
	s.floors_cleared = 1
	same(WorldRank.shown(s), "Hardcore", "until Floor 1 is cleared")
	var gold: Array[int] = []
	for d: String in ["Standard", "Hardcore", "Unmeasurable"]:
		var t: GameSession = raid(502, 1)
		t.difficulty = d
		var had: int = t.citadel.gold
		t._reward(t.raid.bp, true, DeterministicStream.derive(1, "RAID", 1))
		gold.append(t.citadel.gold - had)
	check(gold[1] == roundi(gold[0] * 1.25) and gold[2] == roundi(gold[0] * 1.5), "a harder world pays more for a new floor", str(gold))


func _level() -> void:
	var s: GameSession = account(503)
	same([BaseLevel.points(s), BaseLevel.level(s)], [0, 1], "a new base is level 1 and has nothing")
	s.floors_cleared = 1
	s.citadel.levels["yard"] = 2
	s.note_level()
	same([BaseLevel.points(s), s.base_level], [4, 2], "a floor and a better yard make it level 2")
	var had: int = s.notes.size()
	s.note_level()
	same(s.notes.size(), had, "which is said once")
	for h: HeroData in s.heroes.duplicate():
		s.memorial.record_death(h, "x", 1, "x", 1)
	s.heroes.clear()
	same(BaseLevel.level(s), 2, "the dead do not take it away")
	for id: String in CitadelState.rows():
		s.citadel.levels[id] = int(CitadelState.rows()[id]["max_level"])
	s.floors_cleared = 10
	same(BaseLevel.level(s), BaseLevel.levels().size(), "everything built and ten floors reach the top")
	check(BaseLevel.next(s).is_empty(), "and nothing comes after it")
	check(BaseLevel.points(s) >= int(BaseLevel.levels()[-1]["at"]), "with points to spare")


func _adds() -> void:
	var low: GameSession = account(504)
	var s: GameSession = account(504)
	s.floors_cleared = 10
	for id: String in ["yard", "mess", "smithy"]:
		s.citadel.levels[id] = 5
	s.note_level()
	same(s.citadel.housing_cap() - low.citadel.housing_cap(), int(BaseLevel.gives(s, "beds")), "it has more beds")
	same(s.memorial.slots() - low.memorial.slots(), int(BaseLevel.gives(s, "wall")), "and more places on the wall")
	check(s.daily_upkeep() < low.daily_upkeep(), "and a smaller bill")
	check(s.summon_cost("normal") < low.summon_cost("normal"), "and cheaper summons")
	for t: GameSession in [low, s]:
		t.patrol_day = t.clock.day()
		t.patrols_today = 1
	same([low.patrol_percent(), s.patrol_percent()], [50, 75], "and the second patrol pays better")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	same([back.citadel.housing_cap(), back.memorial.slots()], [s.citadel.housing_cap(), s.memorial.slots()], "all of it after loading")
	check(bytes(back) == bytes(s), "which changes nothing")


func _name() -> void:
	var s: GameSession = account(505)
	check(not s.name_base("Hollow")["ok"], "no name before the Chieftain is dead")
	s.floors_cleared = 3
	check(not s.name_base(" a ")["ok"] and not s.name_base("a name far too long for a sign")["ok"], "nor one that does not fit the sign")
	check(s.name_base("  Low\n  Water ")["ok"], "then it can be named")
	same(HomeDimension.place(s), "Low Water", "and the spaces are tidied")
	check(s.name_base("Low Ford")["ok"], "and named again the same day")
	s.wait_until_dawn()
	check(not s.name_base("Other")["ok"], "but not after dawn")
	same(HomeDimension.place(GameSession.from_dict(s.to_dict())), "Low Ford", "it is there after loading")


func _sign() -> void:
	var s: GameSession = account(506)
	calm(s)
	s.floors_cleared = 3
	var lost: HeroData = s.heroes[4]
	s.heroes.erase(lost)
	s.memorial.record_death(lost, "x", s.clock.day(), "x", 3)
	var new: HeroData = s.heroes[3]
	new.arrived_day = s.clock.day() + 5
	s.name_base("%s's Rest" % lost.given_name())
	same(BaseLevel.named_for(s).get("dead", {}).get("id", ""), lost.hero_id, "a name on the sign is found among the dead")
	s.named_day = 0
	var before: Array = s.heroes.map(func(h: HeroData) -> float: return h.loyalty)
	BaseLevel.dawn(s)
	check(s.heroes[0].loyalty > before[0] and s.heroes[1].loyalty > before[1], "whoever knew them is moved")
	same(new.loyalty, before[3], "whoever came later is not")
	before[0] = s.heroes[0].loyalty
	BaseLevel.dawn(s)
	same(s.heroes[0].loyalty, before[0], "and it happens once")
	var t: GameSession = account(507)
	calm(t)
	t.floors_cleared = 3
	t.name_base(t.heroes[2].given_name())
	t.named_day = 0
	var trust: float = t.heroes[2].loyalty
	BaseLevel.dawn(t)
	check(t.heroes[2].loyalty > trust, "somebody living likes to see theirs")


## A save from before all this.
func _old_save() -> void:
	var s: GameSession = account(508)
	s.floors_cleared = 5
	var d: Dictionary = s.to_dict()
	for k: String in ["rank_hidden", "base_level", "base_name", "named_day", "name_read"]:
		d.erase(k)
	var back: GameSession = GameSession.from_dict(d)
	same([back.base_level, back.rank_known(), back.base_name], [BaseLevel.level(s), true, ""], "an older save has its level, its difficulty and no name")
	var had: int = back.notes.size()
	back.note_level()
	same(back.notes.size(), had, "and nobody announces what it had long reached")
