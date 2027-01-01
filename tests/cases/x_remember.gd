extends TestCase
## Three Masters you know, whoever they have of yours, somebody left behind in the Tower, and an enemy that remembers.


func title() -> String:
	return "Those who remember: known Masters, left behind, a grudge"


func run() -> void:
	_three()
	_regard()
	_met_again()
	_champion()
	_left_begins()
	_left_fight()
	_left_answers()
	_left_killed()
	_grudge()
	_grudge_ends()
	_saved()
	finished = true


func _base(seed_value: int = 1801, people: int = 7) -> GameSession:
	var s: GameSession = account(seed_value, people)
	calm(s)
	s.decision = {}
	s.clock.hours += 24 * 12
	s.citadel.rations = 60.0
	s.citadel.gold = 9000
	s.floors_cleared = 3
	for h: HeroData in s.heroes:
		h.arrived_day = 1
		h.personality_traits.assign(["Cautious"])
	return s


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(bytes(s)))


func _ask(s: GameSession, id: String) -> bool:
	var found: Dictionary = CourtyardEvents._find(id, s, DeterministicStream.new(3))
	if found.is_empty():
		return false
	found["id"] = id
	s.decision = {}
	s._ask(found)
	return not str(s.decision["text"]).contains("{")


func _of_kind(s: GameSession, doctrine: String) -> bool:
	return KnownMasters.three(s.root).any(func(m: Dictionary) -> bool: return m["doctrine"] == doctrine)


func _three() -> void:
	var firsts: Dictionary = {}
	var whole: bool = true
	for root: int in 60:
		var t: Array[Dictionary] = KnownMasters.three(root)
		var kinds: Dictionary = {}
		for m: Dictionary in t:
			kinds[m["doctrine"]] = true
			whole = whole and str(m["habit"]) != "" and RivalMasters.roster(root).any(func(r: Dictionary) -> bool: return r["name"] == m["name"])
			same(RivalMasters.one_of(root, m["doctrine"], root)["name"], m["name"], "it is always that one who writes") if root < 2 else null
		whole = whole and t.size() == 3 and kinds.size() == 3
		firsts[t[0]["name"] + t[1]["name"] + t[2]["name"]] = true
	check(whole, "every account knows three Masters of the board, each of another kind")
	check(firsts.size() >= 55, "and different accounts know different ones", str(firsts.size()))
	var s: GameSession = _base()
	s.floors_cleared = RivalMasters.BOARD_FROM      # they write once the board is there
	var all: Array = KnownMasters.three(s.root).map(func(m: Dictionary) -> String: return m["name"])
	var fair: bool = true
	for week: int in 12:
		s.last_dispatch = week * 72
		fair = fair and all.has(s.dispatch_offer()["rival"])
	check(fair, "contracts come from the three")
	for i: int in 3:
		check(_ask(s, "master_first") and str(s.decision["title"]).contains(all[i]), "%s writes once" % all[i])
		s.resolve_decision("short")
	check(not _ask(s, "master_first"), "and nobody introduces themselves twice")


func _regard() -> void:
	var s: GameSession = _base()
	s.floors_cleared = RivalMasters.BOARD_FROM
	var m: String = KnownMasters.three(s.root)[0]["name"]
	_ask(s, "master_first")
	s.resolve_decision("warm")
	same(KnownMasters.regard(s, m), 1, "a warm answer is remembered")
	for i: int in 9:
		KnownMasters.change(s, m, 1)
	same(KnownMasters.regard(s, m), 3, "up to a point")
	same(KnownMasters.gems(s, m), 650, "whoever likes you pays more")
	KnownMasters.change(s, m, -9)
	same(KnownMasters.gems(s, m), 350, "whoever does not pays less")
	KnownMasters.change(s, "Nobody", 2)
	check(not s.known.has("Nobody"), "the other 21 are only names")


func _met_again() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[1]
	var friend: HeroData = s.heroes[2]
	s.bonds.ties.clear()
	s.bonds.bind(h, friend, "bonded", "Old Friends", "x")
	raise_to(h, 6)
	var m: String = KnownMasters.three(s.root)[0]["name"]
	s.send_away(h, m, "Tactician")
	check(not _ask(s, "met_again"), "not on the day after")
	s.clock.hours += 24 * 8
	s = _again(s)
	check(_ask(s, "met_again") and s.decision["subject"] == friend.hero_id, "a week later they are at the gate, and the friend sees them")
	s.citadel.gold = 0
	var back: Dictionary = s.decision_choices().filter(func(c: Dictionary) -> bool: return c["id"] == "back")[0]
	check(s.choice_problem(back) != "" and not s.resolve_decision("back")["ok"] and s.hero(h.hero_id) == null, "nobody comes back for nothing")
	s.citadel.gold = 9000
	var price: int = int(s.decision["values"]["price"])
	s.resolve_decision("back")
	var home: HeroData = s.hero(h.hero_id)
	check(home != null and home.visual == h.visual and home.hero_name == h.hero_name, "the same person comes home, not somebody like them")
	check(s.citadel.gold == 9000 - price and price > 0, "for what was asked")
	check(home.level > 6 and s.sent_away.is_empty(), "a little better than they left", str(home.level))
	check(s.bonds.bonded_partners(home.hero_id).has(friend.hero_id), "and the two are friends as before")
	check(home.memories.any(func(x: Dictionary) -> bool: return x["kind"] == "came_back"), "they remember that they were sent")
	check(price > CourtyardEvents.price_of(HeroData.from_dict(h.to_dict())), "it costs more than anybody would have paid for them", str(price))
	KnownMasters.change(s, m, 3)
	check(KnownMasters.price(s, {"hero": h.to_dict(), "rival": m}) >= CourtyardEvents.price_of(h), "also from somebody who likes you")
	raise_to(home, 15)
	check(TraineeDispatch.problem(home, 9999, -1) != "" and not _calls_for(s, home), "and nobody can be sent away twice")
	# The friend died in the meantime
	s = _base()
	h = s.heroes[1]
	friend = s.heroes[2]
	s.bonds.ties.clear()
	s.bonds.bind(h, friend, "bonded", "Old Friends", "x")
	s.send_away(h, m, "Tactician")
	s.memorial.record_death(friend, "home", s.clock.day(), "a goblin", 1, {})
	s._remove(friend)
	s.clock.hours += 24 * 8
	_ask(s, "met_again")
	s.resolve_decision("back")
	check(s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains("asked for %s first" % friend.given_name())), "they ask for whoever died while they were away")
	# Refusing them the hour
	s = _base()
	s.send_away(s.heroes[1], m, "Tactician")
	s.clock.hours += 24 * 8
	_ask(s, "met_again")
	s.resolve_decision("gate")
	check(KnownMasters.regard(s, m) == -1 and not _ask(s, "met_again"), "a shut gate is remembered, and they do not come twice")


## Whether any Master still asks for them.
func _calls_for(s: GameSession, h: HeroData) -> bool:
	for id: String in ["buyout", "spare_people"]:
		if CourtyardEvents._rival_calls(id, s, [h, h, h, h]).get("subject", "") == h.hero_id:
			return true
	return false


func _champion() -> void:
	var s: GameSession = _base()
	s.send_away(s.heroes[1], "Somebody", "Synthesis Grinder")
	s.clock.hours += 24 * 8
	check(not _ask(s, "met_again") and _ask(s, "their_champion"), "whoever went to a Grinder is not met again. Their champion is")
	check(not s.decision_choices().any(func(c: Dictionary) -> bool: return c["effects"].has("home")), "and there is nobody to ask back")


## Until the Tower has somebody.
static func _until_left(s: GameSession) -> int:
	for i: int in 200:
		s.clock.hours += 24
		LeftBehind.dawn(s)
		if LeftBehind.is_one(s):
			return i
	return -1


func _left_begins() -> void:
	var s: GameSession = _base()
	s.floors_cleared = 1
	check(_until_left(s) < 0, "nobody is left behind before Floor 2 is cleared")
	s = _base()
	check(_until_left(s) >= 0 and s.left["id"] == "", "later somebody is", str(s.left.keys()))
	check(KnownMasters.three(s.root).any(func(m: Dictionary) -> bool: return m["name"] == s.left["rival"]), "from a lobby you know")
	check(LeftBehind.line(s, int(s.left["floor"])).contains(s.left["name"]) and LeftBehind.line(s, int(s.left["floor"]) + 1) == "", "the page of that floor says who, and for how long")
	s.clock.hours += 24 * 10
	LeftBehind.dawn(s)
	check(not LeftBehind.is_one(s), "in the end the Tower keeps them")
	s = _base()
	var h: HeroData = s.heroes[1]
	s.send_away(h, KnownMasters.three(s.root)[0]["name"], "P2W Tyrant")
	_until_left(s)
	check(s.left["id"] == h.hero_id and s.left["name"] == h.given_name(), "whom you sent away is the first to be found there")
	check(not _ask(s, "met_again"), "and is not at your gate at the same time")


## A fight on their floor, up to the moment they are there.
func _up_there(ours: bool, cold: bool = false) -> GameSession:
	var s: GameSession = _base()
	s.bonds.ties.clear()
	if ours:
		s.bonds.bind(s.heroes[6], s.heroes[0], "bonded", "Old Friends", "x")
		s.send_away(s.heroes[6], KnownMasters.three(s.root)[0]["name"], "P2W Tyrant")
	_until_left(s)
	s.left["floor"] = 2
	calm(s)
	for h: HeroData in s.heroes:
		raise_to(h, 9)
		if cold:
			h.personality_traits.assign(["Cold-Blooded"])
	s.start_expedition(2, ids(s), s.heroes[0].hero_id)
	for i: int in 3000:
		if int(s.raid.guest.get("uid", -1)) < 0:
			s.raid.tick()
	return s


func _left_fight() -> void:
	var s: GameSession = _up_there(true)
	var sim: CombatSimulator = s.raid
	var m: CombatUnit = sim.unit(int(sim.guest["uid"]))
	check(m != null and m.team == 1 and m.label == s.left["name"], "they stand with the enemy")
	check(LeftBehind.person(sim).visual == HeroData.from_dict(s.left["hero"]).visual, "and look like themselves")
	var wave: int = 0
	for i: int in sim.next_wave:
		wave += (sim.bp.enemy_squad_definitions[i]["units"] as Array).size()
	check(sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 1).size() <= wave, "in the place of others, not one more")
	var friend: CombatUnit = sim.living(0)[0]
	var other: CombatUnit = sim.living(0)[1]
	check(LeftBehind.apart(sim, friend, m) > LeftBehind.apart(sim, other, m) and LeftBehind.apart(sim, other, m) > 0.0, "nobody goes for them first, their friend last of all")
	check(Grudge.pull(sim, m, friend) < 0.0, "and they go round their friend")
	var mid: GameSession = _again(s)
	check(mid.raid.guest["name"] == sim.guest["name"] and LeftBehind.person(mid.raid) != null, "a fight saved in the middle knows them")
	m.hp = m.max_hp * 0.51
	for i: int in 6:
		if not m.gone:
			sim._strike(other, m, 1.0)
	check(m.gone and not m.dead and sim.guest["state"] == "down", "beaten, they put the weapon down")
	check(not sim.living(1).has(m), "and nobody strikes any more")
	s = _up_there(false)
	m = s.raid.unit(int(s.raid.guest["uid"]))
	m.hp = 1.0
	s.raid._kill_monster(m, s.raid.living(0)[0])
	check(m.gone and not m.dead, "nor does one blow too many kill them")
	s.raid.outcome = "evacuated"
	s.finish_expedition()
	check(s.left["state"] == "up", "but when your people run, they get up again")
	# Fought to the end by itself, over several accounts
	var ends: Dictionary = {}
	for seed_value: int in 6:
		var t: GameSession = _base(1810 + seed_value)
		_until_left(t)
		t.left["floor"] = 2
		calm(t)
		for h: HeroData in t.heroes:
			raise_to(h, 9)
		t.start_expedition(2, ids(t), t.heroes[0].hero_id)
		while t.raid.outcome == "" and t.raid.ticks < 14000:
			t.raid.tick()
		ends[t.raid.guest["state"]] = int(ends.get(t.raid.guest["state"], 0)) + 1
	check(not ends.has("dead") and int(ends.get("down", 0)) >= 4, "in whole fights nobody kills them by accident", str(ends))


func _done(ours: bool) -> GameSession:
	var s: GameSession = _up_there(ours)
	var m: CombatUnit = s.raid.unit(int(s.raid.guest["uid"]))
	m.hp = 1.0
	s.raid._kill_monster(m, s.raid.living(0)[1])
	s.raid.outcome = "clear"
	s.finish_expedition()
	return s


func _left_answers() -> void:
	var s: GameSession = _done(false)
	var who: String = s.left["name"]
	same(str(s.decision.get("id", "")), "left_behind", "afterwards you are asked what becomes of them")
	check(not str(s.decision["text"]).contains("{"), "in whole sentences", str(s.decision["text"]))
	var n: int = s.heroes.size()
	var master: String = s.left["rival"]
	s.resolve_decision("take")
	check(s.heroes.size() == n + 1 and s.heroes[-1].given_name() == who, "taken in, they are one of yours")
	check(KnownMasters.regard(s, master) == -1 and not LeftBehind.is_one(s), "and their Master has heard")
	s = _done(true)
	var id: String = s.left["id"]
	s.resolve_decision("take")
	check(s.hero(id) != null and s.sent_away.is_empty() and s.bonds.bonded_partners(id).has(s.heroes[0].hero_id), "whom you had sent away is home again, beside their friend")
	s = _done(true)
	s.resolve_decision("word")
	check(s.sent_away.size() == 1 and KnownMasters.regard(s, s.sent_away[0]["rival"]) == 1, "sent back, they are with their Master again, who thanks you")
	s = _done(false)
	s.resolve_decision("go")
	check(s.threads.size() == 1, "let go, something may come of it")
	s.clock.hours += 24 * 11
	same(str(Chains.due(s, s.clock.day()).get("id", "")), "left_gift", "a sack by the gate")
	# Nothing else may hide it: asked again at dawn
	s = _done(false)
	s.decision = {}
	same(str(LeftBehind.dawn(s).get("id", "")), "left_behind", "if something else was asked first, they are still sitting there in the morning")


func _left_killed() -> void:
	var s: GameSession = _up_there(true, true)
	var m: CombatUnit = s.raid.unit(int(s.raid.guest["uid"]))
	var friend: HeroData = s.heroes[0]
	friend.personality_traits.assign(["Cautious"])
	var stress: float = friend.stress
	m.hp = 1.0
	s.raid._kill_monster(m, s.raid.living(0)[1])
	check(m.dead and s.raid.guest["state"] == "dead", "somebody cold does not hold back")
	check(friend.stress > stress, "and the others saw it")
	s.raid.outcome = "clear"
	var loyal: float = friend.loyalty
	s.finish_expedition()
	check(not LeftBehind.is_one(s) and friend.loyalty < loyal and not s.sent_away[0].has("hero"), "their friend does not forgive it, and they are not met again")


## An expedition from which one of them ran, cut by the first of the squad.
func _ran(seed_value: int) -> GameSession:
	var s: GameSession = _base(seed_value)
	s.floors_cleared = 2
	s.start_expedition(2, ids(s), s.heroes[0].hero_id)
	var m: CombatUnit = s.raid._spawn("raider", Vector2(9, 5))
	m.scars[s.heroes[1].hero_id] = 20.0
	m.scars[s.heroes[2].hero_id] = 90.0
	m.hp = m.max_hp * 0.4
	m.gone = true
	s.raid.outcome = "clear"
	s.finish_expedition()
	s.decision = {}
	s.floors_cleared = 3
	return s


func _with_grudge() -> GameSession:
	for i: int in 40:
		var s: GameSession = _ran(1830 + i)
		if Grudge.is_one(s):
			return s
	return null


func _grudge() -> void:
	var s: GameSession = _with_grudge()
	var by: HeroData = s.heroes[2]
	check(s.grudge["by_id"] == by.hero_id and int(s.grudge["floor"]) == 4, "one that ran remembers who hurt it most", str(s.grudge))
	s = _again(s)
	by = s.heroes[2]
	calm(s)
	check(Grudge.line(s, 4, "").contains(by.given_name()) and Grudge.line(s, 3, "") == "", "the page of the floor says whom it wants")
	s.start_expedition(4, ids(s), s.heroes[0].hero_id)
	for i: int in 3000:
		if int(s.raid.grudge.get("uid", -1)) < 0:
			s.raid.tick()
	var m: CombatUnit = s.raid.unit(int(s.raid.grudge["uid"]))
	check(m != null and m.label == s.grudge["name"] and m.elite == "scarred", "it comes, and it has scars")
	var wanted: CombatUnit = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero == by)[0]
	check(Grudge.pull(s.raid, m, wanted) > 0.0 and Grudge.pull(s.raid, m, s.raid.living(0)[0]) == 0.0, "for one of them")
	var mid: GameSession = _again(s)
	check(int(mid.raid.grudge["uid"]) == m.uid, "a fight saved in the middle knows it")
	s.raid._kill_monster(m, wanted)
	s.raid.outcome = "clear"
	s.finish_expedition()
	check(not Grudge.is_one(s) and by.memories.any(func(x: Dictionary) -> bool: return x["kind"] == "settled"), "whoever ends it themselves keeps that")
	check(not s.reasons(by.hero_id).is_empty(), "and is steadier for it", str(s.reasons(by.hero_id)))


func _grudge_ends() -> void:
	# They stay at home
	var s: GameSession = _with_grudge()
	var by: String = s.grudge["by_id"]
	for i: int in 3:
		calm(s)
		var four: Array[String] = ids(s, 7).filter(func(id: String) -> bool: return id != by)
		s.start_expedition(4, four.slice(0, 5), four[0])
		check(s.raid.grudge.is_empty(), "without them it does not come") if i == 0 else null
		s.raid.outcome = "evacuated"
		s.finish_expedition()
		s.decision = {}
		s.heroes.filter(func(h: HeroData) -> bool: return h.fatigue > 0.0).all(func(h: HeroData) -> bool: h.fatigue = 0.0; return true)
	check(not Grudge.is_one(s), "it looks for them three times and gives up", str(s.grudge))
	# It gets what it came for, and Nemesis takes it from there
	s = _with_grudge()
	calm(s)
	by = s.grudge["by_id"]
	s.start_expedition(4, ids(s), s.heroes[0].hero_id)
	for i: int in 3000:
		if int(s.raid.grudge.get("uid", -1)) < 0:
			s.raid.tick()
	var m: CombatUnit = s.raid.unit(int(s.raid.grudge["uid"]))
	var lost: CombatUnit = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == by)[0]
	s.raid._kill_hero(lost, m.label, m.uid)
	s.raid.outcome = "evacuated"
	s.finish_expedition()
	check(not Grudge.is_one(s) and s.nemesis.get("of_id", "") == by and s.nemesis["name"] == m.label, "if it wins, it walks off with their weapon and keeps its name", str(s.nemesis.get("name", "")))
	check(int(s.nemesis["floor"]) == 6, "two floors higher")
	same(Nemesis.place(5), 6, "but never on a chieftain's floor, where nobody comes after the first")
	# They are gone
	s = _with_grudge()
	s._remove(s.hero(s.grudge["by_id"]))
	Grudge.dawn(s)
	check(not Grudge.is_one(s), "whoever is not here any more is not looked for")
	var n: int = 0
	for i: int in 40:
		n += int(Grudge.is_one(_ran(1900 + i)))
	check(n >= 10 and n <= 30, "not every one that runs remembers", "%d of 40" % n)


func _saved() -> void:
	var s: GameSession = _base()
	_until_left(s)
	KnownMasters.change(s, KnownMasters.three(s.root)[1]["name"], 2)
	check(bytes(GameSession.from_dict(s.to_dict())) == bytes(s), "all of it is in the save")
	var d: Dictionary = s.to_dict()
	for k: String in ["known", "left", "grudge"]:
		d.erase(k)
	d["sent_away"] = [{"id": "x", "name": "Old Friend", "rival": "Grey Tax", "doctrine": "Tactician", "day": 1, "friend": "", "wrote": true}]
	var old: GameSession = GameSession.from_dict(d)
	for i: int in 30:
		old.wait_until_dawn()
		old.decision = {}
	check(old.clock.day() > 30 and old.sent_away.size() == 1, "an older save goes on, and whoever left before is only a name")
