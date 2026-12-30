extends TestCase
## What came out of the audit: two sides to everybody, quicker teaching, gems that are fought for, stars that mean something,
## the rules of the house, and the one that got away.


func title() -> String:
	return "Audit: two traits, towns, teaching, gems, stars, house rules, nemesis, pasts, data"


func run() -> void:
	_people()
	_towns()
	_teaching()
	_memories()
	_gems()
	_stars()
	_rules()
	_nemesis()
	_pasts()
	_data()
	finished = true


func _people() -> void:
	var s: GameSession = account(501, 10)
	var both: int = 0
	var seen: Dictionary = {}
	for i: int in 300:
		var h: HeroData = MoebiusSummoner.summon(501, "Standard", "normal", 100 + i, s.atlas)
		var home: Array = h.personality_traits.filter(func(t: String) -> bool: return Traits.row(t).has("side"))
		both += int(h.personality_traits.size() == 2 and home.size() == 1 and not (Traits.row(h.personality_traits[0]).get("against", []) as Array).has(h.personality_traits[1]))
		for t: String in h.personality_traits:
			seen[t] = true
	same(both, 300, "everybody has one side for the fight and one for the house, and they do not contradict each other")
	same(seen.size(), Traits.common().size(), "every trait is somebody's")


func _towns() -> void:
	var near_kin: int = 0
	var right: bool = true
	for root: int in [71, 72, 73, 74, 75]:
		var atlas: Array[DimensionData] = GameSession.create(root, "Standard").atlas
		var last: Array[int] = []
		for i: int in 200:
			var h: HeroData = MoebiusSummoner.summon(root, "Standard", "normal", i, atlas)
			right = right and (h.is_anomaly or h.home_dimension_id == MoebiusSummoner.home_of(root, i, atlas).dimension_id)
			near_kin += int(last.has(h.home_dimension_id))
			last.append(h.home_dimension_id)
			if last.size() > 12:
				last.pop_front()
	check(right, "where somebody is from can be told from the seed alone")
	check(near_kin > 200, "a good part of them know somebody's town", "%d of 1000 share a town with one of the dozen before" % near_kin)


func _teaching() -> void:
	near(float(Masters.table()["alone_from"]) * float(Masters.table()["art_hours"]), 3.0, "three hours of a technique are enough to finish it alone", 0.001)
	var s: GameSession = account(502, 6)
	calm(s)
	var m: HeroData = s.heroes[0]
	var p: HeroData = s.heroes[1]
	for h: HeroData in [m, p]:
		h.weapon = {"name": "Spear", "kind": "spear", "look": "spear", "quality": 1.0, "maker": "", "history": "", "bosses": 0}
		h.fused_skills.clear()
		h.star_rank = 3
		h.skill_proficiencies[h.main_skill()] = 5000 if h == m else 900
		h.station = "yard"
		h.activity = "Train"
	var art: String = ""
	for f: Dictionary in Tables.table("skills")["fusions"]:
		if str(f.get("road", "")).begins_with("spear/") and (f.get("fused", []) as Array).is_empty() and art == "":
			art = f["id"]
	check(art != "", "there is a technique of the spear to teach")
	m.fused_skills.append(art)
	p.lessons = {"id": m.hero_id, "name": m.given_name(), "what": m.main_skill(), "hours": 1, "day": 1, "art": art, "learned": 1, "given": "", "past": false}
	Masters.hour(s, {})
	near(float(p.lessons["learned"]), 1.5, "an hour in the yard together is worth half a lesson", 0.001)
	m.activity = "Rest"
	Masters.hour(s, {})
	near(float(p.lessons["learned"]), 1.5, "not when the teacher is asleep", 0.001)
	p.lessons = {}
	var w: Dictionary = MemorialArchive.relic_of(m, "Somewhere")
	Masters.from_weapon(s, p, w)
	check(p.kept.get("art", "") == art and is_equal_approx(float(p.kept["learned"]), 2.5) and p.kept["state"] == "alone", "a dead owner's weapon hands on a quarter of what they knew", str(p.kept))
	var other: HeroData = s.heroes[2]
	other.weapon = {"name": "Axe", "kind": "axe", "look": "axe", "quality": 1.0, "maker": "", "history": "", "bosses": 0}
	other.kept = {}
	Masters.from_weapon(s, other, w)
	check(other.kept.is_empty(), "but not to somebody who holds another kind")


func _memories() -> void:
	var h: HeroData = HeroData.new()
	for i: int in 6:
		h.remember({"kind": "saw_die", "day": i, "who": "A", "who_id": "a%d" % i, "floor": 1})
	for i: int in 9:
		h.remember({"kind": "gift", "day": 10 + i, "what": "cup", "who_id": "g%d" % i})
	same(h.memories.size(), 8, "a head holds eight things")
	same(h.memories.filter(func(m: Dictionary) -> bool: return m["kind"] == "saw_die").size(), 6, "and no gift pushes out a death they saw")
	for i: int in 30:
		h.remember({"kind": "saw_die", "day": 40 + i, "who": "B", "who_id": "b%d" % i, "floor": 1})
	check(h.memories.size() == 16 and h.memories[-1]["who_id"] == "b29", "only the oldest of very many goes", str(h.memories.size()))


func _gems() -> void:
	var s: GameSession = account(503, 5)
	calm(s)
	check(int(s.citadel.stock["healing_potion"]) == 1 and int(s.citadel.stock["barricade"]) == 1, "there is one of each in the store on the first day")
	s.citadel.gems = 5000
	s.start_expedition(1, ids(s).slice(0, 5), s.heroes[0].hero_id)
	var u: CombatUnit = s.raid.living(0)[0]
	u.hp = 5.0
	check(s.buy_in_raid("healing_draught", u.pos)["ok"] and s.citadel.gems == 5000 and int(s.citadel.stock["healing_potion"]) == 0, "a draught comes off the shelf, not out of the purse")
	s.raid.bought.clear()
	u.hp = 5.0
	var r: Dictionary = s.buy_in_raid("healing_draught", u.pos)
	check(not r["ok"] and s.citadel.gems == 5000 and str(r["reason"]).contains("Workshop"), "and an empty shelf cannot be paid for", str(r))
	var got: Array[int] = []
	for k: int in 40:
		s.cursors["RAID"] = 1000 + k
		var one: CombatUnit = s.raid._spawn("raider", Vector2(9, 5), "iron")
		one.dead = true
		var out: Dictionary = {"gains": {}}
		s._elite_gems(out, 1.0)
		got.append(int(out["elite_gems"]))
		s.raid.units.erase(one)
	check(got.min() >= 10 and got.max() <= 25 and got.max() > got.min(), "an elite has 10 to 25 Gems on it", "%d to %d" % [got.min(), got.max()])


func _stars() -> void:
	var s: GameSession = account(504, 5)
	calm(s)
	s.start_expedition(1, ids(s).slice(0, 5), s.heroes[0].hero_id)
	var lead: CombatUnit = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.leader)[0]
	lead.hero.is_anomaly = false
	lead.hero.star_rank = 4
	var plain: float = s.raid.arrow_cost()
	lead.hero.star_rank = 5
	near(plain - s.raid.arrow_cost(), 3.0, "an officer at the head makes an arrow three cheaper", 0.001)
	lead.gone = true
	near(s.raid.arrow_cost(), plain, "for as long as they stand", 0.001)
	var h: HeroData = s.heroes[1]
	h.dormant_engraving = "glass_crown"
	h.engraving_awake = true
	h.star_rank = 5
	var hurt: float = EngravingData.adds(h, "max_hp")
	h.star_rank = 6
	check(hurt < 0.0 and EngravingData.adds(h, "max_hp") == 0.0 and EngravingData.adds(h, "power") > 0.0 and EngravingData.price_of(h) == "", "at six stars an Engraving stops taking and goes on giving", str(hurt))


func _rules() -> void:
	var s: GameSession = account(505, 6)
	calm(s)
	s.citadel.wards = {"3": {"state": Wards.LOCKED_RUIN, "hours": 0.0}}
	check(House.problem(s, "night_watch").contains("ruin"), "no rules before the High Keep stands", House.problem(s, "night_watch"))
	s.citadel.wards = {}
	s.clock.hours = 30
	var before: float = s.heroes[0].loyalty
	check(House.turn(s, "no_synthesis")["ok"] and House.turn(s, "strict_rationing")["ok"], "two can be read out")
	check(not House.turn(s, "night_watch")["ok"], "a third cannot")
	check(not House.turn(s, "no_synthesis")["ok"], "and none is taken down the same day")
	check(s.synthesis_problem(s.heroes[0], s.heroes[1]) == "Your own rule forbids it", "nobody goes on the Pad")
	near(House.sum(s.citadel, "loyalty"), 1.0, "plus two and minus one is one a day", 0.001)
	var full: float = s.citadel.rations
	s._eat(s.heroes[0])
	near(full - s.citadel.rations, 0.375, "a plate is a quarter smaller", 0.001)
	check(before > 0.0, "somebody was asked")
	var back: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(House.stands(back.citadel, "no_synthesis") and House.stands(back.citadel, "strict_rationing") and House.problem(back, "no_synthesis") != "", "they are still up after a restart")
	s.clock.hours += 24
	check(House.turn(s, "no_synthesis")["ok"] and House.turn(s, "night_watch")["ok"], "tomorrow they can be changed")
	near(House.times(s.citadel, "rest"), 0.9, "the watch costs sleep", 0.001)
	s.heroes[0].loyalty = 5.0
	var rng: DeterministicStream = DeterministicStream.derive(1, "EVENT", 1)
	check(CourtyardEvents._find("desertion", s, rng).is_empty(), "nobody slips out past the watch")
	s.clock.hours += 24
	House.turn(s, "night_watch")
	check(not CourtyardEvents._find("desertion", s, rng).is_empty(), "without it they do")


func _nemesis() -> void:
	var s: GameSession = account(506, 7)
	calm(s)
	s.floors_cleared = 1
	s.start_expedition(2, ids(s).slice(0, 5), s.heroes[0].hero_id)
	var killer: CombatUnit = s.raid._spawn("raider", Vector2(9, 5), "cruel")
	var lost: CombatUnit = s.raid.living(0)[2]
	var who: HeroData = lost.hero
	s.raid._kill_hero(lost, killer.label, killer.uid)
	s.raid.outcome = "evacuated"
	check(s.finish_expedition()["ok"], "the others come home")
	check(int(s.nemesis.get("floor", 0)) == 4 and s.nemesis["of_id"] == who.hero_id and s.nemesis["elite"] == "cruel", "the one that did it went two floors up with the weapon", str(s.nemesis))
	s = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(int(s.nemesis["floor"]) == 4, "and is still there after a restart")
	if not s.decision.is_empty():
		s.decision = {}
	s.floors_cleared = 3
	calm(s)
	check(s.start_expedition(4, ids(s).slice(0, 5), s.heroes[0].hero_id)["ok"], "up to Floor 4")
	for i: int in 200:
		if int(s.raid.hunter["uid"]) < 0:
			s.raid.tick()
	var m: CombatUnit = s.raid.unit(int(s.raid.hunter["uid"]))
	check(m != null and m.elite == "cruel" and m.kind == "raider", "it is waiting with the first of them")
	var mid: GameSession = GameSession.from_dict(s.to_dict())
	check(int(mid.raid.hunter["uid"]) == m.uid, "a fight saved in the middle knows it")
	m.dead = true
	s.raid.outcome = "clear"
	var r: Dictionary = s.finish_expedition()["report"]
	check(s.nemesis.is_empty() and r.has("avenged") and (r["relics"] as Array).any(func(w: Dictionary) -> bool: return w["owner_id"] == who.hero_id), "whoever kills it brings the weapon home", str(r.get("avenged", {})))
	check(s.decision.get("id", "") == "relic", "and the Master decides where it goes", str(s.decision.get("id", "")))


## Seven pasts, each a story of three mornings.
func _pasts() -> void:
	for past: String in Tables.table("heroes")["traumas"]:
		var first: Array = (Tables.table("events")["events"] as Array).filter(func(e: Dictionary) -> bool:
			return str(e["id"]).begins_with("past_") and e.has("cast") and (e["cast"]["subject"]["trauma"] as Array).has(past))
		var steps: int = 0
		var at: Dictionary = first[0] if first.size() == 1 else {}
		while not at.is_empty():
			steps += 1
			var next: Dictionary = (at["choices"][0] as Dictionary).get("next", {})
			at = Chains.row(next["ways"][0]["id"]) if not next.is_empty() else {}
		same(steps, 3, "%s: a story of three mornings" % past)


## Names in one table that stand in another.
func _data() -> void:
	var wrong: Array[String] = []
	var traits: Dictionary = Traits.table()["traits"]
	for t: String in traits:
		for a: String in traits[t].get("against", []):
			if not traits.has(a):
				wrong.append("trait %s against %s" % [t, a])
	for c: Dictionary in Traits.table()["changes"]:
		if not traits.has(c["from"]) or not traits.has(c["to"]):
			wrong.append("change %s" % c)
	var events: Dictionary = {}
	for e: Dictionary in Tables.table("events")["events"]:
		if events.has(e["id"]):
			wrong.append("event %s twice" % e["id"])
		events[e["id"]] = true
	for e: Dictionary in Tables.table("events")["events"]:
		for c: Dictionary in e["choices"]:
			for w: Dictionary in (c.get("next", {}) as Dictionary).get("ways", []):
				if not events.has(w["id"]):
					wrong.append("event %s leads to %s" % [e["id"], w["id"]])
		for t: String in ((e.get("cast", {}) as Dictionary).get("subject", {}) as Dictionary).get("trait", []) if e.get("cast", {}).get("subject", {}) is Dictionary else []:
			if not traits.has(t):
				wrong.append("event %s asks for %s" % [e["id"], t])
	for id: String in House.table()["decrees"]:
		for q: String in House.row(id).get("quiet", []):
			if not events.has(q):
				wrong.append("rule %s prevents %s" % [id, q])
	var t: Dictionary = Tables.table("floors_1_20")
	for f: String in t["floors"]:
		for w: Dictionary in t["floors"][f]["waves"]:
			for band: Array in (w["any"] if w.has("any") else [w["spawn"]]):
				for pair: Array in band:
					if not (t["monsters"] as Dictionary).has(pair[0]):
						wrong.append("floor %s spawns %s" % [f, pair[0]])
	var parts: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")["variants"]
	for k: String in t["monsters"]:
		for l: String in ModularSpriteAssembler.monster_layers(t["monsters"][k].get("layers", [])):
			if not parts.has(l) and not FileAccess.file_exists("res://assets/live/%s.json" % l.trim_prefix("body_")):      # some have only a body, never drawn flat
				wrong.append("%s wears %s" % [k, l])
	var made: Array = (Tables.table("workshop")["items"] as Array).map(func(i: Dictionary) -> String: return i["id"])
	for k: String in Tables.table("workshop")["in_the_tower"]:
		if not (Tables.table("shop")["items"] as Dictionary).has(k) or not made.has(Tables.table("workshop")["in_the_tower"][k]):
			wrong.append("shelf %s" % k)
	for k: String in Tables.table("shop")["items"]:
		if Tables.table("shop")["items"][k].get("made", false) and not (Tables.table("workshop")["in_the_tower"] as Dictionary).has(k):
			wrong.append("%s cannot be had at all" % k)
	for i: String in Tables.table("injuries"):
		if not i.begins_with("_") and not (Tables.table("injuries")[i] as Dictionary).has("part"):
			wrong.append("injury %s is nowhere" % i)
	for e: String in EngravingData.table()["engravings"]:
		for x: String in (EngravingData.table()["engravings"][e].get("fits", {}) as Dictionary).get("trait", []):
			if not traits.has(x):
				wrong.append("engraving %s fits %s" % [e, x])
	check(wrong.is_empty(), "every name in the tables stands for something", str(wrong.slice(0, 8)))
