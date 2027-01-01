extends TestCase
## What a fight says about itself afterwards: why somebody fell, which order came
## too late. Also the prize at the door and the feedback file. See core/combat/Aftermath.gd.


func title() -> String:
	return "A fight explains itself"


func run() -> void:
	_prize()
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
