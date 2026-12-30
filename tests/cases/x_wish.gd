extends TestCase
## What the dying ask of a friend, and what keeping it or not does.


func title() -> String:
	return "Last wishes"


## A raid with somebody dead whose friend has seen it. kind is what they are to ask for.
func _after_a_death(kind: String, seed_value: int = 5) -> GameSession:
	for n: int in 60:
		var s: GameSession = account(seed_value + n, 6)
		calm(s)
		s.bonds.ties.clear()
		s.bonds.bind(s.heroes[0], s.heroes[1], "bonded", "Friends", "They are friends.")
		s.bonds.bind(s.heroes[0], s.heroes[5], "bonded", "Friends", "They are friends.")
		s.floors_cleared = 3
		s.start_expedition(4, ids(s).slice(0, 5), s.heroes[1].hero_id)
		var dead: CombatUnit = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero == s.heroes[0])[0]
		s.raid._kill_hero(dead, "goblin")
		s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero == s.heroes[1])[0].saw[dead.hero.hero_id] = 1.0
		s.raid.outcome = "evacuated"
		for u: CombatUnit in s.raid.in_it(0):
			u.gone = true
		s.finish_expedition()
		if not s.wishes.is_empty() and s.wishes[0]["kind"] == kind:
			s.decision = {}
			return s
	return null


## Another raid without a fight: this outcome, these people, everybody home.
func _raid(s: GameSession, floor_num: int, outcome: String, who: Array[String]) -> Dictionary:
	s.decision = {}
	s.cursors["RAID"] = int(s.cursors["RAID"]) + 1
	var r: Dictionary = {"floor": floor_num, "outcome": outcome, "survivors": who}
	LastWish.after(s, r)
	return r


func run() -> void:
	for kind: String in LastWish.table()["kinds"]:
		var s: GameSession = _after_a_death(kind)
		if s == null:
			check(false, "nobody ever asks for %s" % kind)
			continue
		var w: Dictionary = s.wishes[0]
		var h: HeroData = s.hero(w["who"])
		check(h != null and s.hero(w["dead"]) == null and s.report["wishes"].size() == 1, "%s: a friend who saw it is asked, and the evening says so: %s" % [kind, s.report["wishes"][0]["text"]])
		check(LastWish.line(s, h.hero_id) != "" and not LastWish.line(s, h.hero_id).contains("{") and LastWish.at_door(s, 4).size() == int(kind != "home"), "%s: it is on their page, and at the door of the floor it is about" % kind)
		var saved: String = var_to_str(s.to_dict())
		var back: GameSession = GameSession.from_dict(str_to_var(saved))
		same(var_to_str(back.wishes), var_to_str(s.wishes), "%s: a save keeps it" % kind)
		h.stress = 50.0
		_keep(s, w, kind)
		check(s.wishes.is_empty() and h.stress < 50.0 and h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "wish_kept"), "%s: kept, and it is lighter" % kind)
		h = back.hero(w["who"])
		h.stress = 50.0
		_break(back, back.wishes[0], kind)
		check(back.wishes.is_empty() and h.stress > 50.0 and h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "wish_broken"), "%s: not kept, and it stays" % kind)
		check(not "".join(back.memory_lines(h.hero_id)).contains("{"), "%s: the page can say it" % kind)
	var s: GameSession = _after_a_death("leave")
	s._remove(s.hero(s.wishes[0]["who"]))
	LastWish.dawn(s)
	check(s.wishes.is_empty(), "who gave the word is dead: nobody else has to keep it")
	var old: Dictionary = account(3, 3).to_dict()
	old.erase("wishes")
	check(GameSession.from_dict(old).wishes.is_empty(), "an old save has none")
	finished = true


func _keep(s: GameSession, w: Dictionary, kind: String) -> void:
	match kind:
		"floor":
			_raid(s, 4, "evacuated", [w["who"]])
			same(s.wishes.size(), 1, "being there is not enough")
			_raid(s, 4, "clear", [w["who"]])
		"home":
			for i: int in int(LastWish.table()["kinds"]["home"]["times"]):
				_raid(s, 2, "evacuated", [w["other"]])
		"leave":
			_raid(s, 2, "clear", [w["who"]])
			w["until"] = s.clock.day()
			LastWish.dawn(s)


func _break(s: GameSession, w: Dictionary, kind: String) -> void:
	match kind:
		"floor":
			w["until"] = s.clock.day()
			LastWish.dawn(s)
		"home":
			s._remove(s.hero(w["other"]))
			LastWish.dawn(s)
		"leave":
			_raid(s, 4, "clear", [w["who"]])
