extends TestCase


func title() -> String:
	return "Stage 1: combat depth"


func run() -> void:
	_old_saves()
	_places()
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


static func play(sim: CombatSimulator, seconds: float) -> void:
	for i: int in int(seconds / CombatSimulator.DT):
		if sim.outcome == "":
			sim.tick()


func _places() -> void:
	var total: float = 0.0
	for i: int in 6:
		total += OverlapRun.hero_share(raid(100 + i * 37, 1 + i % 3))
	check(total / 6.0 < 0.06, "people keep to places where the camera sees them", "%.1f%% more than half covered" % (total / 6.0 * 100.0))
	# Four fighters on one target end up on four different places
	var s: GameSession = raid(140, 3)
	var boss: CombatUnit = s.raid.the_boss()
	for m: CombatUnit in s.raid.living(1):
		m.dead = m != boss
	boss.max_hp = 1.0e6
	boss.hp = boss.max_hp
	boss.guard = 0.0
	for u: CombatUnit in s.raid.living(0):
		u.max_hp = 1.0e6
		u.hp = u.max_hp
	play(s.raid, 9.0)
	var taken: Dictionary = {}
	var twice: int = 0
	for u: CombatUnit in s.raid.living(0):
		var k: String = "%s %d" % [u.style == "melee", u.slot]
		twice += int(taken.has(k) and u.slot >= 0)
		taken[k] = true
	same(twice, 0, "no two people make for the same place round the boss")
