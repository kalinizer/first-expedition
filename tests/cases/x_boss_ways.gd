extends TestCase
## What kind of somebody a boss is, see BossWays: every account has its own and keeps them, each does what it says, what is said at home is
## wrong once and never twice, and no fight can be stuck on one.


func title() -> String:
	return "Bosses with a way of their own"


func run() -> void:
	_dealt()
	_said()
	_signs()
	_names()
	_all_end()
	_saved()
	_loath()
	_wed()
	_keeps()
	_bait()
	_sheds()
	_bare()
	_mimic()
	_first()
	_breath()
	_second()
	_duel()
	_last_ones()
	_broken()
	_prizes()
	finished = true


func same(got: Variant, want: Variant, what: String) -> void:
	check(got == want, what, "got %s, not %s" % [got, want])


func _with(way: String, seed_value: int = 300, f: int = 10) -> CombatSimulator:
	return BossTrialRun.set_up(f, 22, 3, seed_value, way).raid


## The boss alone, past its entrance.
func _alone(way: String, seed_value: int = 300, f: int = 10) -> CombatSimulator:
	var sim: CombatSimulator = _with(way, seed_value, f)
	for m: CombatUnit in sim.living(1):
		if not m.boss and m.uid != int(sim.boss_way["mate"]):
			m.gone = true
	_ticks(sim, 100)
	for u: CombatUnit in sim.in_it(0):
		u.hp = u.max_hp
	return sim


func _ticks(sim: CombatSimulator, n: int) -> void:
	for i: int in n:
		if sim.outcome == "":
			sim.tick()


func _dealt() -> void:
	var kinds: Dictionary = {}
	var twice: int = 0
	for root: int in range(500, 560):
		var got: Array = []
		for f: int in [5, 10, 15, 20, 25, 30]:
			var w: Dictionary = BossWays.of(root, f)
			check(not w.is_empty() and w == BossWays.of(root, f), "floor %d has one and keeps it" % f)
			check(BossWays.fits(w["kind"], BossWays._monster(f), f), "%s can be on floor %d" % [w["kind"], f])
			got.append(w["kind"])
			kinds[w["kind"]] = true
		for k: String in got:
			twice += int(got.count(k) > 1)
	same(kinds.size(), (BossWays.table()["kinds"] as Dictionary).size(), "all of them are dealt to somebody")
	same(twice, 0, "and none twice in thirty floors")
	same([BossWays.of(500, 3), BossWays.of(500, 6)], [{}, {}], "the first boss is a plain one, and other floors have none")


func _said() -> void:
	var s: GameSession = account(41, 5)
	s.floors_cleared = 9
	var lines: Array[Dictionary] = BossWays.said(s, 10)
	same(lines.size(), 3, "three people have heard something")
	same(lines.filter(func(l: Dictionary) -> bool: return l["wrong"]).size(), 1, "and one of them is wrong")
	same(lines, BossWays.said(s, 10), "they say the same tomorrow")
	var truth: Dictionary = BossWays.of(s.root, 10)
	for l: Dictionary in lines:
		var right: bool = l["text"] in [BossWays.table()["kinds"][truth["kind"]]["talk"], BossWays.table()["asks"][truth["asks"]]["talk"]]
		same(right, not l["wrong"], "what is right is right")
	s.hearth["boss_met"] = {"10": true}
	check(BossWays.said(s, 10).all(func(l: Dictionary) -> bool: return not l["wrong"] and l["who"] == ""), "whoever has been there knows")
	s.floors_cleared = 10
	same(BossWays.said(s, 10), [] as Array[Dictionary], "and nobody talks about one who is dead")


func _signs() -> void:
	same([7, 8, 9, 6, 10, 4].map(func(f: int) -> int: return BossWays.before(f)), [10, 10, 0, 0, 0, 5], "the last two before it where one walks about")
	var seen: int = 0
	for n: int in 6:
		var s: GameSession = account(700 + n, 5)
		calm(s)
		s.maps = true
		s.floors_cleared = 7
		for h: HeroData in s.heroes:
			WayTrialRun.ready_for(h, 26, 3)
		s.start_expedition(8, ids(s), s.heroes[0].hero_id)
		if s.raid == null or not s.raid.boss_way.has("sign"):
			continue
		same(s.raid.boss_way["sign"], BossWays.of(s.root, 10)["kind"], "it is the sign of the one who waits")
		for m: CombatUnit in s.raid.living(1):
			m.gone = true
		var u: CombatUnit = s.raid.living(0)[0]
		u.pos = s.raid.boss_way["at"] + Vector2(0.5, 0)
		_ticks(s.raid, 2)
		if int(s.raid.boss_way["told"]) > 0:
			seen += 1
			BossWays.bring_home(s)
			check(BossWays.read(s, 10).contains("Floor 8"), "and it stands at the door afterwards")
	check(seen >= 3, "somebody reads it when they come past (%d)" % seen)


func _names() -> void:
	var s: GameSession = account(41, 5)
	s.floors_cleared = 9
	check(not BossWays.named(s, 10), "nobody knows its name")
	BossWays.learn_name(s, 10)
	check(BossWays.named(GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict()))), 10), "until somebody has asked, and the save knows it too")
	var sim: CombatSimulator = _with("sheds/throws")
	check(sim.the_boss().label != sim.bp.boss_title, "in a fight it is called what it is")


func _all_end() -> void:
	for kind: String in BossWays.table()["kinds"]:
		for q: String in BossWays.table()["asks"]:
			var s: GameSession = BossTrialRun.set_up(10, 24, 3, 311, "%s/%s" % [kind, q])
			for i: int in 9000:
				if s.raid.outcome != "":
					break
				s.raid.tick()
				if s.raid.ticks % 6 == 0:
					TestBot.new(s)._command(s.raid)
			check(s.raid.outcome != "", "%s/%s comes to an end, after %d s" % [kind, q, roundi(s.raid.time)])


func _saved() -> void:
	for way: String in ["wed/hunts", "mimic/throws", "sheds/shuts"]:
		var a: CombatSimulator = _with(way, 320)
		_ticks(a, 700)
		same(bytes_to_var(var_to_bytes(a.to_dict()))["boss_way"], a.boss_way, "%s is in the save" % way)


func _loath() -> void:
	var sim: CombatSimulator = _alone("loath/throws")
	check(sim.the_boss().state == "idle" and sim.the_boss().scars.is_empty(), "nobody touches it and it touches nobody")
	for m: CombatUnit in sim.living(1):
		m.gone = not m.boss
	sim.boss_way["who"] = 99
	_ticks(sim, 260)
	check(sim.the_boss() == null or sim.the_boss().gone, "left alone it goes")
	_ticks(sim, 120)
	same([sim.outcome, BossWays.went(sim)], ["clear", true], "and the floor is won")
	var two: CombatSimulator = _alone("loath/throws")
	two.the_boss().hp -= 50.0
	_ticks(two, 2)
	check(two.boss_way["state"] == BossWays.ON and not two.the_boss().special_cd.has("let_be"), "hit, it fights")


func _wed() -> void:
	var sim: CombatSimulator = _alone("wed/throws")
	var mate: CombatUnit = sim.unit(int(sim.boss_way["mate"]))
	check(mate != null and mate.active(), "there are two")
	var before: float = sim.the_boss().power
	sim._kill_monster(mate, sim.living(0)[0])
	_ticks(sim, 2)
	check(BossWays.kneels(sim, sim.the_boss()) and sim.the_boss().power > before, "it kneels by the other one, and is angry")
	var two: CombatSimulator = _alone("wed/throws")
	two._kill_monster(two.the_boss(), two.living(0)[0])
	_ticks(two, 62)                       # she is still reeling, and an arrow may be on its way
	var left: CombatUnit = two.unit(int(two.boss_way["mate"]))
	check(left.active() and left.state == "idle" and BossWays.foes(two, two.living(0)[0], two.living(1)).is_empty(), "the other one puts it down, and nobody strikes: %s %s" % [left.state, two.living(1).map(func(m: CombatUnit) -> String: return m.label)])
	var hurt: float = left.hp
	_ticks(two, 20)
	same(left.hp, hurt, "and nobody strikes it afterwards")
	_ticks(two, 240)
	same(two.outcome, "clear", "and that is the end of it")


func _keeps() -> void:
	var sim: CombatSimulator = _alone("keeps/throws")
	var far: float = 0.0
	for i: int in 300:
		sim.tick()
		far = maxf(far, sim.the_boss().pos.distance_to(sim.boss_way["at"])) if sim.the_boss() != null else far
	check(far < float(BossWays.row(sim)["leash"]) + 9.5, "it goes only so far (%.1f)" % far)
	var u: CombatUnit = sim.living(0)[0]
	u.pos = sim.boss_way["at"]
	same(BossWays.prey(sim, sim.the_boss(), sim.in_it(0)).map(func(a: CombatUnit) -> int: return a.uid), [u.uid], "and sees only whoever stands at the bed")


func _bait() -> void:
	var sim: CombatSimulator = _alone("bait/throws")
	var u: CombatUnit = sim.living(0)[0]
	var b: CombatUnit = sim.the_boss()
	var shut: float = BossWays.blow(sim, u, b)
	u.order_left = 0.0
	BossWays.came_down(sim, b, [u] as Array[CombatUnit], {"shape": "circle"})
	same(float(sim.boss_way["open"]), 0.0, "caught by chance is not on purpose")
	u.order_left = 2.0
	BossWays.came_down(sim, b, [u] as Array[CombatUnit], {"shape": "circle"})
	check(float(sim.boss_way["open"]) > 0.0 and BossWays.blow(sim, u, b) > shut * 1.5, "stood under on purpose it opens")


func _sheds() -> void:
	var sim: CombatSimulator = _alone("sheds/throws")
	var b: CombatUnit = sim.the_boss()
	var was: Array = [b.armor, b.speed, b.radius, BossWays.size(sim, b)]
	b.hp = b.max_hp * 0.55
	_ticks(sim, 1)
	check(b.armor < was[0] and b.speed > was[1] and b.radius < was[2] and BossWays.size(sim, b) < was[3], "less iron, less of it, and quicker")


func _bare() -> void:
	var sim: CombatSimulator = _alone("bare/throws")
	var u: CombatUnit = sim.living(0)[0]
	u.pos = sim.the_boss().pos + Vector2(-1.5, 0.0)
	var from: Vector2 = u.pos
	BossWays.came_down(sim, sim.the_boss(), [u] as Array[CombatUnit], {"shape": "circle"})
	check(u.pos.distance_to(from) > 2.5 and u.stagger > 0.5, "whoever it gets hold of flies")


func _mimic() -> void:
	var sim: CombatSimulator = _alone("mimic/throws")
	var b: CombatUnit = sim.the_boss()
	BossWays.ordered(sim, Vector2(4.0, 3.0))
	same(sim.boss_way["go"], Vector2(4.0, 3.0), "sent somewhere, it goes there too")
	var from: float = b.pos.distance_to(Vector2(4.0, 3.0))
	b.stagger = 0.0
	_ticks(sim, 30)
	check(b.pos.distance_to(Vector2(4.0, 3.0)) < from, "and is on its way")
	BossWays.ordered(sim, b.pos)
	check(sim.unit(int(sim.boss_way["who"])).leader, "sent at one of theirs, it goes for the leader")


func _first() -> void:
	var sim: CombatSimulator = _alone("first/throws", 300, 15)
	var b: CombatUnit = sim.the_boss()
	b.hp = b.max_hp * 0.3
	_ticks(sim, 1)
	check(b.ratio() > 0.55 and sim.boss_way["state"] == BossWays.DONE and sim.ctl.can_retreat(), "nothing goes in, and the way home is open")
	sim.boss_way["met"] = true
	b.hp = b.max_hp * 0.3
	_ticks(sim, 1)
	check(b.ratio() < 0.35, "the second time it can be beaten")


func _breath() -> void:
	var sim: CombatSimulator = _alone("sheds/throws")
	var b: CombatUnit = sim.the_boss()
	var u: CombatUnit = sim.living(0)[0]
	var plain: float = BossWays.blow(sim, u, b)
	BossWays.came_down(sim, b, [] as Array[CombatUnit], {"shape": "line"})
	check(BossWays.kneels(sim, b) and BossWays.blow(sim, u, b) > plain, "thrown at nobody it kneels, and can be struck")
	u.pos = Vector2(1.5, 1.5)
	u.target = -1
	u.hp = u.max_hp * 0.5
	BossWays._breath(sim, b, 1.0)
	check(u.hp > u.max_hp * 0.5, "or one gets one's own breath back")


func _second() -> void:
	for q: String in BossWays.table()["asks"]:
		var sim: CombatSimulator = _alone("sheds/" + q)
		var b: CombatUnit = sim.the_boss()
		var fast: float = b.speed
		sim.boss_way["duels"] = false
		b.hp = b.max_hp * 0.49
		b.cooldown = 0.0
		_ticks(sim, 60)
		check(b.enraged and BossWays.asking(sim, q), "hurt, it asks: %s" % q)
		check(b.speed < fast * 1.4, "and is not simply quicker")
		_ticks(sim, 100)
		var u: CombatUnit = sim.living(0)[0]
		match q:
			"dark":
				var bow: CombatUnit = sim.living(0)[1]
				bow.style = "ranged"
				bow.pos = b.pos + Vector2(-8, 0)
				var away: float = BossWays.blow(sim, bow, b)
				bow.pos = b.pos + Vector2(-3, 0)
				check(away < BossWays.blow(sim, bow, b), "nobody hits from afar in the dark")
			"shuts":
				u.pos = b.pos + b.facing * 2.0
				var front: float = BossWays.blow(sim, u, b)
				u.pos = b.pos - b.facing * 2.0
				check(front < BossWays.blow(sim, u, b), "from behind it goes in")
			"hunts":
				same(BossWays.prey(sim, b, sim.in_it(0)).size(), 1, "it sees only one of them")


func _duel() -> void:
	for word: String in ["yes", "no"]:
		var sim: CombatSimulator = _alone("sheds/throws")
		var b: CombatUnit = sim.the_boss()
		b.stagger = 0.0
		b.hp = b.max_hp * 0.77
		_ticks(sim, 1)
		check(BossWays.duel_open(sim), "it asks for one of them")
		check(not BossWays.terms(sim).contains("{"), "and it is said what that means")
		var one: CombatUnit = sim.unit(int(sim.boss_way["one"]))
		same(BossWays.order(sim, word)["ok"], true, "one can answer")
		check(not BossWays.order(sim, word)["ok"], "once")
		if word == "no":
			_ticks(sim, 5)
			check(sim.boss_way["duel"] == "no" and b.active(), "then it goes on as before")
			continue
		var other: CombatUnit = sim.living(0).filter(func(a: CombatUnit) -> bool: return a != one)[0]
		same([BossWays.foes(sim, other, sim.living(1)).size(), BossWays.foes(sim, one, sim.living(1)).size()], [0, 1], "the others keep out of it")
		same(BossWays.prey(sim, b, sim.in_it(0)), [one] as Array[CombatUnit], "on both sides")
		var hp: float = b.hp
		sim.boss_way["left"] = 0.0
		_ticks(sim, 1)
		check(b.hp < hp and BossWays.kneels(sim, b), "still standing at the end, and it kneels")
	check(not BossWays.order(_with("sheds/throws"), "yes")["ok"], "nobody answers what was not asked")


func _last_ones() -> void:
	for stays: bool in [true, false]:
		var sim: CombatSimulator = _with("sheds/throws")
		_ticks(sim, 90)
		sim.boss_way["stays"] = stays
		sim._kill_monster(sim.the_boss(), sim.living(0)[0])
		var rest: Array[CombatUnit] = sim.living(1)
		check(not rest.is_empty() and rest.all(func(m: CombatUnit) -> bool: return m.special_cd.has("leaving") != stays), "the others %s" % ("stay" if stays else "run"))


## 10. What was broken stays broken until the next time.
func _broken() -> void:
	var s: GameSession = BossTrialRun.set_up(10, 22, 3, 330, "sheds/throws")
	var b: CombatUnit = s.raid.the_boss()
	var hero: CombatUnit = s.raid.living(0)[0]
	for p: Dictionary in s.raid.boss_parts:
		if p["id"] == "arm":
			s.raid._break_part(b, p, hero)
	hero.lived["harm/" + Ways.BOSS] = 50.0
	BossMemory.after(s)
	check(BossMemory.line(s, 10, "").contains("hammer arm"), "it stands at the door: %s" % BossMemory.line(s, 10, ""))
	s.raid = null
	s.raid_squad.clear()
	s.start_expedition(10, ids(s), s.heroes[0].hero_id)
	var again: Array = s.raid.boss_parts.filter(func(p: Dictionary) -> bool: return p["broken"]).map(func(p: Dictionary) -> String: return p["id"])
	same(again, ["arm"], "and is still broken when they come back")


func _prizes() -> void:
	for f: int in [5, 10, 15, 20, 25, 30]:
		check(Garden.prize_of(f) != "", "something hangs on the boss of floor %d that can be put up at home" % f)
	for g: String in ["kinds", "asks"]:
		for k: String in BossWays.table()[g]:
			for w: String in ["said", "won", "woken", "room", "next", "says", "last"]:
				check(str(BossWays.table()[g][k].get(w, "")).length() <= 46, "%s, %s is short enough to read in a fight" % [k, w])
