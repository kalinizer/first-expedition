extends SceneTree
## Balance report, not a pass/fail test. Plays many accounts and prints how they went.
##   godot --headless --path . --script res://tests/Soak.gd -- [accounts] [difficulty] [from_seed] [modes]
## A fourth argument picks modes by number, for example 13 for the two with orders.
## "fresh" goes straight up the Tower whenever it has five people; "trained" patrols and drills first. "no orders" never touches the
## fight, so the gap between the two is what the Master's orders are worth.

const MODES: Array[Array] = [["fresh, no orders", false, false], ["fresh, orders", true, false],
	["trained, no orders", false, true], ["trained, orders", true, true]]
## Average squad level the trained bot waits for before trying each floor. The harder seeds need more.
const READY_LEVEL: Dictionary = {"Standard": [0.0, 0.0, 3.0, 7.0], "Hardcore": [0.0, 0.0, 5.0, 11.0], "Unmeasurable": [0.0, 0.0, 5.0, 11.0]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = int(a[0]) if a.size() > 0 else 20
	var diff: String = a[1] if a.size() > 1 else "Standard"
	var from: int = int(a[2]) if a.size() > 2 else 1
	for m: int in MODES.size():
		if a.size() > 3 and not a[3].contains(str(m)):
			continue
		var mode: Array = MODES[m]
		var t: Dictionary = {}
		for i: int in n:
			_play(from + i, diff, mode, t)
		_print(diff, mode[0], n, t)
		print("JSON ", JSON.stringify({"mode": mode[0], "n": n, "t": t}))
	quit()


func _add(t: Dictionary, key: String, v: float = 1.0) -> void:
	t[key] = float(t.get(key, 0.0)) + v


func _play(seed_value: int, diff: String, mode: Array, t: Dictionary) -> void:
	var s: Object = load("res://core/GameSession.gd").create(seed_value, diff)
	load("res://core/world/HomeDimension.gd").begin(s)    # as a new account in the game gets
	var bot: Object = load("res://tests/Bot.gd").new(s, mode[1])
	var tries: int = 0
	var tried: Dictionary = {}
	var broke_at: int = -1
	var fused: bool = false
	bot.manage()
	while s.floors_cleared < 3 and tries < 30:
		bot.manage()
		if broke_at >= 0 and s.heroes.size() >= 5:
			_add(t, "rebuilds")
			_add(t, "rebuild_days", s.clock.day() - broke_at)
			broke_at = -1
		var f: int = s.floors_cleared + 1
		tries += 1
		var weak: bool = s.heroes.size() < 5
		var patrol: bool = f > 1 and (weak or (mode[2] and bot.average_level() < READY_LEVEL[diff][f]))
		var r: Dictionary = bot.go((1 if weak or bot.average_level() < 3.0 else f - 1) if patrol else f)
		if not r.is_empty():
			var p: String = "p" if patrol else "f%d" % f
			var win: bool = r["outcome"] == "clear"
			_add(t, p + "_n")
			_add(t, p + "_" + str(r["outcome"]))
			_add(t, p + "_dead", r["dead"].size())
			_add(t, p + "_hurt", r["injured"].size())
			if win:
				_add(t, p + "_win_s", r["seconds"])
			if not patrol and not tried.has(f):
				tried[f] = true
				_add(t, p + "_first_n")
				_add(t, p + "_first_clear", float(win))
				_add(t, p + "_first_dead", r["dead"].size())
			for e: Dictionary in r["timeline"]:
				match e["kind"]:
					"refusal":
						_add(t, "refuse " + str(e["tag"]))
					"fusion", "awaken", "panic", "shatter", "ambush", "guard":
						_add(t, e["kind"])
						fused = fused or e["kind"] == "fusion"
		if s.heroes.size() < 5 and broke_at < 0:
			broke_at = s.clock.day()
		bot.manage()
		s.wait_until_dawn()
		if not s.decision.is_empty():
			bot.manage()
		for h: Object in s.heroes.duplicate():
			var g: float = load("res://core/citadel/PromotionEngine.gd").grit(h)
			if g >= 0.55 and s.start_promotion(h.hero_id)["ok"]:
				_add(t, "promo_n")
				_add(t, "promo_ok", float(s.trial["success"]))
				s.conclude_promotion()
				break
	for h: Object in s.heroes:
		fused = fused or not h.fused_skills.is_empty()
	_add(t, "cleared", float(s.floors_cleared >= 3))
	_add(t, "cleared_fused", float(s.floors_cleared >= 3 and fused))
	_add(t, "stuck", float(s.floors_cleared < 3 and s.heroes.is_empty()))
	_add(t, "days", s.clock.day())
	_add(t, "fallen", s.memorial.fallen.size())


func _print(diff: String, mode: String, n: int, t: Dictionary) -> void:
	print("== %s, %s: %d of %d accounts cleared Floor 3, %.1f days, %.1f dead each" % [
		diff, mode, int(t.get("cleared", 0)), n, float(t["days"]) / n, float(t["fallen"]) / n])
	for f: String in ["f1", "f2", "f3", "p"]:
		var k: float = float(t.get(f + "_n", 0.0))
		if k > 0.0:
			var w: float = float(t.get(f + "_clear", 0.0))
			print("   %s  runs %d  clear %d%%  wipe %d%%  evacuated %d%%  dead/run %.2f  hurt/run %.2f  %.0f s a win" % [
				{"f1": "Floor 1", "f2": "Floor 2", "f3": "Floor 3", "p": "Patrols"}[f], int(k), roundi(100.0 * w / k),
				roundi(100.0 * float(t.get(f + "_wipe", 0.0)) / k), roundi(100.0 * float(t.get(f + "_evacuated", 0.0)) / k),
				float(t.get(f + "_dead", 0.0)) / k, float(t.get(f + "_hurt", 0.0)) / k, float(t.get(f + "_win_s", 0.0)) / maxf(w, 1.0)])
