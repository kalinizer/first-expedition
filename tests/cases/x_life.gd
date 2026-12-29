extends TestCase
## Mornings with a reason: thanks, distance, lessons, a promise nobody can keep, a dead teacher's words, the day that comes round.


func title() -> String:
	return "Life: plans from real events, what a pupil keeps, the day that comes round"


func run() -> void:
	_plans()
	_fight()
	_pupil()
	_turns()
	_same_days()
	finished = true


func _plans() -> void:
	var s: GameSession = account(9101, 6)
	calm(s)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	DayPlans._deed(s, "thank", 2, a.hero_id, b.hero_id)
	s.wait_until_dawn()
	var p: Dictionary = DayPlans.of(s, a.hero_id)
	check(p.get("kind", "") == "thank" and (p["ids"] as Array).has(b.hero_id), "somebody pulled out of a fight goes to say thank you")
	check(str(p["line"]).contains(a.given_name()) and str(p["line"]).contains(b.given_name()) and not str(p["line"]).contains("{"), "in words that name both", str(p["line"]))
	same(a.activity, "Thank", "and the map finds them there at dawn")
	s.decision = {}
	s.advance_hour()
	same(int(p["left"]), 1, "it takes hours, not a mark on a list")
	var seen: Dictionary = {}
	for q: Dictionary in s.plans:
		for id: String in q["ids"]:
			check(not seen.has(id), "nobody has two plans")
			seen[id] = true


func _fight() -> void:
	var s: GameSession = raid(9102)
	var hurt: CombatUnit = s.raid.units[0]
	var ran: CombatUnit = s.raid.units[1]
	s.bonds.ties.clear()
	hurt.lowest = 0.1
	s.raid.timeline.append({"at": 1.0, "kind": "panic", "hero": ran.hero.hero_id, "name": ran.label})
	var r: Dictionary = {"floor": 1, "outcome": "clear", "survivors": ids(s)}
	DayPlans.after_fight(s, r)
	check(s.deeds.any(func(d: Dictionary) -> bool: return d["kind"] == "apart" and d["who"] == hurt.hero.hero_id and d["to"] == ran.hero.hero_id), "whoever was hurt while another ran keeps away from them")
	check(DayPlans.parts(s, hurt.hero, ids(s)).size() == 1 and DayPlans.parts(s, hurt.hero, []).is_empty(), "and is uneasy in one squad with them, and only then")
	s.raid.timeline.clear()
	hurt.lowest = 1.0
	DayPlans.after_fight(s, r)
	check(not s.deeds.any(func(d: Dictionary) -> bool: return d["kind"] == "apart"), "a clear in which they stood makes it good")


func _pupil() -> void:
	var s: GameSession = account(9103, 6)
	var t: HeroData = s.heroes[0]
	var p: HeroData = s.heroes[1]
	var words: String = DayPlans.saying(s, t)
	check(DayPlans.saying(s, s.heroes[2]) != words, "two teachers do not say the same thing")
	p.lessons[t.hero_id] = {"name": t.given_name(), "times": 2}
	s.plans.clear()
	DayPlans._add(s, "teach", [t.hero_id, p.hero_id], {"saying": words, "what": "the spear"}, "", t.main_skill())
	s.memorial.record_death(t, "Ashfall", s.clock.day(), "a goblin", 1)
	DayPlans.died(s, t)
	s._remove(t)
	same(str(p.kept.get("saying", "")), words, "a pupil keeps what their teacher used to say")
	check(Nature.lines(s, p).any(func(l: String) -> bool: return l.contains(t.given_name()) and l.contains(words)), "and it says whose it was")
	check(str(s.memorial.of(t.hero_id)["plan"]).contains(p.given_name()), "the lesson they never had is written down", str(s.memorial.of(t.hero_id)["plan"]))
	s.wait_until_dawn()
	same(str(DayPlans.of(s, p.hero_id).get("kind", "")), "wait", "and the next morning the pupil is there anyway")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	same(back.plans, s.plans, "plans survive a save")
	same(back.hero(p.hero_id).kept, p.kept, "so does what was kept")
	var old: Dictionary = s.to_dict()
	for k: String in ["plans", "deeds"]:
		old.erase(k)
	for row: Dictionary in old["heroes"]:
		row.erase("kept")
		row.erase("lessons")
	var older: GameSession = GameSession.from_dict(old)
	older.wait_until_dawn()
	check(older.hero(p.hero_id).kept.is_empty() or not older.hero(p.hero_id).kept.has("from"), "a save from before opens and goes on")


func _turns() -> void:
	var s: GameSession = account(9104, 6)
	var dead: HeroData = s.heroes[0]
	var friend: HeroData = s.heroes[1]
	var saw: HeroData = s.heroes[2]
	s.bonds.ties.clear()
	s.bonds.ties.append({"a": dead.hero_id, "b": friend.hero_id, "type": "bonded", "title": "t", "settled": false})
	s.memorial.record_death(dead, "Ashfall", s.clock.day(), "a goblin", 1)
	DayPlans.died(s, dead)
	s._remove(dead)
	s.bonds.forget(dead.hero_id)
	for h: HeroData in s.heroes:
		h.taken_goal = {}
	saw.remember({"kind": "saw_die", "day": 1, "floor": 1, "who": dead.given_name(), "who_id": dead.hero_id, "faced": false})
	var f: Dictionary = s.memorial.of(dead.hero_id)
	same([1, 2, 3].map(func(n: int) -> int: return DayPlans.keepers(s, f, n).size()), [2, 1, 0], "fewer keep the day each time it comes round")
	s.plans.clear()
	DayPlans._turns(s, int(f["day"]) + int(DayPlans.table()["turn"]))
	check(s.plans.size() == 1 and str(s.plans[0]["line"]).contains(dead.given_name()) and str(s.plans[0]["line"]).contains(friend.given_name()), "and they are named", str(s.plans))
	s.plans.clear()
	var before: int = s.notes.size()
	DayPlans._turns(s, int(f["day"]) + 3 * int(DayPlans.table()["turn"]))
	DayPlans._turns(s, int(f["day"]) + 4 * int(DayPlans.table()["turn"]))
	same(s.notes.size(), before + 1, "a forgotten one is said once and never again")


func _same_days() -> void:
	var runs: Array = []
	for i: int in 2:
		var s: GameSession = account(9105, 6)
		var log_of: Array = []
		for day: int in 8:
			s.wait_until_dawn()
			s.decision = {}
			log_of.append(s.plans.map(func(p: Dictionary) -> String: return p["line"]))
		runs.append(log_of)
	same(runs[0], runs[1], "the same seed gives the same mornings")
