extends TestCase
## What the document asks for around people: memories of home, secrets, food, long shifts, inherited blades, contracts, the fairy's worries.


func title() -> String:
	return "People: recollections, secrets, food, long shifts, inherited weapons, contracts, warnings"


func run() -> void:
	_recollections()
	_secrets()
	_food()
	_shifts()
	_inherited()
	_contract()
	_warnings()
	_saves()
	_keepsakes()
	_told_apart()
	finished = true


func _recollections() -> void:
	var s: GameSession = account(501, 6)
	var h: HeroData = s.heroes[0]
	h.origin_memory = 0.0
	same(s.recollections(h.hero_id).size(), 0, "a sealed memory gives nothing")
	h.origin_memory = 0.6
	var two: Array[String] = s.recollections(h.hero_id)
	same(two.size(), 2, "sixty percent open: the place and a person")
	same(s.recollections(h.hero_id), two, "and the same two every time")
	var bad: Array[String] = []
	var world: DimensionData = s.world_of(h)
	for cat: String in Tables.table("worlds")["catastrophes"]:
		for trauma: String in Tables.table("heroes")["traumas"]:
			for side: String in Tables.table("worlds")["polarities"]:
				world.catastrophe_type = cat
				h.trauma = trauma
				h.faction_polarity = side
				for part: int in 3:
					var line: String = Recollection.line(h, world, part)
					if line.contains("{") or line.length() < 20:
						bad.append(line)
	for part: String in Recollection.PARTS:
		var keys: Array = {"home": (Tables.table("worlds")["catastrophes"] as Dictionary).keys(), "family": (Tables.table("heroes")["traumas"] as Dictionary).keys(), "crown": Tables.table("worlds")["polarities"]}[part]
		for k: String in keys:
			if not (Tables.table("recollections")[part] as Dictionary).has(k):
				bad.append("no %s for %s" % [part, k])
	same(bad, [] as Array[String], "every catastrophe, trauma and side has its own words, all filled in")
	# The Chamber gives the first piece back
	var found: Dictionary = {}
	for seed_value: int in range(520, 560):
		var t: GameSession = account(seed_value, 1)
		var p: HeroData = t.heroes[0]
		p.star_rank = 1
		p.level = p.promotion_level()
		p.growth_ceiling = 5
		p.origin_memory = 0.0
		p.composure = 95.0
		t.citadel.stones = 20
		var r: Dictionary = t.start_promotion(p.hero_id)
		if r["ok"] and r["trial"]["success"]:
			found = r["trial"]
			same(found.get("recall", ""), t.recollections(p.hero_id)[0], "a promotion opens the first memory, and the doors show it")
			break
	check(not found.is_empty(), "somebody came out of the Chamber")


func _secrets() -> void:
	var s: GameSession = account(502, 3)
	calm(s)
	var h: HeroData = s.heroes[0]
	for o: HeroData in s.heroes:
		o.artisan_lineage_hook = ""
	h.artisan_lineage_hook = "scorched_smith"
	h.secret = "Burned their own forge so invaders could not use it."
	h.origin_memory = 0.0
	h.loyalty = 40.0
	s.wait_until_dawn()
	check(not h.feats.has("secret_told"), "nobody tells a secret to a Master they do not trust")
	h.loyalty = 90.0
	s.wait_until_dawn()
	check(h.feats.has("secret_told"), "somebody who trusts you does")
	h.loyalty = 5.0
	check(h.feats.has("secret_told") and not Recollection.ready_to_tell(h), "and it stays told, once")
	for row: Dictionary in Tables.table("heroes")["secrets"]:
		check((row["effects"] as Dictionary).is_empty() == (str(row["does"]) == ""), "%s says what it does" % row["id"])


func _food() -> void:
	var c: CitadelState = CitadelState.new()
	c.rations = 10.0
	c.stock_larder(10.0, 0.9)
	check(c.fare > 0.4 and c.fare < 0.6, "one good cook lifts half a larder half way", str(c.fare))
	near(c.rations, 20.0, "and fills it")
	c.stock_larder(200.0, 0.0)
	check(c.fare < 0.2, "a bad one spoils it", str(c.fare))
	check(CitadelState.plate_for(0.3, 3) > CitadelState.plate_for(0.3, 1), "the High Keep eats better")
	var left: Array[float] = []
	for fare: float in [0.0, 1.0]:
		var s: GameSession = account(503, 1)
		var h: HeroData = s.heroes[0]
		h.fed = fare
		h.fatigue = 80.0
		h.activity = "Rest"
		s._do_hour(h, false, false, DeterministicStream.derive(1, "T"))
		left.append(h.fatigue)
	check(left[1] < left[0] - 2.0, "people sleep better on good food", str(left))


func _shifts() -> void:
	var done: Array[float] = []
	var worn: Array[float] = []
	var hurt: int = 0
	for on: bool in [false, true]:
		var rations: float = 0.0
		var stress: float = 0.0
		for seed_value: int in range(504, 512):
			var s: GameSession = account(seed_value, 5)
			calm(s)
			var h: HeroData = s.heroes[0]
			h.persistent_injuries.clear()
			s.citadel.gold = 100000
			same(s.assign_hero_to_station(h.hero_id, "mess")["ok"], true, "posted") if on and seed_value == 504 else s.assign_hero_to_station(h.hero_id, "mess")
			if on:
				check(s.set_overtime(h.hero_id, true)["ok"], "long shifts can be asked for") if seed_value == 504 else s.set_overtime(h.hero_id, true)
			for i: int in 24:
				s.citadel.rations = 20.0
				s.advance_hour()
				rations += maxf(0.0, s.citadel.rations - 20.0)
				if not s.decision.is_empty():
					s.decision = {}
			stress += h.stress
			hurt += int(on and not h.wound_count.is_empty())
			if on and not h.wound_count.is_empty():
				check(not h.overtime, "a hurt worker is off long shifts")
		done.append(rations)
		worn.append(stress)
	check(done[1] > done[0] * 1.2, "long shifts get more done", str(done))
	check(worn[1] > worn[0], "and cost them", str(worn))
	check(hurt > 0 and hurt < 8, "some of them get hurt in a day, not all", str(hurt))


func _inherited() -> void:
	var s: GameSession = account(505, 2)
	var h: HeroData = s.heroes[0]
	check(not h.inherited(), "their own weapon is not inherited")
	var got: Array[int] = []
	for blade: bool in [false, true]:
		var o: HeroData = HeroData.from_dict(h.to_dict())
		if blade:
			o.weapon["owner_id"] = s.heroes[1].hero_id
			o.weapon["owner"] = s.heroes[1].hero_name
		o.activity = "Train"
		o.skill_proficiencies[o.main_skill()] = 0
		s._do_hour(o, false, false, DeterministicStream.derive(1, "T"))
		got.append(int(o.skill_proficiencies[o.main_skill()]))
	check(got[1] > got[0], "a dead friend's blade makes them drill harder", str(got))


func _contract() -> void:
	var s: GameSession = account(506, 3)
	calm(s)
	s.floors_cleared = 3
	var h: HeroData = s.heroes[0]
	h.star_rank = 2
	h.level = 15
	var deal: Dictionary = s.dispatch_offer()
	check(deal["open"] and (deal["ready"] as Array).has(h.hero_id), "a trained hero can be sent for")
	var gems: int = s.citadel.gems
	check(s.dispatch_trainee(h.hero_id)["ok"] and s.citadel.gems == gems + 500 and s.hero(h.hero_id) == null, "five hundred Gems, and they are gone")
	check(not s.dispatch_offer()["open"], "one contract a week")


func _warnings() -> void:
	var s: GameSession = account(507, 3)
	calm(s)
	s.heroes[0].stress = 80.0
	check(s.squad_advice(1, ids(s, 3)).any(func(l: String) -> bool: return l.contains(s.heroes[0].given_name())), "the fairy names who is shaking")
	var hard: GameSession = account(507, 3, "Unmeasurable")
	same(hard.squad_advice(1, ids(hard, 3)).size(), 0, "and says nothing on an Unmeasurable seed")


func _saves() -> void:
	var s: GameSession = account(508, 2)
	s.citadel.fare = 0.7
	s.heroes[0].overtime = true
	var d: Dictionary = s.to_dict()
	var back: GameSession = GameSession.from_dict(d)
	check(back.heroes[0].overtime and is_equal_approx(back.citadel.fare, 0.7), "food and shifts are saved")
	(d["citadel"] as Dictionary).erase("fare")
	for row: Dictionary in d["heroes"]:
		for k: String in ["overtime", "fed"]:
			row.erase(k)
	var old: GameSession = GameSession.from_dict(d)
	check(not old.heroes[0].overtime and is_equal_approx(old.citadel.fare, 0.3), "and an older save opens on plain stew")


## What is said over a weapon brought home is about the one who carried it, and is not the same twice running.
func _keepsakes() -> void:
	var s: GameSession = account(531, 4)
	var dead: HeroData = s.heroes[0]
	var friend: HeroData = s.heroes[1]
	s.memorial.record_death(dead, "Ashfall", 1, "a goblin", 1, {"last_words": "Shut the door.", "unfinished": "The song still has no last verse."})
	var w: Dictionary = s.memorial.recover(dead, "Ashfall")
	var ev: Dictionary = Tables.table("events")["events"].filter(func(e: Dictionary) -> bool: return e["id"] == "relic")[0]
	var said: Array[String] = []
	for i: int in 3:
		var d: Dictionary = {"friend": friend.hero_id, "values": {"subject": dead.given_name(), "weapon": w["name"], "friend": friend.given_name()}}
		said.append(s._keepsake(ev, d, w).format(d["values"]))
	check(said[0].contains("The song still has no last verse."), "first, the thing they never finished", said[0])
	check(said[0] != said[1] and said[1] != said[2] and said[0] != said[2], "three weapons, three different lines", str(said))
	check(not said.any(func(line: String) -> bool: return line.contains("{")), "nothing left unfilled", str(said))
	var again: GameSession = GameSession.from_dict(s.to_dict())
	same(again._heard("unfinished"), 1, "what has been heard is saved")


## From above people are told apart by hair and cloth, so a squad is never five of the same.
func _told_apart() -> void:
	var most: int = 0
	var rare: int = 0
	var all: int = 0
	var twins: int = 0
	for root: int in range(500, 540):
		var s: GameSession = account(root, 5)
		var hair: Dictionary = {}
		var whole: Dictionary = {}
		for h: HeroData in s.heroes:
			hair[h.visual["hair"]] = int(hair.get(h.visual["hair"], 0)) + 1
			var key: String = "%s %s %s" % [h.visual["hair"], h.visual["cloth"], h.visual.get("cut", "")]
			twins += int(whole.has(key))
			whole[key] = true
			all += 1
			rare += int(int(h.visual["hair"]) >= 4)
		most = maxi(most, hair.values().max())
	check(most <= 2, "no more than two of a first five have hair of one colour", str(most))
	same(twins, 0, "and nobody has hair, cut and cloth of somebody else")
	check(rare * 5 < all * 2, "white and violet stay the smaller part", "%d of %d" % [rare, all])
