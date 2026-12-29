class_name PlanTrialRun extends RefCounted
## The body of tests/PlanTrial.gd, apart because it names project classes.


## Every plan gets the same accounts and the same fight streams.
static func plans(s: GameSession, floor_num: int) -> Dictionary:
	var ids: Array[String] = TestCase.ids(s)
	var melee: Array[String] = []
	var others: Array[String] = []
	for id: String in ids:
		(melee if s.hero(id).weapon_row()["style"] == "melee" else others).append(id)
	var spots: Dictionary = {1: Vector2(13, 3.0), 2: Vector2(11.5, 2.4), 3: Vector2(12, 3.2)}
	var all: Callable = func(who: Array[String], what: String) -> Dictionary:
		var d: Dictionary = {}
		for id: String in who:
			d[id] = what
		return d
	var trap: Array[String] = melee.slice(0, 2) if melee.size() > 2 else others.slice(0, 2)
	return {
		"no plan": {},
		"line": {"formation": "line", "groups": [], "aggro": {}},
		"wedge": {"formation": "wedge", "groups": [], "aggro": {}},
		"column": {"formation": "column", "groups": [], "aggro": {}},
		"aggro ranged": {"formation": "loose", "groups": [], "aggro": all.call(ids, "ranged")},
		"aggro weakest": {"formation": "loose", "groups": [], "aggro": all.call(ids, "weakest")},
		"aggro boss": {"formation": "loose", "groups": [], "aggro": all.call(ids, "boss")},
		"aggro guard": {"formation": "loose", "groups": [], "aggro": all.call(melee, "guard")},
		"ambush of two": {"formation": "loose", "groups": [{"heroes": trap, "path": [spots.get(floor_num, Vector2(12, 3))], "ambush": true}], "aggro": {}},
		"ambush of all": {"formation": "loose", "groups": [{"heroes": ids, "path": [spots.get(floor_num, Vector2(12, 3))], "ambush": true}], "aggro": {}},
		"hold back": {"formation": "loose", "groups": [{"heroes": ids, "path": [Vector2(2.5, 6.5)], "ambush": true}], "aggro": {}},
	}


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 12
	var level: int = int(a[1]) if a.size() > 1 else 1
	var from: int = int(a[2]) if a.size() > 2 else 1
	var floors: String = a[3] if a.size() > 3 else "23"
	# "23" is Floors 2 and 3, "8,9,10" the higher ones
	var asked: PackedStringArray = floors.split(",") if floors.contains(",") or int(floors) == 10 else PackedStringArray(Array(floors.split("")))
	for f: int in range(1, TowerGenerator.top_floor() + 1):
		if not asked.has(str(f)):
			continue
		print("Floor %d, level %d, %d fights each" % [f, level, n])
		for name: String in plans(TestCase.account(1), f):
			if a.size() > 4 and name != "no plan" and not name.contains(a[4]):
				continue
			var won: int = 0
			var dead: int = 0
			var left: float = 0.0
			var secs: float = 0.0
			for i: int in n:
				var s: GameSession = TestCase.account(from + i * 37)
				TestCase.calm(s)
				s.citadel.levels["tactics"] = 1
				s.floors_cleared = f - 1
				for h: HeroData in s.heroes:
					TestCase.raise_to(h, level)
				s.start_expedition(f, TestCase.ids(s), s.heroes[0].hero_id, plans(s, f)[name])
				var bot: TestBot = TestBot.new(s)
				bot.evacuates = false
				while s.raid.outcome == "" and s.raid.ticks < 14000:
					s.raid.tick()
					if s.raid.ticks % 6 == 0:
						bot._command(s.raid)
				won += int(s.raid.outcome == "clear")
				secs += s.raid.time
				for u: CombatUnit in s.raid.units:
					if u.team == 0:
						dead += int(u.dead)
						left += maxf(u.ratio(), 0.0) / 5.0
			print("   %-14s won %3d%%  dead %.2f  health left %2d%%  %3d s" % [name, roundi(100.0 * won / n), float(dead) / n, roundi(100.0 * left / n), roundi(secs / n)])
