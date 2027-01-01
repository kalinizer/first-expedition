class_name HomeTrialRun extends RefCounted
## The body of tests/HomeTrial.gd, apart because it names project classes.

const FRAME: float = 0.1


func run(tree: SceneTree) -> void:
	Sound.muted = true
	var gs: Node = tree.root.get_node("GameState")
	gs.autosave = false
	var main: Node = load("res://Main.tscn").instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	gs.new_account(4401, "Standard")
	main.screen.started.emit()
	gs.paused = true
	for row: Array in [[4401, 14], [77, 18], [9100, 22], [9100, 40]]:
		var s: GameSession = people(row[0], row[1])
		gs.session = s
		main._dress_citadel()
		var crowd: CitadelCrowd = main.crowd
		crowd.set_process(false)
		for id: String in crowd.actors.keys():
			crowd.actors.erase(id)
		var seen: Array[String] = []
		var cost: Array[float] = []
		var frames: int = 0
		while s.clock.day() < 4:
			s.decision = {}
			s.advance_hour()
			var hour: int = s.clock.hour_of_day()
			for i: int in 100:              # ten seconds: an hour at 1x
				var from: int = Time.get_ticks_usec()
				crowd._process(FRAME)
				if s.clock.day() >= 2:
					cost.append((Time.get_ticks_usec() - from) / 1000.0)
				frames += 1
				if (hour == 18 and i == 99 or hour == 19 and i == 50) and s.clock.day() >= 2:
					seen.append("%s %d of %d (free %d, chose to eat %d)" % ["19:00" if hour == 18 else "19:30", at_table(crowd), s.heroes.size(), s.heroes.filter(func(h: HeroData) -> bool: return Supper.comes(s, h)).size(), s.heroes.filter(func(h: HeroData) -> bool: return h.activity == "Eat").size()])
			await tree.process_frame
		print("  tables: %d seats for %d, at %s" % [crowd._board.room_for(), Supper.seats(s).size(), crowd._board._sites])
		cost.sort()
		var sum: float = 0.0
		for c: float in cost:
			sum += c
		print("TRIAL seed %d, %d people: at the table at seven, day 2 and 3: %s. Crowd per picture: mean %.2f ms, median %.2f, 95th %.2f" % [
			row[0], s.heroes.size(), ", ".join(seen), sum / cost.size(), cost[cost.size() / 2], cost[cost.size() * 95 / 100]])


static func people(seed_value: int, n: int) -> GameSession:
	var s: GameSession = GameSession.create(seed_value, "Standard")
	s.citadel.gems = 900000
	s.citadel.levels["barracks"] = 4
	s.citadel.extra_beds = 9999
	while s.heroes.size() < n:
		s.citadel.gold = 900000
		s.decision = {}
		if not s.summon("normal")["ok"]:
			break
	s.citadel.rations = 99999.0
	return s


static func at_table(crowd: CitadelCrowd) -> int:
	return crowd.actors.values().filter(func(a: Dictionary) -> bool: return a["do"] == "eat" and (a["path"] as Array).is_empty()).size()
