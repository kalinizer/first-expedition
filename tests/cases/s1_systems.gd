extends TestCase


func title() -> String:
	return "Stage 1: gifts, stones, workshop, ruins, terraces, arena, tactics, rivals, mornings, old saves"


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


func run() -> void:
	_old_saves()
	_building()
	_gifts()
	_stones()
	_workshop()
	_ruins()
	_terraces()
	_arena()
	_practice()
	_rivals_and_home()
	_mornings()
	_not_again()
	_the_board()
	_weary()
	_saves()
	finished = true


func _old_saves() -> void:
	for f: String in ["base", "raid"]:
		var r: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_%s.sav" % f)
		check(r["status"] == IronmanSerializer.Status.OK, "the 0.1 %s save can be read" % f)
		var s: GameSession = GameSession.from_dict(r["data"])
		check(s.heroes.size() > 0 and not s.citadel.built("workshop") and s.citadel.built("yard"), "0.1 %s save: people are there, new buildings are not" % f)
		check(s.heroes.all(func(h: HeroData) -> bool: return h.taste != "" and h.terrace == 1), "0.1 %s save: everyone has a taste and a terrace" % f)
		if f == "raid":
			check(s.raid != null, "0.1 raid save: the fight goes on")
			while s.raid.outcome == "":
				s.raid.tick()
			check(s.finish_expedition()["ok"], "0.1 raid save: and can be finished")
		var again: GameSession = GameSession.from_dict(s.to_dict())
		check(bytes(again) == bytes(s), "0.1 %s save: written again and read back the same" % f)


func _building() -> void:
	var s: GameSession = account(21)
	calm(s)
	check(not s.assign_hero_to_station(s.heroes[0].hero_id, "workshop")["ok"], "nobody works in a workshop that is not there")
	s.citadel.gold = 3499
	check(not s.upgrade_facility("workshop")["ok"], "the workshop cannot be built with 3,499 gold")
	s.citadel.gold = 3500
	check(s.upgrade_facility("workshop")["ok"] and s.citadel.gold == 0, "it costs exactly the document's 3,500")
	for pair: Array in [["altar", 4000], ["quarters", 8000], ["arena", 6000], ["tactics", 7500], ["gifts", 5000]]:
		same(s.citadel.upgrade_cost(pair[0]), pair[1], "%s costs %d" % pair)
	check(s.assign_hero_to_station(s.heroes[0].hero_id, "workshop")["ok"], "now someone can work there")
	var beds: Array[int] = []
	s.citadel.gold = 60000
	beds.append(s.citadel.housing_cap() - s.citadel.extra_beds)          # the level of the base adds its own, see x_base
	while s.upgrade_facility("barracks")["ok"]:
		beds.append(s.citadel.housing_cap() - s.citadel.extra_beds)
	same(beds, [8, 12, 16, 20] as Array[int], "beds go 8, 12, 16, 20 and stop")
	same(s.summon_cost("normal"), 1000, "a summon costs 1,000 at plaza level 1")
	s.upgrade_facility("plaza")
	same(s.summon_cost("normal"), 950, "and 950 at level 2")
	check(s.summon("normal")["hero"].taste_known, "a better plaza tells you something about the arrival")


func _gifts() -> void:
	var s: GameSession = rich(31)
	var h: HeroData = s.heroes[0]
	h.taste = "Martial"
	h.taste_known = false
	h.loyalty = 40.0
	var r: Dictionary = s.give_gift(h.hero_id, "whetstone")
	check(r["ok"] and r["reaction"] == "loved" and h.taste_known, "the right gift is loved, and tells you why")
	near(h.loyalty, 46.0, "and is worth what the table says")
	check(not s.give_gift(h.hero_id, "honey_cakes")["ok"], "one gift a day")
	s.clock.hours += 24
	same(s.give_gift(h.hero_id, "honey_cakes")["reaction"], "liked", "a near miss is liked")
	s.clock.hours += 24
	same(s.give_gift(h.hero_id, "ink_and_paper")["reaction"], "cold", "a wrong one is not")
	check(not s.give_gift(h.hero_id, "warhorse_statue")["ok"], "the statue needs a better pavilion")
	s.citadel.levels["gifts"] = 2
	var traits: int = h.personality_traits.size()
	for i: int in 2:
		s.clock.hours += 24
		var gold: int = s.citadel.gold
		s.give_gift(h.hero_id, "warhorse_statue")
		same(gold - s.citadel.gold, 5000, "the Warhorse Statue costs 5,000 Gold")
	check(h.favorability >= 60.0 and h.personality_traits.size() > traits, "enough favour brings out a hidden trait", str(h.favorability))
	for t: String in Tables.table("gifts")["tags"]:
		check(s.gift_catalog().any(func(g: Dictionary) -> bool: return g["tag"] == t and g["locked"] == ""), "there is a gift for the %s" % t)


func _stones() -> void:
	var s: GameSession = rich(41)
	near(s.composition_chance(), 0.87, "87% with nobody at the altar")
	var a: HeroData = s.heroes[1]
	a.artisan_lineage_hook = ""
	s.assign_hero_to_station(a.hero_id, "altar")
	var plain: float = s.composition_chance()
	check(plain > 0.87, "an alchemist helps")
	a.artisan_lineage_hook = "plague_apothecary"
	near(s.composition_chance(), minf(0.98, plain + 0.05), "an apothecary who survived a plague adds 5%")
	check(not s.compose_stone()["ok"], "no stones, no stone")
	s.assign_hero_to_station(a.hero_id, "barracks")
	s.citadel.elements = {"fire": 4000, "water": 4000, "wind": 4000}
	s.citadel.stones = 0
	var worked: int = 0
	for i: int in 4000:
		worked += int(s.compose_stone()["success"])
	same(s.citadel.stones, worked, "every success is one Attribute Stone")
	same(s.citadel.elements["wind"], 0, "every try uses one of each")
	near(worked / 4000.0, 0.87, "4,000 tries come out near 87%", 0.02)
	var t: GameSession = raid(42)
	while t.raid.outcome == "":
		t.raid.tick()
	if t.raid.outcome == "clear":
		t.finish_expedition()
		check(t.citadel.elements.values().reduce(func(x: int, y: int) -> int: return x + y) > 0, "a first clear brings stones home")


func _workshop() -> void:
	var s: GameSession = rich(51)
	check(not s.craft_item("hunting_bow")["ok"], "an empty workshop makes nothing")
	var h: HeroData = s.heroes[0]
	s.assign_hero_to_station(h.hero_id, "workshop")
	var r: Dictionary = s.craft_item("hunting_bow")
	check(r["ok"] and r["weapon"]["kind"] == "bow" and r["weapon"]["mark"] == "Made by " + h.given_name(), "a bow, with its maker's name")
	var set_made: Dictionary = s.craft_item("shield_set")["weapon"]
	var before: float = h.effect("damage_taken")
	s.equip(h.hero_id, s.citadel.armory.find(set_made))
	near(h.effect("damage_taken") - before, -0.08, "the shield takes 8% off")
	check(s.craft_item("calming_potion")["ok"] and s.citadel.stock["calming_potion"] >= 1, "a potion goes on the shelf")
	h.stress = 60.0
	s.use_item(h.hero_id, "calming_potion")
	near(h.stress, 35.0, "and takes 25 stress off")
	h.add_injury("deep_gash")
	s.craft_item("healing_potion")
	check(s.use_item(h.hero_id, "healing_potion")["ok"] and h.persistent_injuries.is_empty(), "the other one closes a gash")
	s.craft_item("barricade")
	check(not s.use_item(h.hero_id, "barricade")["ok"], "a barricade is no use in bed")
	var shop: Dictionary = {}
	for i: Dictionary in s.combat_shop():
		shop[i["id"]] = i
	same(shop["field_barricade"]["price"], 0, "a barricade from the shelf is free in the Tower")
	check(int(shop["basic_riding"]["price"]) > 0, "a book is not")
	var smith: HeroData = s.heroes[1]
	s.assign_hero_to_station(smith.hero_id, "smithy")
	same(s.forge_weapon("sword", 0.5)["weapon"]["mark"], "Forged by " + smith.given_name(), "a forged weapon carries its smith")
	near(ForgeEngine.strike_bonus(0.35), 0.10, "the edge of the zone is worth 10%")
	near(ForgeEngine.strike_bonus(1.0), 0.25, "the middle is worth 25%")


func _ruins() -> void:
	var s: GameSession = rich(61)
	same(s.ruin_sites().size(), 3, "three ruins")
	check(not s.assign_hero_to_station(s.heroes[0].hero_id, "dig")["ok"], "nobody digs without a place to dig")
	check(not s.use_ruin("lost_forge")["ok"], "a buried ruin does nothing")
	for id: String in ["lost_forge", "bloodline_altar", "stasis_crypt"]:
		check(s.start_dig(id)["ok"], "digging starts at the %s" % id)
		check(not s.start_dig("stasis_crypt")["ok"], "one hole at a time")
		for i: int in 3:
			s.assign_hero_to_station(s.heroes[i].hero_id, "dig")
		var days: int = 0
		while s.ruin_state(id)["state"] != "open" and days < 20:
			s.wait_until_dawn()
			s.decision = {}
			calm(s)
			days += 1
		check(days >= 1 and days <= 9, "three people open the %s within nine days" % id, "%d days" % days)
		check(s.heroes.all(func(h: HeroData) -> bool: return h.station != "dig"), "and then put the shovels down")
	same(s.citadel.blueprints.size(), 1, "the forge teaches one plate when it opens")
	var kind: String = s.citadel.blueprints[0]
	s.assign_hero_to_station(s.heroes[0].hero_id, "smithy")
	var w: Dictionary = s.forge_weapon(kind, 1.0)["weapon"]
	check(w["blueprint"] and not (w["effects"] as Dictionary).is_empty(), "a weapon from a plate has something extra")
	s.use_ruin("lost_forge")
	same(s.citadel.blueprints.size(), 2, "a stone cleans another plate")
	var h: HeroData = s.heroes[2]
	h.dormant_engraving = "wind_read"
	h.engraving_awake = false
	h.feats["altar_visits"] = 5
	same(s.use_ruin("bloodline_altar", h.hero_id)["result"], "awake", "someone who keeps coming back is answered")
	check(h.engraving_awake and h.stress > 10.0, "it wakes, and it hurts")
	check(not s.use_ruin("bloodline_altar", s.heroes[1].hero_id)["ok"], "the altar needs a rest afterwards")
	s.citadel.stones = 10
	var r: Dictionary = s.use_ruin("stasis_crypt")
	var woken: HeroData = r["hero"]
	check(woken.star_rank >= 3 and woken.home_dimension_id == s.home["dimension"], "a survivor of three stars or more, from this world")
	same(s.world_of(woken).world_name, s.world["capital"], "from its first city, which stood where the settlement does")
	s.use_ruin("stasis_crypt")
	check(not s.use_ruin("stasis_crypt")["ok"], "there were two doors")


func _terraces() -> void:
	var s: GameSession = rich(71, 6)
	var up: HeroData = s.heroes[0]
	var down: HeroData = s.heroes[1]
	for i: int in 5:
		check(s.assign_terrace(s.heroes[i].hero_id, 3)["ok"], "room %d in the keep" % (i + 1))
	check(not s.assign_terrace(s.heroes[5].hero_id, 3)["ok"], "five rooms a level")
	s.assign_terrace(down.hero_id, 1)
	for h: HeroData in [up, down]:
		h.loyalty = 50.0
		h.station = "infirmary"
		h.stress = 10.0
	var before: int = s.daily_upkeep()
	for i: int in 24:
		s._do_hour(up, false, true, DeterministicStream.new(i))
		s._do_hour(down, false, true, DeterministicStream.new(i))
	near(up.loyalty - down.loyalty, 2.0, "a room in the keep is worth 2 loyalty a day", 0.05)
	s.assign_terrace(up.hero_id, 1)
	check(s.daily_upkeep() < before, "and costs more than a bed in the yard")
	var hurt: float = up.loyalty
	check(hurt < 50.0, "being sent back down is not forgotten")


func _arena() -> void:
	var s: GameSession = rich(81)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[2]
	a.trait_known = false
	b.trait_known = false
	var r: Dictionary = s.spar(a.hero_id, b.hero_id)
	check(r["ok"] and a.trait_known and b.trait_known and (r["revealed"] as Array).size() == 2, "a bout shows what both of them are")
	check(not s.spar(a.hero_id, s.heroes[3].hero_id)["ok"], "one bout a day each")
	s.citadel.levels["arena"] = 0
	check(not s.spar(s.heroes[3].hero_id, s.heroes[4].hero_id)["ok"], "and only in an arena")


func _practice() -> void:
	var s: GameSession = rich(91)
	var team: Array[String] = ids(s)
	var plan: Dictionary = {"formation": "wedge", "groups": [{"heroes": [team[0]], "path": [Vector2(6, 6)], "ambush": false}], "aggro": {}}
	s.citadel.levels["tactics"] = 0
	check(not s.start_expedition(1, team, team[0], plan)["ok"] and s.raid == null, "no plan without the Tactical Post")
	check(not s.start_mock(1, team, team[0])["ok"], "no practice either")
	s.citadel.levels["tactics"] = 1
	var people: Array = s.heroes.map(func(h: HeroData) -> Dictionary: return h.to_dict())
	check(s.start_mock(1, team, team[0], plan)["ok"], "practice starts")
	for i: int in 200:
		s.raid.tick()
	var kept: GameSession = GameSession.from_dict(s.to_dict())
	while s.raid.outcome == "":
		s.raid.tick()
	while kept.raid.outcome == "":
		kept.raid.tick()
	same(kept.raid.outcome, s.raid.outcome, "a saved practice ends the same way")
	check(not s.buy_in_raid("healing_draught", Vector2.ZERO)["ok"], "the shop does not deliver to a practice")
	var gold: int = s.citadel.gold
	var r: Dictionary = s.finish_expedition()["report"]
	check(r["mock"] and s.heroes.size() == 5 and s.floors_cleared == 0 and s.citadel.gold == gold, "nobody dies of it and nothing is won")
	var safe: bool = true
	for i: int in 5:
		safe = safe and s.heroes[i].level == people[i]["level"] and s.heroes[i].kills == people[i]["kills"] and s.heroes[i].persistent_injuries.is_empty()
	check(safe, "levels, kills and wounds stay where they were")
	check(s.mock.is_empty() and s.busy() == "", "and the base is open again")
	var hidden: int = s.floor_preview(2).enemy_squad_definitions.size()
	s.heroes[1].is_anomaly = true
	same(s.floor_preview(2, s.heroes[1].hero_id).enemy_squad_definitions.size(), hidden + 1, "only the Anomaly sees the ambush on Floor 2")
	s.heroes[1].station = "yard"
	s.heroes[0].star_rank = 1
	s.heroes[0].growth_ceiling = 5
	check(s.appraisal_eye().has(s.heroes[0].hero_id), "and sees who is worth raising")


func _rivals_and_home() -> void:
	var s: GameSession = account(101)
	var board: Array[Dictionary] = s.rankings()
	same(board.size(), 25, "24 rivals and you")
	var names: Dictionary = {}
	var kinds: Dictionary = {}
	var ordered: bool = true
	for i: int in board.size():
		names[board[i]["name"]] = true
		if not board[i]["you"]:
			kinds[board[i]["doctrine"]] = true
		ordered = ordered and (i == 0 or board[i - 1]["renown"] >= board[i]["renown"]) and board[i]["rank"] == i + 1
	check(names.size() == 25 and kinds.size() == 4 and ordered, "no two share a name, four doctrines, in order")
	check(board[24]["you"], "you start at the bottom")
	s.renown = 100000
	check(s.rankings()[0]["you"], "and can reach the top")
	var grows: bool = true
	for r: Dictionary in RivalMasters.roster(101):
		for d: int in range(1, 60):
			grows = grows and RivalMasters.renown_on(r, d + 1) >= RivalMasters.renown_on(r, d)
	check(grows, "nobody's renown ever falls")
	same(var_to_str(account(101).rankings()), var_to_str(account(101).rankings()), "the same seed has the same rivals")
	var t: GameSession = account(102)
	calm(t)
	t.citadel.gold = 1000
	t.renown = 600
	var paid: int = RivalMasters.stipend(RivalMasters.board(102, 2, "You", 600).filter(func(r: Dictionary) -> bool: return r["you"])[0]["rank"])
	var owed: int = t.daily_upkeep()
	t.wait_until_dawn()
	same(t.citadel.gold, 1000 + paid - owed, "a place on the board pays every dawn")
	check(paid > 0 and RivalMasters.stipend(25) == 0, "and the last place pays nothing")
	t.decision = {}
	t.citadel.stones = 2
	var gold: int = t.citadel.gold
	t.sell_stones(2)
	check(t.citadel.gold == gold + 2 * t.stone_price() and not t.sell_stones(1)["ok"], "spare stones can be sold, once")
	var skies: Dictionary = {}
	var same_world: bool = true
	for i: int in 60:
		var h: Dictionary = GameSession.create(i, "Standard").home
		skies[h["sky"]] = true
		same_world = same_world and h["dimension"] == GameSession.create(i, "Standard").home["dimension"] and (h["fairy_lines"] as Dictionary).size() == 5
	check(skies.size() == 5 and same_world, "five skies over sixty accounts, each fixed by its seed")


func _mornings() -> void:
	var seen: Dictionary = {}
	var twice: bool = false
	var solved: bool = true
	for i: int in 240:                    # 120 were too few for the rarest of them, homesick: about one account in seventy
		var s: GameSession = rich(1000 + i, 7)
		s.heroes[0].loyalty = 10.0 if i % 5 == 0 else 60.0
		if i % 7 == 0:
			for h: HeroData in s.heroes.slice(0, 3):
				h.loyalty = 15.0
		if i % 11 == 0:
			s.citadel.rations = 8.0
		if i % 13 == 0:
			for k: int in 2:
				s.summon("normal")
		s.heroes[1].station = "yard"
		for day: int in 7:
			s.heroes[1].stress = 70.0
			for t: Dictionary in s.bonds.ties:
				t["settled"] = i % 2 == 0
			s.wait_until_dawn()
			if s.decision.is_empty():
				continue
			seen[s.decision["id"]] = true
			var shown: String = str(s.decision["title"]) + str(s.decision["text"])
			for c: Dictionary in s.decision_choices():
				shown += str(c["hint"])
			solved = solved and not shown.contains("{")
			var held: String = s.decision["id"]
			var options: Array = s.decision_choices()
			for c: Dictionary in options.slice(day % options.size()) + options:
				if s.choice_problem(c) == "":
					solved = solved and s.resolve_decision(c["id"])["ok"]
					break
			twice = twice or (not s.decision.is_empty() and s.decision["id"] == held)
	check(solved and not twice, "every morning can be answered, and reads as a sentence")
	for id: String in ["mutiny", "desertion", "brawl", "bullying", "night_duel", "engraving_stirs", "breakthrough", "fairy_alert", "rival_letter", "bench", "nightmare", "homesick"]:
		check(seen.has(id), "it happens: %s" % id)
	var w: GameSession = rich(5)
	w.decision = {"id": "clean", "subject": "", "friend": "", "values": {}, "title": "", "text": ""}
	for i: int in 24 * 6:
		w.advance_hour()
	same(w.decision["id"], "clean", "a morning never talks over a choice that is waiting")


func _not_again() -> void:
	var s: GameSession = rich(301, 7)
	var days: Dictionary = {}
	var close: Array[String] = []
	var texts: Dictionary = {}
	for i: int in 60:
		s.citadel.rations = 200.0
		s.citadel.gold = 20000
		for h: HeroData in s.heroes:
			h.loyalty = maxf(h.loyalty, 50.0)
		s.wait_until_dawn()
		if s.decision.is_empty():
			continue
		var id: String = s.decision["id"]
		if days.has(id) and s.clock.day() - int(days[id]) < int(CourtyardEvents.REST[id]):
			close.append(id)
		days[id] = s.clock.day()
		texts.get_or_add(id, {})[s.decision["text"]] = true
		for c: Dictionary in s.decision_choices():
			if s.choice_problem(c) == "" and s.resolve_decision(c["id"])["ok"]:
				break
	check(close.is_empty() and days.size() >= 4, "no morning repeats itself within days", str(close) + str(days))
	s.told["clean"] = {"day": 1, "times": 0}
	var clean: Dictionary = Tables.table("events")["events"].filter(func(e: Dictionary) -> bool: return e["id"] == "clean")[0]
	var first: String = s._words_for(clean)
	s._note_event({"id": "clean", "subject": ""})
	check(first == clean["text"] and s._words_for(clean) != first, "and the next time it is said another way")
	for e: Dictionary in Tables.table("events")["events"]:
		for way: String in e.get("more", []):
			var holes: bool = true
			for hole: String in ["{subject}", "{friend}", "{weapon}", "{injury}", "{reason}"]:
				holes = holes and (not way.contains(hole) or str(e["text"]).contains(hole))
			check(holes, "%s: another way of saying it needs nothing new" % e["id"])
	check(GameSession.from_dict(s.to_dict()).told == s.told, "a save remembers what has been told")


func _the_board() -> void:
	var s: GameSession = account(311)
	calm(s)
	s.floors_cleared = RivalMasters.BOARD_FROM      # below it the week's pay comes without the board
	while s.clock.day() < 7:
		s.decision = {}
		s.wait_until_dawn()
	s.decision = {}
	s.renown = 700
	var gems: int = s.citadel.gems
	s.wait_until_dawn()
	same(s.citadel.gems - gems, RivalMasters.prize(s.my_rank()), "every seventh dawn a place on the board pays Gems")
	check(RivalMasters.prize(25) > 0 and RivalMasters.prize(1) == 300, "the last place pays a little, the first 300")
	check(s.notes.any(func(n: Dictionary) -> bool: return (n["text"] as String).begins_with("The week's board")), "and the log says so")
	var r: int = s.renown
	s.decision = {}
	s.citadel.gold = 5000
	s.upgrade_facility("workshop")
	check(s.renown > r, "building something makes a name for you")


func _weary() -> void:
	var s: GameSession = raid(321)
	var u: CombatUnit = s.raid.unit(0)
	u.hero.fatigue = 50.0
	s.raid._refresh(u)
	var power: float = u.power
	var speed: float = u.speed
	u.hero.fatigue = 100.0
	s.raid._refresh(u)
	near(u.power / power, 0.82, "someone worn out hits 18% softer")
	near(u.speed / speed, 0.85, "and walks 15% slower")
	var t: GameSession = rich(322)
	t.ruins["bloodline_altar"] = {"state": RuinEngine.OPEN, "labour": 99.0, "uses": 0, "rested_until": 0}
	var h: HeroData = t.heroes[0]
	h.dormant_engraving = ""
	same(t.use_ruin("bloodline_altar", h.hero_id)["result"], "nothing", "the altar has nothing for them")
	t.clock.hours += 48
	check(not t.use_ruin("bloodline_altar", h.hero_id)["ok"], "and does not take their time twice")


func _saves() -> void:
	var s: GameSession = rich(111)
	s.give_gift(s.heroes[0].hero_id, "good_boots")
	s.assign_terrace(s.heroes[0].hero_id, 3)
	s.start_dig("lost_forge")
	s.assign_hero_to_station(s.heroes[1].hero_id, "dig")
	s.assign_hero_to_station(s.heroes[2].hero_id, "workshop")
	s.craft_item("barricade")
	var back: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	check(bytes(back) == bytes(s), "everything new survives a save")
	for i: int in 30:
		s.advance_hour()
		back.advance_hour()
	check(bytes(back) == bytes(s), "and thirty hours later both are still the same")
