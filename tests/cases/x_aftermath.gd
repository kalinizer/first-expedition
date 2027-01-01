extends TestCase
## What a fight says about itself afterwards: why somebody fell, which order came
## too late. Also the prize at the door and the feedback file. See core/combat/Aftermath.gd.


func title() -> String:
	return "A fight explains itself"


func run() -> void:
	_prize()
	_feedback()
	finished = true


func _prize() -> void:
	var s: GameSession = account(5)
	s.floors_cleared = 4
	var at_five: Array[String] = Prize.once(s, 5)
	var star: int = int(StarRoad.table()["writs"]["5"])
	check(at_five.any(func(l: String) -> bool: return l.contains("writ") and l.contains(str(star))), "the writ on Floor 5 is seen at the door", str(at_five))
	s.floors_cleared = 5
	check(Prize.once(s, 5).is_empty(), "and not promised again once it is taken")
	check(Prize.once(s, 7).is_empty(), "a floor with nothing extra says nothing")


func _feedback() -> void:
	var s: GameSession = raid(5)
	var at: Vector2 = s.raid.living(0)[0].pos
	s.rally_flare(at)
	s.raid.tick()
	var text: String = Report.feedback(s, "  The door would not open. ")
	check(text.contains("build " + Report.build()) and text.contains("seed %d" % s.root) and text.contains("floor 1"), "build, seed and floor", text)
	check(text.contains("flare") and text.contains("The door would not open."), "the orders of the fight and what was written", text)
	var named: bool = s.heroes.any(func(h: HeroData) -> bool: return text.contains(h.hero_name))
	check(not named, "nobody of the account is named")
	check(Report.feedback(null, "x").contains("x"), "on the title screen too")
	var path: String = Report.save_feedback(s, "saved")
	check(path != "" and FileAccess.get_file_as_string(path).contains("saved"), "it is a file on the device", path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
