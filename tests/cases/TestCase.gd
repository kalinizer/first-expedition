class_name TestCase extends RefCounted
## Base for one group of checks. Set finished at the very end of run().

var suite: SceneTree
var finished: bool = false


func title() -> String:
	return "?"


func check(ok: bool, what: String, detail: String = "") -> void:
	suite.call("report", ok, what, detail)


func same(got: Variant, want: Variant, what: String) -> void:
	check(typeof(got) == typeof(want) and got == want, what, "got %s, wanted %s" % [got, want])


func near(got: float, want: float, what: String, slack: float = 0.0001) -> void:
	check(absf(got - want) <= slack, what, "got %s, wanted %s" % [got, want])


## A new account with its first pulls made.
static func account(seed_value: int, pulls: int = 5, difficulty: String = "Standard") -> GameSession:
	var s: GameSession = GameSession.create(seed_value, difficulty)
	s.citadel.gold = maxi(s.citadel.gold, pulls * 1000 + 1000)
	for i: int in pulls:
		s.summon("normal")
	return s


static func ids(s: GameSession, count: int = 5) -> Array[String]:
	var out: Array[String] = []
	for h: HeroData in s.heroes.slice(0, count):
		out.append(h.hero_id)
	return out


## Everybody willing, no old wars, so a raid can start whatever the seed rolled.
static func calm(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		h.loyalty = 60.0
		h.stress = 10.0
	for t: Dictionary in s.bonds.ties:
		t["settled"] = true


static func raid(seed_value: int, floor_num: int = 1) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.floors_cleared = floor_num - 1
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	return s


static func bytes(s: GameSession) -> PackedByteArray:
	return var_to_bytes(s.to_dict())


## Trains somebody to a level the way the game does, with a promotion whenever they can go no further.
static func raise_to(h: HeroData, level: int) -> void:
	while h.level < level:
		if h.at_level_cap():
			if level <= 10:
				return
			PromotionEngine.ascend(h)
			h.stress = 0.0
		h.gain_xp(h.xp_to_next())
