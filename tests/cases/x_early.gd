extends TestCase
## What they get up early for, and why. See Mornings.gd.


func title() -> String:
	return "Mornings with a reason"


func run() -> void:
	_thanks()
	_unsaid()
	_apart()
	_turns()
	_beside()
	_new_things()
	_real()
	finished = true


func _fresh(seed_value: int, people: int = 7) -> GameSession:
	var s: GameSession = account(seed_value, people)
	calm(s)
	s.bonds.ties.clear()
	for h: HeroData in s.heroes:
		h.hunger = 10.0
		h.fatigue = 10.0
	return s


## A word in brackets that nobody filled in.
func _open(text: String) -> bool:
	return RegEx.create_from_string("\\{[a-z_]+\\}").search(text) != null


## A fight that went the way the test needs.
func _fight(s: GameSession, saved: int, saver: int, dies: bool, ran: int = -1) -> Dictionary:
	var five: Array[String] = ids(s)
	s.start_expedition(1, five, five[0])
	var units: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null)
	if saver >= 0:
		units[saved].saved_by = units[saver].hero.hero_id
	var line: Array = []
	if ran >= 0:
		units[saved].lowest = 0.05
		line.append({"at": 3.0, "kind": "panic", "hero": units[ran].hero.hero_id, "name": "X"})
	var here: Array = five.duplicate()
	if dies:
		var h: HeroData = units[saver].hero
		s.memorial.record_death(h, "x", s.clock.day(), "Killed", 1, {"how": "A goblin."})
		Mornings.buried(s, h)
		s._remove(h)
		here.erase(h.hero_id)
	return {"survivors": here, "timeline": line, "outcome": "clear", "floor": 1}


func _thanks() -> void:
	var s: GameSession = _fresh(9601)
	Mornings.after(s, _fight(s, 1, 2, false))
	var a: HeroData = s.hero(s.raid_squad[1])
	var b: HeroData = s.hero(s.raid_squad[2])
	s.raid = null
	Mornings.dawn(s)
	var p: Dictionary = Mornings.of(s, a.hero_id)
	check(p.get("kind", "") == "thank" and p["ids"] == [a.hero_id, b.hero_id] and not _open(str(p)), "whoever was got out goes to say thank you", str(p))
	s.clock.hours += posmod(int(Mornings.rules()["from"]) - s.clock.hour_of_day() - 1, 24)
	var near: float = float(s.bonds.closeness.get(SocialBondManager._key(a.hero_id, b.hero_id), 0.0))
	s.advance_hour()
	check(a.activity == "Talk" and b.activity == "Talk" and str(LobbyLife.now(s, a)["why"]).contains(b.given_name()), "both are at it, and their page says why", str(LobbyLife.now(s, a)))
	check(Mornings.over(s, a) != "" and Mornings.over(s, b) != "", "with a word over each head")
	check(float(s.bonds.closeness.get(SocialBondManager._key(a.hero_id, b.hero_id), 0.0)) > near, "and it brings them closer")
	var back: GameSession = GameSession.from_dict(str_to_var(var_to_str(s.to_dict())))
	same(back.mornings, s.mornings, "it survives a save")
	s.advance_hour()
	s.advance_hour()
	check(Mornings.now(s, {}).is_empty(), "it takes two hours, not the day")
	Mornings.dawn(s)
	check(Mornings.of(s, a.hero_id).is_empty(), "and is said once")


func _unsaid() -> void:
	var s: GameSession = _fresh(9602)
	var r: Dictionary = _fight(s, 1, 2, true)
	Mornings.after(s, r)
	var a: HeroData = s.hero(r["survivors"][1])
	s.raid = null
	Mornings.dawn(s)
	var p: Dictionary = Mornings.of(s, a.hero_id)
	check(p.get("kind", "") == "unsaid" and not _open(str(p)), "who was got out by somebody who died of it says it to the lantern", str(p))
	check(str(s.memorial.fallen[-1].get("owed", "")).contains(a.given_name()), "and the wall says so", str(s.memorial.fallen[-1].get("owed", "")))


func _apart() -> void:
	var s: GameSession = _fresh(9603)
	var r: Dictionary = _fight(s, 1, -1, false, 2)
	Mornings.after(s, r)
	var a: HeroData = s.hero(s.raid_squad[1])
	var b: HeroData = s.hero(s.raid_squad[2])
	var parts: Array[Dictionary] = Mornings.parts(s, a, [a.hero_id, b.hero_id])
	check(parts.size() == 1 and not _open(parts[0]["text"]) and Mornings.parts(s, a, [a.hero_id]).is_empty(), "somebody hurt while another ran is uneasy beside them, and only beside them", str(parts))
	Mornings.after(s, r)
	same(Mornings.owed(s).size(), 1, "running again changes nothing")
	r["timeline"] = []
	for u: CombatUnit in s.raid.units:
		u.lowest = 1.0
	Mornings.after(s, r)
	check(Mornings.owed(s).is_empty() and not _open(str(s.notes[-1])), "a floor won together settles it", str(s.notes[-1]))
	s.bonds.bind(a, b, "bonded", "Blood", "")
	Mornings.apart(s, a.hero_id, b.hero_id, 1)
	check(Mornings.owed(s).is_empty(), "friends do not keep apart")
	s.raid = null


func _turns() -> void:
	var s: GameSession = _fresh(9604)
	var dead: HeroData = s.heroes[0]
	var friend: HeroData = s.heroes[1]
	s.bonds.bind(dead, friend, "bonded", "Blood", "")
	s.memorial.record_death(dead, "x", s.clock.day(), "Killed", 1, {"how": "A goblin."})
	Mornings.buried(s, dead)
	s._remove(dead)
	s.bonds.forget(dead.hero_id)
	s.heroes[1].remember({"kind": "saw_die", "day": 1, "floor": 1, "who": dead.given_name(), "who_id": dead.hero_id, "faced": false})
	for h: HeroData in s.heroes:
		h.taken_goal = {}
	var f: Dictionary = s.memorial.fallen[-1]
	same([Mornings.keepers(s, f, 1).size(), Mornings.keepers(s, f, 2).size()], [2, 1], "fewer keep the day the second time")
	s.clock.hours += 24 * int(Mornings.rules()["turn"])
	Mornings.dawn(s)
	var p: Dictionary = Mornings.of(s, friend.hero_id)
	check(p.get("kind", "") == "turn" and str(p["line"]).contains(dead.given_name()) and str(p["line"]).contains(friend.given_name()) and not _open(str(p)), "on the day they go to the lantern, by name", str(p))
	s._remove(friend)
	var said: int = s.notes.size()
	for i: int in 4:
		s.clock.hours += 24 * int(Mornings.rules()["turn"])
		Mornings.dawn(s)
	same(s.notes.size(), said + 1, "nobody left to remember: said once, never again")
	var d: Dictionary = s.to_dict()
	d.erase("mornings")
	for row: Dictionary in d["memorial"]["fallen"]:
		row.erase("close")
	var old: GameSession = GameSession.from_dict(d)
	old.wait_until_dawn()
	check(old.mornings.get("plans", []).is_empty(), "an older save opens and goes on")


## Whole days with real fights: how often it comes, and that nobody is in two places.
func _real() -> void:
	var kinds: Dictionary = {}
	var bad: Array[String] = []
	var days: int = 0
	var lines: Array = []
	for i: int in 3:
		var logs: Array = []
		for again: int in 2 if i == 0 else 1:
			var s: GameSession = account(9610 + i, 8)
			var bot: TestBot = TestBot.new(s)
			var log_of: Array = []
			for day: int in 14:
				bot.manage()
				if bot.squad().size() >= 5:
					bot.go(mini(s.floors_cleared + 1, 4))
				s.decision = {}
				if not s.wait_until_dawn()["ok"]:
					continue
				s.decision = {}
				var seen: Array = []
				for p: Dictionary in s.mornings.get("plans", []):
					for id: String in p["ids"]:
						if seen.has(id) or s.hero(id) == null:
							bad.append("two places at once")
						seen.append(id)
					if _open(str(p)):
						bad.append(str(p))
					if again == 0:
						kinds[p["kind"]] = int(kinds.get(p["kind"], 0)) + 1
						lines.append(p["line"])
					log_of.append(p["line"])
				days += int(again == 0)
			logs.append(log_of)
		if logs.size() == 2:
			same(logs[0], logs[1], "the same account has the same mornings")
	check(bad.is_empty(), "nobody is in two places, every line is whole", str(bad.slice(0, 3)))
	check(not kinds.is_empty(), "in %d days: %s" % [days, kinds])
	for l: String in lines.slice(0, 10):
		print("      ", l)


## Somebody is badly hurt, and somebody else comes without being sent.
func _beside() -> void:
	var s: GameSession = _fresh(9631)
	var hurt: HeroData = s.heroes[2]
	var friend: HeroData = s.heroes[4]
	hurt.add_injury("maimed_arm", Wounds.GRAVE)
	Mornings.dawn(s)
	check(Mornings.plans(s).is_empty(), "strangers do not come")
	s.bonds.spend_time(hurt, friend, 200.0)
	hurt.station = "infirmary"
	Mornings.dawn(s)
	var p: Dictionary = Mornings.of(s, friend.hero_id)
	check(p.get("kind", "") == "sit" and p["with"] == hurt.hero_id and p["act"] == "Heal" and not _open(p["line"]) and not _open(Mornings.why(s, friend.hero_id)), "a friend does", str(p))
	var left: float = float(hurt.injury_hours[hurt.persistent_injuries[0]])
	Mornings.hour(s, {friend.hero_id: "Heal"})
	check(float(hurt.injury_hours[hurt.persistent_injuries[0]]) < left, "and it helps a little")
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(Mornings.of(back, friend.hero_id).get("with", "") == hurt.hero_id, "it is saved")
	Mornings.dawn(s)
	check(Mornings.of(s, friend.hero_id).is_empty(), "but not every morning")


## A technique two of them found, a floor that went wrong, a building: somebody goes into it the next morning, once.
func _new_things() -> void:
	var s: GameSession = _fresh(9641)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	Deeds.note(s, "found", [a.hero_id, b.hero_id], {"what": "Low Door", "floor": 3})
	var c: HeroData = s.heroes[2]
	var old: HeroData = s.heroes[3]
	old.expeditions = 12
	c.expeditions = 2
	s.bonds.spend_time(c, old, 200.0)
	Deeds.note(s, "lost", [c.hero_id], {"floor": 3})
	s.heroes[5].arrived_day = -3
	s.told["built"] = {"day": s.clock.day(), "times": 1, "what": "Smithy"}
	s.clock.hours += 24
	Mornings.dawn(s)
	var kinds: Array = Mornings.plans(s).map(func(p: Dictionary) -> String: return p["kind"])
	check(kinds == ["practise", "advice", "look"], "all three have somebody", str(kinds))
	check(Mornings.of(s, c.hero_id)["ids"] == [c.hero_id, old.hero_id] and Mornings.of(s, s.heroes[5].hero_id).get("kind", "") == "look", "the one who has seen more is asked, the one who was here first goes to look")
	for p: Dictionary in Mornings.plans(s):
		check(not _open(p["line"]) and (p["ids"] as Array).all(func(id: String) -> bool: return Mornings.why(s, id) != "" and not _open(Mornings.why(s, id))), "%s says why" % p["kind"], str(p))
	Mornings.hour(s, {a.hero_id: "Train", c.hero_id: "Talk", s.heroes[5].hero_id: "Stroll"})
	s.clock.hours += 24
	Mornings.dawn(s)
	check(Mornings.plans(s).is_empty(), "and only once")
	Deeds.note(s, "won", [c.hero_id], {"floor": 4, "facts": {"dead": 1}})
	s.clock.hours += 24
	Mornings.dawn(s)
	same(Mornings.of(s, c.hero_id).get("kind", ""), "advice", "a floor that was won and cost somebody is a reason as well")
	var t: GameSession = _fresh(9642)
	Deeds.note(t, "lost", [t.heroes[0].hero_id], {"floor": 2})
	t.clock.hours += 24
	Mornings.dawn(t)
	check(Mornings.plans(t).is_empty(), "with nobody who has seen more, nobody is asked")
