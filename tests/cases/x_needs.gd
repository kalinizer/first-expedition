extends TestCase
## What cannot wait, soonest first, and who is meant by "the cook". See Needs.


func title() -> String:
	return "Needs: soonest first, and who is meant"


func run() -> void:
	var s: GameSession = account(901, 8)
	s.citadel.rations = 200.0
	s.decision = {}
	for h: HeroData in s.heroes:
		h.stress = 10.0
		h.loyalty = 60.0
		h.hunger = 5.0
		h.fatigue = 5.0
		h.persistent_injuries.clear()
	check(Needs.list(s).is_empty(), "a good day asks for nothing", str(Needs.list(s)))
	s.heroes[2].stress = 90.0
	s.heroes[4].hunger = 95.0
	s.citadel.rations = 8.0
	var all: Array[Dictionary] = Needs.list(s)
	check(all[0]["id"] == s.heroes[4].hero_id, "whoever is starving comes first", str(all))
	check(all.any(func(n: Dictionary) -> bool: return n["id"] == s.heroes[2].hero_id) and all.any(func(n: Dictionary) -> bool: return n["id"] == "" and str(n["text"]).contains("food")), "then who is close to breaking, and the larder")
	var hours: Array = all.map(func(n: Dictionary) -> float: return n["hours"])
	var sorted: Array = hours.duplicate()
	sorted.sort()
	same(hours, sorted, "by how soon")
	s.heroes[1].add_injury("deep_gash", Wounds.SERIOUS, "a test")
	check(Needs.list(s).any(func(n: Dictionary) -> bool: return n["id"] == s.heroes[1].hero_id and str(n["text"]).contains("nobody has looked")), "a bad wound nobody has seen to")
	same(Needs.when(0.2), "now", "now")
	same(Needs.when(5.0), "5 h", "hours")
	same(Needs.when(49.0), "2 days", "days")
	s.heroes[3].station = "mess"
	s.heroes[6].profession = "Cook"
	var cooks: Array[HeroData] = Needs.meant(s, "the cook")
	check(cooks[0] == s.heroes[3] and cooks.has(s.heroes[6]), "the cook is whoever cooks here, and then whoever did at home")
	check(Needs.meant(s, s.heroes[5].given_name()).has(s.heroes[5]), "a name still finds them")
	same(Needs.meant(s, "hurt").size(), 1, "the one who is hurt")
	same(Needs.meant(s, "").size(), s.heroes.size(), "nothing asked is everybody")
	check(Needs.meant(s, "zzz").is_empty(), "and nonsense is nobody")
	finished = true
