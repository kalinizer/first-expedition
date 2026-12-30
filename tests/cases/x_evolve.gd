extends TestCase
## Learning from experience: people, squads, the house and the other side. The rules, not how much it helps; that is tests/LifeTrial.gd.


func title() -> String:
	return "Learning from experience: habits, drill, customs, and what the enemy learns"


func run() -> void:
	_nothing_learned_changes_nothing()
	_watching_changes_nothing()
	_one_event_is_not_enough()
	_two_people_two_lessons()
	_kept_halved_dropped()
	_the_trouble_it_cures()
	_reasons_are_true()
	_bounds()
	_broken_files()
	_old_saves()
	_same_life_same_person()
	_a_way_changes_what_they_do()
	_drill()
	_folk()
	_customs()
	_off_switch()
	_bred()
	_pages()
	_found_by_review()
	finished = true


## A finished fight nobody was hurt in, with whatever the check needs written into it.
func _over(s: GameSession, outcome: String = "clear", low: float = 0.4) -> CombatSimulator:
	s.start_expedition(maxi(1, s.floors_cleared), ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	sim.mind["edge0"] = 1.0
	for u: CombatUnit in sim.units:
		if u.team == 0:
			u.lowest = low
			u.damage_dealt = 100.0
	for i: int in 4:                     # a pack of four, so that there was something to meet
		sim._spawn("goblin", Vector2(20, 5 + i))
	for m: CombatUnit in sim.living(1):
		if outcome == "clear":
			m.dead = true
	sim.outcome = outcome
	return sim


func _done(s: GameSession) -> void:
	s.raid = null
	s.raid_squad.clear()


func _account() -> GameSession:
	var s: GameSession = account(11)
	calm(s)
	s.floors_cleared = 3
	for h: HeroData in s.heroes:
		h.personality_traits.clear()
	return s


func _live(s: GameSession, h: HeroData, moment: String, outcome: String = "clear", low: float = 0.4) -> Array[Dictionary]:
	var sim: CombatSimulator = _over(s, outcome, low)
	var u: CombatUnit
	for x: CombatUnit in sim.units:
		if x.hero == h:
			u = x
	if moment != "":
		Lived.note(u, moment, Ways.SWARM, 5.0)
		u.lived["peril"] = 1.0           # so that nothing is read out of having stood it
	var out: Array[Dictionary] = Habits.learn(h, sim, u, s.clock.day())
	_done(s)
	return out


func _nothing_learned_changes_nothing() -> void:
	var s: GameSession = raid(21, 2)
	var plain: bool = s.raid.living(0).all(func(u: CombatUnit) -> bool: return not u.sway.has("ways"))
	check(plain and not s.raid.mind.has("folk") and not s.raid.mind.has("like"), "nobody has learned anything: the fight is told nothing")
	var u: CombatUnit = s.raid.living(0)[0]
	s.raid._spawn("goblin", Vector2(9, 6))
	var m: CombatUnit = s.raid.living(1)[0]
	near(Ways.pull(u, m, null, true) + Ways.place(u, m, Vector2(8, 6)) + Ways.of(u, m, "care"), 0.0, "every number is 0 then")


func _watching_changes_nothing() -> void:
	var a: GameSession = raid(22, 2)
	var b: GameSession = raid(22, 2)
	for i: int in 500:
		a.raid.tick()
		b.raid.tick()
		for u: CombatUnit in b.raid.units:
			u.lived.clear()              # forget it all, all the time
	same(Rewatch.mark(a.raid), Rewatch.mark(b.raid), "what is written down about a fight never changes it")
	check(a.raid.units.any(func(u: CombatUnit) -> bool: return not u.lived.is_empty()), "and something is written down")


func _one_event_is_not_enough() -> void:
	var s: GameSession = _account()
	var h: HeroData = s.heroes[0]
	var first: Array[Dictionary] = _live(s, h, "out_of_breath")
	check(first.is_empty() and Habits.value(h, "swarm", "breath") == 0.0, "one bad fight changes nobody")
	check((h.habits["sum"] as Dictionary).has("swarm/breath"), "but it is remembered as evidence")
	var second: Array[Dictionary] = _live(s, h, "out_of_breath")
	check(second.size() == 1 and second[0]["kind"] == "trying" and Habits.value(h, "swarm", "breath") > 0.0, "the second of the same kind makes them try something", str(second))
	check(Habits.value(h, "brutes", "breath") == 0.0, "and only against that sort of enemy")
	var easy: GameSession = _account()
	for i: int in 4:
		_live(easy, easy.heroes[0], "out_of_breath", "clear", 1.0)
	check((easy.heroes[0].habits["log"] as Array).is_empty(), "four fights nobody was in danger in teach less than two that were close")


func _two_people_two_lessons() -> void:
	var s: GameSession = _account()
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	a.personality_traits.assign(["Protective"])
	b.personality_traits.assign(["Cold-Blooded"])
	var ra: Dictionary = Habits.reading(a, "friend_fell", "swarm")
	var rb: Dictionary = Habits.reading(b, "friend_fell", "swarm")
	check(ra["way"] == "guard" and rb["way"] == "finish", "a friend falls: one learns to guard, the other to finish faster", "%s, %s" % [ra, rb])
	var ways: Dictionary = {}
	for i: int in 40:
		var h: HeroData = HeroData.from_dict(a.to_dict())
		h.hero_id = "TEST-%d" % i
		h.personality_traits.clear()
		ways[Habits.reading(h, "swamped", "swarm")["way"]] = true
	check(ways.size() >= 2, "even without a trait between them, forty people do not all read the same thing into it", str(ways.keys()))


func _kept_halved_dropped() -> void:
	for want: Array in [["kept", 0.02], ["halved", -0.05], ["dropped", -0.3]]:
		var s: GameSession = _account()
		var h: HeroData = s.heroes[0]
		h.habits = Habits.sound({"usual": {"swarm": [0.5, 0.0]}, "met": {"swarm": 4}})
		h.habits["log"] = []
		Habits.begin(h, "swarm", "care", 0.3, {"worn_down": 2}, 3, 2)
		var said: Dictionary = {}
		for i: int in int(Habits.rule("try")):
			said = Habits._judge(h, "swarm", want[1], 4 + i, 2)
		same(said.get("kind", ""), want[0], "after three fights: %s" % want[0])
		near(Habits.value(h, "swarm", "care"), {"kept": 0.3, "halved": 0.15, "dropped": 0.0}[want[0]], "and the way is where that leaves it")
		check((h.habits["off"] as Dictionary).has("swarm/care") == (want[0] == "dropped"), "what was given up is left alone for a while, and nothing else is")
		var row: Dictionary = h.habits["log"][-1]
		check(row["state"] == want[0] and row.has("better") and row.has("before") and row.has("judged") and row["why"] == {"worn_down": 2}, "the row says what it was, why, when, and how it went")
	var s2: GameSession = _account()
	var g: HeroData = s2.heroes[0]
	Habits.begin(g, "swarm", "breath", 0.3, {"out_of_breath": 2}, 1, 1)
	g.habits["off"] = {"swarm/breath": 3}
	check(Habits.reading(g, "out_of_breath", "swarm").get("way", "") != "breath", "nobody goes straight back to what they gave up")


func _the_trouble_it_cures() -> void:
	for again: bool in [false, true]:
		var s: GameSession = _account()
		var h: HeroData = s.heroes[0]
		for i: int in 2:
			_live(s, h, "out_of_breath")
		check(h.habits["trying"]["swarm"]["trouble"] == "out_of_breath" and float(h.habits["often"]["swarm/out_of_breath"]) > 0.3, "what is on trial remembers which trouble it is for, and how often that came")
		var said: Array[Dictionary] = []
		for i: int in 3:
			said = _live(s, h, "out_of_breath" if again else "")
		var row: Dictionary = h.habits["log"][0]
		check(int(row["came"]) == (3 if again else 0) and (float(row["rarer"]) > 0.0) != again, "then it is counted whether it came again", str(row))
		check(str(said[0]["line"]).contains("It has not happened since") != again, "and that is only said where it is true", said[0]["line"])


func _reasons_are_true() -> void:
	var s: GameSession = _account()
	var h: HeroData = s.heroes[0]
	_live(s, h, "out_of_breath")
	var said: Array[Dictionary] = _live(s, h, "out_of_breath")
	check(str(said[0]["line"]).contains("Was hit with no breath left in two fights"), "the reason names what happened, and how often", said[0]["line"])
	var bad: Array[String] = []
	for sort: String in Ways.SORTS:
		for way: String in Ways.table()["heroes"]:
			for state: String in ["trying", "kept", "halved", "dropped", "custom"]:
				for m: String in Ways.table()["moments"]:
					if m != "_note":
						var line: String = Habits.told(h, {"sort": sort, "way": way, "from": 0.0, "to": 0.3, "state": state, "why": {m: 2}})
						if line.contains("{") or line.contains("  ") or not line.ends_with("."):
							bad.append(line)
	check(bad.is_empty(), "every line that can be said is a whole sentence", str(bad.slice(0, 3)))


func _bounds() -> void:
	var s: GameSession = _account()
	var h: HeroData = s.heroes[0]
	h.personality_traits.assign(["Protective", "Loyal"])
	for i: int in 60:
		_live(s, h, "saved_one" if i % 3 > 0 else "friend_fell")
	var most: float = 0.0
	for sort: String in h.habits["ways"]:
		for way: String in h.habits["ways"][sort]:
			most = maxf(most, absf(h.habits["ways"][sort][way]))
	check(most > 0.3 and most <= 1.0, "sixty fights of the same lesson stay inside the ends", str(most))
	check((h.habits["log"] as Array).size() <= int(Habits.rule("log")), "and the book does not grow for ever")
	check(var_to_bytes(h.habits).size() < 6000, "sixty fights fit into a few kilobytes", str(var_to_bytes(h.habits).size()))
	var both: Dictionary = Habits.for_fight(h, 1.0)
	check(float(both["swarm"]["guard"]) <= 1.0, "with everything a squad adds, still inside them")


func _broken_files() -> void:
	var junk: Array = [null, 3, "x", [], {"ways": 4}, {"ways": {"swarm": {"care": NAN, "fly": 1.0, "guard": 99.0}, "ghosts": {}}},
		{"sum": {"swarm/care": [1], "x": 3, 5: 1}, "log": [1, {}, {"sort": "swarm"}], "trying": {"swarm": {"way": 7}}, "with": {4: "x"}, "plans": {"fly": 1, "close": 9}, "off": {"swarm/care": INF}, "usual": {"swarm": [1]}}]
	var fine: bool = true
	for j: Variant in junk:
		var d: Dictionary = Habits.sound(j)
		for sort: String in d.get("ways", {}):
			for way: String in d["ways"][sort]:
				fine = fine and is_finite(d["ways"][sort][way]) and absf(d["ways"][sort][way]) <= 1.0
		fine = fine and (d.get("sum", {}) as Dictionary).is_empty() and (d.get("log", []) as Array).is_empty() and (d.get("trying", {}) as Dictionary).is_empty() and (d.get("off", {}) as Dictionary).is_empty()
	check(fine, "whatever is broken in a file is left out, and what is too much is cut down")
	near(Habits.sound(junk[5])["ways"]["swarm"]["guard"], 1.0, "the rest of a half broken one survives")
	check(Folk.sound({"3": {"ways": {"shield": 7.0, "fly": 1.0}}, "99": {"ways": {"shield": 1.0}}, "x": 1}).keys() == ["3"], "the same for what the enemy knows")
	check(Custom.sound({"swarm/care": {"value": 1}, "x/y": {}, "boss/guard": {"value": 0.5, "from": "Ada", "from_id": "A", "day": 3}}).keys() == ["boss/guard"], "and for customs")
	var s: GameSession = _account()
	for i: int in 9:
		_live(s, s.heroes[0], ["out_of_breath", "saved_one", "swamped"][i % 3])
	same(var_to_str(Habits.sound(s.heroes[0].habits)), var_to_str(Habits.sound(Habits.sound(s.heroes[0].habits))), "checking twice is checking once")
	same(Habits.sound(s.heroes[0].habits)["ways"], s.heroes[0].habits["ways"], "and nothing that is whole is touched")
	same(Habits.sound(s.heroes[0].habits)["log"], s.heroes[0].habits["log"], "nor its reasons")


func _old_saves() -> void:
	var lived: GameSession = LifeTrialRun.lived(4, 9, 2, 5, 4)
	Custom.dawn(lived)
	same(bytes(GameSession.from_dict(bytes_to_var(bytes(lived)))).hex_encode().md5_text(), bytes(lived).hex_encode().md5_text(), "people who have learned come back from a file byte for byte")
	var s: GameSession = _account()
	var d: Dictionary = s.to_dict()
	d.erase("evolve")
	for row: Dictionary in d["heroes"]:
		row.erase("habits")
	var old: GameSession = GameSession.from_dict(d)
	check(old.evolve.is_empty() and old.heroes.all(func(h: HeroData) -> bool: return h.habits.is_empty()), "a save from before any of this opens, with nobody having learned anything")
	old.start_expedition(1, ids(old), old.heroes[0].hero_id)
	check(old.raid != null and not old.raid.living(0)[0].sway.has("ways"), "and they fight as they always did")
	var run: GameSession = raid(23, 3)
	run.heroes[0].habits = Habits.sound({"ways": {"swarm": {"care": 0.5}}})
	for i: int in 200:
		run.raid.tick()
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(run.to_dict())))
	for i: int in 200:
		run.raid.tick()
		back.raid.tick()
	same(Rewatch.mark(back.raid), Rewatch.mark(run.raid), "saved in the middle of a fight, it goes on as it would have")
	same(back.raid.units[0].lived, run.raid.units[0].lived, "and so does what is written down about it")


func _same_life_same_person() -> void:
	var a: Dictionary = LifeTrialRun.life(3, 6, 2, 31, 4, "all")
	var b: Dictionary = LifeTrialRun.life(3, 6, 2, 31, 4, "all")
	check(MindsRun.report(a["account"]).size() > 12, "and the report for whoever works on this can be written about it")
	a.erase("account")
	b.erase("account")
	same(var_to_str(a), var_to_str(b), "the same life twice gives the same people")


func _a_way_changes_what_they_do() -> void:
	var s: GameSession = raid(24, 2)
	var u: CombatUnit = s.raid.living(0)[0]
	var friend: CombatUnit = s.raid.living(0)[1]
	s.raid._spawn("goblin", u.pos + Vector2(4, 0))
	s.raid._spawn("goblin", u.pos + Vector2(5, 0.5))
	var foes: Array[CombatUnit] = s.raid.living(1).slice(-2)
	foes[1].target = friend.uid
	friend.hp = u.hp * 0.9
	for a: CombatUnit in s.raid.living(0):
		a.target = -1
		a.sway.erase("guard")
	u.sway.erase("ways")
	friend.hp = friend.max_hp * 0.8
	u.hp = u.max_hp
	var before: CombatUnit = s.raid._choose_for_hero(u, foes)
	u.sway["ways"] = {"swarm": {"guard": 1.0}}
	var after: CombatUnit = s.raid._choose_for_hero(u, foes)
	check(before == foes[0] and after == foes[1], "somebody who has learned to guard leaves the nearer one for the one on their friend")
	u.sway["ways"] = {"shots": {"guard": 1.0}}
	check(s.raid._choose_for_hero(u, foes) == foes[0], "but not when that was learned about bowmen")


func _drill() -> void:
	var s: GameSession = _account()
	near(Drill.known(s.heroes), 0.0, "strangers do not know each other")
	for h: HeroData in s.heroes:
		h.habits = Habits.sound({"plans": {"cover": 0.3}})
		for o: HeroData in s.heroes:
			if o != h:
				h.habits["with"][o.hero_id] = 12
	var old: float = Drill.known(s.heroes)
	var trusted: float = float(Drill.like(s.heroes)["cover"])
	near(old, 12.0 / 18.0, "twelve fights together is two thirds of the way")
	check(trusted > 0.2, "a squad that knows each other shares what it trusts", str(trusted))
	var fresh: HeroData = HeroData.from_dict(s.heroes[4].to_dict())
	fresh.hero_id = "NEW"
	fresh.habits = {}
	var mixed: Array = s.heroes.slice(0, 4) + [fresh]
	check(Drill.known(mixed) < old * 0.7 and float(Drill.like(mixed)["cover"]) < trusted * 0.9, "one of five replaced: they know each other less, and agree less")
	check(str(Drill.words(mixed)["text"]).contains(fresh.given_name()), "and the page names who is new")
	var many: Array = [s.heroes[0]]
	for i: int in 4:
		var x: HeroData = HeroData.from_dict(fresh.to_dict())
		x.hero_id = "N%d" % i
		many.append(x)
	check(Drill.known(many) == 0.0 and Drill.like(many).is_empty(), "one veteran among strangers brings no squad along")
	var sim: CombatSimulator = _over(s)
	for i: int in 8:
		Drill.learn(sim, mixed, 1)
	check(Drill.known_by(fresh, mixed) > 0.5, "after eight fights the newcomer is one of them")
	_done(s)


func _folk() -> void:
	var s: GameSession = _account()
	var sim: CombatSimulator = _over(s, "clear")
	for u: CombatUnit in sim.units:
		if u.team == 0:
			u.style = "ranged"
			Lived.note(u, "harm", "swarm", 100.0)
	Folk.learn(s, sim, 3)
	check((s.evolve.get("folk", {}) as Dictionary).is_empty(), "with every one of them dead nobody learns anything")
	var ran: CombatUnit = sim.units[-1]
	ran.dead = false
	ran.gone = true
	Folk.learn(s, sim, 3)
	Folk.learn(s, sim, 3)
	var knows: Dictionary = Folk.for_fight(s, 3)
	check(float(knows.get("reach_back", 0.0)) > 0.2 and not knows.has("keep_off"), "one who got away tells of the bows, and only of what was there to see", str(knows))
	check(Folk.for_fight(s, 4).is_empty(), "the next floor has not heard of it yet")
	check(str(Folk.words(s, 3)[0]["why"]).contains(str(ran.label)), "the page says who saw it", str(Folk.words(s, 3)))
	check(Folk.words(s, 3).any(func(w: Dictionary) -> bool: return w["answer"] != ""), "and what can be done about it")
	Folk.dawn(s)
	var heard: float = float(Folk.for_fight(s, 4).get("reach_back", 0.0))
	check(heard > 0.0 and heard < float(Folk.for_fight(s, 3)["reach_back"]), "a day later it has, and knows less of it")
	check(Folk.for_fight(s, 5).is_empty(), "two floors away nobody has")
	for i: int in 200:
		Folk.dawn(s)
	check(Folk.for_fight(s, 3).is_empty(), "what nobody sees again is forgotten")
	s.evolve["folk"] = {"10": {"ways": {"shield": 0.8}, "why": {"shield": {"what": "x", "by": "Goblin", "many": 1, "day": 1, "heard": 0}}, "fresh": true}}
	Folk.dawn(s)
	check(Folk.for_fight(s, 11).is_empty() and not Folk.for_fight(s, 9).is_empty(), "goblins tell goblins, not the drowned")
	var greedy: Dictionary = {}
	for way: String in Ways.table()["folk"]:
		greedy[way] = 0.8
	Folk._afford(greedy)
	var sum: float = 0.0
	for way: String in greedy:
		sum += float(greedy[way]) if way != "nerve" else 0.0
	check(sum <= float(Folk.rules()["most"]) + 0.01, "they cannot have an answer to everything")
	var m: CombatUnit = sim.units[-1]
	var power: Array = [m.power, m.max_hp, m.armor, m.speed]
	_done(s)
	s.evolve["folk"] = {"3": {"ways": {"reach_back": 0.8, "nerve": 0.8}, "why": {}, "fresh": false}}
	var sim2: CombatSimulator = _over(s, "clear")
	var n: CombatUnit = sim2.units[-1]
	same([n.power, n.max_hp, n.armor, n.speed], power, "what they know never makes them stronger")
	_done(s)


func _customs() -> void:
	var s: GameSession = _account()
	var knows: Dictionary = {"ways": {"swarm": {"guard": 0.7}}, "log": [{"day": 2, "floor": 1, "sort": "swarm", "way": "guard", "from": 0.4, "to": 0.7, "why": {"saved_one": 2}, "state": "kept"}]}
	s.heroes[0].habits = Habits.sound(knows)
	Custom.dawn(s)
	check((s.evolve["custom"] as Dictionary).is_empty(), "what one person does is no custom")
	s.heroes[1].habits = Habits.sound(knows)
	s.heroes[1].habits["log"][0]["day"] = 9
	for i: int in 12:
		Custom.dawn(s)
	var row: Dictionary = s.evolve["custom"].get("swarm/guard", {})
	check(not row.is_empty() and row["from_id"] == s.heroes[0].hero_id, "two make one, and it is known who began it")
	var young: HeroData = s.heroes[2]
	var has: float = Habits.value(young, "swarm", "guard")
	check(has > 0.0 and has < 0.7, "whoever lives there picks some of it up, never all of it", str(has))
	check(young.habits["log"][-1]["why"] == {"house": s.heroes[0].given_name()} and young.memories == s.heroes[2].memories and young.memories.is_empty(), "it says from whom, and no memory comes with it")
	check(not Custom.words(s).is_empty(), "the Archive tells of it")
	s.heroes.remove_at(0)
	for i: int in 3:
		Custom.dawn(s)
	check((s.evolve["custom"] as Dictionary).has("swarm/guard") and Custom.words(s)[0].contains("no longer here"), "it outlives whoever began it")
	for h: HeroData in s.heroes:
		h.habits = {}
	for i: int in 40:
		s.evolve["custom"].merge({})
		Custom._day(s, s.evolve["custom"], "swarm", "guard")
	check(not (s.evolve["custom"] as Dictionary).has("swarm/guard"), "and dies out when nobody does it any more")
	var m: HeroData = s.heroes[0]
	var p: HeroData = s.heroes[1]
	m.habits = Habits.sound(knows)
	p.habits = {}
	for i: int in 200:
		Custom.lesson(s, m, p)
	near(Habits.value(p, "swarm", "guard"), 0.7 * float(Custom.rules()["share"]), "a teacher passes on part of it, however long it takes")
	p.habits = Habits.sound({"ways": {"swarm": {"guard": -0.4}}})
	Custom.lesson(s, m, p)
	near(Habits.value(p, "swarm", "guard"), -0.4, "and nobody is talked out of what they found out themselves")


func _off_switch() -> void:
	var s: GameSession = _account()
	s.heroes[0].habits = Habits.sound({"ways": {"swarm": {"guard": 0.7}}})
	s.evolve = {"v": 1, "folk": {"1": {"ways": {"shield": 0.5}, "why": {}, "fresh": false}}, "custom": {}}
	Habits.paused = true
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	check(not s.raid.living(0)[0].sway.has("ways") and not s.raid.mind.has("folk"), "switched off, everybody is back on the judgement they started from")
	Habits.paused = false
	near(Habits.value(s.heroes[0], "swarm", "guard"), 0.7, "and nothing they learned is lost")
	_done(s)


func _pages() -> void:
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/glyphs.json"))
	var rx: RegEx = RegEx.create_from_string("glyph\\([^\\n]*")
	var word: RegEx = RegEx.create_from_string("\"([a-z]+)\"")
	var line: String = ""
	for l: RegExMatch in rx.search_all(FileAccess.get_file_as_string("res://ui/overlays/DebriefOverlay.gd")):
		if l.get_string().contains('"folk"'):
			line = l.get_string().get_slice("l[", 0)
	var asked: Array[String] = []
	for w: RegExMatch in word.search_all(line):
		if not w.get_string(1) in ["folk", "squad", "dropped", "kept"]:
			asked.append(w.get_string(1))
	check(not asked.is_empty() and asked.all(func(w: String) -> bool: return known.has(w)), "every sign on the page about what was learned exists", str(asked))


## What was bred offline is only a hint: the file must be sound, nobody is handed any of it, and who somebody is still weighs more.
func _bred() -> void:
	var file: Dictionary = Tables.table("schools")
	var fine: bool = true
	for school: Dictionary in file["schools"]:
		fine = fine and school["name"] is String and float(school["gain"]) > 2.0 * float(school["error"]) and int(school["fights"]) >= 120
		for sort: String in school["ways"]:
			fine = fine and Ways.SORTS.has(sort)
			for way: String in school["ways"][sort]:
				fine = fine and is_equal_approx(Ways.clamped(way, school["ways"][sort][way]), school["ways"][sort][way])
	check(fine, "every bred way of fighting is inside the ends, and helped on fights it was not bred on by more than twice the error")
	for sort: String in file.get("sense", {}):
		for way: String in file["sense"][sort]:
			fine = fine and Ways.SORTS.has(sort) and (Ways.table()["heroes"] as Dictionary).has(way) and absf(file["sense"][sort][way]) <= 0.5
	check(fine, "and no hint is stronger than half")
	for school: Dictionary in file["schools"]:
		var sort: String = ""
		for x: String in school["ways"]:
			if (school["ways"][x] as Dictionary).size() >= 3:
				sort = x
		if sort == "":
			continue
		var h: HeroData = _account().heroes[0]
		h.weapon["kind"] = "bow"             # everything fits a bow
		Habits.book(h)
		check(Habits._click(h, 1, 1).is_empty(), "%s: nobody who has found nothing falls into it" % school["name"])
		var part: Dictionary = school["ways"][sort]
		var fits: Array = part.keys().filter(func(w: String) -> bool: return Habits.fits(h, w))
		if fits.size() < 3:
			continue
		Habits._put(h, sort, fits[0], 0.3 * signf(part[fits[0]]))
		check(Habits._click(h, 1, 1).is_empty(), "nor with one part of it")
		Habits._put(h, sort, fits[1], 0.3 * signf(part[fits[1]]))
		var l: Dictionary = Habits._click(h, 1, 1)
		check(l.get("kind", "") == "trying" and h.habits["log"][-1]["why"].has("clicked"), "with two they try the next, and it says so", str(l))
		check((h.habits["trying"] as Dictionary).has(sort), "on trial, like anything else")


## Faults found by reading and trying to break it, each with the life that showed it.
func _found_by_review() -> void:
	var s: GameSession = _account()
	var vet: HeroData = s.heroes[0]
	Habits.book(vet)
	for i: int in 8:
		vet.habits["with"]["GONE%d" % i] = 40
	var sim: CombatSimulator = _over(s)
	for i: int in 5:
		Drill.learn(sim, s.heroes.slice(0, 5), 1, s.heroes)
	check(int(vet.habits["with"].get(s.heroes[1].hero_id, 0)) == 5 and (vet.habits["with"] as Dictionary).size() <= int(Habits.rule("company")), "whoever lost all their friends still gets to know new ones", str(vet.habits["with"]))
	_done(s)

	var h: HeroData = s.heroes[1]
	h.habits = {}
	Habits.begin(h, "shots", "care", 0.3, {"big_hit": 2}, 1, 5)
	for i: int in int(Habits.rule("lapse")):
		_live(s, h, "")
	check(not (h.habits["trying"] as Dictionary).has("shots") and Habits.value(h, "shots", "care") == 0.0, "what nobody gets to try does not stand in the way for ever", str(h.habits["trying"]))
	h.habits = {}
	Habits.begin(h, "shots", "care", 0.3, {"big_hit": 2}, 1, 5)
	_live(s, h, "")
	same(Habits.sound(bytes_to_var(var_to_bytes(h.habits))), h.habits, "and how long it has waited is in the save")

	h.weapon["kind"] = "bow"
	h.habits = {}
	Habits.begin(h, "swarm", "distance", 0.3, {"big_hit": 2}, 1, 1)
	h.weapon["kind"] = "sword"
	for i: int in int(Habits.rule("try")):
		_live(s, h, "")
	check(not (h.habits["log"] as Array).any(func(r: Dictionary) -> bool: return r["way"] == "distance" and r["state"] == "kept"), "nobody finds out with a sword in hand how far off to shoot from")

	for o: HeroData in s.heroes:
		o.habits = Habits.sound({"ways": {"swarm": {"care": -0.6}}})
	var all: Dictionary = Folk.book(s)["custom"]
	all["swarm/care"] = {"value": 0.4, "from": "Somebody", "from_id": "X", "day": 1}
	for i: int in 20:
		Custom._day(s, all, "swarm", "care")
	check(not all.has("swarm/care") or float(all["swarm/care"]["value"]) < 0.0, "a custom goes when everybody has come to do the opposite", str(all))

	sim = _over(s, "clear")
	sim.units[-1].dead = false
	check(Folk.witnesses(sim).size() == 1, "whoever still stands when you have held out has seen it all")
	_done(s)
	var den: Dictionary = {"ways": {"nerve": -0.5}, "why": {"nerve": {"what": "you beat them", "by": "x", "many": 1, "day": 1, "heard": 0}}, "fresh": false}
	Folk._move(den, "nerve", 0.95, {"what": "you can be beaten", "by": "x", "many": 1, "day": 2, "heard": 0})
	check(den["why"]["nerve"]["what"] == "you can be beaten", "a reason changes with what it is a reason for")

	var odd: Dictionary = Habits.sound({"ways": {"swarm": {3: 0.2, "care": 0.2}}, "log": [{"sort": 4, "way": [], "state": 1}], "trying": {"swarm": {"way": 7}}})
	check(odd["ways"]["swarm"].size() == 1 and odd["log"].is_empty() and odd["trying"].is_empty(), "a file full of nonsense is read without a word")
	var folk: Dictionary = Folk.sound({"3": {"ways": {"nerve": 0.5, "shield": 0.5}, "why": {"nerve": {"what": "w", "by": "b", "many": "x", "day": 1, "heard": 0}}}})
	s.evolve["folk"] = folk
	(folk["3"] as Dictionary)["fresh"] = true
	Folk.dawn(s)
	check(Folk.for_fight(s, 4).has("nerve") and not Folk.for_fight(s, 4).has("shield") and Folk.words(s, 3).size() == 2, "and what has lost its reason is not passed on", str(folk))
	s.evolve["folk"] = {}

	var known: bool = true
	for f: String in Tables.table("floors_1_20")["floors"]:
		known = known and Folk.people_of(int(f)) != ""
	check(known, "somebody on every floor there is can tell the others")
	s.heroes[4].habits = Habits.sound({"ways": {"swarm": {"care": 0.6}}})
	s.start_expedition(1, [s.heroes[0].hero_id, s.heroes[1].hero_id, s.heroes[2].hero_id] as Array[String], s.heroes[0].hero_id)
	s.raid.bench[s.heroes[4].hero_id] = s.heroes[4]
	s.raid.keepers.append(s.heroes[4].hero_id)
	s.raid.ctl.ce = 100.0
	var sent: Dictionary = Reserve.send(s.raid)
	var into: CombatUnit = s.raid.units[-1]
	check(sent["ok"] and into.hero == s.heroes[4] and float(into.sway.get("ways", {}).get("swarm", {}).get("care", 0.0)) > 0.0, "whoever steps in from the portal brings what they have learned", "%s %s" % [sent, into.sway])
	_done(s)
