extends "res://tests/cases/TestCase.gd"
## What the page of somebody says is new about them.


func title() -> String:
	return "Since you last looked"


func run() -> void:
	var s: GameSession = account(9601, 4)
	var h: HeroData = s.heroes[0]
	same(Since.look(s, h), [] as Array[String], "the first time there is nothing to compare")
	same(Since.look(s, h), [] as Array[String], "and nothing when nothing has happened")
	h.level += 2
	h.persistent_injuries.append("torn_leg")
	h.injury_hours["torn_leg"] = 10.0
	h.stress += 30.0
	h.expeditions += 1
	h.kills += 3
	s.bonds.bind(h, s.heroes[1], "bonded", "t", "t")
	var l: Array[String] = Since.look(s, h)
	for part: String in ["Level %d" % h.level, "New: ", "strained", "1 more time in the Tower", "3 who", s.heroes[1].given_name()]:
		check(l.any(func(x: String) -> bool: return x.contains(part)), "it says: " + part, str(l))
	same(Since.look(s, h), [] as Array[String], "once")
	h.persistent_injuries.erase("torn_leg")
	h.weapon["name"] = "Another One"
	l = Since.look(s, h)
	check(l.any(func(x: String) -> bool: return x.begins_with("Healed")) and l.any(func(x: String) -> bool: return x.contains("Another One")), "healed, and a new weapon", str(l))
	var t: GameSession = GameSession.from_dict(s.to_dict())
	same(Since.look(t, t.heroes[0]), [] as Array[String], "what was seen is in the save")
	s.heroes.erase(s.heroes[1])
	check(not Since.look(s, h).is_empty(), "somebody who is gone is missed")
	finished = true
