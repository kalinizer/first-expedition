extends RefCounted
## Not a test: the same squads through the same floors without a history, with one, and with its holders for and against them.
## godot --headless --path . --script res://tests/LoreBalanceRun.gd -- <first seed> <seeds>


func run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var floors: Array[int] = [2, 4, 6, 8, 10, 12, 13, 15, 17, 19, 22, 24]
	var out: Dictionary = {}
	for i: int in range(int(a[0]), int(a[0]) + int(a[1])):
		var f: int = floors[i % floors.size()]
		for way: String in ["off", "even", "hostile", "friendly"]:
			var s: GameSession = GameSession.create(9000 + i, "Standard")
			HomeDimension.begin(s)
			s.lived = way != "off"
			s.citadel.gold = 90000
			for n: int in 6:
				s.summon("normal")
			s.decision = {}
			var level: int = maxi(int(TowerGenerator.blueprint(s.root, f, "Standard").level) + 2, f * 2)
			for h: HeroData in s.heroes:
				while h.level < level:
					if h.at_level_cap():
						PromotionEngine.ascend(h)
					h.gain_xp(h.xp_to_next())
				h.loyalty = 80.0
				h.stress = 0.0
			s.floors_cleared = f - 1
			if way != "off":
				Lore.please(s, Remnants.place(s.root, f)["holder"], {"even": 0, "hostile": -4, "friendly": 4}[way])
			var five: Array[String] = []
			five.assign(s.heroes.slice(0, 5).map(func(h: HeroData) -> String: return h.hero_id))
			var r: Dictionary = s.start_expedition(f, five, five[0])
			if not r["ok"]:
				print("no: ", f, " ", r["reason"])
				continue
			while s.raid.outcome == "" and s.raid.ticks < 12000:
				s.raid.tick()
			var row: Array = out.get_or_add(way, [0, 0, 0])
			row[0] += 1
			row[1] += int(s.raid.outcome == "clear")
			row[2] += s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead).size()
	print("LORE [fights, won, dead] ", JSON.stringify(out))
