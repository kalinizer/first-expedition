extends TestCase
## Armour, daggers and the Assassin, the Codex, carpenters, Gems for first clears.


func title() -> String:
	return "Craft: armour, the Assassin, the Codex, carpenters, first-clear Gems"


func run() -> void:
	_armour()
	_assassin()
	_codex()
	_carpenters()
	_gems()
	finished = true


func _armour() -> void:
	var s: GameSession = account(601, 5)
	calm(s)
	s.citadel.gold = 20000
	s.citadel.scrap = 50
	var smith: HeroData = s.heroes[1]
	smith.persistent_injuries.clear()
	s.assign_hero_to_station(smith.hero_id, "smithy")
	var r: Dictionary = s.forge_weapon("plate", 1.0)
	check(r["ok"] and s.citadel.armours.size() == 1 and s.citadel.armory.is_empty(), "the Smithy makes armour, and it hangs apart from the weapons")
	same([s.citadel.gold, s.citadel.scrap], [18500, 44], "plate costs three times what a sword does")
	check(str(r["weapon"]["mark"]).contains(smith.given_name()), "with its maker's mark")
	var h: HeroData = s.heroes[0]
	h.armour = {}
	var bare: Array[float] = _on_the_field(s, h)
	check(s.wear(h.hero_id, 0)["ok"], "somebody puts it on")
	var clad: Array[float] = _on_the_field(s, h)
	check(clad[0] > bare[0] + 2.0 and clad[1] < bare[1], "it turns blows and slows them down", "%s %s" % [bare, clad])
	same(h.visual["body"], "body_plate", "and it shows")
	h.star_rank = 2
	PromotionEngine.ascend(h)
	same(h.visual["body"], "body_plate", "a promotion does not take it off them")
	s.forge_weapon("leather", 0.0)
	s.wear(h.hero_id, 0)
	same(s.citadel.armours[0]["kind"], "plate", "what they wore goes back on the rack")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	check(back.heroes[0].armour == h.armour and back.citadel.armours == s.citadel.armours, "armour is saved")
	var d: Dictionary = s.to_dict()
	(d["citadel"] as Dictionary).erase("armours")
	for row: Dictionary in d["heroes"]:
		row.erase("armour")
	check(GameSession.from_dict(d).heroes[0].armour.is_empty(), "an older save opens without any")


func _on_the_field(s: GameSession, h: HeroData) -> Array[float]:
	var u: CombatUnit = CombatUnit.new()
	u.hero = h
	var c: GameSession = GameSession.from_dict(s.to_dict())
	c.start_expedition(1, ids(c, 3), c.heroes[0].hero_id)
	c.raid._refresh(u)
	return [u.armor, u.speed]


func _assassin() -> void:
	var s: GameSession = account(602, 5)
	calm(s)
	var h: HeroData = s.heroes[0]
	h.weapon["kind"] = "dagger"
	h.weapon["look"] = "knife"
	h.dexterity = 20.0
	h.skill_proficiencies["basic_dagger"] = 180
	h.skill_proficiencies["combat_instinct"] = 180
	SkillFusionGraph.update_class(h)
	same(h.hero_class, "Assassin", "a dagger, quick hands and instinct make an Assassin")
	s.start_expedition(1, ids(s), h.hero_id)
	var sim: CombatSimulator = s.raid
	var me: CombatUnit = null
	for u: CombatUnit in sim.units:
		if u.hero == h:
			me = u
	var guard: int = 0
	while sim.living(1).is_empty() and guard < 3000:
		sim.tick()
		guard += 1
	var foe: CombatUnit = sim.living(1)[0]
	var dealt: Array[float] = []
	for busy: bool in [false, true]:
		var total: float = 0.0
		for i: int in 200:
			foe.hp = 9999.0
			foe.target = me.uid if not busy else me.uid + 1
			sim._strike(me, foe, 1.0)
			total += 9999.0 - foe.hp
		dealt.append(total)
	check(dealt[1] > dealt[0] * 1.2, "whoever is busy with somebody else pays for it", str(dealt))
	check(int(h.feats.get("backstabs", 0)) >= 200, "and it counts towards Phantom Step")
	h.weapon["kind"] = "sword"
	check(not CombatSimulator._sly(me), "without a dagger they are nobody special")


func _codex() -> void:
	var s: GameSession = account(603, 4)
	for h: HeroData in s.heroes:
		h.engraving_awake = false
		h.dormant_engraving = ""
	same(Codex.catch_up(s).size(), 0, "nothing happened, nothing to read")
	s.floors_cleared = 2
	same(Codex.catch_up(s).size(), 2, "two tablets for two floors")
	same(Codex.catch_up(s).size(), 0, "and only once")
	var known: Array = (Tables.table("engravings")["engravings"] as Dictionary).keys()
	for i: int in 3:
		s.heroes[i].dormant_engraving = known[mini(i, 1)]       # the third has the same one as the second
		s.heroes[i].engraving_awake = true
	same(Codex.catch_up(s).size(), 2, "one Architect for each different Engraving")
	same(Codex.coordinates(s).count(-1), 5, "two figures of seven")
	s.heroes[0].remember({"kind": "promoted", "day": 1, "star": 3})
	for town: DimensionData in s.world["lands"][0]["towns"]:
		s.collapsed[town.dimension_id] = true
	same(Codex.catch_up(s).size(), 2, "a third star, and a land that ended")
	for p: Dictionary in s.codex:
		var e: Dictionary = Codex.entry(s, p["id"])
		check(str(e["name"]) != "" and str(e["text"]).length() > 40, "%s can be read" % p["id"])
	var back: GameSession = GameSession.from_dict(s.to_dict())
	check(back.codex == s.codex and Codex.coordinates(back) == Codex.coordinates(s), "pages are saved")
	var other: GameSession = account(604, 1)
	other.floors_cleared = 3
	var figures: Array = range(7).map(func(i: int) -> int: return Codex.figure(other, i))
	check(figures != range(7).map(func(i: int) -> int: return Codex.figure(s, i)), "another seed guards another number")
	var old: Dictionary = other.to_dict()
	old.erase("codex")
	same(Codex.catch_up(GameSession.from_dict(old)).size(), 3, "an older save catches up")


func _carpenters() -> void:
	var s: GameSession = account(605, 3)
	calm(s)
	s.citadel.levels["workshop"] = 1
	var h: HeroData = s.heroes[0]
	h.persistent_injuries.clear()
	h.artisan_aptitudes["carpentry"] = 80
	same(s.build_cost("barracks"), 3000, "nobody at the Workshop, full price")
	s.assign_hero_to_station(h.hero_id, "workshop")
	same(s.build_cost("barracks"), 2400, "a good carpenter saves a fifth")
	s.citadel.gold = 2400
	check(s.upgrade_facility("barracks")["ok"] and s.citadel.gold == 0, "and that is what it costs")


func _gems() -> void:
	var f: Dictionary = Tables.table("floors_1_20")["floors"]
	same([int(f["1"]["reward"]["gems"]), int(f["2"]["reward"]["gems"]), int(f["3"]["reward"]["gems"])], [100, 150, 500], "first clears pay Gems")
	near(float(Tables.table("floors_1_20")["patrol"].get("gems", 0.0)), 0.0, "patrols do not")
