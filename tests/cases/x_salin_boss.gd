extends TestCase
## The Told: that every answer comes from what somebody holds, that a disputed part cannot be hit and an agreed one can, that the player can
## do something about it, that it comes by day and never beside an echo, that it pays once, and that a saved fight goes on the same.


func title() -> String:
	return "The Told"


func run() -> void:
	_off()
	_answers()
	_settled()
	_blows()
	_always_one()
	_held()
	_whiffs()
	_days()
	_met()
	_prize()
	_same_after_a_save()
	finished = true


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


func _in(f: int = 3, seed_value: int = 7000, split: bool = true) -> GameSession:
	var s: GameSession = ToldTrialRun.ready(f, seed_value, 0, split)
	calm(s)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s


func _part(sim: CombatSimulator, id: String) -> Dictionary:
	return ToldBoss._part(ToldBoss.of(sim), id)


## With the switch off there is nothing of it anywhere, and the fight is the fight it was.
func _off() -> void:
	var a: GameSession = ToldTrialRun.ready(3, 7000)
	a.salin["on"]["told"] = false
	calm(a)
	var b: GameSession = _again(a)
	b.salin = {}
	for s: GameSession in [a, b]:
		s.start_expedition(3, ids(s), s.heroes[0].hero_id)
		for i: int in 400:
			s.raid.tick()
	check(ToldBoss.of(a.raid).is_empty() and not b.raid.mind.has("salin"), "switched off, it is not there")
	same(a.raid.units.map(func(u: CombatUnit) -> float: return u.hp), b.raid.units.map(func(u: CombatUnit) -> float: return u.hp), "and the fight is the one without it")
	var day: int = int(a.salin["told"]["day"])
	a.raid = null
	a.salin["told"]["open"] = {}
	for i: int in 60:
		a.clock.hours += 24
		ToldBoss.dawn(a)
	same(int(a.salin["told"]["day"]), day, "nor does it come")


## One thing in a head changes, and one answer changes with it.
func _answers() -> void:
	var s: GameSession = ToldTrialRun.ready(3, 7001)
	var deed: Dictionary = ToldBoss.deed_of(s, 3)
	var rows: Array = ToldBoss._rows(3)
	var ask: Callable = func(part: String, who: int) -> String:
		return ToldBoss.parts_for(s, 3, ids(s), rows).filter(func(p: Dictionary) -> bool: return p["id"] == part)[0]["says"][ids(s)[who]]
	var words: Dictionary = ToldBoss.table()["questions"]
	var minds: Dictionary = s.mesh["minds"]
	same(ToldBoss.parts_for(s, 3, ids(s), rows).size(), 4, "shield, helm, arm and the rest of him")
	for grown: int in 3:
		minds[ids(s)[0]][str(deed["id"])]["grown"] = grown
		same(ask.call("body", 0), words["body"]["says"][grown], "what grew in the telling is taller: %d" % grown)
	minds[ids(s)[0]][str(deed["id"])]["grown"] = 0
	same(ask.call("arm", 0), words["flank"]["says"][0], "a right copy of the word of that day has the right side")
	same(ask.call("arm", 1), words["flank"]["says"][1], "a wrong copy has the other")
	s.salin["book"] = SalinCore.empty()
	same(ask.call("arm", 1), words["flank"]["says"][0], "no copy, but was there")
	minds[ids(s)[1]][str(deed["id"])]["saw"] = false
	same(ask.call("arm", 1), words["flank"]["says"][1], "no copy, and was only told")
	same(ask.call("helm", 0), words["shots"]["says"][0], "who thinks all of them did it looked at the boss")
	minds[ids(s)[0]][str(deed["id"])]["take"] = "hero"
	same(ask.call("helm", 0), words["shots"]["says"][1], "who has made a hero of somebody did not")
	same([ask.call("shield", 3), ask.call("shield", 2), ask.call("shield", 0)], [words["guard"]["says"][1], words["guard"]["says"][1], words["guard"]["says"][0]], "an untrue account counts for who gave it and who was given it")
	s.accounts["list"][0]["day"] = 1
	same(ask.call("shield", 3), words["guard"]["says"][0], "one about another day does not")
	s.heroes[0].personality_traits.assign(["Timid"])
	same(ask.call("body", 0), words["body"]["says"][1], "a nature answers where nothing else does")
	var twice: Array = [ToldBoss.parts_for(s, 3, ids(s), rows), ToldBoss.parts_for(_again(s), 3, ids(s), rows)]
	same(str(twice[0]), str(twice[1]), "asked twice they say the same")
	var says: Dictionary = {"a": "x", "b": "x", "c": "y"}
	same(ToldBoss.votes(says, []), {"x": 2.0, "y": 1.0}, "every head at home counts once")
	same(ToldBoss.votes(says, ["c"]), {"x": 2.0, "y": 2.0}, "who comes along counts twice")


func _open_parts(s: GameSession) -> int:
	return ToldBoss.parts_for(s, 3, ids(s), ToldBoss._rows(3)).filter(func(p: Dictionary) -> bool: return float(p["agree"]) < float(ToldBoss.table()["agreed"])).size()


## Putting something right beforehand leaves one question less.
func _settled() -> void:
	var s: GameSession = ToldTrialRun.ready(3, 7002)
	var before: int = _open_parts(s)
	same(before, 4, "they disagree on everything")
	ToldBoss.sworn(s, 3)
	same(_open_parts(s), before - 1, "an oath settles one")
	s.accounts["list"][0]["state"] = "truth"
	check(_open_parts(s) <= before - 2, "a wrong account put right settles another")
	var deed: Dictionary = ToldBoss.deed_of(s, 3)
	s = ToldTrialRun.ready(3, 7002)
	for id: String in ids(s):
		s.mesh["minds"][id][str(deed["id"])]["grown"] = 0
	same(_open_parts(s), before - 1, "so does everybody hearing how it was")


## The blow itself: through a disputed part, into an agreed one.
func _blows() -> void:
	var s: GameSession = _in()
	var sim: CombatSimulator = s.raid
	var boss: CombatUnit = sim.the_boss()
	var told: Dictionary = ToldBoss.of(sim)
	check(not told.is_empty() and boss.label.ends_with("as told"), "it stands there: %s" % boss.label)
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout" and str(e["text"]).begins_with("They do not agree")), "and somebody says what they do not agree on")
	told["there"] = []                           # nobody who could hold a part
	var blades: Array = sim.units.filter(func(x: CombatUnit) -> bool: return x.hero != null and x.style == "melee")
	check(not blades.is_empty(), "somebody has a blade")
	var u: CombatUnit = blades[0]
	u.pos = boss.pos - boss.facing * 1.5
	_part(sim, "arm")["solid"] = false
	u.aim_part = "arm"
	var hp: float = boss.hp
	for i: int in 20:
		sim._strike(u, boss, 1.0)
	same(boss.hp, hp, "sent at a disputed part, every blow goes through")
	same(sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "told_miss" and e["uid"] == boss.uid).size(), 20, "and each is told")
	_part(sim, "arm")["solid"] = true
	var arm: float = float(CombatRules.part(sim, "arm")["hp"])
	sim._strike(u, boss, 1.0)
	check(boss.hp < hp and float(CombatRules.part(sim, "arm")["hp"]) < arm, "at an agreed part they land and wear it down", "%s of %s, %s of %s, %s" % [boss.hp, hp, CombatRules.part(sim, "arm"), arm, boss.facing])
	u.aim_part = ""
	_part(sim, "arm")["solid"] = false
	told["out"] = 1.6
	var cycle: float = float(ToldBoss.table()["cycle"])
	var through: int = 0
	arm = float(CombatRules.part(sim, "arm")["hp"])
	for i: int in 80:
		sim.time = 100.0 * cycle + (i + 0.5) * cycle / 80.0
		boss.hp = boss.max_hp
		sim._strike(u, boss, 1.0)
		through += int(boss.hp == boss.max_hp)
		ToldBoss._give_back(sim, boss, told)
	same(through, 32, "not sent at it, as many go through as the pattern in time says")
	same(float(CombatRules.part(sim, "arm")["hp"]), arm, "and the disputed part itself is never worn down")
	var guard: float = boss.guard
	u.pos = boss.pos + boss.facing * 1.5
	_part(sim, "shield")["solid"] = false
	sim.time = 100.0 * cycle
	boss.hp = boss.max_hp
	sim._strike(u, boss, 1.0)
	ToldBoss._give_back(sim, boss, told)
	check(boss.hp < boss.max_hp and boss.guard == guard and guard > 0.0, "a shield they quarrel over stops nothing and takes nothing")


## There is always something to hit, on every boss floor, however little they agree.
func _always_one() -> void:
	for f: int in [3, 5, 10, 15, 20, 25, 30]:
		var s: GameSession = ToldTrialRun.ready(f, 7100 + f)
		s.start_expedition(f, ids(s), s.heroes[0].hero_id)
		var sim: CombatSimulator = s.raid
		var told: Dictionary = ToldBoss.of(sim)
		if told.is_empty():
			check(false, "it stands on floor %d" % f)
			continue
		var ok: bool = true
		for round_of: int in (told["parts"] as Array).size():
			ok = ok and (told["parts"] as Array).any(func(p: Dictionary) -> bool: return p["solid"] and not ToldBoss.broken(sim, p["id"]))
			for b: Dictionary in sim.boss_parts:                 # what is solid breaks, and something else has to be
				if ToldBoss._part(told, b["id"])["solid"]:
					b["broken"] = true
			ToldBoss.tick(sim, 0.05)
		check(ok and (told["parts"] as Array).size() in [3, 4], "floor %d: one part is always solid" % f)
		check(float(told["out"]) <= float(ToldBoss.table()["cycle"]) * float(ToldBoss.table()["most"]) + 0.001, "and it is never gone for long")


func _held() -> void:
	var s: GameSession = _in()
	var sim: CombatSimulator = s.raid
	var told: Dictionary = ToldBoss.of(sim)
	var boss: CombatUnit = sim.the_boss()
	var u: CombatUnit = sim.units[0]
	u.style = "melee"
	u.pos = boss.pos - boss.facing * 1.5
	u.aim_part = "arm"
	var arm: Dictionary = _part(sim, "arm")
	arm["solid"] = false
	var wrong: CombatUnit = sim.units[1]
	wrong.style = "melee"
	wrong.pos = u.pos
	wrong.aim_part = "arm"
	check(ToldBoss.misses(sim, wrong, boss), "who was there and has it wrong holds nothing")
	told["there"] = []
	check(ToldBoss.misses(sim, u, boss), "nor who has it right and was not there")
	told["there"] = [u.hero.hero_id, wrong.hero.hero_id]
	check(not ToldBoss.misses(sim, u, boss) and sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "told_solid" and e["part"] == "arm"), "who was there and is right makes it hold")
	check(not ToldBoss.misses(sim, wrong, boss), "for everybody")
	sim.time += float(ToldBoss.table()["hold"]) + 0.1
	check(ToldBoss.misses(sim, wrong, boss) and ToldBoss.misses(sim, u, boss), "for some seconds, and not at once again")
	sim.time += float(ToldBoss.table()["rest_part"])
	check(not ToldBoss.misses(sim, u, boss), "but later")
	for p: Dictionary in told["parts"]:
		p["until"] = -1.0
		p["solid"] = p["id"] == "body"
	sim.mind["salin"]["fight"] = {"now": {"id": "well", "bluff": true, "since": 5.0, "cast": {"a": u.hero.hero_id}}}
	ToldBoss.tick(sim, 0.05)
	check(not (told["parts"] as Array).any(func(p: Dictionary) -> bool: return float(p["until"]) > sim.time), "a bluff holds nothing")
	sim.mind["salin"]["fight"]["now"] = {"id": "well", "bluff": false, "since": 6.0, "cast": {"a": u.hero.hero_id}}
	ToldBoss.tick(sim, 0.05)
	same((told["parts"] as Array).filter(func(p: Dictionary) -> bool: return float(p["until"]) > sim.time).size(), 1, "a word of somebody who was there makes one part hold")


## What is not there does not hit.
func _whiffs() -> void:
	var s: GameSession = _in()
	var sim: CombatSimulator = s.raid
	var boss: CombatUnit = sim.the_boss()
	ToldBoss.of(sim)["out"] = 1.6
	for gone: bool in [false, true]:
		sim.time = 400.0 + (3.9 if gone else 0.1)
		boss.windup = 0.02
		ToldBoss.tick(sim, 0.05)
		same(boss.windup < 0.0, gone, "a swing that ends while it is %s" % ("gone comes to nothing" if gone else "there goes on"))


func _days() -> void:
	var both: bool = false
	var early: bool = false
	var rose: int = 0
	var longest: int = 0
	for n: int in 6:
		var s: GameSession = ToldTrialRun.ready(3, 7200 + n)
		s.salin["told"] = {"open": {}, "day": -999, "done": {}, "sworn": {}}
		s.clock.hours = 24 * 9
		(s.mesh["deeds"] as Array).back()["day"] = 3
		s.echoes = {"won": {"3": {"day": 3, "name": "x", "who": "y", "who_id": "z", "hand": "sword", "formation": "loose", "gap": "bow", "used": false, "tried": {}}}}
		var was: bool = false
		var since: int = 0
		for i: int in 90:
			s.clock.hours += 24
			ToldBoss.dawn(s)
			var said: bool = int(s.salin["told"]["day"]) == s.clock.day()
			Echo.dawn(s)
			both = both or said and not Echo.open(s).is_empty() or not ToldBoss.open(s).is_empty() and not Echo.open(s).is_empty()
			early = early or said and s.clock.day() < int(ToldBoss.table()["first_day"])
			rose += int(said)
			since = since + 1 if not ToldBoss.open(s).is_empty() else 0
			longest = maxi(longest, since)
	check(rose >= 6, "it comes now and then: %d times in 540 days" % rose)
	check(not both, "never on the day of an echo")
	check(not early, "nor in the first two weeks")
	check(longest <= int(ToldBoss.table()["stands"]), "and goes by itself")
	var few: GameSession = ToldTrialRun.ready(3, 7300)
	var deed: Dictionary = ToldBoss.deed_of(few, 3)
	same(ToldBoss.fit(few), [3] as Array[int], "five people hold something of it")
	for id: String in ids(few).slice(0, 3):
		few.mesh["minds"][id].erase(str(deed["id"]))
	check(ToldBoss.fit(few).is_empty(), "two are not enough")
	var up: GameSession = ToldTrialRun.ready(3, 7300)
	check(ToldBoss.at(up, 3, "night").is_empty() and ToldBoss.at(up, 2).is_empty() and not ToldBoss.at(up, 3).is_empty(), "on its own floor only, and not in a mission")
	same(up.highest_open_floor(), 4, "and the way up is open all the same")


## No hand in it: the boss is beaten in a fight the game writes down itself, days pass, and it stands there.
func _met() -> void:
	var met: int = 0
	for n: int in 4:
		var s: GameSession = SmallTrialRun.squad(3, 7400 + n)
		s.floors_cleared = 2
		Salin.switch(s, "told", true)
		s.clock.hours += 24 * 10
		s.start_expedition(3, ids(s), s.heroes[0].hero_id)
		s.raid.turn = {}
		var boss: CombatUnit = s.raid.the_boss()
		for m: CombatUnit in s.raid.in_it(1):
			m.dead = m.dead or not m.boss
		boss.guard = 0.0
		boss.hp = 1.0
		s.raid._strike(s.raid.units[1], boss, 1.0)
		s.raid.outcome = "clear"
		s.finish_expedition()
		s.decision = {}
		for i: int in 60:
			if not ToldBoss.open(s).is_empty():
				break
			for h: int in 24:
				s.advance_hour()
			s.decision = {}
		if ToldBoss.open(s).is_empty():
			continue
		calm(s)
		var went: Dictionary = s.start_expedition(3, ids(s), s.heroes[0].hero_id)
		met += int(went["ok"] and not ToldBoss.of(s.raid).is_empty())
	check(met >= 2, "a real account meets it: %d of 4 within 60 days" % met)


func _prize() -> void:
	var got: Array[int] = []
	var s: GameSession
	for told: bool in [true, false]:
		s = ToldTrialRun.ready(3, 7500)
		s.salin["on"]["told"] = told
		calm(s)
		s.start_expedition(3, ids(s), s.heroes[0].hero_id)
		var gems: int = s.citadel.gems
		s.raid.outcome = "clear"
		s.finish_expedition()
		got.append(s.citadel.gems - gems)
		if told:
			check(str(s.report["told"]["text"]).contains("the same way") and ToldBoss.open(s).is_empty(), "it is gone, and they all tell it one way: %s" % s.report["told"]["text"])
			s.clock.hours += 24 * 30
			check(ToldBoss.fit(s).is_empty(), "so it does not come back to be beaten again")
	same(got[0] - got[1], int(ToldBoss.prize(3)["gems"]), "it pays what the door says")
	same(ToldBoss.prize(3), Echo.prize(3), "which is what an echo pays")
	s = _in(3, 7500)
	s.raid.outcome = "evacuated"
	s.finish_expedition()
	check(not ToldBoss.open(s).is_empty() and not s.report.has("told"), "come home without it, and it still stands there")
	var signs: Array[Array] = ToldBoss.signs(ToldTrialRun.ready(3, 7000), 3, ids(ToldTrialRun.ready(3, 7000)))
	check(signs.size() >= 4 and not str(signs).contains("{"), "all of it can be read at the door", str(signs))


func _same_after_a_save() -> void:
	for f: int in [3, 5]:
		var a: GameSession = _in(f, 7600)
		ToldBoss.of(a.raid)["there"] = []        # nobody holds a part, so disputed ones are struck
		for i: int in 333:
			a.raid.tick()
		var tries: int = 0
		while tries < 400 and not (ToldBoss.of(a.raid)["parts"] as Array).any(func(p: Dictionary) -> bool: return float(p["keep"]) >= 0.0):
			a.raid.tick()                        # the worst moment: a part is out of reach between two ticks
			tries += 1
		check(tries < 400, "floor %d: a blow on a disputed part lands" % f, str(ToldBoss.of(a.raid)["parts"]) + a.raid.outcome)
		var b: GameSession = _again(a)
		for s: GameSession in [a, b]:
			while s.raid.outcome == "" and s.raid.ticks < 5000:
				s.raid.tick()
		same(b.raid.outcome + str(b.raid.ticks), a.raid.outcome + str(a.raid.ticks), "floor %d: saved in the middle, it ends the same" % f)
		same(str(b.raid.mind["salin"]) + str(b.raid.units.map(func(u: CombatUnit) -> float: return u.hp)), str(a.raid.mind["salin"]) + str(a.raid.units.map(func(u: CombatUnit) -> float: return u.hp)), "to the last wound")
