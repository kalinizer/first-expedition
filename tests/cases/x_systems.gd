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
	_talent()
	_ties()
	_bleed()
	_classes()
	_names()
	_worlds_end()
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
	s.floors_cleared = RivalMasters.BOARD_FROM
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


func _talent() -> void:
	var s: GameSession = account(431)
	calm(s)
	var h: HeroData = s.heroes[0]
	h.is_anomaly = false
	for o: HeroData in s.heroes:
		o.is_anomaly = false
		o.trait_known = false
	h.growth_ceiling = 5
	h.dormant_engraving = "ember_heart"
	h.artisan_aptitudes["blacksmithing"] = 80
	var a: Dictionary = s.appraise(h.hero_id)
	check(a["found"] == 0 and a["trades"]["blacksmithing"] == -1 and a["engraving"] == "unknown" and a["hint"] != "", "at first nothing is known, and the game says how to learn more")
	s._learn_trade(h, "blacksmithing", 8)
	a = s.appraise(h.hero_id)
	check(a["trades"]["blacksmithing"] >= 80 and a["best_trade"] == "blacksmithing" and s.notes[-1]["text"].contains("the forge"), "a day at the anvil shows a born smith")
	h.trait_known = true
	a = s.appraise(h.hero_id)
	check(a["ceiling"].size() == 2 and a["ceiling"][0] <= 5 and a["ceiling"][1] >= 5 and a["ceiling"][0] != a["ceiling"][1] and a["engraving"] == "asleep", "the yard shows about how far they can go")
	s.heroes[1].is_anomaly = true
	same(s.appraise(h.hero_id)["ceiling"], [5, 5], "the Anomaly knows exactly")
	var r: GameSession = raid(432)
	for u: CombatUnit in r.raid.living(0):
		u.lowest = 0.1
		u.hero.trait_known = false
	r.raid.outcome = "clear"
	var rep: Dictionary = r.finish_expedition()["report"]
	check(rep["seen"].size() == rep["survivors"].size() and r.heroes[0].trait_known and r.appraise(r.heroes[0].hero_id)["danger"] != "", "coming home from the edge shows what somebody is made of")


func _ties() -> void:
	var s: GameSession = rich(441, 6)
	s.bonds.ties.clear()
	s.bonds.closeness.clear()
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	a.trauma = "Orphaned"
	b.trauma = "Mentor"
	a.personality_traits.clear()          # the pasts alone, whatever else they are like
	b.personality_traits.clear()
	s.bonds.spend_time(a, b, 20.0)
	check(s.bonds.between(a.hero_id, b.hero_id).get("title", "") == "The Teacher" and s.bonds.ties[0]["a"] == b.hero_id, "a teacher and an orphan find each other in half the time")
	var c: HeroData = s.heroes[2]
	var d: HeroData = s.heroes[3]
	d.weapon = c.weapon.duplicate()
	c.star_rank = 1
	d.star_rank = 1
	c.level = 4
	d.level = 5
	check(s.bonds.may_be_rivals(c, d), "same weapon, same rank: they could be rivals")
	s.bonds.bind(c, d, "rivals", "Rivals", "x")
	check(not s.bonds.feuding(c.hero_id, d.hero_id) and s.bonds.rival_of(c.hero_id) == d.hero_id, "rivals are not enemies")
	check(force(s, "rivals_race") and s.resolve_decision("go")["ok"], "they race before breakfast")
	for i: int in 3:
		for h: HeroData in [c, d]:
			h.fatigue = 0.0
			h.persistent_injuries.clear()
			h.feats.erase("spar_day")
		check(s.spar(c.hero_id, d.hero_id)["ok"], "bout %d" % (i + 1))
	same(s.bonds.between(c.hero_id, d.hero_id)["title"], "Old Rivals", "three bouts make friends of them")
	var r: GameSession = raid(442)
	r.bonds.ties.clear()
	r.bonds.bind(r.heroes[0], r.heroes[1], "bonded", "x", "x")
	var u: CombatUnit = r.raid.unit(0)
	var o: CombatUnit = r.raid.unit(1)
	u.hero.stress = 90.0
	u.hero.composure = 20.0
	o.pos = u.pos + Vector2(1, 0)
	r.raid._tick_mind(u, 0.05, 0.0)
	var near_fear: float = u.fear
	o.pos = u.pos + Vector2(12, 0)
	u.panic = 0.0
	r.raid._tick_mind(u, 0.05, 0.0)
	near(u.fear - near_fear, 8.0, "a friend at your shoulder takes 8 points off fear", 0.01)
	var t: GameSession = rich(443, 6)
	t.bonds.ties.clear()
	var feuds: int = 0
	for i: int in 30:
		t.bonds.ties.clear()
		t.decision = {"id": "bullying", "subject": t.heroes[0].hero_id, "friend": t.heroes[1].hero_id, "values": {"subject": "A", "friend": "B"}, "title": "", "text": ""}
		t.resolve_decision("look_away")
		feuds += int(t.bonds.feuding(t.heroes[0].hero_id, t.heroes[1].hero_id))
	check(feuds > 3 and feuds < 20, "looking away from bullying sometimes makes enemies", str(feuds))


func _bleed() -> void:
	var habits: int = 0
	var haunted_once: GameSession = null
	for i: int in 40:
		var s: GameSession = rich(2000 + i, 3)
		var host: HeroData = s.heroes[0]
		var fodder: HeroData = s.heroes[1]
		host.personality_traits.assign(["Stoic"])
		fodder.personality_traits.assign(["Proud"])
		host.sanity = 40.0
		fodder.feats.erase("levied")
		var r: Dictionary = s.commit_synthesis(host.hero_id, fodder.hero_id)
		habits += int(host.has_trait("Proud"))
		if r["note"] == "Ego Fracture":
			haunted_once = s
	check(habits > 6 and habits < 28, "about four times in ten a habit comes through the Pad", str(habits))
	check(haunted_once != null and haunted_once.haunted.size() == 1, "a fractured mind is haunted")
	var h: HeroData = haunted_once.heroes[0]
	for i: int in 13:
		haunted_once._ghosts(DeterministicStream.new(i))
	check(haunted_once.haunted.is_empty() and h.sanity < 40.0 and haunted_once.notes.any(func(n: Dictionary) -> bool: return n["text"].contains("two places")), "for twelve nights, and it costs them")


func _classes() -> void:
	var r: GameSession = raid(451)
	var h: HeroData = r.heroes[0]
	h.weapon["kind"] = "sword"
	h.hero_class = "Warrior"
	h.stamina = 20.0
	h.skill_proficiencies["basic_shield"] = 12 * 6 * 7 / 2
	SkillFusionGraph.update_class(h)
	same(h.hero_class, "Knight", "a Warrior who lives behind a shield becomes a Knight")
	var p: HeroData = r.heroes[1]
	p.weapon["kind"] = "staff"
	p.equipped_weapon_durability = 100.0
	p.hero_class = "Mage"
	p.composure = 80.0
	p.skill_proficiencies["focus"] = 12 * 4 * 5 / 2
	SkillFusionGraph.update_class(p)
	same(p.hero_class, "Priest", "a calm Mage becomes a Priest")
	var u: CombatUnit = r.raid.unit(1)
	r.raid._refresh(u)
	u.cooldown = 0.0
	var hurt: CombatUnit = r.raid.unit(0)
	hurt.pos = u.pos + Vector2(1, 0)
	hurt.hp = hurt.max_hp * 0.3
	var before: float = hurt.hp
	check(r.raid._mend(u) and hurt.hp > before and not r.raid._mend(u), "and mends whoever is worst off, then has to wait")


func _names() -> void:
	var w: Dictionary = {"name": "Iron Longsword", "bosses": 1, "effects": {}}
	check(ForgeEngine.resonate(w, DeterministicStream.new(3)) and w["name"].begins_with("Iron Longsword, ") and float(w["effects"]["crit"]) == 0.02, "a weapon that kills a boss earns a name: %s" % w["name"])
	var named: String = w["name"]
	w["bosses"] = 9
	check(not ForgeEngine.resonate(w, DeterministicStream.new(4)) and w["name"] == named and float(w["effects"]["crit"]) == 0.02, "only one name, and it stops learning after four")


func _worlds_end() -> void:
	var s: GameSession = rich(461, 5)
	var w: DimensionData = s.world_of(s.heroes[0])
	s.heroes[0].composure = 80.0
	var stress: float = s.heroes[0].stress
	s.clock.hours = w.collapse_clock_ticks - 60
	s._dawn(DeterministicStream.new(1))
	check(s.notes.any(func(n: Dictionary) -> bool: return n["text"].contains("three days left") and n["text"].contains(w.world_name)), "three days before a world ends there is news of it")
	s.decision = {}
	s.clock.hours = w.collapse_clock_ticks
	s._dawn(DeterministicStream.new(2))
	check(s.heroes[0].stress > stress + 15.0 and s.heroes[0].feats.has("world_lost"), "its people are shaken, and the steady ones take it personally")
	check(bytes(GameSession.from_dict(bytes_to_var(bytes(s)))) == bytes(s), "and all of it survives a save")
