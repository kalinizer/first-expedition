extends TestCase


func title() -> String:
	return "Node 4: what people do when nobody tells them to"


static func calm_ctx() -> Dictionary:
	return {"hour": 12, "panic": 0.0, "rations": 20.0, "overcrowded": false, "has_friend": false, "has_feud": false, "grieving": false}


func run() -> void:
	var s: GameSession = account(41)
	var h: HeroData = s.heroes[0]
	h.personality_traits.assign(["Loyal"])
	h.hunger = 20.0
	h.fatigue = 20.0
	h.stress = 20.0
	var base: Dictionary = LobbyUtilityAI.scores(h, calm_ctx())
	var ctx: Dictionary = calm_ctx()
	ctx["panic"] = 60.0
	var scared: Dictionary = LobbyUtilityAI.scores(h, ctx)
	check(scared["Train"] > base["Train"] and scared["Brood"] > base["Brood"], "after a synthesis, fear makes people train harder and brood more")
	ctx = calm_ctx()
	ctx["overcrowded"] = true
	check(LobbyUtilityAI.scores(h, ctx)["Petition"] > base["Petition"], "overcrowding makes them petition")
	ctx = calm_ctx()
	ctx["grieving"] = true
	check(LobbyUtilityAI.scores(h, ctx)["Mourn"] > 0.0 and base["Mourn"] == 0.0, "only the grieving mourn")
	ctx = calm_ctx()
	ctx["has_feud"] = true
	check(LobbyUtilityAI.scores(h, ctx)["Duel"] > 0.0 and base["Duel"] == 0.0, "only people with a feud pick a fight")
	h.hunger = 95.0
	h.station = "smithy"
	var top: String = ""
	var hungry: Dictionary = LobbyUtilityAI.scores(h, calm_ctx())
	for a: String in hungry:
		if top == "" or hungry[a] > hungry[top]:
			top = a
	same(top, "Eat", "a starving smith leaves the anvil to eat")
	h.hunger = 10.0
	check(LobbyUtilityAI.scores(h, calm_ctx())["Craft"] > 0.7, "a fed one works")
	ctx = calm_ctx()
	ctx["hour"] = 2
	h.fatigue = 50.0
	check(LobbyUtilityAI.scores(h, ctx)["Rest"] > LobbyUtilityAI.scores(h, ctx)["Craft"], "and sleeps at night")
	h.fatigue = 95.0
	h.station = "yard"
	check(LobbyUtilityAI.scores(h, calm_ctx())["Rest"] > LobbyUtilityAI.scores(h, calm_ctx())["Train"], "someone exhausted rests, whatever their post")

	_days()
	_ties()
	_grief()
	finished = true


func _days() -> void:
	var s: GameSession = account(42)
	var trainee: HeroData = s.heroes[0]
	s.assign_hero_to_station(trainee.hero_id, "yard")
	s.assign_hero_to_station(s.heroes[1].hero_id, "mess")
	var skill: int = int(trainee.skill_proficiencies[trainee.main_skill()])
	var seen: Dictionary = {}
	var bounded: bool = true
	var fed: bool = true
	for i: int in 24 * 6:
		s.advance_hour()
		for h: HeroData in s.heroes:
			seen[h.activity] = true
			for v: float in [h.hunger, h.fatigue, h.stress, h.loyalty, h.sanity, h.composure]:
				bounded = bounded and v >= 0.0 and v <= 100.0
			fed = fed and h.hunger < 95.0
	check(bounded, "six days: every need stays between 0 and 100")
	check(fed and s.citadel.rations > 0.0, "with one cook, five people never go hungry")
	check(seen.has("Eat") and seen.has("Rest") and seen.has("Train") and seen.has("Cook") and seen.has("Talk"), "they eat, rest, train, cook and talk without being told", str(seen.keys()))
	check(int(trainee.skill_proficiencies[trainee.main_skill()]) > skill + 60, "and the one in the yard gets better")
	var t: GameSession = account(43)
	var u: GameSession = account(43)
	t.heroes[0].station = "yard"
	u.heroes[0].station = "yard"
	u.heroes[1].station = "yard"
	u.heroes[1].star_rank = 3
	for i: int in 24 * 3:
		t.advance_hour()
		u.advance_hour()
	check(int(u.heroes[0].skill_proficiencies[u.heroes[0].main_skill()]) > int(t.heroes[0].skill_proficiencies[t.heroes[0].main_skill()]) * 1.3, "a 3-star in the yard teaches 1-stars much faster")
	var full: GameSession = account(44, 9)
	var room: GameSession = GameSession.from_dict(full.to_dict())
	room.heroes.pop_back()
	for i: int in 20:
		full.advance_hour()
		room.advance_hour()
	check(_stress(full, 8) > _stress(room, 8), "nine people in eight beds are more stressed than eight")
	var poor: GameSession = account(45)
	poor.citadel.gold = 0
	var trust: float = poor.heroes[0].loyalty
	poor.wait_until_dawn()
	check(poor.heroes[0].loyalty < trust and poor.citadel.gold >= 0, "unpaid wages cost trust, and gold never goes below zero")
	check(poor.clock.hour_of_day() == 6, "waiting ends at dawn")
	var broke: GameSession = account(46)
	broke.heroes[0].stress = 100.0
	var mind: float = broke.heroes[0].sanity
	broke.advance_hour()
	check(broke.heroes[0].stress < 100.0 and broke.heroes[0].sanity < mind, "at 100 stress someone breaks down, and it leaves a mark")


static func _stress(s: GameSession, n: int) -> float:
	var t: float = 0.0
	for h: HeroData in s.heroes.slice(0, n):
		t += h.stress
	return t


func _ties() -> void:
	var s: GameSession = account(47)
	var a: HeroData = s.heroes[1]
	var b: HeroData = s.heroes[4]
	for h: HeroData in s.heroes:
		h.loyalty = 50.0
	var pair: Array[String] = [a.hero_id, b.hero_id]
	check(s.squad_objections(pair, s.heroes[0].hero_id).values().has(Psyche.SWORN_ENEMY) and not s.start_expedition(1, pair, a.hero_id)["ok"], "sworn enemies will not go up together")
	s.heroes[0].loyalty = 75.0
	check(s.squad_objections([s.heroes[0].hero_id, a.hero_id, b.hero_id] as Array[String], s.heroes[0].hero_id).is_empty(), "unless a leader with 75 loyalty stands between them")
	s.heroes[0].loyalty = 74.0
	check(not s.squad_objections([s.heroes[0].hero_id, a.hero_id, b.hero_id] as Array[String], s.heroes[0].hero_id).is_empty(), "74 is not enough")
	check(s.duel(a.hero_id, b.hero_id)["ok"] and not s.bonds.feuding(a.hero_id, b.hero_id) and s.squad_objections(pair, "").is_empty(), "a duel settles it")
	check(not s.duel(a.hero_id, b.hero_id)["ok"], "and cannot be fought twice")
	var m: SocialBondManager = SocialBondManager.new()
	for i: int in 25:
		m.spend_time(s.heroes[0], s.heroes[3], 2.0)
	check(m.bonded_partners(s.heroes[0].hero_id).has(s.heroes[3].hero_id), "enough hours side by side make a friendship")


func _grief() -> void:
	var m: MemorialArchive = MemorialArchive.new()
	near(m.grief_factor(), 1.0, "an empty Archive eases nothing")
	for i: int in 5:
		m.enshrine({"name": "x", "owner": "y"})
	near(m.grief_factor(), 0.75, "five relics make grief 25% lighter, 5% each")
	check(not m.enshrine({}) and m.relics.size() == 5, "there are five places and no sixth")
