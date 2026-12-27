extends SceneTree
## Balance report, not a pass/fail test. Plays many accounts and prints how they went.
##   godot --headless --path . --script res://tests/Soak.gd -- [accounts] [difficulty] [from_seed]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = int(a[0]) if a.size() > 0 else 20
	var diff: String = a[1] if a.size() > 1 else "Standard"
	var from: int = int(a[2]) if a.size() > 2 else 1
	var bot_script: GDScript = load("res://tests/Bot.gd")
	var session_script: GDScript = load("res://core/GameSession.gd")
	for mode: Array in [["first try, no orders", false, false], ["first try, orders", true, false], ["trained, no orders", false, true], ["trained, orders", true, true]]:
		var stats: Dictionary = {}
		var cleared: int = 0
		var days: float = 0.0
		var dead_all: int = 0
		var promos: int = 0
		var fused: int = 0
		var awake: int = 0
		var refusals: int = 0
		for i: int in n:
			var s: Object = session_script.create(from + i, diff)
			var bot: Object = bot_script.new(s, mode[1])
			bot.manage()
			var tries: int = 0
			while s.floors_cleared < 3 and tries < 25 and s.clock.day() < 30:
				bot.manage()
				var f: int = s.floors_cleared + 1
				if mode[2] and bot.average_level() < [0, 0, 3, 7][f] and s.floors_cleared >= 1:
					# Patrol one floor below and rest until ready
					var p: Dictionary = bot.go(s.floors_cleared)
					bot.manage()
					s.wait_until_dawn()
					tries += 1
					if p.is_empty():
						s.wait_until_dawn()
					continue
				var r: Dictionary = bot.go(f)
				tries += 1
				if not r.is_empty():
					var k: Dictionary = stats.get_or_add(f, {"n": 0, "clear": 0, "wipe": 0, "evac": 0, "dead": 0, "sec": 0.0, "hurt": 0})
					k["n"] += 1
					k["sec"] += r["seconds"]
					k["dead"] += r["dead"].size()
					k["hurt"] += r["injured"].size()
					k[{"clear": "clear", "wipe": "wipe", "evacuated": "evac"}[r["outcome"]]] += 1
					for e: Dictionary in r["timeline"]:
						fused += int(e["kind"] == "fusion")
						awake += int(e["kind"] == "awaken")
						refusals += int(e["kind"] == "refusal")
				bot.manage()
				s.wait_until_dawn()
				for h: Object in s.heroes.duplicate():
					if s.start_promotion(h.hero_id)["ok"]:
						promos += 1
						s.conclude_promotion()
						break
			cleared += int(s.floors_cleared >= 3)
			days += s.clock.day()
			dead_all += s.memorial.fallen.size()
		print("== %s, %s: %d of %d accounts cleared Floor 3, %.1f days, %.1f dead each, %d promotions tried, %d fusions, %d engravings, %d refusals" % [diff, mode[0], cleared, n, days / n, float(dead_all) / n, promos, fused, awake, refusals])
		for f: int in stats:
			var k: Dictionary = stats[f]
			print("   Floor %d: %3d runs  clear %3d%%  wipe %3d%%  evac %3d%%  dead/run %.2f  hurt/run %.2f  %.0f s" % [f, k["n"], 100 * k["clear"] / k["n"], 100 * k["wipe"] / k["n"], 100 * k["evac"] / k["n"], float(k["dead"]) / k["n"], float(k["hurt"]) / k["n"], k["sec"] / k["n"]])
	quit()
