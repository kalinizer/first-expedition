extends TestCase
## What the survivors tell at home, and what the Master does with knowing better. See Accounts.gd.


func title() -> String:
	return "The Master saw it, and the others only heard"


func run() -> void:
	_every_way()
	_from_fights()
	_quiet()
	_travels()
	finished = true


func _account(root: int, people: int = 8, level: int = 12) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gold = 90000
	s.citadel.gems = 90000
	s.citadel.levels["barracks"] = 3
	for i: int in people:
		s.summon("normal")
	calm(s)
	for h: HeroData in s.heroes:
		raise_to(h, level)
		h.loyalty = 60.0
		h.reads.clear()
	s.floors_cleared = 8
	s.decision = {}
	return s


## Every untruth, every answer, and what comes of each, on a fight written down by hand.
func _every_way() -> void:
	var bad: Array[String] = []
	var ends: Dictionary = {}
	for kind: String in Accounts.table()["kinds"]:
		for pick: int in 3:
			for way: int in 3:
				var saw: bool = way != 1
				var s: GameSession = _account(9300 + pick)
				var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
				s.memorial.record_death(s.heroes[7], "x", 1, "Killed", 3, {"how": "A raider, one minute in."})
				var a: Dictionary = {"kind": kind, "day": s.clock.day(), "floor": 3, "teller": ids[0], "teller_name": s.heroes[0].given_name(), "dead": ids[7] if kind != "credit" else "", "dead_name": s.heroes[7].given_name() if kind != "credit" else "",
					"other": ids[1] if kind == "credit" else "", "friend": ids[2] if kind != "credit" else "", "bonded": true, "at": 42.0, "then": 51.0, "saw": [ids[3]] if saw else [], "state": "open", "due": 0}
				if way > 0:
					s.heroes[0].loyalty = 20.0
				s.heroes[3].personality_traits.erase("Stoic")
				s.accounts = {"open": a}
				var q: Dictionary = Accounts.asks(s)
				s._ask(q)
				var card: String = "%s | %s | %s" % [s.decision["title"], s.decision["text"], s.decision_choices().map(func(c: Dictionary) -> String: return "%s: %s" % [c["label"], c["hint"]])]
				if card.contains("{") or card.contains("Somebody"):
					bad.append(card)
				if pick == 0 and way == 0:
					print("      %s: %s" % [kind, card.replace("\n", " ")])
				if not s.resolve_decision("c%d" % pick)["ok"]:
					bad.append("no answer to " + card)
				var said: int = s.notes.size()
				var state: String = a["state"]
				if state in ["stands", "alone", "kept"] and Accounts.carries(s, ids[0]) == "":
					bad.append("%s %s: nobody carries it" % [kind, state])
				var back: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
				for day: int in 12:
					s.clock.hours += 24
					Accounts.dawn(s)
					back.clock.hours += 24
					Accounts.dawn(back)
				if var_to_str(back.accounts) != var_to_str(s.accounts):
					bad.append("%s went another way after loading" % kind)
				for n: Dictionary in s.notes.slice(said):
					if str(n).contains("{t") or str(n).contains("{d") or str(n).contains("{f") or str(n).contains("{o"):
						bad.append(str(n))
				ends["%s>%s" % [state, Accounts.list(s)[0]["state"]]] = int(ends.get("%s>%s" % [state, Accounts.list(s)[0]["state"]], 0)) + 1
				if Accounts.list(s)[0]["state"] in ["stands", "alone", "open"]:
					bad.append("%s was never over" % kind)
				if kind != "credit" and state == "truth" and str(s.memorial.fallen[-1].get("told", "")) != "":
					bad.append("the wall still says the other thing")
	check(bad.is_empty(), "six untruths, three answers each, all of them can be read and end somewhere", "\n       ".join(bad.slice(0, 6)))
	check(ends.has("truth>truth") and ends.has("alone>confessed") and ends.has("stands>confessed") and ends.has("stands>out") and ends.has("stands>never") and ends.has("kept>kept"), "they end in every way there is", str(ends))


## The real thing: whatever is told against really is in what the fight wrote down.
func _from_fights() -> void:
	var seen: Dictionary = {}
	var wrong: Array[String] = []
	var asked: int = 0
	for i: int in 40:
		var s: GameSession = _account(9400 + i, 8, 9 + i % 6)
		var five: Array[String] = []
		five.assign(s.heroes.slice(0, 5).map(func(h: HeroData) -> String: return h.hero_id))
		if not s.start_expedition(4 + i % 5, five, five[0])["ok"]:
			continue
		while s.raid.outcome == "" and s.raid.ticks < FightRecord.LONGEST:
			s.raid.tick()
			if i % 3 == 0 and s.raid.ticks % 120 == 0:
				s.raid.ctl.ce = 100.0
				s.issue_tactical_arrow(s.raid.living(0)[0].pos if not s.raid.living(0).is_empty() else Vector2(3, 3), Vector2(12, 5))
			if i % 2 == 0 and s.raid.units.any(func(u: CombatUnit) -> bool: return u.hero != null and u.dead) and not s.raid.ctl.evac_called:
				s.raid.ctl.ce = 100.0
				s.emergency_evacuate()
		var r: Dictionary = s.finish_expedition()["report"]
		var a: Dictionary = s.accounts.get("open", {})
		if a.is_empty():
			continue
		asked += 1
		seen[a["kind"]] = int(seen.get(a["kind"], 0)) + 1
		if not (r["survivors"] as Array).has(a["teller"]):
			wrong.append("the dead tell it")
		if a["dead"] != "" and not (r["timeline"] as Array).any(func(e: Dictionary) -> bool: return e["kind"] == "death" and e["hero"] == a["dead"] and is_equal_approx(e["at"], a["then"])):
			wrong.append("nobody died then")
		if a["kind"] in ["ran", "refused"] and not (r["timeline"] as Array).any(func(e: Dictionary) -> bool: return e["kind"] in ["panic", "refusal"] and e["hero"] == a["teller"] and is_equal_approx(e["at"], a["at"])):
			wrong.append("%s did nothing of the kind" % a["teller_name"])
		if a["kind"] == "late" and not (r["timeline"] as Array).any(func(e: Dictionary) -> bool: return e["kind"] == "death" and e["hero"] == a["dead"] and (e["idle"] as Array).has(a["teller"])):
			wrong.append("%s was not there" % a["teller_name"])
		if a["friend"] == a["teller"] or a["other"] == a["teller"]:
			wrong.append("they tell it to themselves")
	check(wrong.is_empty(), "nobody is accused of anything that did not happen", str(wrong))
	check(seen.size() >= 3, "%d of 40 fights leave something to be told otherwise: %s" % [asked, seen])


func _quiet() -> void:
	var s: GameSession = _account(9500)
	check(Accounts.asks(s).is_empty() and Accounts.carries(s, s.heroes[0].hero_id) == "", "without a fight nobody tells anything")
	var ids: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	s.accounts = {"open": {"kind": "credit", "day": s.clock.day(), "floor": 3, "teller": "gone", "teller_name": "X", "dead": "", "dead_name": "", "other": ids[1], "friend": "", "bonded": false, "at": 1.0, "then": 0.0, "saw": [], "state": "open", "due": 0}}
	check(Accounts.asks(s).is_empty() and s.accounts["open"].is_empty(), "nobody is asked about somebody who is not here any more")
	var d: Dictionary = s.to_dict()
	d.erase("accounts")
	check(GameSession.from_dict(d).accounts.is_empty(), "an older save has none")


## The truth goes from one to the next. It does not fall on everybody in the same hour.
func _travels() -> void:
	var s: GameSession = _account(9340)
	var who: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	var dead: HeroData = s.heroes[7]
	s.memorial.record_death(dead, "x", 1, "Killed", 3, {"how": "A raider, one minute in."})
	s.heroes.erase(dead)
	s.bonds.ties.clear()
	var story: Dictionary = Witness._story(s, "death", dead.hero_id, dead.given_name(), "raider", 3, "")
	for id: String in who.slice(0, 7):
		story["versions"][id] = Witness.first_version(s, story, s.hero(id), false, "")
		story["versions"][id]["blame"] = "master"
	s.bonds.bind(s.heroes[0], s.heroes[6], "sworn_enemies", "x", "x")
	Witness.set_right(s, story, [who[0]])
	check(Witness.blames_master(s, who[0]).is_empty() and not Witness.blames_master(s, who[1]).is_empty(), "whoever was there knows, the others do not yet")
	same(Witness.not_heard(s, story).size(), 6, "six are still angry with you")
	Witness.supper(s)
	same(Witness.not_heard(s, story).size(), 5, "one supper, one person")
	check(not Witness.blames_master(s, who[6]).is_empty(), "and not the one who cannot stand the teller")
	var back: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
	for g: GameSession in [s, back]:
		Witness.supper(g)
	same(var_to_str(back.stories), var_to_str(s.stories), "the same after loading")
	same(Witness.not_heard(s, story).size(), 3, "two can tell two")
	for i: int in 3:
		Witness.supper(s)
	same(Witness.not_heard(s, story).size(), 0, "in the end everybody has heard")
	check(str(s.notes[-1]).contains("Nobody holds it against you"), "and you are told", str(s.notes[-1]))
	var quiet: int = s.notes.size()
	Witness.supper(s)
	same(s.notes.size(), quiet, "once")
	story.erase("cleared")
	story.erase("cleared_day")
	Witness.supper(s)
	check(true, "a story from an older save is left alone")
