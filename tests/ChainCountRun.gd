class_name ChainCountRun extends RefCounted
## The body of tests/ChainCount.gd, apart because it names project classes.


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 40
	var from: int = int(a[1]) if a.size() > 1 else 1
	var pairs: bool = a.size() > 2 and a[2] == "pairs"      # the first two carry what one of the chains needs
	var seen: Dictionary = {}
	var time: float = 0.0
	for i: int in n:
		var s: GameSession = GameSession.create(from + i, "Standard")
		for k: int in 7:
			s.summon("normal")
		var floor_num: int = 4 + i % 7
		s.floors_cleared = floor_num - 1
		var ids: Array[String] = []
		for h: HeroData in s.heroes.slice(0, 5):
			h.loyalty = 80.0
			for k: int in floor_num * 2:         # as far as their stars allow
				h.gain_xp(h.xp_to_next())
			ids.append(h.hero_id)
		if pairs:
			var c: Dictionary = CombatRules.chains()[i % 3]
			s.heroes[0].weapon["kind"] = c["first"]["weapons"][0]
			s.heroes[1].weapon["kind"] = c["then"]["weapons"][0]
		if not s.start_expedition(floor_num, ids, ids[0])["ok"]:
			continue
		while s.raid.outcome == "" and s.raid.time < 400.0:
			s.raid.tick()
			for e: Dictionary in s.raid.events.slice(0, s.raid._told):
				if e["t"] in ["intercept", "restock", "topple", "chain", "part_break", "telegraph", "act"]:
					var key: String = e["t"] + (" " + str(e["id"]) if e["t"] in ["chain", "act"] else "") + ("" if e["t"] != "topple" else " ours" if s.raid.unit(e["uid"]).team == 0 else " theirs")
					seen[key] = int(seen.get(key, 0)) + 1
		time += s.raid.time
		seen["fights"] = int(seen.get("fights", 0)) + 1
		seen[s.raid.outcome] = int(seen.get(s.raid.outcome, 0)) + 1
	var keys: Array = seen.keys()
	keys.sort()
	for k: String in keys:
		print("%-32s %d" % [k, seen[k]])
	print("minutes %.1f" % (time / 60.0))
