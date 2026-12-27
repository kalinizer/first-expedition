extends TestCase


func title() -> String:
	return "Stage 1: combat depth"


func run() -> void:
	_old_saves()
	finished = true


func _old_saves() -> void:
	var r: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_raid.sav")
	same(r["status"], IronmanSerializer.Status.OK, "a save from 0.1, taken in the middle of a fight, opens")
	var s: GameSession = GameSession.from_dict(r["data"])
	var n: int = 0
	while s.raid.outcome == "" and n < 20000:
		s.raid.tick()
		n += 1
	check(s.raid.outcome != "" and s.finish_expedition()["ok"], "and that fight can be played to its end")
