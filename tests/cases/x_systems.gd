extends TestCase
## The gaps closed from docs/GAPS.md.


func title() -> String:
	return "The rest of the document: fairy, rivals, dispatch, talent, bonds, meals, overtime, goals"


## Everything built, everyone fed, and money to spend.
static func rich(seed_value: int, pulls: int = 5) -> GameSession:
	var s: GameSession = account(seed_value, pulls)
	calm(s)
	for id: String in CitadelState.rows():
		s.citadel.levels[id] = maxi(1, s.citadel.level(id))
	s.citadel.gold = 60000
	s.citadel.gems = 3000
	s.citadel.scrap = 50
	s.citadel.stones = 10
	s.citadel.rations = 400.0
	return s


## Puts one event in front of the Master, whatever the morning would have chosen.
static func force(s: GameSession, id: String) -> bool:
	var found: Dictionary = {}
	for i: int in 40:
		found = CourtyardEvents._find(id, s, DeterministicStream.new(i))
		if not found.is_empty():
			break
	if found.is_empty():
		return false
	found["id"] = id
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["id"] == id:
			found["title"] = str(ev["title"]).format(found["values"])
			found["text"] = str(ev["text"]).format(found["values"])
	s.decision = found
	return true


func run() -> void:
	_fairy()
	_rivals()
	_dispatch()
	finished = true


func _fairy() -> void:
	var home: Dictionary = Tables.table("home")
	for quirk: String in home["quirks"]:
		var full: bool = true
		for moment: String in ["win", "death", "wipe", "refusal", "hurt", "promotion_ok", "promotion_lost", "synthesis", "dispatch", "breakdown", "dawn"]:
			full = full and not (home["voices"][quirk] as Dictionary).get(moment, []).is_empty()
		check(full, "a fairy who %s has something to say at every moment" % quirk)
	var s: GameSession = raid(401)
	while s.raid.outcome == "":
		s.raid.tick()
	var r: Dictionary = s.finish_expedition()["report"]
	check(r["fairy"] != "" and s.notes.any(func(n: Dictionary) -> bool: return n["text"] == r["fairy"]), "she speaks after an expedition: %s" % r["fairy"])
	var first: String = s.fairy_says("win")
	check(s.fairy_says("win") != first, "and never the same line twice running")
	s.floors_cleared = 3
	var warm: bool = false
	for i: int in 4:
		warm = warm or (home["warm"] as Array).has(s.fairy_says("dawn"))
	check(warm, "after three floors she sometimes forgets whom she works for")
	var t: GameSession = account(402)
	calm(t)
	t.heroes[0].equipped_weapon_durability = 10.0
	t.heroes[1].stress = 85.0
	var said: String = " ".join(t.squad_advice(1, ids(t)))
	check(said.contains("will not last") and said.contains("shaking"), "on a Standard seed she warns about a worn weapon and a shaking hand")
	t.difficulty = "Unmeasurable"
	same(t.squad_advice(1, ids(t)).size(), 0, "on a Hell seed she says nothing")


func _rivals() -> void:
	var s: GameSession = rich(411, 6)
	s.floors_cleared = 2
	s.clock.hours = 24 * 9 + 5
	var news: Array[Dictionary] = s.rival_news(7)
	check(news.size() > 6 and news.all(func(n: Dictionary) -> bool: return n["gained"] > 0 and n["text"] != ""), "the other Masters do things, and gain by them")
	same(news, s.rival_news(7), "and the news is the same however often it is read")
	check(force(s, "buyout") and s.decision["values"]["price"] >= 700, "a Tyrant wants to buy somebody")
	var who: String = s.decision["subject"]
	var gold: int = s.citadel.gold
	var price: int = s.decision["values"]["price"]
	check(s.resolve_decision("sell")["ok"] and s.hero(who) == null and s.citadel.gold == gold + price, "sold: the gold is here and they are not")
	check(s.sent_away.size() == 1 and s.sent_away[0]["id"] == who, "and somebody remembers where they went")
	check(force(s, "spare_people"), "a Grinder wants to eat somebody")
	var trust: float = s.heroes[0].loyalty
	check(s.resolve_decision("refuse")["ok"] and s.heroes[0].loyalty > trust, "refusing a Grinder is good for morale")
	var renown: int = 200
	s.renown = renown
	check(force(s, "pupil_match") and s.resolve_decision("accept")["ok"] and s.renown in [renown + 50, renown - 15], "a Purist's pupil is fought for renown")
	check(force(s, "war_table"), "a Tactician writes")
	var pupil: HeroData = s.hero(s.decision["subject"])
	var tactics: int = pupil.artisan_aptitudes["tactics"]
	s.resolve_decision("lesson")
	same(pupil.artisan_aptitudes["tactics"], mini(100, tactics + 6), "and there is something to learn from it")
	s.last_rank = 25
	s.renown = 100000
	s._board_moved()
	check(s.last_rank == 1 and s.notes[-1]["text"].begins_with("You are past"), "passing somebody on the board is news")


func _dispatch() -> void:
	var s: GameSession = rich(421, 6)
	s.floors_cleared = 3
	var h: HeroData = s.heroes[0]
	h.star_rank = 2
	h.level = 15
	s.heroes[1].star_rank = 2
	s.heroes[1].level = 15
	var o: Dictionary = s.dispatch_offer()
	check(o["open"] and o["ready"] == [h.hero_id, s.heroes[1].hero_id] and o["rival"] != "", "after the boss there is a contract, with a name on it and two people who fit")
	check(not s.dispatch_trainee(s.heroes[2].hero_id)["ok"], "a rookie is not wanted")
	s.bonds.ties.clear()
	s.bonds.bind(h, s.heroes[3], "bonded", "Friends", "")
	var friend: HeroData = s.heroes[3]
	var trust: float = friend.loyalty
	var gems: int = s.citadel.gems
	var second: String = s.heroes[1].hero_id
	check(s.dispatch_trainee(h.hero_id)["ok"] and s.citadel.gems == gems + 500 and s.hero(h.hero_id) == null, "a contract pays exactly 500 Gems and takes them for good")
	check(friend.loyalty < trust and s.bonds.bonded_partners(friend.hero_id).is_empty(), "whoever loved them does not thank you")
	check(not s.dispatch_trainee(second)["ok"] and s.dispatch_offer()["wait_hours"] == 72, "one contract in three days")
	s.clock.hours += 24 * 5
	var letter: String = "trainee_silence" if s.sent_away[0]["doctrine"] == "Synthesis Grinder" else "trainee_letter"
	check(force(s, letter) and s.resolve_decision({"trainee_letter": "read_out", "trainee_silence": "tell"}[letter])["ok"] and s.sent_away[0]["wrote"], "days later there is a letter, or there is not")
	check(not force(s, letter), "and only once")
	var back: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	check(bytes(back) == bytes(s), "contracts and letters survive a save")
